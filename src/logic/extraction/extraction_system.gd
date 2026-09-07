class_name ExtractionSystem
extends RefCounted
## 撤离点揭示、倒计时、争夺、取消与最终确认。抵达出口永不自动结束一局。

const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const CargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const EMERGENCY_HUNT_THRESHOLD := 80
const EMERGENCY_MIN_SACRIFICE_VALUE := 60


static func setup_sites(state: Variant, extraction_coords: Array) -> Array[Dictionary]:
	if state == null:
		return []
	var coords: Array = extraction_coords.duplicate(true)
	coords.sort_custom(_sort_coords)
	var sites: Array[Dictionary] = []
	for index in coords.size():
		var kind := "stable"
		var reveal_rule := "tick"
		var base_ticks := 2
		if index == 1:
			kind = "fast"
			reveal_rule = "risk_or_contract"
			base_ticks = 1
		elif index >= 2:
			reveal_rule = "contract"
		sites.append({
			"id": "exit:%02d:%s" % [index, kind],
			"coord": (coords[index] as Array).duplicate(),
			"kind": kind,
			"reveal_rule": reveal_rule,
			"reveal_tick": 8,
			"base_ticks": base_ticks,
			"status": "hidden",
			"extended_by_executor": false,
		})
	state.extraction = {
		"sites": sites,
		"active_site_id": "",
		"remaining_ticks": 0,
		"status": "inactive",
		"method": "",
		"completed_tick": -1,
		"decision_count": 0,
		"history": [],
		"emergency_sacrifice": {},
	}
	_sync_site_cells(state)
	return sites.duplicate(true)


static func refresh_sites(state: Variant) -> Dictionary:
	if state == null:
		return {"revealed": []}
	var revealed: Array[String] = []
	var sites: Array = state.extraction.get("sites", [])
	for index in sites.size():
		var site: Dictionary = sites[index]
		if str(site.get("status", "hidden")) != "hidden":
			continue
		var reveal_rule := str(site.get("reveal_rule", "tick"))
		var should_reveal := false
		match reveal_rule:
			"tick":
				should_reveal = int(state.world_tick) >= int(site.get("reveal_tick", 8))
			"risk_or_contract":
				should_reveal = (
					int(state.hunt.get("global", 0)) >= 60
					or bool(state.contract.get("completed", false))
				)
			"contract":
				should_reveal = bool(state.contract.get("completed", false))
		if should_reveal:
			site["status"] = "revealed"
			sites[index] = site
			revealed.append(str(site.id))
	state.extraction["sites"] = sites
	if not revealed.is_empty() and str(state.extraction.get("status", "inactive")) == "inactive":
		state.extraction["status"] = "revealed"
	_sync_site_cells(state)
	return {"revealed": revealed}


static func reveal_next_sites(state: Variant, count: int = 1) -> Dictionary:
	if state == null:
		return {"revealed": []}
	var revealed: Array[String] = []
	var sites: Array = state.extraction.get("sites", [])
	for index in sites.size():
		if revealed.size() >= maxi(0, count):
			break
		var site: Dictionary = sites[index]
		if str(site.get("status", "hidden")) != "hidden":
			continue
		site["status"] = "revealed"
		sites[index] = site
		revealed.append(str(site.get("id", "")))
	state.extraction["sites"] = sites
	if not revealed.is_empty() and str(state.extraction.get("status", "inactive")) == "inactive":
		state.extraction["status"] = "revealed"
	_sync_site_cells(state)
	return {"revealed": revealed}


static func activate_core_site(state: Variant) -> Dictionary:
	if state == null:
		return {}
	for site in state.extraction.get("sites", []):
		if str(site.get("kind", "")) == "core":
			return site.duplicate(true)
	var boss_coords: Array = state.board.get_coords_by_node_type("boss")
	if boss_coords.is_empty():
		return {}
	var site := {
		"id": "exit:core",
		"coord": boss_coords[0].duplicate(),
		"kind": "core",
		"reveal_rule": "boss",
		"reveal_tick": int(state.world_tick),
		"base_ticks": 1,
		"status": "revealed",
		"extended_by_executor": false,
	}
	var sites: Array = state.extraction.get("sites", [])
	sites.append(site)
	state.extraction["sites"] = sites
	state.extraction["status"] = "revealed"
	if state.gameplay_version == 2 and state.journey.deep_entered:
		state.extraction.active_site_id = site.id
		state.extraction.remaining_ticks = 0
		state.extraction.status = "awaiting_confirmation"
		site.status = "awaiting_confirmation"
	_sync_site_cells(state)
	return site.duplicate(true)


