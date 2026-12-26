class_name ExtractionDeploymentDirector
extends RefCounted
## 根据追猎、Tick 与活跃上限做确定性部署，并提前一 Tick 写入方向预告。

const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")

const MAX_NORMAL := 6
const MAX_ELITE := 2
const MAX_HUNTER := 1
const INITIAL_ENEMY_IDS := [
	"mx_vault_guardian",
	"mx_cache_hound",
	"mx_patrol_orbit",
	"mx_ambush_barrage",
	"mx_resource_scavenger",
]


static func seed_initial_entities(state: Variant, enemy_catalog: Dictionary) -> Dictionary:
	if state == null or not state.board.entities.is_empty():
		return {"spawned": 0, "entity_ids": []}
	if state.gameplay_version == 2: return {"spawned":0,"entity_ids":[]}
	var candidates := _spawn_cells(state, true)
	var rng: RandomNumberGenerator = state.make_rng("initial_deployment", 0)
	var spawned_ids: Array[String] = []
	for raw_enemy_id in INITIAL_ENEMY_IDS:
		if candidates.is_empty():
			break
		var enemy_id := str(raw_enemy_id)
		var enemy: Resource = enemy_catalog.get(enemy_id) as Resource
		if enemy == null:
			continue
		var chosen_index := rng.randi_range(0, candidates.size() - 1)
		var coord: Array = candidates.pop_at(chosen_index)
		var entity := _create_entity(state, enemy, coord, state.board.entities.size())
		state.board.entities.append(entity)
		_set_occupied(state.board, coord, str(entity.id))
		spawned_ids.append(str(entity.id))
	state.hunt["next_entity_serial"] = spawned_ids.size() + 1
	state.hunt["deployment_warnings"] = []
	return {"spawned": spawned_ids.size(), "entity_ids": spawned_ids}


static func resolve_tick(state: Variant, enemy_catalog: Dictionary) -> Dictionary:
	var result := {
		"deployed": [],
		"warnings": [],
		"budget": 0,
		"interval": 0,
	}
	if state == null or not state.encounter.is_empty():
		return result
	if state.gameplay_version == 2: return _resolve_v2_tick(state, enemy_catalog)
	var effect_flags: Dictionary = state.inventory.get("run_effect_flags", {})
	var has_first_delay := (
		SupportSystemScript.get_equipment_effect(state, "first_deployment_delay") > 0
		or SupportSystemScript.has_relic(state, "mx_deployment_clock")
	)
	if has_first_delay and not bool(effect_flags.get("deployment_delay_used", false)):
		effect_flags["deployment_delay_used"] = true
		state.inventory["run_effect_flags"] = effect_flags
		result["delayed_by_loadout"] = true
		return result
	var parameters := get_phase_parameters(int(state.hunt.get("global", 0)))
	var interval := int(parameters.interval)
	var budget := int(parameters.budget)
	result["budget"] = budget
	result["interval"] = interval
	var progress := int(state.hunt.get("deployment_progress", 0)) + 1
	state.hunt["deployment_progress"] = progress

	if progress < interval:
		if progress == interval - 1:
			var warning_coord := _choose_spawn_coord(state, state.make_rng("deployment_warning", state.world_tick))
			if not warning_coord.is_empty():
				var warning := {
					"coord": warning_coord,
					"arrives_at_tick": state.world_tick + 1,
					"direction": _direction_from_player(state.player.get("coord", []), warning_coord),
				}
				state.hunt["deployment_warnings"] = [warning]
				result["warnings"] = [warning]
		return result

	state.hunt["deployment_progress"] = progress - interval
	var counts := _active_counts(state, enemy_catalog)
	if (
		int(counts.normal) >= MAX_NORMAL
		and int(counts.elite) >= MAX_ELITE
	):
		return result
	var spawn_coord := _choose_spawn_coord(state, state.make_rng("deployment_coord", state.world_tick))
	if spawn_coord.is_empty():
		return result
	var enemy := _choose_enemy(
		state,
		enemy_catalog,
		budget,
		counts,
		state.make_rng("deployment_enemy", state.world_tick)
	)
	if enemy == null:
		return result
	var serial := maxi(1, int(state.hunt.get("next_entity_serial", state.board.entities.size() + 1)))
	var entity := _create_entity(state, enemy, spawn_coord, serial)
	state.hunt["next_entity_serial"] = serial + 1
	state.hunt["deployment_warnings"] = []
	state.board.entities.append(entity)
	_set_occupied(state.board, spawn_coord, str(entity.id))
	result["deployed"] = [str(entity.id)]
	return result


