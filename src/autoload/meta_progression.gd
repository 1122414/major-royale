extends Node
## 局外成长档案：保存永久金币，并负责一局结束后的幂等奖励结算。

const ExtractionMetaProfileScript := preload("res://src/logic/extraction/meta_profile.gd")

signal profile_changed

const PROFILE_SAVE_VERSION := 5
const MIN_SUPPORTED_PROFILE_SAVE_VERSION := 1
const PROFILE_SAVE_PATH := "user://meta_progression.json"
const PROFILE_SAVE_BACKUP_PATH := "user://meta_progression.backup.json"
const PROFILE_SAVE_TEMP_PATH := "user://meta_progression.tmp.json"
const MAX_SETTLED_RUNS := 40
const MAX_RECORDED_WORLD_CLEARS := 40
const INITIAL_WORLD_ID := "campus"
const INITIAL_CHARACTER_IDS: Array[String] = ["qixu"]
const WORLD_PROGRESS_CATALOG := {
	"campus": {
		"name": "校园世界",
		"fragment_id": "selection_permission",
		"fragment_name": "筛选许可",
		"unlocks_world_id": "version_loop",
	},
	"version_loop": {
		"name": "版本回环",
		"fragment_id": "hot_update_permission",
		"fragment_name": "热更新权限",
	},
}
const CHARACTER_PROGRESS_CATALOG := {
	"qixu": {"world_id": "version_loop", "name": "祈序"},
	"feilan": {"world_id": "version_loop", "name": "绯澜"},
	"xunji": {"world_id": "version_loop", "name": "循迹"},
	"mimo": {"world_id": "version_loop", "name": "弥默"},
}
const VERSION_LOOP_CORE_CHARACTER_IDS: Array[String] = ["qixu", "feilan", "xunji"]
const WORLD_ENDING_PROTOCOLS := {
	"version_loop": {
		"stable_operation": {
			"name": "继续运营",
			"description": "世界保持稳定，但仍受中枢管理；未来破壁会优先读取稳定接口。",
		},
		"permanent_archive": {
			"name": "永久归档",
			"description": "保留旧版本记忆；未来破壁可读取归档与回滚接口。",
		},
		"open_protocol": {
			"name": "开放协议",
			"description": "向其他世界公开版本规则；未来破壁可读取开放接口与不稳定度。",
		},
	},
}
const TALENT_SLOT_LIMIT := 2
const TALENTS := {
	"healthy_routine": {
		"name": "规律作息",
		"desc": "每局最大生命 +6。",
		"cost": 30,
		"effects": {"max_hp": 6},
	},
	"calm_mind": {
		"name": "稳定心态",
		"desc": "每局最大精神 +10。",
		"cost": 30,
		"effects": {"max_spirit": 10},
	},
	"organized_notes": {
		"name": "笔记归档",
		"desc": "每场战斗开局额外抽 1 张牌。",
		"cost": 45,
		"effects": {"opening_draw": 1},
	},
	"pressure_drill": {
		"name": "抗压演练",
		"desc": "每场战斗开局获得 1 层抗压。",
		"cost": 40,
		"effects": {"opening_resistance": 1},
	},
	"resource_network": {
		"name": "资源人脉",
		"desc": "每局初始学分 +20。",
		"cost": 35,
		"effects": {"starting_credits": 20},
	},
	"emergency_review": {
		"name": "临场复盘",
		"desc": "每场战斗开局获得 4 点护盾。",
		"cost": 35,
		"effects": {"opening_shield": 4},
	},
}
const EQUIPMENT_SLOTS := {
	"tool": "工具",
	"badge": "徽章",
	"keepsake": "纪念品",
}
const EQUIPMENT := {
	"secondhand_laptop": {
		"name": "二手笔记本",
		"desc": "每局初始信用点 +30。",
		"slot": "tool",
		"cost": 25,
		"effects": {"starting_credit_points": 30},
	},
	"graphing_calculator": {
		"name": "图形计算器",
		"desc": "学识永久 +1。",
		"slot": "tool",
		"cost": 45,
		"effects": {"stat_学识": 1},
	},
	"portable_charger": {
		"name": "随身充电宝",
		"desc": "每场战斗开局获得 3 点护盾。",
		"slot": "tool",
		"cost": 35,
		"effects": {"opening_shield": 3},
	},
	"debate_medal": {
		"name": "辩论赛奖牌",
		"desc": "表达永久 +1。",
		"slot": "badge",
		"cost": 45,
		"effects": {"stat_表达": 1},
	},
	"sports_pin": {
		"name": "校队纪念章",
		"desc": "每局最大生命 +5。",
		"slot": "badge",
		"cost": 35,
		"effects": {"max_hp": 5},
	},
	"volunteer_badge": {
		"name": "志愿者徽章",
		"desc": "社交永久 +1。",
		"slot": "badge",
		"cost": 45,
		"effects": {"stat_社交": 1},
	},
	"family_photo": {
		"name": "合影相框",
		"desc": "每局最大精神 +8。",
		"slot": "keepsake",
		"cost": 35,
		"effects": {"max_spirit": 8},
	},
	"lucky_pen": {
		"name": "幸运签字笔",
		"desc": "资源永久 +1。",
		"slot": "keepsake",
		"cost": 45,
		"effects": {"stat_资源": 1},
	},
	"campus_map": {
		"name": "折叠校园图",
		"desc": "每局初始学分 +15。",
		"slot": "keepsake",
		"cost": 30,
		"effects": {"starting_credits": 15},
	},
}
const UPGRADES := {
	"survival_training": {
		"name": "生存训练",
		"desc": "每级使每局最大生命 +3。",
		"max_level": 3,
		"base_cost": 25,
		"cost_step": 20,
		"effects_per_level": {"max_hp": 3},
	},
	"mindset_training": {
		"name": "心态建设",
		"desc": "每级使每局最大精神 +5。",
		"max_level": 3,
		"base_cost": 25,
		"cost_step": 20,
		"effects_per_level": {"max_spirit": 5},
	},
	"resource_planning": {
		"name": "资源规划",
		"desc": "每级使每局初始学分 +10。",
		"max_level": 3,
		"base_cost": 30,
		"cost_step": 20,
		"effects_per_level": {"starting_credits": 10},
	},
	"alumni_network": {
		"name": "校友网络",
		"desc": "每级使局末永久金币收益 +8%。",
		"max_level": 3,
		"base_cost": 35,
		"cost_step": 25,
		"effects_per_level": {"gold_bonus_percent": 8},
	},
}

