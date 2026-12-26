class_name ExtractionBoardGenerator
extends RefCounted
## 11×11 底层、9×9 正式节点拓扑生成器：宏观骨架决定风格，81 点承载真实移动。

const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const NodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const BOARD_SIZE := 11
const CENTER := Vector2i(5, 5)
const TOPOLOGY_MIN := 1
const TOPOLOGY_MAX := 9
const TOPOLOGY_POINT_COUNT := 81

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
	if state.gameplay_version == 2: return load("res://src/logic/extraction/compact_map.gd").generate(state)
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

	var topology_coords := _topology_coords()
	# 81 点底层负责移动与 AI，宏观骨架负责玩家真正看见和规划的路线。
	# 起点与撤离若脱离骨架，首屏会退化成孤立节点和悬空敌人。
	var start_coord := _choose_start(transformed, rng)
	var extraction_coords := _choose_extractions(
		transformed,
		start_coord,
		int(chosen_template.get("extraction_candidates", 3)),
		rng
	)
	var cells: Array[Dictionary] = []
	for coord in topology_coords:
		var zone := _zone_for_coord(coord)
		var node_type := "core" if zone == "core" else "empty"
		if coord == start_coord:
			node_type = "start"
		elif _contains_coord(extraction_coords, coord):
			node_type = "exit_candidate"
		elif coord == [CENTER.x, CENTER.y]:
			node_type = "boss"
		var terrain_tags: Array[String] = ["normal"]
		var on_macro_route := _contains_coord(transformed, coord)
		if on_macro_route:
			terrain_tags.append("macro_route")
		if node_type == "start":
			terrain_tags.append("safe")
		elif on_macro_route and zone == "outer" and _neighbor_count(transformed, coord) <= 2:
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
	_assign_content_nodes(cells, state.make_rng("map_content", 0), start_coord)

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
	if state.gameplay_version == 2: return load("res://src/logic/extraction/compact_map.gd").validate(state.board)
	var topology_result := ensure_full_topology(state)
	if not bool(topology_result.get("valid", false)):
		return topology_result
	var added_nodes := false
	if state.board.get_coords_by_node_type("merchant").is_empty():
		_assign_content_nodes(
			state.board.cells,
			state.make_rng("map_content", 0),
			_first_coord_by_node_type(state.board, "start")
		)
		added_nodes = true
	if state.extraction.get("sites", []).is_empty():
		ExtractionSystemScript.setup_sites(
			state,
			state.board.get_coords_by_node_type("exit_candidate")
		)
	return {
		"valid": true,
		"migrated": bool(topology_result.get("migrated", false)),
		"added_nodes": added_nodes,
		"site_count": state.extraction.get("sites", []).size(),
	}


