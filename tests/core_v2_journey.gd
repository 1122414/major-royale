extends RefCounted
const CORE := preload("res://src/logic/extraction/core_v2.gd")
const RUN := preload("res://src/logic/extraction/extraction_run_state.gd")
const MAP := preload("res://src/logic/extraction/compact_map.gd")
const TURN := preload("res://src/logic/extraction/world_turn_resolver.gd")
const BRIDGE := preload("res://src/logic/extraction/encounter_bridge.gd")
const CONTEXT := preload("res://src/logic/extraction/encounter_context.gd")
const RESULT := preload("res://src/logic/extraction/battle_result.gd")
const ECONOMY := preload("res://src/logic/extraction/node_economy.gd")
const EXIT := preload("res://src/logic/extraction/extraction_system.gd")
var state: Variant
var rounds: Array[int] = []
var errors: Array[String] = []

func run(seed_value: int, mode: String, deep: bool) -> Dictionary:
	state = RUN.create(seed_value,0,mode)
	state.gameplay_version = 2
	state.inventory.deck = CORE.STARTERS[mode].duplicate()
	MAP.generate(state)
	GameState.current_world_id = "meme_extraction"
	GameState.player_major_id = "mimo_extraction"
	GameState.extraction_run_state = state
	for index in [1,3,4,5,14,9]:
		if not walk_to(state.board.cells[index].coord): return report(false)
		if index == 5:
			ECONOMY.interact_node(state,state.player.coord,"heal",Config.cards)
	while state.world_tick < 8:
		var neighbor: Array = state.board.get_neighbor_coords(state.player.coord)[0]
		if not walk_to(neighbor) or not walk_to(state.extraction.sites[0].coord): return report(false)
	if deep:
		if not EXIT.enter_deep(state).get("entered",false):
			errors.append("深入失败")
			return report(false)
		if not walk_to(state.board.cells[18].coord): return report(false)
	else:
		for action in ["start","wait"]:
			var result := TURN.resolve_extraction_action(state,action,state.extraction.sites[0].id,Config.enemies,Config.movement_patterns)
			if not result.success: errors.append("撤离准备失败"); return report(false)
			if not state.encounter.is_empty() and not fight(): return report(false)
	var success: bool = EXIT.confirm(state).completed
	if not success: errors.append("撤离确认失败")
	return report(success)

func walk_to(target: Array) -> bool:
	var safety := 0
	while state.player.coord != target and safety < 40:
		safety += 1
		var path := path_to(target)
		if path.size()<2: errors.append("路径不可达"); return false
		var result := TURN.resolve_action(state,Config.movement_patterns.mx_walk,path[1],"",Config.enemies,Config.movement_patterns)
		if not result.get("success",false): errors.append(str(result.get("reason","移动失败"))); return false
		if not state.encounter.is_empty() and not fight(): return false
		settle_rewards()
		if state.player.hp <= 0: return false
	return state.player.coord == target

func path_to(target: Array) -> Array:
	var queue: Array = [[state.player.coord.duplicate()]]
	var seen := {state.board.coord_key(state.player.coord):true}
	while not queue.is_empty():
		var path: Array = queue.pop_front()
		for n in state.board.get_neighbor_coords(path.back()):
			if not state.journey.deep_entered and state.board.get_cell(n).v2_deep: continue
			var key: String = state.board.coord_key(n)
			if seen.has(key): continue
			seen[key] = true
			var next := path.duplicate(true)
			next.append(n)
			if n==target: return next
			queue.append(next)
	return []

func fight() -> bool:
	var context = CONTEXT.from_dict(state.encounter)
	var player := Character.new("player","闭环测试",state.player.max_hp,true)
	player.hp = state.player.hp
	for i in state.inventory.deck.size():
		var card: Resource = CORE.card(Config.cards[state.inventory.deck[i]])
		if i in state.inventory.upgraded_indices: card = load("res://src/logic/card_upgrade.gd").create_upgraded(card)
		player.deck.append(card)
	player.draw_pile = player.deck.duplicate()
	player.set_rng(state.make_rng("journey_hand",state.world_tick))
	player.shuffle_draw_pile()
	GameState.player_stats.current_enemy_id = context.enemy_id
	var battle := Battle.new(player,Config.enemies[context.enemy_id])
	while battle.state==Battle.BattleState.PLAYER_TURN and battle.turn_count<=30:
		for action in 30:
			var best := -1
			var best_score := -1.0
			for i in player.hand.size():
				if not battle.can_play_card(i): continue
				var card: Resource = player.hand[i]
				var preview := battle.get_card_immediate_preview(i)
				var damage := int(preview.enemy_hp_before)-int(preview.enemy_hp_after)+int(preview.enemy_shield_before)-int(preview.enemy_shield_after)
				var defense := mini(int(preview.player_shield_after)-int(preview.player_shield_before),int(battle.get_enemy_intent_preview().get("hp_loss",0)))
				var score: float = damage*2.0+defense*1.8+int(preview.draw_count)*2.0
				for effect in card.effects:
					if effect.type=="mx_heat_gain": score+=int(effect.value)*2.5
					if effect.type=="mx_arm_record" and not state.protocol.record_armed and player.hand.any(func(c):return not battle._world_rules.payload(c).is_empty()): score+=100
					if effect.type=="mx_preserve_script" and not battle._world_rules.slots.is_empty(): score+=3
				if score>best_score: best=i; best_score=score
			if best<0 or best_score<=0: break
			battle.play_card(best)
			if battle.state!=Battle.BattleState.PLAYER_TURN: break
		if battle.state==Battle.BattleState.PLAYER_TURN: battle.end_player_turn()
	rounds.append(battle.turn_count)
	var won := battle.enemy.hp<=0
	var result = RESULT.create(context,Config.enemies[context.enemy_id],won,player.hp)
	result.escaped = battle.enemy_escaped
	if result.escaped: result.result_id = context.encounter_id+":escaped"
	BRIDGE.apply_battle_result(state,result)
	settle_rewards()
	return won or result.escaped

func settle_rewards() -> void:
	var pending: Dictionary = state.inventory.pending_reward_choices
	if not pending.is_empty():
		ECONOMY.claim_reward_choice(state,pending.choices[0].id,Config.cards,Config.equipment,Config.pets)
	if not state.inventory.pending_node_reward.is_empty():
		ECONOMY.claim_pending_reward(state,"abandon","")

func report(success: bool) -> Dictionary:
	return {"success":success,"mode":state.protocol_id,"deep":state.journey.deep_entered,"steps":state.world_tick,"battles":rounds.size(),"rounds":rounds,"hp":state.player.hp,"errors":errors}
