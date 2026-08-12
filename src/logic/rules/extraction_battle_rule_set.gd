extends "res://src/logic/rules/battle_rule_set.gd"
## 模因远征战斗编排器。具体流派规则保持在四个可独立测试的子模块中。

const MimoProtocolStateScript := preload("res://src/logic/extraction/mimo_protocol_state.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const FateProtocolScript := preload("res://src/logic/rules/fate_protocol.gd")
const ScriptProtocolScript := preload("res://src/logic/rules/script_protocol.gd")
const TrendingProtocolScript := preload("res://src/logic/rules/trending_protocol.gd")
const CrossProtocolScript := preload("res://src/logic/rules/cross_protocol.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")

var _protocol_state: Dictionary = {}
var _fate := FateProtocolScript.new()
var _script := ScriptProtocolScript.new()
var _trending := TrendingProtocolScript.new()
var _cross := CrossProtocolScript.new()
var _first_card_discount_ready := false
var _combo_draw_ready := false
var _generated_discount_ready := false
var _generated_discount_value := 0
var _topic_amplifier_ready := false


func get_id() -> String:
	return "meme_extraction"


func uses_defense_window() -> bool:
	return false


func modify_unanswered_attack_multiplier(_battle, _multiplier: float) -> float:
	# 模因远征采用公开意图的纯回合制：防御牌靠护盾减伤，不再叠加旧世界的答辩失误倍率。
	return 1.0


func on_battle_started(battle) -> void:
	var run_state = GameState.extraction_run_state
	if run_state == null:
		return
	_protocol_state = run_state.protocol
	MimoProtocolStateScript.reset_for_battle(_protocol_state, run_state.protocol_id)
	_fate.bind(_protocol_state)
	_script.bind(_protocol_state)
	_trending.bind(_protocol_state)
	_cross.bind(_protocol_state)
	var combo := int(run_state.hunt.get("combo", 0))
	_combo_draw_ready = combo >= 2
	_first_card_discount_ready = combo >= 5
	_generated_discount_value = int(
		SupportSystemScript.get_active_pet(run_state).get("battle_passive", {}).get("value", 0)
		if str(run_state.inventory.get("active_pet_id", "")) == "mx_pet_cache_fox"
		else 0
	)
	_generated_discount_ready = _generated_discount_value > 0
	_topic_amplifier_ready = (
		SupportSystemScript.get_equipment_effect(run_state, "heat_on_first_skill") > 0
	)
	_protocol_state["gear_pity_on_miss"] = SupportSystemScript.get_equipment_effect(
		run_state,
		"pity_on_miss"
	)
	_protocol_state["preserve_first_script"] = (
		SupportSystemScript.get_equipment_effect(run_state, "first_record_limit")
		+ SupportSystemScript.get_relic_effect(run_state, "preserve_first_script")
	)
	_protocol_state["cross_archetype_limit_bonus"] = (
		SupportSystemScript.get_equipment_effect(run_state, "cross_archetype_limit")
		+ SupportSystemScript.get_relic_effect(run_state, "cross_archetype_limit")
	)
	_protocol_state["first_cross_block_bonus"] = (
		int(SupportSystemScript.get_active_pet(run_state).get("battle_passive", {}).get("value", 0))
		if str(run_state.inventory.get("active_pet_id", "")) == "mx_pet_echo_jelly"
		else 0
	)
	_protocol_state["pity"] = mini(
		int(_protocol_state.get("pity_cap", 6)),
		int(_protocol_state.get("pity", 0))
		+ SupportSystemScript.get_relic_effect(run_state, "opening_pity")
	)
	_protocol_state["heat"] = mini(
		int(_protocol_state.get("heat_cap", 10)),
		int(_protocol_state.get("heat", 0))
		+ SupportSystemScript.get_relic_effect(run_state, "opening_heat")
	)
	if combo >= 1:
		battle.player.gain_shield(3)
	var active_pet: Dictionary = SupportSystemScript.get_active_pet(run_state)
	if str(active_pet.get("id", "")) == "mx_pet_path_moth":
		battle.player.gain_shield(
			maxi(0, int(active_pet.get("battle_passive", {}).get("value", 0)))
		)
	var low_hp_shield := SupportSystemScript.get_equipment_effect(
		run_state,
		"low_hp_shield"
	)
	if low_hp_shield > 0 and battle.player.hp * 2 <= battle.player.max_hp:
		battle.player.gain_shield(low_hp_shield)
	if int(run_state.player.get("overload_stacks", 0)) > 0:
		battle.player.add_status(
			"pressure",
			maxi(1, int(ceil(float(run_state.player.overload_stacks) / 2.0)))
		)
	var phase := PressureSystemScript.get_hunt_phase(int(run_state.hunt.get("global", 0)))
	var phase_index := PressureSystemScript.HUNT_PHASES.find_custom(
		func(entry: Dictionary) -> bool: return str(entry.id) == str(phase.id)
	)
	if phase_index >= 2:
		battle.enemy.gain_shield(phase_index * 2)
	_apply_contact_modifier(battle)
	battle.notify_character_resource_updated()


func modify_player_draw(battle, draw_amount: int, has_draw_override: bool) -> int:
	if battle.turn_count == 1 and _combo_draw_ready and not has_draw_override:
		_combo_draw_ready = false
		return draw_amount + 1
	return draw_amount


func get_card_cost(_battle, card: Resource, base_cost: int) -> int:
	var result := _trending.get_card_cost(card, base_cost)
	if card != null and bool(card.generated) and _generated_discount_ready:
		result -= _generated_discount_value
	if _first_card_discount_ready:
		result = 0
	return maxi(0, result)


func on_card_played(battle, card: Resource, _shield_before_card: int) -> void:
	_first_card_discount_ready = false
	if card != null and bool(card.generated):
		_generated_discount_ready = false
	if card != null and str(card.type) == "skill" and _topic_amplifier_ready:
		_topic_amplifier_ready = false
		_trending.change_heat(
			battle,
			SupportSystemScript.get_equipment_effect(
				GameState.extraction_run_state,
				"heat_on_first_skill"
			)
		)
		battle.notify_world_rule_feedback("话题增幅器：首张技能牌转化为热度")
	_script.on_card_played(battle, card)
	_trending.on_card_played(battle, card)
	_cross.on_card_played(battle, card)


func process_card_effect(battle, card: Resource, effect: Resource, caster, _target) -> bool:
	if caster != battle.player:
		return false
	if _fate.process_effect(battle, card, effect, caster):
		return true
	if _script.process_effect(battle, card, effect, caster):
		return true
	if _trending.process_effect(battle, card, effect, caster):
		return true
	return false


func use_active_skill(battle) -> String:
	var run_state = GameState.extraction_run_state
	if run_state == null:
		return ""
	match str(run_state.protocol_id):
		"record":
			return _script.use_active_skill(battle)
		"trending":
			return _trending.use_active_skill(battle)
		_:
			return _fate.use_active_skill(battle)


func can_use_active_skill(_battle) -> bool:
	var run_state = GameState.extraction_run_state
	if run_state == null:
		return false
	match str(run_state.protocol_id):
		"record":
			return not _protocol_state.get("script_payload", {}).is_empty()
		"trending":
			return int(_protocol_state.get("heat", 0)) >= 5
		_:
			return int(_protocol_state.get("pity", 0)) >= 2


func get_active_skill_unavailable_reason(_battle) -> String:
	var run_state = GameState.extraction_run_state
	if run_state == null:
		return "远征协议尚未加载"
	match str(run_state.protocol_id):
		"record":
			if bool(_protocol_state.get("record_armed", false)):
				return "再打出一张可复演牌完成录制"
			return "先打出【录制】，再打出一张可复演牌"
		"trending":
			return "还差 %d 热度" % maxi(0, 5 - int(_protocol_state.get("heat", 0)))
		_:
			return "还差 %d 保底" % maxi(0, 2 - int(_protocol_state.get("pity", 0)))


func on_player_turn_started(_battle) -> void:
	_cross.on_turn_started()
	_trending.on_turn_started()


func on_player_hand_drawn(battle) -> void:
	_script.on_turn_started(battle)


func on_player_turn_ended(battle) -> void:
	_script.on_turn_ended()
	_trending.on_turn_ended(battle)


func on_player_damaged(battle) -> void:
	_trending.on_player_damaged(battle)


func modify_card_damage(battle, _card: Resource, caster, target, amount: int) -> int:
	if (
		caster == battle.player
		and target == battle.enemy
		and battle.enemy_resource != null
		and str(battle.enemy_resource.enemy_type) == "boss"
	):
		return amount + SupportSystemScript.get_relic_effect(
			GameState.extraction_run_state,
			"boss_damage"
		)
	return amount


func get_resource_snapshot(_battle) -> Dictionary:
	var script_payload: Dictionary = _protocol_state.get("script_payload", {})
	return {
		"pity": int(_protocol_state.get("pity", 0)),
		"pity_cap": int(_protocol_state.get("pity_cap", 6)),
		"last_fate_outcome": str(_protocol_state.get("last_fate_outcome", "")),
		"script_label": str(script_payload.get("label", "空槽")),
		"script_ready": not script_payload.is_empty(),
		"record_armed": bool(_protocol_state.get("record_armed", false)),
		"script_strength": int(_protocol_state.get("script_strength", 60)),
		"heat": int(_protocol_state.get("heat", 0)),
		"heat_cap": int(_protocol_state.get("heat_cap", 10)),
		"heat_threshold": int(_protocol_state.get("heat_threshold", 5)),
		"comments": int(_protocol_state.get("comments_generated", 0)),
		"translation": int(_protocol_state.get("translation_triggers", 0)),
	}


func _apply_contact_modifier(battle) -> void:
	var context: Dictionary = (
		GameState.extraction_run_state.encounter
		if GameState.extraction_run_state != null
		else {}
	)
	match str(context.get("contact_type", "")):
		"active_engage":
			battle.player.gain_shield(3)
			battle.notify_world_rule_feedback("主动接战：获得3点先手护盾")
		"pursued", "ambush":
			battle.player.add_status("pressure", 1)
			battle.notify_world_rule_feedback("被追上：开场承受1层压力")
		"extraction_contest":
			battle.enemy.gain_shield(8)
			var contest_block := SupportSystemScript.get_equipment_effect(
				GameState.extraction_run_state,
				"extraction_contest_block"
			)
			if contest_block > 0:
				battle.player.gain_shield(contest_block)
			battle.notify_world_rule_feedback(
				"撤离争夺：敌人获得8点封锁护盾%s"
				% ("；镀层提供%d格挡" % contest_block if contest_block > 0 else "")
			)
