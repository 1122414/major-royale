class_name ExtractionNodeEconomy
extends RefCounted

const CORE_V2 := preload("res://src/logic/extraction/core_v2.gd")
const V2_REWARDS := preload("res://src/logic/extraction/v2_rewards.gd")
## 节点奖励与商店。进入节点的世界 Tick 已由 WorldTurnResolver 支付，本模块不推进时间。

const CargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const ContractSystemScript := preload("res://src/logic/extraction/contract_system.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")

const MEME_RELICS := [
	{"id": "mx_discarded_index", "name": "废弃索引", "description": "游商商品价格 -4 局内金币。"},
	{"id": "mx_pity_counter", "name": "保底计数器", "description": "每场战斗开始时获得 1 点保底。"},
	{"id": "mx_backup_script_slot", "name": "备用脚本槽", "description": "每场战斗首次录制的脚本可保留到下一回合。"},
	{"id": "mx_trending_badge", "name": "热榜徽章", "description": "每场战斗开始时获得 1 点热度。"},
	{"id": "mx_silent_scanner", "name": "静默扫描器", "description": "远征开始时额外揭示周围路线。"},
	{"id": "mx_overload_fuse", "name": "过载保险丝", "description": "本局远征首次过载受到的伤害 -1。"},
	{"id": "mx_hunter_receipt", "name": "猎手回执", "description": "每次击败敌人获得 3 局内金币。"},
	{"id": "mx_merchant_coupon", "name": "商人折扣券", "description": "游商商品价格 -8 局内金币。"},
	{"id": "mx_cargo_seal", "name": "货舱封条", "description": "成功撤离时，结算信用收益 +10%。"},
	{"id": "mx_deployment_clock", "name": "部署时钟", "description": "本局远征首次敌方部署延后 1 Tick。"},
	{"id": "mx_protocol_bridge", "name": "跨协议桥", "description": "每回合跨流派转译触发上限 +1。"},
	{"id": "mx_core_fragment", "name": "核心碎片", "description": "对首领的每段卡牌伤害 +2。"},
]
const EVENT_IDS := [
	"mx_event_broken_index",
	"mx_event_gray_site",
	"mx_event_trend_sink",
	"mx_event_bug_bounty",
	"mx_event_abandoned_cache",
	"mx_event_false_extraction",
	"mx_event_protocol_fork",
	"mx_event_ownerless_vault",
	"mx_event_maintenance_broadcast",
	"mx_event_core_echo",
]


static func enter_node(
	state: Variant,
	coord: Array,
	card_catalog: Dictionary,
	item_catalog: Dictionary,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary,
	loot_catalog: Dictionary
) -> Dictionary:
	if state == null:
		return {"kind": "none"}
	var index: int = state.board.get_cell_index(coord)
	if index < 0:
		return {"kind": "none"}
	var cell: Dictionary = state.board.cells[index]
	var node_type := str(cell.get("node_type", "empty"))
	match node_type:
		"loot":
			return _resolve_supply(state, index, item_catalog, loot_catalog)
		"treasure":
			return _resolve_treasure(state, index, equipment_catalog, pet_catalog, loot_catalog)
		"merchant":
			return {
				"kind": "merchant",
				"shop": ensure_shop(state, coord, card_catalog, item_catalog),
			}
		"safe_house":
			return {
				"kind": "safe_house",
				"available": str(cell.get("reward_state", "available")) == "available",
			}
		"upgrade":
			return {
				"kind": "upgrade",
				"choices": get_upgrade_choices(state, coord, card_catalog),
				"available": str(cell.get("reward_state", "available")) == "available",
			}
		"event":
			return {
				"kind": "event",
				"event_id": str(cell.get("payload_id", "")),
				"available": str(cell.get("reward_state", "available")) == "available",
			}
		"teleport":
			return {
				"kind": "teleport",
				"target": get_teleport_target(state, coord),
				"available": true,
			}
		"exit_candidate", "boss":
			return {"kind": node_type}
	return {"kind": node_type}


