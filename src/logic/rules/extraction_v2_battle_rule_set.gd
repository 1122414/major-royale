extends "res://src/logic/rules/extraction_battle_rule_set.gd"
## v2规则与v1隔离：双槽效果序列、纯卡牌操作及持久蓄势。
const CORE := preload("res://src/logic/extraction/core_v2.gd")
const LOG := preload("res://src/logic/extraction/behavior_log.gd")
const CARD := preload("res://src/resources/card_resource.gd")
const SUPPORTED := ["damage", "shield", "heal", "buff", "debuff", "status", "draw"]
var slots: Array[Dictionary] = []
var _replaying := false
var _first_replay := true
var _guard_damage := 0
var _marked := false

func on_battle_started(battle) -> void:
	super.on_battle_started(battle)
	battle.max_energy = 3
	battle.energy = 3
	_first_card_discount_ready = false
	_combo_draw_ready = false
	slots.clear()
	_protocol_state["script_slots"] = slots
	_protocol_state["heat"] = 2 if GameState.extraction_run_state.protocol_id == "trending" else 0
	_protocol_state["heat_cap"] = 10
	_protocol_state["record_armed"] = false
	_first_replay = true

func can_use_active_skill(_battle) -> bool:
	return false

func get_active_skill_unavailable_reason(_battle) -> String:
	return "通过手牌完成组合"

func use_active_skill(_battle) -> String:
	return ""

func modify_player_draw(_battle, _amount: int, _override: bool) -> int:
	return 5

func on_player_hand_drawn(battle) -> void:
	var run = GameState.extraction_run_state
	if battle.turn_count == 1 and not bool(run.journey.tutorial_battle_done):
		var required: Array = ["mx_record", "mx_barrage", "mx_repeat"] if run.protocol_id == "record" else ["mx_launch", "mx_fan_discharge"]
		for id in required:
			if battle.player.hand.any(func(c): return c.id == id):
				continue
			var index: int = battle.player.draw_pile.find_custom(func(c): return c.id == id)
			if index >= 0:
				if battle.player.hand.size() >= 5:
					var replace_index: int = battle.player.hand.find_custom(func(c): return c.id not in required)
					battle.player.draw_pile.append(battle.player.hand.pop_at(replace_index))
				battle.player.hand.append(battle.player.draw_pile.pop_at(index))
	LOG.record_play(run, "battle_round", {"round": battle.turn_count, "enemy": str(battle.enemy_resource.id)})

func on_player_turn_started(_battle) -> void:
	_guard_damage = 0
	_trending.on_turn_started()
	_protocol_state["replays_this_turn"] = 0

func on_player_turn_ended(_battle) -> void:
	if bool(_protocol_state.get("preserve_script", false)):
		_protocol_state["preserve_script"] = false
	else:
		slots.clear()

func payload(card: Resource) -> Dictionary:
	if card == null or card.generated or card.effects.is_empty():
		return {}
	var effects: Array = []
	for effect in card.effects:
		if str(effect.type) not in SUPPORTED:
			return {}
		effects.append({"type": str(effect.type), "value": int(effect.value), "target": str(effect.target), "status_id": str(effect.status_id), "status_stacks": int(effect.status_stacks)})
	return {"id": str(card.id), "name": str(card.name), "type": str(card.type), "effects": effects}

func card_problem(_battle, card: Resource) -> String:
	for effect in card.effects:
		match str(effect.type):
			"mx_replay_slot", "mx_replay_all", "mx_script_finisher":
				if slots.is_empty(): return "脚本槽为空：先录制一张牌"
			"mx_merge_script":
				if slots.size() < 2: return "合牌需要两份脚本"
			"mx_record_previous":
				if _protocol_state.get("last_replayable_payload", {}).is_empty(): return "还没有可记录的牌"
			"mx_heat_spend_damage", "mx_heat_spend_delay":
				if _trending.get_heat() < maxi(1, int(effect.params.get("cost", 1))): return "蓄势不足"
	return ""

