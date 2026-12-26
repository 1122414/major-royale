extends "res://src/logic/rules/extraction_battle_rule_set.gd"
## v2规则与v1隔离：双槽效果序列、纯卡牌操作及持久蓄势。
const CORE := preload("res://src/logic/extraction/core_v2.gd")
const LOG := preload("res://src/logic/extraction/behavior_log.gd")
const CARD := preload("res://src/resources/card_resource.gd")
const SUPPORTED := ["damage", "shield", "heal", "buff", "debuff", "status", "draw"]
var slots: Array[Dictionary] = []
var _replaying := false
var _first_replay := true
var _guard_damage := 0
var _marked := false
var _enemy_actions := 0
var _initialized := false
var _resume: Dictionary = {}

func on_battle_started(battle) -> void:
	_resume = GameState.extraction_run_state.inventory.get("battle_checkpoint", {}).duplicate(true)
	if str(_resume.get("enemy_id","")) != str(battle.enemy_resource.id) or str(_resume.get("encounter_id","")) != str(GameState.extraction_run_state.encounter.get("encounter_id","")): _resume.clear()
	super.on_battle_started(battle)
	battle.max_energy = 3
	battle.energy = 3
	_first_card_discount_ready = false
	_combo_draw_ready = false
	slots.clear()
	_protocol_state["script_slots"] = slots
	_protocol_state["heat"] = 2 if GameState.extraction_run_state.protocol_id == "trending" else 0
	_protocol_state["heat_cap"] = 10
	_protocol_state["record_armed"] = false
	_first_replay = true

func can_use_active_skill(_battle) -> bool:
	return false

func get_active_skill_unavailable_reason(_battle) -> String:
	return "通过手牌完成组合"

func use_active_skill(_battle) -> String:
	return ""

func modify_player_draw(_battle, _amount: int, _override: bool) -> int:
	return 5

func on_player_hand_drawn(battle) -> void:
	var run = GameState.extraction_run_state
	if not _resume.is_empty(): return
	if battle.turn_count == 1 and not bool(run.journey.tutorial_battle_done):
		var required: Array = ["mx_record", "mx_barrage", "mx_repeat"] if run.protocol_id == "record" else ["mx_launch", "mx_fan_discharge"]
		for id in required:
			if battle.player.hand.any(func(c): return c.id == id):
				continue
			var index: int = battle.player.draw_pile.find_custom(func(c): return c.id == id)
			if index >= 0:
				if battle.player.hand.size() >= 5:
					var replace_index: int = battle.player.hand.find_custom(func(c): return c.id not in required)
					battle.player.draw_pile.append(battle.player.hand.pop_at(replace_index))
				battle.player.hand.append(battle.player.draw_pile.pop_at(index))
	LOG.record_play(run, "battle_round", {"round": battle.turn_count, "enemy": str(battle.enemy_resource.id)})

func on_player_turn_started(_battle) -> void:
	_guard_damage = 0
	_trending.on_turn_started()
	_protocol_state["replays_this_turn"] = 0

func on_player_turn_ended(_battle) -> void:
	if bool(_protocol_state.get("preserve_script", false)):
		_protocol_state["preserve_script"] = false
	else:
		slots.clear()

func payload(card: Resource) -> Dictionary:
	if card == null or card.generated or card.effects.is_empty():
		return {}
	var effects: Array = []
	for effect in card.effects:
		if str(effect.type) not in SUPPORTED:
			return {}
		effects.append({"type": str(effect.type), "value": int(effect.value), "target": str(effect.target), "status_id": str(effect.status_id), "status_stacks": int(effect.status_stacks)})
	return {"id": str(card.id), "name": str(card.name), "type": str(card.type), "effects": effects}

func card_problem(_battle, card: Resource) -> String:
	if _battle.enemy == null or not _battle.enemy.is_alive(): return "没有存活的敌人目标"
	for effect in card.effects:
		match str(effect.type):
			"mx_replay_slot", "mx_replay_all", "mx_script_finisher":
				if slots.is_empty(): return "脚本槽为空：先录制一张牌"
			"mx_merge_script":
				if slots.size() < 2: return "合牌需要两份脚本"
			"mx_record_previous":
				if _protocol_state.get("last_replayable_payload", {}).is_empty(): return "还没有可记录的牌"
			"mx_heat_spend_damage", "mx_heat_spend_delay":
				if _trending.get_heat() < maxi(1, int(effect.params.get("cost", 1))): return "蓄势不足"
	return ""