static func interact_node(
	state: Variant,
	coord: Array,
	action_id: String,
	card_catalog: Dictionary
) -> Dictionary:
	if state == null:
		return {"applied": false, "reason": "缺少一局状态"}
	if CORE_V2.enabled(state) and (coord != state.player.coord or not state.encounter.is_empty()):
		return {"applied":false,"reason":"请先抵达地点并完成遭遇"}
	var index: int = state.board.get_cell_index(coord)
	if index < 0:
		return {"applied": false, "reason": "节点不存在"}
	var cell: Dictionary = state.board.cells[index]
	if str(cell.get("reward_state", "available")) != "available":
		return {"applied": false, "reason": "节点已经使用"}
	var node_type := str(cell.get("node_type", ""))
	if CORE_V2.enabled(state) and node_type == "safe_house":
		if action_id.begins_with("upgrade:"):
			node_type = "upgrade"
		elif action_id != "heal":
			return {"applied": false, "reason": "请选择回血或升级"}
	var result := {"applied": false, "kind": node_type}
	match node_type:
		"safe_house":
			match action_id:
				"heal":
					var before := int(state.player.get("hp", 0))
					state.player["hp"] = mini(
						int(state.player.get("max_hp", 72)),
						before + 18
					)
					result = {"applied": true, "kind": node_type, "message": "修复生命 %d" % (int(state.player.hp) - before)}
				"recover_ap":
					var restored := PressureSystemScript.restore_action_points(state, 6)
					result = {"applied": true, "kind": node_type, "message": "恢复行动力 %d，过载解除" % restored}
				"delay":
					state.hunt["deployment_progress"] = maxi(0, int(state.hunt.get("deployment_progress", 0)) - 3)
					result = {"applied": true, "kind": node_type, "message": "部署进度后退3"}
		"upgrade":
			if action_id.begins_with("upgrade:"):
				var deck_index := int(action_id.trim_prefix("upgrade:"))
				var upgraded: Array = state.inventory.get("upgraded_indices", [])
				var deck: Array = state.inventory.get("deck", [])
				var card: Resource = card_catalog.get(str(deck[deck_index])) as Resource if deck_index >= 0 and deck_index < deck.size() else null
				if card != null and CORE_V2.enabled(state): card = CORE_V2.card(card)
				if card != null and not card.upgrade_data.is_empty() and deck_index not in upgraded:
					upgraded.append(deck_index)
					upgraded.sort()
					state.inventory["upgraded_indices"] = upgraded
					result = {"applied": true, "kind": node_type, "message": "确定性升级「%s」" % card.name}
		"event":
			result = _resolve_event(state, str(cell.get("payload_id", "")), action_id)
	if bool(result.get("applied", false)):
		state.board.cells[index]["reward_state"] = "claimed"
		var processed_id := "node:%s:%s" % [state.board.coord_key(coord), action_id]
		if processed_id not in state.processed_event_ids:
			state.processed_event_ids.append(processed_id)
	return result


static func ensure_shop(
	state: Variant,
	coord: Array,
	card_catalog: Dictionary,
	item_catalog: Dictionary
) -> Dictionary:
	if state == null:
		return {}
	var shop_key: String = state.board.coord_key(coord)
	var inventories: Dictionary = state.inventory.get("shop_inventories", {})
	if inventories.has(shop_key):
		return (inventories[shop_key] as Dictionary).duplicate(true)
	if CORE_V2.enabled(state):
		var v2_shop := V2_REWARDS.shop(state, coord, card_catalog)
		inventories[shop_key] = v2_shop
		state.inventory.shop_inventories = inventories
		return v2_shop.duplicate(true)
	var rng: RandomNumberGenerator = state.make_rng("merchant:%s" % shop_key, 0)
	var offers: Array[Dictionary] = []
	var card_pool: Array[Resource] = []
	for raw_card in card_catalog.values():
		var card := raw_card as Resource
		if (
			card != null
			and str(card.world_id) == "meme_extraction"
			and str(card.acquisition_channel) not in ["starter", "boss"]
		):
			card_pool.append(card)
	card_pool.sort_custom(func(first: Resource, second: Resource) -> bool: return str(first.id) < str(second.id))
	for _index in 2:
		if card_pool.is_empty():
			break
		var card_index := rng.randi_range(0, card_pool.size() - 1)
		var card: Resource = card_pool.pop_at(card_index)
		offers.append(_make_offer(
			"card",
			str(card.id),
			str(card.name),
			_card_price(str(card.rarity)),
			offers.size()
		))
	var relic: Dictionary = MEME_RELICS[rng.randi_range(0, MEME_RELICS.size() - 1)]
	offers.append(_make_offer("relic", str(relic.id), str(relic.name), 52, offers.size()))
	var item_ids: Array[String] = []
	for raw_item_id in item_catalog.keys():
		item_ids.append(str(raw_item_id))
	item_ids.sort()
	for _index in 2:
		if item_ids.is_empty():
			break
		var item_index := rng.randi_range(0, item_ids.size() - 1)
		var item_id: String = item_ids.pop_at(item_index)
		var item: Dictionary = item_catalog.get(item_id, {})
		offers.append(_make_offer("item", item_id, str(item.get("name", item_id)), 18, offers.size()))
	var services := [
		{"id": "heal", "name": "缓存修复", "price": 24},
		{"id": "recover_ap", "name": "行动充能", "price": 28},
		{"id": "reduce_hunt", "name": "追猎清洗", "price": 32},
		{"id": "potion:calming_capsule", "name": "镇静胶囊", "price": 22},
		{"id": "potion:energy_drink", "name": "浓缩能量饮", "price": 22},
		{"id": "potion:defense_notes", "name": "信号偏转膜", "price": 26},
		{"id": "potion:bug_injector", "name": "故障注入剂", "price": 26},
		{"id": "potion:emergency_bandage", "name": "紧急绷带", "price": 22},
	]
	var service: Dictionary = services[rng.randi_range(0, services.size() - 1)]
	offers.append(_make_offer("service", str(service.id), str(service.name), int(service.price), offers.size()))
	var merchant_discount := SupportSystemScript.get_relic_effect(state, "merchant_discount")
	if merchant_discount > 0:
		for offer_index in offers.size():
			offers[offer_index]["price"] = maxi(
				0,
				int(offers[offer_index].get("price", 0)) - merchant_discount
			)
	var shop := {
		"id": "shop:%s" % shop_key,
		"coord": coord.duplicate(),
		"offers": offers,
	}
	inventories[shop_key] = shop
	state.inventory["shop_inventories"] = inventories
	return shop.duplicate(true)


