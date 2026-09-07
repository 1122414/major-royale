extends Node

const RunState := preload("res://src/logic/extraction/extraction_run_state.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CORE_V2: " + message)

func _ready() -> void:
	GameState.extraction_save_enabled = false
	GameState.run_save_enabled = false
	Achievements.save_enabled = false
	MetaProgression.save_enabled = false
	await get_tree().process_frame
	var legacy = RunState.create(9272701)
	check(RunState.from_dict(legacy.to_dict()).gameplay_version == 1, "旧存档保留版本1")
	legacy.gameplay_version = 2
	legacy.journey.deep_entered = true
	check(RunState.from_dict(legacy.to_dict()).journey.deep_entered, "深入状态持久化")
	await run_checks()
	print("CORE_V2_RESULT failures=%d" % failures)
	AudioManager.prepare_shutdown()
	get_tree().quit(1 if failures else 0)

func run_checks() -> void:
	var core = load("res://src/logic/extraction/core_v2.gd")
	for mode in ["record", "trending"]:
		var run = RunState.create(9272701, 0, mode)
		run.gameplay_version = 2
		run.inventory.deck = core.STARTERS[mode].duplicate()
		check(RunState.from_dict(run.to_dict()).inventory.deck.size() == 8, "重复卡不可在存档中去重")
		GameState.extraction_run_state = run
		GameState.current_world_id = "meme_extraction"
		GameState.player_major_id = "mimo_extraction"
		var player := Character.new("player", "测试", 72, true)
		for id in run.inventory.deck: player.deck.append(core.card(Config.cards[id]))
		player.draw_pile = player.deck.duplicate()
		var battle := Battle.new(player, Config.enemies["mx_cache_hound"])
		check(battle.max_energy == 3 and player.hand.size() == 5, "新版能量3且抽牌5")
		check(not battle._world_rules.can_use_active_skill(battle), "新版不提供主动技能")
		battle.enemy.hp = 999
		battle.enemy.max_hp = 999
		if mode == "record":
			check(battle.play_card(player.hand.find_custom(func(c): return c.id == "mx_record")), "录制可用")
			check(battle.play_card(player.hand.find_custom(func(c): return c.id == "mx_barrage")), "记录攻击")
			check(battle._world_rules.slots.size() == 1, "完整效果进入槽")
			var hp_before: int = battle.enemy.hp
			var player_before: int = player.hp
			check(battle.play_card(player.hand.find_custom(func(c): return c.id == "mx_repeat")), "首回合复演可用")
			check(battle.enemy.hp == hp_before - 6 and player.hp == player_before, "复演攻击必须命中敌人，不得命中自己")
			battle._world_rules._record(battle._world_rules.payload(core.card(Config.cards.mx_defense)))
			battle._world_rules._record(battle._world_rules.payload(core.card(Config.cards.mx_memo)))
			check(battle._world_rules.slots.size() == 2 and battle._world_rules.slots[0].id == "mx_defense", "双槽FIFO替换")
			check(battle._world_rules.slots[1].effects.size() == 2, "复合牌保留抽牌和护盾")
			check(battle._world_rules.payload(core.card(Config.cards.mx_compensation_mail)).is_empty(), "含回能牌整张禁止记录")
			battle._world_rules._protocol_state.preserve_script = true
			battle._world_rules.on_player_turn_ended(battle)
			check(battle._world_rules.slots.size() == 2, "保存跨一次回合")
			battle._world_rules.on_player_turn_ended(battle)
			check(battle._world_rules.slots.is_empty(), "未保存回合末清空")
			player.hand = [core.card(Config.cards.mx_repeat)]
			battle.energy = 3
			check(not battle.play_card(0) and battle.energy == 3, "空槽不能扣费")
		else:
			check(run.protocol.heat == 2, "开场2蓄势")
			check(battle.play_card(player.hand.find_custom(func(c): return c.id == "mx_launch")), "启动可用")
			check(run.protocol.heat == 5, "启动加3")
			battle._world_rules.on_player_turn_ended(battle)
			check(run.protocol.heat == 5, "跨回合不衰减")
			check(battle.play_card(player.hand.find_custom(func(c): return c.id == "mx_fan_discharge")), "首回合可释放")
			check(run.protocol.heat == 0, "释放消费全部")
		check(run.journey.tutorial_battle_done, "组合完成记录教学")
	check_journeys()
	check_effect_order_and_resume()
	check_extraction()
	check_maps()
	check_enemies()
	check_rewards()
	GameState.extraction_run_state = null

