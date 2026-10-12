extends RefCounted

## 世界规则注册点。新增世界只需要在这里登记其规则集，不修改 Battle 的通用流程。

const DefaultBattleRuleSet := preload("res://src/logic/rules/battle_rule_set.gd")
const CampusBattleRuleSet := preload("res://src/logic/rules/campus_battle_rule_set.gd")
const VersionLoopBattleRuleSet := preload("res://src/logic/rules/version_loop_battle_rule_set.gd")
const ExtractionBattleRuleSet := preload("res://src/logic/rules/extraction_battle_rule_set.gd")


static func create(rule_set_id: String) -> RefCounted:
	match rule_set_id:
		"campus":
			return CampusBattleRuleSet.new()
		"version_loop":
			return VersionLoopBattleRuleSet.new()
		"meme_extraction":
			if load("res://src/logic/extraction/sky_city.gd").enabled(GameState.extraction_run_state):
				return load("res://src/logic/rules/sky_city_battle_rule_set.gd").new()
			if GameState.extraction_run_state != null and GameState.extraction_run_state.gameplay_version == 2:
				return load("res://src/logic/rules/extraction_v2_battle_rule_set.gd").new()
			return ExtractionBattleRuleSet.new()
		_:
			return DefaultBattleRuleSet.new()
