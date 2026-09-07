class_name ExtractionBehaviorLog
extends RefCounted
## 仅写本地的模因远征行为日志；不包含用户名、设备标识或网络信息。

const SCHEMA_VERSION := 1
const LOG_DIRECTORY := "user://meme_extraction_telemetry"
const SUMMARY_DIRECTORY := "user://meme_extraction_telemetry/summaries"


static func create_metrics() -> Dictionary:
	return {
		"route": [],
		"movement_counts": {},
		"play_events": [],
		"tester_id": "",
		"started_at_unix": 0,
		"battles_started": 0,
		"battles_won": 0,
		"last_battle_enemy_id": "",
		"last_battle_victory": false,
		"events_resolved": 0,
		"nodes_resolved": 0,
		"extraction_decisions": 0,
		"extraction_revealed_at_step": -1,
		"moved_after_extraction_reveal": false,
		"summary_logged": false,
	}


static func sanitize_metrics(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var route: Array[Array] = []
	for raw_coord in source.get("route", []):
		if raw_coord is Array and raw_coord.size() == 2:
			route.append([int(raw_coord[0]), int(raw_coord[1])])
	var counts := {}
	var raw_counts = source.get("movement_counts", {})
	if raw_counts is Dictionary:
		for raw_id in raw_counts:
			var movement_id := str(raw_id).strip_edges().left(64)
			if not movement_id.is_empty():
				counts[movement_id] = clampi(int(raw_counts[raw_id]), 0, 100000)
	return {
		"route": route.slice(0, 10000),
		"play_events": (source.get("play_events", []) as Array).slice(0, 500) if source.get("play_events", []) is Array else [],
		"movement_counts": counts,
		"tester_id": _sanitize_tester_id(str(source.get("tester_id", ""))),
		"started_at_unix": maxi(0, int(source.get("started_at_unix", 0))),
		"battles_started": clampi(int(source.get("battles_started", 0)), 0, 10000),
		"battles_won": clampi(int(source.get("battles_won", 0)), 0, 10000),
		"last_battle_enemy_id": str(source.get("last_battle_enemy_id", "")).left(96),
		"last_battle_victory": bool(source.get("last_battle_victory", false)),
		"events_resolved": clampi(int(source.get("events_resolved", 0)), 0, 10000),
		"nodes_resolved": clampi(int(source.get("nodes_resolved", 0)), 0, 10000),
		"extraction_decisions": clampi(int(source.get("extraction_decisions", 0)), 0, 10000),
		"extraction_revealed_at_step": clampi(
			int(source.get("extraction_revealed_at_step", -1)),
			-1,
			10000
		),
		"moved_after_extraction_reveal": bool(source.get("moved_after_extraction_reveal", false)),
		"summary_logged": bool(source.get("summary_logged", false)),
	}


static func start_run(state: Variant) -> void:
	if state == null:
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	if int(metrics.started_at_unix) <= 0:
		metrics["started_at_unix"] = int(Time.get_unix_time_from_system())
	if metrics.route.is_empty():
		metrics.route.append((state.player.get("coord", [0, 0]) as Array).duplicate())
	state.inventory["run_metrics"] = metrics
	write_event(state, "run_started", {
		"difficulty": int(state.difficulty),
		"protocol_id": str(state.protocol_id),
		"contract_id": str(state.contract.get("id", "")),
		"template_id": str(state.board.template_id),
	})


static func set_tester_id(state: Variant, tester_id: String) -> void:
	if state == null:
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	metrics["tester_id"] = _sanitize_tester_id(tester_id)
	state.inventory["run_metrics"] = metrics


static func record_movement(state: Variant, movement_id: String, result: Dictionary) -> void:
	if state == null or not bool(result.get("success", false)):
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	var destination: Array = result.get("destination", state.player.get("coord", []))
	if destination.size() == 2:
		metrics.route.append(destination.duplicate())
	var counts: Dictionary = metrics.movement_counts
	counts[movement_id] = int(counts.get(movement_id, 0)) + 1
	metrics["movement_counts"] = counts
	var any_revealed := false
	for site in state.extraction.get("sites", []):
		if str(site.get("status", "hidden")) != "hidden":
			any_revealed = true
			break
	if any_revealed:
		if int(metrics.extraction_revealed_at_step) < 0:
			metrics["extraction_revealed_at_step"] = maxi(0, metrics.route.size() - 1)
		else:
			metrics["moved_after_extraction_reveal"] = true
	state.inventory["run_metrics"] = metrics
	write_event(state, "movement", {
		"movement_id": movement_id,
		"destination": destination.duplicate(),
		"tick_advanced": int(result.get("tick_advanced", 0)),
		"ap": int(state.player.get("action_points", 0)),
		"hunt": int(state.hunt.get("global", 0)),
		"combo": int(state.hunt.get("combo", 0)),
	})


static func record_battle_started(state: Variant, context: Dictionary) -> void:
	if state == null:
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	metrics["battles_started"] = int(metrics.battles_started) + 1
	state.inventory["run_metrics"] = metrics
	write_event(state, "battle_started", {
		"enemy_id": str(context.get("enemy_id", "")),
		"contact_type": str(context.get("contact_type", "")),
	})


static func record_battle_result(state: Variant, victory: bool, result: Dictionary) -> void:
	if state == null:
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	if victory:
		metrics["battles_won"] = int(metrics.battles_won) + 1
	metrics["last_battle_enemy_id"] = str(result.get("enemy_id", "")).left(96)
	metrics["last_battle_victory"] = victory
	state.inventory["run_metrics"] = metrics
	write_event(state, "battle_result", {
		"victory": victory,
		"enemy_id": str(result.get("enemy_id", "")),
		"remaining_hp": int(state.player.get("hp", 0)),
		"run_xp": int(state.player.get("run_xp", 0)),
	})


static func record_node(state: Variant, action_id: String, result: Dictionary) -> void:
	if state == null or not bool(result.get("applied", false)):
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	metrics["nodes_resolved"] = int(metrics.nodes_resolved) + 1
	if str(result.get("kind", "")) == "event":
		metrics["events_resolved"] = int(metrics.events_resolved) + 1
	state.inventory["run_metrics"] = metrics
	write_event(state, "node_resolved", {
		"kind": str(result.get("kind", "")),
		"action_id": action_id,
		"event_id": str(result.get("event_id", "")),
	})


static func record_extraction_action(state: Variant, action_id: String, result: Dictionary) -> void:
	if state == null or not bool(result.get("success", false)):
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	if action_id in ["start", "confirm", "cancel", "emergency"]:
		metrics["extraction_decisions"] = int(metrics.extraction_decisions) + 1
	state.inventory["run_metrics"] = metrics
	write_event(state, "extraction_action", {
		"action_id": action_id,
		"status": str(state.extraction.get("status", "")),
		"method": str(state.extraction.get("method", "")),
		"remaining_ticks": int(state.extraction.get("remaining_ticks", 0)),
	})


static func build_summary(
	state: Variant,
	succeeded: bool,
	settlement: Dictionary = {}
) -> Dictionary:
	if state == null:
		return {}
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	var unique_coords := {}
	var deepest_zone := "outer"
	for coord in metrics.route:
		unique_coords[state.board.coord_key(coord)] = true
		var zone := str(state.board.get_cell(coord).get("zone", "outer"))
		if zone == "core" or (zone == "deep" and deepest_zone == "outer"):
			deepest_zone = zone
	var upgraded_cards: Array[String] = []
	var deck: Array = state.inventory.get("deck", [])
	for raw_index in state.inventory.get("upgraded_indices", []):
		var index := int(raw_index)
		if index >= 0 and index < deck.size():
			upgraded_cards.append(str(deck[index]))
	var death_enemy_id := ""
	if not succeeded:
		death_enemy_id = str(state.encounter.get("enemy_id", ""))
		if death_enemy_id.is_empty():
			death_enemy_id = str(metrics.get("last_battle_enemy_id", ""))
		if death_enemy_id.is_empty():
			death_enemy_id = str(settlement.get("last_enemy_id", ""))
	return {
		"schema_version": SCHEMA_VERSION,
		"run_id": str(state.run_id),
		"tester_id": str(metrics.tester_id),
		"started_at_unix": int(metrics.started_at_unix),
		"duration_seconds": (
			maxi(0, int(Time.get_unix_time_from_system()) - int(metrics.started_at_unix))
			if int(metrics.started_at_unix) > 0
			else 0
		),
		"seed": int(state.seed),
		"difficulty": int(state.difficulty),
		"protocol_id": str(state.protocol_id),
		"contract_id": str(state.contract.get("id", "")),
		"contract_completed": bool(state.contract.get("completed", false)),
		"outcome": "extracted" if succeeded else "failed",
		"extraction_method": str(state.extraction.get("method", "")),
		"world_tick": int(state.world_tick),
		"route": metrics.route.duplicate(true),
		"route_steps": maxi(0, metrics.route.size() - 1),
		"unique_nodes": unique_coords.size(),
		"deepest_zone": deepest_zone,
		"battles_started": int(metrics.battles_started),
		"battles_won": int(metrics.battles_won),
		"events_resolved": int(metrics.events_resolved),
		"nodes_resolved": int(metrics.nodes_resolved),
		"extraction_decisions": int(metrics.extraction_decisions),
		"attempted_extraction": int(metrics.extraction_decisions) > 0,
		"extraction_revealed": int(metrics.extraction_revealed_at_step) >= 0,
		"moved_after_extraction_reveal": bool(metrics.moved_after_extraction_reveal),
		"death_enemy_id": death_enemy_id,
		"final_hunt": int(state.hunt.get("global", 0)),
		"final_combo": int(state.hunt.get("combo", 0)),
		"overload_stacks": int(state.player.get("overload_stacks", 0)),
		"deck_ids": deck.duplicate(),
		"play_events": metrics.play_events.duplicate(true),
		"gameplay_version": state.gameplay_version,
		"upgraded_card_ids": upgraded_cards,
		"relic_ids": (state.inventory.get("relic_ids", []) as Array).duplicate(),
		"equipped_run_gear": (state.inventory.get("equipped_run_gear", {}) as Dictionary).duplicate(true),
		"active_pet_id": str(state.inventory.get("active_pet_id", "")),
		"movement_counts": metrics.movement_counts.duplicate(true),
		"tutorial_seen_steps": (
			(state.inventory.get("tutorial", {}).get("seen_steps", []) as Array).size()
		),
		"tutorial_completed": (
			(state.inventory.get("tutorial", {}).get("seen_steps", []) as Array).size() >= 5
		),
	}


static func finalize(
	state: Variant,
	succeeded: bool,
	settlement: Dictionary = {}
) -> Dictionary:
	if state == null:
		return {}
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	var summary := build_summary(state, succeeded, settlement)
	if bool(metrics.summary_logged):
		return summary
	metrics["summary_logged"] = true
	state.inventory["run_metrics"] = metrics
	write_event(state, "run_summary", summary)
	if _writes_allowed():
		_ensure_directory(SUMMARY_DIRECTORY)
		var path := "%s/%s.json" % [SUMMARY_DIRECTORY, _safe_filename(str(state.run_id))]
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(summary, "\t"))
			file.close()
	return summary


