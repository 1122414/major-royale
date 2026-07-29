class_name MimoTrendingProtocol
extends RefCounted
## 热榜协议：0—10热度、阈值收益、消费爆发和短评生成。

const CardResourceScript := preload("res://src/resources/card_resource.gd")

var state: Dictionary = {}


func bind(protocol_state: Dictionary) -> void:
	state = protocol_state


func get_card_cost(card: Resource, base_cost: int) -> int:
	if card != null and str(card.archetype) == "trending" and int(state.get("trending_discount", 0)) > 0:
		return maxi(0, base_cost - int(state.trending_discount))
	return base_cost


func on_card_played(battle, card: Resource) -> void:
	if card != null and str(card.archetype) == "trending" and int(state.get("trending_discount", 0)) > 0:
		state["trending_discount"] = 0
		battle.notify_character_resource_updated()


func on_turn_started() -> void:
	state["trending_refund_used"] = false


func on_turn_ended(battle) -> void:
	if get_heat() > 0:
		change_heat(battle, -1, false)
		battle.notify_world_rule_feedback("热度自然衰减1点")


func on_player_damaged(battle) -> void:
	var gain := int(state.get("heat_on_hit", 0))
	if gain > 0:
		change_heat(battle, gain)
		battle.notify_world_rule_feedback("黑红：受伤转化为%d热度" % gain)


func process_effect(battle, card: Resource, effect: Resource, caster) -> bool:
	match str(effect.type):
		"mx_heat_gain":
			change_heat(battle, int(effect.value))
			return true
		"mx_trending_discount":
			state["trending_discount"] = maxi(
				int(state.get("trending_discount", 0)),
				int(effect.value)
			)
			battle.notify_character_resource_updated()
			return true
		"mx_heat_on_hit":
			state["heat_on_hit"] = maxi(int(state.get("heat_on_hit", 0)), int(effect.value))
			battle.notify_character_resource_updated()
			return true
		"mx_generate_comment":
			_generate_comments(caster, maxi(0, int(effect.value)))
			battle.notify_character_resource_updated()
			return true
		"mx_heat_threshold_damage":
			var threshold := int(effect.params.get("threshold", state.get("heat_threshold", 5)))
			var damage := int(effect.params.get("real_value", effect.value)) if get_heat() >= threshold else int(effect.value)
			_deal_damage(battle, card, damage)
			return true
		"mx_heat_spend_delay":
			var cost := maxi(0, int(effect.params.get("cost", 0)))
			if get_heat() < cost:
				battle.notify_world_rule_feedback("热度不足：需要%d点" % cost)
				return true
			change_heat(battle, -cost)
			battle.delay_enemy(maxi(0, int(effect.value)))
			return true
		"mx_heat_spend_damage":
			var spend := mini(get_heat(), maxi(0, int(effect.params.get("max_spend", get_heat()))))
			change_heat(battle, -spend)
			var damage := int(effect.params.get("base", 0)) + spend * int(effect.value)
			_deal_damage(battle, card, damage)
			return true
		"mx_trending_power":
			state["trending_power"] = maxi(int(state.get("trending_power", 0)), int(effect.value))
			battle.notify_world_rule_feedback("炎上营销已启动：每回合首次消费返还热度")
			return true
	return false


func use_active_skill(battle) -> String:
	if get_heat() < 5:
		return ""
	change_heat(battle, -5)
	battle.deal_direct_damage_to_enemy(18)
	battle.player.gain_shield(battle.modify_shield_amount(battle.player, battle.player, 6))
	battle.notify_world_rule_feedback("话题引爆：消耗5热度，造成18伤害并获得6格挡")
	return "话题引爆"


func change_heat(battle, amount: int, allow_refund: bool = true) -> int:
	var before := get_heat()
	state["heat"] = clampi(
		before + amount,
		0,
		int(state.get("heat_cap", 10))
	)
	var spent := before - get_heat()
	if (
		allow_refund
		and spent > 0
		and int(state.get("trending_power", 0)) > 0
		and not bool(state.get("trending_refund_used", false))
	):
		state["trending_refund_used"] = true
		state["heat"] = mini(
			int(state.get("heat_cap", 10)),
			get_heat() + int(state.get("trending_power", 0))
		)
	battle.notify_character_resource_updated()
	return get_heat() - before


func get_heat() -> int:
	return int(state.get("heat", 0))


func _generate_comments(caster, count: int) -> void:
	for index in count:
		if caster.hand.size() >= 10:
			break
		var value := 4 if index % 2 == 0 else 3
		var card := CardResourceScript.from_dict({
			"id": "mx_short_comment_generated",
			"name": "短评",
			"type": "attack",
			"cost": 0,
			"rarity": "common",
			"description": "造成%d点伤害。消耗。" % value,
			"major_id": "mimo_extraction",
			"world_id": "meme_extraction",
			"archetype": "trending",
			"generated": true,
			"exhaust": true,
			"effects": [{"type": "damage", "value": value, "target": "enemy"}],
		})
		caster.hand.append(card)
		state["comments_generated"] = int(state.get("comments_generated", 0)) + 1


func _deal_damage(battle, card: Resource, amount: int) -> void:
	battle.deal_direct_damage_to_enemy(
		battle.modify_card_damage(card, battle.player, battle.enemy, maxi(0, amount))
	)