func on_card_played(battle, card: Resource, _shield: int) -> void:
	if _replaying:
		return
	var entry := payload(card)
	if bool(_protocol_state.get("record_armed", false)) and not entry.is_empty():
		_record(entry)
		_protocol_state["record_armed"] = false
		battle.notify_world_rule_feedback("记录：%s" % card.name)
	if not entry.is_empty():
		_protocol_state["last_replayable_payload"] = entry
	_trending.on_card_played(battle, card)
	battle.notify_character_resource_updated()

func _record(entry: Dictionary) -> void:
	if slots.size() == 2:
		slots.pop_front()
	slots.append(entry.duplicate(true))

func process_card_effect(battle, card: Resource, effect: Resource, caster, target) -> bool:
	if caster != battle.player:
		return false
	match str(effect.type):
		"mx_arm_record":
			_protocol_state["record_armed"] = true
			return true
		"mx_record_previous":
			_record(_protocol_state.last_replayable_payload)
			return true
		"mx_draw_if_script_full":
			if slots.size() == 2: caster.draw_cards(maxi(0, int(effect.value)), battle.MAX_HAND_SIZE)
			return true
		"mx_preserve_script":
			_protocol_state["preserve_script"] = true
			return true
		"mx_replay_slot", "mx_merge_script", "mx_replay_all", "mx_script_finisher":
			var entries := replay_entries(effect)
			for entry in entries:
				if not battle.enemy.is_alive() or not battle.player.is_alive(): break
				var replay_card: Resource = CARD.from_dict(entry)
				_replaying = true
				for replay_effect in replay_card.effects:
					if not battle.enemy.is_alive() or not battle.player.is_alive(): break
					battle._effect_processor._process_effect(replay_effect, caster, battle.enemy, replay_card)
				_replaying = false
				_protocol_state.replays_this_turn += 1
			if str(effect.type) == "mx_merge_script": slots.clear()
			if str(effect.type) == "mx_script_finisher" and battle.enemy.is_alive():
				battle.deal_direct_damage_to_enemy(int(effect.value) * entries.size())
			if _first_replay and battle.enemy.is_alive() and battle.player.is_alive() and GameState.extraction_run_state.protocol_id == "record":
				_first_replay = false
				caster.draw_cards(1, battle.MAX_HAND_SIZE)
			GameState.extraction_run_state.journey.tutorial_battle_done = true
			LOG.record_play(GameState.extraction_run_state, "combo", {"kind": "replay", "count": entries.size()})
			battle.notify_character_resource_updated()
			return true
		"mx_heat_spend_damage":
			LOG.record_play(GameState.extraction_run_state, "combo", {"kind": "release", "heat": _trending.get_heat()})
			GameState.extraction_run_state.journey.tutorial_battle_done = true
	return super.process_card_effect(battle, card, effect, caster, target)

func card_detail(_battle, card: Resource) -> String:
	var problem := card_problem(_battle, card)
	if not problem.is_empty(): return problem
	for effect in card.effects:
		if str(effect.type).begins_with("mx_replay") or str(effect.type) in ["mx_merge_script", "mx_script_finisher"]:
			return "复演：" + " → ".join(slots.map(func(s): return str(s.name)))
		if str(effect.type) == "mx_heat_spend_damage":
			return "消耗%d蓄势 · 造成%d伤害" % [_trending.get_heat(), _trending.get_heat() * int(effect.value) + int(effect.params.get("base", 0))]
	if bool(_protocol_state.get("record_armed", false)):
		if payload(card).is_empty(): return "此牌含控制效果，无法记录；录制继续待命"
		return "记录全部效果" + ("，替换「%s」" % slots[0].name if slots.size() == 2 else "")
	return ""

func get_resource_snapshot(battle) -> Dictionary:
	var result := super.get_resource_snapshot(battle)
	result["script_slots"] = slots.duplicate(true)
	result["script_label"] = " → ".join(slots.map(func(s): return str(s.name))) if not slots.is_empty() else "空槽"
	result["script_ready"] = not slots.is_empty()
	result["preserve_script"] = bool(_protocol_state.get("preserve_script", false))
	return result

func uses_character_stats() -> bool:
	return false