static func ensure_full_topology(state: Variant) -> Dictionary:
	"""将旧版24—32点存档扩展到正式81点，并保留已有节点、实体和撤离进度。"""
	if state == null or state.board == null:
		return {"valid": false, "reason": "缺少棋盘状态"}
	if state.gameplay_version == 2: return load("res://src/logic/extraction/compact_map.gd").validate(state.board)
	var topology_coords := _topology_coords()
	var active_coords: Array[Array] = state.board.get_active_coords()
	if _is_full_topology(active_coords):
		return {"valid": true, "migrated": false, "active_cells": TOPOLOGY_POINT_COUNT}
	if active_coords.is_empty():
		return {"valid": false, "reason": "旧棋盘没有可迁移的激活节点"}

	var old_cells_by_key := {}
	for raw_cell in state.board.cells:
		if raw_cell is not Dictionary:
			continue
		var old_coord: Array = raw_cell.get("coord", [])
		if old_coord.size() == 2:
			old_cells_by_key[_coord_key(old_coord)] = (raw_cell as Dictionary).duplicate(true)

	var rng: RandomNumberGenerator = state.make_rng("map_migration", 0)
	var start_coord := _first_coord_by_node_type(state.board, "start")
	if start_coord.is_empty() or not _contains_coord(topology_coords, start_coord):
		start_coord = state.player.get("coord", [])
	if start_coord.is_empty() or not _contains_coord(topology_coords, start_coord):
		start_coord = _choose_start(topology_coords, rng)
	var extraction_coords: Array[Array] = []
	for raw_coord in state.board.get_coords_by_node_type("exit_candidate"):
		if _contains_coord(topology_coords, raw_coord) and not _contains_coord(extraction_coords, raw_coord):
			extraction_coords.append(raw_coord.duplicate())
	if extraction_coords.size() < 2:
		var fallback_extractions := _choose_extractions(
			topology_coords,
			start_coord,
			3,
			rng
		)
		for coord in fallback_extractions:
			if not _contains_coord(extraction_coords, coord):
				extraction_coords.append(coord.duplicate())

	var migrated_cells: Array[Dictionary] = []
	for coord in topology_coords:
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
		elif zone == "outer" and _neighbor_count(topology_coords, coord) <= 3:
			terrain_tags.append("deployment_gate")
		var migrated_cell: Dictionary = {
			"coord": coord.duplicate(),
			"active": true,
			"zone": zone,
			"terrain_tags": terrain_tags,
			"node_type": node_type,
			"revealed": _distance(coord, start_coord) <= 1,
			"visited": coord == start_coord,
			"occupied_entity_id": "",
			"blocked": false,
			"temporary_effects": [],
			"payload_id": "",
			"reward_state": "hidden",
			"extraction_state": "inactive",
		}
		var old_cell: Dictionary = old_cells_by_key.get(_coord_key(coord), {})
		if not old_cell.is_empty():
			for key in old_cell.keys():
				migrated_cell[key] = old_cell[key]
			migrated_cell["coord"] = coord.duplicate()
			migrated_cell["active"] = true
			migrated_cell["zone"] = zone
			if not migrated_cell.get("terrain_tags", []) is Array:
				migrated_cell["terrain_tags"] = terrain_tags.duplicate()
			var migrated_tags: Array = migrated_cell.get("terrain_tags", [])
			if "macro_route" not in migrated_tags:
				migrated_tags.append("macro_route")
			migrated_cell["terrain_tags"] = migrated_tags
		migrated_cells.append(migrated_cell)

	state.board.cells = migrated_cells
	state.board.width = BOARD_SIZE
	state.board.height = BOARD_SIZE
	var player_coord: Array = state.player.get("coord", [])
	if not _contains_coord(topology_coords, player_coord):
		player_coord = start_coord.duplicate()
	state.player["coord"] = player_coord.duplicate()
	var last_safe_coord: Array = state.player.get("last_safe_coord", [])
	if not _contains_coord(topology_coords, last_safe_coord):
		state.player["last_safe_coord"] = start_coord.duplicate()

	for entity in state.board.entities:
		var entity_coord: Array = entity.get("coord", [])
		if not _contains_coord(topology_coords, entity_coord):
			entity["coord"] = start_coord.duplicate()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	for entity in state.board.entities:
		var entity_index: int = state.board.get_cell_index(entity.get("coord", []))
		if entity_index >= 0:
			state.board.cells[entity_index]["occupied_entity_id"] = str(entity.get("id", ""))

	return {
		"valid": true,
		"migrated": true,
		"active_cells": migrated_cells.size(),
		"start_coord": start_coord.duplicate(),
		"extraction_coords": extraction_coords.duplicate(true),
	}


static func validate_board(board: Variant) -> Dictionary:
	if board != null and board.template_id == "compact_v2": return load("res://src/logic/extraction/compact_map.gd").validate(board)
	if board == null or not board.validate():
		return {"valid": false, "reason": "棋盘状态校验失败"}
	if board.width != BOARD_SIZE or board.height != BOARD_SIZE:
		return {"valid": false, "reason": "棋盘底层尺寸必须为11×11"}
	var active_coords: Array[Array] = board.get_active_coords()
	if not _is_full_topology(active_coords):
		return {"valid": false, "reason": "正式地图必须包含完整9×9拓扑（81点）"}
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