func check_rewards() -> void:
	var rewards = load("res://src/logic/extraction/v2_rewards.gd")
	var economy = load("res://src/logic/extraction/node_economy.gd")
	var core = load("res://src/logic/extraction/core_v2.gd")
	for mode in ["record", "trending"]:
		for seed_value in range(100):
			var run = RunState.create(seed_value, 0, mode)
			run.gameplay_version = 2
			run.inventory.deck = core.STARTERS[mode].duplicate()
			var options = rewards.choices(run, Config.cards, "test")
			check(options.size() == 3 and options == rewards.choices(run, Config.cards, "test"), "奖励三选一且种子可复现")
			check(Config.cards[options[0].content_id].archetype == ("script" if mode == "record" else "trending"), "首次必有本流派强化")
			var ids: Array = []
			for option in options:
				check(option.content_id not in ids, "候选不能重复")
				ids.append(option.content_id)
		var state = RunState.create(42, 0, mode)
		state.gameplay_version = 2
		state.inventory.deck = core.STARTERS[mode].duplicate()
		rewards.queue(state, "battle1", "battle", Config.cards, [])
		state = RunState.from_dict(state.to_dict())
		var before: int = state.inventory.local_gold
		check(economy.claim_reward_choice(state, "skip", Config.cards, {}, {}).claimed, "恢复后可跳过奖励")
		check(state.inventory.local_gold == before + 24, "基础金币与跳过分开结算")
		check(not economy.claim_reward_choice(state, "skip", Config.cards, {}, {}).claimed, "重复点击不能重复发奖")
		check(not rewards.queue(state, "battle1", "battle", Config.cards, []).get("queued", true), "已结算来源不能重开奖励")
		state.inventory.local_gold = 50
		var coord: Array = state.player.coord
		var shop = rewards.shop(state, coord, Config.cards)
		state.inventory.shop_inventories[state.board.coord_key(coord)] = shop
		check(rewards.remove_card(state, coord, "offer:5", 0).purchased, "商店自选删牌")
		check(state.inventory.deck.size() == 7 and state.inventory.local_gold == 20, "删牌30金币")
		check(not rewards.remove_card(state, coord, "offer:5", 0).purchased, "删牌不可重复扣款")

func check_enemies() -> void:
	var core = load("res://src/logic/extraction/core_v2.gd")
	for enemy_id in ["mx_vault_guardian", "mx_cache_hound", "mx_resource_scavenger"]:
		var run = RunState.create(43, 0, "record")
		run.gameplay_version = 2
		GameState.extraction_run_state = run
		var player := Character.new("player", "测试", 72, true)
		for id in core.STARTERS.record: player.deck.append(core.card(Config.cards[id]))
		player.draw_pile = player.deck.duplicate()
		var battle := Battle.new(player, Config.enemies[enemy_id])
		battle.delay_enemy(1)
		battle.end_player_turn()
		check(battle._world_rules._enemy_actions == 0, "延迟不推进敌人实际行动顺序")
		check(battle.enemy.max_hp == {"mx_vault_guardian":40, "mx_cache_hound":32, "mx_resource_scavenger":36}[enemy_id], "敌人基线生命")
		if enemy_id == "mx_vault_guardian":
			battle.turn_count = 3
			battle._world_rules._enemy_actions = 2
			battle._decide_enemy_intent()
			check(battle.get_enemy_intent_preview().incoming_damage == 14, "守卫重击预告")
			battle.deal_direct_damage_to_enemy(12)
			check(battle.get_enemy_intent_preview().incoming_damage == 0, "打断立即更新预告")
			battle._world_rules.execute_enemy_action(battle)
			check(player.hp == 72, "打断后无伤害")
		elif enemy_id == "mx_cache_hound":
			battle._world_rules.execute_enemy_action(battle)
			battle.turn_count = 2
			battle._decide_enemy_intent()
			check(battle.get_enemy_intent_preview().incoming_damage == 14, "标记扑击14")
			battle._world_rules.execute_enemy_action(battle)
			check(player.hp == 53 and not battle._world_rules._marked, "攻击与扑击一致且清标记")
		else:
			battle.turn_count = 4
			battle._world_rules._enemy_actions = 3
			battle.state = Battle.BattleState.ENEMY_TURN
			battle._decide_enemy_intent()
			battle._world_rules.execute_enemy_action(battle)
			check(battle.enemy_escaped and player.hp == 72, "扫荡机逃走不是玩家死亡")

