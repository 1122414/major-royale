extends Node
## 成就系统：模因远征使用真实局外档案派生成就，旧版挑战记录继续兼容。

signal achievement_unlocked(id: String)

const SAVE_PATH := "user://achievements.cfg"
const CampusRouteScript := preload("res://src/logic/campus_route.gd")

## difficulty: easy / normal / hard / legendary
const CATALOG := [
	{"id": "first_blood", "name": "初战告捷", "desc": "赢得一场战斗。", "difficulty": "easy"},
	{"id": "deck_builder", "name": "开始构筑", "desc": "牌组达到 10 张。", "difficulty": "easy"},
	{"id": "pressure_3", "name": "压力初现", "desc": "压力圈进度达到 3。", "difficulty": "easy"},
	{"id": "elite_slayer", "name": "精英猎手", "desc": "击败一名精英或 AI Native 敌人。", "difficulty": "normal"},
	{"id": "full_heal", "name": "满血状态", "desc": "在补给点将生命回满。", "difficulty": "normal"},
	{"id": "card_hoarder", "name": "卡牌收藏家", "desc": "牌组达到 15 张。", "difficulty": "normal"},
	{"id": "first_rebuttal", "name": "妙答如流", "desc": "在答辩窗口完成一次精准反驳。", "difficulty": "normal"},
	{"id": "no_spirit_break", "name": "精神不倒", "desc": "通关时精神仍高于 50%。", "difficulty": "hard"},
	{"id": "speed_runner", "name": "急行军", "desc": "在第 10 天内通关。", "difficulty": "hard"},
	{"id": "ai_conqueror", "name": "AI 征服者", "desc": "击败全部 AI Native 敌人类型。", "difficulty": "hard"},
	{"id": "campus_sweep", "name": "五区制霸", "desc": "在同一局击败五区全部 9 名竞争者。", "difficulty": "hard"},
	{"id": "sole_survivor", "name": "唯一上岸者", "desc": "通关终极答辩。", "difficulty": "legendary"},
	{"id": "perfectionist", "name": "完美答辩", "desc": "通关时生命高于 80%。", "difficulty": "legendary"},
	{"id": "all_majors", "name": "全专业通关", "desc": "用 5 个不同专业通关（累计）。", "difficulty": "legendary"},
]

const EXTRACTION_CATALOG := [
	{
		"id": "mx_first_extraction", "category": "expedition", "icon": "◇",
		"name": "首次带出", "desc": "完成第一次成功撤离。", "metric": "successes", "target": 1,
	},
	{
		"id": "mx_stable_operator", "category": "expedition", "icon": "↗",
		"name": "稳定回收员", "desc": "累计成功带出 3 次。", "metric": "successes", "target": 3,
	},
	{
		"id": "mx_field_veteran", "category": "expedition", "icon": "◎",
		"name": "档案常客", "desc": "完成 10 次远征结算。", "metric": "attempts", "target": 10,
	},
	{
		"id": "mx_fast_route", "category": "expedition", "icon": "⚡",
		"name": "抢先离场", "desc": "通过快速撤离成功带出一次。", "metric": "fast_success", "target": 1,
	},
	{
		"id": "mx_first_gear", "category": "archive", "icon": "▣",
		"name": "实体入库", "desc": "仓库中拥有第一件远征装备。", "metric": "warehouse", "target": 1,
	},
	{
		"id": "mx_first_blueprint", "category": "archive", "icon": "⌘",
		"name": "蓝图回收", "desc": "解锁第一张装备蓝图。", "metric": "blueprints", "target": 1,
	},
	{
		"id": "mx_sample_archive", "category": "archive", "icon": "◆",
		"name": "模因归档", "desc": "档案中持有 5 份模因样本。", "metric": "samples", "target": 5,
	},
	{
		"id": "mx_first_pet", "category": "archive", "icon": "◉",
		"name": "元精同行", "desc": "成功带出并收录第一只元精。", "metric": "pets", "target": 1,
	},
	{
		"id": "mx_account_level_3", "category": "mastery", "icon": "△",
		"name": "三级权限", "desc": "回收账号达到 Lv.3。", "metric": "account_level", "target": 3,
	},
	{
		"id": "mx_full_loadout", "category": "mastery", "icon": "▦",
		"name": "三槽就绪", "desc": "同时装配战斗、防护、探索三个装备槽。", "metric": "equipped", "target": 3,
	},
	{
		"id": "mx_insured", "category": "mastery", "icon": "⬡",
		"name": "风险隔离", "desc": "为一件远征装备完成投保。", "metric": "insured", "target": 1,
	},
	{
		"id": "mx_emergency_exit", "category": "mastery", "icon": "!",
		"name": "应急抛载", "desc": "通过应急抛载撤离成功带出一次。", "metric": "emergency_success", "target": 1,
	},
]

