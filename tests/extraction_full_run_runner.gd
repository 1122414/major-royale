extends Node
## 模因远征默认入口整局回归：成功闭环、仓库回流、战败原因与快速重试。

const SCENE_TIMEOUT_MSEC := 10000
const EncounterBridgeScript := preload("res://src/logic/extraction/encounter_bridge.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")

var _previous_ai_enabled := false
var _previous_run_save_enabled := true
var _previous_extraction_save_enabled := true
var _previous_achievement_save_enabled := true
var _previous_meta_save_enabled := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run_extraction_journey")


func _run_extraction_journey() -> void:
	_prepare_isolated_profile()
	var menu := (load("res://src/ui/screens/menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await _wait_frames(2)
	var start_button := menu.get_node("MenuSidebar/Margin/VBox/StartButton") as Button
	assert(start_button.visible and "开始模因远征" in start_button.text, "默认入口必须直达模因远征")
	start_button.pressed.emit()

	var prep = await _wait_for_scene("ExtractionPrepScreen")
	_assert_prep_guidance(prep)
	prep.seed_edit.text = "9272701"
	prep._select_protocol("pity")
	prep._start_run()

	var map = await _wait_for_scene("ExtractionMapScreen")
	var state: Variant = GameState.extraction_run_state
	assert(state != null and state.protocol_id == "pity", "整备选择必须写入真实远征状态")
	await _complete_first_move(map, state)
	map = await _verify_safe_stop_and_resume(map, state)
	if map.tutorial_panel.visible:
		map._close_tutorial()
	await _start_controlled_battle(state, "journey-success-hound")

	var battle = await _wait_for_scene("BattleScreen")
	_assert_battle_guidance(battle)
	battle._battle.enemy.hp = 1
	battle._battle.enemy.shield = 0
	battle._battle.enemy.statuses.clear()
	var winning_hand: Array[Resource] = [Config.cards["mx_barrage"] as Resource]
	battle._battle.player.hand = winning_hand
	battle._battle.energy = 3
	battle._update_ui()
	battle._on_card_clicked(0)

	map = await _wait_for_scene("ExtractionMapScreen")
	await _claim_battle_card_reward(map, state)
	await _complete_stable_extraction(map, state)

	var summary = await _wait_for_scene("ExtractionSummaryScreen")
	assert("成功带出" in summary.outcome_label.text, "确认撤离后必须进入成功带出结算")
	assert("下一步" in summary.notice_label.text, "成功结算必须明确后续目标")
	assert(summary.credits_value.text.begins_with("+"), "成功结算必须单独显示回收信用增量")
	assert(summary.samples_value.text.begins_with("+"), "成功结算必须单独显示模因样本增量")
	assert(summary.xp_value.text.ends_with("XP"), "成功结算必须单独显示账号经验增量")
	assert(summary.run_summary_label.get_line_count() >= 3, "成功结算必须按路线、战斗与构筑回顾本局")
	assert(int(summary.run_summary.get("battles_won", 0)) == 1, "整局摘要必须记录真实战斗胜利")
	assert(int(summary.run_summary.get("route_steps", 0)) >= 1, "整局摘要必须记录真实地图移动")
	assert(int(summary.run_summary.get("extraction_decisions", 0)) >= 2, "整局摘要必须记录启动与确认撤离")
	summary.armory_button.pressed.emit()

	var armory = await _wait_for_scene("ExtractionArmoryScreen")
	assert("账号 Lv." in armory.summary_label.text, "成功结算后必须能查看局外成长")
	armory.back_button.pressed.emit()
	prep = await _wait_for_scene("ExtractionPrepScreen")
	_assert_prep_guidance(prep)

	prep.seed_edit.text = "9272702"
	prep._start_run()
	map = await _wait_for_scene("ExtractionMapScreen")
	state = GameState.extraction_run_state
	await _start_controlled_battle(state, "journey-failure-hound")
	battle = await _wait_for_scene("BattleScreen")
	_assert_battle_guidance(battle)
	battle._battle.player.hp = 1
	battle._battle.player.shield = 0
	battle._battle.player.statuses.clear()
	battle._battle._apply_damage_to_player(999)
	battle._battle._check_end_conditions()

	summary = await _wait_for_scene("ExtractionSummaryScreen")
	assert("带出失败" in summary.outcome_label.text, "生命归零后必须进入带出失败结算")
	assert("仓检犬" in summary.notice_label.text, "失败结算必须保留可读的具体失败对象")
	assert("下一步" in summary.notice_label.text, "失败结算必须说明如何调整后再试")
	assert(summary.xp_value.text.ends_with("XP"), "失败结算也必须明确显示保留的账号经验")
	assert("再试一次" in summary.continue_button.text, "失败后必须提供明确快速重试入口")
	var retry_started := Time.get_ticks_msec()
	summary.continue_button.pressed.emit()
	prep = await _wait_for_scene("ExtractionPrepScreen")
	assert(Time.get_ticks_msec() - retry_started < 5000, "战败后回到可重试整备必须少于5秒")
	_assert_prep_guidance(prep)

	print("TEST: 模因远征默认入口成功闭环、失败原因与快速重试通过")
	_restore_runtime_flags()
	MetaProgression.reset_profile()
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)


func _prepare_isolated_profile() -> void:
	_previous_ai_enabled = Settings.ai_enabled
	_previous_run_save_enabled = GameState.run_save_enabled
	_previous_extraction_save_enabled = GameState.extraction_save_enabled
	_previous_achievement_save_enabled = Achievements.save_enabled
	_previous_meta_save_enabled = MetaProgression.save_enabled
	Settings.ai_enabled = false
	GameState.run_save_enabled = false
	GameState.extraction_save_enabled = false
	Achievements.save_enabled = false
	MetaProgression.save_enabled = false
	MetaProgression.reset_profile()


func _restore_runtime_flags() -> void:
	Settings.ai_enabled = _previous_ai_enabled
	GameState.run_save_enabled = _previous_run_save_enabled
	GameState.extraction_save_enabled = _previous_extraction_save_enabled
	Achievements.save_enabled = _previous_achievement_save_enabled
	MetaProgression.save_enabled = _previous_meta_save_enabled


func _assert_prep_guidance(prep: Node) -> void:
	var subtitle := prep.get_node("Center/Margin/VBox/Subtitle") as Label
	assert("第 1 步" in subtitle.text, "行前整备首帧必须给出第一步")
	assert(not prep.seed_edit.visible and not prep.tester_edit.visible, "首次玩家不应被高级测试字段干扰")
	assert(prep.start_button.visible and not prep.start_button.disabled, "整备页必须随时可开始远征")


func _complete_first_move(map: Node, state: Variant) -> void:
	state.board.entities.clear()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	state.hunt["deployment_progress"] = 0
	var target: Array = []
	for candidate in state.board.get_neighbor_coords(state.player.get("coord", []), true):
		var index: int = int(state.board.get_cell_index(candidate))
		if index < 0:
			continue
		state.board.cells[index]["revealed"] = true
		state.board.cells[index]["node_type"] = "empty"
		state.board.cells[index]["payload_id"] = ""
		state.board.cells[index]["reward_state"] = ""
		map._preview_target(candidate)
		if bool(map.current_preview.get("valid", false)):
			target = candidate.duplicate()
			break
	assert(not target.is_empty(), "默认地图起点必须存在可进入的相邻节点")
	var start_coord: Array = state.player.get("coord", []).duplicate()
	var tick_before := int(state.world_tick)
	map._preview_target(target)
	assert(
		"步骤 2/2" in map.objective_step.text,
		"选中合法节点后必须提示第二步确认，实际：%s / %s / %s" % [
			map.objective_step.text,
			map.objective_title.text,
			str(map.current_preview),
		]
	)
	map._enter_dossier_target()
	await _wait_frames(3)
	assert(state.player.get("coord", []) == target and state.player.get("coord", []) != start_coord, "确认进入必须真实移动玩家")
	assert(int(state.world_tick) == tick_before + 1, "一次地图移动只能推进一个Tick")
	assert(not map._is_first_move_guided(), "完整流程首次移动后必须解除基础移动教学")
	assert(map.movement_buttons[0].visible, "完整流程首次移动后必须保留基础步行")
	assert(map.movement_buttons[1].visible, "完整流程首步后必须只开放已携带的直线推进")
	assert(not map.movement_buttons[2].visible and not map.movement_buttons[3].visible, "完整流程不得显示尚未获得道具的相位与传送")
	assert(
		map._action_feedback_sequence_active
			and not map.dossier_enter_button.disabled
			and map.dossier_enter_button.text.contains("快速结算"),
		"首次移动表现回放期间必须允许玩家主动快速结算"
	)
	var tick_after_action := int(state.world_tick)
	map.dossier_enter_button.pressed.emit()
	await _wait_frames(2)
	assert(not map._action_feedback_sequence_active, "快速结算必须结束首次移动表现回放")
	assert(
		int(state.world_tick) == tick_after_action and state.player.get("coord", []) == target,
		"首次移动快速结算不得重复推进Tick或自动赶路"
	)
	assert(map.current_preview.is_empty(), "地图结算后不得替玩家自动预览下一段路线")
	assert(not map.dossier_known, "地图结算后必须等待玩家重新选择节点")
	assert(map.dossier_enter_button.disabled, "重新选择节点前不得允许连续确认自动赶路")
	await get_tree().create_timer(1.7).timeout
	assert(map.objective_step.text == "步骤 1/2", "结算回执结束后必须回到明确选点步骤")


func _verify_safe_stop_and_resume(map: Node, state: Variant) -> Node:
	var tick_before := int(state.world_tick)
	var coord_before: Array = state.player.get("coord", []).duplicate()
	assert(
		map.back_button.text.contains("保存")
			and map.back_button.tooltip_text.contains("不算撤离"),
		"地图离开入口必须明确这是一处安全停点"
	)
	map._return_to_world_select()
	var world = await _wait_for_scene("WorldSelectScreen")
	var continue_button := world.find_child("PrimaryAction", true, false) as Button
	assert(
		continue_button != null and continue_button.text.contains("继续当前远征"),
		"返回中枢后必须直接提供继续当前远征主操作"
	)
	continue_button.pressed.emit()
	var resumed_map = await _wait_for_scene("ExtractionMapScreen")
	assert(
		int(GameState.extraction_run_state.world_tick) == tick_before
			and GameState.extraction_run_state.player.get("coord", []) == coord_before,
		"从中枢继续远征必须恢复原 Tick 与原地图位置"
	)
	return resumed_map


func _start_controlled_battle(state: Variant, entity_id: String) -> void:
	state.encounter.clear()
	state.board.entities.clear()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	var coord: Array = state.player.get("coord", []).duplicate()
	var entity := {
		"id": entity_id,
		"enemy_id": "mx_cache_hound",
		"coord": coord,
		"behavior": "chase",
		"state": "idle",
		"map_on_contact": "active_engage",
		"carried_loot": {},
	}
	state.board.entities.append(entity)
	var cell_index: int = int(state.board.get_cell_index(coord))
	if cell_index >= 0:
		state.board.cells[cell_index]["occupied_entity_id"] = entity_id
	var context: Dictionary = EncounterBridgeScript.begin_encounter(
		state,
		entity_id,
		"active_engage",
		"journey_regression"
	)
	assert(not context.is_empty(), "地图敌人必须生成有效接战上下文")
	assert(GameState.begin_extraction_encounter(context), "有效接战必须进入真实战斗场景")


func _assert_battle_guidance(battle: Node) -> void:
	var decision := battle.get_node("DecisionRibbon/VBox/StateLabel") as Label
	var steps := battle.get_node("DecisionRibbon/VBox/TurnSteps") as HBoxContainer
	var focus_owner := battle.get_viewport().gui_get_focus_owner() as Control
	assert(focus_owner != null and battle.hand_container.is_ancestor_of(focus_owner), "战斗首帧必须把焦点放在可操作手牌上")
	var focus_index := int(focus_owner.get("card_index"))
	var expected_drag_target := (
		"拖向敌人" if battle._card_targets_enemy(focus_index) else "拖向我方"
	)
	assert(
		"单击 / 确认" in decision.text
		and expected_drag_target in decision.text
		and "本回合目标" in decision.text
		and steps.visible,
		"战斗首帧必须同时告诉玩家三步顺序、输入方式与选择原因"
	)
	assert(focus_index == battle._preferred_card_focus_index(), "战斗首帧必须聚焦推荐且可支付的手牌")
	assert(not battle._enemy_intent_value.text.is_empty(), "战斗必须显示敌方行动名称")
	assert(not battle._enemy_intent_detail.text.is_empty(), "战斗必须显示敌方行动结果")
	assert(not battle._enemy_intent_hint.text.is_empty(), "战斗必须显示风险或应对建议")


func _claim_battle_card_reward(map: Node, state: Variant) -> void:
	await _wait_frames(3)
	if not map.interaction_panel.visible:
		map._open_current_node()
		await _wait_frames(2)
	var reward_index := -1
	for index in map.interaction_actions.size():
		var action: Dictionary = map.interaction_actions[index]
		if str(action.get("kind", "")) == "reward_choice" and str(action.get("reward_kind", "")) == "card":
			reward_index = index
			break
	assert(reward_index >= 0, "首场战斗必须给出可加入构筑的卡牌奖励")
	var reward_content_id := str(map.interaction_actions[reward_index].get("content_id", ""))
	var reward_card: Resource = Config.cards.get(reward_content_id) as Resource
	if state.gameplay_version == 2 and reward_card != null:
		reward_card = load("res://src/logic/extraction/core_v2.gd").card(reward_card)
	var reward_name := str(reward_card.name) if reward_card != null else reward_content_id
	var deck_size_before: int = int(state.inventory.get("deck", []).size())
	map._select_interaction(reward_index)
	await _wait_frames(2)
	assert(state.inventory.get("deck", []).size() == deck_size_before + 1, "选择卡牌奖励必须立即强化本局牌组")
	assert(state.inventory.get("pending_reward_choices", {}).is_empty(), "奖励选择后必须解除地图行动锁")
	assert(map.objective_step.text == "战利回执", "奖励返回地图后必须保留可读的结算回执")
	assert("卡牌已入列" in map.objective_title.text, "卡牌奖励回执必须明确已经加入本局牌库")
	assert(
		"本局牌库 %d 张" % int(state.inventory.get("deck", []).size()) in map.objective_detail.text,
		"奖励回执必须给出变化后的牌库数量"
	)
	assert("下一步" in map.objective_detail.text, "奖励回执必须继续说明地图下一步")
	assert(reward_name in map.objective_title.text, "奖励回执必须保留玩家刚选择的奖励名称")
	assert(map.get_viewport().gui_get_focus_owner() == map.board_view, "奖励覆盖层关闭后必须把键盘焦点交还地图")


func _complete_stable_extraction(map: Node, state: Variant) -> void:
	if map.tutorial_panel.visible:
		map._close_tutorial()
	state.world_tick = 8
	state.hunt["global"] = 0
	state.hunt["deployment_progress"] = 0
	state.board.entities.clear()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	ExtractionSystemScript.refresh_sites(state)
	var site: Dictionary = {}
	for raw_site in state.extraction.get("sites", []):
		if str(raw_site.get("reveal_rule", "")) == "tick" and str(raw_site.get("status", "")) == "revealed":
			site = (raw_site as Dictionary).duplicate(true)
			break
	assert(not site.is_empty(), "标准远征必须在Tick 8揭示稳定撤离点")
	state.player["coord"] = (site.get("coord", []) as Array).duplicate()
	var site_index: int = int(state.board.get_cell_index(state.player.get("coord", [])))
	assert(site_index >= 0, "稳定撤离点必须位于有效地图节点")
	state.board.cells[site_index]["revealed"] = true
	state.board.cells[site_index]["visited"] = true
	map._refresh_all()
	await _wait_frames(2)
	assert(map.tutorial_panel.visible, "撤离点首次揭示时必须解释启动、等待与确认流程")
	map._close_tutorial()
	await _wait_frames(2)
	await _select_extraction_action(map, "start")
	assert(str(state.extraction.get("status", "")) in ["charging", "contested"], "启动稳定撤离后必须进入倒计时")
	await _select_extraction_action(map, "wait")
	assert(str(state.extraction.get("status", "")) == "awaiting_confirmation", "倒计时结束后必须等待玩家最终确认")
	await _select_extraction_action(map, "confirm")


func _select_extraction_action(map: Node, action_id: String) -> void:
	while map._action_feedback_sequence_active:
		await get_tree().process_frame
	if not map.interaction_panel.visible:
		map._open_current_node()
		await _wait_frames(2)
	assert(map.interaction_panel.visible, "撤离节点必须打开明确行动面板")
	var action_index := -1
	for index in map.interaction_actions.size():
		var action: Dictionary = map.interaction_actions[index]
		if str(action.get("kind", "")) == "extraction" and str(action.get("action", "")) == action_id:
			action_index = index
			break
	assert(action_index >= 0, "撤离流程缺少行动：%s" % action_id)
	map._select_interaction(action_index)
	await _wait_frames(2)


func _wait_frames(count: int) -> void:
	for _index in maxi(1, count):
		await get_tree().process_frame


func _wait_for_scene(scene_name: String) -> Node:
	var deadline := Time.get_ticks_msec() + SCENE_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var current := get_tree().current_scene
		if current != null and current.name == scene_name:
			# 本运行器保留旧版完整远征；新版闭环由core_v2_runner独立验证。
			if scene_name == "ExtractionPrepScreen": current.gameplay_version = 1
			return current
	assert(false, "等待场景超时：%s" % scene_name)
	_restore_runtime_flags()
	get_tree().quit(1)
	await get_tree().process_frame
	return null