static func purchase(
	state: Variant,
	coord: Array,
	offer_id: String,
	card_catalog: Dictionary,
	item_catalog: Dictionary
) -> Dictionary:
	var shop := ensure_shop(state, coord, card_catalog, item_catalog)
	if shop.is_empty():
		return {"purchased": false, "reason": "商店不存在"}
	var shop_key: String = state.board.coord_key(coord)
	var offer_index := -1
	for index in shop.offers.size():
		if str(shop.offers[index].get("offer_id", "")) == offer_id:
			offer_index = index
			break
	if offer_index < 0:
		return {"purchased": false, "reason": "商品不存在"}
	var offer: Dictionary = shop.offers[offer_index]
	if bool(offer.get("sold", false)):
		return {"purchased": false, "reason": "商品已售出"}
	var price := int(offer.get("price", 0))
	if int(state.inventory.get("local_gold", 0)) < price:
		return {"purchased": false, "reason": "局内金币不足"}
	var offer_type := str(offer.get("type", ""))
	var content_id := str(offer.get("content_id", ""))
	match offer_type:
		"card":
			var deck: Array = state.inventory.get("deck", [])
			deck.append(content_id)
			state.inventory["deck"] = deck
		"relic":
			var relics: Array = state.inventory.get("relic_ids", [])
			if content_id in relics:
				return {"purchased": false, "reason": "遗物已持有"}
			relics.append(content_id)
			state.inventory["relic_ids"] = relics
		"item":
			var item: Dictionary = item_catalog.get(content_id, {})
			if str(item.get("category", "")) == "movement":
				var movement_items: Array = state.inventory.get("movement_items", [])
				movement_items.append(content_id)
				state.inventory["movement_items"] = movement_items
			else:
				var utility_items: Array = state.inventory.get("utility_items", [])
				utility_items.append(content_id)
				state.inventory["utility_items"] = utility_items
		"service":
			if not _apply_service(state, content_id):
				return {"purchased": false, "reason": "当前无法使用该服务"}
		_:
			return {"purchased": false, "reason": "商品类型无效"}
	state.inventory["local_gold"] = int(state.inventory.get("local_gold", 0)) - price
	offer["sold"] = true
	shop.offers[offer_index] = offer
	var inventories: Dictionary = state.inventory.get("shop_inventories", {})
	inventories[shop_key] = shop
	state.inventory["shop_inventories"] = inventories
	return {
		"purchased": true,
		"offer": offer.duplicate(true),
		"remaining_gold": int(state.inventory.local_gold),
	}


static func claim_pending_reward(
	state: Variant,
	action_id: String,
	cargo_id: String = ""
) -> Dictionary:
	if state == null:
		return {"claimed": false}
	var pending: Dictionary = state.inventory.get("pending_node_reward", {})
	if pending.is_empty():
		return {"claimed": false, "reason": "没有待处理奖励"}
	var reward: Dictionary = pending.get("reward", {})
	var result: Dictionary
	if action_id == "replace":
		result = CargoSystemScript.replace_reward(state, cargo_id, reward)
		if not bool(result.get("replaced", false)):
			return {"claimed": false, "reason": result.get("reason", "替换失败")}
	elif action_id == "abandon":
		result = {"abandoned": true}
	else:
		result = CargoSystemScript.add_reward(state, reward)
		if not bool(result.get("added", false)):
			return {"claimed": false, "reason": result.get("reason", "货物栏已满")}
	var node_coord: Array = pending.get("coord", [])
	var index: int = state.board.get_cell_index(node_coord)
	if index >= 0:
		state.board.cells[index]["reward_state"] = "claimed"
	state.inventory["pending_node_reward"] = {}
	if CORE_V2.enabled(state) and action_id != "abandon" and str(reward.get("source",""))=="key_loot":
		load("res://src/logic/extraction/deployment_director.gd").schedule_v2(state,"key_loot")
	return {"claimed": true, "result": result, "reward": reward}