var gold: int = 0
var settled_runs: Dictionary = {}  ## run_token -> {earned, settled_at}
var unlocked_world_ids: Array[String] = [INITIAL_WORLD_ID]
var collected_fragment_ids: Array[String] = []
var world_clear_counts: Dictionary = {}  ## world_id -> count
var recorded_world_clears: Dictionary = {}  ## run_token -> world_id
var world_character_clear_ids: Dictionary = {}  ## world_id -> Array[character_id]
var world_ending_protocols: Dictionary = {}  ## world_id -> protocol_id
var unlocked_character_ids: Array[String] = INITIAL_CHARACTER_IDS.duplicate()
var unlocked_talent_ids: Array[String] = []
var equipped_talent_ids: Array[String] = []
var owned_equipment_ids: Array[String] = []
var equipped_equipment: Dictionary = {}  ## slot_id -> equipment_id
var upgrade_levels: Dictionary = {}  ## upgrade_id -> level
var extraction_profile: Dictionary = ExtractionMetaProfileScript.create_profile()
var save_enabled := true


func _ready() -> void:
	load_profile()


func get_gold() -> int:
	return gold


func is_world_unlocked(world_id: String) -> bool:
	return world_id in unlocked_world_ids


func get_unlocked_world_ids() -> Array[String]:
	return unlocked_world_ids.duplicate()


func get_world_progress_info(world_id: String) -> Dictionary:
	return (WORLD_PROGRESS_CATALOG.get(world_id, {}) as Dictionary).duplicate(true)


func get_world_clear_count(world_id: String) -> int:
	return maxi(0, int(world_clear_counts.get(world_id, 0)))


func get_world_character_clear_ids(world_id: String) -> Array[String]:
	var output: Array[String] = []
	var saved_ids = world_character_clear_ids.get(world_id, [])
	if saved_ids is not Array:
		return output
	for character_id in saved_ids:
		var normalized_id := str(character_id)
		if CHARACTER_PROGRESS_CATALOG.has(normalized_id) and normalized_id not in output:
			output.append(normalized_id)
	return output