func preview_effects(_battle, card: Resource) -> Array:
	var effects: Array = []
	for effect in card.effects:
		if str(effect.type) in ["mx_replay_slot", "mx_replay_all", "mx_merge_script", "mx_script_finisher"]:
			var entries := replay_entries(effect)
			for entry in entries:
				for item in entry.effects:
					var restored: Resource = CORE.EFFECT.from_dict(item)
					restored.params["preview_card_type"] = str(entry.type)
					effects.append(restored)
			if str(effect.type) == "mx_script_finisher":
				effects.append(CORE.EFFECT.from_dict({"type": "damage", "value": int(effect.value) * entries.size(), "target": "enemy"}))
		elif str(effect.type) == "mx_heat_spend_damage":
			effects.append(CORE.EFFECT.from_dict({"type": "damage", "value": _trending.get_heat() * int(effect.value) + int(effect.params.get("base", 0)), "target": "enemy"}))
		else:
			effects.append(effect)
	return effects

func modify_enemy_max_hp(_battle, resource: Resource, base_hp: int) -> int:
	return int({"mx_vault_guardian": 40, "mx_cache_hound": 32, "mx_resource_scavenger": 36, "mx_zero_maintainer": 90}.get(str(resource.id), base_hp))

func enemy_intent(battle) -> Dictionary:
	var next_action := _enemy_actions + 1
	match str(battle.enemy_resource.id):
		"mx_zero_maintainer":
			match next_action % 3:
				1: return {"id":"attack","value":10,"description":"攻击10 · 下次行动维护护盾6"}
				2: return {"id":"shield","value":6,"description":"维护护盾6 · 下次行动重击14"}
				0: return {"id":"heavy_attack","value":14,"description":"重击14 · 之后重新开始攻击节奏"}
		"mx_vault_guardian":
			if next_action % 3 == 0:
				return {"id": "heavy_attack" if _guard_damage < 12 else "interrupted", "value": 14 if _guard_damage < 12 else 0, "description": "重击14 · 本回合攻击打断 %d/12%s" % [mini(_guard_damage, 12), "（已打断）" if _guard_damage >= 12 else ""]}
			return {"id": "attack", "value": 6, "description": "攻击6 · 每第三次行动重击14，可用12攻击伤害打断"}
		"mx_cache_hound":
			if next_action % 2 == 1:
				return {"id": "attack", "value": 5, "description": "攻击5并标记 · 下次扑击额外4伤害"}
			return {"id": "heavy_attack", "value": 14 if _marked else 10, "description": "扑击%d · 结算后移除标记" % (14 if _marked else 10)}
		"mx_resource_scavenger":
			match mini(next_action, 4):
				1: return {"id": "shield", "value": 6, "description": "护盾6 · 携带货物 · 还有3次行动后逃离"}
				2: return {"id": "attack", "value": 6, "description": "攻击6 · 还有2次行动后逃离"}
				3: return {"id": "prepare_escape", "value": 0, "description": "准备逃跑 · 下次行动带走货物"}
				4: return {"id": "escape", "value": 0, "description": "本回合末逃离 · 击败它才能获得货物"}
	return {}

func on_attack_damage(battle, amount: int) -> void:
	if str(battle.enemy_resource.id) == "mx_vault_guardian" and (_enemy_actions + 1) % 3 == 0:
		_guard_damage += maxi(0, amount)
		battle._enemy_intent = enemy_intent(battle)

func execute_enemy_action(battle) -> bool:
	var next_action := _enemy_actions + 1
	match str(battle.enemy_resource.id):
		"mx_cache_hound":
			battle._apply_damage_to_player(int(battle._enemy_intent.value))
			_marked = next_action % 2 == 1
			_enemy_actions += 1
			return true
		"mx_vault_guardian":
			if _guard_damage < 12 or next_action % 3 != 0:
				battle._apply_damage_to_player(int(battle._enemy_intent.value))
			_enemy_actions += 1
			return true
		"mx_resource_scavenger":
			_enemy_actions += 1
			match str(battle._enemy_intent.id):
				"shield": battle.enemy.gain_shield(6)
				"attack": battle._apply_damage_to_player(6)
				"escape": battle.finish_enemy_escape()
			return true
	if str(battle.enemy_resource.id)=="mx_zero_maintainer": _enemy_actions += 1
	return false

func replay_entries(effect: Resource) -> Array[Dictionary]:
	var entries := slots.duplicate(true)
	if str(effect.type) == "mx_replay_slot":
		entries = entries.slice(0,1)
		if not entries.is_empty() and int(_protocol_state.get("script_power",0))>0 and int(_protocol_state.get("replays_this_turn",0))==0:
			entries.append(entries[0].duplicate(true))
	return entries

