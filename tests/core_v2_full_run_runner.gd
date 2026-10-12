extends "res://tests/extraction_full_run_runner.gd"
## 新版真实场景衔接；路线与非教学战数值另由core_v2_journey固定种子验证。
func _run_extraction_journey() -> void:
	_prepare_isolated_profile()
	var menu := (load("res://src/ui/screens/menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await _wait_frames(2)
	menu.get_node("MenuSidebar/Margin/VBox/StartButton").pressed.emit()
	var prep = await _wait_for_scene("ExtractionPrepScreen")
	# 此回归专门覆盖选单中保留的原版棋盘入口。
	prep.dungeon_option.select(1)
	prep.dungeon_option.item_selected.emit(1)
	prep.gameplay_version = 2
	prep._select_protocol("record")
	prep.seed_edit.text = "9272701"
	prep._start_run()
	var map = await _wait_for_scene("ExtractionMapScreen")
	await _wait_frames(3)
	var state = GameState.extraction_run_state
	assert(state.gameplay_version==2 and state.inventory.deck.size()==8,"默认产品入口进入新版8牌")
	if map.tutorial_panel.visible: map._close_tutorial()
	map._select_target(state.board.cells[1].coord)
	var screen = await _wait_for_scene("BattleScreen")
	assert(not screen.skill_button.visible and screen._battle.player.deck.size()==8,"实际接战使用新版卡组")
	var battle: Battle = screen._battle
	while battle.state==Battle.BattleState.PLAYER_TURN and battle.turn_count<15:
		var played := false
		for id in ["mx_record","mx_barrage","mx_repeat","mx_save","mx_defense"]:
			if id=="mx_record" and state.protocol.record_armed: continue
			var index: int = battle.player.hand.find_custom(func(c):return c.id==id)
			if index>=0 and battle.can_play_card(index):
				battle.play_card(index)
				played=true
				break
		if not played: battle.end_player_turn()
	assert(battle.enemy.hp==0 and battle.player.hp>0,"教学战使用真实卡牌获胜")
	map = await _wait_for_scene("ExtractionMapScreen")
	await _claim_battle_card_reward(map,state)
	assert(state.inventory.deck.size()==9 and state.inventory.local_gold==16,"场景返回后基础金币与卡牌结算")
	# UI测试定位出口；真实逐步探索和追兵在core_v2_journey中验证。
	await _complete_stable_extraction(map,state)
	var summary = await _wait_for_scene("ExtractionSummaryScreen")
	assert("成功带出" in summary.outcome_label.text,"新版完整场景进入成功结算")
	assert("组合完成" in summary.run_summary_label.text,"真实组合进入结算回顾")
	print("CORE_V2_UI_JOURNEY_OK")
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)
