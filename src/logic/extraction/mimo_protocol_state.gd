class_name MimoProtocolState
extends RefCounted
## 弥默协议的纯数据状态。战斗规则只修改本字典，场景仅负责展示。

const VALID_PROTOCOLS := ["pity", "record", "trending"]


static func create(protocol_id: String) -> Dictionary:
	var normalized := protocol_id if protocol_id in VALID_PROTOCOLS else "pity"
	return {
		"protocol_id": normalized,
		"battle_count": 0,
		"pity": 0,
		"pity_cap": 6,
		"last_fate_outcome": "",
		"forced_fate_outcome": "",
		"reverse_next_fate": false,
		"floor_random": false,
		"fate_preview": "",
		"fate_power": 0,
		"script_payload": {},
		"script_slots": [],
		"last_replayable_payload": {},
		"record_armed": false,
		"preserve_script": false,
		"script_strength": 60,
		"script_power": 0,
		"replays_this_turn": 0,
		"heat": 0,
		"heat_cap": 10,
		"heat_threshold": 5,
		"heat_on_hit": 0,
		"trending_discount": 0,
		"trending_power": 0,
		"trending_refund_used": false,
		"comments_generated": 0,
		"translation_triggers": 0,
		"last_archetype": "",
		"turn_snapshot": {},
		"rollback_used": false,
		"map_free_item_zones": [],
		"map_reward_reroll_zones": [],
		"first_reward_bias_pending": true,
	}


static func sanitize(value: Variant, protocol_id: String) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var output := create(protocol_id)
	output["battle_count"] = clampi(int(source.get("battle_count", 0)), 0, 9999)
	output["pity_cap"] = clampi(int(source.get("pity_cap", 6)), 6, 9)
	output["pity"] = clampi(int(source.get("pity", 0)), 0, int(output.pity_cap))
	var fate_outcome := str(source.get("last_fate_outcome", ""))
	output["last_fate_outcome"] = fate_outcome if fate_outcome in ["", "miss", "hit"] else ""
	var forced_outcome := str(source.get("forced_fate_outcome", ""))
	output["forced_fate_outcome"] = forced_outcome if forced_outcome in ["", "miss", "hit"] else ""
	output["reverse_next_fate"] = bool(source.get("reverse_next_fate", false))
	output["floor_random"] = bool(source.get("floor_random", false))
	var fate_preview := str(source.get("fate_preview", ""))
	output["fate_preview"] = fate_preview if fate_preview in ["", "低档", "高档"] else ""
	output["fate_power"] = clampi(int(source.get("fate_power", 0)), 0, 9)
	output["script_payload"] = _sanitize_payload(source.get("script_payload", {}))
	output["last_replayable_payload"] = _sanitize_payload(source.get("last_replayable_payload", {}))
	output["record_armed"] = bool(source.get("record_armed", false))
	output["preserve_script"] = bool(source.get("preserve_script", false))
	output["script_strength"] = clampi(int(source.get("script_strength", 60)), 10, 150)
	output["script_power"] = clampi(int(source.get("script_power", 0)), 0, 9)
	output["replays_this_turn"] = clampi(int(source.get("replays_this_turn", 0)), 0, 99)
	output["heat_cap"] = clampi(int(source.get("heat_cap", 10)), 10, 20)
	output["heat"] = clampi(int(source.get("heat", 0)), 0, int(output.heat_cap))
	output["heat_threshold"] = clampi(int(source.get("heat_threshold", 5)), 3, 10)
	output["heat_on_hit"] = clampi(int(source.get("heat_on_hit", 0)), 0, 10)
	output["trending_discount"] = clampi(int(source.get("trending_discount", 0)), 0, 3)
	output["trending_power"] = clampi(int(source.get("trending_power", 0)), 0, 9)
	output["trending_refund_used"] = bool(source.get("trending_refund_used", false))
	output["comments_generated"] = clampi(int(source.get("comments_generated", 0)), 0, 999)
	output["translation_triggers"] = clampi(int(source.get("translation_triggers", 0)), 0, 2)
	var last_archetype := str(source.get("last_archetype", ""))
	output["last_archetype"] = last_archetype if last_archetype in ["", "fate", "script", "trending"] else ""
	var snapshot = source.get("turn_snapshot", {})
	output["turn_snapshot"] = (snapshot as Dictionary).duplicate(true) if snapshot is Dictionary else {}
	output["rollback_used"] = bool(source.get("rollback_used", false))
	output["map_free_item_zones"] = _sanitize_string_array(source.get("map_free_item_zones", []))
	output["map_reward_reroll_zones"] = _sanitize_string_array(source.get("map_reward_reroll_zones", []))
	output["first_reward_bias_pending"] = bool(source.get("first_reward_bias_pending", true))
	var slots = source.get("script_slots", [])
	if slots is Array:
		for slot in slots.slice(0, 2):
			if slot is Dictionary and slot.get("effects", []) is Array:
				var effects: Array = []
				for effect in slot.effects.slice(0, 16):
					if effect is Dictionary and str(effect.get("type", "")) in ["damage", "shield", "heal", "buff", "debuff", "status", "draw"]:
						effects.append({"type": str(effect.type), "value": clampi(int(effect.get("value", 0)), 0, 999), "target": "self" if str(effect.get("target", "enemy")) == "self" else "enemy", "status_id": str(effect.get("status_id", "")).left(64), "status_stacks": clampi(int(effect.get("status_stacks", 0)), 0, 99)})
				if not effects.is_empty(): output.script_slots.append({"id": str(slot.get("id", "")).left(96), "name": str(slot.get("name", "")).left(96), "type": str(slot.get("type", "skill")), "effects": effects})
	return output


