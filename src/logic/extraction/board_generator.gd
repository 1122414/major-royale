class_name ExtractionBoardGenerator
extends RefCounted
## 11×11 稀疏棋盘生成器：固定宏观骨架，种子决定朝向、入口与节点分配。

const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const NodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const BOARD_SIZE := 11
const CENTER := Vector2i(5, 5)

const LAYOUT_COORDS := {
	"double_ring": [
		[4, 3], [5, 3], [6, 3], [7, 3],
		[7, 4], [7, 5], [7, 6], [7, 7],
		[6, 7], [5, 7], [4, 7], [3, 7],
		[3, 6], [3, 5], [3, 4],
		[5, 5], [4, 5], [6, 5], [5, 4], [5, 6],
		[2, 5], [1, 5], [8, 5], [9, 5],
		[5, 2], [5, 1], [5, 8], [5, 9],
	],
	"three_prongs": [
		[5, 5], [5, 4], [5, 6], [4, 5], [6, 5],
		[5, 3], [5, 2], [5, 1],
		[4, 6], [3, 7], [2, 8], [1, 9],
		[6, 6], [7, 7], [8, 8], [9, 9],
		[4, 3], [4, 2], [6, 2], [6, 3], [4, 4], [6, 4],
		[3, 6], [2, 7], [2, 9],
		[7, 6], [8, 7], [8, 9],
	],
	"central_fault": [
		[1, 3], [2, 3], [3, 3], [1, 4], [3, 4],
		[1, 5], [2, 5], [3, 5], [2, 6], [3, 6],
		[9, 3], [8, 3], [7, 3], [9, 4], [7, 4],
		[9, 5], [8, 5], [7, 5], [8, 6], [7, 6],
		[4, 3], [5, 3], [6, 3],
		[4, 6], [5, 6], [6, 6],
		[5, 4], [5, 5],
	],
}


static func generate_into_state(
	state: Variant,
	template_catalog: Dictionary,
	template_id: String = ""
) -> Dictionary:
	if state == null or template_catalog.is_empty():
		return {"valid": false, "reason": "缺少一局状态或地图模板"}
	var chosen_template := _choose_template(state, template_catalog, template_id)
	if chosen_template.is_empty():
		return {"valid": false, "reason": "未找到可用地图模板"}
	var layout_id := str(chosen_template.get("layout", ""))
	var base_coords: Array = LAYOUT_COORDS.get(layout_id, [])
	if base_coords.is_empty():
		return {"valid": false, "reason": "地图模板缺少宏观骨架"}

	var rng: RandomNumberGenerator = state.make_rng("map_layout", 0)
	var transform_index := rng.randi_range(0, 7)
	var transformed: Array[Array] = []
	for raw_coord in base_coords:
		transformed.append(_transform_coord(raw_coord as Array, transform_index))
	transformed.sort_custom(_sort_coords)

	var start_coord := _choose_start(transformed, rng)
	var extraction_coords := _choose_extractions(
		transformed,
		start_coord,
		int(chosen_template.get("extraction_candidates", 3)),
		rng
	)
	var cells: Array[Dictionary] = []
	for coord in transformed:
		var zone := _zone_for_coord(coord)
		var node_type := "core" if zone == "core" else "empty"
		if coord == start_coord:
			node_type = "start"
		elif _contains_coord(extraction_coords, coord):
			node_type = "exit_candidate"
		elif coord == [CENTER.x, CENTER.y]:
			node_type = "boss"
		var terrain_tags: Array[String] = ["normal"]
		if node_type == "start":
			terrain_tags.append("safe")
		elif zone == "outer" and _neighbor_count(transformed, coord) <= 2:
			terrain_tags.append("deployment_gate")
		var revealed := _distance(coord, start_coord) <= 1
		cells.append({
			"coord": coord.duplicate(),
			"active": true,
			"zone": zone,
			"terrain_tags": terrain_tags,
			"node_type": node_type,
			"revealed": revealed,
			"visited": coord == start_coord,
			"occupied_entity_id": "",
			"blocked": false,
			"temporary_effects": [],
			"payload_id": "",
			"reward_state": "hidden",
			"extraction_state": "inactive",
		})
	_assign_content_nodes(cells, state.make_rng("map_content", 0))

	state.board.width = int(chosen_template.get("width", BOARD_SIZE))
	state.board.height = int(chosen_template.get("height", BOARD_SIZE))
	state.board.template_id = str(chosen_template.get("id", ""))
	state.board.cells = cells
	state.board.entities.clear()
	state.player["coord"] = start_coord.duplicate()
	state.player["last_safe_coord"] = start_coord.duplicate()
	ExtractionSystemScript.setup_sites(state, extraction_coords)
	var validation := validate_board(state.board)
	return {
		"valid": bool(validation.get("valid", false)),
		"reason": str(validation.get("reason", "")),
		"template_id": state.board.template_id,
		"layout": layout_id,
		"transform": transform_index,
		"start_coord": start_coord.duplicate(),
		"extraction_coords": extraction_coords.duplicate(true),
		"active_cells": cells.size(),
		"core_entrances": int(validation.get("core_entrances", 0)),
	}


