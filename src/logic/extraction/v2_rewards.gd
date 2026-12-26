extends RefCounted
const CORE := preload("res://src/logic/extraction/core_v2.gd")
const LOG := preload("res://src/logic/extraction/behavior_log.gd")

static func pool(state: Variant, catalog: Dictionary) -> Array[Resource]:
	var output: Array[Resource] = []
	var count := int(state.journey.reward_count)
	var can_record: bool = "mx_record" in state.inventory.deck or "mx_copy_homework" in state.inventory.deck
	var can_heat: bool = state.protocol_id == "trending"
	for id in state.inventory.deck:
		if catalog.has(id):
			for effect in catalog[id].effects:
				if str(effect.type) in ["mx_heat_gain", "mx_heat_on_hit"]: can_heat = true
	for raw in catalog.values():
		var c: Resource = CORE.card(raw)
		if c.world_id != "meme_extraction" or c.generated or c.rarity_weight <= 0 or c.acquisition_channel not in ["regular", "starter"]:
			continue
		if c.unlock_stage == "mid" and count < 2: continue
		if c.unlock_stage in ["late", "deep"] and not state.journey.deep_entered: continue
		if c.archetype == "fate": continue
		# 快照回档暂不进入新版池，避免与双槽和抽弃牌状态产生不完整回滚。
		if c.id == "mx_storm_rollback": continue
		var blocked := false
		for effect in c.effects:
			if str(effect.type) in ["mx_replay_slot", "mx_replay_all", "mx_merge_script", "mx_script_finisher", "mx_script_power"] and not can_record: blocked = true
			if str(effect.type) in ["mx_heat_spend_damage", "mx_heat_spend_delay"] and not can_heat: blocked = true
		if not blocked: output.append(c)
	output.sort_custom(func(a, b): return str(a.id) < str(b.id))
	return output

static func choices(state: Variant, catalog: Dictionary, stream: String) -> Array[Dictionary]:
	var available := pool(state, catalog)
	var rng: RandomNumberGenerator = state.make_rng(stream, state.journey.reward_count)
	var own := "script" if state.protocol_id == "record" else "trending"
	var other := "trending" if own == "script" else "script"
	var result: Array[Dictionary] = []
	for archetype in [own, "common", other]:
		var candidates := available.filter(func(c): return c.archetype == archetype)
		if candidates.is_empty(): candidates = available.filter(func(c): return c.archetype == "common")
		if candidates.is_empty(): candidates = available.duplicate()
		if candidates.is_empty(): break
		var total := 0.0
		for c in candidates: total += float(c.rarity_weight)
		var roll := rng.randf() * total
		var selected: Resource = candidates.back()
		for c in candidates:
			roll -= float(c.rarity_weight)
			if roll <= 0:
				selected = c
				break
		available.erase(selected)
		result.append({"id": "card:" + str(selected.id), "kind": "card", "content_id": str(selected.id), "name": str(selected.name), "description": str(selected.description), "rarity": str(selected.rarity), "card_type": str(selected.type)})
	return result

static func queue(state: Variant, source: String, kind: String, catalog: Dictionary, coord: Array) -> Dictionary:
	var pending: Dictionary = state.inventory.pending_reward_choices
	if not pending.is_empty(): return pending
	if "v2_reward:" + source in state.processed_event_ids: return {"queued": false, "reason": "奖励已经结算"}
	pending = {"source_id": source, "source_kind": kind, "coord": coord.duplicate(), "choices": choices(state, catalog, "cards:" + source), "base_gold": 16, "v2": true}
	state.inventory.pending_reward_choices = pending
	return pending

static func finish(state: Variant, pending: Dictionary, selected: Dictionary) -> void:
	state.inventory.local_gold += int(pending.get("base_gold", 0))
	state.journey.reward_count += 1
	state.processed_event_ids.append("v2_reward:" + str(pending.source_id))
	LOG.record_play(state, "reward_choice", {"choice": str(selected.get("content_id", "skip")), "base_gold": int(pending.get("base_gold", 0))})

static func shop(state: Variant, coord: Array, catalog: Dictionary) -> Dictionary:
	var offers: Array[Dictionary] = []
	for choice in choices(state, catalog, "shop:" + str(coord)):
		offers.append({"offer_id": "offer:" + str(offers.size()), "type": "card", "content_id": choice.content_id, "name": choice.name, "price": 24, "sold": false})
	for service in [{"id": "heal", "name": "恢复生命", "price": 24}, {"id": "recover_ap", "name": "恢复行动力", "price": 28}, {"id": "remove_card", "name": "删除一张自选牌", "price": 30}]:
		offers.append({"offer_id": "offer:" + str(offers.size()), "type": "service", "content_id": service.id, "name": service.name, "price": service.price, "sold": false})
	return {"id": "shop:" + str(coord), "coord": coord.duplicate(), "offers": offers}

static func remove_card(state: Variant, coord: Array, offer_id: String, index: int) -> Dictionary:
	if coord != state.player.coord: return {"purchased": false, "reason": "请先抵达商店"}
	var shop_data: Dictionary = state.inventory.shop_inventories.get(state.board.coord_key(coord), {})
	if index < 0 or index >= state.inventory.deck.size() or state.inventory.deck.size() <= 1: return {"purchased": false, "reason": "至少保留一张牌"}
	for offer in shop_data.get("offers", []):
		if offer.offer_id != offer_id or offer.content_id != "remove_card": continue
		if offer.sold or state.inventory.local_gold < 30: return {"purchased": false, "reason": "金币不足或服务已使用"}
		var removed := str(state.inventory.deck.pop_at(index))
		var upgraded: Array = []
		for i in state.inventory.upgraded_indices:
			if int(i) != index: upgraded.append(int(i) - 1 if int(i) > index else int(i))
		state.inventory.upgraded_indices = upgraded
		state.inventory.local_gold -= 30
		offer.sold = true
		LOG.record_play(state, "remove_card", {"card": removed})
		return {"purchased": true, "removed": removed}
	return {"purchased": false, "reason": "没有删牌服务"}
