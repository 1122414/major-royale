class_name ExtractionPressureSystem
extends RefCounted
## 地图风险核心：全局追猎、连猎、行动力和过载。

const ProtocolMapRulesScript := preload("res://src/logic/extraction/protocol_map_rules.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")

const HUNT_PHASES := [
	{"id": "latent", "name": "潜伏", "minimum": 0, "maximum": 19},
	{"id": "alert", "name": "警觉", "minimum": 20, "maximum": 39},
	{"id": "search", "name": "搜捕", "minimum": 40, "maximum": 59},
	{"id": "siege", "name": "围猎", "minimum": 60, "maximum": 79},
	{"id": "kill", "name": "猎杀", "minimum": 80, "maximum": 99},
	{"id": "collapse", "name": "坍缩", "minimum": 100, "maximum": 100},
]


static func get_hunt_phase(global_hunt: int) -> Dictionary:
	var normalized := clampi(global_hunt, 0, 100)
	for phase in HUNT_PHASES:
		if normalized >= int(phase.minimum) and normalized <= int(phase.maximum):
			return (phase as Dictionary).duplicate(true)
	return (HUNT_PHASES[0] as Dictionary).duplicate(true)


static func preview_action_cost(state: Variant, ap_cost: int) -> Dictionary:
	var ap := int(state.player.get("action_points", 0)) if state != null else 0
	var overload := ap_cost > ap and ap_cost > 0
	var next_stack := int(state.player.get("overload_stacks", 0)) + 1 if overload else int(state.player.get("overload_stacks", 0))
	var damage_reduction := SupportSystemScript.get_equipment_effect(
		state,
		"overload_damage_reduction"
	)
	var effect_flags: Dictionary = state.inventory.get("run_effect_flags", {})
	if (
		overload
		and not bool(effect_flags.get("overload_fuse_used", false))
		and SupportSystemScript.has_relic(state, "mx_overload_fuse")
	):
		damage_reduction += 1
	return {
		"overload": overload,
		"damage": maxi(1, next_stack + 2 - damage_reduction) if overload else 0,
		"hunt_gain": 1 + maxi(0, next_stack - 2) if overload else 0,
		"deployment_gain": 1 if overload and next_stack >= 3 else 0,
		"next_stack": next_stack,
		"damage_reduction": damage_reduction,
	}


static func apply_action_cost(state: Variant, ap_cost: int) -> Dictionary:
	var preview := preview_action_cost(state, ap_cost)
	if not bool(preview.overload):
		state.player["action_points"] = maxi(0, int(state.player.get("action_points", 0)) - ap_cost)
		return preview
	state.player["action_points"] = 0
	state.player["overload_stacks"] = int(preview.next_stack)
	if (
		SupportSystemScript.has_relic(state, "mx_overload_fuse")
		and not bool(state.inventory.get("run_effect_flags", {}).get("overload_fuse_used", false))
	):
		var effect_flags: Dictionary = state.inventory.get("run_effect_flags", {})
		effect_flags["overload_fuse_used"] = true
		state.inventory["run_effect_flags"] = effect_flags
	state.player["hp"] = maxi(0, int(state.player.get("hp", 0)) - int(preview.damage))
	add_global_hunt(state, int(preview.hunt_gain))
	state.hunt["deployment_progress"] = (
		int(state.hunt.get("deployment_progress", 0))
		+ int(preview.deployment_gain)
	)
	if int(state.player.get("hp", 0)) <= 0:
		state.extraction["status"] = "failed"
		preview["lethal"] = true
	return preview


static func add_global_hunt(state: Variant, amount: int) -> int:
	if state == null:
		return 0
	state.hunt["global"] = clampi(int(state.hunt.get("global", 0)) + amount, 0, 100)
	return int(state.hunt.global)


static func advance_combo_decay(state: Variant) -> Dictionary:
	var before := int(state.hunt.get("combo", 0))
	if before <= 0:
		return {"before": before, "after": before, "decayed": false}
	var expire_tick := int(state.hunt.get("combo_expire_tick", -1))
	if expire_tick >= 0 and int(state.world_tick) > expire_tick:
		state.hunt["combo"] = before - 1
		state.hunt["combo_expire_tick"] = int(state.world_tick)
	return {
		"before": before,
		"after": int(state.hunt.get("combo", 0)),
		"decayed": before != int(state.hunt.get("combo", 0)),
	}


static func register_effective_kill(state: Variant, enemy: Resource) -> Dictionary:
	if state == null or enemy == null:
		return {}
	if state.gameplay_version == 2:
		state.hunt.combo = 0
		return {"combo_before":0,"combo_after":0,"hunt_gain":0,"global_hunt":int(state.hunt.global)}
	var enemy_id := str(enemy.id)
	var enemy_type := str(enemy.enemy_type)
	var grants_combo := enemy_id != "mx_nest_spawn" and enemy_type != "summon"
	var combo_before := int(state.hunt.get("combo", 0))
	var hunt_gain := 2
	if enemy_type == "elite":
		hunt_gain = 6
	elif enemy_type == "boss":
		hunt_gain = 0
	elif enemy_id in ["mx_ambush_barrage", "mx_jump_hunter"]:
		hunt_gain = 3
	elif enemy_id == "mx_red_executor":
		hunt_gain = 4
	if grants_combo:
		state.hunt["combo"] = mini(5, combo_before + 1)
		state.hunt["combo_expire_tick"] = (
			int(state.world_tick)
			+ ProtocolMapRulesScript.get_combo_window(state)
		)
		if combo_before >= 5:
			hunt_gain += 1
	hunt_gain += ProtocolMapRulesScript.get_kill_hunt_bonus(state)
	add_global_hunt(state, hunt_gain)
	return {
		"combo_before": combo_before,
		"combo_after": int(state.hunt.get("combo", 0)),
		"combo_expire_tick": int(state.hunt.get("combo_expire_tick", -1)),
		"hunt_gain": hunt_gain,
		"global_hunt": int(state.hunt.get("global", 0)),
		"phase": get_hunt_phase(int(state.hunt.get("global", 0))),
	}


static func restore_action_points(state: Variant, amount: int) -> int:
	if state == null or amount <= 0:
		return 0
	var before := int(state.player.get("action_points", 0))
	state.player["action_points"] = mini(
		int(state.player.get("max_action_points", 18)),
		before + amount
	)
	if int(state.player.action_points) > 0:
		state.player["overload_stacks"] = 0
	return int(state.player.action_points) - before


static func clear_overload_at_safe_house(state: Variant) -> void:
	if state == null:
		return
	state.player["overload_stacks"] = 0
