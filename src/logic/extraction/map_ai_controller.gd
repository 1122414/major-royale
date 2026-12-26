class_name ExtractionMapAIController
extends RefCounted
## 确定性地图AI。实体按持久化 turn_order 排序，每个世界Tick最多行动一次。

const MovementResolverScript := preload("res://src/logic/extraction/movement_resolver.gd")
const EncounterBridgeScript := preload("res://src/logic/extraction/encounter_bridge.gd")


static func resolve_world_tick(
	state: Variant,
	enemy_catalog: Dictionary,
	movement_catalog: Dictionary
) -> Dictionary:
	var result := {
		"acted": [],
		"moved": [],
		"stolen": [],
		"encounter": {},
	}
	if state == null or not state.encounter.is_empty():
		return result
	var ordered: Array[Dictionary] = state.board.entities.duplicate()
	ordered.sort_custom(_sort_entities)
	for entity in ordered:
		if state.gameplay_version == 2 and (entity.get("v2_fixed", false) or (entity.get("v2_deep", false) and not state.journey.deep_entered)): continue
		if int(entity.get("last_acted_tick", -1)) == int(state.world_tick):
			continue
		if int(entity.get("next_action_tick", 0)) > int(state.world_tick):
			continue
		var enemy: Resource = enemy_catalog.get(str(entity.get("enemy_id", ""))) as Resource
		if enemy == null:
			continue
		_update_perception(state, entity)
		if bool(entity.get("hidden", false)) and _distance(entity.get("coord", []), state.player.get("coord", [])) <= int(enemy.vision_range):
			entity["hidden"] = false
		var start_coord: Array = entity.get("coord", [])
		var destination := _plan_destination(state, entity, enemy, movement_catalog)
		entity["last_acted_tick"] = int(state.world_tick)
		entity["next_action_tick"] = int(state.world_tick) + int(enemy.move_interval)
		result.acted.append(str(entity.get("id", "")))
		if destination != start_coord:
			_move_entity(state.board, entity, destination)
			result.moved.append({
				"entity_id": str(entity.get("id", "")),
				"from": start_coord,
				"to": destination,
			})
		_resolve_loot_contact(state, entity, result)
		if destination == state.player.get("coord", []):
			var contact_type := _contact_type(enemy, entity)
			if _is_extraction_contest(state, destination):
				contact_type = "extraction_contest"
			var context := EncounterBridgeScript.begin_encounter(
				state,
				str(entity.get("id", "")),
				contact_type,
				"enemy_tick"
			)
			result["encounter"] = context
			break
	_refresh_ghost_previews(state, enemy_catalog, movement_catalog)
	return result


static func refresh_ghost_previews(
	state: Variant,
	enemy_catalog: Dictionary,
	movement_catalog: Dictionary
) -> void:
	_refresh_ghost_previews(state, enemy_catalog, movement_catalog)


static func _refresh_ghost_previews(
	state: Variant,
	enemy_catalog: Dictionary,
	movement_catalog: Dictionary
) -> void:
	for entity in state.board.entities:
		var enemy: Resource = enemy_catalog.get(str(entity.get("enemy_id", ""))) as Resource
		if enemy == null:
			continue
		entity["next_coord"] = _plan_destination(state, entity, enemy, movement_catalog)


static func _update_perception(state: Variant, entity: Dictionary) -> void:
	var player_coord: Array = state.player.get("coord", [])
	var entity_coord: Array = entity.get("coord", [])
	var vision := int(entity.get("vision_range", 0))
	var noise := int(state.player.get("last_noise", 0))
	var noise_coord: Array = state.player.get("last_noise_coord", player_coord)
	var sees_player := _distance(entity_coord, player_coord) <= vision
	var hears_player := noise > 0 and _distance(entity_coord, noise_coord) <= vision + noise
	if sees_player or hears_player:
		entity["last_known_coord"] = player_coord.duplicate()
		entity["memory_expire_tick"] = int(state.world_tick) + 3
		if str(entity.get("behavior", "")) != "loot":
			entity["state"] = "chase"
	elif int(entity.get("memory_expire_tick", -1)) < int(state.world_tick):
		entity["last_known_coord"] = []
		match str(entity.get("behavior", "")):
			"guard": entity["state"] = "guard"
			"patrol": entity["state"] = "patrol"
			"loot": entity["state"] = "steal"
			_: entity["state"] = "idle"


