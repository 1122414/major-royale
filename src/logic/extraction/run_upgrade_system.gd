class_name ExtractionRunUpgradeSystem
extends RefCounted
## 局内经验与三选一成长。全部选择写入 RunState，可保存且不可重复结算。

const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")

const GROWTH_CATALOG := [
	{"id": "max_hp", "name": "缓存扩容", "description": "最大生命+3并回复3点。"},
	{"id": "restore_ap", "name": "行动补给", "description": "恢复2点行动力。"},
	{"id": "reveal", "name": "拓扑扫描", "description": "揭示当前位置周围2格。"},
	{"id": "cargo", "name": "折叠货架", "description": "货物容量+1。"},
	{"id": "delay_deployment", "name": "部署干扰", "description": "下次部署进度后退1。"},
	{"id": "combo_window", "name": "续猎缓存", "description": "连猎续杀窗口+1 Tick。"},
	{"id": "pity_cap", "name": "扩展池底", "description": "保底上限临时+1。"},
	{"id": "script_strength", "name": "高保真复演", "description": "脚本主动复演强度+10%。"},
	{"id": "heat_threshold", "name": "热榜前移", "description": "热榜阈值降低1，最低为4。"},
]


static func create_state() -> Dictionary:
	return {
		"pending_choices": [],
		"queued_level_ups": 0,
		"applied_choice_ids": [],
		"modifiers": {},
		"upgrade_count": 0,
	}


