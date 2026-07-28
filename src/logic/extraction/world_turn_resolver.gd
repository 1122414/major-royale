class_name ExtractionWorldTurnResolver
extends RefCounted
## 玩家地图行动唯一入口。先完整修改纯数据，再由场景播放表现。

const MovementResolverScript := preload("res://src/logic/extraction/movement_resolver.gd")
const MapAIControllerScript := preload("res://src/logic/extraction/map_ai_controller.gd")
const DeploymentDirectorScript := preload("res://src/logic/extraction/deployment_director.gd")
const EncounterBridgeScript := preload("res://src/logic/extraction/encounter_bridge.gd")


static func resolve_action(
	state: Variant,
	pattern: Dictionary,
	target_coord: Array,
	consumable_id: String = "",
	enemy_catalog: Dictionary = {},
	movement_catalog: Dictionary = {}
) -> Dictionary:
	if state == null:
		return {"success": false, "reason": "缺少一局状态", "tick_advanced": 0}
	var start_coord: Array = state.player.get("coord", [])
	var movement_preview: Dictionary = MovementResolverScript.preview(
		state.board,
		start_coord,
		target_coord,
		pattern
	)
	if not bool(movement_preview.get("valid", false)):
		return _failure_from_preview(movement_preview)
	var ap_cost := int(movement_preview.get("ap_cost", 0))
	if int(state.player.get("action_points", 0)) < ap_cost:
		return _failure_from_preview(movement_preview, "行动力不足")
	if bool(movement_preview.get("consumes_item", false)):
		var movement_items: Array = state.inventory.get("movement_items", [])
		if consumable_id.is_empty() or consumable_id not in movement_items:
			return _failure_from_preview(movement_preview, "缺少对应移动道具")
		movement_items.erase(consumable_id)
		state.inventory["movement_items"] = movement_items

	state.player["action_points"] = int(state.player.get("action_points", 0)) - ap_cost
	var path: Array = movement_preview.get("path", [])
	var path_mode := str(movement_preview.get("path_mode", "trace"))
	var revealed_coords: Array[Array] = []
	if path_mode == "trace":
		for coord in path:
			revealed_coords.append_array(state.board.reveal_around(coord, 1))
	else:
		var destination_for_reveal: Array = movement_preview.get("destination", target_coord)
		revealed_coords.append_array(state.board.reveal_around(destination_for_reveal, 0))
	var destination: Array = movement_preview.get("destination", target_coord)
	state.player["coord"] = destination.duplicate()
	state.board.set_cell_flag(destination, "visited", true)
	var destination_cell: Dictionary = state.board.get_cell(destination)
	if "safe" in destination_cell.get("terrain_tags", []):
		state.player["last_safe_coord"] = destination.duplicate()
	var tick_advanced := maxi(0, int(movement_preview.get("world_ticks", 1)))
	state.world_tick += tick_advanced
	state.player["last_noise"] = int(movement_preview.get("noise", 0))
	state.player["last_noise_coord"] = destination.duplicate()
	var encounter: Dictionary = {}
	var contacted_entity_id := str(movement_preview.get("intercepted_entity_id", ""))
	if not contacted_entity_id.is_empty():
		encounter = EncounterBridgeScript.begin_encounter(
			state,
			contacted_entity_id,
			"active_engage",
			str(pattern.get("id", ""))
		)
	var ai_result: Dictionary = {}
	var deployment_result: Dictionary = {}
	if encounter.is_empty() and not enemy_catalog.is_empty() and not movement_catalog.is_empty():
		ai_result = MapAIControllerScript.resolve_world_tick(
			state,
			enemy_catalog,
			movement_catalog
		)
		encounter = ai_result.get("encounter", {})
		if encounter.is_empty():
			deployment_result = DeploymentDirectorScript.resolve_tick(state, enemy_catalog)
			MapAIControllerScript.refresh_ghost_previews(state, enemy_catalog, movement_catalog)
	var result := {
		"success": true,
		"reason": "",
		"movement": movement_preview,
		"start_coord": start_coord.duplicate(),
		"destination": destination.duplicate(),
		"revealed_coords": _unique_coords(revealed_coords),
		"tick_advanced": tick_advanced,
		"world_tick": state.world_tick,
		"remaining_ap": int(state.player.get("action_points", 0)),
		"noise": int(movement_preview.get("noise", 0)),
		"encounter_entity_id": str(encounter.get("entity_id", contacted_entity_id)),
		"encounter": encounter,
		"ai": ai_result,
		"deployment": deployment_result,
	}
	return result


static func _failure_from_preview(preview: Dictionary, reason_override: String = "") -> Dictionary:
	return {
		"success": false,
		"reason": reason_override if not reason_override.is_empty() else str(preview.get("reason", "")),
		"movement": preview,
		"tick_advanced": 0,
	}


static func _unique_coords(coords: Array[Array]) -> Array[Array]:
	var output: Array[Array] = []
	var seen := {}
	for coord in coords:
		var key := "%d:%d" % [int(coord[0]), int(coord[1])]
		if not seen.has(key):
			seen[key] = true
			output.append(coord.duplicate())
	return output
