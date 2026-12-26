extends Node
## 全局游戏状态：当前运行、玩家数据、场景栈。

const PotionCatalogScript := preload("res://src/logic/potion.gd")
const CardUpgradeScript := preload("res://src/logic/card_upgrade.gd")
const SkyCityScript := preload("res://src/logic/extraction/sky_city.gd")
const ExtractionRunStateScript := preload("res://src/logic/extraction/extraction_run_state.gd")
const ExtractionSaveStoreScript := preload("res://src/logic/extraction/extraction_save_store.gd")
const ExtractionBoardGeneratorScript := preload("res://src/logic/extraction/board_generator.gd")
const ExtractionDeploymentDirectorScript := preload("res://src/logic/extraction/deployment_director.gd")
const ExtractionMapAIControllerScript := preload("res://src/logic/extraction/map_ai_controller.gd")
const EncounterContextScript := preload("res://src/logic/extraction/encounter_context.gd")
const ExtractionBattleResultScript := preload("res://src/logic/extraction/battle_result.gd")
const ExtractionEncounterBridgeScript := preload("res://src/logic/extraction/encounter_bridge.gd")
const ExtractionRunUpgradeSystemScript := preload("res://src/logic/extraction/run_upgrade_system.gd")
const ExtractionContractSystemScript := preload("res://src/logic/extraction/contract_system.gd")
const ExtractionNodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const ExtractionWorldTurnResolverScript := preload("res://src/logic/extraction/world_turn_resolver.gd")
const ExtractionSupportSystemScript := preload("res://src/logic/extraction/support_system.gd")
const ExtractionBehaviorLogScript := preload("res://src/logic/extraction/behavior_log.gd")

enum Screen {
	MENU,
	MAJOR_SELECT,
	WORLD_SELECT,
	CAMPUS_EXPLORE,
	VERSION_LOOP_EXPLORE,
	EXTRACTION_PREP,
	EXTRACTION_ARMORY,
	EXTRACTION_MAP,
	EXTRACTION_SUMMARY,
	BATTLE,
	REWARD,
	SETTINGS,
	RESULT,
	ACHIEVEMENTS,
	RUN_SUMMARY,
	META_PROGRESSION,
}

const RUN_SAVE_VERSION := 5
const MIN_SUPPORTED_RUN_SAVE_VERSION := 1
const POTION_CAPACITY := 3
const MIN_DECK_SIZE := 5
const DEFAULT_WORLD_ID := "campus"
const RUN_SAVE_PATH := "user://run_save.json"
const RUN_SAVE_BACKUP_PATH := "user://run_save.backup.json"
const RUN_SAVE_TEMP_PATH := "user://run_save.tmp.json"
const SAVED_PLAYER_STAT_KEYS := [
	"current_enemy_id",
	"last_campus_hotspot",
	"last_battle_victory",
	"last_enemy_was_ai",
	"last_ending_flag",
	"version_loop_ending_protocol",
]
const STAT_NAMES := ["学识", "体能", "专注", "表达", "创造", "社交", "抗压", "资源"]
const SAVED_META_EFFECT_KEYS := [
	"max_hp",
	"max_spirit",
	"starting_credits",
	"starting_credit_points",
	"opening_draw",
	"opening_shield",
	"opening_resistance",
	"stat_学识",
	"stat_体能",
	"stat_专注",
	"stat_表达",
	"stat_创造",
	"stat_社交",
	"stat_抗压",
	"stat_资源",
	"gold_bonus_percent",
]
const RUN_SEED_MODULUS := 2147483647
const DIFFICULTY_CATALOG := [
	{
		"id": "standard",
		"name": "标准生存",
		"description": "完整规则体验，适合首次上手。",
		"enemy_hp_multiplier": 1.0,
		"enemy_damage_bonus": 0,
		"starting_pressure": 0,
		"action_window_multiplier": 1.0,
		"reward_multiplier": 1.0,
		"campus_healing_multiplier": 1.0,
	},
	{
		"id": "high_pressure",
		"name": "高压答辩",
		"description": "敌人生命 +25%，直接伤害 +2，窗口缩短，校内恢复 -15%，收益 +10%。",
		"enemy_hp_multiplier": 1.25,
		"enemy_damage_bonus": 2,
		"starting_pressure": 0,
		"action_window_multiplier": 0.9,
		"reward_multiplier": 1.1,
		"campus_healing_multiplier": 0.85,
	},
	{
		"id": "closing_circle",
		"name": "红圈收缩",
		"description": "敌人生命 +55%，直接伤害 +5，每战 2 层压力，校内恢复 -35%，收益 +20%。",
		"enemy_hp_multiplier": 1.55,
		"enemy_damage_bonus": 5,
		"starting_pressure": 2,
		"action_window_multiplier": 0.78,
		"reward_multiplier": 1.2,
		"campus_healing_multiplier": 0.65,
	},
	{
		"id": "last_seat",
		"name": "唯一席位",
		"description": "敌人生命 +100%，直接伤害 +8，每战 3 层压力，校内恢复 -50%，收益 +50%。",
		"enemy_hp_multiplier": 2.0,
		"enemy_damage_bonus": 8,
		"starting_pressure": 3,
		"action_window_multiplier": 0.65,
		"reward_multiplier": 1.5,
		"campus_healing_multiplier": 0.5,
	},
]

var current_screen: Screen = Screen.MENU
var settings_return_screen: Screen = Screen.MENU
var current_world_id: String = DEFAULT_WORLD_ID
var player_major_id: String = ""
var player_character_id: String:
	get:
		return player_major_id
	set(value):
		player_major_id = value
var player_stats: Dictionary = {}
var run_progress: int = 0
var world_run_state: Dictionary = {}
var character_run_state: Dictionary = {}

## 一局持久化状态
var run_hp: int = 60
var run_max_hp: int = 60
var run_spirit: int = 100
var run_max_spirit: int = 100
var deck_card_ids: Array[String] = []
var run_upgraded_card_indices: Array[int] = []
var permanent_stats: Dictionary = {}
var pending_buffs: Array[Dictionary] = []  ## [{status_id, stacks}, ...]
var run_relic_ids: Array[String] = []
var run_potion_ids: Array[String] = []
var run_event_flags: Array[String] = []
var run_meta_effects: Dictionary = {}
var run_meta_talent_ids: Array[String] = []
var run_meta_equipment: Dictionary = {}
var credits: int = 120
var credit_points: int = 560
var day_count: int = 1
var last_reward_is_elite: bool = false
var campus_player_position := Vector2(640, 620)
var campus_visited_locations: Array[String] = []

## 通关总结统计
var run_enemies_defeated: Array[Dictionary] = []  ## [{id, name, type}]
var run_battles_won: int = 0
var run_damage_dealt: int = 0
var run_cards_played: int = 0
var run_events_resolved: int = 0
var run_perfect_rebuttals: int = 0
var run_successful_dodges: int = 0
var run_started_at: int = 0
var run_instance_id: String = ""
var run_seed: int = 1
var run_difficulty: int = 0
var extraction_run_state: Variant = null

