class_name ExtractionWorldTurnResolver
extends RefCounted
## 玩家地图行动唯一入口。先完整修改纯数据，再由场景播放表现。

const MovementResolverScript := preload("res://src/logic/extraction/movement_resolver.gd")
const RunStateScript := preload("res://src/logic/extraction/extraction_run_state.gd")
const MapAIControllerScript := preload("res://src/logic/extraction/map_ai_controller.gd")
const DeploymentDirectorScript := preload("res://src/logic/extraction/deployment_director.gd")
const EncounterBridgeScript := preload("res://src/logic/extraction/encounter_bridge.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const ProtocolMapRulesScript := preload("res://src/logic/extraction/protocol_map_rules.gd")
const ContractSystemScript := preload("res://src/logic/extraction/contract_system.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const NodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")


static func preview_action_consequences(
	state: Variant,
	pattern: Dictionary,
	target_coord: Array,
	consumable_id: String = "",
	enemy_catalog: Dictionary = {},
	movement_catalog: Dictionary = {}
) -> Dictionary:
	var forecast := {
		"valid": false,
		"reason": "无法预演本次行动",
		"acted_count": 0,
		"moved_count": 0,
		"approaching_count": 0,
		"nearest_distance": -1,
		"known_moves": [],
		"stolen_count": 0,
		"deployment_count": 0,
		"deployment_warning_count": 0,
		"deployment_direction": "",
		"will_contact": false,
		"contact_known": false,
		"contact_entity_id": "",
		"contact_enemy_id": "",
		"contact_type": "",
		"unconfirmed_activity": false,
		"pressure_damage": 0,
		"threat_level": "clear",
	}
	if state == null or not state.has_method("to_dict"):
		return forecast
	var known_entity_ids := {}
	var enemy_ids := {}
	var before_coords := {}
	for entity in state.board.entities:
		var entity_id := str(entity.get("id", ""))
		var coord: Array = entity.get("coord", [])
		var cell: Dictionary = state.board.get_cell(coord)
		if not bool(entity.get("hidden", false)) or bool(cell.get("revealed", false)):
			known_entity_ids[entity_id] = true
			enemy_ids[entity_id] = str(entity.get("enemy_id", ""))
			before_coords[entity_id] = coord.duplicate()
	var simulated_state: Variant = RunStateScript.from_dict(state.to_dict())
	if simulated_state == null:
		forecast["reason"] = "一局状态无法复制"
		return forecast
	var result := resolve_action(
		simulated_state,
		pattern,
		target_coord,
		consumable_id,
		enemy_catalog,
		movement_catalog
	)
	if not bool(result.get("success", false)):
		forecast["reason"] = str(result.get("reason", forecast.reason))
		return forecast
	forecast["valid"] = true
	forecast["reason"] = ""
	var destination: Array = result.get("destination", target_coord)
	var ai_result: Dictionary = result.get("ai", {})
	var known_acted_ids: Array[String] = []
	for raw_entity_id in ai_result.get("acted", []):
		var entity_id := str(raw_entity_id)
		if known_entity_ids.has(entity_id):
			known_acted_ids.append(entity_id)
		else:
			forecast["unconfirmed_activity"] = true
	forecast["acted_count"] = known_acted_ids.size()
	var known_moves: Array[Dictionary] = []
	var approaching_count := 0
	for raw_move in ai_result.get("moved", []):
		var move: Dictionary = raw_move
		var entity_id := str(move.get("entity_id", ""))
		if not known_entity_ids.has(entity_id):
			forecast["unconfirmed_activity"] = true
			continue
		known_moves.append(move.duplicate(true))
		var from_coord: Array = before_coords.get(entity_id, move.get("from", []))
		var to_coord: Array = move.get("to", [])
		if _distance(to_coord, destination) < _distance(from_coord, destination):
			approaching_count += 1
	forecast["known_moves"] = known_moves
	forecast["moved_count"] = known_moves.size()
	forecast["approaching_count"] = approaching_count
	var known_stolen_count := 0
	for raw_theft in ai_result.get("stolen", []):
		var theft: Dictionary = raw_theft
		if known_entity_ids.has(str(theft.get("entity_id", ""))):
			known_stolen_count += 1
	forecast["stolen_count"] = known_stolen_count
	var nearest_distance := 999
	for entity in simulated_state.board.entities:
		var entity_id := str(entity.get("id", ""))
		if known_entity_ids.has(entity_id):
			nearest_distance = mini(
				nearest_distance,
				_distance(entity.get("coord", []), simulated_state.player.get("coord", []))
			)
	forecast["nearest_distance"] = -1 if nearest_distance == 999 else nearest_distance
	var encounter: Dictionary = result.get("encounter", {})
	var contact_entity_id := str(result.get("encounter_entity_id", encounter.get("entity_id", "")))
	if not encounter.is_empty() or not contact_entity_id.is_empty():
		forecast["will_contact"] = true
		forecast["contact_entity_id"] = contact_entity_id
		forecast["contact_known"] = known_entity_ids.has(contact_entity_id)
		forecast["contact_enemy_id"] = str(
			enemy_ids.get(contact_entity_id, encounter.get("enemy_id", ""))
		)
		forecast["contact_type"] = str(encounter.get("contact_type", ""))
		if not bool(forecast.contact_known):
			forecast["unconfirmed_activity"] = true
	var deployment: Dictionary = result.get("deployment", {})
	var deployed: Array = deployment.get("deployed", [])
	var warnings: Array = deployment.get("warnings", [])
	forecast["deployment_count"] = deployed.size()
	forecast["deployment_warning_count"] = warnings.size()
	if not warnings.is_empty():
		forecast["deployment_direction"] = str(warnings[0].get("direction", "未知"))
	var pressure: Dictionary = result.get("pressure", {})
	forecast["pressure_damage"] = int(pressure.get("damage", 0))
	forecast["threat_level"] = _forecast_threat_level(forecast)
	return forecast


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
	if state.gameplay_version == 2:
		if not state.encounter.is_empty(): return {"success":false,"reason":"先完成当前战斗"}
		if state.board.get_cell(target_coord).get("v2_deep", false) and not state.journey.deep_entered: return {"success":false,"reason":"请先主动确认深入"}
		if state.world_tick == 0 and str(pattern.get("id", "")) != "mx_walk": return {"success":false,"reason":"先抵达教学遭遇，再使用位移"}
	var start_coord: Array = state.player.get("coord", [])
	var movement_preview: Dictionary = MovementResolverScript.preview(
		state.board,
		start_coord,
		target_coord,
		pattern
	)
	if not bool(movement_preview.get("valid", false)):
		return _failure_from_preview(movement_preview)
	if state.gameplay_version == 2 and not state.journey.deep_entered:
		for step in movement_preview.get("path", []):
			if state.board.get_cell(step).get("v2_deep",false): return {"success":false,"reason":"路线经过深入区域，需先确认深入"}
	var ap_cost := int(movement_preview.get("ap_cost", 0))
	var available_ap := int(state.player.get("action_points", 0))
	if ap_cost > available_ap and state.gameplay_version != 2:
		return _failure_from_preview(
			movement_preview,
			"行动力不足：需要%d AP，当前仅%d AP" % [ap_cost, available_ap]
		)
	var destination: Array = movement_preview.get("destination", target_coord)
	var item_rule := {"consume": true, "reason": ""}
	if bool(movement_preview.get("consumes_item", false)):
		var movement_items: Array = state.inventory.get("movement_items", [])
		if consumable_id.is_empty() or consumable_id not in movement_items:
			return _failure_from_preview(movement_preview, "缺少对应移动道具")
		item_rule = ProtocolMapRulesScript.should_consume_movement_item(
			state,
			consumable_id,
			destination
		)

	var pressure_result := PressureSystemScript.apply_action_cost(state, ap_cost)
	if bool(movement_preview.get("consumes_item", false)) and bool(item_rule.consume):
		var movement_items: Array = state.inventory.get("movement_items", [])
		movement_items.erase(consumable_id)
		state.inventory["movement_items"] = movement_items
	var path: Array = movement_preview.get("path", [])
	var path_mode := str(movement_preview.get("path_mode", "trace"))
	var revealed_coords: Array[Array] = []
	if path_mode == "trace":
		for coord in path:
			revealed_coords.append_array(state.board.reveal_around(coord, 1))
	else:
		var destination_for_reveal: Array = movement_preview.get("destination", target_coord)
		revealed_coords.append_array(state.board.reveal_around(destination_for_reveal, 0))
	state.player["coord"] = destination.duplicate()
	state.board.set_cell_flag(destination, "visited", true)
	var destination_cell: Dictionary = state.board.get_cell(destination)
	if "safe" in destination_cell.get("terrain_tags", []):
		state.player["last_safe_coord"] = destination.duplicate()
	var tick_advanced := maxi(0, int(movement_preview.get("world_ticks", 1)))
	state.world_tick += tick_advanced
	var combo_decay := PressureSystemScript.advance_combo_decay(state)
	var applied_noise := int(movement_preview.get("noise", 0))
	var effect_flags: Dictionary = state.inventory.get("run_effect_flags", {})
	if (
		applied_noise > 0
		and SupportSystemScript.get_equipment_effect(state, "first_noise_reduction") > 0
		and not bool(effect_flags.get("trace_dampener_used", false))
	):
		applied_noise = maxi(
			0,
			applied_noise - SupportSystemScript.get_equipment_effect(state, "first_noise_reduction")
		)
		effect_flags["trace_dampener_used"] = true
		state.inventory["run_effect_flags"] = effect_flags
	state.player["last_noise"] = applied_noise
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
	var contract_result := ContractSystemScript.update_reveal_progress(state)
	var extraction_refresh := ExtractionSystemScript.refresh_sites(state)
	var node_result: Dictionary = {}
	if encounter.is_empty():
		node_result = NodeEconomyScript.enter_node(
			state,
			destination,
			Config.cards,
			Config.items,
			Config.equipment,
			Config.pets,
			Config.loot_tables
		)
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
		"pressure": pressure_result,
		"combo_decay": combo_decay,
		"item_consumed": bool(movement_preview.get("consumes_item", false)) and bool(item_rule.consume),
		"item_rule_reason": str(item_rule.reason),
		"noise": applied_noise,
		"encounter_entity_id": str(encounter.get("entity_id", contacted_entity_id)),
		"encounter": encounter,
		"ai": ai_result,
		"deployment": deployment_result,
		"contract": contract_result,
		"extraction_refresh": extraction_refresh,
		"node": node_result,
	}
	return result


