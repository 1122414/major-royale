class_name ExtractionMetaProfile
extends RefCounted
## 模因远征局外档案。只保存可校验的目录 ID、装备实例和幂等结算记录。

const PROFILE_VERSION := 1
const MAX_SETTLEMENTS := 40
const EQUIPMENT_SLOTS := {
	"combat_protocol": "战斗协议",
	"protection_module": "防护模块",
	"exploration_tool": "探索工具",
}


static func create_profile() -> Dictionary:
	return {
		"version": PROFILE_VERSION,
		"recovery_credits": 0,
		"meme_samples": 0,
		"account_xp": 0,
		"account_level": 1,
		"warehouse": [],
		"blueprint_ids": [],
		"equipped_instance_ids": {},
		"owned_pet_ids": [],
		"active_pet_id": "",
		"next_instance_serial": 1,
		"settlements": {},
	}


static func sanitize_profile(
	value: Variant,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary
) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var output := create_profile()
	output["recovery_credits"] = clampi(int(source.get("recovery_credits", 0)), 0, 999999999)
	output["meme_samples"] = clampi(int(source.get("meme_samples", 0)), 0, 999999999)
	output["account_xp"] = clampi(int(source.get("account_xp", 0)), 0, 999999999)
	output["account_level"] = _level_for_xp(int(output.account_xp))
	var warehouse: Array[Dictionary] = []
	var seen_instances := {}
	var highest_serial := 0
	var raw_warehouse = source.get("warehouse", [])
	if raw_warehouse is Array:
		for raw_entry in raw_warehouse:
			if raw_entry is not Dictionary:
				continue
			var entry: Dictionary = raw_entry
			var equipment_id := str(entry.get("equipment_id", "")).left(96)
			var definition: Dictionary = equipment_catalog.get(equipment_id, {})
			var instance_id := str(entry.get("instance_id", "")).left(128)
			if definition.is_empty() or instance_id.is_empty() or seen_instances.has(instance_id):
				continue
			var max_durability := maxi(1, int(definition.get("durability", 1)))
			warehouse.append({
				"instance_id": instance_id,
				"equipment_id": equipment_id,
				"durability": clampi(int(entry.get("durability", max_durability)), 0, max_durability),
				"max_durability": max_durability,
				"insured": bool(entry.get("insured", false)),
				"acquired_run_id": str(entry.get("acquired_run_id", "")).left(96),
			})
			seen_instances[instance_id] = true
			highest_serial = maxi(highest_serial, _serial_from_instance_id(instance_id))
	output["warehouse"] = warehouse

	var blueprint_ids: Array[String] = []
	var raw_blueprints = source.get("blueprint_ids", [])
	if raw_blueprints is Array:
		for raw_id in raw_blueprints:
			var equipment_id := str(raw_id)
			if equipment_catalog.has(equipment_id) and equipment_id not in blueprint_ids:
				blueprint_ids.append(equipment_id)
	blueprint_ids.sort()
	output["blueprint_ids"] = blueprint_ids

	var equipped := {}
	var raw_equipped = source.get("equipped_instance_ids", {})
	if raw_equipped is Dictionary:
		for slot_id in EQUIPMENT_SLOTS:
			var instance_id := str(raw_equipped.get(slot_id, ""))
			var entry := _find_warehouse_entry(output, instance_id)
			if (
				not entry.is_empty()
				and int(entry.get("durability", 0)) > 0
				and str(equipment_catalog.get(str(entry.equipment_id), {}).get("slot", "")) == slot_id
			):
				equipped[slot_id] = instance_id
	output["equipped_instance_ids"] = equipped

	var owned_pet_ids: Array[String] = []
	var raw_pets = source.get("owned_pet_ids", [])
	if raw_pets is Array:
		for raw_id in raw_pets:
			var pet_id := str(raw_id)
			if pet_catalog.has(pet_id) and pet_id not in owned_pet_ids:
				owned_pet_ids.append(pet_id)
	owned_pet_ids.sort()
	output["owned_pet_ids"] = owned_pet_ids
	var active_pet_id := str(source.get("active_pet_id", ""))
	output["active_pet_id"] = active_pet_id if active_pet_id in owned_pet_ids else ""

	output["next_instance_serial"] = maxi(
		highest_serial + 1,
		clampi(int(source.get("next_instance_serial", 1)), 1, 99999999)
	)
	output["settlements"] = _sanitize_settlements(source.get("settlements", {}))
	_trim_settlements(output)
	return output