var _settings_overlay: Control = null
var _settings_previous_pause_state := false
var run_save_enabled := true
var extraction_save_enabled := true
var _extraction_save_store := ExtractionSaveStoreScript.new()


func get_current_world() -> Resource:
	return Config.get_world(current_world_id)


func get_current_character() -> MajorResource:
	return Config.characters.get(player_character_id) as MajorResource


func get_world_run_state_value(state_key: String, default_value: Variant = null) -> Variant:
	return world_run_state.get(state_key, default_value)


func set_world_run_state_value(state_key: String, value: Variant) -> bool:
	var world := get_current_world()
	if world == null or not world.run_state_schema.has(state_key):
		return false
	var next_state := world_run_state.duplicate(true)
	next_state[state_key] = value
	world_run_state = world.sanitize_run_state(next_state)
	return true


func add_world_run_state_int(state_key: String, amount: int) -> int:
	var current_value := int(get_world_run_state_value(state_key, 0))
	if not set_world_run_state_value(state_key, current_value + amount):
		return current_value
	return int(get_world_run_state_value(state_key, current_value))


func get_character_run_state_value(state_key: String, default_value: Variant = null) -> Variant:
	return character_run_state.get(state_key, default_value)


func set_character_run_state_value(state_key: String, value: Variant) -> bool:
	var character := get_current_character()
	if character == null or not character.run_state_schema.has(state_key):
		return false
	var next_state := character_run_state.duplicate(true)
	next_state[state_key] = value
	character_run_state = character.sanitize_run_state(next_state)
	return true


func add_character_run_state_int(state_key: String, amount: int) -> int:
	var current_value := int(get_character_run_state_value(state_key, 0))
	if not set_character_run_state_value(state_key, current_value + amount):
		return current_value
	return int(get_character_run_state_value(state_key, current_value))


func has_run_save() -> bool:
	if not _is_run_save_allowed():
		return false
	return not _read_valid_run_save().is_empty()


func has_extraction_run_save() -> bool:
	if not extraction_save_enabled:
		return false
	return is_extraction_run_resumable(_extraction_save_store.load_state())


func is_extraction_run_resumable(state: Variant) -> bool:
	if state == null:
		return false
	if SkyCityScript.enabled(state):
		if state.dungeon.status == "defeated": return true
		if state.dungeon.status == "complete": return not bool(state.dungeon.get("settled", false))
	if int(state.player.get("hp", 0)) <= 0:
		return false
	return str(state.extraction.get("status", "inactive")) not in ["complete", "failed"]


func start_extraction_run(
	seed_override: int = 0,
	difficulty: int = 0,
	protocol_id: String = "pity",
	contract_id: String = "",
	tester_id: String = "",
	gameplay_version: int = 2,
	dungeon_id: String = ""
) -> Variant:
	current_world_id = "meme_extraction"
	player_character_id = "mimo_extraction"
	run_seed = _normalize_run_seed(seed_override)
	run_difficulty = clampi(difficulty, 0, 2)
	run_started_at = int(Time.get_unix_time_from_system())
	run_instance_id = "%d-%d" % [run_started_at, Time.get_ticks_usec()]
	extraction_run_state = ExtractionRunStateScript.create(
		run_seed,
		run_difficulty,
		protocol_id,
		contract_id if not contract_id.is_empty() else "mx_contract_samples",
		run_instance_id
	)
	ExtractionBehaviorLogScript.set_tester_id(extraction_run_state, tester_id)
	ExtractionContractSystemScript.initialize(extraction_run_state, Config.contracts)
	var extraction_major: Resource = Config.majors.get("mimo_extraction") as Resource
	if extraction_major != null:
		extraction_run_state.inventory["deck"] = extraction_major.starter_deck.duplicate()
		var module_cards := {
			"pity": "mx_missed",
			"record": "mx_record",
			"trending": "mx_en_ne",
		}
		var barrage_index: int = extraction_run_state.inventory.deck.find("mx_barrage")
		if barrage_index >= 0:
			extraction_run_state.inventory.deck[barrage_index] = str(
				module_cards.get(extraction_run_state.protocol_id, "mx_missed")
			)
	if gameplay_version == 2:
		extraction_run_state.gameplay_version = 2
		if extraction_run_state.protocol_id not in ["record", "trending"]:
			extraction_run_state.protocol_id = "record"
		extraction_run_state.hunt["combo"] = 0
		extraction_run_state.inventory["deck"] = load("res://src/logic/extraction/core_v2.gd").STARTERS[extraction_run_state.protocol_id].duplicate()
	# 首局只教一种高级位移；其余协议在实际获得对应道具后再出现。
	extraction_run_state.inventory["movement_items"] = ["mx_acceleration_ticket"]
	extraction_run_state.inventory["battle_potion_ids"] = ["emergency_bandage"]
	ExtractionSupportSystemScript.apply_profile_loadout(
		extraction_run_state,
		MetaProgression.get_extraction_run_loadout()
	)
	if dungeon_id == "sky_city_01":
		SkyCityScript.initialize(extraction_run_state)
	var generation := ensure_extraction_board()
	if not bool(generation.get("valid", false)):
		push_error("模因远征棋盘生成失败: %s" % generation.get("reason", "未知错误"))
	else:
		if not SkyCityScript.enabled(extraction_run_state):
			generation["loadout_map_effects"] = (
				ExtractionSupportSystemScript.apply_starting_map_effects(extraction_run_state)
			)
	current_screen = Screen.EXTRACTION_MAP
	ExtractionBehaviorLogScript.start_run(extraction_run_state)
	save_extraction_checkpoint()
	return extraction_run_state