func has_character_cleared_world(world_id: String, character_id: String) -> bool:
	return character_id in get_world_character_clear_ids(world_id)


func get_world_ending_protocol(world_id: String) -> String:
	return str(world_ending_protocols.get(world_id, ""))


func get_world_ending_info(world_id: String) -> Dictionary:
	var protocol_id := get_world_ending_protocol(world_id)
	var world_protocols = WORLD_ENDING_PROTOCOLS.get(world_id, {}) as Dictionary
	var info: Dictionary = world_protocols.get(protocol_id, {})
	return info.duplicate(true)


func set_world_ending_protocol(world_id: String, protocol_id: String) -> bool:
	var world_protocols = WORLD_ENDING_PROTOCOLS.get(world_id, {}) as Dictionary
	if not world_protocols.has(protocol_id):
		return false
	world_ending_protocols[world_id] = protocol_id
	save_profile()
	profile_changed.emit()
	return true


func is_character_unlocked(character_id: String) -> bool:
	if not CHARACTER_PROGRESS_CATALOG.has(character_id):
		return true
	return character_id in unlocked_character_ids


func get_unlocked_character_ids(world_id: String = "") -> Array[String]:
	var output: Array[String] = []
	for character_id in unlocked_character_ids:
		var info: Dictionary = CHARACTER_PROGRESS_CATALOG.get(character_id, {})
		if world_id.is_empty() or str(info.get("world_id", "")) == world_id:
			output.append(character_id)
	return output


func discover_character(character_id: String) -> bool:
	if not CHARACTER_PROGRESS_CATALOG.has(character_id) or character_id in unlocked_character_ids:
		return false
	unlocked_character_ids.append(character_id)
	save_profile()
	profile_changed.emit()
	return true


func has_fragment(fragment_id: String) -> bool:
	return fragment_id in collected_fragment_ids


func get_collected_fragment_ids() -> Array[String]:
	return collected_fragment_ids.duplicate()


func record_world_clear(world_id: String = GameState.current_world_id) -> Dictionary:
	var world_info: Dictionary = WORLD_PROGRESS_CATALOG.get(world_id, {})
	if world_info.is_empty():
		return {}
	var run_token := GameState.run_instance_id
	if run_token.is_empty():
		run_token = _make_run_token(GameState.run_started_at, GameState.run_seed, GameState.player_character_id)
	if recorded_world_clears.has(run_token):
		return {
			"world_id": world_id,
			"already_recorded": true,
			"new_fragment": false,
			"unlocked_world_id": "",
			"new_character_id": "",
		}

	var fragment_id := str(world_info.get("fragment_id", ""))
	var new_fragment := not fragment_id.is_empty() and fragment_id not in collected_fragment_ids
	if new_fragment:
		collected_fragment_ids.append(fragment_id)
	var unlock_world_id := str(world_info.get("unlocks_world_id", ""))
	var unlocked_world_id := ""
	if not unlock_world_id.is_empty() and unlock_world_id not in unlocked_world_ids:
		unlocked_world_ids.append(unlock_world_id)
		unlocked_world_id = unlock_world_id
	world_clear_counts[world_id] = get_world_clear_count(world_id) + 1
	recorded_world_clears[run_token] = world_id
	var newly_recorded_character_id := _record_character_world_clear(world_id, GameState.player_character_id)
	var newly_unlocked_character_id := ""
	if world_id == "version_loop" and _has_completed_version_loop_core_characters():
		if discover_character("mimo"):
			newly_unlocked_character_id = "mimo"
	_trim_recorded_world_clears()
	save_profile()
	profile_changed.emit()
	return {
		"world_id": world_id,
		"world_name": str(world_info.get("name", world_id)),
		"fragment_id": fragment_id,
		"fragment_name": str(world_info.get("fragment_name", fragment_id)),
		"new_fragment": new_fragment,
		"unlocked_world_id": unlocked_world_id,
		"cleared_character_id": newly_recorded_character_id,
		"new_character_id": newly_unlocked_character_id,
		"already_recorded": false,
	}