static func sanitize(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var output := create_state()
	var pending = source.get("pending_choices", [])
	if pending is Array:
		for raw_choice in pending:
			if raw_choice is Dictionary:
				output.pending_choices.append((raw_choice as Dictionary).duplicate(true))
	output["queued_level_ups"] = clampi(int(source.get("queued_level_ups", 0)), 0, 32)
	output["applied_choice_ids"] = _unique_strings(source.get("applied_choice_ids", []))
	var modifiers = source.get("modifiers", {})
	output["modifiers"] = (modifiers as Dictionary).duplicate(true) if modifiers is Dictionary else {}
	output["upgrade_count"] = clampi(int(source.get("upgrade_count", 0)), 0, 99)
	return output


static func grant_xp(state: Variant, amount: int, card_catalog: Dictionary) -> Dictionary:
	if state == null or amount <= 0:
		return {"level_ups": 0, "choices": []}
	state.player["run_xp"] = int(state.player.get("run_xp", 0)) + amount
	if state.gameplay_version == 2:
		# v2通过战后选牌与修整升级成长，不再串联另一层升级弹窗。
		return {"level_ups": 0, "choices": []}
	var level_ups := 0
	while int(state.player.run_xp) >= int(state.player.get("next_xp", 30)):
		state.player["run_level"] = int(state.player.get("run_level", 1)) + 1
		var level := int(state.player.run_level)
		state.player["next_xp"] = int(state.player.next_xp) + 22 + level * 6
		state.progression["queued_level_ups"] = int(state.progression.get("queued_level_ups", 0)) + 1
		level_ups += 1
	if state.progression.get("pending_choices", []).is_empty():
		_prepare_next_choices(state, card_catalog)
	return {
		"level_ups": level_ups,
		"level": int(state.player.get("run_level", 1)),
		"next_xp": int(state.player.get("next_xp", 30)),
		"choices": state.progression.get("pending_choices", []).duplicate(true),
	}


static func apply_choice(state: Variant, choice_id: String, card_catalog: Dictionary) -> Dictionary:
	if state == null:
		return {"applied": false, "reason": "缺少一局状态"}
	var choices: Array = state.progression.get("pending_choices", [])
	var selected: Dictionary = {}
	for choice in choices:
		if str(choice.get("id", "")) == choice_id:
			selected = (choice as Dictionary).duplicate(true)
			break
	if selected.is_empty():
		return {"applied": false, "reason": "成长选项无效"}
	if choice_id in state.progression.get("applied_choice_ids", []):
		return {"applied": false, "reason": "成长已结算"}
	match str(selected.get("type", "")):
		"card_upgrade":
			var deck_index := int(selected.get("deck_index", -1))
			var upgraded: Array = state.inventory.get("upgraded_indices", [])
			if deck_index < 0 or deck_index >= state.inventory.get("deck", []).size() or deck_index in upgraded:
				return {"applied": false, "reason": "卡牌不可重复升级"}
			upgraded.append(deck_index)
			upgraded.sort()
			state.inventory["upgraded_indices"] = upgraded
		"growth":
			_apply_growth(state, str(selected.get("growth_id", "")))
		_:
			return {"applied": false, "reason": "未知成长类型"}
	var applied: Array = state.progression.get("applied_choice_ids", [])
	applied.append(choice_id)
	state.progression["applied_choice_ids"] = applied
	state.progression["upgrade_count"] = int(state.progression.get("upgrade_count", 0)) + 1
	state.progression["pending_choices"] = []
	state.progression["queued_level_ups"] = maxi(
		0,
		int(state.progression.get("queued_level_ups", 0)) - 1
	)
	_prepare_next_choices(state, card_catalog)
	return {
		"applied": true,
		"choice": selected,
		"next_choices": state.progression.get("pending_choices", []).duplicate(true),
	}


static func _prepare_next_choices(state: Variant, card_catalog: Dictionary) -> void:
	if int(state.progression.get("queued_level_ups", 0)) <= 0:
		return
	var serial := int(state.progression.get("upgrade_count", 0))
	var choices: Array[Dictionary] = []
	var card_choice := _card_upgrade_choice(state, card_catalog, serial)
	if not card_choice.is_empty():
		choices.append(card_choice)
	var growths := _available_growths(state)
	var rng: RandomNumberGenerator = state.make_rng("run_upgrade_choices", serial)
	while choices.size() < 3 and not growths.is_empty():
		var index := rng.randi_range(0, growths.size() - 1)
		var growth: Dictionary = growths.pop_at(index)
		choices.append({
			"id": "growth:%s:%d" % [str(growth.id), serial],
			"type": "growth",
			"growth_id": str(growth.id),
			"name": str(growth.name),
			"description": str(growth.description),
		})
	state.progression["pending_choices"] = choices


static func _card_upgrade_choice(state: Variant, card_catalog: Dictionary, serial: int) -> Dictionary:
	var deck: Array = state.inventory.get("deck", [])
	var upgraded: Array = state.inventory.get("upgraded_indices", [])
	var candidates: Array[int] = []
	for index in deck.size():
		var card_id := str(deck[index])
		var card: Resource = card_catalog.get(card_id) as Resource
		if index not in upgraded and card != null and not card.upgrade_data.is_empty():
			candidates.append(index)
	if candidates.is_empty():
		return {}
	var rng: RandomNumberGenerator = state.make_rng("run_upgrade_card", serial)
	var deck_index := candidates[rng.randi_range(0, candidates.size() - 1)]
	var card: Resource = card_catalog.get(str(deck[deck_index])) as Resource
	return {
		"id": "card:%d:%d" % [deck_index, serial],
		"type": "card_upgrade",
		"deck_index": deck_index,
		"name": "升级「%s」" % (str(card.name) if card != null else str(deck[deck_index])),
		"description": str(card.upgrade_data.get("description", "显式强化卡牌。")) if card != null else "显式强化卡牌。",
	}


static func _available_growths(state: Variant) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	var applied: Array = state.progression.get("applied_choice_ids", [])
	for raw_growth in GROWTH_CATALOG:
		var growth: Dictionary = raw_growth
		var already_used := false
		for choice_id in applied:
			if str(choice_id).begins_with("growth:%s:" % str(growth.id)):
				already_used = true
				break
		if not already_used:
			output.append(growth.duplicate(true))
	return output


static func _apply_growth(state: Variant, growth_id: String) -> void:
	var modifiers: Dictionary = state.progression.get("modifiers", {})
	match growth_id:
		"max_hp":
			state.player["max_hp"] = int(state.player.get("max_hp", 72)) + 3
			state.player["hp"] = mini(int(state.player.max_hp), int(state.player.get("hp", 0)) + 3)
		"restore_ap":
			PressureSystemScript.restore_action_points(state, 2)
		"reveal":
			state.board.reveal_around(state.player.get("coord", []), 2)
		"cargo":
			state.inventory["cargo_capacity"] = mini(12, int(state.inventory.get("cargo_capacity", 6)) + 1)
		"delay_deployment":
			state.hunt["deployment_progress"] = maxi(0, int(state.hunt.get("deployment_progress", 0)) - 1)
		"combo_window":
			modifiers["combo_window_bonus"] = int(modifiers.get("combo_window_bonus", 0)) + 1
		"pity_cap":
			state.protocol["pity_cap"] = mini(9, int(state.protocol.get("pity_cap", 6)) + 1)
		"script_strength":
			state.protocol["script_strength"] = mini(100, int(state.protocol.get("script_strength", 60)) + 10)
		"heat_threshold":
			state.protocol["heat_threshold"] = maxi(4, int(state.protocol.get("heat_threshold", 5)) - 1)
	state.progression["modifiers"] = modifiers


static func _unique_strings(value: Variant) -> Array[String]:
	var output: Array[String] = []
	if value is not Array:
		return output
	for raw_value in value:
		var normalized := str(raw_value).left(128)
		if not normalized.is_empty() and normalized not in output:
			output.append(normalized)
	return output