func ensure_extraction_board(template_id: String = "") -> Dictionary:
	if extraction_run_state == null:
		return {"valid": false, "reason": "缺少模因远征一局状态"}
	if SkyCityScript.enabled(extraction_run_state):
		return {"valid": SkyCityScript.validate(extraction_run_state)}
	if extraction_run_state.gameplay_version == 2:
		var compact = load("res://src/logic/extraction/compact_map.gd")
		return compact.generate(extraction_run_state) if extraction_run_state.board.cells.is_empty() else compact.validate(extraction_run_state.board)
	var generation: Dictionary
	if not extraction_run_state.board.cells.is_empty():
		var topology := ExtractionBoardGeneratorScript.ensure_full_topology(extraction_run_state)
		if not bool(topology.get("valid", false)):
			return topology
		generation = ExtractionBoardGeneratorScript.validate_board(extraction_run_state.board)
		generation["topology_migration"] = topology
	else:
		generation = ExtractionBoardGeneratorScript.generate_into_state(
			extraction_run_state,
			Config.map_templates,
			template_id
		)
	if bool(generation.get("valid", false)):
		generation["runtime_content"] = ExtractionBoardGeneratorScript.ensure_runtime_content(
			extraction_run_state
		)
	if (
		bool(generation.get("valid", false))
		and extraction_run_state.board.entities.is_empty()
		and extraction_run_state.defeated_entity_ids.is_empty()
		and extraction_run_state.encounter.is_empty()
	):
		var initial_deployment := ExtractionDeploymentDirectorScript.seed_initial_entities(
			extraction_run_state,
			Config.enemies
		)
		ExtractionMapAIControllerScript.refresh_ghost_previews(
			extraction_run_state,
			Config.enemies,
			Config.movement_patterns
		)
		generation["initial_deployment"] = initial_deployment
	if (
		bool(generation.get("valid", false))
		and "enemy:boss:mx_zero_maintainer" not in extraction_run_state.defeated_entity_ids
	):
		var boss_entity := ExtractionNodeEconomyScript.seed_boss_entity(
			extraction_run_state,
			Config.enemies
		)
		generation["boss_entity_id"] = str(boss_entity.get("id", ""))
		ExtractionMapAIControllerScript.refresh_ghost_previews(
			extraction_run_state,
			Config.enemies,
			Config.movement_patterns
		)
	if (
		bool(generation.get("valid", false))
		and "enemy:elite:mx_nest_master" not in extraction_run_state.defeated_entity_ids
	):
		var elite_entity := ExtractionNodeEconomyScript.seed_elite_guard(
			extraction_run_state,
			Config.enemies
		)
		generation["elite_entity_id"] = str(elite_entity.get("id", ""))
		ExtractionMapAIControllerScript.refresh_ghost_previews(
			extraction_run_state,
			Config.enemies,
			Config.movement_patterns
		)
	return generation


func begin_extraction_encounter(context_data: Dictionary = {}) -> bool:
	if extraction_run_state == null:
		return false
	var source: Dictionary = (
		context_data
		if not context_data.is_empty()
		else extraction_run_state.encounter
	)
	var context: Variant = EncounterContextScript.from_dict(source)
	if context == null:
		return false
	var resuming_same_encounter := (
		str(extraction_run_state.encounter.get("encounter_id", "")) == str(context.encounter_id)
		and str(extraction_run_state.encounter.get("state", "")) == "in_battle"
	)
	extraction_run_state.encounter = context.to_dict()
	extraction_run_state.encounter["state"] = "in_battle"
	if not resuming_same_encounter:
		ExtractionBehaviorLogScript.record_battle_started(
			extraction_run_state,
			extraction_run_state.encounter
		)
	if SkyCityScript.enabled(extraction_run_state):
		run_battles_won = extraction_run_state.defeated_entity_ids.size()
	run_hp = int(extraction_run_state.player.get("hp", 1))
	run_max_hp = int(extraction_run_state.player.get("max_hp", 1))
	run_spirit = 100
	run_max_spirit = 100
	deck_card_ids.assign(extraction_run_state.inventory.get("deck", []))
	run_upgraded_card_indices.assign(extraction_run_state.inventory.get("upgraded_indices", []))
	run_relic_ids.assign(extraction_run_state.inventory.get("relic_ids", []))
	run_potion_ids.assign(extraction_run_state.inventory.get("battle_potion_ids", []))
	permanent_stats.clear()
	pending_buffs.clear()
	run_meta_effects.clear()
	run_meta_talent_ids.clear()
	run_meta_equipment.clear()
	run_seed = extraction_run_state.seed
	run_difficulty = extraction_run_state.difficulty
	run_instance_id = extraction_run_state.run_id
	player_stats["current_enemy_id"] = context.enemy_id
	player_stats["extraction_encounter_id"] = context.encounter_id
	player_stats["last_enemy_was_ai"] = false
	save_extraction_checkpoint()
	change_screen(Screen.BATTLE)
	return true


func complete_extraction_battle(victory: bool, remaining_hp: int, escaped: bool = false) -> Dictionary:
	if extraction_run_state == null:
		return {"applied": false, "reason": "缺少模因远征一局状态"}
	var context: Variant = EncounterContextScript.from_dict(extraction_run_state.encounter)
	if context == null:
		return {"applied": false, "reason": "缺少有效接战上下文"}
	var enemy: Resource = Config.enemies.get(str(context.enemy_id)) as Resource
	var battle_result: Variant = ExtractionBattleResultScript.create(
		context,
		enemy,
		victory,
		remaining_hp
	)
	battle_result.escaped = escaped and extraction_run_state.gameplay_version == 2 and context.enemy_id == "mx_resource_scavenger"
	if battle_result.escaped: battle_result.result_id = context.encounter_id + ":escaped"
	var applied: Dictionary = (SkyCityScript.apply_battle(extraction_run_state, battle_result)
		if SkyCityScript.enabled(extraction_run_state)
		else ExtractionEncounterBridgeScript.apply_battle_result(extraction_run_state, battle_result))
	extraction_run_state.inventory["battle_potion_ids"] = run_potion_ids.duplicate()
	player_stats["last_extraction_battle_result"] = battle_result.to_dict()
	player_stats["last_extraction_apply"] = applied.duplicate(true)
	player_stats["last_battle_victory"] = victory
	run_hp = remaining_hp
	if bool(applied.get("applied", false)):
		ExtractionBehaviorLogScript.record_battle_result(
			extraction_run_state,
			victory,
			battle_result.to_dict()
		)
	save_extraction_checkpoint()
	return applied