func _record_character_world_clear(world_id: String, character_id: String) -> String:
	var character_info = CHARACTER_PROGRESS_CATALOG.get(character_id, {}) as Dictionary
	if str(character_info.get("world_id", "")) != world_id:
		return ""
	var recorded_ids := get_world_character_clear_ids(world_id)
	if character_id in recorded_ids:
		return ""
	recorded_ids.append(character_id)
	world_character_clear_ids[world_id] = recorded_ids
	return character_id


func _has_completed_version_loop_core_characters() -> bool:
	var cleared_ids := get_world_character_clear_ids("version_loop")
	for character_id in VERSION_LOOP_CORE_CHARACTER_IDS:
		if character_id not in cleared_ids:
			return false
	return true


func grant_gold(amount: int) -> int:
	var granted := maxi(0, amount)
	if granted == 0:
		return 0
	gold += granted
	save_profile()
	profile_changed.emit()
	return granted


func can_afford(amount: int) -> bool:
	return amount >= 0 and gold >= amount


func spend_gold(amount: int) -> bool:
	if amount < 0 or not can_afford(amount):
		return false
	if amount == 0:
		return true
	gold -= amount
	save_profile()
	profile_changed.emit()
	return true


func get_talent_info(talent_id: String) -> Dictionary:
	return (TALENTS.get(talent_id, {}) as Dictionary).duplicate(true)


func get_talent_ids() -> Array[String]:
	var output: Array[String] = []
	for talent_id in TALENTS:
		output.append(str(talent_id))
	return output


func is_talent_unlocked(talent_id: String) -> bool:
	return talent_id in unlocked_talent_ids


func is_talent_equipped(talent_id: String) -> bool:
	return talent_id in equipped_talent_ids


func purchase_talent(talent_id: String) -> bool:
	if not TALENTS.has(talent_id) or is_talent_unlocked(talent_id):
		return false
	var cost := maxi(0, int(TALENTS[talent_id].get("cost", 0)))
	if not can_afford(cost):
		return false
	gold -= cost
	unlocked_talent_ids.append(talent_id)
	save_profile()
	profile_changed.emit()
	return true


func equip_talent(talent_id: String) -> bool:
	if not is_talent_unlocked(talent_id):
		return false
	if is_talent_equipped(talent_id):
		return true
	if equipped_talent_ids.size() >= TALENT_SLOT_LIMIT:
		return false
	equipped_talent_ids.append(talent_id)
	save_profile()
	profile_changed.emit()
	return true


func unequip_talent(talent_id: String) -> bool:
	if not is_talent_equipped(talent_id):
		return false
	equipped_talent_ids.erase(talent_id)
	save_profile()
	profile_changed.emit()
	return true


func get_equipped_talent_ids() -> Array[String]:
	return equipped_talent_ids.duplicate()


func get_equipment_info(equipment_id: String) -> Dictionary:
	return (EQUIPMENT.get(equipment_id, {}) as Dictionary).duplicate(true)


func get_equipment_ids() -> Array[String]:
	var output: Array[String] = []
	for equipment_id in EQUIPMENT:
		output.append(str(equipment_id))
	return output


func is_equipment_owned(equipment_id: String) -> bool:
	return equipment_id in owned_equipment_ids


func purchase_equipment(equipment_id: String) -> bool:
	if not EQUIPMENT.has(equipment_id) or is_equipment_owned(equipment_id):
		return false
	var cost := maxi(0, int(EQUIPMENT[equipment_id].get("cost", 0)))
	if not can_afford(cost):
		return false
	gold -= cost
	owned_equipment_ids.append(equipment_id)
	save_profile()
	profile_changed.emit()
	return true


func equip_equipment(equipment_id: String) -> bool:
	if not is_equipment_owned(equipment_id):
		return false
	var slot_id := str(EQUIPMENT[equipment_id].get("slot", ""))
	if not EQUIPMENT_SLOTS.has(slot_id):
		return false
	equipped_equipment[slot_id] = equipment_id
	save_profile()
	profile_changed.emit()
	return true


func unequip_slot(slot_id: String) -> bool:
	if not equipped_equipment.has(slot_id):
		return false
	equipped_equipment.erase(slot_id)
	save_profile()
	profile_changed.emit()
	return true


