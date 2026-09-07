class_name ExtractionEncounterBridge
extends RefCounted
## 创建接战上下文并将 BattleResult 幂等写回地图状态。

const EncounterContextScript := preload("res://src/logic/extraction/encounter_context.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const RunUpgradeSystemScript := preload("res://src/logic/extraction/run_upgrade_system.gd")
const ContractSystemScript := preload("res://src/logic/extraction/contract_system.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const NodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")


static func begin_encounter(
	state: Variant,
	entity_id: String,
	contact_type: String,
	action_id: String = ""
) -> Dictionary:
	if state == null:
		return {}
	var entity := _find_entity(state.board.entities, entity_id)
	if entity.is_empty():
		return {}
	if not state.encounter.is_empty():
		var pending: Variant = EncounterContextScript.from_dict(state.encounter)
		if pending != null and pending.entity_id == entity_id:
			return pending.to_dict()
		return {}
	var context: Variant = EncounterContextScript.create(state, entity, contact_type, action_id)
	if context == null or not context.validate():
		return {}
	state.encounter = context.to_dict()
	return state.encounter.duplicate(true)


static func apply_battle_result(state: Variant, result: Variant) -> Dictionary:
	if state == null or result == null or not result.validate():
		return {"applied": false, "reason": "战斗结果无效"}
	if result.result_id in state.processed_battle_result_ids:
		return {"applied": false, "already_applied": true, "reason": "结果已经结算"}
	var pending: Variant = EncounterContextScript.from_dict(state.encounter)
	if pending == null or pending.encounter_id != result.encounter_id:
		return {"applied": false, "reason": "战斗结果与当前接战不匹配"}

	state.player["hp"] = clampi(result.player_hp, 0, int(state.player.get("max_hp", 1)))
	var removed_entity: Dictionary = _find_entity(state.board.entities, result.entity_id)
	var recovered_loot: Dictionary = {}
	var pressure_result: Dictionary = {}
	var progression_result: Dictionary = {}
	var contract_result: Dictionary = {}
	var extraction_result: Dictionary = {}
	var node_result: Dictionary = {}
	var drop_result: Dictionary = {}
	if result.escaped and state.gameplay_version == 2:
		_clear_occupied_cell(state.board, removed_entity)
		_remove_entity(state.board.entities, result.entity_id)
		if str(pending.contact_type) == "extraction_contest":
			extraction_result = ExtractionSystemScript.resume_after_contest(state)
	elif result.victory:
		if not removed_entity.is_empty():
			var raw_carried = removed_entity.get("carried_loot", {})
			if raw_carried is Dictionary:
				recovered_loot = raw_carried.duplicate(true)
			_clear_occupied_cell(state.board, removed_entity)
			_remove_entity(state.board.entities, result.entity_id)
		if result.entity_id not in state.defeated_entity_ids:
			state.defeated_entity_ids.append(result.entity_id)
		var enemy: Resource = Config.enemies.get(result.enemy_id) as Resource
		pressure_result = PressureSystemScript.register_effective_kill(state, enemy)
		contract_result = ContractSystemScript.progress_from_enemy(state, enemy)
		progression_result = RunUpgradeSystemScript.grant_xp(
			state,
			result.run_xp,
			Config.cards
		)
		if not result.loot_table_id.is_empty():
			var pending_loot: Array = state.inventory.get("pending_loot", [])
			pending_loot.append({
				"result_id": result.result_id,
				"enemy_id": result.enemy_id,
				"loot_table_id": result.loot_table_id,
				"recovered_loot": recovered_loot,
			})
			state.inventory["pending_loot"] = pending_loot
			drop_result = NodeEconomyScript.queue_reward_choices(
				state,
				result.result_id,
				(
					"boss"
					if enemy != null and str(enemy.enemy_type) == "boss"
					else (
						"elite"
						if enemy != null and str(enemy.enemy_type) == "elite"
						else "battle"
					)
				),
				Config.cards,
				Config.equipment,
				Config.pets,
				state.player.get("coord", [])
			)
		if state.gameplay_version == 2 and not recovered_loot.is_empty():
			var cargo_result: Dictionary = load("res://src/logic/extraction/cargo_system.gd").add_reward(state, recovered_loot)
			if not cargo_result.get("added", false):
				state.inventory.pending_node_reward = {"coord":state.player.coord.duplicate(),"reward":recovered_loot}
			if cargo_result.get("added",false) and str(recovered_loot.get("source", "")) == "key_loot":
				load("res://src/logic/extraction/deployment_director.gd").schedule_v2(state, "key_loot")
		var receipt_gold := SupportSystemScript.get_relic_effect(state, "kill_gold")
		if receipt_gold > 0:
			state.inventory["local_gold"] = int(state.inventory.get("local_gold", 0)) + receipt_gold
		if enemy != null and str(enemy.enemy_type) == "boss":
			extraction_result = ExtractionSystemScript.activate_core_site(state)
		ExtractionSystemScript.refresh_sites(state)
		if str(pending.contact_type) == "extraction_contest":
			extraction_result = ExtractionSystemScript.resume_after_contest(state)
		else:
			node_result = NodeEconomyScript.enter_node(
				state,
				state.player.get("coord", []),
				Config.cards,
				Config.items,
				Config.equipment,
				Config.pets,
				Config.loot_tables
			)
	else:
		state.extraction["status"] = "failed"
	state.processed_battle_result_ids.append(result.result_id)
	state.encounter.clear()
	return {
		"applied": true,
		"already_applied": false,
		"victory": result.victory,
		"removed_entity_id": result.entity_id if result.victory else "",
		"run_xp": result.run_xp,
		"pressure": pressure_result,
		"progression": progression_result,
		"contract": contract_result,
		"extraction": extraction_result,
		"node": node_result,
		"drop": drop_result,
		"loot_table_id": result.loot_table_id,
		"recovered_loot": recovered_loot,
	}


static func _find_entity(entities: Array[Dictionary], entity_id: String) -> Dictionary:
	for entity in entities:
		if str(entity.get("id", "")) == entity_id:
			return entity
	return {}


static func _remove_entity(entities: Array[Dictionary], entity_id: String) -> void:
	for index in range(entities.size() - 1, -1, -1):
		if str(entities[index].get("id", "")) == entity_id:
			entities.remove_at(index)
			return


static func _clear_occupied_cell(board: Variant, entity: Dictionary) -> void:
	var coord: Array = entity.get("coord", [])
	var index: int = board.get_cell_index(coord)
	if index >= 0 and str(board.cells[index].get("occupied_entity_id", "")) == str(entity.get("id", "")):
		board.cells[index]["occupied_entity_id"] = ""