static func validate_profile(
	profile: Variant,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary
) -> bool:
	if profile is not Dictionary:
		return false
	var sanitized := sanitize_profile(profile, equipment_catalog, pet_catalog)
	return (
		int(profile.get("version", 0)) == PROFILE_VERSION
		and profile.get("warehouse", []) is Array
		and profile.get("blueprint_ids", []) is Array
		and profile.get("equipped_instance_ids", {}) is Dictionary
		and profile.get("owned_pet_ids", []) is Array
		and profile.get("settlements", {}) is Dictionary
		and int(sanitized.account_level) >= 1
	)


static func get_warehouse_entry(profile: Dictionary, instance_id: String) -> Dictionary:
	return _find_warehouse_entry(profile, instance_id).duplicate(true)


static func equip_instance(
	profile: Dictionary,
	instance_id: String,
	equipment_catalog: Dictionary
) -> Dictionary:
	var entry := _find_warehouse_entry(profile, instance_id)
	if entry.is_empty():
		return {"equipped": false, "reason": "装备实例不存在"}
	if int(entry.get("durability", 0)) <= 0:
		return {"equipped": false, "reason": "装备已损坏，需要先修理"}
	var equipment_id := str(entry.get("equipment_id", ""))
	var slot_id := str(equipment_catalog.get(equipment_id, {}).get("slot", ""))
	if not EQUIPMENT_SLOTS.has(slot_id):
		return {"equipped": false, "reason": "装备槽位无效"}
	var equipped: Dictionary = profile.get("equipped_instance_ids", {})
	equipped[slot_id] = instance_id
	profile["equipped_instance_ids"] = equipped
	return {"equipped": true, "slot_id": slot_id, "instance_id": instance_id}


static func unequip_slot(profile: Dictionary, slot_id: String) -> bool:
	if not EQUIPMENT_SLOTS.has(slot_id):
		return false
	var equipped: Dictionary = profile.get("equipped_instance_ids", {})
	if not equipped.has(slot_id):
		return false
	equipped.erase(slot_id)
	profile["equipped_instance_ids"] = equipped
	return true


static func select_pet(
	profile: Dictionary,
	pet_id: String,
	pet_catalog: Dictionary
) -> bool:
	if pet_id.is_empty():
		profile["active_pet_id"] = ""
		return true
	if not pet_catalog.has(pet_id) or pet_id not in profile.get("owned_pet_ids", []):
		return false
	profile["active_pet_id"] = pet_id
	return true


static func repair_instance(
	profile: Dictionary,
	instance_id: String,
	equipment_catalog: Dictionary
) -> Dictionary:
	var index := _find_warehouse_index(profile, instance_id)
	if index < 0:
		return {"repaired": false, "reason": "装备实例不存在"}
	var warehouse: Array = profile.get("warehouse", [])
	var entry: Dictionary = warehouse[index]
	var definition: Dictionary = equipment_catalog.get(str(entry.get("equipment_id", "")), {})
	var max_durability := maxi(1, int(definition.get("durability", entry.get("max_durability", 1))))
	var missing := maxi(0, max_durability - int(entry.get("durability", 0)))
	if missing <= 0:
		return {"repaired": false, "reason": "装备无需修理", "cost": 0}
	var cost := missing * 12
	if int(profile.get("recovery_credits", 0)) < cost:
		return {"repaired": false, "reason": "回收信用不足", "cost": cost}
	profile["recovery_credits"] = int(profile.recovery_credits) - cost
	entry["durability"] = max_durability
	entry["max_durability"] = max_durability
	warehouse[index] = entry
	profile["warehouse"] = warehouse
	return {"repaired": true, "cost": cost, "durability": max_durability}


static func insure_instance(profile: Dictionary, instance_id: String) -> Dictionary:
	var index := _find_warehouse_index(profile, instance_id)
	if index < 0:
		return {"insured": false, "reason": "装备实例不存在"}
	var warehouse: Array = profile.get("warehouse", [])
	var entry: Dictionary = warehouse[index]
	if int(entry.get("durability", 0)) <= 0:
		return {"insured": false, "reason": "损坏装备无法投保"}
	if bool(entry.get("insured", false)):
		return {"insured": false, "reason": "装备已经投保"}
	var cost := 18
	if int(profile.get("recovery_credits", 0)) < cost:
		return {"insured": false, "reason": "回收信用不足", "cost": cost}
	profile["recovery_credits"] = int(profile.recovery_credits) - cost
	entry["insured"] = true
	warehouse[index] = entry
	profile["warehouse"] = warehouse
	return {"insured": true, "cost": cost}