func get_owned_equipment_ids() -> Array[String]:
	return owned_equipment_ids.duplicate()


func get_equipped_equipment() -> Dictionary:
	return equipped_equipment.duplicate()


func get_upgrade_info(upgrade_id: String) -> Dictionary:
	return (UPGRADES.get(upgrade_id, {}) as Dictionary).duplicate(true)


func get_upgrade_ids() -> Array[String]:
	var output: Array[String] = []
	for upgrade_id in UPGRADES:
		output.append(str(upgrade_id))
	return output


func get_upgrade_level(upgrade_id: String) -> int:
	if not UPGRADES.has(upgrade_id):
		return 0
	return clampi(
		int(upgrade_levels.get(upgrade_id, 0)),
		0,
		int(UPGRADES[upgrade_id].get("max_level", 0)),
	)


func get_next_upgrade_cost(upgrade_id: String) -> int:
	if not UPGRADES.has(upgrade_id):
		return -1
	var info: Dictionary = UPGRADES[upgrade_id]
	var level := get_upgrade_level(upgrade_id)
	if level >= int(info.get("max_level", 0)):
		return -1
	return int(info.get("base_cost", 0)) + level * int(info.get("cost_step", 0))


func purchase_upgrade(upgrade_id: String) -> bool:
	var cost := get_next_upgrade_cost(upgrade_id)
	if cost < 0 or not can_afford(cost):
		return false
	gold -= cost
	upgrade_levels[upgrade_id] = get_upgrade_level(upgrade_id) + 1
	save_profile()
	profile_changed.emit()
	return true


func get_combined_effects() -> Dictionary:
	var output := {}
	for talent_id in equipped_talent_ids:
		var effects: Dictionary = TALENTS[talent_id].get("effects", {})
		for effect_id in effects:
			output[effect_id] = int(output.get(effect_id, 0)) + int(effects[effect_id])
	for equipment_id in equipped_equipment.values():
		var effects: Dictionary = EQUIPMENT[equipment_id].get("effects", {})
		for effect_id in effects:
			output[effect_id] = int(output.get(effect_id, 0)) + int(effects[effect_id])
	for upgrade_id in UPGRADES:
		var level := get_upgrade_level(upgrade_id)
		var effects: Dictionary = UPGRADES[upgrade_id].get("effects_per_level", {})
		for effect_id in effects:
			output[effect_id] = int(output.get(effect_id, 0)) + int(effects[effect_id]) * level
	return output


func calculate_run_gold(
	battles_won: int,
	events_resolved: int,
	difficulty: int,
	is_clear: bool,
	gold_bonus_percent: int = 0,
) -> int:
	var reward := 4
	reward += maxi(0, battles_won) * 3
	reward += maxi(0, events_resolved)
	reward += maxi(0, difficulty) * 4
	if is_clear:
		reward += 20
	return int(round(float(reward) * (1.0 + float(maxi(0, gold_bonus_percent)) / 100.0)))


func settle_current_run(is_clear: bool) -> Dictionary:
	var run_token := GameState.run_instance_id
	if run_token.is_empty():
		run_token = _make_run_token(
			GameState.run_started_at,
			GameState.run_seed,
			GameState.player_major_id,
		)
	if settled_runs.has(run_token):
		var previous: Dictionary = settled_runs[run_token]
		return {
			"earned": int(previous.get("earned", 0)),
			"balance": gold,
			"already_settled": true,
			"run_token": run_token,
		}

	var earned := calculate_run_gold(
		GameState.run_battles_won,
		GameState.run_events_resolved,
		GameState.run_difficulty,
		is_clear,
		GameState.get_meta_effect("gold_bonus_percent"),
	)
	gold += earned
	settled_runs[run_token] = {
		"earned": earned,
		"settled_at": int(Time.get_unix_time_from_system()),
	}
	_trim_settled_runs()
	save_profile()
	profile_changed.emit()
	return {
		"earned": earned,
		"balance": gold,
		"already_settled": false,
		"run_token": run_token,
	}


func get_extraction_profile_snapshot() -> Dictionary:
	return extraction_profile.duplicate(true)


func get_extraction_recovery_credits() -> int:
	return maxi(0, int(extraction_profile.get("recovery_credits", 0)))


