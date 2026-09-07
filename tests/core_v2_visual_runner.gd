extends "res://tests/visual_extraction_runner.gd"
## 新版界面单独验收，不改变旧版视觉断言。
func _build_screen(target: String) -> Node:
	GameState.start_extraction_run(9272701,0,"trending" if interaction_state == "trending" else "record","","V2_VISUAL")
	GameState.player_major_id = "mimo_extraction"
	if target == "battle":
		var run = GameState.extraction_run_state
		var entity: Dictionary = run.board.entities.filter(func(e):return e.get("v2_tutorial",false))[0]
		run.player.coord = entity.coord.duplicate()
		var context: Dictionary = load("res://src/logic/extraction/encounter_bridge.gd").begin_encounter(run,entity.id,"active_engage")
		GameState.player_stats.current_enemy_id = entity.enemy_id
		GameState.deck_card_ids.assign(run.inventory.deck)
		GameState.run_upgraded_card_indices.assign(run.inventory.upgraded_indices)
		GameState.run_hp = int(run.player.hp)
		GameState.run_max_hp = int(run.player.max_hp)
	if target == "summary":
		GameState.extraction_run_state.extraction.status = "complete"
		GameState.extraction_run_state.extraction.method = "stable"
	return (load("res://src/ui/screens/extraction_%s.tscn" % target) if target != "battle" else load("res://src/ui/screens/battle.tscn")).instantiate()

func _apply_interaction_state(screen: Node) -> void:
	if screen_id == "battle":
		if interaction_state != "trending":
			var rules = screen._battle._world_rules
			rules._record(rules.payload(load("res://src/logic/extraction/core_v2.gd").card(Config.cards.mx_memo)))
			rules._record(rules.payload(load("res://src/logic/extraction/core_v2.gd").card(Config.cards.mx_barrage)))
			rules._protocol_state.preserve_script = true
			screen._update_ui()
		if interaction_state == "input":
			var index: int = screen._battle.player.hand.find_custom(func(c):return c.id=="mx_record")
			_visual_assert(index>=0,"手柄测试有录制牌")
			await get_tree().create_timer(0.6).timeout
			screen.hand_container.get_child(index).grab_focus()
			_visual_assert(screen.get_viewport().gui_get_focus_owner()==screen.hand_container.get_child(index),"手柄确认前焦点保持在录制牌")
			var press := InputEventJoypadButton.new()
			press.button_index = JOY_BUTTON_A
			press.pressed = true
			screen.get_viewport().push_input(press)
			await get_tree().process_frame
			press = InputEventJoypadButton.new()
			press.button_index = JOY_BUTTON_A
			press.pressed = false
			screen.get_viewport().push_input(press)
			await get_tree().create_timer(0.6).timeout
			_visual_assert(GameState.extraction_run_state.protocol.record_armed,"手柄确认实际打出卡牌")
		var hand: Control = screen.hand_container
		if hand.get_child_count()>0:
			hand.get_child(0).grab_focus()
			await get_tree().process_frame
			_visual_assert(screen.get_viewport().gui_get_focus_owner()!=null,"键盘焦点可用")
	if screen_id == "map":
		var run = GameState.extraction_run_state
		if interaction_state == "reward":
			load("res://src/logic/extraction/v2_rewards.gd").queue(run,"visual","battle",Config.cards,[])
			screen._show_reward_choices()
		elif interaction_state == "deep":
			run.world_tick = 8
			run.player.coord = run.extraction.sites[0].coord.duplicate()
			for n in run.board.get_neighbor_coords(run.player.coord):
				if run.board.get_cell(n).get("v2_deep",false):
					screen._show_deep_choice(n)
					break
	await get_tree().process_frame

func _validate_layout(screen: Node) -> void:
	var paths: Dictionary = {"prep":["Center"],"map":["Margin/VBox/Content/LeftColumn/BoardPanel","Margin/VBox/Content/SidePanel"],"battle":["CompactCombatHUD","HandContainer","ActionPanel"],"summary":["Margin/VBox/Header","Margin/VBox/Actions"]}
	var viewport_rect := get_viewport().get_visible_rect()
	for path in paths[screen_id]:
		var control: Control = screen.get_node(path)
		_visual_assert(control.visible and viewport_rect.grow(2).encloses(control.get_global_rect()),"新版关键布局越界："+path)
	if screen_id == "prep":
		_visual_assert(not screen.protocol_buttons[0].visible and screen.protocol_buttons[1].visible and screen.protocol_buttons[2].visible,"只显示两种开局")
	if screen_id == "battle":
		_visual_assert(not screen.skill_button.visible,"新版无主动技能入口")
		_visual_assert(screen._v2_slots_label!=null and screen._v2_slots_label.visible,"流派状态常驻")
		_visual_assert(viewport_rect.encloses(screen._v2_slots_label.get_global_rect()),"双槽不越界")
	if screen_id == "map":
		_visual_assert(GameState.extraction_run_state.board.cells.size()==24,"实机渲染24地点")
