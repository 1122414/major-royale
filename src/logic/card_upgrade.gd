class_name CardUpgrade
extends RefCounted
## 本局卡牌升级：复制卡牌资源，绝不修改 Config 中的全局原型。

const CardResourceScript := preload("res://src/resources/card_resource.gd")
const CardEffectScript := preload("res://src/resources/card_effect.gd")


static func create_upgraded(base_card: Resource) -> Resource:
	if base_card == null:
		return null
	var upgraded := CardResourceScript.new()
	upgraded.id = str(base_card.id)
	upgraded.name = str(base_card.name)
	upgraded.type = str(base_card.type)
	upgraded.cost = int(base_card.cost)
	upgraded.rarity = str(base_card.rarity)
	upgraded.description = str(base_card.description)
	upgraded.major_id = str(base_card.major_id)
	upgraded.world_id = str(base_card.world_id)
	upgraded.archetype = str(base_card.archetype)
	upgraded.generated = bool(base_card.generated)
	upgraded.exhausts = bool(base_card.exhausts)
	upgraded.acquisition_channel = str(base_card.acquisition_channel)
	upgraded.unlock_stage = str(base_card.unlock_stage)
	upgraded.rarity_weight = float(base_card.rarity_weight)
	upgraded.upgrade_data = (base_card.upgrade_data as Dictionary).duplicate(true)
	upgraded.map_tags.assign(base_card.map_tags)
	for base_effect in base_card.effects:
		var effect := CardEffectScript.new()
		effect.type = str(base_effect.type)
		effect.value = int(base_effect.value)
		effect.target = str(base_effect.target)
		effect.status_id = str(base_effect.status_id)
		effect.status_stacks = int(base_effect.status_stacks)
		effect.params = (base_effect.params as Dictionary).duplicate(true)
		upgraded.effects.append(effect)
	upgraded.name = "%s+" % base_card.name
	if not base_card.upgrade_data.is_empty():
		var explicit: Dictionary = base_card.upgrade_data
		upgraded.cost = clampi(int(explicit.get("cost", base_card.cost)), 0, 99)
		upgraded.description = str(explicit.get("description", base_card.description))
		var explicit_effects = explicit.get("effects", [])
		if explicit_effects is Array and not explicit_effects.is_empty():
			upgraded.effects.clear()
			for effect_dict in explicit_effects:
				if effect_dict is Dictionary:
					upgraded.effects.append(CardEffectScript.from_dict(effect_dict))
		upgraded.set_meta("run_upgraded", true)
		return upgraded
	var changed := false
	for effect in upgraded.effects:
		if int(effect.value) > 0:
			effect.value = int(effect.value) + maxi(1, ceili(float(effect.value) * 0.25))
			changed = true
		if int(effect.status_stacks) > 0 and str(effect.type) in ["status", "debuff", "buff"]:
			effect.status_stacks = int(effect.status_stacks) + 1
			changed = true
		for key in ["real_value", "hit_value", "fallback_value"]:
			if effect.params.has(key) and int(effect.params[key]) > 0:
				var params: Dictionary = effect.params.duplicate(true)
				params[key] = int(params[key]) + maxi(1, ceili(float(params[key]) * 0.25))
				effect.params = params
				changed = true
	if changed:
		upgraded.description = "【升级】基础数值约 +25%%，状态层数 +1。\n%s" % base_card.description
	elif int(base_card.cost) > 0:
		upgraded.cost = maxi(0, int(base_card.cost) - 1)
		upgraded.description = "【升级】费用 %d → %d。\n%s" % [
			base_card.cost,
			upgraded.cost,
			base_card.description,
		]
	else:
		upgraded.description = "【升级】已强化特殊规则。\n%s" % base_card.description
	upgraded.set_meta("run_upgraded", true)
	return upgraded