func get_extraction_meme_samples() -> int:
	return maxi(0, int(extraction_profile.get("meme_samples", 0)))


func get_extraction_account_xp() -> int:
	return maxi(0, int(extraction_profile.get("account_xp", 0)))


func get_extraction_account_level() -> int:
	return maxi(1, int(extraction_profile.get("account_level", 1)))


func get_extraction_run_loadout() -> Dictionary:
	return ExtractionMetaProfileScript.create_run_loadout(
		extraction_profile,
		Config.equipment,
		Config.pets
	)


func equip_extraction_instance(instance_id: String) -> Dictionary:
	var result := ExtractionMetaProfileScript.equip_instance(
		extraction_profile,
		instance_id,
		Config.equipment
	)
	if bool(result.get("equipped", false)):
		save_profile()
		profile_changed.emit()
	return result


func unequip_extraction_slot(slot_id: String) -> bool:
	if not ExtractionMetaProfileScript.unequip_slot(extraction_profile, slot_id):
		return false
	save_profile()
	profile_changed.emit()
	return true


func select_extraction_pet(pet_id: String) -> bool:
	if not ExtractionMetaProfileScript.select_pet(extraction_profile, pet_id, Config.pets):
		return false
	save_profile()
	profile_changed.emit()
	return true


func repair_extraction_instance(instance_id: String) -> Dictionary:
	var result := ExtractionMetaProfileScript.repair_instance(
		extraction_profile,
		instance_id,
		Config.equipment
	)
	if bool(result.get("repaired", false)):
		save_profile()
		profile_changed.emit()
	return result


func insure_extraction_instance(instance_id: String) -> Dictionary:
	var result := ExtractionMetaProfileScript.insure_instance(
		extraction_profile,
		instance_id
	)
	if bool(result.get("insured", false)):
		save_profile()
		profile_changed.emit()
	return result


func craft_extraction_equipment(equipment_id: String) -> Dictionary:
	var result := ExtractionMetaProfileScript.craft_equipment(
		extraction_profile,
		equipment_id,
		Config.equipment
	)
	if bool(result.get("crafted", false)):
		save_profile()
		profile_changed.emit()
	return result


func settle_extraction_run(state: Variant, succeeded: bool) -> Dictionary:
	var result := ExtractionMetaProfileScript.settle_run(
		extraction_profile,
		state,
		succeeded,
		Config.equipment,
		Config.pets
	)
	if bool(result.get("settled", false)) and not bool(result.get("already_settled", false)):
		save_profile()
		profile_changed.emit()
	return result


func create_profile_snapshot() -> Dictionary:
	return {
		"version": PROFILE_SAVE_VERSION,
		"gold": gold,
		"settled_runs": settled_runs.duplicate(true),
		"unlocked_world_ids": unlocked_world_ids.duplicate(),
		"collected_fragment_ids": collected_fragment_ids.duplicate(),
		"world_clear_counts": world_clear_counts.duplicate(),
		"recorded_world_clears": recorded_world_clears.duplicate(),
		"world_character_clear_ids": world_character_clear_ids.duplicate(true),
		"world_ending_protocols": world_ending_protocols.duplicate(true),
		"unlocked_character_ids": unlocked_character_ids.duplicate(),
		"unlocked_talent_ids": unlocked_talent_ids.duplicate(),
		"equipped_talent_ids": equipped_talent_ids.duplicate(),
		"owned_equipment_ids": owned_equipment_ids.duplicate(),
		"equipped_equipment": equipped_equipment.duplicate(),
		"upgrade_levels": upgrade_levels.duplicate(),
		"extraction_profile": extraction_profile.duplicate(true),
	}