static func craft_equipment(
	profile: Dictionary,
	equipment_id: String,
	equipment_catalog: Dictionary
) -> Dictionary:
	if equipment_id not in profile.get("blueprint_ids", []):
		return {"crafted": false, "reason": "尚未取得该装备蓝图"}
	var definition: Dictionary = equipment_catalog.get(equipment_id, {})
	if definition.is_empty():
		return {"crafted": false, "reason": "装备目录不存在"}
	var costs := _craft_costs(str(definition.get("rarity", "common")))
	if int(profile.get("recovery_credits", 0)) < int(costs.credits):
		return {"crafted": false, "reason": "回收信用不足", "costs": costs}
	if int(profile.get("meme_samples", 0)) < int(costs.samples):
		return {"crafted": false, "reason": "模因样本不足", "costs": costs}
	profile["recovery_credits"] = int(profile.recovery_credits) - int(costs.credits)
	profile["meme_samples"] = int(profile.meme_samples) - int(costs.samples)
	var instance := _add_equipment_instance(profile, equipment_id, equipment_catalog, "blueprint")
	return {"crafted": true, "costs": costs, "instance": instance}


static func create_run_loadout(
	profile: Dictionary,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary
) -> Dictionary:
	var run_gear := {}
	var equipped: Dictionary = profile.get("equipped_instance_ids", {})
	for slot_id in EQUIPMENT_SLOTS:
		var instance_id := str(equipped.get(slot_id, ""))
		var entry := _find_warehouse_entry(profile, instance_id)
		if entry.is_empty() or int(entry.get("durability", 0)) <= 0:
			continue
		var equipment_id := str(entry.get("equipment_id", ""))
		if str(equipment_catalog.get(equipment_id, {}).get("slot", "")) != slot_id:
			continue
		run_gear[slot_id] = {
			"instance_id": instance_id,
			"equipment_id": equipment_id,
			"durability": int(entry.get("durability", 0)),
			"max_durability": int(entry.get("max_durability", 1)),
			"origin": "warehouse",
			"source_cargo_id": "",
		}
	var pet_id := str(profile.get("active_pet_id", ""))
	if not pet_catalog.has(pet_id) or pet_id not in profile.get("owned_pet_ids", []):
		pet_id = ""
	return {
		"equipped_run_gear": run_gear,
		"active_pet_id": pet_id,
	}