static func get_site_at_coord(state: Variant, coord: Array) -> Dictionary:
	if state == null:
		return {}
	for site in state.extraction.get("sites", []):
		if site.get("coord", []) == coord:
			return (site as Dictionary).duplicate(true)
	return {}


static func get_active_site(state: Variant) -> Dictionary:
	if state == null:
		return {}
	var active_id := str(state.extraction.get("active_site_id", ""))
	for site in state.extraction.get("sites", []):
		if str(site.get("id", "")) == active_id:
			return (site as Dictionary).duplicate(true)
	return {}


static func get_emergency_preview(state: Variant, site_id: String) -> Dictionary:
	var result := {
		"available": false,
		"reason": "无法应急撤离",
		"required_hunt": EMERGENCY_HUNT_THRESHOLD,
		"required_cargo_value": EMERGENCY_MIN_SACRIFICE_VALUE,
		"cargo": {},
		"cargo_value": 0,
	}
	if state == null or site_id.is_empty():
		result["reason"] = "撤离点无效"
		return result
	if str(state.extraction.get("status", "")) in [
		"charging", "contested", "awaiting_confirmation", "complete",
	]:
		result["reason"] = "已有撤离流程正在进行"
		return result
	var site_index := _find_site_index(state, site_id)
	if site_index < 0:
		result["reason"] = "撤离点不存在"
		return result
	var site: Dictionary = state.extraction.sites[site_index]
	if str(site.get("status", "hidden")) != "revealed":
		result["reason"] = "撤离点尚未开放"
		return result
	if site.get("coord", []) != state.player.get("coord", []):
		result["reason"] = "必须位于撤离点"
		return result
	if int(state.hunt.get("global", 0)) < EMERGENCY_HUNT_THRESHOLD:
		result["reason"] = "追猎达到%d后才可应急抛载" % EMERGENCY_HUNT_THRESHOLD
		return result
	var cargo := _highest_value_cargo(state.inventory.get("cargo_items", []))
	if cargo.is_empty():
		result["reason"] = "至少需要一件货物用于抛载"
		return result
	var cargo_value := _cargo_total_value(cargo)
	if cargo_value < EMERGENCY_MIN_SACRIFICE_VALUE:
		result["reason"] = "最高价值货物估值需达到%d" % EMERGENCY_MIN_SACRIFICE_VALUE
		return result
	result["available"] = true
	result["reason"] = ""
	result["cargo"] = cargo.duplicate(true)
	result["cargo_value"] = cargo_value
	return result


static func emergency(state: Variant, site_id: String) -> Dictionary:
	var preview := get_emergency_preview(state, site_id)
	if not bool(preview.get("available", false)):
		return {
			"completed": false,
			"reason": str(preview.get("reason", "无法应急撤离")),
			"preview": preview,
		}
	var cargo: Dictionary = preview.get("cargo", {})
	var removed := CargoSystemScript.discard(state, str(cargo.get("cargo_id", "")))
	if not bool(removed.get("discarded", false)):
		return {"completed": false, "reason": "待抛载货物已变化"}
	var site_index := _find_site_index(state, site_id)
	state.extraction["active_site_id"] = site_id
	state.extraction["remaining_ticks"] = 0
	state.extraction["status"] = "complete"
	state.extraction["method"] = "emergency"
	state.extraction["completed_tick"] = int(state.world_tick)
	state.extraction["decision_count"] = int(state.extraction.get("decision_count", 0)) + 1
	state.extraction["emergency_sacrifice"] = (
		removed.get("cargo", {}) as Dictionary
	).duplicate(true)
	state.extraction.sites[site_index]["status"] = "complete"
	_append_history(state, "emergency")
	_sync_site_cells(state)
	return {
		"completed": true,
		"method": "emergency",
		"world_tick": int(state.world_tick),
		"contract_completed": bool(state.contract.get("completed", false)),
		"sacrificed": removed.get("cargo", {}),
		"sacrificed_value": int(preview.get("cargo_value", 0)),
	}


