extends Node
const City := preload("res://src/logic/extraction/sky_city.gd")
const Run := preload("res://src/logic/extraction/extraction_run_state.gd")
const Result := preload("res://src/logic/extraction/battle_result.gd")
const Context := preload("res://src/logic/extraction/encounter_context.gd")
var failures := 0
var checks := 0
var battle_metrics: Array = []

func check(value: bool, label: String) -> void:
	checks += 1
	if not value: failures+=1; push_error("SKY: "+label)

func new_run(mode: String="record", seed: int=101) -> Variant:
	var state = Run.create(seed,0,mode,"","sky-test-%s-%d" % [mode,seed])
	state.inventory.deck=load("res://src/logic/extraction/core_v2.gd").STARTERS[mode].duplicate()
	City.initialize(state)
	return state

func _ready() -> void:
	GameState.extraction_save_enabled=false
	GameState.run_save_enabled=false
	MetaProgression.save_enabled=false
	Achievements.save_enabled=false
	Settings.ai_enabled=false
	await get_tree().create_timer(0.2).timeout
	boundaries()
	persistence_and_items()
	battle_resume()
	for mode in ["record","trending"]:
		for seed in [101,202,303,404,505]: full_run(mode,seed)
	print("SKY_BATTLES "+JSON.stringify(battle_metrics))
	print("SKY_RESULT checks=%d failures=%d" % [checks,failures])
	if "--report" in OS.get_cmdline_user_args():
		var file=FileAccess.open("res://Plan_/10.10/runtime/validation.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"checks":checks,"failures":failures,"battles":battle_metrics,"human_playtest":false},"  "))
		file.close()
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(1 if failures else 0)

func walk(state: Variant, id: String) -> bool:
	var receipt := City.preview(state,[City.progress(state).current,id])
	var result := City.move(state,receipt)
	check(result.get("ok",false),"合法步行到"+id+":"+str(result))
	return result.get("ok",false)

func settle(state: Variant, real_battle: bool=false) -> void:
	if not state.encounter.is_empty():
		if real_battle: fight(state)
		else:
			var result = Result.create(Context.from_dict(state.encounter),null,true,state.player.hp)
			check(City.apply_battle(state,result).applied,"逻辑边界用受控胜利")
	var p: Dictionary = City.progress(state).pending
	if p.is_empty(): return
	var choice := "claim"
	if p.type=="card": choice="mx_barrage"
	if p.type=="upgrade":
		for i in state.inventory.deck.size():
			if i not in state.inventory.upgraded_indices and not Config.cards[state.inventory.deck[i]].upgrade_data.is_empty(): choice=str(i); break
	var result := City.resolve_node(state,choice)
	if not result.ok and result.reason.begins_with("货舱已满"): result=City.resolve_node(state,"discard")
	check(result.ok,"奖励可处理:"+str(result))

func full_run(mode: String, seed: int) -> void:
	var state = new_run(mode,seed)
	for index in range(4):
		check(City.floor_data(state).nodes.size()==City.COUNTS[index] and state.player.action_points==City.AP[index],"四层精确节点/AP")
		for id in City.floor_data(state).recommended_path.slice(1):
			if not walk(state,id): return
			settle(state,true)
			if state.dungeon.status=="defeated": check(false,"真实战斗自动策略未通关"); return
			var restored = Run.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
			check(restored!=null,"每步JSON读档有效")
			if restored==null: return
			state=restored
		check(state.hunt.global==0 and state.board.entities.is_empty(),"无追猎与部署")
		if index<3: check(City.ascend(state).ok,"出口上行")
	check(City.extract(state).ok and state.dungeon.completed,"完成四层")
	check(GameState.is_extraction_run_resumable(state),"归航后未写入结算的存档仍可恢复")
	var gold: int=state.inventory.local_gold
	check(not City.extract(state).ok and state.inventory.local_gold==gold,"通关奖励只发一次")
	var profile_script = load("res://src/logic/extraction/meta_profile.gd")
	var profile: Dictionary=profile_script.create_profile()
	var a: Dictionary=profile_script.settle_run(profile,state,true,Config.equipment,Config.pets)
	var b: Dictionary=profile_script.settle_run(profile,state,true,Config.equipment,Config.pets)
	check(a.settled and b.already_settled and a.credits_balance==b.credits_balance,"跨页面重复结算幂等")

func fight(state: Variant) -> void:
	GameState.extraction_run_state=state
	GameState.current_world_id="meme_extraction"
	GameState.player_major_id="mimo_extraction"
	GameState.run_seed=state.seed
	GameState.run_difficulty=0
	var context = Context.from_dict(state.encounter)
	GameState.run_battles_won=state.defeated_entity_ids.size()
	GameState.run_hp=state.player.hp
	GameState.run_max_hp=state.player.max_hp
	GameState.deck_card_ids.assign(state.inventory.deck)
	GameState.run_upgraded_card_indices.assign(state.inventory.upgraded_indices)
	GameState.run_meta_effects.clear()
	GameState.pending_buffs.clear()
	GameState.player_stats["current_enemy_id"]=context.enemy_id
	var player := GameState.create_battle_player()
	var battle := Battle.new(player,Config.enemies[context.enemy_id])
	var actions := 0
	while battle.state==Battle.BattleState.PLAYER_TURN and battle.turn_count<40 and actions<500:
		actions+=1
		var played := false
		for id in ["mx_record","mx_launch","mx_forward","mx_break_defense","mx_fan_discharge","mx_barrage","mx_repeat","mx_memo","mx_save","mx_defense"]:
			if id=="mx_record" and state.protocol.get("record_armed",false): continue
			var index: int=player.hand.find_custom(func(c): return c.id==id)
			if index>=0 and battle.can_play_card(index):
				battle.play_card(index); played=true; break
		if not played: battle.end_player_turn()
	var won: bool=battle.enemy.hp<=0 and player.hp>0
	battle_metrics.append({"protocol":state.protocol_id,"seed":state.seed,"floor":int(state.dungeon.floor_index)+1,"node":City.progress(state).current,"rounds":battle.turn_count,"hp":player.hp,"won":won})
	var result=Result.create(context,Config.enemies[context.enemy_id],won,player.hp)
	var tick: int=state.world_tick
	check(City.apply_battle(state,result).applied,"真实卡牌战斗回写")
	check(not City.apply_battle(state,result).applied and state.world_tick==tick,"战斗返回不重复推进世界")

func boundaries() -> void:
	var state = new_run()
	var legacy=Run.create(8).to_dict(); legacy.schema_version=1; legacy.erase("dungeon")
	check(Run.from_dict(legacy)!=null and Run.from_dict(legacy).dungeon.is_empty(),"v1迁移不注入副本")
	legacy.gameplay_version=2
	check(Run.from_dict(legacy).gameplay_version==2,"v2旧玩法保留")
	check(not City.preview(state,["S","X"]).ok,"拒绝画面近但不邻接")
	var first:=City.preview(state,["S","A"])
	check(City.move(state,first).ok,"提交首次预览")
	check(not City.move(state,first).ok and state.player.action_points==5,"旧预览与双击不能重复扣点")
	settle(state)
	walk(state,"P"); settle(state)
	var gold: int=state.inventory.local_gold
	walk(state,"A"); walk(state,"P")
	check(state.inventory.local_gold==gold and City.progress(state).pending.is_empty(),"回访不刷奖励")
	walk(state,"A"); walk(state,"C")
	check(state.player.action_points==0 and not state.encounter.is_empty(),"最后一点照常触发战斗")
	settle(state)
	check(not City.preview(state,["C","R"]).ok,"零点拒绝移动")
	check(City.extract(state,true).ok and state.player.hp>0 and state.inventory.local_gold>=gold,"零点免费保留资源归航")
	state=new_run()
	City._enter_floor(state,1)
	walk(state,"A")
	var wind:=City.preview(state,["A","P","Q","C"],true)
	check(wind.ok and wind.path==["A","P","Q"] and wind.truncated,"风券在未领取补给截断")
	var before: int=state.player.action_points
	check(City.move(state,wind).ok and state.player.action_points==before-1 and state.dungeon.tickets==0,"拐弯两步只扣一点一券")
	settle(state)
	state=new_run()
	City._enter_floor(state,1)
	City._enter_floor(state,2)
	walk(state,"A"); walk(state,"P"); settle(state); walk(state,"Q")
	check(City.distance_to_exit(state,"K")==9,"关桥距离")
	settle(state)
	check("D" in City.neighbors(state,"K"),"绞盘免费开桥")
	state=Run.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	check(state!=null and "D" in City.neighbors(state,"K"),"桥状态存档恢复")
	state=new_run()
	City._enter_floor(state,1)
	City._enter_floor(state,2)
	City._enter_floor(state,3)
	# 状态边界夹具：从安全路反向到奖励，不能越过守卫领取。
	City.progress(state).current="W"
	walk(state,"V")
	check(City.progress(state).pending.is_empty() and not City.resolve_node(state).ok,"反向到V不能偷领奖励")
	state=new_run()
	walk(state,"A"); settle(state)
	walk(state,"C")
	var failure=Result.create(Context.from_dict(state.encounter),null,false,0)
	City.apply_battle(state,failure)
	state.inventory.local_gold=999
	var retry=City.retry_floor(state)
	check(retry!=null and retry.player.hp==72 and retry.player.action_points==6 and retry.inventory.local_gold==0 and retry.encounter.is_empty(),"战败完整回滚入层资源")
	check(Run.from_dict(state.to_dict())!=null,"战败可存档并重试")
	state=new_run()
	walk(state,"A"); settle(state); walk(state,"C"); settle(state); walk(state,"D")
	for i in range(6): City.Cargo.add_reward(state,{"catalog":"material","content_id":"test%d"%i,"value":i,"slots":1})
	var old: Array=state.inventory.cargo_items.duplicate(true)
	check(not City.resolve_node(state).ok,"满舱不吞新奖励")
	check(not City.resolve_node(state,"replace","missing").ok and state.inventory.cargo_items==old,"错误替换保留原货物")
	check(City.resolve_node(state,"discard").ok,"满舱可放弃新物品继续")


func persistence_and_items() -> void:
	var state=new_run()
	City._enter_floor(state,1)
	walk(state,"A")
	var ap: int=state.player.action_points
	var tickets: int=state.dungeon.tickets
	var invalid:=City.preview(state,["A","B","C"],true)
	check(not invalid.ok and state.player.action_points==ap and state.dungeon.tickets==tickets,"首步遇战斗不足2步，不扣券")
	var preview:=City.preview(state,["A","P","Q"],true)
	check(preview.ok and state.player.action_points==ap,"查看或取消预览不消耗")
	City.move(state,preview); settle(state)
	state.dungeon.tickets=1
	# 三段均已知，最后在未处理补给处停下。
	City.progress(state).revealed.append_array(["D","R"])
	preview=City.preview(state,["Q","C","D","R"],true)
	check(preview.ok and preview.path.size()==4,"三步拐弯风行预览")
	check(City.move(state,preview).ok,"三步风行提交")
	settle(state)
	var store=load("res://src/logic/extraction/extraction_save_store.gd").new("/tmp/sky-city-test-run.json","/tmp/sky-city-test-backup.json","/tmp/sky-city-test-temp.json")
	store.clear()
	check(store.save_state(state),"真实原子文件存档")
	var restored=store.load_state()
	check(restored!=null and restored.player.action_points==state.player.action_points and restored.dungeon.tickets==state.dungeon.tickets,"文件读档不补点、不返券")
	check(store.save_state(state),"轮换备份")
	var file=FileAccess.open(store.save_path,FileAccess.WRITE); file.store_string("{broken"); file.close()
	check(store.load_state()!=null,"主档损坏回退备份")
	store.clear()
	state=new_run()
	for i in range(1,4): City._enter_floor(state,i)
	City.progress(state).current="Q"
	state.player.hp=40; state.inventory.local_gold=45
	check(City.purchase(state,"heal").ok and state.player.hp==58 and state.player.action_points==12,"商店回血18、不恢复地图AP")
	check(not City.purchase(state,"heal").ok,"商店限购不重复扣钱")
	check(City.purchase(state,"sky_wind_ticket").ok and state.inventory.local_gold==0,"风行券25金币真实生效")
	check(not City.purchase(state,"anything").ok,"商店拒绝未知商品")
	state.dungeon.floor_index=4
	check(Run.from_dict(state.to_dict())==null,"非法楼层存档被拒绝")


func battle_resume() -> void:
	var state=new_run()
	walk(state,"A"); settle(state); walk(state,"C")
	GameState.extraction_run_state=state
	GameState.current_world_id="meme_extraction"
	GameState.player_major_id="mimo_extraction"
	var player:=Character.new("player","弥默",72,true)
	player.set_rng(state.make_rng("battle_resume"))
	var core=load("res://src/logic/extraction/core_v2.gd")
	for id in state.inventory.deck: player.deck.append(core.card(Config.cards[id]))
	player.draw_pile=player.deck.duplicate()
	var battle:=Battle.new(player,Config.enemies.mx_vault_guardian)
	var index: int=player.hand.find_custom(func(c):return c.id=="mx_barrage")
	check(index>=0 and battle.play_card(index),"战斗中打出真实攻击")
	battle._world_rules.save_checkpoint(battle)
	var hp: int=battle.enemy.hp
	var energy: int=battle.energy
	var hand: Array=player.hand.map(func(c):return c.id)
	var restored=Run.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	GameState.extraction_run_state=restored
	var next_player:=Character.new("player","弥默",72,true)
	next_player.set_rng(restored.make_rng("battle_resume"))
	for id in restored.inventory.deck: next_player.deck.append(core.card(Config.cards[id]))
	next_player.draw_pile=next_player.deck.duplicate()
	var next_battle:=Battle.new(next_player,Config.enemies.mx_vault_guardian)
	check(next_battle.enemy.hp==hp and next_battle.energy==energy and next_player.hand.map(func(c):return c.id)==hand,"中途读档恢复敌血、能量、手牌")
	check(restored.player.action_points==4 and restored.world_tick==2,"战斗重载不补扣地图行动")