func on_card_played(battle, card: Resource, _shield: int) -> void:
	if _replaying:
		return
	var entry := payload(card)
	if bool(_protocol_state.get("record_armed", false)) and not entry.is_empty():
		_record(entry)
		_protocol_state["record_armed"] = false
		battle.notify_world_rule_feedback("记录：%s" % card.name)
	if not entry.is_empty():
		_protocol_state["last_replayable_payload"] = entry
	_trending.on_card_played(battle, card)
	battle.notify_character_resource_updated()

func _record(entry: Dictionary) -> void:
	if slots.size() == 2:
		slots.pop_front()
	slots.append(entry.duplicate(true))

func process_card_effect(battle, card: Resource, effect: Resource, caster, target) -> bool:
	if caster != battle.player:
		return false
	match str(effect.type):
		"mx_arm_record":
			_protocol_state["record_armed"] = true
			return true
		"mx_record_previous":
			_record(_protocol_state.last_replayable_payload)
			return true
		"mx_preserve_script":
			_protocol_state["preserve_script"] = true
			return true
		"mx_replay_slot", "mx_merge_script", "mx_replay_all", "mx_script_finisher":
			var entries := slots.duplicate(true)
			if str(effect.type) == "mx_replay_slot": entries = entries.slice(0, 1)
			for entry in entries:
				if not battle.enemy.is_alive() or not battle.player.is_alive(): break
				var replay_card: Resource = CARD.from_dict(entry)
				_replaying = true
				for replay_effect in replay_card.effects:
					if not battle.enemy.is_alive() or not battle.player.is_alive(): break
					battle._effect_processor._process_effect(replay_effect, caster, target, replay_card)
				_replaying = false
				_protocol_state.replays_this_turn += 1
			if str(effect.type) == "mx_merge_script": slots.clear()
			if str(effect.type) == "mx_script_finisher" and battle.enemy.is_alive():
				battle.deal_direct_damage_to_enemy(int(effect.value) * entries.size())
			if _first_replay and GameState.extraction_run_state.protocol_id == "record":
				_first_replay = false
				caster.draw_cards(1, battle.MAX_HAND_SIZE)
			GameState.extraction_run_state.journey.tutorial_battle_done = true
			LOG.record_play(GameState.extraction_run_state, "combo", {"kind": "replay", "count": entries.size()})
			battle.notify_character_resource_updated()
			return true
		"mx_heat_spend_damage":
			LOG.record_play(GameState.extraction_run_state, "combo", {"kind": "release", "heat": _trending.get_heat()})
			GameState.extraction_run_state.journey.tutorial_battle_done = true
	return super.process_card_effect(battle, card, effect, caster, target)

func card_detail(_battle, card: Resource) -> String:
	var problem := card_problem(_battle, card)
	if not problem.is_empty(): return problem
	for effect in card.effects:
		if str(effect.type).begins_with("mx_replay") or str(effect.type) in ["mx_merge_script", "mx_script_finisher"]:
			return "复演：" + " → ".join(slots.map(func(s): return str(s.name)))
		if str(effect.type) == "mx_heat_spend_damage":
			return "消耗%d蓄势 · 造成%d伤害" % [_trending.get_heat(), _trending.get_heat() * int(effect.value) + int(effect.params.get("base", 0))]
	if bool(_protocol_state.get("record_armed", false)):
		if payload(card).is_empty(): return "此牌含控制效果，无法记录；录制继续待命"
		return "记录全部效果" + ("，替换「%s」" % slots[0].name if slots.size() == 2 else "")
	return ""

func get_resource_snapshot(battle) -> Dictionary:
	var result := super.get_resource_snapshot(battle)
	result["script_slots"] = slots.duplicate(true)
	result["script_label"] = " → ".join(slots.map(func(s): return str(s.name))) if not slots.is_empty() else "空槽"
	result["script_ready"] = not slots.is_empty()
	result["preserve_script"] = bool(_protocol_state.get("preserve_script", false))
	return result