static func queue_reward_choices(
	state: Variant,
	source_id: String,
	source_kind: String,
	card_catalog: Dictionary,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary,
	source_coord: Array = []
) -> Dictionary:
	if state == null or source_id.is_empty():
		return {"queued": false, "reason": "奖励来源无效"}
	var existing: Dictionary = state.inventory.get("pending_reward_choices", {})
	if not existing.is_empty():
		return existing.duplicate(true)
	if CORE_V2.enabled(state):
		return V2_REWARDS.queue(state, source_id, source_kind, card_catalog, source_coord)
	var rng: RandomNumberGenerator = state.make_rng(
		"reward_choices:%s:%s" % [source_kind, source_id],
		0
	)
	var choices: Array[Dictionary] = []
	var card_choice: Dictionary = _make_card_choice(state, card_catalog, rng)
	if not card_choice.is_empty():
		choices.append(card_choice)
	var relic_choice: Dictionary = _make_relic_choice(state, rng)
	if not relic_choice.is_empty():
		choices.append(relic_choice)
	var special_choice: Dictionary
	match source_kind:
		"treasure", "boss":
			special_choice = _make_cargo_choice(
				pet_catalog,
				"pet",
				rng,
				"元精核心",
				80
			)
		"elite":
			special_choice = _make_cargo_choice(
				equipment_catalog,
				"equipment",
				rng,
				"战术装备",
				60
			)
		_:
			special_choice = {
				"id": "gold:%s" % source_id,
				"kind": "gold",
				"name": "回收代币",
				"description": "立即获得局内金币，可在游商终端消费。",
				"value": rng.randi_range(16, 28),
			}
	if not special_choice.is_empty():
		choices.append(special_choice)
	if choices.is_empty():
		return {"queued": false, "reason": "奖励池为空"}
	var pending := {
		"source_id": source_id.left(128),
		"source_kind": source_kind.left(32),
		"coord": source_coord.duplicate(),
		"choices": choices,
	}
	state.inventory["pending_reward_choices"] = pending
	return pending.duplicate(true)


static func claim_reward_choice(
	state: Variant,
	choice_id: String,
	card_catalog: Dictionary,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary
) -> Dictionary:
	if state == null:
		return {"claimed": false, "reason": "缺少一局状态"}
	var pending: Dictionary = state.inventory.get("pending_reward_choices", {})
	if pending.is_empty():
		return {"claimed": false, "reason": "没有待选择奖励"}
	var choice: Dictionary = {"id": "skip", "kind": "gold", "name": "跳过选牌", "value": 8} if CORE_V2.enabled(state) and choice_id == "skip" else {}
	for raw_choice in pending.get("choices", []):
		if raw_choice is Dictionary and str(raw_choice.get("id", "")) == choice_id:
			choice = (raw_choice as Dictionary).duplicate(true)
			break
	if choice.is_empty():
		return {"claimed": false, "reason": "奖励选项不存在"}
	var result: Dictionary = {}
	match str(choice.get("kind", "")):
		"card":
			var card_id := str(choice.get("content_id", ""))
			if not card_catalog.has(card_id):
				return {"claimed": false, "reason": "卡牌定义不存在"}
			var deck: Array = state.inventory.get("deck", [])
			deck.append(card_id)
			state.inventory["deck"] = deck
			result = {"added_card_id": card_id}
		"relic":
			var relic_id := str(choice.get("content_id", ""))
			var relics: Array = state.inventory.get("relic_ids", [])
			if relic_id in relics:
				return {"claimed": false, "reason": "遗物已持有"}
			relics.append(relic_id)
			state.inventory["relic_ids"] = relics
			result = {"added_relic_id": relic_id}
		"equipment", "pet":
			var catalog_name := "equipment" if str(choice.kind) == "equipment" else "pets"
			var content_id := str(choice.get("content_id", ""))
			var catalog := equipment_catalog if catalog_name == "equipment" else pet_catalog
			var definition: Dictionary = catalog.get(content_id, {})
			if definition.is_empty():
				return {"claimed": false, "reason": "货物定义不存在"}
			var reward := {
				"catalog": catalog_name,
				"content_id": content_id,
				"name": str(definition.get("name", content_id)),
				"quantity": 1,
				"stack_limit": 1,
				# 三选一获得的是封装核心，只占一格，确保满货舱时可用单格替换处理。
				"slots": 1,
				"value": int(choice.get("value", 60)),
				"source": str(pending.get("source_kind", "reward_choice")),
			}
			result = CargoSystemScript.add_reward(state, reward)
			if not bool(result.get("added", false)):
				state.inventory["pending_node_reward"] = {
					"coord": (pending.get("coord", []) as Array).duplicate(),
					"reward": reward,
				}
		"gold":
			var amount := maxi(0, int(choice.get("value", 0)))
			state.inventory["local_gold"] = int(state.inventory.get("local_gold", 0)) + amount
			result = {"gold": amount}
		_:
			return {"claimed": false, "reason": "奖励类型无效"}
	var coord: Array = pending.get("coord", [])
	var index: int = state.board.get_cell_index(coord) if not coord.is_empty() else -1
	if index >= 0:
		var source_kind := str(pending.get("source_kind", ""))
		var node_type := str(state.board.cells[index].get("node_type", "empty"))
		# 追猎敌人可能在安全屋、商店等功能节点追上玩家。战后奖励只能结算敌人本身，
		# 不能顺带消耗脚下节点的独立服务；固定战斗节点和秘藏才共享该结算状态。
		if source_kind == "treasure" or (
			source_kind in ["battle", "elite", "boss"]
			and node_type in ["battle", "elite", "boss"]
		):
			state.board.cells[index]["reward_state"] = "claimed"
		if source_kind == "treasure":
			ContractSystemScript.add_progress(state, "open_treasure", 1)
	if CORE_V2.enabled(state):
		V2_REWARDS.finish(state, pending, choice)
	state.inventory["pending_reward_choices"] = {}
	return {"claimed": true, "choice": choice, "result": result}