static func _topology_coords() -> Array[Array]:
	var output: Array[Array] = []
	for y in range(TOPOLOGY_MIN, TOPOLOGY_MAX + 1):
		for x in range(TOPOLOGY_MIN, TOPOLOGY_MAX + 1):
			output.append([x, y])
	return output


static func _is_full_topology(coords: Array[Array]) -> bool:
	if coords.size() != TOPOLOGY_POINT_COUNT:
		return false
	var seen := {}
	for coord in coords:
		if not _contains_coord(_topology_coords(), coord):
			return false
		seen[_coord_key(coord)] = true
	return seen.size() == TOPOLOGY_POINT_COUNT


static func _first_coord_by_node_type(board: Variant, node_type: String) -> Array:
	var coords: Array[Array] = board.get_coords_by_node_type(node_type)
	return coords[0].duplicate() if not coords.is_empty() else []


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


static func _assign_content_nodes(
	cells: Array[Dictionary],
	rng: RandomNumberGenerator,
	start_coord: Array = []
) -> void:
	var route_indices: Array[int] = []
	var fallback_indices: Array[int] = []
	for index in cells.size():
		if str(cells[index].get("node_type", "")) != "empty":
			continue
		if "macro_route" in cells[index].get("terrain_tags", []):
			route_indices.append(index)
		else:
			fallback_indices.append(index)
	_shuffle_indices(route_indices, rng)
	_shuffle_indices(fallback_indices, rng)
	var available_indices: Array[int] = route_indices.duplicate()
	available_indices.append_array(fallback_indices)
	var opening_indices: Array[int] = []
	if start_coord.size() == 2:
		for cell_index in available_indices:
			var cell_coord: Array = cells[cell_index].get("coord", [])
			if cell_coord.size() == 2 and _distance(cell_coord, start_coord) == 1:
				opening_indices.append(cell_index)
	_shuffle_indices(opening_indices, rng)
	var assignments := [
		"merchant", "safe_house", "upgrade",
		"event", "event",
		"teleport", "teleport",
		"treasure", "treasure",
		"loot", "loot", "loot",
		"elite", "battle", "battle", "battle",
	]
	var event_index := rng.randi_range(0, NodeEconomyScript.EVENT_IDS.size() - 1)
	# 首局第一步不能是三个无差别的空格。把一处物资和一处事件固定放进
	# 起点相邻圈；其余主要内容优先回到宏观航路，让全图形成可读的路线网。
	for opening_type in ["loot", "event"]:
		if opening_indices.is_empty():
			break
		var opening_cell_index: int = opening_indices.pop_back()
		available_indices.erase(opening_cell_index)
		assignments.erase(opening_type)
		event_index = _apply_content_node(
			cells,
			opening_cell_index,
			opening_type,
			event_index
		)
	for node_type in assignments:
		if available_indices.is_empty():
			break
		var cell_index: int = available_indices.pop_front()
		event_index = _apply_content_node(cells, cell_index, node_type, event_index)


static func _shuffle_indices(indices: Array[int], rng: RandomNumberGenerator) -> void:
	for index in range(indices.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var value := indices[index]
		indices[index] = indices[swap_index]
		indices[swap_index] = value


static func _apply_content_node(
	cells: Array[Dictionary],
	cell_index: int,
	node_type: String,
	event_index: int
) -> int:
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
	return event_index


static func _coord_key(coord: Array) -> String:
	return "%d:%d" % [int(coord[0]), int(coord[1])]


static func _sort_coords(first: Array, second: Array) -> bool:
	if int(first[1]) == int(second[1]):
		return int(first[0]) < int(second[0])
	return int(first[1]) < int(second[1])
