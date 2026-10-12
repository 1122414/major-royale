class_name ExtractionRunState
extends RefCounted
## 模因远征一局纯数据根状态。任何场景表现都必须从此状态重建。

const SCHEMA_VERSION := 2
const RUN_SEED_MODULUS := 2147483647
const DEFAULT_MAX_HP := 72
const DEFAULT_ACTION_POINTS := 18
const DEFAULT_CARGO_SLOTS := 6
const BoardStateScript := preload("res://src/logic/extraction/board_state.gd")
const CargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const MimoProtocolStateScript := preload("res://src/logic/extraction/mimo_protocol_state.gd")
const RunUpgradeSystemScript := preload("res://src/logic/extraction/run_upgrade_system.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")
const TutorialSystemScript := preload("res://src/logic/extraction/tutorial_system.gd")
const BehaviorLogScript := preload("res://src/logic/extraction/behavior_log.gd")

var schema_version: int = SCHEMA_VERSION
var gameplay_version: int = 1
var dungeon: Dictionary = {}
var journey: Dictionary = {"deep_entered": false, "reward_count": 0, "tutorial_battle_done": false, "deployments": []}
var run_id: String = ""
var seed: int = 1
var difficulty: int = 0
var protocol_id: String = "pity"
var world_tick: int = 0
var board: Variant = BoardStateScript.create_empty()
var player: Dictionary = {}
var hunt: Dictionary = {}
var inventory: Dictionary = {}
var extraction: Dictionary = {}
var contract: Dictionary = {}
var encounter: Dictionary = {}
var protocol: Dictionary = {}
var progression: Dictionary = {}
var defeated_entity_ids: Array[String] = []
var processed_event_ids: Array[String] = []
var processed_battle_result_ids: Array[String] = []


static func create(
	run_seed: int,
	run_difficulty: int = 0,
	starting_protocol_id: String = "pity",
	contract_id: String = "",
	run_id_override: String = ""
) -> Variant:
	var state: Variant = load("res://src/logic/extraction/extraction_run_state.gd").new()
	state.run_id = _sanitize_id(run_id_override, 96)
	state.seed = _normalize_seed(run_seed)
	state.difficulty = clampi(run_difficulty, 0, 2)
	state.protocol_id = _sanitize_protocol(starting_protocol_id)
	state.board = BoardStateScript.create_empty()
	state.player = {
		"coord": [0, 0],
		"last_safe_coord": [0, 0],
		"hp": DEFAULT_MAX_HP,
		"max_hp": DEFAULT_MAX_HP,
		"action_points": DEFAULT_ACTION_POINTS,
		"max_action_points": DEFAULT_ACTION_POINTS,
		"overload_stacks": 0,
		"run_xp": 0,
		"run_level": 1,
		"next_xp": 30,
		"last_noise": 0,
		"last_noise_coord": [0, 0],
	}
	state.hunt = {
		"global": 0,
		"combo": 0,
		"combo_expire_tick": -1,
		"deployment_progress": 0,
		"deployment_warnings": [],
		"next_entity_serial": 1,
	}
	state.inventory = {
		"deck": [],
		"upgraded_indices": [],
		"relic_ids": [],
		"movement_items": [],
		"utility_items": [],
		"battle_potion_ids": [],
		"pending_loot": [],
		"battle_checkpoint": {},
		"local_gold": 0,
		"cargo_capacity": DEFAULT_CARGO_SLOTS,
		"cargo_items": [],
		"next_cargo_serial": 1,
		"shop_inventories": {},
		"pending_node_reward": {},
		"pending_reward_choices": {},
		"equipped_run_gear": {},
		"active_pet_id": "",
		"pet_cooldown_until_tick": 0,
		"run_effect_flags": {},
		"tutorial": TutorialSystemScript.create_state(),
		"run_metrics": BehaviorLogScript.create_metrics(),
	}
	state.extraction = {
		"sites": [],
		"active_site_id": "",
		"remaining_ticks": 0,
		"status": "inactive",
		"method": "",
		"completed_tick": -1,
		"decision_count": 0,
		"history": [],
		"emergency_sacrifice": {},
	}
	state.contract = {
		"id": _sanitize_id(contract_id, 64),
		"type": "",
		"progress": 0,
		"target": 0,
		"completed": false,
		"failed": false,
		"reward": {},
	}
	state.encounter = {}
	state.protocol = MimoProtocolStateScript.create(state.protocol_id)
	state.progression = RunUpgradeSystemScript.create_state()
	if state.protocol_id == "trending":
		state.hunt["combo"] = 1
		state.hunt["combo_expire_tick"] = 4
	return state


