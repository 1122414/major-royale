class_name ExtractionSupportSystem
extends RefCounted
## 局内装备、元精与地图道具。固定效果只读取目录字段，不增加基础能量或基础抽牌。

const EQUIPMENT_SLOTS := [
	"combat_protocol",
	"protection_module",
	"exploration_tool",
]
const RELIC_EFFECTS := {
	"mx_discarded_index": {"merchant_discount": 4},
	"mx_pity_counter": {"opening_pity": 1},
	"mx_backup_script_slot": {"preserve_first_script": 1},
	"mx_trending_badge": {"opening_heat": 1},
	"mx_silent_scanner": {"opening_reveal_radius": 1},
	"mx_overload_fuse": {"first_overload_reduction": 1},
	"mx_hunter_receipt": {"kill_gold": 3},
	"mx_merchant_coupon": {"merchant_discount": 8},
	"mx_cargo_seal": {"settlement_value_percent": 10},
	"mx_deployment_clock": {"first_deployment_delay": 1},
	"mx_protocol_bridge": {"cross_archetype_limit": 1},
	"mx_core_fragment": {"boss_damage": 2},
}
const CargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")


static func apply_profile_loadout(state: Variant, loadout: Dictionary) -> void:
	if state == null:
		return
	var raw_gear = loadout.get("equipped_run_gear", {})
	state.inventory["equipped_run_gear"] = (
		(raw_gear as Dictionary).duplicate(true)
		if raw_gear is Dictionary
		else {}
	)
	state.inventory["active_pet_id"] = str(loadout.get("active_pet_id", ""))
	state.inventory["pet_cooldown_until_tick"] = 0
	state.inventory["run_effect_flags"] = {}
	var cargo_bonus := get_equipment_effect(state, "cargo_slots")
	state.inventory["cargo_capacity"] = 6 + clampi(cargo_bonus, 0, 2)


static func apply_starting_map_effects(state: Variant) -> Dictionary:
	if state == null or state.board == null or state.board.cells.is_empty():
		return {"applied": false}
	var radius := get_equipment_effect(state, "opening_reveal_radius")
	if has_relic(state, "mx_silent_scanner"):
		radius += 1
	var revealed: Array[Array] = []
	if radius > 0:
		revealed = state.board.reveal_around(state.player.get("coord", []), radius + 1)
	return {"applied": radius > 0, "reveal_radius_bonus": radius, "revealed": revealed}


static func get_equipment_effect(state: Variant, effect_id: String) -> int:
	if state == null or effect_id.is_empty():
		return 0
	var total := 0
	for raw_gear in state.inventory.get("equipped_run_gear", {}).values():
		if raw_gear is not Dictionary:
			continue
		var equipment_id := str(raw_gear.get("equipment_id", ""))
		var definition: Dictionary = Config.equipment.get(equipment_id, {})
		var effect: Dictionary = definition.get("effect", {})
		total += int(effect.get(effect_id, 0))
	return total


static func get_relic_effect(state: Variant, effect_id: String) -> int:
	if state == null or effect_id.is_empty():
		return 0
	var total := 0
	for relic_id in state.inventory.get("relic_ids", []):
		var effect: Dictionary = RELIC_EFFECTS.get(str(relic_id), {})
		total += int(effect.get(effect_id, 0))
	return total


static func has_relic(state: Variant, relic_id: String) -> bool:
	return state != null and relic_id in state.inventory.get("relic_ids", [])


static func get_active_pet(state: Variant) -> Dictionary:
	if state == null:
		return {}
	return Config.pets.get(str(state.inventory.get("active_pet_id", "")), {}).duplicate(true)