static func _make_card_choice(
	state: Variant,
	card_catalog: Dictionary,
	rng: RandomNumberGenerator
) -> Dictionary:
	var pool: Array[Resource] = []
	for raw_card in card_catalog.values():
		var card := raw_card as Resource
		if (
			card != null
			and str(card.world_id) == "meme_extraction"
			and str(card.acquisition_channel) not in ["starter", "boss"]
		):
			pool.append(card)
	pool.sort_custom(func(first: Resource, second: Resource) -> bool: return str(first.id) < str(second.id))
	if pool.is_empty():
		return {}
	var selected: Resource = pool[rng.randi_range(0, pool.size() - 1)]
	return {
		"id": "card:%s" % str(selected.id),
		"kind": "card",
		"content_id": str(selected.id),
		"name": str(selected.name),
		"description": str(selected.description),
		"rarity": str(selected.rarity),
		"card_type": str(selected.type),
	}


static func _make_relic_choice(state: Variant, rng: RandomNumberGenerator) -> Dictionary:
	var owned: Array = state.inventory.get("relic_ids", [])
	var pool: Array[Dictionary] = []
	for relic in MEME_RELICS:
		if str(relic.id) not in owned:
			pool.append((relic as Dictionary).duplicate(true))
	if pool.is_empty():
		return {}
	pool.sort_custom(func(first: Dictionary, second: Dictionary) -> bool: return str(first.id) < str(second.id))
	var selected: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	return {
		"id": "relic:%s" % str(selected.id),
		"kind": "relic",
		"content_id": str(selected.id),
		"name": str(selected.name),
		"description": str(selected.description),
	}


static func _make_cargo_choice(
	catalog: Dictionary,
	kind: String,
	rng: RandomNumberGenerator,
	fallback_name: String,
	value: int
) -> Dictionary:
	var ids: Array[String] = []
	for raw_id in catalog.keys():
		ids.append(str(raw_id))
	ids.sort()
	if ids.is_empty():
		return {}
	var content_id := ids[rng.randi_range(0, ids.size() - 1)]
	var definition: Dictionary = catalog.get(content_id, {})
	return {
		"id": "%s:%s" % [kind, content_id],
		"kind": kind,
		"content_id": content_id,
		"name": str(definition.get("name", fallback_name)),
		"description": (
			"获得元精核心，成功撤离后永久解锁。"
			if kind == "pet"
			else "获得战术装备，成功撤离后送入仓库。"
		),
		"value": value,
	}


static func get_upgrade_choices(
	state: Variant,
	coord: Array,
	card_catalog: Dictionary
) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var deck: Array = state.inventory.get("deck", [])
	var upgraded: Array = state.inventory.get("upgraded_indices", [])
	for index in deck.size():
		var card: Resource = card_catalog.get(str(deck[index])) as Resource
		if card != null and not card.upgrade_data.is_empty() and index not in upgraded:
			candidates.append({"deck_index": index, "name": str(card.name)})
	var rng: RandomNumberGenerator = state.make_rng("upgrade_node:%s" % state.board.coord_key(coord), 0)
	var output: Array[Dictionary] = []
	while output.size() < 3 and not candidates.is_empty():
		output.append(candidates.pop_at(rng.randi_range(0, candidates.size() - 1)))
	return output


static func get_teleport_target(state: Variant, coord: Array) -> Array:
	if state == null:
		return []
	for cell in state.board.cells:
		if str(cell.get("node_type", "")) == "teleport" and cell.get("coord", []) != coord:
			return (cell.get("coord", []) as Array).duplicate()
	return []


