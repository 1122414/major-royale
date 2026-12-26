class_name ExtractionProtocolMapRules
extends RefCounted
## 三开局协议在地图层的横向差异；不处理战斗内资源。

const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")

const PROTOCOL_NAMES := {
	"pity": "概率校准",
	"record": "脚本复演",
	"trending": "话题热榜",
}


static func get_protocol_name(protocol_id: String) -> String:
	return str(PROTOCOL_NAMES.get(protocol_id, "概率校准"))


static func get_combo_window(state: Variant) -> int:
	if state == null:
		return 3
	var bonus := int(state.progression.get("modifiers", {}).get("combo_window_bonus", 0))
	return 3 + (1 if state.protocol_id == "trending" else 0) + bonus


static func get_kill_hunt_bonus(state: Variant) -> int:
	return 1 if state != null and state.protocol_id == "trending" else 0


static func should_consume_movement_item(state: Variant, consumable_id: String, destination: Array) -> Dictionary:
	if state == null or consumable_id.is_empty():
		return {"consume": true, "reason": ""}
	var effect_flags: Dictionary = state.inventory.get("run_effect_flags", {})
	if (
		consumable_id == "mx_acceleration_ticket"
		and SupportSystemScript.get_equipment_effect(state, "first_line_dash_free_item") > 0
		and not bool(effect_flags.get("route_compressor_used", false))
	):
		effect_flags["route_compressor_used"] = true
		state.inventory["run_effect_flags"] = effect_flags
		return {"consume": false, "reason": "路线压缩器：本局首次直线推进不消耗加速券"}
	if state.protocol_id != "record":
		return {"consume": true, "reason": ""}
	var cell: Dictionary = state.board.get_cell(destination)
	var zone := str(cell.get("zone", "outer"))
	var used_zones: Array = state.protocol.get("map_free_item_zones", [])
	if zone in used_zones:
		return {"consume": true, "reason": ""}
	used_zones.append(zone)
	state.protocol["map_free_item_zones"] = used_zones
	return {"consume": false, "reason": "录制协议：本区域首次移动道具免费"}


static func can_reroll_reward(state: Variant, zone: String) -> bool:
	if state == null or state.protocol_id != "pity":
		return false
	return zone not in state.protocol.get("map_reward_reroll_zones", [])


static func mark_reward_reroll(state: Variant, zone: String) -> bool:
	if not can_reroll_reward(state, zone):
		return false
	var used_zones: Array = state.protocol.get("map_reward_reroll_zones", [])
	used_zones.append(zone)
	state.protocol["map_reward_reroll_zones"] = used_zones
	return true