static func write_event(state: Variant, event_type: String, payload: Dictionary = {}) -> bool:
	if state == null or not _writes_allowed():
		return false
	_ensure_directory(LOG_DIRECTORY)
	var path := "%s/%s.jsonl" % [LOG_DIRECTORY, _safe_filename(str(state.run_id))]
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.seek_end()
	file.store_line(JSON.stringify({
		"schema_version": SCHEMA_VERSION,
		"event_type": event_type.left(64),
		"run_id": str(state.run_id).left(128),
		"world_tick": int(state.world_tick),
		"recorded_at_unix": int(Time.get_unix_time_from_system()),
		"payload": payload.duplicate(true),
	}))
	file.close()
	return true


static func _writes_allowed() -> bool:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var scene := (loop as SceneTree).current_scene
		if scene != null and str(scene.scene_file_path).begins_with("res://tests/"):
			return false
	return true


static func _ensure_directory(user_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(user_path))


static func _safe_filename(value: String) -> String:
	var output := ""
	for character in value.left(128):
		if _is_safe_ascii(character) or character in ["_", "-", "."]:
			output += character
		else:
			output += "_"
	return output if not output.is_empty() else "unknown-run"


static func _sanitize_tester_id(value: String) -> String:
	var output := ""
	for character in value.strip_edges().left(32):
		if _is_safe_ascii(character) or character in ["_", "-", "."]:
			output += character
	return output


static func _is_safe_ascii(character: String) -> bool:
	if character.length() != 1:
		return false
	var code := character.unicode_at(0)
	return (
		(code >= 48 and code <= 57)
		or (code >= 65 and code <= 90)
		or (code >= 97 and code <= 122)
	)


static func record_play(state: Variant, kind: String, detail: Dictionary = {}) -> void:
	if state == null:
		return
	var metrics := sanitize_metrics(state.inventory.get("run_metrics", {}))
	var events: Array = metrics.play_events
	events.append({"kind": kind.left(40), "tick": int(state.world_tick), "detail": detail.duplicate(true)})
	metrics["play_events"] = events.slice(maxi(0, events.size() - 500))
	state.inventory["run_metrics"] = metrics
	write_event(state, kind, detail)