static func from_dict(value: Variant) -> Variant:
	if value is not Dictionary:
		return null
	var source: Dictionary = value
	if int(source.get("schema_version", 0)) not in [1, SCHEMA_VERSION]:
		return null
	var contract_source: Dictionary = source.get("contract", {}) if source.get("contract", {}) is Dictionary else {}
	var state: Variant = create(
		int(source.get("seed", 1)),
		int(source.get("difficulty", 0)),
		str(source.get("protocol_id", "pity")),
		str(contract_source.get("id", "")),
		str(source.get("run_id", ""))
	)
	state.gameplay_version = clampi(int(source.get("gameplay_version", 1)), 1, 2)
	var raw_dungeon = source.get("dungeon", {})
	if raw_dungeon is not Dictionary:
		return null
	state.dungeon = raw_dungeon.duplicate(true)
	var raw_journey: Dictionary = source.get("journey", {}) if source.get("journey", {}) is Dictionary else {}
	state.journey = {"deep_entered": bool(raw_journey.get("deep_entered", false)), "reward_count": clampi(int(raw_journey.get("reward_count", 0)), 0, 999), "tutorial_battle_done": bool(raw_journey.get("tutorial_battle_done", false)), "deployments": _sanitize_id_array(raw_journey.get("deployments", []))}
	state.world_tick = clampi(int(source.get("world_tick", 0)), 0, 1000000)
	state.board = BoardStateScript.from_dict(source.get("board", {}))
	state.player = _sanitize_player(source.get("player", {}))
	state.hunt = _sanitize_hunt(source.get("hunt", {}))
	state.inventory = _sanitize_inventory(source.get("inventory", {}))
	if state.gameplay_version == 2:
		var saved_deck = source.get("inventory", {}).get("deck", [])
		state.inventory["deck"] = []
		if saved_deck is Array:
			for id in saved_deck.slice(0, 200):
				var normalized := _sanitize_id(id, 96)
				if not normalized.is_empty(): state.inventory.deck.append(normalized)
	state.extraction = _sanitize_extraction(source.get("extraction", {}))
	state.contract = _sanitize_contract(source.get("contract", {}))
	state.encounter = _sanitize_encounter(source.get("encounter", {}))
	state.protocol = MimoProtocolStateScript.sanitize(source.get("protocol", {}), state.protocol_id)
	state.progression = RunUpgradeSystemScript.sanitize(source.get("progression", {}))
	state.defeated_entity_ids = _sanitize_id_array(source.get("defeated_entity_ids", []))
	state.processed_event_ids = _sanitize_id_array(source.get("processed_event_ids", []))
	state.processed_battle_result_ids = _sanitize_id_array(source.get("processed_battle_result_ids", []))
	return state if state.validate() else null


func to_dict() -> Dictionary:
	return {
		"schema_version": schema_version,
		"gameplay_version": gameplay_version,
		"dungeon": dungeon.duplicate(true),
		"journey": journey.duplicate(true),
		"run_id": run_id,
		"seed": seed,
		"difficulty": difficulty,
		"protocol_id": protocol_id,
		"world_tick": world_tick,
		"board": board.to_dict(),
		"player": player.duplicate(true),
		"hunt": hunt.duplicate(true),
		"inventory": inventory.duplicate(true),
		"extraction": extraction.duplicate(true),
		"contract": contract.duplicate(true),
		"encounter": encounter.duplicate(true),
		"protocol": protocol.duplicate(true),
		"progression": progression.duplicate(true),
		"defeated_entity_ids": defeated_entity_ids.duplicate(),
		"processed_event_ids": processed_event_ids.duplicate(),
		"processed_battle_result_ids": processed_battle_result_ids.duplicate(),
	}