static func reset_for_battle(state: Dictionary, protocol_id: String) -> void:
	var preserved_map := {
		"map_free_item_zones": state.get("map_free_item_zones", []).duplicate(),
		"map_reward_reroll_zones": state.get("map_reward_reroll_zones", []).duplicate(),
		"first_reward_bias_pending": bool(state.get("first_reward_bias_pending", true)),
	}
	var next_battle_count := int(state.get("battle_count", 0)) + 1
	var pity_cap := int(state.get("pity_cap", 6))
	var heat_threshold := int(state.get("heat_threshold", 5))
	var script_strength := int(state.get("script_strength", 60))
	state.clear()
	state.merge(create(protocol_id), true)
	state["battle_count"] = next_battle_count
	state["pity_cap"] = pity_cap
	state["heat_threshold"] = heat_threshold
	state["script_strength"] = script_strength
	state["map_free_item_zones"] = preserved_map.map_free_item_zones
	state["map_reward_reroll_zones"] = preserved_map.map_reward_reroll_zones
	state["first_reward_bias_pending"] = preserved_map.first_reward_bias_pending
	if protocol_id == "pity":
		state["pity"] = 1


static func _sanitize_payload(value: Variant) -> Dictionary:
	if value is not Dictionary:
		return {}
	var source: Dictionary = value
	var kind := str(source.get("kind", ""))
	if kind not in ["damage", "shield", "heal", "status"]:
		return {}
	return {
		"kind": kind,
		"value": clampi(int(source.get("value", 0)), 0, 9999),
		"status_id": str(source.get("status_id", "")).left(64),
		"stacks": clampi(int(source.get("stacks", 0)), 0, 99),
		"target": str(source.get("target", "enemy")) if str(source.get("target", "enemy")) in ["enemy", "self"] else "enemy",
		"label": str(source.get("label", "脚本")).left(64),
	}


static func _sanitize_string_array(value: Variant) -> Array[String]:
	var output: Array[String] = []
	if value is not Array:
		return output
	for raw_item in value:
		var item := str(raw_item).strip_edges().left(32)
		if not item.is_empty() and item not in output:
			output.append(item)
	return output
