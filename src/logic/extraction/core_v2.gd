class_name ExtractionCoreV2
extends RefCounted
## 新局配置覆盖层；从不修改 Config 中供旧存档共享的资源。

const CARD := preload("res://src/resources/card_resource.gd")
const EFFECT := preload("res://src/resources/card_effect.gd")
const STARTERS := {
	"record": ["mx_record", "mx_record", "mx_repeat", "mx_save", "mx_barrage", "mx_barrage", "mx_defense", "mx_defense"],
	"trending": ["mx_launch", "mx_forward", "mx_break_defense", "mx_fan_discharge", "mx_barrage", "mx_barrage", "mx_defense", "mx_defense"],
}

static func enabled(state: Variant = null) -> bool:
	if state == null:
		state = GameState.extraction_run_state
	return state != null and int(state.gameplay_version) == 2

static func card(source: Resource) -> Resource:
	if source == null:
		return null
	var result: Resource = source.duplicate(true)
	match str(result.id):
		"mx_record":
			result.cost = 0
			result.exhausts = false
			result.description = "记录下一张合法牌的全部效果；双槽已满时替换最早脚本。"
			result.upgrade_data = {}
		"mx_repeat":
			result.name = "复演"
			result.description = "执行最早记录的脚本，保留脚本槽。"
		"mx_repeater":
			result.description = "能力：每回合首次打出复演时，额外执行一次最早脚本。"
			result.upgrade_data = {}
		"mx_merge_cards":
			result.description = "需要两份脚本：顺序执行，然后清空双槽。"
		"mx_perfect_axis":
			result.description = "顺序执行全部脚本，再造成10点伤害。"
		"mx_one_click_clear":
			result.description = "顺序执行全部脚本，每份额外造成6点伤害。"
		"mx_launch":
			result.cost = 0
			result.exhausts = true
			result.description = "获得3点蓄势。消耗。"
			result.effects.assign([EFFECT.from_dict({"type": "mx_heat_gain", "value": 3, "target": "self"})])
			result.upgrade_data = {}
		"mx_fan_discharge":
			result.name = "释放"
			result.description = "消耗全部蓄势，每点造成2点伤害。"
			result.upgrade_data = {}
	result.description = result.description.replace("热度", "蓄势").replace("热榜", "蓄势")
	return result

static func catalogue(source: Dictionary) -> Dictionary:
	var output := {}
	for id in source:
		if str(source[id].world_id) == "meme_extraction":
			output[id] = card(source[id])
	return output