static func ensure_runtime_content(state: Variant) -> Dictionary:
	if state == null or state.board == null or state.board.cells.is_empty():
		return {"valid": false}
	var added_nodes := false
	if state.board.get_coords_by_node_type("merchant").is_empty():
		_assign_content_nodes(state.board.cells, state.make_rng("map_content", 0))
		added_nodes = true
	if state.extraction.get("sites", []).is_empty():
		ExtractionSystemScript.setup_sites(
			state,
			state.board.get_coords_by_node_type("exit_candidate")
		)
	return {
		"valid": true,
		"added_nodes": added_nodes,
		"site_count": state.extraction.get("sites", []).size(),
	}


static func validate_board(board: Variant) -> Dictionary:
	if board == null or not board.validate():
		return {"valid": false, "reason": "棋盘状态校验失败"}
	if board.width != BOARD_SIZE or board.height != BOARD_SIZE:
		return {"valid": false, "reason": "棋盘底层尺寸必须为11×11"}
	var active_coords: Array[Array] = board.get_active_coords()
	if active_coords.size() < 24 or active_coords.size() > 32:
		return {"valid": false, "reason": "激活格数量超出24—32"}
	var start_coords: Array[Array] = board.get_coords_by_node_type("start")
	var exit_coords: Array[Array] = board.get_coords_by_node_type("exit_candidate")
	if start_coords.size() != 1 or exit_coords.size() < 2:
		return {"valid": false, "reason": "起点或撤离候选数量不合法"}
	var reachable := _reachable_coords(board, start_coords[0])
	if reachable.size() != active_coords.size():
		return {"valid": false, "reason": "存在不可达激活格"}
	for coord in exit_coords:
		if not reachable.has(board.coord_key(coord)):
			return {"valid": false, "reason": "存在不可达撤离候选"}
	var zones := {"outer": 0, "deep": 0, "core": 0}
	for cell in board.cells:
		var zone := str(cell.get("zone", ""))
		zones[zone] = int(zones.get(zone, 0)) + 1
	if int(zones["outer"]) < 2 or int(zones["deep"]) < 2 or int(zones["core"]) < 1:
		return {"valid": false, "reason": "三区分布不完整"}
	var core_entrances := _count_core_entrances(board)
	if core_entrances < 2:
		return {"valid": false, "reason": "核心入口不足两条"}
	return {
		"valid": true,
		"reason": "",
		"core_entrances": core_entrances,
		"reachable_cells": reachable.size(),
	}


static func _choose_template(
	state: Variant,
	template_catalog: Dictionary,
	requested_id: String
) -> Dictionary:
	if not requested_id.is_empty():
		var requested = template_catalog.get(requested_id, {})
		return requested.duplicate(true) if requested is Dictionary else {}
	var template_ids: Array[String] = []
	for raw_id in template_catalog.keys():
		template_ids.append(str(raw_id))
	template_ids.sort()
	var rng: RandomNumberGenerator = state.make_rng("map_template", 0)
	var selected_id := template_ids[rng.randi_range(0, template_ids.size() - 1)]
	return (template_catalog[selected_id] as Dictionary).duplicate(true)


static func _choose_start(coords: Array[Array], rng: RandomNumberGenerator) -> Array:
	var candidates: Array[Array] = []
	for coord in coords:
		if _zone_for_coord(coord) == "outer" and _neighbor_count(coords, coord) <= 3:
			candidates.append(coord)
	if candidates.is_empty():
		for coord in coords:
			if _zone_for_coord(coord) == "outer":
				candidates.append(coord)
	candidates.sort_custom(_sort_coords)
	return candidates[rng.randi_range(0, candidates.size() - 1)].duplicate()