func check_maps() -> void:
	var compact = load("res://src/logic/extraction/compact_map.gd")
	var generator = load("res://src/logic/extraction/board_generator.gd")
	var director = load("res://src/logic/extraction/deployment_director.gd")
	for seed_value in range(100):
		var run = RunState.create(seed_value)
		run.gameplay_version = 2
		check(compact.generate(run).valid, "24点拓扑连通、教学入口、绕行及出口")
		check(run.board.entities.size()==7, "四普通两精英一Boss")
		var restored = RunState.from_dict(run.to_dict())
		check(generator.ensure_full_topology(restored).valid and restored.board.cells.size()==24, "新版恢复不得扩为81")
		check(restored.board.to_dict()==run.board.to_dict(), "地图与迷雾完整恢复")
		var hidden_count := 0
		for cell in run.board.cells:
			if not cell.revealed: hidden_count += 1
		check(hidden_count > 10, "未探索奖励仍保留迷雾")
		for entity in run.board.entities: check(run.board.has_active_coord(entity.coord), "部署合法坐标")
		run.world_tick = 20
		check(director.resolve_tick(run, Config.enemies).deployed.is_empty(), "无周期刷怪")
		var warning = director.schedule_v2(run, "key_loot")
		check(not warning.is_empty() and warning.arrives_at_tick == 22, "增援提前两步公开位置")
		run.world_tick = 22
		check(director.resolve_tick(run, Config.enemies).deployed.size()==1, "阶段节点只部署一次")
		check(director.schedule_v2(run, "key_loot").is_empty(), "增援不能重复触发")
	var legacy = RunState.create(9272701)
	check(generator.generate_into_state(legacy,Config.map_templates).valid and legacy.board.cells.size()==81, "旧版仍是81节点")