static func temporary_equip_from_cargo(state: Variant, cargo_id: String) -> Dictionary:
	if state == null:
		return {"equipped": false, "reason": "缺少一局状态"}
	var current_cell: Dictionary = state.board.get_cell(state.player.get("coord", []))
	if str(current_cell.get("node_type", "")) != "safe_house":
		return {"equipped": false, "reason": "新装备只能在安全屋临时换装"}
	var cargo_items: Array = state.inventory.get("cargo_items", [])
	var cargo_index := -1
	var cargo: Dictionary = {}
	for index in cargo_items.size():
		if str(cargo_items[index].get("cargo_id", "")) == cargo_id:
			cargo_index = index
			cargo = cargo_items[index]
			break
	if cargo_index < 0 or str(cargo.get("catalog", "")) != "equipment":
		return {"equipped": false, "reason": "货物中不存在该装备"}
	var equipment_id := str(cargo.get("content_id", ""))
	var definition: Dictionary = Config.equipment.get(equipment_id, {})
	var slot_id := str(definition.get("slot", ""))
	if not EQUIPMENT_SLOTS.has(slot_id):
		return {"equipped": false, "reason": "装备槽位无效"}
	var run_gear: Dictionary = state.inventory.get("equipped_run_gear", {})
	var previous: Dictionary = run_gear.get(slot_id, {})
	if str(previous.get("origin", "")) == "found":
		var returned_reward := {
			"catalog": "equipment",
			"content_id": str(previous.get("equipment_id", "")),
			"name": str(Config.equipment.get(str(previous.get("equipment_id", "")), {}).get("name", "临时装备")),
			"quantity": 1,
			"stack_limit": 1,
			"slots": 1,
			"value": 60,
			"source": "safe_house_swap",
		}
		var removed := CargoSystemScript.discard(state, cargo_id)
		if not bool(removed.get("discarded", false)):
			return {"equipped": false, "reason": "待装配货物已变化"}
		var returned := CargoSystemScript.add_reward(state, returned_reward)
		if not bool(returned.get("added", false)):
			CargoSystemScript.add_reward(state, removed.get("cargo", {}))
			return {"equipped": false, "reason": "货物栏没有空间收回当前临时装备"}
	else:
		var removed := CargoSystemScript.discard(state, cargo_id)
		if not bool(removed.get("discarded", false)):
			return {"equipped": false, "reason": "待装配货物已变化"}
	run_gear[slot_id] = {
		"instance_id": "",
		"equipment_id": equipment_id,
		"durability": maxi(1, int(definition.get("durability", 1))),
		"max_durability": maxi(1, int(definition.get("durability", 1))),
		"origin": "found",
		"source_cargo_id": cargo_id,
	}
	state.inventory["equipped_run_gear"] = run_gear
	return {
		"equipped": true,
		"slot_id": slot_id,
		"equipment_id": equipment_id,
		"replaced": previous.duplicate(true),
	}


static func use_map_item(state: Variant, item_id: String) -> Dictionary:
	if state == null:
		return {"used": false, "reason": "缺少一局状态"}
	var utility_items: Array = state.inventory.get("utility_items", [])
	if item_id not in utility_items:
		return {"used": false, "reason": "未持有该地图道具"}
	var result := {"used": false, "item_id": item_id}
	match item_id:
		"mx_route_scanner":
			var revealed: Array[Array] = state.board.reveal_around(
				state.player.get("coord", []),
				2
			)
			result = {"used": true, "item_id": item_id, "revealed": revealed, "message": "路线探针揭示周围分支"}
		"mx_coffee_cell":
			var before := int(state.player.get("action_points", 0))
			state.player["action_points"] = mini(
				int(state.player.get("max_action_points", 18)),
				before + 4
			)
			state.hunt["global"] = mini(100, int(state.hunt.get("global", 0)) + 2)
			result = {
				"used": true,
				"item_id": item_id,
				"restored_ap": int(state.player.action_points) - before,
				"hunt_gain": 2,
				"message": "咖啡电池恢复行动力并增加2追猎",
			}
		"mx_emergency_beacon":
			if str(state.extraction.get("status", "")) not in ["charging", "contested"]:
				return {"used": false, "reason": "应急信标只能在撤离倒计时中使用"}
			state.extraction["remaining_ticks"] = maxi(
				0,
				int(state.extraction.get("remaining_ticks", 0)) - 1
			)
			if int(state.extraction.get("remaining_ticks", 0)) <= 0:
				state.extraction["status"] = "awaiting_confirmation"
				var active_site_id := str(state.extraction.get("active_site_id", ""))
				for site_index in state.extraction.get("sites", []).size():
					if str(state.extraction.sites[site_index].get("id", "")) == active_site_id:
						state.extraction.sites[site_index]["status"] = "awaiting_confirmation"
						break
			state.hunt["global"] = mini(100, int(state.hunt.get("global", 0)) + 5)
			result = {
				"used": true,
				"item_id": item_id,
				"remaining_ticks": int(state.extraction.remaining_ticks),
				"hunt_gain": 5,
				"message": "应急信标缩短1 Tick并增加5追猎",
			}
		_:
			return {"used": false, "reason": "该道具由移动系统使用"}
	if bool(result.get("used", false)):
		utility_items.erase(item_id)
		state.inventory["utility_items"] = utility_items
	return result


