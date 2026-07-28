class_name ExtractionCargoSystem
extends RefCounted
## 六格货物栏。货物只保存目录 ID、数量、占格和估值，不保存 Resource 引用。


static func used_slots(state: Variant) -> int:
	if state == null:
		return 0
	var total := 0
	for cargo in state.inventory.get("cargo_items", []):
		total += maxi(1, int(cargo.get("slots", 1)))
	return total


static func free_slots(state: Variant) -> int:
	if state == null:
		return 0
	return maxi(0, int(state.inventory.get("cargo_capacity", 6)) - used_slots(state))


static func total_value(state: Variant) -> int:
	if state == null:
		return 0
	var total := 0
	for cargo in state.inventory.get("cargo_items", []):
		total += maxi(0, int(cargo.get("value", 0))) * maxi(1, int(cargo.get("quantity", 1)))
	return total


static func preview_add(state: Variant, reward: Dictionary) -> Dictionary:
	if state == null or reward.is_empty():
		return {"fits": false, "reason": "货物无效", "additional_slots": 0}
	var normalized := normalize_reward(reward)
	if normalized.is_empty():
		return {"fits": false, "reason": "货物字段无效", "additional_slots": 0}
	var stack_index := _find_stack_index(state, normalized)
	var additional_slots := int(normalized.slots)
	if stack_index >= 0:
		var current: Dictionary = state.inventory.cargo_items[stack_index]
		if int(current.get("quantity", 1)) < int(current.get("stack_limit", 1)):
			additional_slots = 0
	return {
		"fits": additional_slots <= free_slots(state),
		"reason": "" if additional_slots <= free_slots(state) else "货物栏已满",
		"additional_slots": additional_slots,
		"stack_index": stack_index,
		"used_slots": used_slots(state),
		"free_slots": free_slots(state),
	}


static func add_reward(state: Variant, reward: Dictionary) -> Dictionary:
	var preview := preview_add(state, reward)
	if not bool(preview.get("fits", false)):
		return {
			"added": false,
			"reason": str(preview.get("reason", "无法放入货物栏")),
			"reward": normalize_reward(reward),
		}
	var normalized := normalize_reward(reward)
	var stack_index := int(preview.get("stack_index", -1))
	if stack_index >= 0 and int(preview.get("additional_slots", 1)) == 0:
		var current: Dictionary = state.inventory.cargo_items[stack_index]
		current["quantity"] = mini(
			int(current.get("stack_limit", 1)),
			int(current.get("quantity", 1)) + int(normalized.quantity)
		)
		state.inventory.cargo_items[stack_index] = current
		return {"added": true, "stacked": true, "cargo": current.duplicate(true)}
	var serial := maxi(1, int(state.inventory.get("next_cargo_serial", 1)))
	normalized["cargo_id"] = "cargo:%06d:%s" % [serial, str(normalized.content_id)]
	state.inventory["next_cargo_serial"] = serial + 1
	var cargo_items: Array = state.inventory.get("cargo_items", [])
	cargo_items.append(normalized)
	state.inventory["cargo_items"] = cargo_items
	return {"added": true, "stacked": false, "cargo": normalized.duplicate(true)}


static func replace_reward(
	state: Variant,
	cargo_id: String,
	reward: Dictionary
) -> Dictionary:
	if state == null:
		return {"replaced": false, "reason": "缺少一局状态"}
	var removed := discard(state, cargo_id)
	if not bool(removed.get("discarded", false)):
		return {"replaced": false, "reason": "待替换货物不存在"}
	var added := add_reward(state, reward)
	if bool(added.get("added", false)):
		return {
			"replaced": true,
			"discarded": removed.get("cargo", {}),
			"added": added.get("cargo", {}),
		}
	var cargo_items: Array = state.inventory.get("cargo_items", [])
	cargo_items.append(removed.get("cargo", {}))
	state.inventory["cargo_items"] = cargo_items
	return {"replaced": false, "reason": "替换后仍无足够空间"}


static func discard(state: Variant, cargo_id: String) -> Dictionary:
	if state == null or cargo_id.is_empty():
		return {"discarded": false}
	var cargo_items: Array = state.inventory.get("cargo_items", [])
	for index in cargo_items.size():
		if str(cargo_items[index].get("cargo_id", "")) == cargo_id:
			var removed: Dictionary = cargo_items.pop_at(index)
			state.inventory["cargo_items"] = cargo_items
			return {"discarded": true, "cargo": removed}
	return {"discarded": false}


static func normalize_reward(value: Variant) -> Dictionary:
	if value is not Dictionary:
		return {}
	var source: Dictionary = value
	var content_id := str(source.get("content_id", source.get("id", ""))).strip_edges().left(96)
	var catalog := str(source.get("catalog", "")).strip_edges().left(32)
	if content_id.is_empty() or catalog.is_empty():
		return {}
	var stack_limit := clampi(int(source.get("stack_limit", 1)), 1, 99)
	return {
		"cargo_id": str(source.get("cargo_id", "")).left(128),
		"catalog": catalog,
		"content_id": content_id,
		"name": str(source.get("name", content_id)).left(64),
		"quantity": clampi(int(source.get("quantity", 1)), 1, stack_limit),
		"stack_limit": stack_limit,
		"slots": clampi(int(source.get("slots", 1)), 1, 6),
		"value": clampi(int(source.get("value", 0)), 0, 999999),
		"source": str(source.get("source", "")).left(64),
		"secured": bool(source.get("secured", false)),
	}


static func sanitize_items(value: Variant, capacity: int) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if value is not Array:
		return output
	var occupied := 0
	for raw_item in value:
		var normalized := normalize_reward(raw_item)
		if normalized.is_empty():
			continue
		var slots := int(normalized.slots)
		if occupied + slots > capacity:
			continue
		output.append(normalized)
		occupied += slots
	return output


static func _find_stack_index(state: Variant, reward: Dictionary) -> int:
	var cargo_items: Array = state.inventory.get("cargo_items", [])
	for index in cargo_items.size():
		var current: Dictionary = cargo_items[index]
		if (
			str(current.get("catalog", "")) == str(reward.catalog)
			and str(current.get("content_id", "")) == str(reward.content_id)
			and int(current.get("stack_limit", 1)) > 1
		):
			return index
	return -1