func uses_character_stats() -> bool:
	return false

func preview_effects(_battle, card: Resource) -> Array:
	var effects: Array = []
	for effect in card.effects:
		if str(effect.type) in ["mx_replay_slot", "mx_replay_all", "mx_merge_script", "mx_script_finisher"]:
			var entries := slots.slice(0, 1) if str(effect.type) == "mx_replay_slot" else slots
			for entry in entries:
				for item in entry.effects:
					effects.append(CORE.EFFECT.from_dict(item))
			if str(effect.type) == "mx_script_finisher":
				effects.append(CORE.EFFECT.from_dict({"type": "damage", "value": int(effect.value) * entries.size(), "target": "enemy"}))
		elif str(effect.type) == "mx_heat_spend_damage":
			effects.append(CORE.EFFECT.from_dict({"type": "damage", "value": _trending.get_heat() * int(effect.value) + int(effect.params.get("base", 0)), "target": "enemy"}))
		else:
			effects.append(effect)
	return effects

func modify_enemy_max_hp(_battle, resource: Resource, base_hp: int) -> int:
	return int({"mx_vault_guardian": 40, "mx_cache_hound": 32, "mx_resource_scavenger": 36}.get(str(resource.id), base_hp))

func enemy_intent(battle) -> Dictionary:
	match str(battle.enemy_resource.id):
		"mx_vault_guardian":
			if battle.turn_count % 3 == 0:
				return {"id": "heavy_attack" if _guard_damage < 12 else "interrupted", "value": 14 if _guard_damage < 12 else 0, "description": "重击14 · 本回合攻击打断 %d/12%s" % [mini(_guard_damage, 12), "（已打断）" if _guard_damage >= 12 else ""]}
			return {"id": "attack", "value": 6, "description": "攻击6 · 每第三次行动重击14，可用12攻击伤害打断"}
		"mx_cache_hound":
			if battle.turn_count % 2 == 1:
				return {"id": "attack", "value": 5, "description": "攻击5并标记 · 下次扑击额外4伤害"}
			return {"id": "heavy_attack", "value": 14 if _marked else 10, "description": "扑击%d · 结算后移除标记" % (14 if _marked else 10)}
		"mx_resource_scavenger":
			match mini(battle.turn_count, 4):
				1: return {"id": "shield", "value": 6, "description": "护盾6 · 携带货物 · 还有3次行动后逃离"}
				2: return {"id": "attack", "value": 6, "description": "攻击6 · 还有2次行动后逃离"}
				3: return {"id": "prepare_escape", "value": 0, "description": "准备逃跑 · 下次行动带走货物"}
				4: return {"id": "escape", "value": 0, "description": "本回合末逃离 · 击败它才能获得货物"}
	return {}

func on_attack_damage(battle, amount: int) -> void:
	if str(battle.enemy_resource.id) == "mx_vault_guardian" and battle.turn_count % 3 == 0:
		_guard_damage += maxi(0, amount)
		battle._enemy_intent = enemy_intent(battle)

func execute_enemy_action(battle) -> bool:
	match str(battle.enemy_resource.id):
		"mx_cache_hound":
			battle._apply_damage_to_player(int(battle._enemy_intent.value))
			_marked = battle.turn_count % 2 == 1
			return true
		"mx_vault_guardian":
			if _guard_damage < 12 or battle.turn_count % 3 != 0:
				battle._apply_damage_to_player(int(battle._enemy_intent.value))
			return true
		"mx_resource_scavenger":
			match str(battle._enemy_intent.id):
				"shield": battle.enemy.gain_shield(6)
				"attack": battle._apply_damage_to_player(6)
				"escape": battle.finish_enemy_escape()
			return true
	return false