func restore_profile_snapshot(data: Dictionary) -> bool:
	var version := int(data.get("version", -1))
	if version < MIN_SUPPORTED_PROFILE_SAVE_VERSION or version > PROFILE_SAVE_VERSION:
		return false
	var saved_runs = data.get("settled_runs", {})
	if saved_runs is not Dictionary:
		return false

	gold = clampi(int(data.get("gold", 0)), 0, 999999999)
	settled_runs.clear()
	for token in saved_runs:
		var normalized_token := str(token).strip_edges()
		var entry = saved_runs[token]
		if normalized_token.is_empty() or normalized_token.length() > 160 or entry is not Dictionary:
			continue
		settled_runs[normalized_token] = {
			"earned": clampi(int(entry.get("earned", 0)), 0, 999999),
			"settled_at": maxi(0, int(entry.get("settled_at", 0))),
		}
	unlocked_world_ids = _sanitize_world_id_array(data.get("unlocked_world_ids", [INITIAL_WORLD_ID]))
	if INITIAL_WORLD_ID not in unlocked_world_ids:
		unlocked_world_ids.push_front(INITIAL_WORLD_ID)
	collected_fragment_ids = _sanitize_fragment_id_array(data.get("collected_fragment_ids", []))
	world_clear_counts = _sanitize_world_clear_counts(data.get("world_clear_counts", {}))
	recorded_world_clears = _sanitize_recorded_world_clears(data.get("recorded_world_clears", {}))
	world_character_clear_ids = _sanitize_world_character_clear_ids(data.get("world_character_clear_ids", {}))
	world_ending_protocols = _sanitize_world_ending_protocols(data.get("world_ending_protocols", {}))
	unlocked_character_ids = _sanitize_id_array(data.get("unlocked_character_ids", INITIAL_CHARACTER_IDS), CHARACTER_PROGRESS_CATALOG)
	for character_id in INITIAL_CHARACTER_IDS:
		if character_id not in unlocked_character_ids:
			unlocked_character_ids.append(character_id)
	unlocked_talent_ids = _sanitize_id_array(data.get("unlocked_talent_ids", []), TALENTS)
	equipped_talent_ids.clear()
	for talent_id in _sanitize_id_array(data.get("equipped_talent_ids", []), TALENTS):
		if talent_id in unlocked_talent_ids and equipped_talent_ids.size() < TALENT_SLOT_LIMIT:
			equipped_talent_ids.append(talent_id)
	owned_equipment_ids = _sanitize_id_array(data.get("owned_equipment_ids", []), EQUIPMENT)
	equipped_equipment.clear()
	var saved_equipment = data.get("equipped_equipment", {})
	if saved_equipment is Dictionary:
		for slot_id in EQUIPMENT_SLOTS:
			var equipment_id := str(saved_equipment.get(slot_id, ""))
			if equipment_id in owned_equipment_ids and str(EQUIPMENT[equipment_id].get("slot", "")) == slot_id:
				equipped_equipment[slot_id] = equipment_id
	upgrade_levels.clear()
	var saved_upgrade_levels = data.get("upgrade_levels", {})
	if saved_upgrade_levels is Dictionary:
		for upgrade_id in UPGRADES:
			upgrade_levels[upgrade_id] = clampi(
				int(saved_upgrade_levels.get(upgrade_id, 0)),
				0,
				int(UPGRADES[upgrade_id].get("max_level", 0)),
			)
	extraction_profile = ExtractionMetaProfileScript.sanitize_profile(
		data.get("extraction_profile", {}),
		Config.equipment,
		Config.pets
	)
	_trim_settled_runs()
	_trim_recorded_world_clears()
	profile_changed.emit()
	return true


func reset_profile() -> void:
	gold = 0
	settled_runs.clear()
	unlocked_world_ids = [INITIAL_WORLD_ID]
	collected_fragment_ids.clear()
	world_clear_counts.clear()
	recorded_world_clears.clear()
	world_character_clear_ids.clear()
	world_ending_protocols.clear()
	unlocked_character_ids = INITIAL_CHARACTER_IDS.duplicate()
	unlocked_talent_ids.clear()
	equipped_talent_ids.clear()
	owned_equipment_ids.clear()
	equipped_equipment.clear()
	upgrade_levels.clear()
	extraction_profile = ExtractionMetaProfileScript.create_profile()
	profile_changed.emit()


func load_profile() -> bool:
	for path in [PROFILE_SAVE_PATH, PROFILE_SAVE_BACKUP_PATH]:
		var data := _read_profile_file(path)
		if not data.is_empty() and restore_profile_snapshot(data):
			return true
	return false


func save_profile() -> bool:
	if not save_enabled:
		return false
	return _write_profile_atomically(create_profile_snapshot())


func _make_run_token(started_at: int, seed: int, major_id: String) -> String:
	return "%d:%d:%s" % [maxi(0, started_at), maxi(1, seed), major_id.strip_edges()]