static func grant_enemy_drop(
	state: Variant,
	result_id: String,
	loot_table_id: String,
	item_catalog: Dictionary,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary,
	loot_catalog: Dictionary
) -> Dictionary:
	if state == null or result_id.is_empty() or loot_table_id.is_empty():
		return {"granted": false}
	var table: Dictionary = loot_catalog.get(loot_table_id, {})
	var entries: Array = table.get("entries", [])
	if entries.is_empty():
		return {"granted": false, "reason": "掉落表为空"}
	var total_weight := 0
	for entry in entries:
		total_weight += maxi(0, int(entry.get("weight", 0)))
	if total_weight <= 0:
		return {"granted": false, "reason": "掉落权重无效"}
	var rng: RandomNumberGenerator = state.make_rng("enemy_drop:%s" % result_id, 0)
	var roll := rng.randi_range(1, total_weight)
	var selected: Dictionary = entries.back()
	for entry in entries:
		roll -= maxi(0, int(entry.get("weight", 0)))
		if roll <= 0:
			selected = entry
			break
	var catalog := str(selected.get("catalog", ""))
	var content_id := str(selected.get("id", ""))
	if catalog == "items":
		var item: Dictionary = item_catalog.get(content_id, {})
		var target_key := "movement_items" if str(item.get("category", "")) == "movement" else "utility_items"
		var items: Array = state.inventory.get(target_key, [])
		items.append(content_id)
		state.inventory[target_key] = items
		return {
			"granted": true,
			"catalog": catalog,
			"content_id": content_id,
			"name": str(item.get("name", content_id)),
		}
	var definition: Dictionary = (
		equipment_catalog.get(content_id, {})
		if catalog == "equipment"
		else pet_catalog.get(content_id, {})
	)
	if definition.is_empty():
		return {"granted": false, "reason": "掉落目录引用无效"}
	var reward := {
		"catalog": catalog,
		"content_id": content_id,
		"name": str(definition.get("name", content_id)),
		"quantity": 1,
		"stack_limit": 1,
		"slots": 1 if catalog == "equipment" else maxi(1, int(definition.get("core_cargo_size", 2))),
		"value": 80 if catalog == "pets" else 60,
		"source": "enemy_drop",
	}
	var cargo_result := CargoSystemScript.add_reward(state, reward)
	if not bool(cargo_result.get("added", false)):
		state.inventory["pending_node_reward"] = {
			"coord": (state.player.get("coord", []) as Array).duplicate(),
			"reward": reward,
		}
	return {
		"granted": bool(cargo_result.get("added", false)),
		"pending": not bool(cargo_result.get("added", false)),
		"catalog": catalog,
		"content_id": content_id,
		"name": str(definition.get("name", content_id)),
		"cargo": cargo_result,
	}


static func seed_boss_entity(state: Variant, enemy_catalog: Dictionary) -> Dictionary:
	if state == null:
		return {}
	for entity in state.board.entities:
		if str(entity.get("enemy_id", "")) == "mx_zero_maintainer":
			return entity.duplicate(true)
	var enemy: Resource = enemy_catalog.get("mx_zero_maintainer") as Resource
	var coords: Array = state.board.get_coords_by_node_type("boss")
	if enemy == null or coords.is_empty():
		return {}
	var coord: Array = coords[0]
	var turn_order := 9000
	var entity := {
		"id": "enemy:boss:mx_zero_maintainer",
		"enemy_id": "mx_zero_maintainer",
		"coord": coord.duplicate(),
		"turn_order": turn_order,
		"behavior": "guard",
		"state": "guard",
		"move_interval": int(enemy.move_interval),
		"vision_range": int(enemy.vision_range),
		"map_on_contact": "core_boss",
		"guard_coord": coord.duplicate(),
		"last_known_coord": [],
		"memory_expire_tick": -1,
		"patrol_route": [coord.duplicate()],
		"patrol_index": 0,
		"carried_loot": {},
		"spawned_at_tick": 0,
		"last_acted_tick": -1,
		"next_action_tick": 999999,
		"next_coord": coord.duplicate(),
		"hidden": false,
	}
	state.board.entities.append(entity)
	var cell_index: int = state.board.get_cell_index(coord)
	if cell_index >= 0:
		state.board.cells[cell_index]["occupied_entity_id"] = str(entity.id)
	return entity.duplicate(true)


static func seed_elite_guard(state: Variant, enemy_catalog: Dictionary) -> Dictionary:
	if state == null:
		return {}
	for entity in state.board.entities:
		if str(entity.get("enemy_id", "")) == "mx_nest_master":
			return entity.duplicate(true)
	var enemy: Resource = enemy_catalog.get("mx_nest_master") as Resource
	var coords: Array = state.board.get_coords_by_node_type("elite")
	if enemy == null or coords.is_empty():
		return {}
	var coord: Array = coords[0]
	var entity := {
		"id": "enemy:elite:mx_nest_master",
		"enemy_id": "mx_nest_master",
		"coord": coord.duplicate(),
		"turn_order": 8000,
		"behavior": "guard",
		"state": "guard",
		"move_interval": int(enemy.move_interval),
		"vision_range": int(enemy.vision_range),
		"map_on_contact": "guard_intercept",
		"guard_coord": coord.duplicate(),
		"last_known_coord": [],
		"memory_expire_tick": -1,
		"patrol_route": [coord.duplicate()],
		"patrol_index": 0,
		"carried_loot": {},
		"spawned_at_tick": 0,
		"last_acted_tick": -1,
		"next_action_tick": int(enemy.move_interval),
		"next_coord": coord.duplicate(),
		"hidden": false,
	}
	state.board.entities.append(entity)
	var cell_index: int = state.board.get_cell_index(coord)
	if cell_index >= 0:
		state.board.cells[cell_index]["occupied_entity_id"] = str(entity.id)
	return entity.duplicate(true)


