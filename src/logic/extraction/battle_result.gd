class_name ExtractionBattleResult
extends RefCounted
## 战斗返回地图的纯数据结果；result_id 是幂等结算键。

var result_id: String = ""
var encounter_id: String = ""
var entity_id: String = ""
var enemy_id: String = ""
var victory: bool = false
var escaped: bool = false
var player_hp: int = 0
var run_xp: int = 0
var loot_table_id: String = ""
var resolved_at_tick: int = 0
var contact_type: String = ""


static func create(
	context: Variant,
	enemy: Resource,
	did_win: bool,
	remaining_hp: int
) -> Variant:
	var result: Variant = load("res://src/logic/extraction/battle_result.gd").new()
	result.encounter_id = str(context.encounter_id)
	result.entity_id = str(context.entity_id)
	result.enemy_id = str(context.enemy_id)
	result.victory = did_win
	result.player_hp = maxi(0, remaining_hp)
	result.run_xp = int(enemy.run_xp) if enemy != null and did_win else 0
	result.loot_table_id = str(enemy.loot_table_id) if enemy != null and did_win else ""
	result.resolved_at_tick = maxi(0, int(context.world_tick))
	result.contact_type = str(context.contact_type)
	result.result_id = "%s:%s" % [result.encounter_id, "victory" if did_win else "defeat"]
	return result


static func from_dict(value: Variant) -> Variant:
	if value is not Dictionary:
		return null
	var source: Dictionary = value
	var result: Variant = load("res://src/logic/extraction/battle_result.gd").new()
	result.result_id = str(source.get("result_id", "")).left(320)
	result.encounter_id = str(source.get("encounter_id", "")).left(256)
	result.entity_id = str(source.get("entity_id", "")).left(96)
	result.enemy_id = str(source.get("enemy_id", "")).left(96)
	result.victory = bool(source.get("victory", false))
	result.escaped = bool(source.get("escaped", false))
	result.player_hp = clampi(int(source.get("player_hp", 0)), 0, 9999)
	result.run_xp = clampi(int(source.get("run_xp", 0)), 0, 9999)
	result.loot_table_id = str(source.get("loot_table_id", "")).left(96)
	result.resolved_at_tick = clampi(int(source.get("resolved_at_tick", 0)), 0, 1000000)
	result.contact_type = str(source.get("contact_type", "")).left(64)
	return result if result.validate() else null


func validate() -> bool:
	return (
		not result_id.is_empty()
		and not encounter_id.is_empty()
		and not entity_id.is_empty()
		and not enemy_id.is_empty()
		and player_hp >= 0
		and run_xp >= 0
	)


func to_dict() -> Dictionary:
	return {
		"result_id": result_id,
		"encounter_id": encounter_id,
		"entity_id": entity_id,
		"enemy_id": enemy_id,
		"victory": victory,
		"escaped": escaped,
		"player_hp": player_hp,
		"run_xp": run_xp,
		"loot_table_id": loot_table_id,
		"resolved_at_tick": resolved_at_tick,
		"contact_type": contact_type,
	}