func apply_extraction_upgrade(choice_id: String) -> Dictionary:
	if extraction_run_state == null:
		return {"applied": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionRunUpgradeSystemScript.apply_choice(
		extraction_run_state,
		choice_id,
		Config.cards
	)
	if bool(result.get("applied", false)):
		deck_card_ids.assign(extraction_run_state.inventory.get("deck", []))
		run_upgraded_card_indices.assign(
			extraction_run_state.inventory.get("upgraded_indices", [])
		)
		save_extraction_checkpoint()
	return result


func resolve_extraction_action(action_id: String, site_id: String = "") -> Dictionary:
	if extraction_run_state == null:
		return {"success": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		extraction_run_state,
		action_id,
		site_id,
		Config.enemies,
		Config.movement_patterns
	)
	if bool(result.get("success", false)):
		ExtractionBehaviorLogScript.record_extraction_action(
			extraction_run_state,
			action_id,
			result
		)
		save_extraction_checkpoint()
		var encounter: Dictionary = result.get("encounter", {})
		if not encounter.is_empty():
			begin_extraction_encounter(encounter)
	return result


func interact_extraction_node(action_id: String) -> Dictionary:
	if extraction_run_state == null:
		return {"applied": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionNodeEconomyScript.interact_node(
		extraction_run_state,
		extraction_run_state.player.get("coord", []),
		action_id,
		Config.cards
	)
	if bool(result.get("applied", false)):
		ExtractionBehaviorLogScript.record_node(
			extraction_run_state,
			action_id,
			result
		)
		save_extraction_checkpoint()
	return result


func purchase_extraction_offer(offer_id: String) -> Dictionary:
	if extraction_run_state == null:
		return {"purchased": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionNodeEconomyScript.purchase(
		extraction_run_state,
		extraction_run_state.player.get("coord", []),
		offer_id,
		Config.cards,
		Config.items
	)
	if bool(result.get("purchased", false)):
		save_extraction_checkpoint()
	return result


func claim_extraction_node_reward(
	action_id: String,
	cargo_id: String = ""
) -> Dictionary:
	if extraction_run_state == null:
		return {"claimed": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionNodeEconomyScript.claim_pending_reward(
		extraction_run_state,
		action_id,
		cargo_id
	)
	if bool(result.get("claimed", false)):
		save_extraction_checkpoint()
	return result


func claim_extraction_reward_choice(choice_id: String) -> Dictionary:
	if extraction_run_state == null:
		return {"claimed": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionNodeEconomyScript.claim_reward_choice(
		extraction_run_state,
		choice_id,
		Config.cards,
		Config.equipment,
		Config.pets
	)
	if bool(result.get("claimed", false)):
		deck_card_ids.assign(extraction_run_state.inventory.get("deck", []))
		run_relic_ids.assign(extraction_run_state.inventory.get("relic_ids", []))
		save_extraction_checkpoint()
	return result


func use_extraction_node_teleport(target_coord: Array) -> Dictionary:
	if extraction_run_state == null:
		return {"success": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionWorldTurnResolverScript.resolve_node_teleport(
		extraction_run_state,
		target_coord,
		Config.enemies,
		Config.movement_patterns
	)
	if bool(result.get("success", false)):
		ExtractionBehaviorLogScript.record_movement(
			extraction_run_state,
			"mx_node_teleport",
			result
		)
		save_extraction_checkpoint()
		var encounter: Dictionary = result.get("encounter", {})
		if not encounter.is_empty():
			begin_extraction_encounter(encounter)
	return result


func use_extraction_map_item(item_id: String) -> Dictionary:
	if extraction_run_state == null:
		return {"used": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionSupportSystemScript.use_map_item(
		extraction_run_state,
		item_id
	)
	if bool(result.get("used", false)):
		save_extraction_checkpoint()
	return result


func use_extraction_pet_active() -> Dictionary:
	if extraction_run_state == null:
		return {"used": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionSupportSystemScript.use_pet_active(extraction_run_state)
	if bool(result.get("used", false)):
		save_extraction_checkpoint()
	return result


func equip_extraction_cargo_at_safe_house(cargo_id: String) -> Dictionary:
	if extraction_run_state == null:
		return {"equipped": false, "reason": "缺少模因远征一局状态"}
	var result := ExtractionSupportSystemScript.temporary_equip_from_cargo(
		extraction_run_state,
		cargo_id
	)
	if bool(result.get("equipped", false)):
		save_extraction_checkpoint()
	return result


func save_extraction_checkpoint() -> bool:
	if not extraction_save_enabled or extraction_run_state == null:
		return false
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path.begins_with("res://tests/"):
		return false
	return _extraction_save_store.save_state(extraction_run_state)


func resume_extraction_run() -> bool:
	if not extraction_save_enabled:
		return false
	var restored: Variant = _extraction_save_store.load_state()
	if not is_extraction_run_resumable(restored):
		return false
	extraction_run_state = restored
	if not SkyCityScript.enabled(restored) and str(restored.contract.get("type", "")).is_empty():
		ExtractionContractSystemScript.initialize(restored, Config.contracts)
	current_world_id = "meme_extraction"
	player_character_id = "mimo_extraction"
	run_seed = restored.seed
	run_difficulty = restored.difficulty
	run_instance_id = restored.run_id
	var generation := ensure_extraction_board()
	var topology_migration: Dictionary = generation.get("topology_migration", {})
	if bool(topology_migration.get("migrated", false)):
		save_extraction_checkpoint()
	current_screen = Screen.EXTRACTION_MAP
	return true


func clear_extraction_run_save() -> void:
	extraction_run_state = null
	_extraction_save_store.clear()


func resume_saved_run() -> bool:
	if not _is_run_save_allowed():
		return false
	var data := _read_valid_run_save()
	if data.is_empty() or not restore_run_save_snapshot(data):
		return false
	var error := get_tree().change_scene_to_file(_screen_to_path(current_screen))
	return error == OK


func save_run_checkpoint(target_screen: Screen) -> bool:
	if not _is_run_save_allowed() or player_major_id.is_empty():
		return false
	var snapshot := create_run_save_snapshot(target_screen)
	if not is_run_save_snapshot_valid(snapshot):
		push_warning("跳过无效的一局存档快照")
		return false
	return _write_run_save_atomically(snapshot)


func clear_run_save() -> void:
	for path in [RUN_SAVE_PATH, RUN_SAVE_BACKUP_PATH, RUN_SAVE_TEMP_PATH]:
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute_path):
			DirAccess.remove_absolute(absolute_path)


func create_run_save_snapshot(target_screen: Screen) -> Dictionary:
	var snapshot := {
		"version": RUN_SAVE_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"screen": _screen_to_save_name(target_screen),
		"world_id": current_world_id,
		"player_character_id": player_character_id,
		"player_major_id": player_major_id,
		"player_stats": _serializable_player_stats(),
		"world_run_state": world_run_state.duplicate(true),
		"character_run_state": character_run_state.duplicate(true),
		"run_progress": run_progress,
		"run_hp": run_hp,
		"run_max_hp": run_max_hp,
		"run_spirit": run_spirit,
		"run_max_spirit": run_max_spirit,
		"deck_card_ids": deck_card_ids.duplicate(),
		"run_upgraded_card_indices": run_upgraded_card_indices.duplicate(),
		"permanent_stats": permanent_stats.duplicate(true),
		"pending_buffs": pending_buffs.duplicate(true),
		"run_relic_ids": run_relic_ids.duplicate(),
		"run_potion_ids": run_potion_ids.duplicate(),
		"run_event_flags": run_event_flags.duplicate(),
		"run_meta_effects": run_meta_effects.duplicate(true),
		"run_meta_talent_ids": run_meta_talent_ids.duplicate(),
		"run_meta_equipment": run_meta_equipment.duplicate(),
		"credits": credits,
		"credit_points": credit_points,
		"day_count": day_count,
		"last_reward_is_elite": last_reward_is_elite,
		"campus_player_position": [campus_player_position.x, campus_player_position.y],
		"campus_visited_locations": campus_visited_locations.duplicate(),
		"run_enemies_defeated": run_enemies_defeated.duplicate(true),
		"run_battles_won": run_battles_won,
		"run_damage_dealt": run_damage_dealt,
		"run_cards_played": run_cards_played,
		"run_events_resolved": run_events_resolved,
		"run_perfect_rebuttals": run_perfect_rebuttals,
		"run_successful_dodges": run_successful_dodges,
		"run_started_at": run_started_at,
		"run_instance_id": run_instance_id,
		"run_seed": run_seed,
		"run_difficulty": run_difficulty,
	}
	if player_major_id.begins_with("custom_") and Config.majors.has(player_major_id):
		var major: MajorResource = Config.majors[player_major_id]
		snapshot["custom_major"] = {
			"id": major.id,
			"name": major.name,
			"description": major.description,
			"stats": major.stats.duplicate(true),
			"active_skill": major.active_skill.duplicate(true),
			"passive_skill": major.passive_skill.duplicate(true),
			"starter_deck": major.starter_deck.duplicate(),
		}
	return snapshot


func is_run_save_snapshot_valid(data: Dictionary) -> bool:
	var version := int(data.get("version", -1))
	if version < MIN_SUPPORTED_RUN_SAVE_VERSION or version > RUN_SAVE_VERSION:
		return false
	var screen_name := str(data.get("screen", ""))
	if _save_name_to_screen(screen_name) == Screen.MENU:
		return false
	var world_id := str(data.get("world_id", DEFAULT_WORLD_ID))
	var world: Resource = Config.get_world(world_id)
	if world == null:
		return false
	var major_id := str(data.get("player_character_id", data.get("player_major_id", "")))
	if major_id.begins_with("custom_"):
		if world_id != DEFAULT_WORLD_ID:
			return false
		var custom_data = data.get("custom_major")
		if custom_data is not Dictionary or str(custom_data.get("id", "")) != major_id:
			return false
	elif not Config.characters.has(major_id) or not world.has_character(major_id):
		return false
	if data.has("world_run_state") and data.get("world_run_state") is not Dictionary:
		return false
	if data.has("character_run_state") and data.get("character_run_state") is not Dictionary:
		return false
	var saved_player_stats = data.get("player_stats", {})
	if saved_player_stats is not Dictionary:
		return false
	if screen_name in ["battle", "result"]:
		var enemy_id := str(saved_player_stats.get("current_enemy_id", ""))
		if not Config.enemies.has(enemy_id):
			return false
	var saved_deck = data.get("deck_card_ids")
	if saved_deck is not Array or saved_deck.is_empty():
		return false
	for card_id in saved_deck:
		if not Config.cards.has(str(card_id)):
			return false
	var saved_upgrades = data.get("run_upgraded_card_indices", [])
	if saved_upgrades is not Array:
		return false
	var seen_upgrade_indices := {}
	for raw_index in saved_upgrades:
		if raw_index is not int and raw_index is not float:
			return false
		if raw_index is float and raw_index != floorf(raw_index):
			return false
		var upgrade_index := int(raw_index)
		if upgrade_index < 0 or upgrade_index >= saved_deck.size() or seen_upgrade_indices.has(upgrade_index):
			return false
		seen_upgrade_indices[upgrade_index] = true
	var saved_potions = data.get("run_potion_ids", [])
	if saved_potions is not Array or saved_potions.size() > POTION_CAPACITY:
		return false
	for potion_id in saved_potions:
		if not PotionCatalogScript.POTIONS.has(str(potion_id)):
			return false
	if int(data.get("run_max_hp", 0)) <= 0 or int(data.get("run_max_spirit", 0)) <= 0:
		return false
	return true


func restore_run_save_snapshot(data: Dictionary) -> bool:
	if not is_run_save_snapshot_valid(data):
		return false
	_restore_custom_major(data)
	current_world_id = str(data.get("world_id", DEFAULT_WORLD_ID))
	player_character_id = str(data.get("player_character_id", data.get("player_major_id", "")))
	var world: Resource = Config.get_world(current_world_id)
	world_run_state = world.sanitize_run_state(data.get("world_run_state", {}))
	var character := get_current_character()
	character_run_state = character.sanitize_run_state(data.get("character_run_state", {})) if character != null else {}
	player_stats = (data.get("player_stats", {}) as Dictionary).duplicate(true)
	run_progress = maxi(0, int(data.get("run_progress", 0)))
	run_max_hp = maxi(1, int(data.get("run_max_hp", 60)))
	run_hp = clampi(int(data.get("run_hp", run_max_hp)), 0, run_max_hp)
	run_max_spirit = maxi(1, int(data.get("run_max_spirit", 100)))
	run_spirit = clampi(int(data.get("run_spirit", run_max_spirit)), 0, run_max_spirit)
	deck_card_ids.clear()
	for card_id in data.get("deck_card_ids", []):
		deck_card_ids.append(str(card_id))
	run_upgraded_card_indices.clear()
	for raw_index in data.get("run_upgraded_card_indices", []):
		var upgrade_index := int(raw_index)
		if upgrade_index >= 0 and upgrade_index < deck_card_ids.size() and upgrade_index not in run_upgraded_card_indices:
			run_upgraded_card_indices.append(upgrade_index)
	run_upgraded_card_indices.sort()
	permanent_stats = _sanitize_permanent_stats(data.get("permanent_stats", {}))
	pending_buffs.clear()
	for saved_buff in data.get("pending_buffs", []):
		if saved_buff is not Dictionary:
			continue
		var status_id := str(saved_buff.get("status_id", ""))
		if not status_id.is_empty():
			pending_buffs.append({
				"status_id": status_id,
				"stacks": clampi(int(saved_buff.get("stacks", 1)), 1, 99),
			})
	run_relic_ids.clear()
	for relic_id in data.get("run_relic_ids", []):
		var normalized_relic_id := str(relic_id)
		if not normalized_relic_id.is_empty() and normalized_relic_id not in run_relic_ids:
			run_relic_ids.append(normalized_relic_id)
	run_potion_ids.clear()
	for potion_id in data.get("run_potion_ids", []):
		var normalized_potion_id := str(potion_id)
		if PotionCatalogScript.POTIONS.has(normalized_potion_id) and run_potion_ids.size() < POTION_CAPACITY:
			run_potion_ids.append(normalized_potion_id)
	run_event_flags.clear()
	for event_flag in data.get("run_event_flags", []):
		var normalized_flag := str(event_flag).strip_edges()
		if not normalized_flag.is_empty() and normalized_flag.length() <= 64 and normalized_flag not in run_event_flags:
			run_event_flags.append(normalized_flag)
	run_meta_effects = _sanitize_meta_effects(data.get("run_meta_effects", {}))
	run_meta_talent_ids.clear()
	var saved_talent_ids = data.get("run_meta_talent_ids", [])
	if saved_talent_ids is Array:
		for talent_id in saved_talent_ids:
			var normalized_talent_id := str(talent_id)
			if MetaProgression.TALENTS.has(normalized_talent_id) and normalized_talent_id not in run_meta_talent_ids:
				run_meta_talent_ids.append(normalized_talent_id)
	run_meta_equipment.clear()
	var saved_equipment = data.get("run_meta_equipment", {})
	if saved_equipment is Dictionary:
		for slot_id in MetaProgression.EQUIPMENT_SLOTS:
			var equipment_id := str(saved_equipment.get(slot_id, ""))
			if MetaProgression.EQUIPMENT.has(equipment_id):
				var equipment_slot := str(MetaProgression.EQUIPMENT[equipment_id].get("slot", ""))
				if equipment_slot == slot_id:
					run_meta_equipment[slot_id] = equipment_id
	credits = maxi(0, int(data.get("credits", 0)))
	credit_points = maxi(0, int(data.get("credit_points", 0)))
	day_count = maxi(1, int(data.get("day_count", 1)))
	last_reward_is_elite = bool(data.get("last_reward_is_elite", false))
	var saved_position = data.get("campus_player_position", [])
	if saved_position is Array and saved_position.size() == 2:
		campus_player_position = Vector2(float(saved_position[0]), float(saved_position[1]))
	else:
		campus_player_position = Vector2(640, 620)
	campus_visited_locations.clear()
	for location_id in data.get("campus_visited_locations", []):
		var normalized_location_id := str(location_id)
		if not normalized_location_id.is_empty() and normalized_location_id not in campus_visited_locations:
			campus_visited_locations.append(normalized_location_id)
	_restore_defeated_enemies(data.get("run_enemies_defeated", []))
	run_battles_won = maxi(run_enemies_defeated.size(), int(data.get("run_battles_won", 0)))
	run_damage_dealt = maxi(0, int(data.get("run_damage_dealt", 0)))
	run_cards_played = maxi(0, int(data.get("run_cards_played", 0)))
	run_events_resolved = maxi(0, int(data.get("run_events_resolved", 0)))
	run_perfect_rebuttals = maxi(0, int(data.get("run_perfect_rebuttals", 0)))
	run_successful_dodges = maxi(0, int(data.get("run_successful_dodges", 0)))
	run_started_at = maxi(0, int(data.get("run_started_at", 0)))
	run_seed = maxi(1, int(data.get("run_seed", 1)) % RUN_SEED_MODULUS)
	run_difficulty = clampi(int(data.get("run_difficulty", 0)), 0, DIFFICULTY_CATALOG.size() - 1)
	run_instance_id = str(data.get("run_instance_id", "")).strip_edges().left(96)
	if run_instance_id.is_empty():
		run_instance_id = "legacy-%d-%d-%s" % [run_started_at, run_seed, player_major_id]
	current_screen = _save_name_to_screen(str(data.get("screen", "")))
	return current_screen != Screen.MENU


func _serializable_player_stats() -> Dictionary:
	var output := {}
	for key in SAVED_PLAYER_STAT_KEYS:
		if player_stats.has(key):
			output[key] = player_stats[key]
	return output


func _sanitize_permanent_stats(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for stat_name in STAT_NAMES:
		if value.has(stat_name):
			output[stat_name] = clampi(int(value[stat_name]), -20, 100)
	return output


func _sanitize_meta_effects(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for effect_id in SAVED_META_EFFECT_KEYS:
		if value.has(effect_id):
			output[effect_id] = clampi(int(value[effect_id]), 0, 1000)
	return output


func _restore_defeated_enemies(value: Variant) -> void:
	run_enemies_defeated.clear()
	if value is not Array:
		return
	var seen := {}
	for saved_enemy in value:
		if saved_enemy is not Dictionary:
			continue
		var enemy_id := str(saved_enemy.get("id", ""))
		if seen.has(enemy_id) or not Config.enemies.has(enemy_id):
			continue
		var enemy: EnemyResource = Config.enemies[enemy_id]
		run_enemies_defeated.append({
			"id": enemy.id,
			"name": enemy.name,
			"type": enemy.enemy_type,
		})
		seen[enemy_id] = true


func _restore_custom_major(data: Dictionary) -> void:
	var custom_data = data.get("custom_major")
	if custom_data is not Dictionary:
		return
	var major_id := str(data.get("player_major_id", ""))
	if not major_id.begins_with("custom_") or str(custom_data.get("id", "")) != major_id:
		return
	var restored := MajorResource.from_dict(custom_data) as MajorResource
	if restored != null:
		Config.majors[major_id] = restored


func _write_run_save_atomically(data: Dictionary) -> bool:
	var save_path := ProjectSettings.globalize_path(RUN_SAVE_PATH)
	var backup_path := ProjectSettings.globalize_path(RUN_SAVE_BACKUP_PATH)
	var temp_path := ProjectSettings.globalize_path(RUN_SAVE_TEMP_PATH)
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("无法创建一局临时存档：%s" % temp_path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	file.close()

	if FileAccess.file_exists(save_path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		var backup_error := DirAccess.rename_absolute(save_path, backup_path)
		if backup_error != OK:
			DirAccess.remove_absolute(temp_path)
			push_error("无法轮换一局存档备份：%s" % error_string(backup_error))
			return false
	var replace_error := DirAccess.rename_absolute(temp_path, save_path)
	if replace_error == OK:
		return true
	if FileAccess.file_exists(backup_path) and not FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(backup_path, save_path)
	push_error("无法提交一局存档：%s" % error_string(replace_error))
	return false


func _read_valid_run_save() -> Dictionary:
	for path in [RUN_SAVE_PATH, RUN_SAVE_BACKUP_PATH]:
		var data := _read_run_save_file(path)
		if not data.is_empty() and is_run_save_snapshot_valid(data):
			return data
	return {}


func _read_run_save_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	return parsed as Dictionary if parsed is Dictionary else {}


func _is_run_save_allowed() -> bool:
	if not run_save_enabled:
		return false
	var scene := get_tree().current_scene
	return scene == null or not scene.scene_file_path.begins_with("res://tests/")


func _screen_to_save_name(screen: Screen) -> String:
	match screen:
		Screen.CAMPUS_EXPLORE: return "campus_explore"
		Screen.VERSION_LOOP_EXPLORE: return "version_loop_explore"
		Screen.BATTLE: return "battle"
		Screen.REWARD: return "reward"
		Screen.RESULT: return "result"
		Screen.RUN_SUMMARY: return "run_summary"
	return ""


func _save_name_to_screen(screen_name: String) -> Screen:
	match screen_name:
		"campus_explore": return Screen.CAMPUS_EXPLORE
		"version_loop_explore": return Screen.VERSION_LOOP_EXPLORE
		"battle": return Screen.BATTLE
		"reward": return Screen.REWARD
		"result": return Screen.RESULT
		"run_summary": return Screen.RUN_SUMMARY
	return Screen.MENU


func start_run(major_id: String, seed_override: int = 0, difficulty: int = 0, world_id: String = DEFAULT_WORLD_ID) -> void:
	var world: Resource = Config.get_world(world_id)
	if world == null:
		push_error("无法开始游戏，未知世界: %s" % world_id)
		return
	if not world.is_playable():
		push_error("无法开始游戏，世界尚未稳定: %s" % world_id)
		return
	if major_id.begins_with("custom_") and world_id != DEFAULT_WORLD_ID:
		push_error("自定义专业当前仅属于校园世界")
		return
	if not major_id.begins_with("custom_") and not world.has_character(major_id):
		push_error("世界 %s 不包含角色: %s" % [world_id, major_id])
		return
	current_world_id = world_id
	player_character_id = major_id
	player_stats = {}
	world_run_state = world.create_initial_run_state()
	var character := get_current_character()
	character_run_state = character.create_initial_run_state() if character != null else {}
	run_progress = 0
	permanent_stats = {}
	pending_buffs = []
	run_relic_ids.clear()
	run_potion_ids.clear()
	run_upgraded_card_indices.clear()
	run_event_flags.clear()
	run_meta_effects = MetaProgression.get_combined_effects()
	run_meta_talent_ids = MetaProgression.get_equipped_talent_ids()
	run_meta_equipment = MetaProgression.get_equipped_equipment()
	last_reward_is_elite = false
	credits = 120 + get_meta_effect("starting_credits")
	credit_points = 560 + get_meta_effect("starting_credit_points")
	day_count = 1
	campus_player_position = Vector2(640, 620)
	campus_visited_locations.clear()
	run_enemies_defeated.clear()
	run_battles_won = 0
	run_damage_dealt = 0
	run_cards_played = 0
	run_events_resolved = 0
	run_perfect_rebuttals = 0
	run_successful_dodges = 0
	run_started_at = int(Time.get_unix_time_from_system())
	run_instance_id = "%d-%d" % [run_started_at, Time.get_ticks_usec()]
	run_seed = _normalize_run_seed(seed_override)
	run_difficulty = clampi(difficulty, 0, DIFFICULTY_CATALOG.size() - 1)
	_init_run_from_major(major_id)
	current_screen = get_world_exploration_screen(world_id)
	save_run_checkpoint(current_screen)


func get_world_exploration_screen(world_id: String = current_world_id) -> Screen:
	match world_id:
		"version_loop": return Screen.VERSION_LOOP_EXPLORE
		_: return Screen.CAMPUS_EXPLORE


func _normalize_run_seed(seed_override: int) -> int:
	if seed_override != 0:
		return maxi(1, absi(seed_override) % RUN_SEED_MODULUS)
	var generated := int(Time.get_unix_time_from_system()) + Time.get_ticks_usec()
	return maxi(1, generated % RUN_SEED_MODULUS)


func seed_from_text(text: String) -> int:
	var normalized := text.strip_edges()
	if normalized.is_empty():
		return 0
	if not normalized.is_valid_int():
		return -1
	return maxi(1, absi(int(normalized)) % RUN_SEED_MODULUS)


func make_run_rng(stream: String, index: int = 0) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	var value := (run_seed + absi(index) * 1103515245) % RUN_SEED_MODULUS
	for byte in stream.to_utf8_buffer():
		value = (value * 48271 + int(byte) + 1) % RUN_SEED_MODULUS
	rng.seed = maxi(1, value)
	return rng


func get_difficulty_info(difficulty: int = -1) -> Dictionary:
	var index := run_difficulty if difficulty < 0 else difficulty
	index = clampi(index, 0, DIFFICULTY_CATALOG.size() - 1)
	return (DIFFICULTY_CATALOG[index] as Dictionary).duplicate(true)


func get_difficulty_name(difficulty: int = -1) -> String:
	return str(get_difficulty_info(difficulty).get("name", "标准生存"))


func add_relic(relic_id: String) -> void:
	if relic_id.is_empty() or relic_id in run_relic_ids:
		return
	run_relic_ids.append(relic_id)
	# 即时生效类
	if relic_id == "gym_bracelet":
		run_max_hp += 8
		heal_run(8)


func has_relic(relic_id: String) -> bool:
	return relic_id in run_relic_ids


func add_potion(potion_id: String) -> bool:
	if not PotionCatalogScript.POTIONS.has(potion_id) or run_potion_ids.size() >= POTION_CAPACITY:
		return false
	run_potion_ids.append(potion_id)
	return true


func consume_potion(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= run_potion_ids.size():
		return ""
	var potion_id := run_potion_ids[slot_index]
	run_potion_ids.remove_at(slot_index)
	return potion_id


func has_potion_space() -> bool:
	return run_potion_ids.size() < POTION_CAPACITY


func add_event_flag(flag_id: String) -> void:
	var normalized := flag_id.strip_edges()
	if normalized.is_empty() or normalized.length() > 64 or normalized in run_event_flags:
		return
	run_event_flags.append(normalized)


func has_event_flag(flag_id: String) -> bool:
	return flag_id in run_event_flags


func record_enemy_defeat(enemy_id: String, enemy_name: String, enemy_type: String) -> void:
	run_battles_won += 1
	run_enemies_defeated.append({
		"id": enemy_id,
		"name": enemy_name,
		"type": enemy_type,
	})
	last_reward_is_elite = enemy_type in ["elite", "ai_native", "boss"]
	# 资源收益
	var resource_bonus := get_effective_stat("资源")
	var social_bonus := get_effective_stat("社交")
	var credit_gain := 8 + resource_bonus
	var point_gain := 12 + social_bonus
	if last_reward_is_elite:
		credit_gain *= 2
		point_gain *= 2
	if has_relic("mentor_letter"):
		credit_gain = int(credit_gain * 1.5)
		point_gain = int(point_gain * 1.5)
	var reward_multiplier := float(get_difficulty_info().get("reward_multiplier", 1.0))
	credit_gain = int(round(float(credit_gain) * reward_multiplier))
	point_gain = int(round(float(point_gain) * reward_multiplier))
	credits += credit_gain
	credit_points += point_gain
	var was_elite := last_reward_is_elite
	Achievements.try_after_battle_win(enemy_id, was_elite)


func _init_run_from_major(major_id: String) -> void:
	var major: MajorResource = Config.majors[major_id]
	var base_hp := 60 + int(major.stats.get("体能", 5)) * 3
	var base_spirit := 100 + int(major.stats.get("抗压", 5)) * 5
	base_hp += get_meta_effect("max_hp")
	base_spirit += get_meta_effect("max_spirit")
	run_max_hp = base_hp
	run_hp = base_hp
	run_max_spirit = base_spirit
	run_spirit = base_spirit
	deck_card_ids.clear()
	for card_id in major.starter_deck:
		deck_card_ids.append(str(card_id))
	if not major.starter_relic_id.is_empty():
		add_relic(major.starter_relic_id)


func get_effective_stat(stat_name: String) -> int:
	var major: MajorResource = Config.majors[player_major_id]
	var base: int = int(major.stats.get(stat_name, 5))
	return base + int(permanent_stats.get(stat_name, 0)) + get_meta_effect("stat_%s" % stat_name)


func get_meta_effect(effect_id: String) -> int:
	return maxi(0, int(run_meta_effects.get(effect_id, 0)))


func create_battle_player() -> Character:
	if not Config.majors.has(player_major_id):
		push_error("无法创建战斗角色，未知专业: %s" % player_major_id)
		return null

	var major: MajorResource = Config.majors[player_major_id]
	var player := Character.new("player", "玩家", run_max_hp, true)
	player.major_id = player_major_id
	player.max_hp = run_max_hp
	player.hp = clampi(run_hp, 0, run_max_hp)
	player.max_spirit = run_max_spirit
	player.spirit = clampi(run_spirit, 0, run_max_spirit)
	player.gain_shield(get_meta_effect("opening_shield"))
	if get_meta_effect("opening_resistance") > 0:
		player.add_status("resistance", get_meta_effect("opening_resistance"))

	var card_ids: Array = deck_card_ids
	if card_ids.is_empty():
		card_ids = major.starter_deck
	for deck_index in card_ids.size():
		var card_id = card_ids[deck_index]
		var card = Config.cards.get(str(card_id))
		if current_world_id == "meme_extraction" and extraction_run_state != null and extraction_run_state.gameplay_version == 2:
			card = load("res://src/logic/extraction/core_v2.gd").card(card)
		if card != null:
			player.deck.append(
				CardUpgradeScript.create_upgraded(card)
				if deck_index in run_upgraded_card_indices
				else card
			)

	for buff in pending_buffs:
		var status_id := str(buff.get("status_id", ""))
		var stacks := int(buff.get("stacks", 1))
		if status_id == "shield":
			player.gain_shield(stacks)
		else:
			player.add_status(status_id, stacks)
	pending_buffs.clear()

	var enemy_id := str(player_stats.get("current_enemy_id", "unassigned"))
	player.set_rng(make_run_rng("deck:%s" % enemy_id, run_battles_won))
	player.draw_pile = player.deck.duplicate()
	player.shuffle_draw_pile()
	return player


func heal_run(amount: int) -> int:
	var healing_multiplier := float(get_difficulty_info().get("campus_healing_multiplier", 1.0))
	amount = maxi(0, int(round(float(amount) * healing_multiplier)))
	var before := run_hp
	run_hp = mini(run_hp + amount, run_max_hp)
	return run_hp - before


func damage_run(amount: int) -> int:
	var before := run_hp
	run_hp = maxi(run_hp - amount, 0)
	return before - run_hp


func lose_spirit_run(amount: int) -> void:
	run_spirit = clampi(run_spirit - amount, 0, run_max_spirit)


func gain_spirit_run(amount: int) -> void:
	run_spirit = clampi(run_spirit + amount, 0, run_max_spirit)


func add_card_to_deck(card_id: String) -> void:
	if card_id.is_empty() or not Config.cards.has(card_id):
		return
	deck_card_ids.append(card_id)


func is_card_upgraded(deck_index: int) -> bool:
	return deck_index in run_upgraded_card_indices


func upgrade_card_in_deck(deck_index: int) -> bool:
	if deck_index < 0 or deck_index >= deck_card_ids.size() or is_card_upgraded(deck_index):
		return false
	run_upgraded_card_indices.append(deck_index)
	run_upgraded_card_indices.sort()
	return true


func remove_card_from_deck(deck_index: int) -> String:
	if deck_index < 0 or deck_index >= deck_card_ids.size() or deck_card_ids.size() <= MIN_DECK_SIZE:
		return ""
	var removed_card_id := deck_card_ids[deck_index]
	deck_card_ids.remove_at(deck_index)
	var shifted_indices: Array[int] = []
	for upgrade_index in run_upgraded_card_indices:
		if upgrade_index == deck_index:
			continue
		shifted_indices.append(upgrade_index - 1 if upgrade_index > deck_index else upgrade_index)
	run_upgraded_card_indices = shifted_indices
	return removed_card_id


func add_pending_buff(status_id: String, stacks: int) -> void:
	pending_buffs.append({"status_id": status_id, "stacks": stacks})


func sync_from_battle_character(player: Character) -> void:
	if player == null:
		return
	run_hp = player.hp
	run_max_hp = player.max_hp
	run_spirit = player.spirit
	run_max_spirit = player.max_spirit


func change_screen(screen: Screen) -> void:
	if screen == Screen.SETTINGS:
		_open_settings_overlay()
		return
	_dismiss_settings_overlay()
	if screen == Screen.MENU and current_screen == Screen.RUN_SUMMARY:
		clear_run_save()
	current_screen = screen
	if current_world_id == "meme_extraction":
		save_extraction_checkpoint()
	elif _screen_to_save_name(screen) != "":
		save_run_checkpoint(screen)
	var scene_path := _screen_to_path(screen)
	get_tree().change_scene_to_file(scene_path)


func return_from_settings() -> void:
	if is_instance_valid(_settings_overlay):
		var target := settings_return_screen
		_dismiss_settings_overlay()
		current_screen = Screen.MENU if target == Screen.SETTINGS else target
		return
	var target := settings_return_screen
	if target == Screen.SETTINGS:
		target = Screen.MENU
	change_screen(target)


func _open_settings_overlay() -> void:
	if is_instance_valid(_settings_overlay):
		return
	settings_return_screen = current_screen
	var current_scene := get_tree().current_scene
	if current_scene == null:
		current_screen = Screen.SETTINGS
		get_tree().change_scene_to_file(_screen_to_path(Screen.SETTINGS))
		return
	var packed := load("res://src/ui/screens/settings.tscn") as PackedScene
	_settings_overlay = packed.instantiate() as Control
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_settings_overlay.z_index = 1000
	current_scene.add_child(_settings_overlay)
	_settings_previous_pause_state = get_tree().paused
	get_tree().paused = true
	current_screen = Screen.SETTINGS


func _dismiss_settings_overlay() -> void:
	if not is_instance_valid(_settings_overlay):
		_settings_overlay = null
		return
	get_tree().paused = _settings_previous_pause_state
	_settings_overlay.queue_free()
	_settings_overlay = null


func _screen_to_path(screen: Screen) -> String:
	match screen:
		Screen.MENU: return "res://src/ui/screens/menu.tscn"
		Screen.MAJOR_SELECT: return "res://src/ui/screens/major_select.tscn"
		Screen.WORLD_SELECT: return "res://src/ui/screens/world_select.tscn"
		Screen.CAMPUS_EXPLORE: return "res://src/ui/screens/campus_explore.tscn"
		Screen.VERSION_LOOP_EXPLORE: return "res://src/ui/screens/version_loop_explore.tscn"
		Screen.EXTRACTION_PREP: return "res://src/ui/screens/extraction_prep.tscn"
		Screen.EXTRACTION_ARMORY: return "res://src/ui/screens/extraction_armory.tscn"
		Screen.EXTRACTION_MAP:
			if SkyCityScript.enabled(extraction_run_state):
				return "res://src/ui/screens/extraction_summary.tscn" if extraction_run_state.dungeon.status == "complete" else "res://src/ui/screens/sky_city_map.tscn"
			return "res://src/ui/screens/extraction_map.tscn"
		Screen.EXTRACTION_SUMMARY: return "res://src/ui/screens/extraction_summary.tscn"
		Screen.BATTLE: return "res://src/ui/screens/battle.tscn"
		Screen.REWARD: return "res://src/ui/screens/reward.tscn"
		Screen.SETTINGS: return "res://src/ui/screens/settings.tscn"
		Screen.RESULT: return "res://src/ui/screens/result.tscn"
		Screen.ACHIEVEMENTS: return "res://src/ui/screens/achievements.tscn"
		Screen.RUN_SUMMARY: return "res://src/ui/screens/run_summary.tscn"
		Screen.META_PROGRESSION: return "res://src/ui/screens/meta_progression.tscn"
	return "res://src/ui/screens/menu.tscn"