static func settle_run(
	profile: Dictionary,
	state: Variant,
	succeeded: bool,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary
) -> Dictionary:
	if state == null:
		return {"settled": false, "reason": "缺少一局状态"}
	var run_id := str(state.run_id).strip_edges().left(96)
	if run_id.is_empty():
		return {"settled": false, "reason": "一局缺少run_id"}
	var settlements: Dictionary = profile.get("settlements", {})
	if settlements.has(run_id):
		var previous: Dictionary = settlements[run_id]
		var repeated := previous.duplicate(true)
		repeated["settled"] = true
		repeated["already_settled"] = true
		return repeated

	var credits_gain := 0
	var samples_gain := 0
	var account_xp_gain: int = (
		20
		+ int(state.player.get("run_level", 1)) * 5
		+ state.defeated_entity_ids.size() * 3
		+ int(state.difficulty) * 5
		if succeeded
		else 5 + state.defeated_entity_ids.size() * 2
	)
	var extracted_names: Array[String] = []
	var lost_names: Array[String] = []
	var new_blueprint_ids: Array[String] = []
	var new_pet_ids: Array[String] = []
	var new_instances: Array[Dictionary] = []
	var cargo_items: Array = state.inventory.get("cargo_items", [])
	if succeeded:
		credits_gain += int(round(float(state.inventory.get("local_gold", 0)) * 0.5))
		for cargo in cargo_items:
			var catalog := str(cargo.get("catalog", ""))
			var content_id := str(cargo.get("content_id", ""))
			var quantity := maxi(1, int(cargo.get("quantity", 1)))
			extracted_names.append("%s×%d" % [str(cargo.get("name", content_id)), quantity])
			match catalog:
				"samples":
					samples_gain += quantity
				"equipment":
					if equipment_catalog.has(content_id):
						for _copy in quantity:
							new_instances.append(
								_add_equipment_instance(profile, content_id, equipment_catalog, run_id)
							)
						if content_id not in profile.get("blueprint_ids", []):
							profile.blueprint_ids.append(content_id)
							new_blueprint_ids.append(content_id)
				"pets":
					if pet_catalog.has(content_id) and content_id not in profile.get("owned_pet_ids", []):
						profile.owned_pet_ids.append(content_id)
						new_pet_ids.append(content_id)
				_:
					credits_gain += maxi(0, int(cargo.get("value", 0))) * quantity
		for raw_gear in state.inventory.get("equipped_run_gear", {}).values():
			if raw_gear is not Dictionary:
				continue
			var gear: Dictionary = raw_gear
			if str(gear.get("origin", "")) != "found":
				continue
			var equipment_id := str(gear.get("equipment_id", ""))
			if not equipment_catalog.has(equipment_id):
				continue
			new_instances.append(
				_add_equipment_instance(profile, equipment_id, equipment_catalog, run_id)
			)
			extracted_names.append(str(equipment_catalog[equipment_id].get("name", equipment_id)))
			if equipment_id not in profile.get("blueprint_ids", []):
				profile.blueprint_ids.append(equipment_id)
				new_blueprint_ids.append(equipment_id)
		if bool(state.contract.get("completed", false)):
			var contract_reward: Dictionary = state.contract.get("reward", {})
			credits_gain += maxi(0, int(contract_reward.get("credits", 0)))
			samples_gain += maxi(0, int(contract_reward.get("samples", 0)))
		if "mx_cargo_seal" in state.inventory.get("relic_ids", []):
			credits_gain += int(round(float(credits_gain) * 0.1))
	else:
		for cargo in cargo_items:
			lost_names.append("%s×%d" % [
				str(cargo.get("name", cargo.get("content_id", "货物"))),
				maxi(1, int(cargo.get("quantity", 1))),
			])
		for raw_gear in state.inventory.get("equipped_run_gear", {}).values():
			if raw_gear is Dictionary and str(raw_gear.get("origin", "")) == "found":
				var found_id := str(raw_gear.get("equipment_id", ""))
				lost_names.append(str(equipment_catalog.get(found_id, {}).get("name", found_id)))

	var damaged_instances: Array[Dictionary] = []
	var insured_instances: Array[String] = []
	if not succeeded:
		var durability_loss := 1 + (1 if int(state.difficulty) >= 2 else 0)
		for raw_gear in state.inventory.get("equipped_run_gear", {}).values():
			if raw_gear is not Dictionary or str(raw_gear.get("origin", "")) != "warehouse":
				continue
			var instance_id := str(raw_gear.get("instance_id", ""))
			var index := _find_warehouse_index(profile, instance_id)
			if index < 0:
				continue
			var warehouse: Array = profile.get("warehouse", [])
			var entry: Dictionary = warehouse[index]
			if bool(entry.get("insured", false)):
				entry["insured"] = false
				insured_instances.append(instance_id)
			else:
				var before := int(entry.get("durability", 0))
				entry["durability"] = maxi(0, before - durability_loss)
				damaged_instances.append({
					"instance_id": instance_id,
					"before": before,
					"after": int(entry.durability),
				})
			warehouse[index] = entry
			profile["warehouse"] = warehouse

	profile["recovery_credits"] = int(profile.get("recovery_credits", 0)) + credits_gain
	profile["meme_samples"] = int(profile.get("meme_samples", 0)) + samples_gain
	profile["account_xp"] = int(profile.get("account_xp", 0)) + account_xp_gain
	profile["account_level"] = _level_for_xp(int(profile.account_xp))
	profile.blueprint_ids.sort()
	profile.owned_pet_ids.sort()
	var result := {
		"settled": true,
		"already_settled": false,
		"run_id": run_id,
		"success": succeeded,
		"method": str(state.extraction.get("method", "")),
		"credits_gain": credits_gain,
		"samples_gain": samples_gain,
		"account_xp_gain": account_xp_gain,
		"credits_balance": int(profile.recovery_credits),
		"samples_balance": int(profile.meme_samples),
		"account_level": int(profile.account_level),
		"extracted_names": extracted_names,
		"lost_names": lost_names,
		"new_blueprint_ids": new_blueprint_ids,
		"new_pet_ids": new_pet_ids,
		"new_instances": new_instances,
		"damaged_instances": damaged_instances,
		"insured_instances": insured_instances,
		"settled_at": int(Time.get_unix_time_from_system()),
	}
	settlements[run_id] = result.duplicate(true)
	profile["settlements"] = settlements
	_trim_settlements(profile)
	return result