static func resolve_extraction_action(
	state: Variant,
	action_id: String,
	site_id: String,
	enemy_catalog: Dictionary,
	movement_catalog: Dictionary
) -> Dictionary:
	if state == null:
		return {"success": false, "reason": "缺少一局状态", "tick_advanced": 0}
	ExtractionSystemScript.refresh_sites(state)
	if action_id == "cancel":
		var cancelled := ExtractionSystemScript.cancel(state)
		return {
			"success": bool(cancelled.get("cancelled", false)),
			"reason": str(cancelled.get("reason", "")),
			"tick_advanced": 0,
			"extraction": cancelled,
		}
	if action_id == "confirm":
		var confirmed := ExtractionSystemScript.confirm(state)
		return {
			"success": bool(confirmed.get("completed", false)),
			"reason": str(confirmed.get("reason", "")),
			"tick_advanced": 0,
			"extraction": confirmed,
		}
	if action_id == "emergency":
		var emergency := ExtractionSystemScript.emergency(state, site_id)
		return {
			"success": bool(emergency.get("completed", false)),
			"reason": str(emergency.get("reason", "")),
			"tick_advanced": 0,
			"extraction": emergency,
		}
	var started: Dictionary = {}
	if action_id == "start":
		started = ExtractionSystemScript.begin(state, site_id)
		if not bool(started.get("started", false)):
			return {
				"success": false,
				"reason": str(started.get("reason", "无法启动撤离")),
				"tick_advanced": 0,
			}
	elif action_id == "wait":
		if str(state.extraction.get("status", "")) not in ["charging", "contested"]:
			return {"success": false, "reason": "当前没有撤离倒计时", "tick_advanced": 0}
		var active_site := ExtractionSystemScript.get_active_site(state)
		if active_site.get("coord", []) != state.player.get("coord", []):
			return {"success": false, "reason": "离开撤离点后无法继续等待", "tick_advanced": 0}
	else:
		return {"success": false, "reason": "未知撤离行动", "tick_advanced": 0}

	state.world_tick += 1
	state.player["last_noise"] = 0
	state.player["last_noise_coord"] = (state.player.get("coord", []) as Array).duplicate()
	var combo_decay := PressureSystemScript.advance_combo_decay(state)
	var ai_result := MapAIControllerScript.resolve_world_tick(
		state,
		enemy_catalog,
		movement_catalog
	)
	var encounter: Dictionary = ai_result.get("encounter", {})
	var deployment_result: Dictionary = {}
	if encounter.is_empty():
		deployment_result = DeploymentDirectorScript.resolve_tick(state, enemy_catalog)
		MapAIControllerScript.refresh_ghost_previews(state, enemy_catalog, movement_catalog)
	var countdown := ExtractionSystemScript.advance_charging_tick(state, encounter)
	var extraction_refresh := ExtractionSystemScript.refresh_sites(state)
	return {
		"success": true,
		"reason": "",
		"tick_advanced": 1,
		"world_tick": int(state.world_tick),
		"started": started,
		"countdown": countdown,
		"combo_decay": combo_decay,
		"ai": ai_result,
		"deployment": deployment_result,
		"encounter": encounter,
		"extraction_refresh": extraction_refresh,
	}


