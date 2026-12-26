extends "res://src/logic/rules/extraction_v2_battle_rule_set.gd"
## 初级遗城只用公开攻击/防御，不继承旧守卫打断与追猎节奏。

func modify_enemy_max_hp(_battle, _resource: Resource, _base_hp: int) -> int:
	var run = GameState.extraction_run_state
	var kind: String = run.encounter.get("modifiers", {}).get("sky_kind", "battle")
	if kind == "boss": return 64
	if kind == "elite": return 44
	return [24, 28, 32, 36][int(run.dungeon.floor_index)]

func enemy_intent(_battle) -> Dictionary:
	var kind: String = GameState.extraction_run_state.encounter.get("modifiers", {}).get("sky_kind", "battle")
	var turn := _enemy_actions % 3
	if kind == "boss":
		return [{"id":"attack", "value":7, "description":"攻击7 · 下次防御"},
			{"id":"shield", "value":6, "description":"护盾6 · 下次重击11"},
			{"id":"heavy_attack", "value":11, "description":"重击11 · 随后重新开始"}][turn]
	var damage := 7 if kind=="elite" else 4 + int(GameState.extraction_run_state.dungeon.floor_index)
	if turn == 1: return {"id":"shield", "value":4, "description":"护盾4 · 下次攻击%d" % damage}
	return {"id":"attack", "value":damage, "description":"攻击%d · %s" % [damage, "下次防御" if turn==0 else "下次普通攻击"]}

func on_attack_damage(_battle, _amount: int) -> void:
	pass

func execute_enemy_action(battle) -> bool:
	if battle._enemy_intent.id == "shield": battle.enemy.gain_shield(int(battle._enemy_intent.value))
	else: battle._apply_damage_to_player(int(battle._enemy_intent.value))
	_enemy_actions += 1
	return true