static func _choose_extractions(
	coords: Array[Array],
	start_coord: Array,
	requested_count: int,
	rng: RandomNumberGenerator
) -> Array[Array]:
	var candidates: Array[Array] = []
	for coord in coords:
		if coord != start_coord and _zone_for_coord(coord) == "outer":
			candidates.append(coord)
	candidates.sort_custom(_sort_coords)
	var output: Array[Array] = []
	var count := clampi(requested_count, 2, 3)
	while output.size() < count and not candidates.is_empty():
		var best_index := 0
		var best_score := -1
		for index in candidates.size():
			var coord: Array = candidates[index]
			var score := _distance(coord, start_coord) * 4 + rng.randi_range(0, 3)
			for selected in output:
				score += _distance(coord, selected)
			if score > best_score:
				best_score = score
				best_index = index
		var selected: Array = candidates.pop_at(best_index)
		output.append(selected)
	return output


static func _reachable_coords(board: Variant, start_coord: Array) -> Dictionary:
	var visited := {board.coord_key(start_coord): true}
	var queue: Array[Array] = [start_coord.duplicate()]
	while not queue.is_empty():
		var current: Array = queue.pop_front()
		for neighbor in board.get_neighbor_coords(current, true):
			var key: String = board.coord_key(neighbor)
			if not visited.has(key):
				visited[key] = true
				queue.append(neighbor)
	return visited


static func _count_core_entrances(board: Variant) -> int:
	var entrances := {}
	for cell in board.cells:
		if str(cell.get("zone", "")) == "core":
			continue
		var coord: Array = cell.get("coord", [])
		for neighbor in board.get_neighbor_coords(coord, true):
			var neighbor_cell: Dictionary = board.get_cell(neighbor)
			if str(neighbor_cell.get("zone", "")) == "core":
				entrances[board.coord_key(coord)] = true
				break
	return entrances.size()


static func _transform_coord(raw_coord: Array, transform_index: int) -> Array:
	var x := int(raw_coord[0]) - CENTER.x
	var y := int(raw_coord[1]) - CENTER.y
	if transform_index >= 4:
		x = -x
	for _step in transform_index % 4:
		var next_x := -y
		y = x
		x = next_x
	return [x + CENTER.x, y + CENTER.y]


static func _zone_for_coord(coord: Array) -> String:
	var distance := maxi(absi(int(coord[0]) - CENTER.x), absi(int(coord[1]) - CENTER.y))
	if distance <= 1:
		return "core"
	if distance <= 3:
		return "deep"
	return "outer"


static func _neighbor_count(coords: Array[Array], coord: Array) -> int:
	var count := 0
	for candidate in coords:
		if candidate != coord and _distance(candidate, coord) == 1:
			count += 1
	return count


static func _distance(first: Array, second: Array) -> int:
	return maxi(
		absi(int(first[0]) - int(second[0])),
		absi(int(first[1]) - int(second[1]))
	)


static func _contains_coord(coords: Array[Array], target: Array) -> bool:
	for coord in coords:
		if coord == target:
			return true
	return false


static func _assign_content_nodes(cells: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	var available_indices: Array[int] = []
	for index in cells.size():
		if str(cells[index].get("node_type", "")) == "empty":
			available_indices.append(index)
	for index in range(available_indices.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var value := available_indices[index]
		available_indices[index] = available_indices[swap_index]
		available_indices[swap_index] = value
	var assignments := [
		"merchant", "safe_house", "upgrade",
		"event", "event",
		"teleport", "teleport",
		"treasure", "treasure",
		"loot", "loot", "loot",
		"elite", "battle", "battle", "battle",
	]
	var event_index := rng.randi_range(0, NodeEconomyScript.EVENT_IDS.size() - 1)
	for node_type in assignments:
		if available_indices.is_empty():
			break
		var cell_index: int = available_indices.pop_back()
		cells[cell_index]["node_type"] = node_type
		cells[cell_index]["reward_state"] = "available"
		cells[cell_index]["terrain_tags"].append(node_type)
		match node_type:
			"loot":
				cells[cell_index]["payload_id"] = "mx_loot_supply"
			"treasure":
				cells[cell_index]["payload_id"] = "mx_loot_treasure"
			"event":
				cells[cell_index]["payload_id"] = str(
					NodeEconomyScript.EVENT_IDS[event_index % NodeEconomyScript.EVENT_IDS.size()]
				)
				event_index += 1
			"teleport":
				cells[cell_index]["payload_id"] = "mx_teleport_pair"
			"elite":
				cells[cell_index]["payload_id"] = "mx_nest_master"
			"merchant":
				cells[cell_index]["payload_id"] = "shop:%s" % _coord_key(cells[cell_index].coord)


static func _coord_key(coord: Array) -> String:
	return "%d:%d" % [int(coord[0]), int(coord[1])]


static func _sort_coords(first: Array, second: Array) -> bool:
	if int(first[1]) == int(second[1]):
		return int(first[0]) < int(second[0])
	return int(first[1]) < int(second[1])