func validate() -> bool:
	return (
		schema_version == SCHEMA_VERSION
		and (dungeon.is_empty() or load("res://src/logic/extraction/sky_city.gd").validate(self))
		and seed > 0
		and difficulty >= 0
		and difficulty <= 2
		and protocol_id in ["pity", "record", "trending"]
			and board != null
			and board.validate()
			and (board.cells.is_empty() or board.has_active_coord(player.get("coord", [])))
		and int(player.get("max_hp", 0)) > 0
		and int(player.get("hp", -1)) >= 0
		and int(player.get("hp", 0)) <= int(player.get("max_hp", 0))
		and int(player.get("max_action_points", 0)) > 0
		and int(hunt.get("global", -1)) >= 0
		and int(hunt.get("global", 101)) <= 100
		and int(hunt.get("combo", -1)) >= 0
			and int(hunt.get("combo", 6)) <= 5
			and int(inventory.get("cargo_capacity", 0)) >= 1
			and CargoSystemScript.used_slots(self) <= int(inventory.get("cargo_capacity", 0))
			and protocol is Dictionary
			and progression is Dictionary
	)


func make_rng(stream: String, index: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	var value := (seed + absi(index) * 1103515245) % RUN_SEED_MODULUS
	for byte in stream.to_utf8_buffer():
		value = (value * 48271 + int(byte) + 1) % RUN_SEED_MODULUS
	rng.seed = maxi(1, value)
	return rng


static func _sanitize_player(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var max_hp := clampi(int(source.get("max_hp", DEFAULT_MAX_HP)), 1, 9999)
	var max_ap := clampi(int(source.get("max_action_points", DEFAULT_ACTION_POINTS)), 1, 99)
	return {
		"coord": BoardStateScript._sanitize_coord(source.get("coord", [0, 0]), 64, 64),
		"last_safe_coord": BoardStateScript._sanitize_coord(
			source.get("last_safe_coord", source.get("coord", [0, 0])),
			64,
			64
		),
		"hp": clampi(int(source.get("hp", max_hp)), 0, max_hp),
		"max_hp": max_hp,
		"action_points": clampi(int(source.get("action_points", max_ap)), 0, max_ap),
		"max_action_points": max_ap,
		"overload_stacks": clampi(int(source.get("overload_stacks", 0)), 0, 999),
		"run_xp": clampi(int(source.get("run_xp", 0)), 0, 999999),
		"run_level": clampi(int(source.get("run_level", 1)), 1, 99),
		"next_xp": clampi(int(source.get("next_xp", 30)), 1, 999999),
		"last_noise": clampi(int(source.get("last_noise", 0)), 0, 99),
		"last_noise_coord": BoardStateScript._sanitize_coord(
			source.get("last_noise_coord", source.get("coord", [0, 0])),
			64,
			64
		),
	}


static func _sanitize_hunt(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	return {
		"global": clampi(int(source.get("global", 0)), 0, 100),
		"combo": clampi(int(source.get("combo", 0)), 0, 5),
		"combo_expire_tick": clampi(int(source.get("combo_expire_tick", -1)), -1, 1000000),
		"deployment_progress": clampi(int(source.get("deployment_progress", 0)), 0, 1000000),
		"deployment_warnings": _sanitize_dict_array(source.get("deployment_warnings", [])),
		"next_entity_serial": clampi(int(source.get("next_entity_serial", 1)), 1, 1000000),
	}


static func _sanitize_inventory(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var equipped = source.get("equipped_run_gear", {})
	var cargo_capacity := clampi(int(source.get("cargo_capacity", DEFAULT_CARGO_SLOTS)), 1, 12)
	var shops = source.get("shop_inventories", {})
	var pending_node_reward = source.get("pending_node_reward", {})
	var pending_reward_choices = source.get("pending_reward_choices", {})
	return {
		"deck": _sanitize_id_array(source.get("deck", [])),
		"upgraded_indices": _sanitize_int_array(source.get("upgraded_indices", []), 0, 999),
		"relic_ids": _sanitize_id_array(source.get("relic_ids", [])),
		"movement_items": _sanitize_id_array(source.get("movement_items", [])),
		"utility_items": _sanitize_id_array(source.get("utility_items", [])),
		"battle_potion_ids": _sanitize_id_array(source.get("battle_potion_ids", [])).slice(0, 3),
		"pending_loot": _sanitize_dict_array(source.get("pending_loot", [])),
		"battle_checkpoint": source.get("battle_checkpoint", {}).duplicate(true) if source.get("battle_checkpoint", {}) is Dictionary else {},
		"local_gold": clampi(int(source.get("local_gold", 0)), 0, 9999999),
		"cargo_capacity": cargo_capacity,
		"cargo_items": CargoSystemScript.sanitize_items(source.get("cargo_items", []), cargo_capacity),
		"next_cargo_serial": clampi(int(source.get("next_cargo_serial", 1)), 1, 1000000),
		"shop_inventories": shops.duplicate(true) if shops is Dictionary else {},
		"pending_node_reward": (
			(pending_node_reward as Dictionary).duplicate(true)
			if pending_node_reward is Dictionary
			else {}
		),
		"pending_reward_choices": (
			(pending_reward_choices as Dictionary).duplicate(true)
			if pending_reward_choices is Dictionary
			else {}
		),
		"equipped_run_gear": SupportSystemScript.sanitize_run_gear(equipped),
		"active_pet_id": _sanitize_id(source.get("active_pet_id", ""), 64),
		"pet_cooldown_until_tick": clampi(
			int(source.get("pet_cooldown_until_tick", 0)),
			0,
			1000000
		),
		"run_effect_flags": (
			(source.get("run_effect_flags", {}) as Dictionary).duplicate(true)
			if source.get("run_effect_flags", {}) is Dictionary
			else {}
		),
		"tutorial": TutorialSystemScript.sanitize(source.get("tutorial", {})),
		"run_metrics": BehaviorLogScript.sanitize_metrics(source.get("run_metrics", {})),
	}


static func _sanitize_extraction(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var status := str(source.get("status", "inactive"))
	if status not in [
		"inactive", "revealed", "charging", "contested",
		"awaiting_confirmation", "complete", "failed",
	]:
		status = "inactive"
	return {
		"sites": _sanitize_dict_array(source.get("sites", [])),
		"active_site_id": _sanitize_id(source.get("active_site_id", ""), 64),
		"remaining_ticks": clampi(int(source.get("remaining_ticks", 0)), 0, 99),
		"status": status,
		"method": _sanitize_id(source.get("method", ""), 32),
		"completed_tick": clampi(int(source.get("completed_tick", -1)), -1, 1000000),
		"decision_count": clampi(int(source.get("decision_count", 0)), 0, 9999),
		"history": _sanitize_dict_array(source.get("history", [])),
		"emergency_sacrifice": CargoSystemScript.normalize_reward(
			source.get("emergency_sacrifice", {})
		),
	}


static func _sanitize_contract(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var target := clampi(int(source.get("target", 0)), 0, 9999)
	return {
		"id": _sanitize_id(source.get("id", ""), 64),
		"type": _sanitize_id(source.get("type", ""), 64),
		"progress": clampi(int(source.get("progress", 0)), 0, target if target > 0 else 9999),
		"target": target,
		"completed": bool(source.get("completed", false)),
		"failed": bool(source.get("failed", false)),
		"reward": (
			(source.get("reward", {}) as Dictionary).duplicate(true)
			if source.get("reward", {}) is Dictionary
			else {}
		),
	}


static func _sanitize_encounter(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


static func _sanitize_id_array(value: Variant) -> Array[String]:
	var output: Array[String] = []
	if value is not Array:
		return output
	for item in value:
		var normalized := _sanitize_id(item, 96)
		if not normalized.is_empty() and normalized not in output:
			output.append(normalized)
	return output


static func _sanitize_int_array(value: Variant, minimum: int, maximum: int) -> Array[int]:
	var output: Array[int] = []
	if value is not Array:
		return output
	for item in value:
		var normalized := clampi(int(item), minimum, maximum)
		if normalized not in output:
			output.append(normalized)
	return output


static func _sanitize_dict_array(value: Variant) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if value is not Array:
		return output
	for item in value:
		if item is Dictionary:
			output.append((item as Dictionary).duplicate(true))
	return output


static func _sanitize_id(value: Variant, max_length: int) -> String:
	return str(value).strip_edges().left(max_length)


static func _sanitize_protocol(value: Variant) -> String:
	var normalized := _sanitize_id(value, 32)
	return normalized if normalized in ["pity", "record", "trending"] else "pity"


static func _normalize_seed(value: int) -> int:
	return maxi(1, absi(value) % RUN_SEED_MODULUS)