static func begin(state: Variant, site_id: String) -> Dictionary:
	if state == null or site_id.is_empty():
		return {"started": false, "reason": "撤离点无效"}
	if str(state.extraction.get("status", "")) in ["charging", "contested", "awaiting_confirmation"]:
		return {"started": false, "reason": "已有撤离正在进行"}
	var site_index := _find_site_index(state, site_id)
	if site_index < 0:
		return {"started": false, "reason": "撤离点不存在"}
	var site: Dictionary = state.extraction.sites[site_index]
	if str(site.get("status", "hidden")) != "revealed":
		return {"started": false, "reason": "撤离点尚未开放"}
	if site.get("coord", []) != state.player.get("coord", []):
		return {"started": false, "reason": "必须位于撤离点"}
	var kind := str(site.get("kind", "stable"))
	state.extraction["active_site_id"] = site_id
	state.extraction["remaining_ticks"] = maxi(1, int(site.get("base_ticks", 2)))
	state.extraction["status"] = "charging"
	state.extraction["method"] = kind
	state.extraction["decision_count"] = int(state.extraction.get("decision_count", 0)) + 1
	site["status"] = "charging"
	state.extraction.sites[site_index] = site
	if kind == "fast":
		PressureSystemScript.add_global_hunt(state, 8)
		state.hunt["deployment_progress"] = int(state.hunt.get("deployment_progress", 0)) + 2
		_append_history(state, "start_fast")
	else:
		_append_history(state, "start_%s" % kind)
	_sync_site_cells(state)
	return {
		"started": true,
		"site": site.duplicate(true),
		"remaining_ticks": int(state.extraction.remaining_ticks),
		"risk_hunt": 8 if kind == "fast" else 0,
	}


static func advance_charging_tick(
	state: Variant,
	encounter: Dictionary = {}
) -> Dictionary:
	if state == null or str(state.extraction.get("status", "")) not in ["charging", "contested"]:
		return {"advanced": false}
	var active_index := _find_site_index(state, str(state.extraction.get("active_site_id", "")))
	if active_index < 0:
		return {"advanced": false, "reason": "活动撤离点丢失"}
	var site: Dictionary = state.extraction.sites[active_index]
	var remaining := maxi(0, int(state.extraction.get("remaining_ticks", 0)) - 1)
	var extended := false
	if (
		not encounter.is_empty()
		and str(encounter.get("enemy_id", "")) == "mx_red_executor"
		and not bool(site.get("extended_by_executor", false))
	):
		remaining += 1
		site["extended_by_executor"] = true
		extended = true
	state.extraction["remaining_ticks"] = remaining
	if not encounter.is_empty():
		state.extraction["status"] = "contested"
		site["status"] = "contested"
	elif remaining <= 0:
		state.extraction["status"] = "awaiting_confirmation"
		site["status"] = "awaiting_confirmation"
	else:
		state.extraction["status"] = "charging"
		site["status"] = "charging"
	state.extraction.sites[active_index] = site
	_append_history(state, "wait")
	_sync_site_cells(state)
	return {
		"advanced": true,
		"remaining_ticks": remaining,
		"contested": not encounter.is_empty(),
		"extended": extended,
		"ready": str(state.extraction.get("status", "")) == "awaiting_confirmation",
	}


static func resume_after_contest(state: Variant) -> Dictionary:
	if state == null or str(state.extraction.get("status", "")) != "contested":
		return {"resumed": false}
	var site_index := _find_site_index(state, str(state.extraction.get("active_site_id", "")))
	if site_index < 0:
		return {"resumed": false}
	var ready := int(state.extraction.get("remaining_ticks", 0)) <= 0
	state.extraction["status"] = "awaiting_confirmation" if ready else "charging"
	state.extraction.sites[site_index]["status"] = str(state.extraction.status)
	_sync_site_cells(state)
	return {"resumed": true, "ready": ready}


static func cancel(state: Variant) -> Dictionary:
	if state == null or str(state.extraction.get("status", "")) not in ["charging", "contested", "awaiting_confirmation"]:
		return {"cancelled": false, "reason": "当前没有可取消的撤离"}
	var site_index := _find_site_index(state, str(state.extraction.get("active_site_id", "")))
	if site_index >= 0:
		state.extraction.sites[site_index]["status"] = "revealed"
	state.extraction["active_site_id"] = ""
	state.extraction["remaining_ticks"] = 0
	state.extraction["status"] = "revealed"
	state.extraction["method"] = ""
	_append_history(state, "cancel")
	_sync_site_cells(state)
	return {"cancelled": true, "world_tick": int(state.world_tick)}