static func get_phase_parameters(global_hunt: int) -> Dictionary:
	if global_hunt >= 100:
		return {"interval": 1, "budget": 7}
	if global_hunt >= 80:
		return {"interval": 2, "budget": 6}
	if global_hunt >= 60:
		return {"interval": 3, "budget": 5}
	if global_hunt >= 40:
		return {"interval": 4, "budget": 4}
	if global_hunt >= 20:
		return {"interval": 5, "budget": 3}
	return {"interval": 6, "budget": 2}


static func _choose_enemy(
	state: Variant,
	enemy_catalog: Dictionary,
	budget: int,
	counts: Dictionary,
	rng: RandomNumberGenerator
) -> Resource:
	var candidates: Array[Resource] = []
	var hunt := int(state.hunt.get("global", 0))
	for raw_enemy in enemy_catalog.values():
		var enemy := raw_enemy as Resource
		if enemy == null or not str(enemy.id).begins_with("mx_"):
			continue
		if str(enemy.enemy_type) == "boss":
			continue
		if int(enemy.spawn_cost) > budget or int(enemy.hunt_minimum) > hunt:
			continue
		if str(enemy.enemy_type) == "elite" and int(counts.elite) >= MAX_ELITE:
			continue
		if str(enemy.enemy_type) == "normal" and int(counts.normal) >= MAX_NORMAL:
			continue
		if str(enemy.id) == "mx_red_executor" and int(counts.hunter) >= MAX_HUNTER:
			continue
		candidates.append(enemy)
	candidates.sort_custom(func(first: Resource, second: Resource) -> bool: return str(first.id) < str(second.id))
	if candidates.is_empty():
		return null
	return candidates[rng.randi_range(0, candidates.size() - 1)]


static func _spawn_cells(state: Variant, initial: bool = false) -> Array[Array]:
	var preferred: Array[Array] = []
	var fallback: Array[Array] = []
	var player_coord: Array = state.player.get("coord", [])
	for cell in state.board.cells:
		var coord: Array = cell.get("coord", [])
		var node_type := str(cell.get("node_type", "empty"))
		if node_type in [
			"start", "exit_candidate", "boss",
			"merchant", "safe_house", "upgrade", "teleport", "elite",
		]:
			continue
		if bool(cell.get("blocked", false)) or not state.board.get_entity_at(coord).is_empty():
			continue
		if _distance(coord, player_coord) <= (2 if initial else 1):
			continue
		var tags: Array = cell.get("terrain_tags", [])
		var on_macro_route := "macro_route" in tags
		var on_deployment_gate := "deployment_gate" in tags
		if initial:
			if on_macro_route:
				preferred.append(coord.duplicate())
			else:
				fallback.append(coord.duplicate())
		elif on_deployment_gate or (on_macro_route and str(cell.get("zone", "")) == "outer"):
			preferred.append(coord.duplicate())
		elif str(cell.get("zone", "")) == "outer":
			fallback.append(coord.duplicate())
	preferred.sort_custom(_sort_coords)
	fallback.sort_custom(_sort_coords)
	if not preferred.is_empty() and (not initial or preferred.size() >= INITIAL_ENEMY_IDS.size()):
		return preferred
	preferred.append_array(fallback)
	return preferred


static func _choose_spawn_coord(state: Variant, rng: RandomNumberGenerator) -> Array:
	var candidates := _spawn_cells(state, false)
	if candidates.is_empty():
		candidates = _spawn_cells(state, true)
	if candidates.is_empty():
		return []
	var player_coord: Array = state.player.get("coord", [])
	var best_score := -1
	var best_coords: Array[Array] = []
	for coord in candidates:
		var score := _distance(coord, player_coord)
		if score > best_score:
			best_score = score
			best_coords = [coord]
		elif score == best_score:
			best_coords.append(coord)
	return best_coords[rng.randi_range(0, best_coords.size() - 1)].duplicate()


