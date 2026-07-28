class_name EncounterContext
extends RefCounted
## 地图进入战斗的纯数据上下文，不保存节点、场景或 Resource 引用。

const VALID_CONTACT_TYPES := [
	"active_engage",
	"pursued",
	"guard_intercept",
	"ambush",
	"extraction_contest",
	"core_boss",
]

var encounter_id: String = ""
var run_id: String = ""
var entity_id: String = ""
var enemy_id: String = ""
var contact_type: String = "active_engage"
var player_coord: Array[int] = [0, 0]
var enemy_coord: Array[int] = [0, 0]
var world_tick: int = 0
var initiating_action_id: String = ""
var state: String = "pending"
var modifiers: Dictionary = {}


static func create(
	run_state: Variant,
	entity: Dictionary,
	next_contact_type: String,
	action_id: String = ""
) -> Variant:
	var context: Variant = load("res://src/logic/extraction/encounter_context.gd").new()
	context.run_id = str(run_state.run_id).left(96)
	context.entity_id = str(entity.get("id", "")).left(96)
	context.enemy_id = str(entity.get("enemy_id", "")).left(96)
	context.world_tick = maxi(0, int(run_state.world_tick))
	context.contact_type = (
		next_contact_type
		if next_contact_type in VALID_CONTACT_TYPES
		else "active_engage"
	)
	context.player_coord.assign(_sanitize_coord(run_state.player.get("coord", [0, 0])))
	context.enemy_coord.assign(_sanitize_coord(entity.get("coord", context.player_coord)))
	context.initiating_action_id = action_id.left(64)
	context.encounter_id = "%s:%s:%d" % [
		context.run_id if not context.run_id.is_empty() else "run",
		context.entity_id,
		context.world_tick,
	]
	context.modifiers = {
		"map_on_contact": str(entity.get("map_on_contact", "battle")),
		"enemy_state": str(entity.get("state", "idle")),
		"carried_loot": (
			entity.get("carried_loot", {}).duplicate(true)
			if entity.get("carried_loot", {}) is Dictionary
			else {}
		),
	}
	return context


static func from_dict(value: Variant) -> Variant:
	if value is not Dictionary:
		return null
	var source: Dictionary = value
	var context: Variant = load("res://src/logic/extraction/encounter_context.gd").new()
	context.encounter_id = str(source.get("encounter_id", "")).left(256)
	context.run_id = str(source.get("run_id", "")).left(96)
	context.entity_id = str(source.get("entity_id", "")).left(96)
	context.enemy_id = str(source.get("enemy_id", "")).left(96)
	var raw_contact_type := str(source.get("contact_type", "active_engage"))
	context.contact_type = raw_contact_type if raw_contact_type in VALID_CONTACT_TYPES else "active_engage"
	context.player_coord.assign(_sanitize_coord(source.get("player_coord", [0, 0])))
	context.enemy_coord.assign(_sanitize_coord(source.get("enemy_coord", [0, 0])))
	context.world_tick = clampi(int(source.get("world_tick", 0)), 0, 1000000)
	context.initiating_action_id = str(source.get("initiating_action_id", "")).left(64)
	var raw_state := str(source.get("state", "pending"))
	context.state = raw_state if raw_state in ["pending", "in_battle", "resolved"] else "pending"
	var raw_modifiers = source.get("modifiers", {})
	context.modifiers = raw_modifiers.duplicate(true) if raw_modifiers is Dictionary else {}
	return context if context.validate() else null


func validate() -> bool:
	return (
		not encounter_id.is_empty()
		and not entity_id.is_empty()
		and not enemy_id.is_empty()
		and contact_type in VALID_CONTACT_TYPES
		and player_coord.size() == 2
		and enemy_coord.size() == 2
		and world_tick >= 0
	)


func to_dict() -> Dictionary:
	return {
		"encounter_id": encounter_id,
		"run_id": run_id,
		"entity_id": entity_id,
		"enemy_id": enemy_id,
		"contact_type": contact_type,
		"player_coord": player_coord.duplicate(),
		"enemy_coord": enemy_coord.duplicate(),
		"world_tick": world_tick,
		"initiating_action_id": initiating_action_id,
		"state": state,
		"modifiers": modifiers.duplicate(true),
	}


static func _sanitize_coord(value: Variant) -> Array[int]:
	var coord: Array[int] = [0, 0]
	if value is Array and value.size() == 2:
		coord[0] = clampi(int(value[0]), 0, 63)
		coord[1] = clampi(int(value[1]), 0, 63)
	return coord
