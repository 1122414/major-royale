class_name ExtractionMovementResolver
extends RefCounted
## 统一解析 trace / jump / teleport 三类移动预览，不直接修改一局状态。


static func preview(
	board: Variant,
	start_coord: Array,
	target_coord: Array,
	pattern: Dictionary
) -> Dictionary:
	var result := _base_result(pattern, target_coord)
	if board == null or not board.has_active_coord(start_coord):
		return _reject(result, "玩家起点不在激活格")
	if target_coord.size() != 2 or not board.has_active_coord(target_coord):
		return _reject(result, "目标不是可用节点")
	if start_coord == target_coord:
		return _reject(result, "目标与当前位置相同")
	var target_cell: Dictionary = board.get_cell(target_coord)
	if bool(target_cell.get("blocked", false)):
		return _reject(result, "目标节点已封锁")
	if bool(pattern.get("requires_revealed_target", false)) and not bool(target_cell.get("revealed", false)):
		return _reject(result, "目标仍在迷雾中")
	var terrain_tags: Array = target_cell.get("terrain_tags", [])
	for forbidden_tag in pattern.get("forbidden_terrain_tags", []):
		if forbidden_tag in terrain_tags:
			return _reject(result, "目标地形禁止该移动")

	var delta_x := int(target_coord[0]) - int(start_coord[0])
	var delta_y := int(target_coord[1]) - int(start_coord[1])
	var distance := maxi(absi(delta_x), absi(delta_y))
	var min_distance := maxi(0, int(pattern.get("min_distance", 1)))
	var max_distance := maxi(min_distance, int(pattern.get("max_distance", 1)))
	if distance < min_distance or distance > max_distance:
		return _reject(result, "目标超出移动距离")
	var target_rule := str(pattern.get("target_rule", "adjacent_8"))
	if target_rule in ["adjacent_8", "line", "breachable_line"]:
		var is_line := delta_x == 0 or delta_y == 0 or absi(delta_x) == absi(delta_y)
		if not is_line:
			return _reject(result, "目标不在横、竖或斜直线上")

	var path_mode := str(pattern.get("path_mode", "trace"))
	var path: Array[Array] = []
	match path_mode:
		"trace":
			path = _trace_path(start_coord, target_coord)
			if path.is_empty():
				return _reject(result, "无法建立经过路径")
			for step_index in path.size():
				var step_coord: Array = path[step_index]
				if not board.has_active_coord(step_coord):
					return _reject(result, "路径穿过未激活区域")
				var step_cell: Dictionary = board.get_cell(step_coord)
				if bool(step_cell.get("blocked", false)):
					return _reject(result, "路径被封锁")
				var step_tags: Array = step_cell.get("terrain_tags", [])
				if "void" in step_tags:
					return _reject(result, "路径穿过虚空")
				var entity: Dictionary = board.get_entity_at(step_coord)
				if not entity.is_empty() and step_index < path.size() - 1:
					result["intercepted_entity_id"] = str(entity.get("id", ""))
					result["destination"] = step_coord.duplicate()
					path.resize(step_index + 1)
					break
		"jump", "teleport":
			path.append(target_coord.duplicate())
		_:
			return _reject(result, "未知路径语义")

	var destination: Array = result.get("destination", target_coord)
	var destination_entity: Dictionary = board.get_entity_at(destination)
	if not destination_entity.is_empty():
		result["intercepted_entity_id"] = str(destination_entity.get("id", ""))
	if (
		not destination_entity.is_empty()
		and not bool(pattern.get("can_land_on_enemy", false))
	):
		return _reject(result, "目标已被敌人占领")
	result["valid"] = true
	result["reason"] = ""
	result["path"] = path
	result["destination"] = destination.duplicate()
	result["distance"] = distance
	result["risk"] = _risk_label(int(pattern.get("noise", 0)), target_cell)
	return result


static func _base_result(pattern: Dictionary, target_coord: Array) -> Dictionary:
	return {
		"valid": false,
		"reason": "",
		"movement_id": str(pattern.get("id", "")),
		"movement_name": str(pattern.get("display_name", "")),
		"path_mode": str(pattern.get("path_mode", "trace")),
		"path": [],
		"destination": target_coord.duplicate(),
		"distance": 0,
		"ap_cost": maxi(0, int(pattern.get("ap_cost", 0))),
		"world_ticks": maxi(0, int(pattern.get("world_ticks", 1))),
		"noise": maxi(0, int(pattern.get("noise", 0))),
		"consumes_item": bool(pattern.get("consumes_item", false)),
		"intercepted_entity_id": "",
		"risk": "未知",
	}


static func _reject(result: Dictionary, reason: String) -> Dictionary:
	result["valid"] = false
	result["reason"] = reason
	return result


static func _trace_path(start_coord: Array, target_coord: Array) -> Array[Array]:
	var delta_x := int(target_coord[0]) - int(start_coord[0])
	var delta_y := int(target_coord[1]) - int(start_coord[1])
	var step_x := signi(delta_x)
	var step_y := signi(delta_y)
	var distance := maxi(absi(delta_x), absi(delta_y))
	if not (delta_x == 0 or delta_y == 0 or absi(delta_x) == absi(delta_y)):
		return []
	var output: Array[Array] = []
	for step in range(1, distance + 1):
		output.append([
			int(start_coord[0]) + step_x * step,
			int(start_coord[1]) + step_y * step,
		])
	return output


static func _risk_label(noise: int, target_cell: Dictionary) -> String:
	if str(target_cell.get("zone", "outer")) == "core" or noise >= 3:
		return "高"
	if str(target_cell.get("zone", "outer")) == "deep" or noise >= 1:
		return "中"
	return "低"