static func _resolve_supply(
	state: Variant,
	cell_index: int,
	item_catalog: Dictionary,
	loot_catalog: Dictionary
) -> Dictionary:
	var cell: Dictionary = state.board.cells[cell_index]
	if str(cell.get("reward_state", "available")) not in ["available", "hidden"]:
		return {"kind": "loot", "claimed": false, "reason": "物资已被处理"}
	var entry := _roll_loot_entry(state, cell, "mx_loot_supply", loot_catalog)
	var item_id := str(entry.get("id", ""))
	var item: Dictionary = item_catalog.get(item_id, {})
	if not item_id.is_empty():
		if str(item.get("category", "")) == "movement":
			var movement_items: Array = state.inventory.get("movement_items", [])
			movement_items.append(item_id)
			state.inventory["movement_items"] = movement_items
		else:
			var utility_items: Array = state.inventory.get("utility_items", [])
			utility_items.append(item_id)
			state.inventory["utility_items"] = utility_items
	var rng: RandomNumberGenerator = state.make_rng("supply:%s" % state.board.coord_key(cell.coord), 0)
	var gold := rng.randi_range(8, 16)
	state.inventory["local_gold"] = int(state.inventory.get("local_gold", 0)) + gold
	var sample := {
		"catalog": "samples",
		"content_id": "mx_meme_sample",
		"name": "模因样本",
		"quantity": 1,
		"stack_limit": 3,
		"slots": 1,
		"value": 18,
		"source": "loot",
	}
	var cargo_result := CargoSystemScript.add_reward(state, sample)
	if bool(cargo_result.get("added", false)):
		state.board.cells[cell_index]["reward_state"] = "claimed"
		ContractSystemScript.add_progress(state, "collect_samples", 1)
	else:
		state.board.cells[cell_index]["reward_state"] = "pending"
		state.inventory["pending_node_reward"] = {
			"coord": (cell.coord as Array).duplicate(),
			"reward": sample,
		}
	return {
		"kind": "loot",
		"claimed": bool(cargo_result.get("added", false)),
		"item_id": item_id,
		"gold": gold,
		"cargo": cargo_result,
	}


static func _resolve_treasure(
	state: Variant,
	cell_index: int,
	equipment_catalog: Dictionary,
	pet_catalog: Dictionary,
	loot_catalog: Dictionary
) -> Dictionary:
	var cell: Dictionary = state.board.cells[cell_index]
	if str(cell.get("reward_state", "available")) not in ["available", "hidden"]:
		return {"kind": "treasure", "claimed": false, "reason": "宝藏已被处理"}
	var reward_choices := queue_reward_choices(
		state,
		"treasure:%s" % state.board.coord_key(cell.coord),
		"treasure",
		Config.cards,
		equipment_catalog,
		pet_catalog,
		cell.coord
	)
	PressureSystemScript.add_global_hunt(state, 4)
	state.board.cells[cell_index]["reward_state"] = "pending"
	return {
		"kind": "treasure",
		"claimed": false,
		"reward_choices": reward_choices.get("choices", []),
		"hunt_gain": 4,
	}


static func _resolve_event(state: Variant, event_id: String, action_id: String) -> Dictionary:
	var event: Resource = Config.events.get(event_id) as Resource
	if event == null or str(event.area) != "meme_extraction":
		return {"applied": false, "reason": "事件定义不存在"}
	var choice := _find_event_choice(event, action_id)
	if choice.is_empty():
		return {"applied": false, "reason": "事件选项无效"}
	for raw_effect in choice.get("effects", []):
		if raw_effect is not Dictionary:
			continue
		var effect: Dictionary = raw_effect
		if str(effect.get("type", "")) == "local_gold":
			var delta := int(effect.get("value", 0))
			if delta < 0 and int(state.inventory.get("local_gold", 0)) < -delta:
				return {"applied": false, "reason": "局内金币不足"}
	var applied_effects: Array[String] = []
	for raw_effect in choice.get("effects", []):
		if raw_effect is Dictionary:
			var effect_result := _apply_event_effect(state, raw_effect)
			if not effect_result.is_empty():
				applied_effects.append(effect_result)
	return {
		"applied": true,
		"kind": "event",
		"event_id": event_id,
		"choice_id": action_id,
		"message": "%s：%s" % [
			str(choice.get("label", event.name)),
			str(choice.get("description", "事件已结算")),
		],
		"effects": applied_effects,
	}


static func get_event_view(event_id: String) -> Dictionary:
	var event: Resource = Config.events.get(event_id) as Resource
	if event == null or str(event.area) != "meme_extraction":
		return {}
	var choices: Array[Dictionary] = []
	for raw_choice in event.choices:
		if raw_choice is not Dictionary:
			continue
		var choice: Dictionary = raw_choice
		choices.append({
			"id": str(choice.get("id", "")),
			"label": str(choice.get("label", "处理")),
			"description": str(choice.get("description", "")),
			"effects": (choice.get("effects", []) as Array).duplicate(true),
		})
	return {
		"id": str(event.id),
		"name": str(event.name),
		"description": str(event.description),
		"choices": choices,
	}


static func _find_event_choice(event: Resource, action_id: String) -> Dictionary:
	for raw_choice in event.choices:
		if raw_choice is Dictionary and str(raw_choice.get("id", "")) == action_id:
			return (raw_choice as Dictionary).duplicate(true)
	return {}