func _sanitize_id_array(value: Variant, catalog: Dictionary) -> Array[String]:
	var output: Array[String] = []
	if value is not Array:
		return output
	for raw_id in value:
		var item_id := str(raw_id)
		if catalog.has(item_id) and item_id not in output:
			output.append(item_id)
	return output


func _sanitize_world_id_array(value: Variant) -> Array[String]:
	return _sanitize_id_array(value, WORLD_PROGRESS_CATALOG)


func _sanitize_fragment_id_array(value: Variant) -> Array[String]:
	var valid_ids := {}
	for world_info in WORLD_PROGRESS_CATALOG.values():
		var fragment_id := str((world_info as Dictionary).get("fragment_id", ""))
		if not fragment_id.is_empty():
			valid_ids[fragment_id] = true
	return _sanitize_id_array(value, valid_ids)


func _sanitize_world_clear_counts(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for world_id in WORLD_PROGRESS_CATALOG:
		if value.has(world_id):
			output[world_id] = clampi(int(value[world_id]), 0, 999999)
	return output


func _sanitize_recorded_world_clears(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for raw_token in value:
		var token := str(raw_token).strip_edges()
		var world_id := str(value[raw_token]).strip_edges()
		if token.is_empty() or token.length() > 160 or not WORLD_PROGRESS_CATALOG.has(world_id):
			continue
		output[token] = world_id
	return output


func _sanitize_world_character_clear_ids(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for world_id in WORLD_PROGRESS_CATALOG:
		var raw_ids = value.get(world_id, [])
		if raw_ids is not Array:
			continue
		var valid_ids: Array[String] = []
		for raw_id in raw_ids:
			var character_id := str(raw_id)
			var character_info = CHARACTER_PROGRESS_CATALOG.get(character_id, {}) as Dictionary
			if str(character_info.get("world_id", "")) == world_id and character_id not in valid_ids:
				valid_ids.append(character_id)
		if not valid_ids.is_empty():
			output[world_id] = valid_ids
	return output


func _sanitize_world_ending_protocols(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for world_id in WORLD_ENDING_PROTOCOLS:
		var protocol_id := str(value.get(world_id, ""))
		var world_protocols = WORLD_ENDING_PROTOCOLS.get(world_id, {}) as Dictionary
		if world_protocols.has(protocol_id):
			output[world_id] = protocol_id
	return output


func _trim_settled_runs() -> void:
	if settled_runs.size() <= MAX_SETTLED_RUNS:
		return
	var ordered: Array = settled_runs.keys()
	ordered.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int(settled_runs[a].get("settled_at", 0)) < int(settled_runs[b].get("settled_at", 0))
	)
	while settled_runs.size() > MAX_SETTLED_RUNS and not ordered.is_empty():
		settled_runs.erase(ordered.pop_front())


func _trim_recorded_world_clears() -> void:
	if recorded_world_clears.size() <= MAX_RECORDED_WORLD_CLEARS:
		return
	var ordered: Array = recorded_world_clears.keys()
	ordered.sort()
	while recorded_world_clears.size() > MAX_RECORDED_WORLD_CLEARS and not ordered.is_empty():
		recorded_world_clears.erase(ordered.pop_front())


func _write_profile_atomically(data: Dictionary) -> bool:
	var save_path := ProjectSettings.globalize_path(PROFILE_SAVE_PATH)
	var backup_path := ProjectSettings.globalize_path(PROFILE_SAVE_BACKUP_PATH)
	var temp_path := ProjectSettings.globalize_path(PROFILE_SAVE_TEMP_PATH)
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("无法创建局外成长临时存档：%s" % temp_path)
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
			push_error("无法轮换局外成长存档备份：%s" % error_string(backup_error))
			return false
	var replace_error := DirAccess.rename_absolute(temp_path, save_path)
	if replace_error == OK:
		return true
	if FileAccess.file_exists(backup_path) and not FileAccess.file_exists(save_path):
		DirAccess.rename_absolute(backup_path, save_path)
	push_error("无法提交局外成长存档：%s" % error_string(replace_error))
	return false


func _read_profile_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed as Dictionary if parsed is Dictionary else {}