var unlocked: Dictionary = {}  # id -> unix time
var cleared_majors: Array[String] = []
var defeated_ai_ids: Array[String] = []
var highest_cleared_difficulty: int = -1
var save_enabled := true


func _ready() -> void:
	load_achievements()


func load_achievements() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked.clear()
	for key in cfg.get_section_keys("unlocked"):
		unlocked[key] = int(cfg.get_value("unlocked", key, 0))
	cleared_majors.clear()
	for m in cfg.get_value("meta", "cleared_majors", []):
		cleared_majors.append(str(m))
	defeated_ai_ids.clear()
	for a in cfg.get_value("meta", "defeated_ai", []):
		defeated_ai_ids.append(str(a))
	highest_cleared_difficulty = clampi(
		int(cfg.get_value("meta", "highest_cleared_difficulty", -1)),
		-1,
		GameState.DIFFICULTY_CATALOG.size() - 1
	)


func save_achievements() -> void:
	if not save_enabled:
		return
	var cfg := ConfigFile.new()
	for id in unlocked:
		cfg.set_value("unlocked", id, unlocked[id])
	cfg.set_value("meta", "cleared_majors", cleared_majors)
	cfg.set_value("meta", "defeated_ai", defeated_ai_ids)
	cfg.set_value("meta", "highest_cleared_difficulty", highest_cleared_difficulty)
	cfg.save(SAVE_PATH)


func is_unlocked(id: String) -> bool:
	return unlocked.has(id)


func unlock(id: String) -> void:
	if unlocked.has(id):
		return
	unlocked[id] = int(Time.get_unix_time_from_system())
	save_achievements()
	achievement_unlocked.emit(id)


func try_after_battle_win(enemy_id: String, was_elite_or_ai: bool) -> void:
	unlock("first_blood")
	if GameState.deck_card_ids.size() >= 10:
		unlock("deck_builder")
	if GameState.deck_card_ids.size() >= 15:
		unlock("card_hoarder")
	if GameState.run_progress >= 3:
		unlock("pressure_3")
	if was_elite_or_ai:
		unlock("elite_slayer")
	if enemy_id in ["ai_interviewer", "paper_reviewer"]:
		if enemy_id not in defeated_ai_ids:
			defeated_ai_ids.append(enemy_id)
			save_achievements()
		if "ai_interviewer" in defeated_ai_ids and "paper_reviewer" in defeated_ai_ids:
			unlock("ai_conqueror")
	if CampusRouteScript.remaining_enemy_ids(GameState.run_enemies_defeated).is_empty():
		unlock("campus_sweep")


func try_after_rest(healed_to_full: bool) -> void:
	if healed_to_full:
		unlock("full_heal")


func try_after_defense_window(outcome: String) -> void:
	if outcome == "perfect":
		unlock("first_rebuttal")