static func confirm(state: Variant) -> Dictionary:
	if state == null or str(state.extraction.get("status", "")) != "awaiting_confirmation":
		return {"completed": false, "reason": "撤离倒计时尚未完成"}
	var site_index := _find_site_index(state, str(state.extraction.get("active_site_id", "")))
	if site_index < 0:
		return {"completed": false, "reason": "活动撤离点丢失"}
	state.extraction["status"] = "complete"
	state.extraction["completed_tick"] = int(state.world_tick)
	state.extraction.sites[site_index]["status"] = "complete"
	_append_history(state, "confirm")
	_sync_site_cells(state)
	return {
		"completed": true,
		"method": str(state.extraction.get("method", "stable")),
		"world_tick": int(state.world_tick),
		"contract_completed": bool(state.contract.get("completed", false)),
	}


static func _find_site_index(state: Variant, site_id: String) -> int:
	var sites: Array = state.extraction.get("sites", [])
	for index in sites.size():
		if str(sites[index].get("id", "")) == site_id:
			return index
	return -1


static func _highest_value_cargo(value: Variant) -> Dictionary:
	if value is not Array:
		return {}
	var selected: Dictionary = {}
	var selected_value := -1
	for raw_cargo in value:
		if raw_cargo is not Dictionary:
			continue
		var cargo: Dictionary = raw_cargo
		var cargo_value := _cargo_total_value(cargo)
		if (
			cargo_value > selected_value
			or (
				cargo_value == selected_value
				and str(cargo.get("cargo_id", "")) < str(selected.get("cargo_id", ""))
			)
		):
			selected = cargo
			selected_value = cargo_value
	return selected.duplicate(true)


static func _cargo_total_value(cargo: Dictionary) -> int:
	return maxi(0, int(cargo.get("value", 0))) * maxi(1, int(cargo.get("quantity", 1)))


static func _append_history(state: Variant, action: String) -> void:
	var history: Array = state.extraction.get("history", [])
	history.append({"tick": int(state.world_tick), "action": action.left(32)})
	state.extraction["history"] = history


static func _sync_site_cells(state: Variant) -> void:
	for site in state.extraction.get("sites", []):
		var index: int = state.board.get_cell_index(site.get("coord", []))
		if index < 0:
			continue
		state.board.cells[index]["extraction_state"] = str(site.get("status", "hidden"))
		if str(site.get("status", "hidden")) != "hidden":
			state.board.cells[index]["revealed"] = true


static func _sort_coords(first: Array, second: Array) -> bool:
	if int(first[1]) == int(second[1]):
		return int(first[0]) < int(second[0])
	return int(first[1]) < int(second[1])

static func deep_preview(state: Variant) -> Dictionary:
	if state == null or state.gameplay_version != 2: return {"allowed":false,"reason":"当前版本没有深入区域"}
	if state.journey.deep_entered: return {"allowed":false,"reason":"本局已开启深入区域，最多一段"}
	if state.world_tick < 8: return {"allowed":false,"reason":"出口第8步开放后可选择深入"}
	if not state.encounter.is_empty() or state.extraction.status in ["complete","failed","charging","contested","awaiting_confirmation"]: return {"allowed":false,"reason":"先完成当前遭遇或取消撤离"}
	var near := false
	for n in state.board.get_neighbor_coords(state.player.coord):
		if state.board.get_cell(n).get("v2_deep", false): near = true
	if not near: return {"allowed":false,"reason":"请先抵达深入区域入口旁"}
	var simulated = load("res://src/logic/extraction/extraction_run_state.gd").from_dict(state.to_dict())
	var warning: Dictionary = load("res://src/logic/extraction/deployment_director.gd").schedule_v2(simulated,"deep")
	return {"allowed":not warning.is_empty(),"reason":"" if not warning.is_empty() else "增援落点暂时被占用，请稍后再试","warning":warning,"cargo_value":CargoSystemScript.total_value(state)}

static func enter_deep(state: Variant) -> Dictionary:
	var preview := deep_preview(state)
	if not preview.allowed: return {"entered":false,"reason":preview.reason}
	var warning: Dictionary = load("res://src/logic/extraction/deployment_director.gd").schedule_v2(state,"deep")
	state.journey.deep_entered = true
	PressureSystemScript.add_global_hunt(state, 20)
	load("res://src/logic/extraction/behavior_log.gd").record_play(state,"deepen",{"cargo_value":CargoSystemScript.total_value(state),"warning":warning})
	return {"entered":true,"warning":warning}
