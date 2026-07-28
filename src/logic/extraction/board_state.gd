class_name BoardState
extends RefCounted
## 搜打撤棋盘纯数据状态。坐标统一保存为 [x, y]，避免序列化 Godot 对象。

const DEFAULT_SIZE := 11

var width: int = DEFAULT_SIZE
var height: int = DEFAULT_SIZE
var template_id: String = ""
var cells: Array[Dictionary] = []
var entities: Array[Dictionary] = []


static func create_empty(board_width: int = DEFAULT_SIZE, board_height: int = DEFAULT_SIZE) -> Variant:
	var state: Variant = load("res://src/logic/extraction/board_state.gd").new()
	state.width = clampi(board_width, 1, 64)
	state.height = clampi(board_height, 1, 64)
	return state


static func from_dict(value: Variant) -> Variant:
	var source: Dictionary = value if value is Dictionary else {}
	var state: Variant = create_empty(
		int(source.get("width", DEFAULT_SIZE)),
		int(source.get("height", DEFAULT_SIZE))
	)
	state.template_id = str(source.get("template_id", "")).strip_edges().left(64)
	state.cells = _sanitize_records(source.get("cells", []), state.width, state.height, true)
	state.entities = _sanitize_records(source.get("entities", []), state.width, state.height, false)
	return state


func to_dict() -> Dictionary:
	return {
		"width": width,
		"height": height,
		"template_id": template_id,
		"cells": cells.duplicate(true),
		"entities": entities.duplicate(true),
	}


func validate() -> bool:
	if width < 1 or height < 1 or width > 64 or height > 64:
		return false
	var seen_cells := {}
	for cell in cells:
		var coord := _sanitize_coord(cell.get("coord", []), width, height)
		if coord.is_empty():
			return false
		var key := "%d:%d" % [coord[0], coord[1]]
		if seen_cells.has(key):
			return false
		seen_cells[key] = true
	var seen_entities := {}
	for entity in entities:
		var entity_id := str(entity.get("id", ""))
		if entity_id.is_empty() or seen_entities.has(entity_id):
			return false
		if _sanitize_coord(entity.get("coord", []), width, height).is_empty():
			return false
		seen_entities[entity_id] = true
	return true


func get_cell(coord: Array) -> Dictionary:
	var index := get_cell_index(coord)
	return cells[index] if index >= 0 else {}


func get_cell_index(coord: Array) -> int:
	if coord.size() != 2:
		return -1
	var target_x := int(coord[0])
	var target_y := int(coord[1])
	for index in cells.size():
		var cell_coord: Array = cells[index].get("coord", [])
		if cell_coord.size() == 2 and int(cell_coord[0]) == target_x and int(cell_coord[1]) == target_y:
			return index
	return -1


func has_active_coord(coord: Array) -> bool:
	var cell := get_cell(coord)
	return not cell.is_empty() and bool(cell.get("active", false))


func get_active_coords() -> Array[Array]:
	var output: Array[Array] = []
	for cell in cells:
		if bool(cell.get("active", false)):
			output.append((cell.get("coord", []) as Array).duplicate())
	return output


func get_coords_by_node_type(node_type: String) -> Array[Array]:
	var output: Array[Array] = []
	for cell in cells:
		if bool(cell.get("active", false)) and str(cell.get("node_type", "")) == node_type:
			output.append((cell.get("coord", []) as Array).duplicate())
	return output


func get_neighbor_coords(coord: Array, include_diagonal: bool = true) -> Array[Array]:
	var output: Array[Array] = []
	if coord.size() != 2:
		return output
	for offset_y in range(-1, 2):
		for offset_x in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue
			if not include_diagonal and offset_x != 0 and offset_y != 0:
				continue
			var candidate: Array = [int(coord[0]) + offset_x, int(coord[1]) + offset_y]
			if has_active_coord(candidate):
				output.append(candidate)
	return output


func set_cell_flag(coord: Array, flag_name: String, value: bool) -> bool:
	var index := get_cell_index(coord)
	if index < 0:
		return false
	cells[index][flag_name] = value
	return true


func reveal_around(coord: Array, radius: int = 1) -> Array[Array]:
	var revealed_coords: Array[Array] = []
	if coord.size() != 2:
		return revealed_coords
	for index in cells.size():
		var cell_coord: Array = cells[index].get("coord", [])
		if cell_coord.size() != 2:
			continue
		var distance := maxi(
			absi(int(cell_coord[0]) - int(coord[0])),
			absi(int(cell_coord[1]) - int(coord[1]))
		)
		if distance <= maxi(0, radius) and not bool(cells[index].get("revealed", false)):
			cells[index]["revealed"] = true
			revealed_coords.append(cell_coord.duplicate())
	return revealed_coords


func get_entity_at(coord: Array) -> Dictionary:
	if coord.size() != 2:
		return {}
	for entity in entities:
		var entity_coord: Array = entity.get("coord", [])
		if (
			entity_coord.size() == 2
			and int(entity_coord[0]) == int(coord[0])
			and int(entity_coord[1]) == int(coord[1])
		):
			return entity
	return {}


static func coord_key(coord: Array) -> String:
	return "%d:%d" % [int(coord[0]), int(coord[1])] if coord.size() == 2 else ""


static func _sanitize_records(
	value: Variant,
	board_width: int,
	board_height: int,
	is_cell: bool
) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if value is not Array:
		return output
	for raw_record in value:
		if raw_record is not Dictionary:
			continue
		var record: Dictionary = (raw_record as Dictionary).duplicate(true)
		var coord := _sanitize_coord(record.get("coord", []), board_width, board_height)
		if coord.is_empty():
			continue
		record["coord"] = coord
		if is_cell:
			record["active"] = bool(record.get("active", true))
			record["revealed"] = bool(record.get("revealed", false))
			record["visited"] = bool(record.get("visited", false))
		else:
			var entity_id := str(record.get("id", "")).strip_edges().left(96)
			if entity_id.is_empty():
				continue
			record["id"] = entity_id
		output.append(record)
	return output


static func _sanitize_coord(value: Variant, board_width: int, board_height: int) -> Array[int]:
	var output: Array[int] = []
	if value is not Array or value.size() != 2:
		return output
	var x := int(value[0])
	var y := int(value[1])
	if x < 0 or y < 0 or x >= board_width or y >= board_height:
		return output
	output.assign([x, y])
	return output
