extends "res://src/logic/rules/battle_rule_set.gd"
## 搜打撤战斗只保留卡牌回合，不触发旧校园的答辩窗口。


func get_id() -> String:
	return "meme_extraction"


func uses_defense_window() -> bool:
	return false


func on_battle_started(battle) -> void:
	var context: Dictionary = GameState.extraction_run_state.encounter if GameState.extraction_run_state != null else {}
	match str(context.get("contact_type", "")):
		"active_engage":
			battle.player.gain_shield(3)
			battle.world_rule_feedback.emit("主动接战：获得3点先手护盾")
		"pursued", "ambush":
			battle.player.add_status("pressure", 1)
			battle.world_rule_feedback.emit("被追上：开场承受1层压力")
		"extraction_contest":
			battle.enemy.gain_shield(8)
			battle.world_rule_feedback.emit("撤离争夺：敌人获得8点封锁护盾")