func try_after_clear() -> void:
	if GameState.run_difficulty > highest_cleared_difficulty:
		highest_cleared_difficulty = GameState.run_difficulty
		save_achievements()
	unlock("sole_survivor")
	if GameState.run_spirit >= int(GameState.run_max_spirit * 0.5):
		unlock("no_spirit_break")
	if GameState.day_count <= 10:
		unlock("speed_runner")
	if GameState.run_hp >= int(GameState.run_max_hp * 0.8):
		unlock("perfectionist")
	var mid := GameState.player_major_id
	if mid != "" and mid not in cleared_majors:
		cleared_majors.append(mid)
		save_achievements()
	if cleared_majors.size() >= 5:
		unlock("all_majors")


func get_max_unlocked_difficulty() -> int:
	return clampi(highest_cleared_difficulty + 1, 0, GameState.DIFFICULTY_CATALOG.size() - 1)


func get_by_difficulty(diff: String) -> Array:
	var out := []
	for a in CATALOG:
		if a.difficulty == diff:
			out.append(a)
	return out


func get_extraction_by_category(category: String) -> Array:
	var output := []
	for achievement in EXTRACTION_CATALOG:
		if str(achievement.get("category", "")) == category:
			output.append(achievement)
	return output


func get_extraction_progress(achievement_id: String, profile: Dictionary) -> Dictionary:
	for achievement in EXTRACTION_CATALOG:
		if str(achievement.get("id", "")) != achievement_id:
			continue
		var target := maxi(1, int(achievement.get("target", 1)))
		var raw_value := _extraction_metric_value(profile, str(achievement.get("metric", "")))
		return {
			"current": mini(raw_value, target),
			"raw": raw_value,
			"target": target,
			"complete": raw_value >= target or is_unlocked(achievement_id),
		}
	return {"current": 0, "raw": 0, "target": 1, "complete": false}


func sync_extraction_profile(profile: Dictionary) -> int:
	var newly_unlocked := 0
	for achievement in EXTRACTION_CATALOG:
		var achievement_id := str(achievement.get("id", ""))
		if achievement_id.is_empty() or is_unlocked(achievement_id):
			continue
		if bool(get_extraction_progress(achievement_id, profile).get("complete", false)):
			unlock(achievement_id)
			newly_unlocked += 1
	return newly_unlocked


func get_extraction_unlocked_count() -> int:
	var count := 0
	for achievement in EXTRACTION_CATALOG:
		if is_unlocked(str(achievement.get("id", ""))):
			count += 1
	return count


func _extraction_metric_value(profile: Dictionary, metric: String) -> int:
	var settlements: Dictionary = profile.get("settlements", {})
	match metric:
		"successes":
			return _count_successful_settlements(settlements)
		"attempts":
			return settlements.size()
		"fast_success":
			return _count_successful_method(settlements, "fast")
		"emergency_success":
			return _count_successful_method(settlements, "emergency")
		"warehouse":
			return (profile.get("warehouse", []) as Array).size()
		"blueprints":
			return (profile.get("blueprint_ids", []) as Array).size()
		"samples":
			return maxi(0, int(profile.get("meme_samples", 0)))
		"pets":
			return (profile.get("owned_pet_ids", []) as Array).size()
		"account_level":
			return maxi(1, int(profile.get("account_level", 1)))
		"equipped":
			return (profile.get("equipped_instance_ids", {}) as Dictionary).size()
		"insured":
			var count := 0
			for raw_entry in profile.get("warehouse", []):
				if raw_entry is Dictionary and bool(raw_entry.get("insured", false)):
					count += 1
			return count
	return 0


func _count_successful_settlements(settlements: Dictionary) -> int:
	var count := 0
	for raw_result in settlements.values():
		if raw_result is Dictionary and bool(raw_result.get("success", false)):
			count += 1
	return count


func _count_successful_method(settlements: Dictionary, method: String) -> int:
	var count := 0
	for raw_result in settlements.values():
		if (
			raw_result is Dictionary
			and bool(raw_result.get("success", false))
			and str(raw_result.get("method", "")) == method
		):
			count += 1
	return count
