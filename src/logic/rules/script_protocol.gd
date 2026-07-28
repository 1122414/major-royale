class_name MimoScriptProtocol
extends RefCounted
## 脚本协议：单槽录制、白名单复演，自动复演不再次触发录制。

var state: Dictionary = {}
var _automatic_replay := false


func bind(protocol_state: Dictionary) -> void:
	state = protocol_state


func on_turn_started(battle) -> void:
	state["replays_this_turn"] = 0
	state["turn_snapshot"] = {
		"hp": int(battle.player.hp),
		"shield": int(battle.player.shield),
		"energy": int(battle.energy),
		"hand_ids": _card_ids(battle.player.hand),
	}


func on_turn_ended() -> void:
	if bool(state.get("preserve_script", false)):
		state["preserve_script"] = false
	else:
		state["script_payload"] = {}


func on_card_played(battle, card: Resource) -> void:
	if _automatic_replay or card == null or bool(card.generated):
		return
	var payload := _extract_payload(card)
	if bool(state.get("record_armed", false)) and str(card.id) != "mx_record" and not payload.is_empty():
		state["record_armed"] = false
		state["script_payload"] = payload.duplicate(true)
		if (
			int(state.get("preserve_first_script", 0)) > 0
			and not bool(state.get("preserve_first_script_used", false))
		):
			state["preserve_first_script_used"] = true
			state["preserve_script"] = true
		battle.notify_world_rule_feedback("录制完成：%s进入脚本槽" % payload.get("label", "动作"))
	if not payload.is_empty():
		state["last_replayable_payload"] = payload.duplicate(true)
	battle.notify_character_resource_updated()


func process_effect(battle, card: Resource, effect: Resource, caster) -> bool:
	match str(effect.type):
		"mx_record_previous":
			var previous: Dictionary = state.get("last_replayable_payload", {})
			if not previous.is_empty():
				state["script_payload"] = previous.duplicate(true)
				battle.notify_world_rule_feedback("抄作业：%s进入脚本槽" % previous.get("label", "动作"))
			battle.notify_character_resource_updated()
			return true
		"mx_inspect_draw":
			var count := mini(maxi(0, int(effect.value)), caster.draw_pile.size())
			var names: Array[String] = []
			for index in count:
				names.append(str(caster.draw_pile[index].name))
			battle.notify_world_rule_feedback("对轴：牌堆顶为%s" % ("、".join(names) if not names.is_empty() else "空"))
			return true
		"mx_replay_slot":
			replay(battle, 100, true)
			return true
		"mx_damage_per_replay":
			var damage := int(effect.value) + int(state.get("replays_this_turn", 0)) * int(effect.params.get("per", 0))
			_deal_damage(battle, card, damage)
			return true
		"mx_preserve_script":
			state["preserve_script"] = true
			battle.notify_character_resource_updated()
			return true
		"mx_arm_record":
			state["record_armed"] = true
			battle.notify_world_rule_feedback("录制待命：下一张可复演牌将覆盖脚本槽")
			battle.notify_character_resource_updated()
			return true
		"mx_draw_if_script_full":
			if not state.get("script_payload", {}).is_empty():
				caster.draw_cards(maxi(0, int(effect.value)), battle.MAX_HAND_SIZE)
			return true
		"mx_merge_script":
			replay(battle, 120, true)
			return true
		"mx_script_power":
			state["script_power"] = maxi(int(state.get("script_power", 0)), int(effect.value))
			battle.notify_world_rule_feedback("复读机已启动：每回合首次复演强化")
			return true
		"mx_replay_all":
			replay(battle, 100, true)
			return true
		"mx_turn_rollback":
			_restore_turn_snapshot(battle)
			return true
		"mx_script_finisher":
			var replayed := replay(battle, 100, true)
			if replayed:
				_deal_damage(battle, card, int(effect.value))
			return true
	return false


func use_active_skill(battle) -> String:
	if state.get("script_payload", {}).is_empty():
		return ""
	var strength := int(state.get("script_strength", 60))
	replay(battle, strength, true)
	battle.notify_world_rule_feedback("执行脚本：以%d%%强度复演" % strength)
	return "执行脚本"


func replay(battle, percent: int, manual: bool) -> bool:
	var payload: Dictionary = state.get("script_payload", {})
	if payload.is_empty():
		battle.notify_world_rule_feedback("脚本槽为空：复演取消")
		return false
	var strength := clampi(percent, 10, 200)
	var first_replay := int(state.get("replays_this_turn", 0)) == 0
	if manual and first_replay and int(state.get("script_power", 0)) > 0:
		strength += 50
	var value := maxi(1, int(round(float(payload.get("value", 0)) * float(strength) / 100.0)))
	_automatic_replay = true
	match str(payload.get("kind", "")):
		"damage":
			battle.deal_direct_damage_to_enemy(value)
		"shield":
			battle.player.gain_shield(battle.modify_shield_amount(battle.player, battle.player, value))
		"heal":
			battle.player.heal(value)
		"status":
			var target = battle.player if str(payload.get("target", "enemy")) == "self" else battle.enemy
			target.add_status(
				str(payload.get("status_id", "")),
				maxi(1, int(round(float(payload.get("stacks", 1)) * float(strength) / 100.0)))
			)
	_automatic_replay = false
	state["replays_this_turn"] = int(state.get("replays_this_turn", 0)) + 1
	battle.notify_character_resource_updated()
	return true


func _extract_payload(card: Resource) -> Dictionary:
	for effect in card.effects:
		match str(effect.type):
			"damage":
				return {"kind": "damage", "value": int(effect.value), "target": "enemy", "label": str(card.name)}
			"shield":
				return {"kind": "shield", "value": int(effect.value), "target": "self", "label": str(card.name)}
			"heal":
				return {"kind": "heal", "value": int(effect.value), "target": "self", "label": str(card.name)}
			"status", "debuff", "buff":
				return {
					"kind": "status",
					"value": 0,
					"status_id": str(effect.status_id),
					"stacks": int(effect.status_stacks),
					"target": str(effect.target),
					"label": str(card.name),
				}
	return {}


func _restore_turn_snapshot(battle) -> void:
	if bool(state.get("rollback_used", false)):
		battle.notify_world_rule_feedback("暴雨回档每场战斗只能使用一次")
		return
	var snapshot: Dictionary = state.get("turn_snapshot", {})
	if snapshot.is_empty():
		return
	state["rollback_used"] = true
	battle.player.hp = clampi(int(snapshot.get("hp", battle.player.hp)), 0, battle.player.max_hp)
	battle.player.shield = maxi(0, int(snapshot.get("shield", battle.player.shield)))
	battle.energy = maxi(0, int(snapshot.get("energy", battle.energy)))
	battle.player.hand.clear()
	for card_id in snapshot.get("hand_ids", []):
		var restored: Resource = Config.cards.get(str(card_id)) as Resource
		if restored != null and battle.player.hand.size() < battle.MAX_HAND_SIZE:
			battle.player.hand.append(restored)
	battle.notify_world_rule_feedback("暴雨回档：恢复本回合开始时快照")
	battle.notify_character_resource_updated()


func _card_ids(cards: Array[Resource]) -> Array[String]:
	var output: Array[String] = []
	for card in cards:
		output.append(str(card.id))
	return output


func _deal_damage(battle, card: Resource, amount: int) -> void:
	battle.deal_direct_damage_to_enemy(
		battle.modify_card_damage(card, battle.player, battle.enemy, maxi(0, amount))
	)