static func use_pet_active(state: Variant) -> Dictionary:
	if state == null:
		return {"used": false, "reason": "缺少一局状态"}
	var pet := get_active_pet(state)
	if pet.is_empty():
		return {"used": false, "reason": "未携带元精"}
	var cooldown_until := int(state.inventory.get("pet_cooldown_until_tick", 0))
	if int(state.world_tick) < cooldown_until:
		return {"used": false, "reason": "元精主动冷却至Tick %d" % cooldown_until}
	var active: Dictionary = pet.get("map_active", {})
	var active_id := str(active.get("id", ""))
	var result := {"used": false, "pet_id": str(pet.get("id", ""))}
	match active_id:
		"reveal_branch":
			result = {
				"used": true,
				"pet_id": str(pet.id),
				"revealed": state.board.reveal_around(
					state.player.get("coord", []),
					maxi(1, int(active.get("radius", 2)))
				),
				"message": "寻径蛾揭示附近分支",
			}
		"delay_enemy":
			var nearest_index := _nearest_enemy_index(state)
			if nearest_index < 0:
				return {"used": false, "reason": "当前地图没有可延迟敌人"}
			var ticks := maxi(1, int(active.get("ticks", 1)))
			state.board.entities[nearest_index]["next_action_tick"] = (
				int(state.board.entities[nearest_index].get("next_action_tick", state.world_tick))
				+ ticks
			)
			result = {
				"used": true,
				"pet_id": str(pet.id),
				"entity_id": str(state.board.entities[nearest_index].get("id", "")),
				"message": "缓存狐延迟最近敌人%d Tick" % ticks,
			}
		"rewind_safe":
			var target: Array = state.player.get("last_safe_coord", [])
			if target.size() != 2 or not state.board.has_active_coord(target):
				return {"used": false, "reason": "没有可回溯的安全坐标"}
			state.player["coord"] = target.duplicate()
			state.board.set_cell_flag(target, "visited", true)
			result = {
				"used": true,
				"pet_id": str(pet.id),
				"destination": target.duplicate(),
				"message": "回声水母回溯到最近安全坐标",
			}
		_:
			return {"used": false, "reason": "元精主动尚未注册"}
	if bool(result.get("used", false)):
		state.inventory["pet_cooldown_until_tick"] = int(state.world_tick) + maxi(
			1,
			int(active.get("cooldown_ticks", 1))
		)
	return result


static func sanitize_run_gear(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for slot_id in EQUIPMENT_SLOTS:
		var raw_gear = value.get(slot_id, {})
		if raw_gear is not Dictionary:
			continue
		var gear: Dictionary = raw_gear
		var equipment_id := str(gear.get("equipment_id", "")).left(96)
		var definition: Dictionary = Config.equipment.get(equipment_id, {})
		if definition.is_empty() or str(definition.get("slot", "")) != slot_id:
			continue
		var max_durability := maxi(1, int(definition.get("durability", 1)))
		var origin := str(gear.get("origin", "warehouse"))
		output[slot_id] = {
			"instance_id": str(gear.get("instance_id", "")).left(128),
			"equipment_id": equipment_id,
			"durability": clampi(int(gear.get("durability", max_durability)), 0, max_durability),
			"max_durability": max_durability,
			"origin": origin if origin in ["warehouse", "found"] else "warehouse",
			"source_cargo_id": str(gear.get("source_cargo_id", "")).left(128),
		}
	return output


static func _nearest_enemy_index(state: Variant) -> int:
	var best_index := -1
	var best_distance := 999
	var player_coord: Array = state.player.get("coord", [])
	for index in state.board.entities.size():
		var entity: Dictionary = state.board.entities[index]
		var coord: Array = entity.get("coord", [])
		if coord.size() != 2:
			continue
		var distance := maxi(
			absi(int(coord[0]) - int(player_coord[0])),
			absi(int(coord[1]) - int(player_coord[1]))
		)
		if distance < best_distance:
			best_distance = distance
			best_index = index
	return best_index