func on_battle_finished(battle, victory: bool) -> void:
	LOG.record_play(GameState.extraction_run_state,"battle_end",{"enemy":str(battle.enemy_resource.id),"rounds":battle.turn_count,"victory":victory,"escaped":battle.enemy_escaped,"hp":battle.player.hp})
	GameState.extraction_run_state.inventory.battle_checkpoint = {}
	slots.clear()
	_protocol_state.heat = 0
	_protocol_state.record_armed = false
	_protocol_state.preserve_script = false

const SNAPSHOT_FIELDS := ["turn_count","energy","_enemy_delay","_next_draw_override","_next_hand_limit","_elite_damage_bonus","_elite_affix_id","_boss_current_phase","_intent_response_met","_turn_card_types"]
const PILES := ["hand","draw_pile","discard_pile","exhaust_pile"]

func save_checkpoint(battle) -> void:
	var run = GameState.extraction_run_state
	if not _initialized or run.encounter.is_empty() or battle.state != battle.BattleState.PLAYER_TURN: return
	var snapshot := {"encounter_id":str(run.encounter.encounter_id),"enemy_id":str(battle.enemy_resource.id),"protocol":_protocol_state.duplicate(true),"guard_damage":_guard_damage,"enemy_actions":_enemy_actions,"marked":_marked,"first_replay":_first_replay,"rng":str(battle._rng.state),"player_rng":str(battle.player._rng.state) if battle.player._rng!=null else "","intent":battle._enemy_intent.duplicate(true),"piles":{}}
	for field in SNAPSHOT_FIELDS: snapshot[field] = battle.get(field)
	for key in ["player","enemy"]:
		var character = battle.get(key)
		snapshot[key] = {"hp":character.hp,"max_hp":character.max_hp,"shield":character.shield,"statuses":character.statuses.duplicate(true)}
	for pile in PILES:
		var cards: Array = []
		for card in battle.player.get(pile):
			var encoded := {"exhaust":bool(card.exhausts),"effects":[]}
			for field in ["id","name","type","cost","rarity","description","major_id","world_id","archetype","generated"]: encoded[field] = card.get(field)
			for effect in card.effects:
				encoded.effects.append({"type":effect.type,"value":effect.value,"target":effect.target,"status_id":effect.status_id,"status_stacks":effect.status_stacks,"params":effect.params.duplicate(true)})
			cards.append(encoded)
		snapshot.piles[pile] = cards
	run.inventory.battle_checkpoint = snapshot
	run.inventory.battle_potion_ids = GameState.run_potion_ids.duplicate()
	GameState.save_extraction_checkpoint()

func after_battle_initialized(battle) -> void:
	var run = GameState.extraction_run_state
	if not _resume.is_empty() and str(_resume.get("encounter_id",""))==str(run.encounter.get("encounter_id","")) and str(_resume.get("enemy_id",""))==str(battle.enemy_resource.id):
		for field in SNAPSHOT_FIELDS:
			if _resume.has(field): battle.set(field,_resume[field])
		for key in ["player","enemy"]:
			var character = battle.get(key)
			var data: Dictionary = _resume.get(key,{})
			character.max_hp = clampi(int(data.get("max_hp",character.max_hp)),1,9999)
			character.hp = clampi(int(data.get("hp",character.hp)),1,character.max_hp)
			character.shield = clampi(int(data.get("shield",0)),0,9999)
			character.statuses = data.get("statuses",{}).duplicate(true)
		for pile in PILES:
			var cards: Array[Resource] = []
			for encoded in _resume.get("piles",{}).get(pile,[]).slice(0,200):
				if encoded is Dictionary: cards.append(CARD.from_dict(encoded))
			battle.player.set(pile,cards)
		_protocol_state.merge(_resume.get("protocol",{}),true)
		slots.assign(_protocol_state.get("script_slots",[]))
		_protocol_state.script_slots = slots
		_guard_damage = int(_resume.get("guard_damage",0))
		_enemy_actions = int(_resume.get("enemy_actions",0))
		_marked = bool(_resume.get("marked",false))
		_first_replay = bool(_resume.get("first_replay",true))
		battle._rng.state = int(_resume.get("rng","0"))
		if battle.player._rng!=null and not str(_resume.get("player_rng","")).is_empty(): battle.player._rng.state = int(_resume.player_rng)
		battle._enemy_intent = _resume.get("intent",{}).duplicate(true)
	_resume.clear()
	_initialized = true
	save_checkpoint(battle)