static func _add_equipment_instance(
	profile: Dictionary,
	equipment_id: String,
	equipment_catalog: Dictionary,
	acquired_run_id: String
) -> Dictionary:
	var definition: Dictionary = equipment_catalog.get(equipment_id, {})
	if definition.is_empty():
		return {}
	var serial := maxi(1, int(profile.get("next_instance_serial", 1)))
	var max_durability := maxi(1, int(definition.get("durability", 1)))
	var entry := {
		"instance_id": "mxgear:%06d:%s" % [serial, equipment_id],
		"equipment_id": equipment_id,
		"durability": max_durability,
		"max_durability": max_durability,
		"insured": false,
		"acquired_run_id": acquired_run_id.left(96),
	}
	var warehouse: Array = profile.get("warehouse", [])
	warehouse.append(entry)
	profile["warehouse"] = warehouse
	profile["next_instance_serial"] = serial + 1
	return entry.duplicate(true)


static func _find_warehouse_entry(profile: Dictionary, instance_id: String) -> Dictionary:
	var index := _find_warehouse_index(profile, instance_id)
	if index < 0:
		return {}
	return profile.get("warehouse", [])[index]


static func _find_warehouse_index(profile: Dictionary, instance_id: String) -> int:
	if instance_id.is_empty():
		return -1
	var warehouse: Array = profile.get("warehouse", [])
	for index in warehouse.size():
		if str(warehouse[index].get("instance_id", "")) == instance_id:
			return index
	return -1


static func _craft_costs(rarity: String) -> Dictionary:
	match rarity:
		"epic":
			return {"credits": 90, "samples": 6}
		"advanced":
			return {"credits": 65, "samples": 4}
	return {"credits": 40, "samples": 2}


static func _level_for_xp(account_xp: int) -> int:
	return 1 + maxi(0, account_xp) / 100


static func _serial_from_instance_id(instance_id: String) -> int:
	var pieces := instance_id.split(":")
	if pieces.size() < 2 or not pieces[1].is_valid_int():
		return 0
	return maxi(0, int(pieces[1]))


static func _sanitize_settlements(value: Variant) -> Dictionary:
	var output := {}
	if value is not Dictionary:
		return output
	for raw_run_id in value:
		var run_id := str(raw_run_id).strip_edges().left(96)
		var raw_result = value[raw_run_id]
		if run_id.is_empty() or raw_result is not Dictionary:
			continue
		var result: Dictionary = raw_result
		output[run_id] = {
			"settled": true,
			"already_settled": false,
			"run_id": run_id,
			"success": bool(result.get("success", false)),
			"method": str(result.get("method", "")).left(32),
			"credits_gain": clampi(int(result.get("credits_gain", 0)), 0, 9999999),
			"samples_gain": clampi(int(result.get("samples_gain", 0)), 0, 9999999),
			"account_xp_gain": clampi(int(result.get("account_xp_gain", 0)), 0, 9999999),
			"credits_balance": clampi(int(result.get("credits_balance", 0)), 0, 999999999),
			"samples_balance": clampi(int(result.get("samples_balance", 0)), 0, 999999999),
			"account_level": clampi(int(result.get("account_level", 1)), 1, 9999999),
			"extracted_names": _sanitize_string_array(result.get("extracted_names", [])),
			"lost_names": _sanitize_string_array(result.get("lost_names", [])),
			"new_blueprint_ids": _sanitize_string_array(result.get("new_blueprint_ids", [])),
			"new_pet_ids": _sanitize_string_array(result.get("new_pet_ids", [])),
			"new_instances": _sanitize_dict_array(result.get("new_instances", [])),
			"damaged_instances": _sanitize_dict_array(result.get("damaged_instances", [])),
			"insured_instances": _sanitize_string_array(result.get("insured_instances", [])),
			"settled_at": maxi(0, int(result.get("settled_at", 0))),
		}
	return output


static func _sanitize_string_array(value: Variant) -> Array[String]:
	var output: Array[String] = []
	if value is not Array:
		return output
	for raw_value in value:
		var normalized := str(raw_value).left(128)
		if not normalized.is_empty():
			output.append(normalized)
	return output


static func _sanitize_dict_array(value: Variant) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if value is not Array:
		return output
	for raw_value in value:
		if raw_value is Dictionary:
			output.append((raw_value as Dictionary).duplicate(true))
	return output


static func _trim_settlements(profile: Dictionary) -> void:
	var settlements: Dictionary = profile.get("settlements", {})
	if settlements.size() <= MAX_SETTLEMENTS:
		return
	var ordered: Array = settlements.keys()
	ordered.sort_custom(func(first: Variant, second: Variant) -> bool:
		return int(settlements[first].get("settled_at", 0)) < int(settlements[second].get("settled_at", 0))
	)
	while settlements.size() > MAX_SETTLEMENTS and not ordered.is_empty():
		settlements.erase(ordered.pop_front())
	profile["settlements"] = settlements