func check_extraction() -> void:
	var compact = load("res://src/logic/extraction/compact_map.gd")
	var exits = load("res://src/logic/extraction/extraction_system.gd")
	var bridge = load("res://src/logic/extraction/encounter_bridge.gd")
	var context_class = load("res://src/logic/extraction/encounter_context.gd")
	var result_class = load("res://src/logic/extraction/battle_result.gd")
	var turn = load("res://src/logic/extraction/world_turn_resolver.gd")
	var run = RunState.create(42,0,"record")
	run.gameplay_version = 2
	compact.generate(run)
	var site: Dictionary = run.extraction.sites[0]
	check(run.board.get_cell(site.coord).revealed, "出口位置开局公开")
	run.player.coord = site.coord.duplicate()
	check(not exits.begin(run,site.id).started, "8步之前不开放")
	run.world_tick = 8
	exits.refresh_sites(run)
	var hp: int = run.player.hp
	check(exits.enter_deep(run).entered, "主动深入可用")
	check(run.player.hp == hp and run.journey.deep_entered, "深入不回血")
	check(not exits.enter_deep(run).entered, "深入只开一段")
	run = RunState.from_dict(run.to_dict())
	check(run.journey.deep_entered and run.hunt.deployment_warnings.size()==1, "深入和预告持久化")
	# 返回常规出口无需击败Boss；保留两步准备及最终确认。
	check(turn.resolve_extraction_action(run,"start",site.id,{},{}).success, "深入后仍可启动常规撤离")
	check(run.extraction.remaining_ticks==1, "启动推进第一步")
	check(turn.resolve_extraction_action(run,"wait",site.id,{},{}).success, "第二步准备")
	check(run.extraction.status == "awaiting_confirmation", "必须最后确认")
	check(exits.confirm(run).completed and not exits.confirm(run).completed, "撤离幂等确认")
	# 携货扫荡机逃走不能丢失玩家旧货物或生成奖励。
	run = RunState.create(44)
	run.gameplay_version = 2
	compact.generate(run)
	var scavenger: Dictionary = run.board.entities.filter(func(e):return e.enemy_id=="mx_resource_scavenger")[0]
	var cargo = load("res://src/logic/extraction/cargo_system.gd")
	cargo.add_reward(run,scavenger.carried_loot)
	var before: int = cargo.total_value(run)
	bridge.begin_encounter(run,scavenger.id,"active_engage")
	var context = context_class.from_dict(run.encounter)
	var result = result_class.create(context,Config.enemies[scavenger.enemy_id],false,50)
	result.escaped = true
	result.result_id = context.encounter_id + ":escaped"
	check(bridge.apply_battle_result(run,result).applied, "扫荡机独立逃离结算")
	check(run.extraction.status != "failed" and cargo.total_value(run)==before and run.inventory.pending_reward_choices.is_empty(), "逃跑不死亡不偷旧货不发奖")
	check(not bridge.apply_battle_result(run,result).applied, "逃跑不可重复结算")
	var boss: Dictionary = run.board.entities.filter(func(e):return e.enemy_id=="mx_zero_maintainer")[0]
	run.player.coord = boss.coord
	run.journey.deep_entered = true
	bridge.begin_encounter(run,boss.id,"active_engage")
	context = context_class.from_dict(run.encounter)
	result = result_class.create(context,Config.enemies[boss.enemy_id],true,50)
	check(bridge.apply_battle_result(run,result).applied, "深入Boss结算")
	check(run.extraction.status=="awaiting_confirmation" and cargo.total_value(run)>before, "Boss货物与快速撤离")
	check(not bridge.apply_battle_result(run,result).applied, "Boss收益不重复")