static func _create_entity(
	state: Variant,
	enemy: Resource,
	coord: Array,
	turn_order: int
) -> Dictionary:
	var entity_id := "enemy:%06d:%s" % [turn_order, str(enemy.id)]
	var patrol_route: Array[Array] = [coord.duplicate()]
	for neighbor in state.board.get_neighbor_coords(coord, true):
		if patrol_route.size() >= 4:
			break
		patrol_route.append(neighbor.duplicate())
	return {
		"id": entity_id,
		"enemy_id": str(enemy.id),
		"coord": coord.duplicate(),
		"turn_order": turn_order,
		"behavior": str(enemy.map_behavior),
		"state": _initial_state(str(enemy.map_behavior)),
		"move_interval": int(enemy.move_interval),
		"vision_range": int(enemy.vision_range),
		"map_on_contact": str(enemy.map_on_contact),
		"guard_coord": coord.duplicate(),
		"last_known_coord": [],
		"memory_expire_tick": -1,
		"patrol_route": patrol_route,
		"patrol_index": 0,
		"carried_loot": {},
		"spawned_at_tick": int(state.world_tick),
		"last_acted_tick": -1,
		"next_action_tick": int(state.world_tick) + int(enemy.move_interval),
		"next_coord": coord.duplicate(),
		"hidden": str(enemy.id) == "mx_ambush_barrage",
	}


static func _active_counts(state: Variant, enemy_catalog: Dictionary) -> Dictionary:
	var counts := {"normal": 0, "elite": 0, "hunter": 0}
	for entity in state.board.entities:
		var enemy: Resource = enemy_catalog.get(str(entity.get("enemy_id", ""))) as Resource
		if enemy == null:
			continue
		if str(enemy.enemy_type) == "elite":
			counts["elite"] = int(counts.elite) + 1
		else:
			counts["normal"] = int(counts.normal) + 1
		if str(enemy.id) == "mx_red_executor":
			counts["hunter"] = int(counts.hunter) + 1
	return counts


static func _set_occupied(board: Variant, coord: Array, entity_id: String) -> void:
	var index: int = board.get_cell_index(coord)
	if index >= 0:
		board.cells[index]["occupied_entity_id"] = entity_id


static func _initial_state(behavior: String) -> String:
	match behavior:
		"guard": return "guard"
		"patrol": return "patrol"
		"loot": return "steal"
	return "idle"


static func _direction_from_player(player_coord: Array, target_coord: Array) -> String:
	if player_coord.size() != 2 or target_coord.size() != 2:
		return "未知"
	var dx := int(target_coord[0]) - int(player_coord[0])
	var dy := int(target_coord[1]) - int(player_coord[1])
	var horizontal := "东" if dx > 0 else "西" if dx < 0 else ""
	var vertical := "南" if dy > 0 else "北" if dy < 0 else ""
	return "%s%s" % [vertical, horizontal] if not (vertical + horizontal).is_empty() else "原地"


static func _distance(first: Array, second: Array) -> int:
	if first.size() != 2 or second.size() != 2:
		return 999
	return maxi(absi(int(first[0]) - int(second[0])), absi(int(first[1]) - int(second[1])))


static func _sort_coords(first: Array, second: Array) -> bool:
	if int(first[1]) == int(second[1]):
		return int(first[0]) < int(second[0])
	return int(first[1]) < int(second[1])

static func schedule_v2(state: Variant, milestone: String) -> Dictionary:
	if milestone in state.journey.deployments: return {}
	var candidates: Array = state.board.get_coords_by_node_type("empty")
	for coord in candidates:
		if state.board.get_cell(coord).get("v2_deep", false) or _distance(coord, state.player.coord) < 2: continue
		if not str(state.board.get_cell(coord).get("occupied_entity_id", "")).is_empty(): continue
		var warning := {"coord":coord.duplicate(),"arrives_at_tick":int(state.world_tick)+2,"direction":_direction_from_player(state.player.coord,coord),"milestone":milestone}
		state.hunt.deployment_warnings.append(warning)
		state.journey.deployments.append(milestone)
		return warning
	return {}

static func _resolve_v2_tick(state: Variant, catalog: Dictionary) -> Dictionary:
	if not catalog.has("mx_cache_hound"): return {"deployed":[],"warnings":state.hunt.deployment_warnings,"budget":0,"interval":0}
	var deployed: Array = []
	var remaining: Array = []
	for warning in state.hunt.deployment_warnings:
		if int(warning.arrives_at_tick) > int(state.world_tick):
			remaining.append(warning)
			continue
		var coord: Array = warning.coord
		if not str(state.board.get_cell(coord).get("occupied_entity_id", "")).is_empty() or coord == state.player.coord:
			warning.arrives_at_tick = int(state.world_tick)+1
			remaining.append(warning)
			continue
		var entity := _create_entity(state, catalog["mx_cache_hound"], coord, int(state.hunt.next_entity_serial))
		state.hunt.next_entity_serial += 1
		state.board.entities.append(entity)
		_set_occupied(state.board,coord,entity.id)
		deployed.append(entity.id)
	state.hunt.deployment_warnings = remaining
	return {"deployed":deployed,"warnings":remaining,"budget":0,"interval":0}
