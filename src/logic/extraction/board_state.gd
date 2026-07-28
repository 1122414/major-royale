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
