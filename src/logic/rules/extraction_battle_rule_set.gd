extends "res://src/logic/rules/battle_rule_set.gd"
## 模因远征战斗编排器。具体流派规则保持在四个可独立测试的子模块中。

const MimoProtocolStateScript := preload("res://src/logic/extraction/mimo_protocol_state.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const FateProtocolScript := preload("res://src/logic/rules/fate_protocol.gd")
const ScriptProtocolScript := preload("res://src/logic/rules/script_protocol.gd")
const TrendingProtocolScript := preload("res://src/logic/rules/trending_protocol.gd")
const CrossProtocolScript := preload("res://src/logic/rules/cross_protocol.gd")

var _protocol_state: Dictionary = {}
var _fate := FateProtocolScript.new()
var _script := ScriptProtocolScript.new()
var _trending := TrendingProtocolScript.new()
var _cross := CrossProtocolScript.new()
var _first_card_discount_ready := false
var _combo_draw_ready := false


func get_id() -> String:
	return "meme_extraction"


func uses_defense_window() -> bool:
	return false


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
	if combo >= 1:
		battle.player.gain_shield(3)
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
	if _first_card_discount_ready:
		result = 0
	return maxi(0, result)


func on_card_played(battle, card: Resource, _shield_before_card: int) -> void:
	_first_card_discount_ready = false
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


func get_resource_snapshot(_battle) -> Dictionary:
	var script_payload: Dictionary = _protocol_state.get("script_payload", {})
	return {
		"pity": int(_protocol_state.get("pity", 0)),
		"pity_cap": int(_protocol_state.get("pity_cap", 6)),
		"last_fate_outcome": str(_protocol_state.get("last_fate_outcome", "")),
		"script_label": str(script_payload.get("label", "空槽")),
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
			battle.notify_world_rule_feedback("撤离争夺：敌人获得8点封锁护盾")
