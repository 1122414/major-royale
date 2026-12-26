extends "res://tests/extraction_full_run_runner.gd"
const City := preload("res://src/logic/extraction/sky_city.gd")

func _run_extraction_journey() -> void:
	_prepare_isolated_profile()
	var menu := (load("res://src/ui/screens/menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene=menu
	await _wait_frames(2)
	menu.get_node("MenuSidebar/Margin/VBox/StartButton").pressed.emit()
	var prep = await _wait_for_scene("ExtractionPrepScreen")
	assert(prep.use_sky_city,"默认入口推荐流云遗城")
	for advanced in [false, true]:
		prep._toggle_advanced_config(advanced)
		assert(prep.difficulty_option.focus_neighbor_bottom==prep.start_button.get_path(),"副本键盘导航跳过隐藏合同")
		assert(prep.start_button.focus_neighbor_top==prep.difficulty_option.get_path(),"开始按钮返回可见副本配置")
	prep._toggle_advanced_config(false)
	await capture("prep")
	prep.seed_edit.text="101"
	prep._start_run()
	var map = await _wait_for_scene("SkyCityMapScreen")
	print("SKY_UI_VIEWPORT "+str(get_viewport().get_visible_rect().size))
	for floor_index in range(4):
		_resize_layout(map)
		await _wait_frames(3)
		await capture("floor-%02d" % (floor_index+1))
		if floor_index==0:
			map.board.get_node("Node_A").grab_focus()
			var press:=InputEventAction.new()
			press.action="ui_accept"; press.pressed=true
			Input.parse_input_event(press)
			await _wait_frames(1)
			var release:=InputEventAction.new()
			release.action="ui_accept"; release.pressed=false
			Input.parse_input_event(release)
			await _wait_frames(2)
			assert(map.selected=="A" and map.receipt.get("ok",false),"键盘确认节点产生有效预览")
			map._cancel()
		var state=GameState.extraction_run_state
		assert(map.board._buttons.size()==City.COUNTS[floor_index],"实机节点精确数量")
		for button in map.board._buttons:
			assert(button.size.x>=44 and button.size.y>=44,"命中区至少44像素")
		for i in map.board._buttons.size():
			for j in range(i+1,map.board._buttons.size()):
				assert(not map.board._buttons[i].get_rect().intersects(map.board._buttons[j].get_rect()),"命中区无重叠")
		for id in City.floor_data(state).recommended_path.slice(1):
			map.board.get_node("Node_"+str(id)).pressed.emit()
			assert(not map.confirm_button.disabled,"邻接节点可确认移动")
			await map._move()
			if not state.encounter.is_empty():
				var screen=await _wait_for_scene("BattleScreen")
				await _wait_frames(3)
				await capture("battle" if floor_index==0 else "last-battle")
				var battle: Battle=screen._battle
				var count:=0
				while battle.state==Battle.BattleState.PLAYER_TURN and battle.turn_count<30 and count<500:
					count+=1
					var played:=false
					for card_id in ["mx_record","mx_barrage","mx_repeat","mx_memo","mx_save","mx_defense"]:
						if card_id=="mx_record" and state.protocol.get("record_armed",false): continue
						var index: int=battle.player.hand.find_custom(func(c):return c.id==card_id)
						if index>=0 and battle.can_play_card(index): battle.play_card(index); played=true; break
					if not played: battle.end_player_turn()
				assert(battle.enemy.hp<=0 and battle.player.hp>0,"场景真实卡牌获胜")
				map=await _wait_for_scene("SkyCityMapScreen")
				_resize_layout(map)
				await _wait_frames(3)
			var pending: Dictionary=City.progress(state).pending
			if not pending.is_empty():
				if pending.type=="card": map._resolve("mx_barrage")
				elif pending.type=="upgrade":
					for i in state.inventory.deck.size():
						if not Config.cards[state.inventory.deck[i]].upgrade_data.is_empty() and i not in state.inventory.upgraded_indices: map._resolve(str(i)); break
				else: map._resolve("claim")
		if floor_index<3:
			map._ask("ascend")
			await map._confirm_exit()
	map._ask("extract")
	await map._confirm_exit()
	var summary=await _wait_for_scene("ExtractionSummaryScreen")
	await _wait_frames(3)
	assert("通关归航" in summary.outcome_label.text,"真实场景四层通关结算")
	assert(GameState.extraction_run_state.dungeon.completed,"通关凭证")
	await capture("summary")
	print("SKY_UI_JOURNEY_OK")
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)

func capture(label: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var dir:="res://Plan_/10.10/runtime"
	DirAccess.make_dir_recursive_absolute(dir)
	var prefix := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-prefix="): prefix=arg.trim_prefix("--capture-prefix=")
	get_viewport().get_texture().get_image().save_png(dir+"/"+prefix+label+".png")


func _resize_layout(map: Control) -> void:
	if "--layout-4by3" not in OS.get_cmdline_user_args(): return
	map.size=Vector2(1024,768)
	map._layout()
	assert(map.size==Vector2(1024,768),"4:3布局夹具尺寸")
	assert(map.panel.get_rect().end.x<=1024 and map.panel.get_rect().end.y<=768,"4:3侧栏不越界")
	assert(map.toolbar.get_rect().end.x<=1024,"4:3操作条不越界")