static func _plan_destination(
	state: Variant,
	entity: Dictionary,
	enemy: Resource,
	movement_catalog: Dictionary
) -> Array:
	var current: Array = entity.get("coord", [])
	if state.gameplay_version == 2 and entity.get("v2_fixed", false): return current.duplicate()
	if str(enemy.enemy_type) == "boss":
		return current.duplicate()
	var target := _select_target(state, entity)
	if target.is_empty() or target == current:
		return current.duplicate()
	var pattern = movement_catalog.get(str(enemy.movement_pattern_id), {})
	if pattern is not Dictionary:
		return current.duplicate()
	var candidates: Array[Dictionary] = []
	var occupied_ids := {}
	for other_entity in state.board.entities:
		if str(other_entity.get("id", "")) != str(entity.get("id", "")):
			occupied_ids[state.board.coord_key(other_entity.get("coord", []))] = true
	var enemy_pattern: Dictionary = (pattern as Dictionary).duplicate(true)
	enemy_pattern["requires_revealed_target"] = false
	enemy_pattern["consumes_item"] = false
	for coord in state.board.get_active_coords():
		if coord == current:
			continue
		if occupied_ids.has(state.board.coord_key(coord)) and coord != state.player.get("coord", []):
			continue
		var preview: Dictionary = MovementResolverScript.preview(state.board, current, coord, enemy_pattern)
		if not bool(preview.get("valid", false)):
			continue
		var destination: Array = preview.get("destination", coord)
		if occupied_ids.has(state.board.coord_key(destination)) and destination != state.player.get("coord", []):
			continue
		var score := _distance(destination, target) * 100
		if str(entity.get("state", "")) == "flee":
			score = -_distance(destination, state.player.get("coord", [])) * 100
		score += int(destination[1]) * 11 + int(destination[0])
		candidates.append({"coord": destination.duplicate(), "score": score})
	if candidates.is_empty():
		return current.duplicate()
	candidates.sort_custom(_sort_plans)
	var chosen: Array = candidates[0].coord
	if str(entity.get("behavior", "")) == "guard":
		var guard_coord: Array = entity.get("guard_coord", current)
		if _distance(chosen, guard_coord) > 2:
			return current.duplicate()
	return chosen.duplicate()


static func _select_target(state: Variant, entity: Dictionary) -> Array:
	var player_coord: Array = state.player.get("coord", [])
	if str(entity.get("enemy_id", "")) == "mx_red_executor":
		var active_site_id := str(state.extraction.get("active_site_id", ""))
		for site in state.extraction.get("sites", []):
			if str(site.get("id", "")) == active_site_id and site.get("coord", []) is Array:
				return (site.get("coord", []) as Array).duplicate()
	if str(entity.get("state", "")) == "chase":
		return player_coord.duplicate()
	if str(entity.get("state", "")) == "flee":
		return _farthest_outer_coord(state, player_coord)
	if str(entity.get("behavior", "")) == "loot":
		var loot_target := _nearest_available_loot(state, entity.get("coord", []))
		if not loot_target.is_empty():
			return loot_target
	var last_known: Array = entity.get("last_known_coord", [])
	if not last_known.is_empty():
		return last_known.duplicate()
	match str(entity.get("behavior", "")):
		"guard":
			return (entity.get("guard_coord", entity.get("coord", [])) as Array).duplicate()
		"patrol":
			var route: Array = entity.get("patrol_route", [])
			if not route.is_empty():
				var current_index := 0
				for index in route.size():
					if route[index] == entity.get("coord", []):
						current_index = index
						break
				var next_index := (current_index + 1) % route.size()
				return (route[next_index] as Array).duplicate()
	return (entity.get("coord", []) as Array).duplicate()