static func resolve_node_teleport(
	state: Variant,
	target_coord: Array,
	enemy_catalog: Dictionary,
	movement_catalog: Dictionary
) -> Dictionary:
	if state == null or target_coord.is_empty():
		return {"success": false, "reason": "传送目标无效", "tick_advanced": 0}
	state.board.set_cell_flag(target_coord, "revealed", true)
	var pattern: Dictionary = (
		movement_catalog.get("mx_anchor_teleport", {}) as Dictionary
	).duplicate(true)
	pattern["consumes_item"] = false
	pattern["requires_revealed_target"] = false
	return resolve_action(
		state,
		pattern,
		target_coord,
		"",
		enemy_catalog,
		movement_catalog
	)


static func _failure_from_preview(preview: Dictionary, reason_override: String = "") -> Dictionary:
	return {
		"success": false,
		"reason": reason_override if not reason_override.is_empty() else str(preview.get("reason", "")),
		"movement": preview,
		"tick_advanced": 0,
	}


static func _forecast_threat_level(forecast: Dictionary) -> String:
	if bool(forecast.get("will_contact", false)):
		return "contact" if bool(forecast.get("contact_known", false)) else "unknown"
	if (
		int(forecast.get("stolen_count", 0)) > 0
		or int(forecast.get("deployment_count", 0)) > 0
		or int(forecast.get("pressure_damage", 0)) > 0
		or int(forecast.get("nearest_distance", -1)) in [0, 1]
	):
		return "danger"
	if (
		int(forecast.get("acted_count", 0)) > 0
		or int(forecast.get("approaching_count", 0)) > 0
		or int(forecast.get("deployment_warning_count", 0)) > 0
	):
		return "watch"
	return "clear"


static func _distance(first: Array, second: Array) -> int:
	if first.size() != 2 or second.size() != 2:
		return 999
	return maxi(
		absi(int(first[0]) - int(second[0])),
		absi(int(first[1]) - int(second[1]))
	)


static func _unique_coords(coords: Array[Array]) -> Array[Array]:
	var output: Array[Array] = []
	var seen := {}
	for coord in coords:
		var key := "%d:%d" % [int(coord[0]), int(coord[1])]
		if not seen.has(key):
			seen[key] = true
			output.append(coord.duplicate())
	return output