func check_effect_order_and_resume() -> void:
	var core = load("res://src/logic/extraction/core_v2.gd")
	var run = RunState.create(73,0,"record")
	run.gameplay_version = 2
	run.inventory.deck = core.STARTERS.record.duplicate()
	run.encounter = {"encounter_id":"snapshot73","entity_id":"enemy73","enemy_id":"mx_vault_guardian","player_coord":[5,5],"enemy_coord":[5,5],"run_id":run.run_id,"world_tick":1,"contact_type":"active_engage","state":"in_battle"}
	GameState.extraction_run_state = run
	var player := Character.new("player","测试",72,true)
	for id in run.inventory.deck: player.deck.append(core.card(Config.cards[id]))
	player.draw_pile = player.deck.duplicate()
	player.set_rng(run.make_rng("hand",0))
	var battle := Battle.new(player,Config.enemies.mx_vault_guardian)
	battle.enemy.max_hp = 100
	battle.enemy.hp = 100
	player.hp = 50
	var composite: Resource = core.CARD.from_dict({"id":"test_sequence","name":"顺序验证","type":"attack","effects":[{"type":"debuff","status_id":"vulnerable","status_stacks":1,"target":"enemy"},{"type":"damage","value":6,"target":"enemy"},{"type":"heal","value":3,"target":"self"}]})
	battle._world_rules._record(battle._world_rules.payload(composite))
	player.hand.assign([core.card(Config.cards.mx_repeat)])
	var preview := battle.get_card_immediate_preview(0)
	check(int(preview.enemy_hp_after)==91 and int(preview.player_hp_after)==53,"状态先于伤害，预览依顺序结算")
	check(battle.play_card(0),"复合脚本可执行")
	check(battle.enemy.hp==91 and player.hp==53,"复演完整效果顺序与预览一致")
	var saved: Dictionary = run.inventory.battle_checkpoint.duplicate(true)
	check(not saved.is_empty(),"每次出牌保存检查点")
	run = RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())))
	check(run!=null,"战斗快照可序列化")
	GameState.extraction_run_state = run
	var restored_player := Character.new("player","恢复",72,true)
	for id in run.inventory.deck: restored_player.deck.append(core.card(Config.cards[id]))
	restored_player.draw_pile = restored_player.deck.duplicate()
	restored_player.set_rng(run.make_rng("hand",0))
	var resumed := Battle.new(restored_player,Config.enemies.mx_vault_guardian)
	check(resumed.enemy.hp==91 and restored_player.hp==53 and resumed.energy==2,"异常退出恢复真实血量和能量")
	check(resumed._world_rules.slots.size()==1 and resumed._world_rules.slots[0].effects.size()==3,"恢复完整双槽内容")
	check(run.inventory.battle_checkpoint.piles==saved.piles,"恢复手牌抽弃牌堆不重复抽牌")
	GameState.run_potion_ids.assign(["emergency_bandage"])
	check(resumed.use_potion(0),"恢复后的战斗可使用药品")
	check(run.inventory.battle_potion_ids.is_empty(),"药品消耗同步检查点，恢复不得返还")
	var store_script = load("res://src/logic/extraction/extraction_save_store.gd")
	var store = store_script.new("res://build/core-v2/resume-test.json","res://build/core-v2/resume-test.backup.json","res://build/core-v2/resume-test.tmp.json")
	store.clear()
	check(store.save_state(run) and store.save_state(run),"新版检查点原子写盘")
	var broken := FileAccess.open("res://build/core-v2/resume-test.json",FileAccess.WRITE)
	broken.store_string("interrupted{")
	broken.close()
	var backup = store.load_state()
	check(backup!=null and backup.gameplay_version==2 and not backup.inventory.battle_checkpoint.is_empty(),"异常写盘后使用有效备份恢复")
	store.clear()
	resumed._world_rules.slots.clear()
	var lethal: Resource = core.CARD.from_dict({"id":"test_lethal","name":"中断验证","type":"attack","effects":[{"type":"damage","value":999,"target":"enemy"},{"type":"heal","value":20,"target":"self"}]})
	resumed._world_rules._record(resumed._world_rules.payload(lethal))
	resumed._world_rules._record(resumed._world_rules.payload(core.card(Config.cards.mx_defense)))
	restored_player.hand.assign([core.card(Config.cards.mx_perfect_axis)])
	resumed.energy = 3
	var before_hp := restored_player.hp
	var before_shield := restored_player.shield
	check(resumed.play_card(0),"全部复演可执行")
	check(restored_player.hp==before_hp and restored_player.shield==before_shield,"击杀后停止本脚本和后续槽位")
	check(resumed._world_rules.slots.is_empty() and run.protocol.heat==0 and run.inventory.battle_checkpoint.is_empty(),"战斗结束清资源与检查点")

func check_journeys() -> void:
	for mode in ["record","trending"]:
		for deep in [false,true]:
			var runner = load("res://tests/core_v2_journey.gd").new()
			var result: Dictionary = runner.run(9272701,mode,deep)
			print("CORE_V2_JOURNEY "+JSON.stringify(result))
			check(result.errors.is_empty(),"完整闭环没有逻辑阻断")
			check(result.success,"双开局常规及深入可通过实际卡牌完成")