static func _nearest_available_loot(state: Variant, start_coord: Array) -> Array:
	var best: Array = []
	var best_distance := 999
	for cell in state.board.cells:
		if str(cell.get("node_type", "")) not in ["loot", "treasure"]:
			continue
		if str(cell.get("reward_state", "")) != "available":
			continue
		var coord: Array = cell.get("coord", [])
		var distance := _distance(start_coord, coord)
		if distance < best_distance or (distance == best_distance and state.board.coord_key(coord) < state.board.coord_key(best)):
			best_distance = distance
			best = coord.duplicate()
	return best


static func _farthest_outer_coord(state: Variant, player_coord: Array) -> Array:
	var best := player_coord.duplicate()
	var best_distance := -1
	for cell in state.board.cells:
		if str(cell.get("zone", "")) != "outer":
			continue
		var coord: Array = cell.get("coord", [])
		var distance := _distance(coord, player_coord)
		if distance > best_distance:
			best_distance = distance
			best = coord.duplicate()
	return best


static func _resolve_loot_contact(state: Variant, entity: Dictionary, result: Dictionary) -> void:
	if str(entity.get("behavior", "")) != "loot" or not entity.get("carried_loot", {}).is_empty():
		return
	var index: int = state.board.get_cell_index(entity.get("coord", []))
	if index < 0:
		return
	var cell: Dictionary = state.board.cells[index]
	if str(cell.get("node_type", "")) not in ["loot", "treasure"] or str(cell.get("reward_state", "")) != "available":
		return
	var stolen := {
		"node_coord": (cell.get("coord", []) as Array).duplicate(),
		"payload_id": str(cell.get("payload_id", "")),
		"node_type": str(cell.get("node_type", "")),
	}
	entity["carried_loot"] = stolen
	entity["state"] = "flee"
	state.board.cells[index]["reward_state"] = "stolen"
	state.board.cells[index]["payload_id"] = ""
	result.stolen.append({
		"entity_id": str(entity.get("id", "")),
		"loot": stolen,
	})


static func _move_entity(board: Variant, entity: Dictionary, destination: Array) -> void:
	var old_coord: Array = entity.get("coord", [])
	var old_index: int = board.get_cell_index(old_coord)
	if old_index >= 0 and str(board.cells[old_index].get("occupied_entity_id", "")) == str(entity.get("id", "")):
		board.cells[old_index]["occupied_entity_id"] = ""
	entity["coord"] = destination.duplicate()
	var new_index: int = board.get_cell_index(destination)
	if new_index >= 0:
		board.cells[new_index]["occupied_entity_id"] = str(entity.get("id", ""))


static func _contact_type(enemy: Resource, entity: Dictionary) -> String:
	var configured := str(enemy.map_on_contact)
	if configured in ["pursued", "guard_intercept", "ambush", "extraction_contest", "core_boss"]:
		return configured
	return "guard_intercept" if str(entity.get("behavior", "")) == "guard" else "pursued"


static func _is_extraction_contest(state: Variant, coord: Array) -> bool:
	if state == null or str(state.extraction.get("status", "")) not in ["charging", "contested"]:
		return false
	var active_site_id := str(state.extraction.get("active_site_id", ""))
	for site in state.extraction.get("sites", []):
		if str(site.get("id", "")) == active_site_id:
			return site.get("coord", []) == coord
	return false


static func _distance(first: Array, second: Array) -> int:
	if first.size() != 2 or second.size() != 2:
		return 999
	return maxi(absi(int(first[0]) - int(second[0])), absi(int(first[1]) - int(second[1])))


static func _sort_entities(first: Dictionary, second: Dictionary) -> bool:
	var first_order := int(first.get("turn_order", 0))
	var second_order := int(second.get("turn_order", 0))
	if first_order == second_order:
		return str(first.get("id", "")) < str(second.get("id", ""))
	return first_order < second_order


static func _sort_plans(first: Dictionary, second: Dictionary) -> bool:
	var first_score := int(first.get("score", 0))
	var second_score := int(second.get("score", 0))
	if first_score == second_score:
		var first_coord: Array = first.get("coord", [])
		var second_coord: Array = second.get("coord", [])
		return "%02d:%02d" % [int(first_coord[1]), int(first_coord[0])] < "%02d:%02d" % [int(second_coord[1]), int(second_coord[0])]
	return first_score < second_score