static func _apply_event_effect(state: Variant, effect: Dictionary) -> String:
	var effect_type := str(effect.get("type", ""))
	var value := int(effect.get("value", 0))
	var content_id := str(effect.get("id", ""))
	match effect_type:
		"action_points":
			var before := int(state.player.get("action_points", 0))
			if value >= 0:
				PressureSystemScript.restore_action_points(state, value)
			else:
				state.player["action_points"] = maxi(0, before + value)
			return "AP %s%d" % ["+" if value >= 0 else "", int(state.player.action_points) - before]
		"local_gold":
			state.inventory["local_gold"] = maxi(
				0,
				int(state.inventory.get("local_gold", 0)) + value
			)
			return "金币 %s%d" % ["+" if value >= 0 else "", value]
		"global_hunt":
			var before := int(state.hunt.get("global", 0))
			if value >= 0:
				PressureSystemScript.add_global_hunt(state, value)
			else:
				state.hunt["global"] = clampi(before + value, 0, 100)
			return "追猎 %s%d" % ["+" if value >= 0 else "", int(state.hunt.global) - before]
		"deployment_progress":
			var before := int(state.hunt.get("deployment_progress", 0))
			state.hunt["deployment_progress"] = maxi(0, before + value)
			return "部署 %s%d" % ["+" if value >= 0 else "", int(state.hunt.deployment_progress) - before]
		"hit_points":
			var before := int(state.player.get("hp", 0))
			state.player["hp"] = clampi(
				before + value,
				0,
				int(state.player.get("max_hp", 72))
			)
			return "生命 %s%d" % ["+" if value >= 0 else "", int(state.player.hp) - before]
		"reveal_radius":
			var revealed: Array = state.board.reveal_around(
				state.player.get("coord", []),
				maxi(0, value)
			)
			return "揭示 %d 格" % revealed.size()
		"utility_item":
			if Config.items.has(content_id):
				var items: Array = state.inventory.get("utility_items", [])
				for _index in maxi(1, value):
					items.append(content_id)
				state.inventory["utility_items"] = items
				return "获得%s" % Config.items.get(content_id, {}).get("name", content_id)
		"add_card":
			if Config.cards.has(content_id):
				var deck: Array = state.inventory.get("deck", [])
				for _index in maxi(1, value):
					deck.append(content_id)
				state.inventory["deck"] = deck
				return "牌组加入「%s」" % Config.cards[content_id].name
		"add_relic":
			if MEME_RELICS.any(func(entry: Dictionary) -> bool: return str(entry.id) == content_id):
				var relics: Array = state.inventory.get("relic_ids", [])
				if content_id not in relics:
					relics.append(content_id)
					state.inventory["relic_ids"] = relics
				return "获得遗物"
		"reveal_extraction":
			var revealed := ExtractionSystemScript.reveal_next_sites(state, maxi(1, value))
			return "揭示 %d 个撤离点" % (revealed.get("revealed", []) as Array).size()
		"contract_core_event":
			ContractSystemScript.add_progress(state, "resolve_core_event", maxi(1, value))
			return "核心事件合同推进"
	return ""


static func _roll_loot_entry(
	state: Variant,
	cell: Dictionary,
	table_id: String,
	loot_catalog: Dictionary
) -> Dictionary:
	var table: Dictionary = loot_catalog.get(table_id, {})
	var entries: Array = table.get("entries", [])
	if entries.is_empty():
		return {}
	var total_weight := 0
	for entry in entries:
		total_weight += maxi(0, int(entry.get("weight", 0)))
	if total_weight <= 0:
		return {}
	var rng: RandomNumberGenerator = state.make_rng(
		"node_reward:%s" % state.board.coord_key(cell.get("coord", [])),
		0
	)
	var roll := rng.randi_range(1, total_weight)
	for entry in entries:
		roll -= maxi(0, int(entry.get("weight", 0)))
		if roll <= 0:
			return (entry as Dictionary).duplicate(true)
	return (entries.back() as Dictionary).duplicate(true)


static func _make_offer(
	offer_type: String,
	content_id: String,
	display_name: String,
	price: int,
	index: int
) -> Dictionary:
	return {
		"offer_id": "offer:%02d:%s" % [index, content_id],
		"type": offer_type,
		"content_id": content_id,
		"name": display_name,
		"price": maxi(0, price),
		"sold": false,
	}


static func _card_price(rarity: String) -> int:
	match rarity:
		"legendary": return 68
		"epic": return 52
		"advanced": return 36
	return 24


static func _apply_service(state: Variant, service_id: String) -> bool:
	if service_id.begins_with("potion:"):
		var potion_id := service_id.trim_prefix("potion:")
		var potions: Array = state.inventory.get("battle_potion_ids", [])
		if potions.size() >= 3:
			return false
		potions.append(potion_id)
		state.inventory["battle_potion_ids"] = potions
		return true
	match service_id:
		"heal":
			state.player["hp"] = mini(int(state.player.max_hp), int(state.player.hp) + 24)
		"recover_ap":
			PressureSystemScript.restore_action_points(state, 6)
		"reduce_hunt":
			state.hunt["global"] = maxi(0, int(state.hunt.get("global", 0)) - 10)
		_:
			return false
	return true
