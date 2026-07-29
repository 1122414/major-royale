class_name MimoFateProtocol
extends RefCounted
## 命运协议：0—6保底、随机高低档、定轨与显式消费。

var state: Dictionary = {}


func bind(protocol_state: Dictionary) -> void:
	state = protocol_state


func process_effect(battle, card: Resource, effect: Resource, caster) -> bool:
	match str(effect.type):
		"mx_random_damage":
			var minimum := int(effect.value)
			var maximum := maxi(minimum, int(effect.params.get("max", minimum)))
			var roll := _roll_value(battle, minimum, maximum)
			_deal_damage(battle, card, roll)
			if str(state.get("last_fate_outcome", "")) == "miss":
				add_pity(battle, int(effect.params.get("pity_on_low", 0)))
			return true
		"mx_random_hits":
			var hits := maxi(1, int(effect.value))
			var minimum := maxi(0, int(effect.params.get("min", 0)))
			var maximum := maxi(minimum, int(effect.params.get("max", minimum)))
			for _index in hits:
				_deal_damage(battle, card, _roll_value(battle, minimum, maximum))
			return true
		"mx_pity_gain":
			add_pity(battle, int(effect.value))
			return true
		"mx_pity_if_low":
			if str(state.get("last_fate_outcome", "")) == "miss":
				add_pity(battle, int(effect.value))
			return true
		"mx_preview_random":
			state["fate_preview"] = "高档" if battle.roll_chance(0.5) else "低档"
			battle.notify_world_rule_feedback("试水预览：下一次随机倾向%s" % state.fate_preview)
			battle.notify_character_resource_updated()
			return true
		"mx_reverse_track":
			state["reverse_next_fate"] = true
			battle.notify_world_rule_feedback("反向定轨：下一次随机结果高低档反转")
			battle.notify_character_resource_updated()
			return true
		"mx_damage_per_pity":
			var pity := get_pity()
			var damage := int(effect.value) + pity * int(effect.params.get("per", 0))
			if bool(effect.params.get("consume", false)):
				state["pity"] = 0
			_deal_damage(battle, card, damage)
			battle.notify_character_resource_updated()
			return true
		"mx_pity_spend_hits":
			var cost := maxi(0, int(effect.params.get("cost", 0)))
			if get_pity() < cost:
				battle.notify_world_rule_feedback("保底不足：需要%d点" % cost)
				return true
			spend_pity(battle, cost)
			for _index in maxi(1, int(effect.params.get("hits", 1))):
				_deal_damage(battle, card, int(effect.value))
			return true
		"mx_pity_draw":
			var spent := get_pity()
			state["pity"] = 0
			caster.draw_cards(mini(spent, maxi(0, int(effect.value))), battle.MAX_HAND_SIZE)
			battle.notify_character_resource_updated()
			return true
		"mx_floor_random":
			state["floor_random"] = true
			battle.notify_world_rule_feedback("本回合随机结果不会落入最低档")
			return true
		"mx_fate_power":
			state["fate_power"] = maxi(int(state.get("fate_power", 0)), int(effect.value))
			battle.notify_world_rule_feedback("欧非守恒已启动")
			battle.notify_character_resource_updated()
			return true
	return false


func use_active_skill(battle) -> String:
	if get_pity() < 2:
		return ""
	spend_pity(battle, 2)
	state["forced_fate_outcome"] = "hit"
	battle.notify_world_rule_feedback("概率校准：消耗2保底，下一次随机必定出货")
	return "概率校准"


func add_pity(battle, amount: int) -> int:
	state["pity"] = clampi(
		get_pity() + amount,
		0,
		int(state.get("pity_cap", 6))
	)
	battle.notify_character_resource_updated()
	return get_pity()


func spend_pity(battle, amount: int) -> int:
	var spent := mini(get_pity(), maxi(0, amount))
	state["pity"] = get_pity() - spent
	battle.notify_character_resource_updated()
	return spent


func get_pity() -> int:
	return int(state.get("pity", 0))


func _roll_value(battle, minimum: int, maximum: int) -> int:
	var midpoint := int(floor(float(minimum + maximum) / 2.0))
	var forced := str(state.get("forced_fate_outcome", ""))
	state["forced_fate_outcome"] = ""
	var high := forced == "hit"
	if forced.is_empty():
		high = get_pity() >= 6 or battle.roll_chance(0.5)
	if bool(state.get("reverse_next_fate", false)):
		high = not high
		state["reverse_next_fate"] = false
	if bool(state.get("floor_random", false)) and not high:
		minimum = mini(maximum, midpoint)
	var value: int = battle.roll_int(
		midpoint + 1 if high else minimum,
		maximum if high else midpoint
	)
	state["last_fate_outcome"] = "hit" if high else "miss"
	state["fate_preview"] = ""
	if high:
		if get_pity() >= 6:
			state["pity"] = 0
		if int(state.get("fate_power", 0)) > 0 and get_pity() > 0:
			spend_pity(battle, 1)
			battle.player.gain_shield(2 * int(state.fate_power))
			battle.notify_world_rule_feedback("出货：欧非守恒转化1保底为格挡")
		else:
			battle.notify_world_rule_feedback("出货：随机结果为高档")
	else:
		add_pity(
			battle,
			1
			+ int(state.get("fate_power", 0))
			+ int(state.get("gear_pity_on_miss", 0))
		)
		battle.notify_world_rule_feedback("歪了：低档结果转化为保底")
	battle.notify_character_resource_updated()
	return value


func _deal_damage(battle, card: Resource, amount: int) -> void:
	battle.deal_direct_damage_to_enemy(
		battle.modify_card_damage(card, battle.player, battle.enemy, maxi(0, amount))
	)
