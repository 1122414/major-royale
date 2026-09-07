extends Node
## 阶段7截图运行器：同一入口捕获整备、地图、战斗和结算四个关键界面。

const ExtractionRunStateScript := preload("res://src/logic/extraction/extraction_run_state.gd")
const ExtractionMetaProfileScript := preload("res://src/logic/extraction/meta_profile.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const ExtractionCargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const VISUAL_RUN_TIMEOUT_SECONDS := 15.0

var screen_id := "map"
var output_path := ""
var interaction_state := ""
var _run_completed := false
var _run_failed := false


func _ready() -> void:
	_start_visual_run_watchdog()
	Achievements.save_enabled = false
	MetaProgression.save_enabled = false
	GameState.run_save_enabled = false
	GameState.extraction_save_enabled = false
	_parse_args()
	var screen := _build_screen(screen_id)
	_visual_assert(screen != null, "未知视觉回归界面: %s" % screen_id)
	add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	await _apply_interaction_state(screen)
	_validate_layout(screen)
	if _run_failed:
		await _finish_failed_visual_run(screen, "assertion")
		return
	var image: Image = null
	for _attempt in 4:
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
		if _capture_has_content(image):
			break
		await get_tree().create_timer(0.12, true).timeout
	if not _capture_has_content(image):
		_run_completed = true
		push_error("视觉回归截图没有有效内容，重试4次后仍疑似黑屏或单色帧")
		print("VISUAL_EXTRACTION_FAILED %s" % screen_id)
		AudioManager.prepare_shutdown()
		screen.queue_free()
		await get_tree().process_frame
		get_tree().quit(1)
		return
	if output_path.is_empty():
		output_path = "user://visual-regression/%s.png" % screen_id
	var absolute_path := (
		ProjectSettings.globalize_path(output_path)
		if output_path.begins_with("user://") or output_path.begins_with("res://")
		else output_path
	)
	DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	_visual_assert(image.save_png(absolute_path) == OK, "无法保存视觉回归截图: %s" % absolute_path)
	if _run_failed:
		await _finish_failed_visual_run(screen, "save")
		return
	_run_completed = true
	print("VISUAL_EXTRACTION_OK %s %dx%d %s" % [
		screen_id,
		image.get_width(),
		image.get_height(),
		absolute_path,
	])
	AudioManager.prepare_shutdown()
	screen.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(0.5, true).timeout
	get_tree().quit(0)


func _visual_assert(condition: bool, message: String) -> void:
	if condition:
		return
	_run_failed = true
	assert(condition, message)


func _finish_failed_visual_run(screen: Node, failure_kind: String) -> void:
	_run_completed = true
	print("VISUAL_EXTRACTION_FAILED %s %s %s" % [
		screen_id,
		interaction_state,
		failure_kind,
	])
	AudioManager.prepare_shutdown()
	screen.queue_free()
	await get_tree().process_frame
	get_tree().quit(1)


func _start_visual_run_watchdog() -> void:
	await get_tree().create_timer(
		VISUAL_RUN_TIMEOUT_SECONDS,
		true,
		false,
		true
	).timeout
	if _run_completed or not is_inside_tree():
		return
	push_error("视觉回归超过 %.0f 秒，可能存在渲染进程竞争或主循环挂起" % VISUAL_RUN_TIMEOUT_SECONDS)
	print("VISUAL_EXTRACTION_TIMEOUT %s %s" % [screen_id, interaction_state])
	AudioManager.prepare_shutdown()
	get_tree().quit(2)


func _capture_has_content(capture: Image) -> bool:
	if capture == null or capture.is_empty():
		return false
	var horizontal_step := maxi(1, capture.get_width() / 32)
	var vertical_step := maxi(1, capture.get_height() / 18)
	var minimum_luminance := 1.0
	var maximum_luminance := 0.0
	var sampled := 0
	var visible_samples := 0
	for y in range(vertical_step / 2, capture.get_height(), vertical_step):
		for x in range(horizontal_step / 2, capture.get_width(), horizontal_step):
			var pixel := capture.get_pixel(x, y)
			var luminance := pixel.r * 0.2126 + pixel.g * 0.7152 + pixel.b * 0.0722
			minimum_luminance = minf(minimum_luminance, luminance)
			maximum_luminance = maxf(maximum_luminance, luminance)
			sampled += 1
			if pixel.a >= 0.8 and luminance >= 0.045:
				visible_samples += 1
	return (
		maximum_luminance - minimum_luminance >= 0.12
		and visible_samples >= maxi(8, sampled / 20)
	)


func _parse_args() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--screen="):
			screen_id = argument.trim_prefix("--screen=")
		elif argument.begins_with("--output="):
			output_path = argument.trim_prefix("--output=")
		elif argument.begins_with("--state="):
			interaction_state = argument.trim_prefix("--state=")


func _apply_interaction_state(screen: Node) -> void:
	if interaction_state == "assertion_probe":
		_visual_assert(false, "视觉回归失败出口探针")
		return
	elif interaction_state.begins_with("skill_") and screen_id == "battle":
		var protocol_state: Dictionary = GameState.extraction_run_state.protocol
		match interaction_state:
			"skill_pity_locked":
				protocol_state["pity"] = 1
			"skill_pity_ready":
				protocol_state["pity"] = 2
			"skill_record_armed":
				protocol_state["record_armed"] = true
			"skill_record_ready":
				protocol_state["script_payload"] = {
					"kind": "damage",
					"value": 8,
					"status_id": "",
					"stacks": 0,
					"target": "enemy",
					"label": "弹幕",
				}
			"skill_trending_ready", "skill_trending_used":
				protocol_state["heat"] = 5
		screen._update_ui()
		await get_tree().process_frame
		var skill_text: String = str(screen.skill_button.text)
		match interaction_state:
			"skill_pity_locked":
				_visual_assert(screen.skill_button.disabled, "保底不足时概率校准必须真实禁用")
				_visual_assert("概率校准" in skill_text and "保底 1/6" in skill_text and "消耗 2" in skill_text and "差 1" in skill_text, "概率校准按钮必须常驻显示当前保底、消耗与缺口")
				_visual_assert("还差 1 保底" in screen.skill_button.tooltip_text, "概率校准提示必须解释具体资源缺口")
			"skill_pity_ready":
				_visual_assert(not screen.skill_button.disabled, "2点保底时概率校准按钮必须可用")
				_visual_assert("可用" in skill_text and "保底 2/6" in skill_text, "概率校准可用态必须显示就绪与当前资源")
			"skill_record_armed":
				_visual_assert(screen.skill_button.disabled, "仅武装录制时脚本仍不得执行")
				_visual_assert("录制中" in skill_text and "再打出 1 张牌" in skill_text, "录制中按钮必须直接说明下一步")
			"skill_record_ready":
				_visual_assert(not screen.skill_button.disabled, "脚本槽非空时执行脚本按钮必须可用")
				_visual_assert("执行脚本" in skill_text and "弹幕" in skill_text and "60%" in skill_text, "执行脚本按钮必须显示已录制内容与复演强度")
			"skill_trending_ready":
				_visual_assert(not screen.skill_button.disabled, "5点热度时话题引爆按钮必须可用")
				_visual_assert("话题引爆" in skill_text and "热度 5/10" in skill_text and "消耗 5" in skill_text, "话题引爆按钮必须显示当前热度与消耗")
				screen.skill_button.grab_focus()
				screen._on_skill_hover()
				await get_tree().process_frame
				_visual_assert(
					"话题引爆" in screen.decision_state_label.text
					and "18 伤害" in screen.decision_state_label.text
					and "6 格挡" in screen.decision_state_label.text
					and "本回合目标" in screen.decision_state_label.text,
					"聚焦就绪技能时必须同时说明真实效果与当前回合目标"
				)
			"skill_trending_used":
				var enemy_hp_before := int(screen._battle.enemy.hp)
				var enemy_shield_before := int(screen._battle.enemy.shield)
				var shield_before := int(screen._battle.player.shield)
				screen.skill_button.grab_focus()
				screen._on_skill()
				await get_tree().process_frame
				_visual_assert(screen.skill_button.disabled and "已使用" in screen.skill_button.text, "主动技能结算后按钮必须切换为本战已使用")
				_visual_assert(
					enemy_hp_before + enemy_shield_before
					- int(screen._battle.enemy.hp)
					- int(screen._battle.enemy.shield) == 18,
					"话题引爆按钮必须执行真实18点伤害并正确经过护盾"
				)
				_visual_assert(int(screen._battle.player.shield) == shield_before + 6, "话题引爆按钮必须执行真实6点格挡")
				_visual_assert("已生效" in screen.decision_state_label.text, "主动技能结算后中央行动条必须给出即时回执")
	elif interaction_state == "target" and screen_id == "battle":
		var hand := screen.get_node_or_null("HandContainer") as Control
		if hand != null and hand.get_child_count() > 0:
			var attack_card: Control = null
			for card_view in hand.get_children():
				var card_index := int(card_view.get("card_index"))
				if str(screen._battle.player.hand[card_index].type) == "attack":
					attack_card = card_view as Control
					break
			_visual_assert(attack_card != null, "战斗视觉回归必须存在可预演的攻击牌")
			screen._on_card_hover(attack_card)
			await get_tree().process_frame
			var state_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
			_visual_assert(
				state_label != null
					and "预演" in state_label.text
					and "能量" in state_label.text
					and "敌盾" in state_label.text
					and "单击 / 确认" in state_label.text
					and "拖向敌人" in state_label.text
					and "本回合目标" in state_label.text,
				"卡牌悬停必须同时说明立即结果、鼠标/确认操作与回合目标"
			)
			_visual_assert(
				screen.end_turn_button.theme_type_variation == &"Button",
				"仍有卡牌可打时，结束回合不得与推荐卡牌同时使用金色主操作"
			)
	elif interaction_state == "drag" and screen_id == "battle":
		var hand := screen.get_node_or_null("HandContainer") as Control
		if hand != null and hand.get_child_count() > 0:
			var card := hand.get_child(0) as Control
			var pointer := Vector2(650.0, 410.0)
			card.global_position = pointer - card.size * 0.5
			screen._on_card_drag_started(0, pointer, card)
			screen._on_card_drag_moved(0, pointer, card)
			await get_tree().process_frame
			var curve_layer := screen.get_node_or_null("CardTargetCurveLayer") as Control
			var target_line: Line2D = null
			if curve_layer != null:
				target_line = curve_layer.get_node_or_null("CardTargetLine") as Line2D
			_visual_assert(curve_layer != null and curve_layer.clip_contents, "卡牌瞄准曲线必须限制在战斗舞台内")
			_visual_assert(target_line != null and target_line.points.size() >= 20, "拖动卡牌时必须显示平滑曲线")
			var state_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
			var target_global: Vector2 = target_line.get_global_transform() * target_line.points[-1]
			var player_center: Vector2 = screen.battle_stage.player_figure.get_global_rect().get_center()
			var enemy_center: Vector2 = screen.battle_stage.enemy_figure.get_global_rect().get_center()
			_visual_assert(
				target_global.distance_to(player_center) < target_global.distance_to(enemy_center),
				"防守牌拖拽线必须指向我方角色，不能误导为给敌人施加护盾"
			)
			_visual_assert(
				state_label != null and "拖向我方" in state_label.text,
				"防守牌拖拽预演必须明确作用于我方"
			)
	elif interaction_state == "resolution" and screen_id == "battle":
		for initial_card in screen.hand_container.get_children():
			_visual_assert(
				initial_card.has_started_entrance_animation(),
				"战斗初始抽牌必须保留可见入场反馈"
			)
		var attack_index := 0
		for index in screen._battle.player.hand.size():
			if str(screen._battle.player.hand[index].type) == "attack":
				attack_index = index
				break
		screen._on_card_clicked(attack_index)
		await get_tree().create_timer(0.06).timeout
		for remaining_card in screen.hand_container.get_children():
			_visual_assert(
				not remaining_card.has_started_entrance_animation(),
				"出牌刷新后，剩余手牌不得重复播放抽牌入场动画"
			)
		_visual_assert(
			int(screen._impact_display_snapshot.get("enemy_shield", -1)) == 8,
			"接触帧前必须保留敌方旧护盾显示，不能提前泄露结算结果"
		)
		_visual_assert(int(screen._battle.enemy.shield) == 0, "攻击逻辑必须已完成，显示延迟不得反向阻塞规则结算")
		await get_tree().create_timer(0.1).timeout
		_visual_assert(screen._impact_display_snapshot.is_empty(), "接触帧后必须立即释放生命、护盾与意图显示快照")
		var resolved_context := screen.get_node_or_null("EncounterContext") as PanelContainer
		_visual_assert(
			resolved_context != null and not resolved_context.visible,
			"玩家打出首张牌后，首次接战规则条必须自动收起"
		)
		var resolution_label := screen.get_node_or_null(
			"DecisionRibbon/VBox/StateLabel"
		) as Label
		_visual_assert(
			resolution_label != null and "已打出" in resolution_label.text,
			"命中反馈期间不得被下一张手牌的焦点文案覆盖"
		)
		var focus_owner := screen.get_viewport().gui_get_focus_owner() as Control
		_visual_assert(focus_owner != null and screen.hand_container.is_ancestor_of(focus_owner), "打出卡牌并重建手牌后必须恢复键盘焦点")
	elif interaction_state == "feedback_safe" and screen_id == "battle":
		var attack_index := 0
		for index in screen._battle.player.hand.size():
			if str(screen._battle.player.hand[index].type) == "attack":
				attack_index = index
				break
		screen._on_card_clicked(attack_index)
		await get_tree().create_timer(0.17).timeout
		await get_tree().process_frame
		var feedback_label: Label = null
		for child in screen.battle_stage.get_children():
			if child is Label:
				feedback_label = child as Label
				break
		_visual_assert(feedback_label != null and not feedback_label.text.is_empty(), "攻击接触帧必须显示可读的敌方结算数字")
		var intent_safe_rect: Rect2 = screen._enemy_intent_badge.get_global_rect().grow(8.0)
		var decision_safe_rect: Rect2 = screen.decision_ribbon.get_global_rect().grow(8.0)
		_visual_assert(
			not feedback_label.get_global_rect().intersects(intent_safe_rect)
			and not feedback_label.get_global_rect().intersects(decision_safe_rect),
			"敌方结算数字出现时不得压住敌方意图卡或中央决策栏"
		)
		await get_tree().create_timer(0.5).timeout
		_visual_assert(
			is_instance_valid(feedback_label)
			and not feedback_label.get_global_rect().intersects(intent_safe_rect)
			and not feedback_label.get_global_rect().intersects(decision_safe_rect),
			"敌方结算数字整个上浮轨迹都必须避开常驻战斗信息"
		)
	elif interaction_state == "feedback_stack" and screen_id == "battle":
		var compound_hand: Array[Resource] = [Config.cards["satire"] as Resource]
		screen._battle.player.hand = compound_hand
		screen._battle.energy = 3
		screen._battle.enemy.shield = 0
		screen._battle.enemy.statuses.clear()
		screen._update_ui()
		await get_tree().process_frame
		screen._on_card_clicked(0)
		await get_tree().create_timer(0.17).timeout
		await get_tree().process_frame
		var feedback_labels: Array[Label] = []
		for child in screen.battle_stage.get_children():
			if child is Label:
				feedback_labels.append(child as Label)
		_visual_assert(feedback_labels.size() >= 2, "复合攻击必须同时显示数值与状态两条结算反馈")
		var intent_safe_rect: Rect2 = screen._enemy_intent_badge.get_global_rect().grow(8.0)
		var decision_safe_rect: Rect2 = screen.decision_ribbon.get_global_rect().grow(8.0)
		for feedback_label in feedback_labels:
			_visual_assert(
				not feedback_label.get_global_rect().intersects(intent_safe_rect)
				and not feedback_label.get_global_rect().intersects(decision_safe_rect),
				"复合攻击的每条浮动反馈都必须避开常驻战斗信息"
			)
		for first_index in feedback_labels.size():
			for second_index in range(first_index + 1, feedback_labels.size()):
				_visual_assert(
					not feedback_labels[first_index].get_global_rect().grow(4.0).intersects(
						feedback_labels[second_index].get_global_rect().grow(4.0)
					),
					"同一目标的数值与状态浮字之间必须保留至少8px间距"
				)
		await get_tree().create_timer(0.5).timeout
		for first_index in feedback_labels.size():
			for second_index in range(first_index + 1, feedback_labels.size()):
				_visual_assert(
					is_instance_valid(feedback_labels[first_index])
					and is_instance_valid(feedback_labels[second_index])
					and not feedback_labels[first_index].get_global_rect().grow(4.0).intersects(
						feedback_labels[second_index].get_global_rect().grow(4.0)
					),
					"并发战斗反馈整个上浮轨迹都不得互相覆盖"
				)
	elif interaction_state == "feedback_burst" and screen_id == "battle":
		var burst_messages := [
			"-12 · 破盾 -8",
			"压力 +1",
			"脆弱 +1",
			"灼热 +2",
			"恢复 +3",
			"洞察 +1",
			"连击 +1",
		]
		var burst_colors := [
			Color("#ff6b6b"),
			Color("#d8a4ff"),
			Color("#ffc266"),
			Color("#ff8d66"),
			Color("#71e0c2"),
			Color("#67d8ff"),
			Color("#f4d06f"),
		]
		for message_index in burst_messages.size():
			screen.battle_stage.show_feedback(
				burst_messages[message_index],
				true,
				burst_colors[message_index]
			)
		await get_tree().process_frame
		var burst_labels: Array[Label] = []
		var burst_summary: Label = null
		for child in screen.battle_stage.get_children():
			if (
				child is Label
				and child.has_meta("battle_feedback_enemy")
				and bool(child.get_meta("battle_feedback_enemy"))
			):
				var burst_label := child as Label
				burst_labels.append(burst_label)
				if bool(burst_label.get_meta("battle_feedback_summary", false)):
					burst_summary = burst_label
		_visual_assert(burst_labels.size() <= 6, "7条突发结算不得继续生成第7个浮字")
		_visual_assert(
			burst_summary != null and "更多结算 ×2" in burst_summary.text,
			"第6条起的突发结算必须汇总为可读计数"
		)
		var burst_vitals_safe_rect: Rect2 = screen._enemy_vitals_row.get_global_rect().grow(8.0)
		var burst_intent_safe_rect: Rect2 = screen._enemy_intent_badge.get_global_rect().grow(8.0)
		var burst_decision_safe_rect: Rect2 = screen.decision_ribbon.get_global_rect().grow(8.0)
		for burst_label in burst_labels:
			_visual_assert(
				not burst_label.get_global_rect().intersects(burst_vitals_safe_rect)
				and not burst_label.get_global_rect().intersects(burst_intent_safe_rect)
				and not burst_label.get_global_rect().intersects(burst_decision_safe_rect),
				"突发战斗反馈不得覆盖生命条、意图卡或中央行动说明"
			)
		for first_index in burst_labels.size():
			for second_index in range(first_index + 1, burst_labels.size()):
				_visual_assert(
					not burst_labels[first_index].get_global_rect().grow(4.0).intersects(
						burst_labels[second_index].get_global_rect().grow(4.0)
					),
					"突发反馈双栏内任意两条文字之间必须保留至少8px间距"
				)
		await get_tree().create_timer(0.5).timeout
		for burst_label in burst_labels:
			_visual_assert(
				is_instance_valid(burst_label)
				and not burst_label.get_global_rect().intersects(burst_vitals_safe_rect),
				"突发反馈整个上浮轨迹都不得进入敌方生命条"
			)
	elif interaction_state == "post_resolution" and screen_id == "battle":
		var attack_index := 0
		for index in screen._battle.player.hand.size():
			if str(screen._battle.player.hand[index].type) == "attack":
				attack_index = index
				break
		screen._on_card_clicked(attack_index)
		await get_tree().create_timer(0.72).timeout
		await get_tree().process_frame
		var focus_owner := screen.get_viewport().gui_get_focus_owner() as Control
		var state_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
		_visual_assert(
			focus_owner != null and screen.hand_container.is_ancestor_of(focus_owner),
			"结算后仍有可打牌时必须把焦点恢复到下一张牌"
		)
		var focus_index := int(focus_owner.get("card_index"))
		var focused_card: Resource = screen._battle.player.hand[focus_index]
		var expected_drag_target := (
			"拖向敌人" if screen._card_targets_enemy(focus_index) else "拖向我方"
		)
		_visual_assert(
			screen._decision_mode == "targeting"
			and state_label != null
			and "预演【%s】" % str(focused_card.name) in state_label.text
			and "能量" in state_label.text
			and expected_drag_target in state_label.text,
			"命中反馈结束后必须直接预演已聚焦的下一张牌"
		)
	elif interaction_state == "post_resolution_end" and screen_id == "battle":
		screen._battle.energy = 1
		screen._update_ui()
		await get_tree().process_frame
		var attack_index := 0
		for index in screen._battle.player.hand.size():
			if str(screen._battle.player.hand[index].type) == "attack":
				attack_index = index
				break
		screen._on_card_clicked(attack_index)
		await get_tree().create_timer(0.72).timeout
		await get_tree().process_frame
		var focus_owner := screen.get_viewport().gui_get_focus_owner() as Control
		var state_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
		_visual_assert(screen._preferred_card_focus_index() == -1, "没有可打牌时不得继续推荐灰色手牌")
		_visual_assert(
			focus_owner == screen.end_turn_button
			and screen._decision_mode == "end_ready"
			and state_label != null
			and "结束回合" in state_label.text
			and screen.end_turn_button.theme_type_variation == &"PrimaryButton",
			"能量耗尽后必须把焦点和唯一主操作移交结束回合"
		)
	elif interaction_state == "turn_draw" and screen_id == "battle":
		var previous_turn := int(screen._battle.turn_count)
		screen._battle.end_player_turn()
		await get_tree().process_frame
		await get_tree().process_frame
		_visual_assert(
			int(screen._battle.turn_count) == previous_turn + 1,
			"连续动作回归必须真实完成一次敌方行动并进入新回合"
		)
		_visual_assert(
			screen.hand_container.get_child_count() > 0,
			"新玩家回合必须抽取可操作手牌"
		)
		for drawn_card in screen.hand_container.get_children():
			_visual_assert(
				drawn_card.has_started_entrance_animation(),
				"新回合抽取的整手牌必须重新播放入场反馈"
			)
	elif interaction_state == "attack_intent" and screen_id == "battle":
		screen._battle.set_enemy_intent({
			"id": "attack",
			"value": 12,
			"description": "校准光束将造成12点伤害。",
		})
		screen._update_ui()
		await get_tree().process_frame
		await get_tree().process_frame
		var preview: Dictionary = screen._battle.get_enemy_intent_preview()
		var expected_loss := int(preview.get("hp_loss", -1))
		var state_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
		_visual_assert(expected_loss >= 0, "攻击意图必须生成可用的生命损失预览")
		_visual_assert(
			str(preview.get("incoming_damage", -1)) in screen._enemy_intent_value.text,
			"攻击意图标题必须显示含难度与状态修正后的实际伤害"
		)
		_visual_assert(
			"◆%d" % int(preview.get("shield_absorbed", -1))
				in screen._enemy_intent_detail.text,
			"攻击意图提示必须显示当前护盾抵消值"
		)
		_visual_assert(
			"♥-%d" % expected_loss in screen._enemy_intent_detail.text,
			"攻击意图提示必须显示与规则一致的预计生命损失"
		)
		_visual_assert(
			str(expected_loss) in screen.end_turn_button.text,
			"结束回合按钮必须显示与规则一致的预计生命损失"
		)
		_visual_assert(
			state_label != null
			and "本回合目标" in state_label.text
			and ("防御牌可减伤" in state_label.text or expected_loss == 0),
			"攻击意图下的中央目标条必须解释防御价值"
		)
		_visual_assert(
			is_equal_approx(float(preview.get("unanswered_multiplier", 0.0)), 1.0),
			"模因远征攻击意图预览不得重新引入旧五倍惩罚"
		)
		_visual_assert(not screen.defense_window.visible, "模因远征攻击意图不得显示旧答辩窗口")
		var original_shield := int(screen._battle.player.shield)
		screen._battle.player.gain_shield(5)
		screen._update_ui()
		await get_tree().process_frame
		var defended_preview: Dictionary = screen._battle.get_enemy_intent_preview()
		var defended_loss := int(defended_preview.get("hp_loss", -1))
		_visual_assert(defended_loss < expected_loss, "增加护盾后预计生命损失必须立即下降")
		_visual_assert(
			"♥-%d" % defended_loss in screen._enemy_intent_detail.text
			and str(defended_loss) in screen.end_turn_button.text,
			"防御变化后意图卡与结束回合按钮必须同步最终生命损失"
		)
		screen._battle.player.shield = original_shield
		screen._update_ui()
		await get_tree().process_frame
	elif interaction_state == "end_ready" and screen_id == "battle":
		var original_energy := int(screen._battle.energy)
		screen._battle.energy = 0
		screen._set_decision_state("idle")
		_visual_assert(
			screen.end_turn_button.theme_type_variation == &"PrimaryButton",
			"没有可打牌时，结束回合必须自动升为金色主操作"
		)
		screen._battle.energy = original_energy
		screen._set_decision_state("idle")
		screen._on_end_turn_hover()
		await get_tree().process_frame
		var state_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
		var end_step := screen.get_node_or_null(
			"DecisionRibbon/VBox/TurnSteps/EndStep"
		) as Label
		_visual_assert(
			state_label != null
			and "结束回合" in state_label.text
			and "单击 / 确认" in state_label.text,
			"聚焦结束回合时必须说明确认方式与后果"
		)
		_visual_assert(end_step != null and "03" in end_step.text, "结束回合必须保持为第三步")
		_visual_assert(
			screen.end_turn_button.theme_type_variation == &"PrimaryButton",
			"玩家主动聚焦结束回合后，按钮必须升为金色主操作"
		)
	elif interaction_state == "resume" and screen_id == "world":
		var world_card: Node = (
			screen._primary_entries.get_child(0)
			if screen._primary_entries != null
				and screen._primary_entries.get_child_count() > 0
			else null
		)
		var checkpoint_notice := (
			world_card.find_child("CheckpointNotice", true, false) as Label
			if world_card != null
			else null
		)
		var continue_button := (
			world_card.find_child("PrimaryAction", true, false) as Button
			if world_card != null
			else null
		)
		_visual_assert(world_card != null, "中枢必须保留模因远征主卡")
		_visual_assert(
			checkpoint_notice != null
				and checkpoint_notice.visible
				and "Tick 03" in checkpoint_notice.text
				and "继续" in checkpoint_notice.text,
			"中枢必须把当前检查点状态和继续语义直接显示在主卡上"
		)
		_visual_assert(
			continue_button != null
				and continue_button.text.contains("继续当前远征")
				and continue_button.tooltip_text.contains("原位置"),
			"存在检查点时，中枢唯一主操作必须直接继续当前远征"
		)
	elif interaction_state == "archive" and screen_id == "world":
		screen._toggle_legacy_archive()
		await get_tree().process_frame
	elif interaction_state == "zoom" and screen_id == "map":
		var board := screen.get_node_or_null("Margin/VBox/Content/LeftColumn/BoardPanel/BoardView")
		if board != null:
			var full_view_position: Vector2 = board._coord_to_position(
				GameState.extraction_run_state.player.get("coord", [])
			)
			for _zoom_step in 8:
				board.zoom_out()
			_visual_assert(
				is_equal_approx(board.get_zoom_factor(), 1.0),
				"完整路线网不得缩到节点互相覆盖的比例"
			)
			var drag_start: Vector2 = board._coord_to_position(
				GameState.extraction_run_state.player.get("coord", [])
			)
			var drag_press := InputEventMouseButton.new()
			drag_press.button_index = MOUSE_BUTTON_LEFT
			drag_press.pressed = true
			drag_press.position = drag_start
			board._gui_input(drag_press)
			var drag_motion := InputEventMouseMotion.new()
			drag_motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			drag_motion.position = drag_start + Vector2(-32, 18)
			drag_motion.relative = Vector2(-32, 18)
			board._gui_input(drag_motion)
			var drag_release := InputEventMouseButton.new()
			drag_release.button_index = MOUSE_BUTTON_LEFT
			drag_release.pressed = false
			drag_release.position = drag_motion.position
			board._gui_input(drag_release)
			_visual_assert(board.pan_offset != Vector2.ZERO, "100%默认视野必须支持鼠标左键拖动")
			_visual_assert(
				board._coord_to_position(
					GameState.extraction_run_state.player.get("coord", [])
				).distance_to(full_view_position) >= 8.0,
				"鼠标拖动必须产生可见地图位移"
			)
			board.zoom_in()
			board.pan_by(Vector2(-24, 12))
			_visual_assert(
				board.get_zoom_factor() > 1.0 and board.pan_offset != Vector2.ZERO,
				"放大后必须保留地图平移能力"
			)
			await get_tree().process_frame
	elif interaction_state == "feedback" and screen_id == "map":
		var board := screen.get_node_or_null("Margin/VBox/Content/LeftColumn/BoardPanel/BoardView")
		if board != null:
			var destination: Array = (
				screen.dossier_coord.duplicate()
				if screen.dossier_known
				else screen._initial_dossier_coord()
			)
			screen._preview_target(destination)
			var origin: Array = GameState.extraction_run_state.player.get("coord", []).duplicate()
			board.play_route_feedback(origin, destination, str(screen.current_preview.get("path_mode", "trace")))
			board.pulse_selection(destination)
			await get_tree().create_timer(0.08).timeout
			_visual_assert(board.is_route_feedback_active(), "地图抵达反馈必须覆盖起点到终点")
			var destination_cell: Dictionary = GameState.extraction_run_state.board.get_cell(destination)
			var destination_name: String = str(
				screen._node_name(str(destination_cell.get("node_type", "empty")))
			)
			var label_rect: Rect2 = board._node_label_rect(
				board._coord_to_position(destination), destination_name
			)
			var label_node_positions: Dictionary = board._active_node_screen_positions()
			var label_node_radii: Dictionary = board._active_node_visual_radii()
			for label_node_key in label_node_positions:
				var label_node_position: Vector2 = label_node_positions[label_node_key]
				var label_node_radius := float(label_node_radii.get(label_node_key, 24.0))
				var label_node_bounds := Rect2(
					label_node_position - Vector2.ONE * label_node_radius,
					Vector2.ONE * label_node_radius * 2.0
				)
				_visual_assert(
					not label_rect.intersects(label_node_bounds),
					"当前节点名称标签不得覆盖任何固定节点"
				)
	elif interaction_state in [
		"world_response_player",
		"world_response",
		"world_response_reduced",
		"world_response_receipt",
		"world_response_skip",
	] and screen_id == "map":
		var state: Variant = GameState.extraction_run_state
		state.inventory["tutorial"] = {
			"seen_steps": [],
			"dismissed": true,
		}
		var destination: Array = []
		for candidate in state.board.get_neighbor_coords(state.player.get("coord", []), true):
			if state.board.get_entity_at(candidate).is_empty():
				destination = candidate.duplicate()
				break
		_visual_assert(not destination.is_empty(), "世界响应视觉状态必须存在可移动邻接节点")
		var cell_index: int = state.board.get_cell_index(destination)
		state.board.cells[cell_index]["node_type"] = "empty"
		state.board.cells[cell_index]["payload_id"] = ""
		state.board.cells[cell_index]["reward_state"] = "hidden"
		var origin: Array = state.player.get("coord", []).duplicate()
		screen._preview_target(destination)
		var expected_response: Dictionary = (
			screen.current_preview.get("world_response", {}) as Dictionary
		).duplicate(true)
		_visual_assert(bool(expected_response.get("valid", false)), "世界响应视觉状态必须先得到合法预演")
		var board := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
		)
		var fixed_positions_before_action: Dictionary = (
			board._active_node_screen_positions().duplicate()
		)
		if interaction_state == "world_response_reduced":
			Settings.reduced_motion = true
		screen._select_target(destination)
		var phase_wait_seconds := 0.34
		if interaction_state == "world_response_player":
			phase_wait_seconds = 0.08
		elif interaction_state == "world_response_reduced":
			phase_wait_seconds = 0.08
		elif interaction_state == "world_response_receipt":
			phase_wait_seconds = 0.98
		await get_tree().create_timer(phase_wait_seconds).timeout
		var fixed_positions_after_action: Dictionary = board._active_node_screen_positions()
		for fixed_coord_key in fixed_positions_before_action:
			_visual_assert(
				fixed_positions_after_action.has(fixed_coord_key)
				and (fixed_positions_before_action[fixed_coord_key] as Vector2).distance_to(
					fixed_positions_after_action[fixed_coord_key] as Vector2
				) <= 0.01,
				"从玩家抵达、敌方响应到结算回执，固定地图节点不得漂移"
			)
		if interaction_state == "world_response_player":
			_visual_assert(screen.objective_step.text == "行动中", "确认后必须先播放玩家移动阶段")
			_visual_assert(screen.objective_title.text.contains("正在抵达"), "玩家移动阶段必须说明正在前往哪里")
			_visual_assert(
				board.player_visual_position().distance_to(board._coord_to_position(origin))
				< board.player_visual_position().distance_to(board._coord_to_position(destination)),
				"玩家移动阶段的真实标记必须仍靠近起点"
			)
		elif interaction_state == "world_response_receipt":
			_visual_assert(screen.objective_step.text == "刚才结算", "世界响应结束后必须显示单一结算回执")
			_visual_assert(screen.objective_title.text.contains("世界已结算"), "结算回执必须确认状态已经落地")
			_visual_assert(not board.is_world_response_feedback_active(), "回执阶段不得残留敌方移动轨迹")
			_visual_assert(
				not board.reachable_coord_keys.is_empty(),
				"结算回执出现时必须恢复下一步可选路线"
			)
		else:
			_visual_assert(screen.objective_step.text == "世界响应", "玩家抵达后必须单独播放敌方世界响应")
			_visual_assert(screen.objective_title.text.contains("红棋正在行动"), "世界响应阶段必须说明只有敌方棋子在移动")
			_visual_assert(
				board.reachable_coord_keys.is_empty() and board.movement_preview.is_empty(),
				"世界响应阶段必须暂隐下一回合橙色候选路线"
			)
			_visual_assert(
				screen.objective_detail.text.contains("固定节点不动"),
				"世界响应阶段必须明确固定地图节点不会移动"
			)
			_visual_assert(
				not screen.dossier_enter_button.disabled
					and screen.dossier_enter_button.text.contains("快速结算")
					and screen.dossier_enter_button.text.contains("不额外推进"),
				"世界响应期间必须提供不改变玩法状态的快速结算主按钮"
			)
		if (
			interaction_state in [
				"world_response",
				"world_response_reduced",
				"world_response_skip",
			]
			and int(expected_response.get("moved_count", 0)) > 0
		):
			_visual_assert(
				board.is_world_response_feedback_active()
					and board.world_response_feedback_move_count() > 0,
				"敌方发生移动时必须播放红色世界响应轨迹"
			)
		if interaction_state == "world_response_reduced":
			_visual_assert(
				is_equal_approx(float(board._world_response_progress), 1.0),
				"减少动态效果开启后必须直接显示敌方响应终点"
			)
		if interaction_state == "world_response_skip":
			var tick_after_action := int(state.world_tick)
			var player_after_action: Array = state.player.get("coord", []).duplicate()
			screen.dossier_enter_button.pressed.emit()
			await get_tree().process_frame
			_visual_assert(
				not screen._action_feedback_sequence_active
					and not board.is_world_response_feedback_active(),
				"快速结算必须立即结束玩家与红棋的表现回放"
			)
			_visual_assert(
				int(state.world_tick) == tick_after_action
					and state.player.get("coord", []) == player_after_action,
				"快速结算只能跳过表现，不能重复推进 Tick 或再次移动玩家"
			)
			_visual_assert(
				screen.objective_step.text == "刚才结算"
					and not board.reachable_coord_keys.is_empty(),
				"快速结算后必须直接显示回执并恢复下一步路线"
			)
	elif interaction_state in [
		"extraction_charging",
		"extraction_response",
		"extraction_reduced",
		"extraction_ready",
		"extraction_skip",
	] and screen_id == "map":
		var with_enemy := interaction_state in [
			"extraction_response",
			"extraction_reduced",
			"extraction_skip",
		]
		await _prepare_extraction_visual_state(screen, "charging", 1, with_enemy)
		_visual_assert(screen.interaction_panel.visible, "撤离倒计时必须打开专属行动面板")
		if interaction_state == "extraction_charging":
			_visual_assert(
				screen.interaction_title.text.contains("撤离 2/3"),
				"坚守阶段标题必须显示撤离步骤 2/3"
			)
			_visual_assert(
				screen.interaction_detail.text.contains("本次推进 1 Tick")
				and screen.interaction_detail.text.contains("倒计时 1 → 0")
				and screen.interaction_detail.text.contains("红棋"),
				"撤离等待前必须同时预告 Tick、倒计时变化与敌方响应"
			)
			_visual_assert(
				screen.interaction_panel.size.y <= 460.0,
				"重复撤离操作不得继续使用遮满地图的通用大弹窗"
			)
			var primary := screen.interaction_buttons[0] as Button
			_visual_assert(
				primary.has_focus() and not primary.focus_neighbor_right.is_empty(),
				"撤离面板必须给予主操作初始焦点并显式连接键盘邻居"
			)
			_visual_assert(
				primary.text.contains("Tick 08 → 09")
				and primary.text.contains("倒计时 1 → 0"),
				"撤离主按钮必须在确认前写明本次 Tick 与倒计时变化"
			)
			_visual_assert(
				screen.dossier_meta.text.contains("Tick +1"),
				"撤离坚守档案必须显示真实 Tick +1 成本"
			)
			var movement_before := str(screen.selected_movement_id)
			var shortcut := InputEventKey.new()
			shortcut.keycode = KEY_2
			shortcut.pressed = true
			screen._unhandled_input(shortcut)
			_visual_assert(
				str(screen.selected_movement_id) == movement_before,
				"模态撤离面板打开时，数字快捷键不得穿透修改背后地图"
			)
		else:
			var wait_index := _find_interaction_action(screen, "extraction", "wait")
			_visual_assert(wait_index >= 0, "坚守阶段必须提供推进下一 Tick 的主操作")
			if interaction_state == "extraction_reduced":
				Settings.reduced_motion = true
			screen._select_interaction(wait_index)
			await get_tree().create_timer(
				0.34 if interaction_state == "extraction_response" else (0.08 if interaction_state == "extraction_reduced" else 0.3)
			).timeout
			if interaction_state in ["extraction_response", "extraction_reduced", "extraction_skip"]:
				var board := screen.get_node_or_null(
					"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
				)
				_visual_assert(
					screen._action_feedback_sequence_active
					and screen.objective_step.text == "撤离计时",
					"撤离推进后必须进入专属计时反馈，而不是静默刷新地图"
				)
				_visual_assert(
					board.is_world_response_feedback_active(),
					"撤离 Tick 中已知红棋行动必须复用世界响应动画"
				)
				_visual_assert(
					not screen.dossier_enter_button.disabled
						and screen.dossier_enter_button.text.contains("快速结算")
						and screen.dossier_enter_button.text.contains("不额外推进"),
					"撤离世界响应期间必须允许跳过表现，并明确不会重复推进 Tick"
				)
				if interaction_state == "extraction_reduced":
					_visual_assert(
						is_equal_approx(float(board._world_response_progress), 1.0),
						"减少动态效果开启后，撤离红棋响应必须直接呈现终点"
					)
				if interaction_state == "extraction_skip":
					var tick_after_wait := int(GameState.extraction_run_state.world_tick)
					screen.dossier_enter_button.pressed.emit()
					await get_tree().process_frame
					_visual_assert(
						not screen._action_feedback_sequence_active
							and int(GameState.extraction_run_state.world_tick) == tick_after_wait,
						"撤离快速结算只能跳过表现，不能再次推进撤离 Tick"
					)
					_visual_assert(
						screen.interaction_panel.visible
							and screen.interaction_title.text.contains("撤离 3/3"),
						"撤离快速结算后必须直接打开最终确认，不得丢失流程下一步"
					)
			else:
				_visual_assert(
					screen.interaction_panel.visible
					and screen.interaction_title.text.contains("撤离 3/3"),
					"倒计时归零后必须自动打开最终确认，不得要求再次寻找入口"
				)
				_visual_assert(
					screen.interaction_buttons[0].has_focus()
					and screen.interaction_buttons[0].text.contains("不推进 Tick"),
					"最终确认必须获得键盘焦点并明确不会再推进世界"
				)
				_visual_assert(
					screen.dossier_meta.text.contains("Tick +0"),
					"撤离最终确认档案必须显示真实 Tick +0 成本"
				)
	elif interaction_state == "decision_shortlist" and screen_id == "map":
		var state: Variant = GameState.extraction_run_state
		state.inventory["tutorial"] = {"seen_steps": [], "dismissed": true}
		var destination: Array = []
		for candidate in state.board.get_neighbor_coords(state.player.get("coord", []), true):
			if state.board.get_entity_at(candidate).is_empty():
				destination = candidate.duplicate()
				break
		_visual_assert(not destination.is_empty(), "重点候选视觉状态必须存在可移动邻接节点")
		var destination_index: int = state.board.get_cell_index(destination)
		state.board.cells[destination_index]["node_type"] = "empty"
		state.board.cells[destination_index]["payload_id"] = ""
		state.board.cells[destination_index]["reward_state"] = "hidden"
		screen._preview_target(destination)
		screen._select_target(destination)
		for _wait_step in 24:
			if not bool(screen._action_feedback_sequence_active):
				break
			await get_tree().create_timer(0.05).timeout
		_visual_assert(
			not bool(screen._action_feedback_sequence_active),
			"重点候选视觉状态必须等待真实世界响应完成，不能依赖固定短延迟"
		)
		screen._cancel_objective_feedback()
		await get_tree().process_frame
		var board := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
		)
		_visual_assert(screen.reachable_route_count > screen.FOCUS_ROUTE_LIMIT, "重点候选视觉状态必须产生超过三条合法路线")
		_visual_assert(screen.focus_route_coords.size() == screen.FOCUS_ROUTE_LIMIT, "复杂选路必须只突出三个重点候选")
		_visual_assert(board.focus_reachable_coord_keys.size() == screen.FOCUS_ROUTE_LIMIT, "棋盘必须只保留三个强高亮候选")
		_visual_assert(
			board.reachable_coord_keys.size() > board.focus_reachable_coord_keys.size(),
			"其余合法路线必须保留为次级可选状态"
		)
		_visual_assert(
			screen.objective_title.text.begins_with("选择路线：")
			and "A" in screen.objective_title.text
			and "B" in screen.objective_title.text
			and "C" in screen.objective_title.text,
			"中央步骤必须把三项重点候选对应为可扫读的取舍角色"
		)
		_visual_assert(screen.objective_detail.text.contains("细橙仍可选"), "中央步骤必须说明次级节点并未被禁用")
		_visual_assert(screen.dossier_route.text.contains("条可执行"), "等待态档案必须显示合法路线总数")
		_visual_assert(screen.dossier_route_comparison.text.contains("候选A—C"), "等待态档案必须使用与地图相同的重点候选标签")
		_visual_assert(screen.route_shortlist_panel.visible, "等待态右侧必须直接显示三条重点路线比较")
		_visual_assert(screen.route_shortlist_buttons.size() == screen.FOCUS_ROUTE_LIMIT, "路线比较必须完整显示A—C三行")
		var shortlist_heading := screen.route_shortlist_heading as Label
		_visual_assert(
			shortlist_heading != null
			and shortlist_heading.text.begins_with("候选取舍：")
			and "A" in shortlist_heading.text
			and "B" in shortlist_heading.text
			and "C" in shortlist_heading.text,
			"路线比较标题必须直接概括A—C各自的决策角色"
		)
		_visual_assert(
			screen.objective_title.text.begins_with("选择路线：")
			and "A" in screen.objective_title.text
			and "B" in screen.objective_title.text
			and "C" in screen.objective_title.text,
			"地图中央第一步必须直接显示A—C的取舍差异"
		)
		for shortlist_index in screen.FOCUS_ROUTE_LIMIT:
			_visual_assert(
				screen.route_shortlist_buttons[shortlist_index].visible
				and screen.route_shortlist_badges[shortlist_index].text
					== ["A", "B", "C"][shortlist_index],
				"路线比较行必须与地图A—C逐项对应"
			)
			_visual_assert(
				"AP" in screen.route_shortlist_details[shortlist_index].text
				and "Tick" in screen.route_shortlist_details[shortlist_index].text
				and not screen.route_shortlist_risks[shortlist_index].text.is_empty(),
				"每条重点路线必须在一行内同时公开成本与敌方后果"
			)
			_visual_assert(
				screen.route_shortlist_risks[shortlist_index].text.left(1)
					in ["○", "△", "◇", "✣", "?"],
				"路线风险必须使用形状和文字双重编码，不能只依赖颜色"
			)
			_visual_assert(
				"距" not in screen.route_shortlist_risks[shortlist_index].text
				or "敌距" in screen.route_shortlist_risks[shortlist_index].text,
				"风险卡中的距离必须明确是敌距，不能被误读为目标距离"
			)
			_visual_assert(
				screen.route_shortlist_buttons[shortlist_index].size.y >= 52.0
				and screen.route_shortlist_details[shortlist_index].get_theme_font_size("font_size") >= 12
				and screen.route_shortlist_risks[shortlist_index].get_theme_font_size("font_size") >= 12,
				"720p路线比较必须保留可读字号与点击高度"
			)
		_visual_assert(
			not screen.route_shortlist_panel.get_global_rect().intersects(
				screen.dossier_action_dock.get_global_rect()
			),
			"路线比较不得被底部主操作遮挡"
		)
		var remote_unknown_count := 0
		var remote_route_landmark_count := 0
		for cell in GameState.extraction_run_state.board.cells:
			var remote_coord: Array = cell.get("coord", [])
			if (
				bool(cell.get("revealed", false))
				or not board.displayed_coord_keys.has(
					GameState.extraction_run_state.board.coord_key(remote_coord)
				)
				or board._unknown_node_attention_tier(remote_coord) != "remote"
			):
				continue
			remote_unknown_count += 1
			var remote_route_landmark: bool = "macro_route" in cell.get("terrain_tags", [])
			if remote_route_landmark:
				remote_route_landmark_count += 1
				_visual_assert(
					board._node_visual_radius(remote_coord) >= 10.0
					and board._node_visual_radius(remote_coord) <= 12.0
					and board._unknown_node_visual_alpha(remote_coord) >= 0.34
					and board._unknown_node_visual_alpha(remote_coord) <= 0.46
					and board._unknown_node_glyph(remote_coord) == "?",
					"远端主路线必须保留低权重小号问号，形成可读路线骨架"
				)
			else:
				_visual_assert(
					board._node_visual_radius(remote_coord) <= 9.0
					and board._unknown_node_visual_alpha(remote_coord) <= 0.3
					and board._unknown_node_glyph(remote_coord) == "·",
					"普通远端未知节点必须缩小、降透明并改为点状环境信号"
				)
			_visual_assert(
				board._node_hit_radius(remote_coord) <= 15.0,
				"远端环境信号不得保留大面积隐形点击热区"
			)
		_visual_assert(remote_unknown_count >= 6, "复杂选路画面必须覆盖至少六个远端环境信号")
		_visual_assert(remote_route_landmark_count >= 3, "复杂选路画面必须存在足够远端主路线问号形成路线骨架")
		for focus_index in screen.focus_route_coords.size():
			_visual_assert(
				board.focus_candidate_label(screen.focus_route_coords[focus_index])
					== ["A", "B", "C"][focus_index],
				"地图必须完整绘制稳定的A—C候选标签"
			)
	elif interaction_state == "remote_focus" and screen_id == "map":
		var board := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
		)
		board._refresh_displayed_coord_keys()
		var remote_probe: Array = []
		for cell in GameState.extraction_run_state.board.cells:
			var coord: Array = cell.get("coord", [])
			if (
				not bool(cell.get("revealed", false))
				and board.displayed_coord_keys.has(
					GameState.extraction_run_state.board.coord_key(coord)
				)
				and board._unknown_node_attention_tier(coord) == "remote"
			):
				remote_probe = coord.duplicate()
				break
		_visual_assert(not remote_probe.is_empty(), "远端交互视觉状态必须找到环境信号")
		var stable_position: Vector2 = board._coord_to_position(remote_probe)
		board._hovered_coord = remote_probe.duplicate()
		board.queue_redraw()
		await get_tree().process_frame
		_visual_assert(board._unknown_node_attention_tier(remote_probe) == "primary", "悬停远端信号必须提升到交互层")
		_visual_assert(
			board._node_visual_radius(remote_probe) >= board.NODE_RADIUS_UNKNOWN
			and board._unknown_node_glyph(remote_probe) == "?",
			"悬停远端信号必须恢复完整尺寸与问号语义"
		)
		_visual_assert(
			board._coord_to_position(remote_probe).is_equal_approx(stable_position),
			"悬停强调不得移动或重新堆叠固定节点"
		)
		_visual_assert(board._coord_at_position(stable_position) == remote_probe, "远端信号中心必须保持可点击")
	elif interaction_state == "goal_exit" and screen_id == "map":
		var state: Variant = GameState.extraction_run_state
		state.world_tick = 8
		var revealed: Dictionary = ExtractionSystemScript.refresh_sites(state)
		_visual_assert(not revealed.get("revealed", []).is_empty(), "出口阶段视觉状态必须开放稳定撤离点")
		screen._refresh_all()
		await get_tree().process_frame
		_visual_assert(screen.mission_stage_numbers[0].text.begins_with("✓"), "出口开放后第一阶段必须标记完成")
		_visual_assert(screen.mission_stage_numbers[1].text.begins_with("●"), "出口开放后必须突出第二阶段")
		_visual_assert(screen.mission_stage_titles[1].text.contains("抵达撤离点"), "第二阶段必须明确前往出口")
	elif interaction_state == "goal_charging" and screen_id == "map":
		var state: Variant = GameState.extraction_run_state
		state.world_tick = 8
		ExtractionSystemScript.refresh_sites(state)
		var revealed_site: Dictionary = {}
		for site in state.extraction.get("sites", []):
			if str(site.get("status", "hidden")) == "revealed":
				revealed_site = (site as Dictionary).duplicate(true)
				break
		_visual_assert(not revealed_site.is_empty(), "坚守阶段视觉状态必须找到已开放撤离点")
		state.player["coord"] = (revealed_site.get("coord", []) as Array).duplicate()
		var started: Dictionary = ExtractionSystemScript.begin(
			state,
			str(revealed_site.get("id", ""))
		)
		_visual_assert(bool(started.get("started", false)), "坚守阶段视觉状态必须成功启动撤离")
		screen._refresh_all()
		await get_tree().process_frame
		_visual_assert(screen.mission_stage_numbers[1].text.begins_with("✓"), "启动撤离后第二阶段必须标记完成")
		_visual_assert(screen.mission_stage_numbers[2].text.begins_with("●"), "启动撤离后必须突出第三阶段")
		_visual_assert(screen.mission_stage_details[2].text.contains("剩2 Tick"), "第三阶段必须显示等待成本")
		_visual_assert(screen.dossier_enter_button.text == "继续撤离（剩2 Tick）", "坚守阶段唯一主按钮必须位于右侧档案卡")
		_visual_assert(not screen.node_action_button.visible, "坚守阶段底栏不得复制第二个撤离按钮")
		_visual_assert(screen.objective_detail.text.contains("敌方棋子也会行动"), "坚守阶段必须公开推进世界的后果")
	elif interaction_state in ["hunt_warning", "hunt_collapse"] and screen_id == "map":
		GameState.extraction_run_state.hunt["global"] = (
			100 if interaction_state == "hunt_collapse" else 39
		)
		screen._refresh_all()
		await get_tree().process_frame
		if interaction_state == "hunt_collapse":
			_visual_assert(
				"追猎 100%" in screen.state_label.text
					and "每Tick出现新敌" in screen.state_label.text,
				"坍缩阶段必须直接显示当前最高部署频率"
			)
			_visual_assert(
				"最高强度" in screen.state_label.tooltip_text,
				"坍缩悬浮说明不得继续显示不存在的下一阶段"
			)
		else:
			_visual_assert(
				"追猎 39%" in screen.state_label.text
					and "1%后新敌 5→4 Tick/次" in screen.state_label.text,
				"地图顶栏必须把下一追猎阶段转译成真实部署频率变化"
			)
			_visual_assert(
				"强度 3→4" in screen.state_label.tooltip_text
					and "搜捕" in screen.state_label.tooltip_text,
				"追猎悬浮说明必须公开下一阶段名称与部署预算"
			)
	elif interaction_state.begins_with("outcome_") and screen_id == "map":
		var state: Variant = GameState.extraction_run_state
		var target: Array = []
		for candidate in state.board.get_neighbor_coords(state.player.get("coord", []), true):
			if state.board.get_entity_at(candidate).is_empty():
				target = candidate.duplicate()
				break
		_visual_assert(not target.is_empty(), "节点产出视觉状态必须存在可选择邻接节点")
		var target_index: int = state.board.get_cell_index(target)
		state.board.cells[target_index]["revealed"] = true
		state.board.cells[target_index]["reward_state"] = "available"
		match interaction_state:
			"outcome_loot":
				state.board.cells[target_index]["node_type"] = "loot"
				state.board.cells[target_index]["payload_id"] = ""
			"outcome_safe_house":
				state.board.cells[target_index]["node_type"] = "safe_house"
				state.board.cells[target_index]["payload_id"] = ""
			"outcome_event":
				state.board.cells[target_index]["node_type"] = "event"
				state.board.cells[target_index]["payload_id"] = "mx_event_ownerless_vault"
		screen._refresh_all()
		screen._preview_target(target)
		await get_tree().process_frame
		var visible_reward_labels: Array[String] = []
		for reward_index in screen.dossier_loot_frames.size():
			if screen.dossier_loot_frames[reward_index].visible:
				visible_reward_labels.append(screen.dossier_loot_labels[reward_index].text)
		match interaction_state:
			"outcome_loot":
				_visual_assert(screen.dossier_reward_title.text == "随机1件 + 样本 + 金币", "物资节点必须说明随机与固定收益")
				_visual_assert(screen.dossier_decision_outcome.text == "预计结果：随机1件 + 样本 + 金币", "物资节点必须在档案顶部直接显示完整预计结果")
				_visual_assert("→ 随机1件 + 样本 + 金币" in screen.objective_title.text, "中央确认标题必须把物资目标对应到预计结果")
				_visual_assert(visible_reward_labels == ["加速券", "路线探针", "咖啡电池", "样本+金币"], "物资节点必须展示真实掉落池")
				_visual_assert(screen.dossier_loot_icons[0].visible and screen.dossier_loot_icons[1].visible and screen.dossier_loot_icons[2].visible, "物资节点的确定物品必须显示实物图")
			"outcome_safe_house":
				_visual_assert(screen.dossier_reward_title.text.contains("选择一项"), "安全屋必须说明服务互斥")
				_visual_assert(visible_reward_labels == ["修复生命", "恢复AP", "延缓部署", "不推进Tick"], "安全屋必须显示真实服务与 Tick 规则")
			"outcome_event":
				_visual_assert(screen.dossier_reward_title.text == "事件结果 · 进入后选择", "事件必须说明结果需要进入后选择")
				_visual_assert("修复生命" in visible_reward_labels and "获得遗物" in visible_reward_labels, "事件必须从真实效果生成结果标签")
	elif interaction_state == "route_compare" and screen_id == "map":
		var route_previews: Array[Dictionary] = screen._route_choice_previews()
		_visual_assert(route_previews.size() >= 2, "路线取舍视觉状态必须至少存在两条可执行路线")
		_visual_assert(screen.focus_route_coords.size() >= 2, "路线取舍视觉状态必须存在可比较的A—C候选")
		var route_target: Array = screen.focus_route_coords[1]
		screen._preview_target(route_target)
		await get_tree().process_frame
		_visual_assert(bool(screen.current_preview.get("valid", false)), "路线取舍视觉状态必须选中合法目标")
		_visual_assert(
			screen.dossier_image.is_visible_in_tree()
			and screen.dossier_image_title.text == "回收版本影像",
			"选择节点后实时地图扫描必须切换为该节点的回收版本影像"
		)
		var route_board := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
		)
		_visual_assert(
			route_board.selected_route_coord() == route_target,
			"步骤2/2的棋盘必须把当前预览绑定到唯一已选路线"
		)
		_visual_assert(
			route_board.selected_focus_candidate_label() == "B",
			"已选候选必须保留稳定的B标签，供连线与实心徽标共用"
		)
		_visual_assert(screen.dossier_decision_outcome.visible, "选中合法路线后必须显示顶部预计结果条")
		_visual_assert("→" in screen.objective_title.text, "中央确认标题必须把目标与结果连接起来")
		_visual_assert(
			screen.dossier_route.text.contains("本步取舍")
			and screen.dossier_route.text.contains("可执行"),
			"合法目标的右侧档案必须同时说明当前选择与可执行路线总数"
		)
		_visual_assert(
			screen.dossier_route_comparison.text.begins_with("替代路线：")
			or screen.dossier_route_comparison.text == "没有其他可执行路线",
			"路线档案必须给出真实替代路线风险，不得使用装饰性假链路"
		)
		_visual_assert(
			screen.route_reselect_button != null
			and screen.route_reselect_button.visible
			and "重选 A—C" in screen.route_reselect_button.text,
			"步骤2/2必须保留返回A—C比较的次级入口"
		)
		_visual_assert(
			screen.route_reselect_button.get_parent()
			== screen.dossier_enter_button.get_parent(),
			"重选与确认必须同处固定操作坞，避免玩家回地图寻找入口"
		)
		_visual_assert(
			absf(
				screen.route_reselect_button.get_global_rect().get_center().y
				- screen.dossier_enter_button.get_global_rect().get_center().y
			) <= 2.0
			and screen.dossier_action_dock.size.y
				<= screen.dossier_enter_button.size.y + 22.0,
			"路线重选必须与确认同排，不能增高固定操作坞挤压档案与教学"
		)
		_visual_assert(screen.dossier_route_arrow.text == "━━━━", "合法选中路线必须显示实线连接")
		_visual_assert(
			screen.dossier_route_from.get_parent().get_child_count() == 3,
			"路线图只能保留当前位置、真实连线和目标，不得伪造中间节点"
		)
	elif interaction_state == "enemy" and screen_id == "map":
		var selected_entity: Dictionary = {}
		for entity in GameState.extraction_run_state.board.entities:
			var cell: Dictionary = GameState.extraction_run_state.board.get_cell(entity.get("coord", []))
			if not bool(entity.get("hidden", false)) or bool(cell.get("revealed", false)):
				selected_entity = entity
				break
		_visual_assert(not selected_entity.is_empty(), "敌方棋子视觉状态缺少可见实体")
		screen._preview_target(selected_entity.get("coord", []))
		await get_tree().process_frame
		_visual_assert(screen.dossier_category.text.contains("敌方棋子"), "敌方档案标题必须区分移动棋子与固定节点")
		_visual_assert(screen.dossier_section.text.contains("节点始终固定"), "敌方档案必须解释节点不会移动")
		_visual_assert(
			"距你" in screen.dossier_section.text
			and "地图已标记" in screen.dossier_section.text
			and "[" not in screen.dossier_section.text
			and "]" not in screen.dossier_section.text,
			"敌方预告必须使用相对距离和地图标记，不得显示数组坐标"
		)
		_visual_assert(
			screen.dossier_route_from.get_parent().get_child_count() == 3,
			"敌方路线预览不得恢复装饰性中间节点"
		)
		if not bool(screen.current_preview.get("valid", false)):
			_visual_assert(screen.dossier_route.text.contains("当前不可达"), "不可达敌方必须明确标记当前不可达")
			_visual_assert(screen.dossier_decision_outcome.text.begins_with("可达后结果："), "不可达敌方不得把潜在收益写成本步结果")
			_visual_assert(screen.dossier_route_arrow.text == "┄┄┄", "不可达敌方不得显示实线假连接")
			_visual_assert(
				not screen.dossier_enter_button.disabled
				and "可达路线" in screen.dossier_enter_button.text
				and str(screen.reachable_route_count) in screen.dossier_enter_button.text,
				"存在替代路线时，固定底栏必须提供可执行恢复入口而不是禁用按钮"
			)
			_visual_assert(
				screen.dossier_route_comparison.text.begins_with("替代路线：")
				or screen.dossier_route_comparison.text.contains("恢复 AP"),
				"不可达目标必须给出替代路线或恢复方式"
			)
	elif interaction_state == "enemy_recovery" and screen_id == "map":
		var unreachable_entity: Dictionary = {}
		for entity in GameState.extraction_run_state.board.entities:
			var coord: Array = entity.get("coord", [])
			var cell: Dictionary = GameState.extraction_run_state.board.get_cell(coord)
			if bool(entity.get("hidden", false)) and not bool(cell.get("revealed", false)):
				continue
			screen._preview_target(coord)
			if not bool(screen.current_preview.get("valid", false)):
				unreachable_entity = entity
				break
		_visual_assert(not unreachable_entity.is_empty(), "不可达恢复视觉状态必须找到远端敌方")
		_visual_assert(screen.reachable_route_count > 0, "不可达恢复视觉状态必须保留其他可达路线")
		var player_before: Array = GameState.extraction_run_state.player.get("coord", []).duplicate()
		var ap_before := int(GameState.extraction_run_state.player.get("action_points", 0))
		var tick_before := int(GameState.extraction_run_state.world_tick)
		screen.dossier_enter_button.pressed.emit()
		await get_tree().process_frame
		_visual_assert(not screen.dossier_known and screen.current_preview.is_empty(), "恢复按钮必须返回等待选路状态")
		_visual_assert(screen.route_shortlist_panel.visible, "恢复按钮必须直接露出A—C路线比较")
		_visual_assert(GameState.extraction_run_state.player.get("coord", []) == player_before, "恢复路线不得移动玩家")
		_visual_assert(
			int(GameState.extraction_run_state.player.get("action_points", 0)) == ap_before
			and int(GameState.extraction_run_state.world_tick) == tick_before,
			"恢复路线不得消耗AP或推进Tick"
		)
		_visual_assert(
			screen.get_viewport().gui_get_focus_owner() == screen.route_shortlist_buttons[0],
			"恢复路线后必须把键盘焦点交给候选A"
		)
	elif interaction_state == "enemy_cluster" and screen_id == "map":
		for entity in GameState.extraction_run_state.board.entities:
			entity["hidden"] = false
			var cell_index: int = GameState.extraction_run_state.board.get_cell_index(
				entity.get("coord", [])
			)
			if cell_index >= 0:
				GameState.extraction_run_state.board.cells[cell_index]["revealed"] = true
		screen._refresh_all()
		await get_tree().process_frame
		var board := screen.get_node_or_null("Margin/VBox/Content/LeftColumn/BoardPanel/BoardView")
		_visual_assert(board != null, "密集棋子视觉状态必须存在地图画布")
		_visual_assert(
			board.ENTITY_COUNTER_FONT_SIZE >= 12,
			"当前敌人的T+N倒计时必须达到720p HUD最小字号"
		)
		_visual_assert(
			board.ENTITY_BADGE_FONT_SIZE >= 10,
			"未选中敌人的单数字徽标不得退回8px微缩字"
		)
		_visual_assert(GameState.extraction_run_state.board.entities.size() >= 5, "密集棋子视觉状态必须部署至少5只敌人")
		var focused_entity: Dictionary = GameState.extraction_run_state.board.entities[0]
		screen._preview_target(focused_entity.get("coord", []))
		await get_tree().process_frame
		var token_positions: Array[Vector2] = []
		var visual_parts: Array[Array] = []
		var entity_coords: Array[Array] = []
		var detailed_count := 0
		var detailed_forecast_count := 0
		for entity in GameState.extraction_run_state.board.entities:
			var coord: Array = entity.get("coord", [])
			entity_coords.append(coord)
			token_positions.append(board._entity_token_position(coord))
			visual_parts.append(board._entity_visual_parts(entity))
			if board._is_entity_detail_visible(coord):
				detailed_count += 1
			if board._entity_forecast_visual_mode(coord) == "detail":
				detailed_forecast_count += 1
		_visual_assert(detailed_count == 1, "密集敌群必须只展开当前选中敌人的行为与T+标签")
		_visual_assert(detailed_forecast_count == 1, "密集敌群必须只绘制一条完整移动预告")
		var selected_coord: Array = focused_entity.get("coord", [])
		var hover_coord: Array = GameState.extraction_run_state.board.entities[1].get("coord", [])
		var stable_selected_position: Vector2 = board._entity_token_position(selected_coord)
		var stable_hover_position: Vector2 = board._entity_token_position(hover_coord)
		board._hovered_coord = hover_coord.duplicate()
		board.queue_redraw()
		await get_tree().process_frame
		_visual_assert(
			board._entity_forecast_visual_mode(selected_coord) == "summary"
			and board._entity_forecast_visual_mode(hover_coord) == "detail",
			"悬停另一敌人时移动预告必须转移而不是叠加"
		)
		_visual_assert(
			board._entity_token_position(selected_coord).is_equal_approx(stable_selected_position)
			and board._entity_token_position(hover_coord).is_equal_approx(stable_hover_position),
			"切换敌方预告不得移动棋子或重排固定节点"
		)
		board._hovered_coord.clear()
		board.queue_redraw()
		await get_tree().process_frame
		var minimum_token_spacing := INF
		for first_index in token_positions.size():
			for second_index in range(first_index + 1, token_positions.size()):
				minimum_token_spacing = minf(
					minimum_token_spacing,
					token_positions[first_index].distance_to(token_positions[second_index])
				)
				for first_part_value in visual_parts[first_index]:
					var first_part: Rect2 = first_part_value
					for second_part_value in visual_parts[second_index]:
						var second_part: Rect2 = second_part_value
						_visual_assert(
							not first_part.intersects(second_part),
							"密集敌群的棋子、数字、意图或T+标签不得互相覆盖"
						)
		_visual_assert(
			minimum_token_spacing >= board.ENTITY_TOKEN_MIN_SPACING,
			"密集棋子截图中的标记不得堆叠，实际 %.2f" % minimum_token_spacing
		)
		var node_positions: Dictionary = board._active_node_screen_positions()
		var node_radii: Dictionary = board._active_node_visual_radii()
		for entity_index in visual_parts.size():
			for part_index in range(1, visual_parts[entity_index].size()):
				var auxiliary_part: Rect2 = visual_parts[entity_index][part_index]
				for node_key in node_positions:
					var node_radius := float(node_radii.get(node_key, 22.0))
					var node_position: Vector2 = node_positions[node_key]
					var node_bounds := Rect2(
						node_position - Vector2.ONE * node_radius,
						Vector2.ONE * node_radius * 2.0
					)
					_visual_assert(
						not auxiliary_part.intersects(node_bounds),
						"敌方数字、意图或T+标签不得覆盖固定节点：%s 部件%d / %s" % [
							str(entity_coords[entity_index]),
							part_index,
							str(node_key),
						]
					)
	elif interaction_state == "idle_hint" and screen_id == "map":
		var tick_before := int(GameState.extraction_run_state.world_tick)
		var dossier_before: Array = screen.dossier_coord.duplicate()
		var focus_before := screen.get_viewport().gui_get_focus_owner()
		screen._on_idle_hint_timeout()
		await get_tree().create_timer(0.05).timeout
		var board := screen.get_node_or_null("Margin/VBox/Content/LeftColumn/BoardPanel/BoardView")
		_visual_assert(board != null and board.is_selection_feedback_active(), "地图空闲提示必须脉冲当前目标")
		_visual_assert(screen.objective_step.text == "下一步", "地图空闲提示必须重新说明下一步")
		_visual_assert(int(GameState.extraction_run_state.world_tick) == tick_before, "空闲提示不得推进世界Tick")
		_visual_assert(screen.dossier_coord == dossier_before, "空闲提示不得更改玩家选择")
		_visual_assert(screen.get_viewport().gui_get_focus_owner() == focus_before, "空闲提示不得抢走当前焦点")
	elif interaction_state == "tutorial" and screen_id == "map":
		GameState.extraction_run_state.world_tick = 1
		screen._refresh_all()
		screen._show_tutorial("first_move")
		await get_tree().process_frame
		await get_tree().process_frame
	elif interaction_state == "tutorial_closed" and screen_id == "map":
		GameState.extraction_run_state.world_tick = 1
		screen._refresh_all()
		screen._show_tutorial("first_move")
		await get_tree().process_frame
		screen._close_tutorial()
		await get_tree().process_frame
		_visual_assert(not screen.tutorial_panel.visible, "收起教学后必须隐藏教学卡")
		_visual_assert(screen.side_scroll.scroll_vertical == 0, "收起教学后档案必须回到顶部")
		_visual_assert(screen.route_shortlist_panel.visible, "收起教学后必须恢复等待态路线比较")
		for detail_section in screen.dossier_detail_sections:
			_visual_assert(not detail_section.visible, "尚未选点时不得恢复大图与空奖励占位")
	elif interaction_state == "resolved_loot" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		var current_index: int = GameState.extraction_run_state.board.get_cell_index(player_coord)
		_visual_assert(current_index >= 0, "已结算物资视觉状态必须存在当前节点")
		GameState.extraction_run_state.board.cells[current_index]["node_type"] = "loot"
		GameState.extraction_run_state.board.cells[current_index]["reward_state"] = "claimed"
		GameState.extraction_run_state.board.cells[current_index]["revealed"] = true
		GameState.extraction_run_state.inventory["pending_reward_choices"] = {}
		GameState.extraction_run_state.inventory["pending_node_reward"] = {}
		screen._refresh_all()
		screen._preview_target(player_coord)
		_visual_assert(screen.dossier_enter_button.text == "查看回收记录", "已结算物资必须使用记录语义")
		var record_style := screen.dossier_enter_button.get_theme_stylebox("normal") as StyleBoxFlat
		_visual_assert(record_style != null and record_style.bg_color.v < 0.3, "回收记录必须降为次级按钮")
		_visual_assert(not screen.node_action_button.visible, "已结算物资不得占用当前主任务入口")
		_visual_assert(screen.objective_step.text == "步骤 1/2", "已结算物资后必须引导下一段路线")
	elif interaction_state == "resolved_event" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		var current_index: int = GameState.extraction_run_state.board.get_cell_index(player_coord)
		_visual_assert(current_index >= 0, "已处理事件视觉状态必须存在当前节点")
		GameState.extraction_run_state.board.cells[current_index]["node_type"] = "event"
		GameState.extraction_run_state.board.cells[current_index]["reward_state"] = "claimed"
		GameState.extraction_run_state.board.cells[current_index]["revealed"] = true
		GameState.extraction_run_state.inventory["pending_reward_choices"] = {}
		GameState.extraction_run_state.inventory["pending_node_reward"] = {}
		screen._refresh_all()
		screen._preview_target(player_coord)
		_visual_assert(screen.dossier_enter_button.text == "查看事件记录", "已处理事件必须使用记录语义")
		_visual_assert("已经处理并归档" in screen.dossier_section.text, "已处理事件档案必须明确结果已经结算")
		var record_style := screen.dossier_enter_button.get_theme_stylebox("normal") as StyleBoxFlat
		_visual_assert(record_style != null and record_style.bg_color.v < 0.3, "事件记录必须降为次级按钮")
		_visual_assert(not screen.node_action_button.visible, "已处理事件不得继续占用当前主任务入口")
		_visual_assert(screen.objective_step.text == "步骤 1/2", "已处理事件后必须引导下一段路线")
	elif interaction_state in ["node_event", "node_safe_house", "node_shop"] and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		var current_index: int = GameState.extraction_run_state.board.get_cell_index(player_coord)
		_visual_assert(current_index >= 0, "节点行动档案视觉状态必须存在当前节点")
		GameState.extraction_run_state.board.cells[current_index]["revealed"] = true
		GameState.extraction_run_state.board.cells[current_index]["reward_state"] = "available"
		GameState.extraction_run_state.inventory["pending_reward_choices"] = {}
		GameState.extraction_run_state.inventory["pending_node_reward"] = {}
		match interaction_state:
			"node_event":
				GameState.extraction_run_state.board.cells[current_index]["node_type"] = "event"
				GameState.extraction_run_state.board.cells[current_index]["payload_id"] = "mx_event_ownerless_vault"
			"node_safe_house":
				GameState.extraction_run_state.board.cells[current_index]["node_type"] = "safe_house"
				GameState.extraction_run_state.player["hp"] = 40
				GameState.extraction_run_state.inventory["cargo_items"] = []
			"node_shop":
				GameState.extraction_run_state.board.cells[current_index]["node_type"] = "merchant"
				GameState.extraction_run_state.inventory["local_gold"] = 64
		screen._refresh_all()
		screen._open_current_node()
		await get_tree().process_frame
		_visual_assert(screen.interaction_panel.visible, "当前节点操作必须打开行动档案")
		_visual_assert(screen.interaction_scrim.visible, "节点行动档案必须阻断背景地图点击")
		var context_label: Label = screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/HeaderMeta/Context"
		) as Label
		var timing_label: Label = screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/HeaderMeta/Timing"
		) as Label
		var journey_step_1 := screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/JourneyRail/Step1"
		) as Label
		var journey_step_2 := screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/JourneyRail/Step2"
		) as Label
		var journey_step_3 := screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/JourneyRail/Step3"
		) as Label
		_visual_assert(context_label != null, "节点行动档案必须固定显示节点类别")
		_visual_assert(timing_label != null, "节点行动档案必须固定显示 Tick 规则")
		_visual_assert(
			journey_step_1 != null
			and journey_step_2 != null
			and journey_step_3 != null
			and journey_step_1.text.begins_with("01")
			and journey_step_2.text.begins_with("02")
			and journey_step_3.text.begins_with("03"),
			"所有节点行动必须共享01抵达、02处理、03返回的三步轨"
		)
		if context_label != null and timing_label != null:
			_visual_assert(not context_label.text.is_empty(), "节点类别不得留空")
			_visual_assert("Tick" in timing_label.text, "行动档案首屏必须直接说明是否推进 Tick")
		match interaction_state:
			"node_event":
				_visual_assert(context_label.text == "异常事件 / 风险决策", "事件行动档案必须使用稳定类别语法")
				_visual_assert(timing_label.text == "选择不额外推进 Tick", "事件选择必须说明抵达后不再推进 Tick")
				_visual_assert(screen.interaction_panel.size.y <= 550.0, "双选项事件不得继续占用600px高的通用弹窗")
				_visual_assert(screen.interaction_actions_grid.columns == 2, "事件方案必须并排比较")
				_visual_assert("方案 A" in screen.interaction_buttons[0].text, "事件选项必须使用稳定A/B标签")
				_visual_assert(journey_step_2 != null and journey_step_3 != null and "选择方案" in journey_step_2.text and "返回路线" in journey_step_3.text, "事件三步轨必须解释选择后返回路线")
			"node_safe_house":
				_visual_assert(context_label.text == "节点服务 / 安全屋", "安全屋行动档案必须使用稳定类别语法")
				_visual_assert("三选一" in timing_label.text, "安全屋必须说明服务互斥")
				_visual_assert(screen.interaction_panel.size.y <= 440.0, "三选一安全屋必须使用紧凑服务档案")
				_visual_assert(screen.interaction_actions_grid.columns == 3, "安全屋三项服务必须同屏横向比较")
				_visual_assert(journey_step_2 != null and journey_step_3 != null and "选择服务" in journey_step_2.text and "返回路线" in journey_step_3.text, "安全屋三步轨必须解释服务互斥与返回路线")
			"node_shop":
				_visual_assert(context_label.text == "物资交易 / 游商终端", "商店行动档案必须使用稳定类别语法")
				_visual_assert("金币 64" in timing_label.text, "商店首屏必须常驻当前余额")
				_visual_assert(screen.interaction_panel.size.y <= 530.0, "六项商店库存与三步轨不得留下无用途的底部空区")
				_visual_assert(screen.interaction_actions_grid.columns == 3, "商店六项库存必须形成三列两行")
				_visual_assert(journey_step_2 != null and journey_step_3 != null and "浏览购买" in journey_step_2.text and "离开终端" in journey_step_3.text, "商店三步轨必须解释可连续购买与离开动作")
	elif interaction_state == "reward_choice" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		GameState.extraction_run_state.inventory["pending_reward_choices"] = {
			"source_id": "visual-battle-reward-choice",
			"source_kind": "battle",
			"coord": player_coord.duplicate(),
			"choices": [
				{
					"id": "visual-card-reward-choice",
					"kind": "card",
					"content_id": "mx_barrage",
					"card_type": "attack",
					"name": "弹幕",
					"description": "造成8点伤害。",
				},
				{
					"id": "visual-relic-reward-choice",
					"kind": "relic",
					"content_id": "mx_discarded_index",
					"name": "废弃索引",
					"description": "游商商品价格 -4 局内金币。",
				},
				{
					"id": "visual-equipment-reward-choice",
					"kind": "equipment",
					"content_id": "mx_calibration_lens",
					"name": "概率校准镜",
					"description": "低档随机结果额外获得1点保底。",
				},
			],
		}
		screen._refresh_all()
		screen._show_reward_choices()
		await get_tree().process_frame
		_visual_assert(screen.interaction_title.text == "回收奖励 · 三选一", "战后奖励必须明确三选一规则")
		_visual_assert(screen.interaction_close_button.disabled, "战后奖励选择完成前不得跳过")
		_visual_assert(screen.interaction_actions.size() == 3, "战后奖励视觉状态必须提供三项可比较候选")
		_visual_assert(screen.interaction_actions_grid.columns == 3, "三选一奖励必须在同一行横向比较")
		_visual_assert(screen.interaction_context.text == "战利结算 / 强制三选一", "战后奖励必须使用稳定结算类别")
		_visual_assert(screen.interaction_timing.text == "选择不推进 Tick", "战后奖励必须公开选择不会推进世界")
		var reward_step_2 := screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/JourneyRail/Step2"
		) as Label
		var reward_step_3 := screen.get_node_or_null(
			"InteractionPanel/Margin/VBox/JourneyRail/Step3"
		) as Label
		_visual_assert(
			reward_step_2 != null
			and "必选" in reward_step_2.text
			and reward_step_3 != null
			and "自动回图" in reward_step_3.text,
			"强制奖励三步轨必须说明必选规则与选择后的自动回图"
		)
		_visual_assert(not screen.interaction_close_button.visible, "强制三选一不得出现伪装成第四项的关闭按钮")
		_visual_assert(screen.interaction_scrim.visible, "强制奖励面板必须阻断背景地图点击")
		_visual_assert(
			screen.interaction_scrim.get_global_rect().encloses(screen.get_viewport_rect()),
			"奖励模态遮罩必须覆盖整个视口"
		)
		for button_index in 3:
			var reward_button: Button = screen.interaction_buttons[button_index] as Button
			_visual_assert(reward_button.visible, "每项战后奖励都必须显示")
			_visual_assert("生效" in reward_button.text or "入库" in reward_button.text, "每项奖励必须就地说明归属时机")
		_visual_assert(screen.interaction_buttons[0].icon != null, "卡牌奖励必须显示真实卡面")
		_visual_assert(screen.interaction_buttons[2].icon != null, "装备奖励必须显示真实装备图像")
		_visual_assert("✦ 遗物" in screen.interaction_buttons[1].text, "无独立图片的遗物必须使用稳定类型字形")
		_visual_assert("商品价格 -4" in screen.interaction_buttons[1].text, "遗物奖励必须公开真实规则效果")
		for reward_button_index in 3:
			var reward_focus_button := screen.interaction_buttons[reward_button_index] as Button
			_visual_assert(
				reward_focus_button.focus_neighbor_bottom != screen.interaction_close_button.get_path(),
				"强制奖励最后一排焦点不得落入不可见关闭按钮"
			)
		var cancel_event := InputEventAction.new()
		cancel_event.action = "ui_cancel"
		cancel_event.pressed = true
		screen._unhandled_input(cancel_event)
		_visual_assert(screen.interaction_panel.visible, "强制奖励选择不得被取消键隐藏")
	elif interaction_state == "reward_receipt" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		var current_index: int = GameState.extraction_run_state.board.get_cell_index(player_coord)
		_visual_assert(current_index >= 0, "奖励回执视觉状态必须存在当前节点")
		GameState.extraction_run_state.board.cells[current_index]["node_type"] = "safe_house"
		GameState.extraction_run_state.board.cells[current_index]["reward_state"] = "available"
		GameState.extraction_run_state.board.cells[current_index]["revealed"] = true
		GameState.extraction_run_state.inventory["pending_reward_choices"] = {
			"source_id": "visual-battle-reward",
			"source_kind": "battle",
			"coord": player_coord.duplicate(),
			"choices": [{
				"id": "visual-card-reward",
				"kind": "card",
				"content_id": "mx_barrage",
				"card_type": "attack",
				"name": "弹幕",
				"description": "造成8点伤害。",
			}],
		}
		screen._refresh_all()
		screen._show_reward_choices()
		await get_tree().process_frame
		screen._select_interaction(0)
		await get_tree().process_frame
		_visual_assert(not screen.interaction_panel.visible, "领取奖励后必须关闭三选一面板")
		_visual_assert(not screen.interaction_scrim.visible, "领取奖励后必须释放地图模态遮罩")
		_visual_assert(screen.objective_step.text == "战利回执", "奖励选择后必须显示战利回执")
		_visual_assert("卡牌已入列：弹幕" in screen.objective_title.text, "奖励回执必须显示获得的卡牌")
		_visual_assert("本局牌库" in screen.objective_detail.text, "奖励回执必须显示牌库变化")
		_visual_assert("选择安全屋服务" in screen.objective_detail.text, "奖励回执必须衔接脚下安全屋的下一步")
		_visual_assert(
			str(GameState.extraction_run_state.board.cells[current_index].get("reward_state", "")) == "available",
			"战斗奖励不得消费脚下安全屋服务"
		)
		_visual_assert(screen.node_action_button.visible, "仍可用的安全屋必须保留当前节点入口")
	elif interaction_state == "resolved_safe_house" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		var current_index: int = GameState.extraction_run_state.board.get_cell_index(player_coord)
		_visual_assert(current_index >= 0, "已耗尽安全屋视觉状态必须存在当前节点")
		GameState.extraction_run_state.board.cells[current_index]["node_type"] = "safe_house"
		GameState.extraction_run_state.board.cells[current_index]["reward_state"] = "claimed"
		GameState.extraction_run_state.board.cells[current_index]["revealed"] = true
		GameState.extraction_run_state.inventory["cargo_items"] = []
		screen._refresh_all()
		_visual_assert(not screen.node_action_button.visible, "无装备可管理的已耗尽安全屋不得占用当前主任务")
		_visual_assert(screen.objective_step.text == "步骤 1/2", "已耗尽安全屋必须直接引导下一段路线")
	elif interaction_state == "safe_house_receipt" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		var current_index: int = GameState.extraction_run_state.board.get_cell_index(player_coord)
		_visual_assert(current_index >= 0, "安全屋服务回执视觉状态必须存在当前节点")
		GameState.extraction_run_state.board.cells[current_index]["node_type"] = "safe_house"
		GameState.extraction_run_state.board.cells[current_index]["reward_state"] = "available"
		GameState.extraction_run_state.board.cells[current_index]["revealed"] = true
		GameState.extraction_run_state.player["hp"] = 40
		GameState.extraction_run_state.inventory["cargo_items"] = []
		screen._refresh_all()
		var tick_before := int(GameState.extraction_run_state.world_tick)
		screen._show_safe_house_actions(GameState.extraction_run_state.board.cells[current_index])
		await get_tree().process_frame
		var heal_index := -1
		for action_index in screen.interaction_actions.size():
			if str(screen.interaction_actions[action_index].get("action", "")) == "heal":
				heal_index = action_index
				break
		_visual_assert(heal_index >= 0, "安全屋服务视觉状态必须提供修复生命选项")
		screen._select_interaction(heal_index)
		await get_tree().process_frame
		_visual_assert(screen.objective_step.text == "节点回执", "安全屋服务后必须显示节点回执")
		_visual_assert("修复生命 18" in screen.objective_title.text, "节点回执必须显示实际回复量")
		_visual_assert("地图 Tick 未推进" in screen.objective_detail.text, "节点回执必须公开 Tick 结果")
		_visual_assert("选择一个橙色发光节点" in screen.objective_detail.text, "节点回执必须衔接下一段选路")
		_visual_assert(int(GameState.extraction_run_state.world_tick) == tick_before, "安全屋服务不得推进地图 Tick")
		_visual_assert(not screen.node_action_button.visible, "已使用且无装备的安全屋不得继续抢占主任务")
	elif interaction_state == "current_start" and screen_id == "map":
		var player_coord: Array = GameState.extraction_run_state.player.get("coord", [])
		screen._preview_target(player_coord)
		_visual_assert(screen.dossier_enter_button.disabled, "投放点完成后不得重复操作")
		_visual_assert(screen.dossier_enter_button.text == "投放完成 · 选择下一步", "当前投放点不得显示为不可达")
		_visual_assert(screen.objective_step.text == "步骤 1/2", "投放完成后必须继续引导首次路线")
	elif interaction_state == "movement_unlocked" and screen_id == "map":
		GameState.extraction_run_state.world_tick = 1
		screen._refresh_all()
		await get_tree().process_frame
		var board := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
		)
		_visual_assert(not screen.focus_route_coords.is_empty(), "高级移动视觉态必须先存在旧路线候选")
		var stale_coord: Array = screen.focus_route_coords[0].duplicate()
		screen._preview_target(stale_coord)
		board._hovered_coord = stale_coord.duplicate()
		board.pulse_selection(stale_coord)
		screen._select_movement("mx_line_dash")
		await get_tree().process_frame
		_visual_assert(screen.selected_movement_id == "mx_line_dash", "高级移动视觉态必须实际选中直线推进")
		_visual_assert(screen.objective_step.text == "移动协议", "切换高级移动后必须显示协议确认反馈")
		_visual_assert(
			screen.current_preview.is_empty() and not screen.dossier_known,
			"切换移动协议后必须清空旧目标，等待玩家重新选路"
		)
		_visual_assert(
			board.cursor_coord == GameState.extraction_run_state.player.get("coord", [])
			and board._hovered_coord.is_empty()
			and not board.is_selection_feedback_active(),
			"切换移动协议后不得残留旧节点游标、悬停或选中脉冲"
		)
		_visual_assert(
			screen.route_shortlist_panel.visible and not screen.focus_route_coords.is_empty(),
			"切换移动协议后必须直接显示重算的A—C路线比较"
		)
		_visual_assert(
			screen.dossier_enter_button.disabled
			and screen.dossier_enter_button.text == "先选择橙色节点",
			"切换移动协议后主按钮必须回到选路第一步"
		)
		_visual_assert(
			not screen.movement_buttons[1].disabled
			and screen.movement_buttons[1].focus_mode == Control.FOCUS_ALL,
			"高级移动解锁后必须恢复为可聚焦、可执行的真实选择"
		)
		_visual_assert(
			not screen.movement_buttons[0].disabled
			and "自动启用" not in screen.movement_buttons[0].text,
			"离开首次引导后基础移动也必须恢复为可切换协议"
		)
	elif interaction_state == "upgrade_choice" and screen_id == "map":
		var upgrade_deck: Array = GameState.extraction_run_state.inventory.get("deck", [])
		_visual_assert(not upgrade_deck.is_empty(), "升级视觉状态必须存在可强化卡牌")
		GameState.extraction_run_state.player["run_level"] = 2
		GameState.extraction_run_state.progression["queued_level_ups"] = 1
		GameState.extraction_run_state.progression["pending_choices"] = [
			{
				"id": "card:0:visual",
				"type": "card_upgrade",
				"deck_index": 0,
				"name": "升级「%s」" % str(Config.cards[str(upgrade_deck[0])].name),
				"description": "卡牌基础效果获得显式强化。",
			},
			{
				"id": "growth:max_hp:visual",
				"type": "growth",
				"growth_id": "max_hp",
				"name": "缓存扩容",
				"description": "最大生命+3并回复3点。",
			},
			{
				"id": "growth:reveal:visual",
				"type": "growth",
				"growth_id": "reveal",
				"name": "拓扑扫描",
				"description": "揭示当前位置周围2格。",
			},
		]
		screen._show_pending_upgrade()
		await get_tree().process_frame
		var upgrade_context := screen.get_node_or_null(
			"UpgradePanel/Margin/VBox/HeaderMeta/Context"
		) as Label
		var upgrade_timing := screen.get_node_or_null(
			"UpgradePanel/Margin/VBox/HeaderMeta/Timing"
		) as Label
		var upgrade_step_2 := screen.get_node_or_null(
			"UpgradePanel/Margin/VBox/JourneyRail/Step2"
		) as Label
		var upgrade_step_3 := screen.get_node_or_null(
			"UpgradePanel/Margin/VBox/JourneyRail/Step3"
		) as Label
		var queue_status := screen.get_node_or_null(
			"UpgradePanel/Margin/VBox/QueueStatus"
		) as Label
		_visual_assert(screen.upgrade_panel.visible, "获得局内等级后必须显示成长选择")
		_visual_assert(screen.interaction_scrim.visible, "强制成长选择必须遮罩并阻断背景地图")
		_visual_assert(
			upgrade_context != null
			and "强制三选一" in upgrade_context.text
			and upgrade_timing != null
			and "Tick" in upgrade_timing.text,
			"局内升级必须固定显示必选规则与Tick结果"
		)
		_visual_assert(
			upgrade_step_2 != null
			and "必选" in upgrade_step_2.text
			and upgrade_step_3 != null
			and "自动回图" in upgrade_step_3.text,
			"局内升级三步轨必须说明当前选择和完成去向"
		)
		_visual_assert(queue_status != null and "待处理 1 次" in queue_status.text, "局内升级必须公开尚待处理的成长次数")
		_visual_assert(screen.upgrade_panel.size.y >= 400.0, "成长卡信息扩展后必须保留足够可读高度")
		for upgrade_index in screen.upgrade_buttons.size():
			var upgrade_button: Button = screen.upgrade_buttons[upgrade_index]
			var type_label := upgrade_button.get_node_or_null("Type") as Label
			var name_label := upgrade_button.get_node_or_null("Name") as Label
			var effect_label := upgrade_button.get_node_or_null("Effect") as Label
			var state_label := upgrade_button.get_node_or_null("State") as Label
			_visual_assert(upgrade_button.size.x >= 280.0 and upgrade_button.size.y >= 175.0, "局内成长必须显示为完整成长卡而非纯文字按钮")
			_visual_assert(type_label != null and name_label != null and effect_label != null and state_label != null, "每张成长卡必须同时显示类型、名称、效果和生效规则")
		var upgrade_art := screen.upgrade_buttons[0].get_node_or_null("Art") as TextureRect
		var growth_glyph := screen.upgrade_buttons[1].get_node_or_null("Glyph") as Label
		_visual_assert(upgrade_art != null and upgrade_art.texture != null, "卡牌强化成长必须显示真实卡图")
		_visual_assert(growth_glyph != null and growth_glyph.visible and not growth_glyph.text.is_empty(), "系统成长必须显示稳定类型字形")
		_visual_assert(screen.upgrade_buttons[0].focus_neighbor_right == screen.upgrade_buttons[1].get_path(), "成长卡必须支持显式横向焦点导航")
		_visual_assert(screen.upgrade_buttons[2].focus_neighbor_bottom == screen.upgrade_buttons[2].get_path(), "强制成长焦点不得离开模态面板")
		var upgrade_cancel := InputEventAction.new()
		upgrade_cancel.action = "ui_cancel"
		upgrade_cancel.pressed = true
		screen._unhandled_input(upgrade_cancel)
		_visual_assert(
			screen.upgrade_panel.visible and screen.interaction_scrim.visible,
			"强制成长不得被取消键跳过或露出可操作地图"
		)
	elif interaction_state == "advanced" and screen_id == "prep":
		screen.advanced_button.button_pressed = true
		screen._toggle_advanced_config(true)
		await get_tree().process_frame


func _prepare_extraction_visual_state(
	screen: Node,
	status: String,
	remaining_ticks: int,
	with_enemy: bool
) -> Dictionary:
	var state: Variant = GameState.extraction_run_state
	state.inventory["tutorial"] = {"seen_steps": [], "dismissed": true}
	state.world_tick = 8
	state.hunt["global"] = 0
	state.hunt["deployment_progress"] = 0
	state.board.entities.clear()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	ExtractionSystemScript.refresh_sites(state)
	var site_index := -1
	for index in state.extraction.get("sites", []).size():
		if str(state.extraction.sites[index].get("reveal_rule", "")) == "tick":
			site_index = index
			break
	_visual_assert(site_index >= 0, "撤离视觉状态必须存在稳定撤离点")
	if site_index < 0:
		return {}
	state.extraction.sites[site_index]["status"] = status
	var site: Dictionary = state.extraction.sites[site_index]
	state.extraction["active_site_id"] = str(site.get("id", ""))
	state.extraction["remaining_ticks"] = remaining_ticks
	state.extraction["status"] = status
	state.extraction["method"] = str(site.get("kind", "stable"))
	state.player["coord"] = (site.get("coord", []) as Array).duplicate()
	var site_cell_index: int = state.board.get_cell_index(state.player.get("coord", []))
	state.board.cells[site_cell_index]["revealed"] = true
	state.board.cells[site_cell_index]["visited"] = true
	state.board.cells[site_cell_index]["extraction_state"] = status
	if with_enemy:
		_add_visual_extraction_enemy(state)
	screen._refresh_all()
	await get_tree().process_frame
	screen._open_current_node()
	await get_tree().process_frame
	return site.duplicate(true)


func _add_visual_extraction_enemy(state: Variant) -> void:
	var enemy_coord: Array = []
	var player_coord: Array = state.player.get("coord", [])
	for candidate in state.board.get_active_coords():
		if (
			maxi(
				absi(int(candidate[0]) - int(player_coord[0])),
				absi(int(candidate[1]) - int(player_coord[1]))
			) >= 4
			and state.board.get_entity_at(candidate).is_empty()
		):
			enemy_coord = (candidate as Array).duplicate()
			break
	_visual_assert(not enemy_coord.is_empty(), "撤离世界响应视觉状态必须存在远端敌方落点")
	if enemy_coord.is_empty():
		return
	var enemy: Resource = Config.enemies["mx_cache_hound"]
	var entity := {
		"id": "visual-extraction-hound",
		"enemy_id": "mx_cache_hound",
		"coord": enemy_coord.duplicate(),
		"turn_order": 0,
		"behavior": "chase",
		"state": "chase",
		"move_interval": int(enemy.move_interval),
		"vision_range": int(enemy.vision_range),
		"map_on_contact": str(enemy.map_on_contact),
		"guard_coord": enemy_coord.duplicate(),
		"last_known_coord": player_coord.duplicate(),
		"memory_expire_tick": int(state.world_tick) + 4,
		"patrol_route": [enemy_coord.duplicate()],
		"patrol_index": 0,
		"carried_loot": {},
		"spawned_at_tick": 0,
		"last_acted_tick": -1,
		"next_action_tick": int(state.world_tick) + 1,
		"next_coord": enemy_coord.duplicate(),
		"hidden": false,
	}
	state.board.entities.append(entity)
	var cell_index: int = state.board.get_cell_index(enemy_coord)
	state.board.cells[cell_index]["occupied_entity_id"] = str(entity.id)


func _find_interaction_action(screen: Node, kind: String, action_id: String) -> int:
	for index in screen.interaction_actions.size():
		var action: Dictionary = screen.interaction_actions[index]
		if str(action.get("kind", "")) == kind and str(action.get("action", "")) == action_id:
			return index
	return -1


func _build_screen(target: String) -> Node:
	match target:
		"menu":
			return (load("res://src/ui/screens/menu.tscn") as PackedScene).instantiate()
		"world":
			GameState.current_world_id = "meme_extraction"
			if interaction_state == "resume":
				GameState.start_extraction_run(
					9272701,
					0,
					"record",
					"mx_contract_samples",
					"VISUAL"
				)
				GameState.extraction_run_state.world_tick = 3
			return (load("res://src/ui/screens/world_select.tscn") as PackedScene).instantiate()
		"prep":
			GameState.current_world_id = "meme_extraction"
			return (load("res://src/ui/screens/extraction_prep.tscn") as PackedScene).instantiate()
		"map":
			var map_seed := 524287 if interaction_state == "enemy_cluster" else 9272701
			GameState.start_extraction_run(map_seed, 0, "record", "mx_contract_samples", "VISUAL")
			return (load("res://src/ui/screens/extraction_map.tscn") as PackedScene).instantiate()
		"battle":
			var battle_protocol := "trending"
			if interaction_state.begins_with("skill_pity"):
				battle_protocol = "pity"
			elif interaction_state.begins_with("skill_record"):
				battle_protocol = "record"
			GameState.start_extraction_run(9272702, 1, battle_protocol, "mx_contract_elite", "VISUAL", 1)
			GameState.current_world_id = "meme_extraction"
			GameState.player_major_id = "mimo_extraction"
			GameState.player_stats["current_enemy_id"] = "mx_red_executor"
			GameState.extraction_run_state.encounter = {
				"schema_version": 1,
				"encounter_id": "visual-battle",
				"enemy_entity_id": "visual-red-executor",
				"enemy_id": "mx_red_executor",
				"contact_type": "extraction_contest",
				"source_coord": [5, 5],
				"player_initiated": false,
				"world_tick_paid": true,
				"state": "in_battle",
				"metadata": {},
			}
			return (load("res://src/ui/screens/battle.tscn") as PackedScene).instantiate()
		"summary":
			var state: Variant = ExtractionRunStateScript.create(
				9272703,
				0,
				"pity",
				"mx_contract_samples",
				"visual-summary"
			)
			var failed := interaction_state == "failure"
			state.extraction["status"] = "failed" if failed else "complete"
			state.extraction["method"] = "" if failed else "stable"
			state.world_tick = 24
			state.contract["completed"] = not failed
			if interaction_state == "loaded":
				state.inventory["local_gold"] = 64
				state.contract = {
					"id": "mx_contract_samples",
					"completed": true,
					"reward": Config.contracts["mx_contract_samples"].get(
						"reward", {}
					).duplicate(true),
				}
				for reward in [
					{
						"catalog": "samples",
						"content_id": "mx_meme_sample",
						"name": "模因样本",
						"quantity": 3,
						"stack_limit": 3,
						"slots": 1,
						"value": 18,
					},
					{
						"catalog": "equipment",
						"content_id": "mx_buffer_vest",
						"name": "缓冲护衣",
						"slots": 1,
						"value": 60,
					},
					{
						"catalog": "pets",
						"content_id": "mx_pet_path_moth",
						"name": "寻径蛾核心",
						"slots": 2,
						"value": 90,
					},
				]:
					_visual_assert(
						bool(ExtractionCargoSystemScript.add_reward(state, reward).get("added", false)),
						"满载结算视觉样本必须成功写入货物"
					)
			if failed:
				state.inventory["run_metrics"]["battles_started"] = 1
				state.inventory["run_metrics"]["last_battle_enemy_id"] = "mx_cache_hound"
				state.inventory["run_metrics"]["last_battle_victory"] = false
			GameState.current_world_id = "meme_extraction"
			GameState.extraction_run_state = state
			return (load("res://src/ui/screens/extraction_summary.tscn") as PackedScene).instantiate()
		"progression":
			_prepare_meta_visual_profile()
			return (load("res://src/ui/screens/meta_progression.tscn") as PackedScene).instantiate()
		"achievements":
			_prepare_meta_visual_profile()
			return (load("res://src/ui/screens/achievements.tscn") as PackedScene).instantiate()
		"settings":
			return (load("res://src/ui/screens/settings.tscn") as PackedScene).instantiate()
	return null


func _prepare_meta_visual_profile() -> void:
	MetaProgression.reset_profile()
	var snapshot := MetaProgression.create_profile_snapshot()
	var profile := ExtractionMetaProfileScript.create_profile()
	profile["recovery_credits"] = 320
	profile["meme_samples"] = 9
	profile["account_xp"] = 245
	profile["warehouse"] = [
		{
			"instance_id": "mxgear:000001:mx_calibration_lens",
			"equipment_id": "mx_calibration_lens",
			"durability": 5,
			"max_durability": 5,
			"insured": true,
			"acquired_run_id": "visual-success-1",
		},
	]
	profile["blueprint_ids"] = ["mx_calibration_lens"]
	profile["equipped_instance_ids"] = {"combat_protocol": "mxgear:000001:mx_calibration_lens"}
	profile["owned_pet_ids"] = ["mx_pet_path_moth"]
	profile["active_pet_id"] = "mx_pet_path_moth"
	profile["settlements"] = {
		"visual-success-1": {
			"success": true, "method": "fast", "credits_gain": 120,
			"samples_gain": 6, "account_xp_gain": 35, "settled_at": 3,
		},
		"visual-success-2": {
			"success": true, "method": "stable", "credits_gain": 95,
			"samples_gain": 3, "account_xp_gain": 30, "settled_at": 2,
		},
		"visual-failed": {
			"success": false, "method": "", "credits_gain": 0,
			"samples_gain": 0, "account_xp_gain": 5, "settled_at": 1,
		},
	}
	snapshot["extraction_profile"] = profile
	_visual_assert(MetaProgression.restore_profile_snapshot(snapshot), "视觉回归局外档案必须可恢复")


func _validate_layout(screen: Node) -> void:
	var root_control := screen as Control
	_visual_assert(root_control != null, "视觉回归根节点必须是Control")
	var viewport_size := get_viewport().get_visible_rect().size
	_visual_assert(root_control.size.x >= viewport_size.x - 1.0, "界面未覆盖视口宽度")
	_visual_assert(root_control.size.y >= viewport_size.y - 1.0, "界面未覆盖视口高度")
	var critical_paths := {
		"menu": ["MenuSidebar", "MajorCallout"],
		"world": ["SelectorPanel"],
		"prep": ["Center"],
		"map": [
			"Margin/VBox/Content/LeftColumn/BoardPanel",
			"Margin/VBox/Content/SidePanel",
			"Margin/VBox/Content/LeftColumn/Footer",
		],
		"battle": ["TopBar", "ExtractionHUD", "CompactCombatHUD", "HandContainer", "ActionPanel"],
		"summary": ["Margin/VBox/Header", "Margin/VBox/DetailRow", "Margin/VBox/Actions"],
		"progression": ["Header", "Content/TalentsPanel", "Content/EquipmentPanel", "Content/UpgradesPanel"],
		"achievements": ["Header", "Tabs", "ListPanel", "DetailPanel"],
		"settings": ["SettingsPanel", "TitleLabel", "VBoxContainer", "VBoxContainer/Actions"],
	}
	for path in critical_paths.get(screen_id, []):
		var control := screen.get_node_or_null(path) as Control
		_visual_assert(control != null and control.visible, "关键视觉节点缺失: %s/%s" % [screen_id, path])
		var rect := control.get_global_rect()
		_visual_assert(rect.size.x > 0.0 and rect.size.y > 0.0, "关键视觉节点尺寸为0: %s" % path)
		_visual_assert(rect.position.x < viewport_size.x and rect.position.y < viewport_size.y, "关键视觉节点完全超出视口: %s" % path)
	if screen_id == "battle":
		var intent_badge := screen._enemy_intent_badge as PanelContainer
		var intent_value := screen._enemy_intent_value as Label
		var intent_detail := screen._enemy_intent_detail as Label
		var intent_hint := screen._enemy_intent_hint as Label
		var decision_ribbon := screen.get_node_or_null("DecisionRibbon") as PanelContainer
		var decision_label := screen.get_node_or_null("DecisionRibbon/VBox/StateLabel") as Label
		var decision_steps := screen.get_node_or_null("DecisionRibbon/VBox/TurnSteps") as HBoxContainer
		var intent_step := screen.get_node_or_null("DecisionRibbon/VBox/TurnSteps/IntentStep") as Label
		var play_step := screen.get_node_or_null("DecisionRibbon/VBox/TurnSteps/PlayStep") as Label
		var end_step := screen.get_node_or_null("DecisionRibbon/VBox/TurnSteps/EndStep") as Label
		_visual_assert(intent_badge != null and intent_badge.size.x >= 240.0, "敌方意图必须是可阅读的信息卡而非纯图标")
		_visual_assert(intent_badge.size.y <= 92.0, "720p敌方意图卡不得占用超过92px垂直战斗空间")
		_visual_assert(intent_value != null and not intent_value.text.is_empty(), "敌方意图必须显示行动名称")
		_visual_assert(intent_detail != null and not intent_detail.text.is_empty(), "敌方意图必须直接显示效果，不得只放在提示框")
		_visual_assert(intent_detail.get_theme_font_size("font_size") >= 12, "720p敌方意图正文不得低于12px")
		_visual_assert(intent_hint != null and not intent_hint.text.is_empty(), "敌方意图必须显示应对建议或风险")
		var visible_intent_preview: Dictionary = screen._battle.get_enemy_intent_preview()
		_visual_assert(not intent_hint.visible, "意图卡必须保持三行紧凑结构，避免压缩战斗舞台")
		if bool(visible_intent_preview.get("is_attack", false)):
			_visual_assert(
				str(visible_intent_preview.get("incoming_damage", -1)) in intent_value.text,
				"敌方意图卡必须显示实际伤害，不能只显示基础动作文案"
			)
			_visual_assert("♥" in intent_detail.text or "生命无损" in intent_detail.text, "攻击意图必须直接显示生命结算")
		_visual_assert(decision_ribbon != null and decision_ribbon.visible, "远征战斗必须常驻显示当前行动步骤")
		_visual_assert(decision_label != null and not decision_label.text.is_empty(), "远征战斗必须说明当前行动")
		_visual_assert(
			decision_label.get_theme_font_size("font_size") >= 14,
			"720p中央行动说明属于必读正文，不得低于14px"
		)
		_visual_assert(decision_steps != null and decision_steps.visible, "远征战斗必须显示看意图、出牌、结束三步动作链")
		_visual_assert(intent_step != null and "01" in intent_step.text and "意图" in intent_step.text, "第一步必须提示查看敌方意图")
		_visual_assert(play_step != null and "02" in play_step.text and "出牌" in play_step.text, "第二步必须提示出牌")
		_visual_assert(end_step != null and "03" in end_step.text and "结束" in end_step.text, "第三步必须提示结束回合")
		_visual_assert(
			intent_step.get_theme_font_size("font_size") >= 12
			and play_step.get_theme_font_size("font_size") >= 12
			and end_step.get_theme_font_size("font_size") >= 12,
			"720p三步行动标签不得低于12px"
		)
		if interaction_state.is_empty():
			var encounter_context := screen.get_node_or_null("EncounterContext") as PanelContainer
			var encounter_context_title := screen.get_node_or_null(
				"EncounterContext/Margin/VBox/Title"
			) as Label
			var encounter_context_body := screen.get_node_or_null(
				"EncounterContext/Margin/VBox/Body"
			) as Label
			_visual_assert(
				encounter_context != null and encounter_context.visible,
				"首次接战必须实际显示地图到战斗的规则衔接，不能只把教学标记为已读"
			)
			_visual_assert(
				encounter_context_title != null
				and "+0 Tick" in encounter_context_title.text
				and encounter_context_body != null
				and "胜利" in encounter_context_body.text
				and "红色棋子" in encounter_context_body.text,
				"首次接战规则条必须说明时间成本和胜利后的地图结果"
			)
			_visual_assert(
				encounter_context_body != null
				and encounter_context_body.get_theme_font_size("font_size") >= 12,
				"720p首次接战规则正文不得低于12px"
			)
			_visual_assert(
				encounter_context != null
				and encounter_context.mouse_filter == Control.MOUSE_FILTER_IGNORE
				and not encounter_context.get_global_rect().intersects(decision_ribbon.get_global_rect())
				and not encounter_context.get_global_rect().intersects(intent_badge.get_global_rect()),
				"首次接战规则条不得阻挡输入或遮挡行动步骤与敌方意图"
			)
			var focus_owner := screen.get_viewport().gui_get_focus_owner() as Control
			_visual_assert(focus_owner != null and screen.hand_container.is_ancestor_of(focus_owner), "战斗首帧必须聚焦一张可打出的手牌")
			var focused_index := int(focus_owner.get("card_index"))
			_visual_assert(focused_index == screen._preferred_card_focus_index(), "战斗首帧必须优先聚焦推荐且可支付的手牌")
			_visual_assert(
				"单击 / 确认" in decision_label.text
					and "拖向敌人" in decision_label.text
					and "本回合目标" in decision_label.text,
				"聚焦推荐牌后必须同时说明鼠标/确认操作与选择原因"
			)
			_visual_assert(focus_owner.focus_neighbor_bottom == screen.end_turn_button.get_path(), "手牌必须能向下导航到结束回合")
			for card_view in screen.hand_container.get_children():
				var archetype_label := card_view.get_node_or_null("Margin/VBox/MetaRow/MajorLabel") as Label
				var rarity_label := card_view.get_node_or_null("Margin/VBox/MetaRow/RarityLabel") as Label
				var description_label := card_view.get_node_or_null("Margin/VBox/DescLabel") as Label
				_visual_assert(
					archetype_label != null
					and not ["common", "fate", "script", "trending"].any(
						func(token: String) -> bool: return token in archetype_label.text
					),
					"卡牌顶部不得显示内部英文流派 ID"
				)
				_visual_assert(
					archetype_label.get_theme_font_size("font_size") >= 12
					and rarity_label != null
					and rarity_label.get_theme_font_size("font_size") >= 12,
					"卡牌流派与稀有度元数据不得低于12px"
				)
				_visual_assert(
					description_label != null
					and description_label.get_theme_font_size("font_size") >= 14,
					"720p卡牌效果是出牌决策正文，不得低于14px"
				)
		_visual_assert(not intent_badge.get_global_rect().intersects(decision_ribbon.get_global_rect()), "意图卡与行动引导不得互相遮挡")
		var battle_reference_size := Vector2(1280.0, 720.0)
		var expected_canvas_offset := Vector2(
			maxf(0.0, (root_control.size.x - battle_reference_size.x) * 0.5),
			maxf(0.0, root_control.size.y - battle_reference_size.y)
		)
		var arena := screen.get_node_or_null("Arena") as Control
		var bottom_shade := screen.get_node_or_null("BottomShade") as Control
		var deck_panel := screen.get_node_or_null("DeckPanel") as Control
		var action_panel := screen.get_node_or_null("ActionPanel") as Control
		var skill_button := screen.get_node_or_null("ActionPanel/VBox/SkillButton") as Button
		_visual_assert(
			arena != null
			and absf(arena.position.x - expected_canvas_offset.x) <= 0.1
			and absf(arena.size.x - battle_reference_size.x) <= 0.1,
			"宽屏战斗必须把1280逻辑战斗画布居中，不得固定贴在左侧"
		)
		_visual_assert(
			bottom_shade != null
			and absf(bottom_shade.get_rect().end.y - root_control.size.y) <= 0.1,
			"战斗底部对比遮罩必须覆盖到真实视口底边"
		)
		_visual_assert(
			deck_panel != null
			and action_panel != null
			and absf(deck_panel.get_rect().end.y - (root_control.size.y - 12.0)) <= 0.1
			and absf(action_panel.get_rect().end.y - (root_control.size.y - 12.0)) <= 0.1
			and absf(screen.hand_container.get_rect().end.y - (root_control.size.y - 12.0)) <= 0.1,
			"增高屏幕必须把牌组、手牌与回合操作锚定在底部安全区"
		)
		_visual_assert(skill_button != null and skill_button.size.x >= 158.0 and skill_button.size.y >= 58.0, "主动技能必须使用可扫读的双行操作尺寸")
		_visual_assert(skill_button.get_theme_font_size("font_size") >= 12, "主动技能的成本与状态正文不得低于12px")
		_visual_assert("话题引爆" in skill_button.text or "概率校准" in skill_button.text or "执行脚本" in skill_button.text, "主动技能按钮必须直接显示协议技能名")
		_visual_assert(not action_panel.get_global_rect().intersects(screen.hand_container.get_global_rect()), "加宽主动技能面板不得挤压或覆盖手牌")
		_visual_assert(
			skill_button.focus_neighbor_bottom == screen.end_turn_button.get_path()
			and screen.end_turn_button.focus_neighbor_top == skill_button.get_path(),
			"主动技能与结束回合必须形成显式双向键盘/手柄焦点链"
		)
		if interaction_state.is_empty():
			_visual_assert(skill_button.disabled, "默认0热度时话题引爆必须真实禁用")
			_visual_assert("热度 0/10" in skill_button.text and "消耗 5" in skill_button.text and "差 5" in skill_button.text, "默认战斗首帧必须直接显示话题引爆的当前热度、成本与缺口")
			_visual_assert("还差 5 热度" in skill_button.tooltip_text, "默认战斗首帧必须解释技能为何不可用")
	elif screen_id == "world":
		var world_card: Node = (
			screen._primary_entries.get_child(0)
			if screen._primary_entries != null
				and screen._primary_entries.get_child_count() > 0
			else null
		)
		var primary_action := (
			world_card.find_child("PrimaryAction", true, false) as Button
			if world_card != null
			else null
		)
		_visual_assert(world_card != null and primary_action != null, "世界档案必须提供模因远征主操作")
		if interaction_state == "resume":
			_visual_assert(
				primary_action.theme_type_variation == &"PrimaryButton",
				"已有检查点时，继续当前远征必须是中枢唯一金色主操作"
			)
		else:
			_visual_assert(
				primary_action.text.contains("进入远征")
					and not primary_action.text.contains("继续"),
				"没有检查点时，中枢必须进入行前整备，不能伪装成续玩"
			)
	elif screen_id == "map":
		_visual_assert(
			screen.back_button.text.contains("保存")
				and screen.back_button.text.contains("返回")
				and screen.back_button.tooltip_text.contains("检查点")
				and screen.back_button.tooltip_text.contains("不算撤离"),
			"地图安全停点必须明确保存进度，并说明返回不等于撤离或战败"
		)
		var board_view := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView"
		)
		_visual_assert(board_view != null and board_view._unresolved_node_glyph() == "?", "所有未解析地图节点必须共享问号语义")
		_visual_assert(board_view.NODE_RADIUS_UNKNOWN >= 14.5, "未知节点必须达到可扫读尺寸，不得退回漂浮小点")
		_visual_assert(board_view.NODE_RADIUS_REVEALED >= 18.0, "已解码节点必须明显大于未知节点")
		var region_segments: Array[Rect2] = board_view._region_segment_rects()
		_visual_assert(region_segments.size() == 3, "地图顶部必须保持三段被动区域深度标尺")
		_visual_assert(board_view._coord_at_position(Vector2(32, 32)).is_empty(), "区域标尺点击不得误选节点")
		_visual_assert(
			"左键拖动" in board_view._mobility_legend_text()
			and "滚轮缩放" in board_view._mobility_legend_text()
			and "灰线" in board_view._mobility_legend_text()
			and "红棋" in board_view._mobility_legend_text()
			and "Tick" in board_view._mobility_legend_text(),
			"地图图例必须同时解释拖拽缩放、固定路线与会行动的敌方棋子"
		)
		board_view._refresh_displayed_coord_keys()
		_visual_assert(
			board_view.displayed_coord_keys.size() >= 24
			and board_view.displayed_coord_keys.size() <= 44,
			"地图首屏必须维持24—44个有决策价值的稀疏节点"
		)
		_visual_assert(
			"macro_route" in GameState.extraction_run_state.board.get_cell(
				GameState.extraction_run_state.player.get("coord", [])
			).get("terrain_tags", []),
			"玩家必须从可见宏观航路开始"
		)
		var objective_detail := screen.get_node_or_null(
			"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon/Margin/Row/Copy/Detail"
		) as Label
		_visual_assert(objective_detail != null and objective_detail.get_theme_font_size("font_size") >= 12, "720p地图行动说明不得低于12px")
		var mission_rail := screen.get_node_or_null("Margin/VBox/Content/LeftColumn/MissionRail") as PanelContainer
		_visual_assert(mission_rail != null and mission_rail.visible, "地图必须常驻显示三段远征主线")
		_visual_assert(screen.mission_stage_panels.size() == 3, "宏观目标轨必须固定显示三个阶段")
		_visual_assert(screen.mission_stage_titles[0].get_theme_font_size("font_size") >= 13, "阶段标题不得低于13px")
		for stage_detail in screen.mission_stage_details:
			_visual_assert(
				stage_detail.get_theme_font_size("font_size") >= 12,
				"720p主线阶段的Tick、距离与倒计时细节不得低于12px"
			)
		_visual_assert(
			screen.mission_stage_panels[0].get_global_rect().end.x
				< screen.mission_stage_panels[1].get_global_rect().position.x
			and screen.mission_stage_panels[1].get_global_rect().end.x
				< screen.mission_stage_panels[2].get_global_rect().position.x,
			"三个主线阶段不得在窄屏堆叠或重叠"
		)
		_visual_assert(screen.contract_state.get_line_count() >= 2, "可选合同必须与主线阶段分栏显示")
		if not screen.dossier_known and screen.route_shortlist_panel.visible:
			_visual_assert(screen.dossier_image.is_visible_in_tree(), "等待选路档案必须显示实时区域扫描影像")
			_visual_assert(screen.dossier_image_title.text.contains("当前区域"), "首帧档案影像必须说明自身是区域扫描")
			_visual_assert(
				screen.dossier_image.texture.resource_path == ArtCatalog.declared_path(
					PackedStringArray(["backgrounds", "map"])
				),
				"首帧区域扫描必须复用当前地图美术"
			)
			var dossier_fill_ratio: float = float(
				screen.movement_rail.get_global_rect().end.y
				- screen.dossier_panel.get_global_rect().position.y
			) / maxf(1.0, float(screen.dossier_panel.get_global_rect().size.y))
			_visual_assert(dossier_fill_ratio >= 0.72, "等待选路档案的有效内容必须覆盖至少72%纸面高度")
		_visual_assert(screen.dossier_meta != null and screen.dossier_meta.get_theme_font_size("font_size") >= 12, "节点代价必须以至少12px直接显示")
		if screen.dossier_known:
			_visual_assert(screen.dossier_decision_outcome != null and screen.dossier_decision_outcome.visible, "选中节点后必须常驻显示预计结果")
			_visual_assert(screen.dossier_decision_outcome.get_theme_font_size("font_size") >= 12, "预计结果摘要不得低于12px")
			var dossier_image_frame := screen.dossier_image.get_parent() as Control
			_visual_assert(
				dossier_image_frame != null
				and dossier_image_frame.get_parent() == screen.dossier_decision_outcome.get_parent()
				and screen.dossier_decision_outcome.get_index() < dossier_image_frame.get_index(),
				"预计结果必须位于档案大图之前"
			)
			if screen.dossier_image.is_visible_in_tree():
				_visual_assert(
					screen.dossier_decision_outcome.get_global_rect().end.y
						<= screen.dossier_image.get_global_rect().position.y,
					"可见大图不得上移遮挡预计结果"
				)
		_visual_assert(screen.dossier_section != null and screen.dossier_section.get_theme_font_size("font_size") >= 12, "节点档案正文不得低于12px")
		_visual_assert(screen.dossier_category != null and screen.dossier_category.get_theme_font_size("font_size") >= 12, "节点档案分类标签不得低于12px")
		_visual_assert(screen.dossier_route != null and screen.dossier_route.get_theme_font_size("font_size") >= 12, "路线预览标题不得低于12px")
		_visual_assert(screen.dossier_route_comparison != null and screen.dossier_route_comparison.get_theme_font_size("font_size") >= 12, "替代路线摘要不得低于12px")
		_visual_assert(screen.dossier_route_from.get_parent().get_child_count() == 3, "路线预览只允许显示真实起点、连线和目标")
		_visual_assert(screen.dossier_reward_title != null and screen.dossier_reward_title.get_theme_font_size("font_size") >= 12, "节点产出标题不得低于12px")
		for reward_index in screen.dossier_loot_frames.size():
			if not screen.dossier_loot_frames[reward_index].visible:
				continue
			_visual_assert(screen.dossier_loot_labels[reward_index].get_theme_font_size("font_size") >= 11, "节点产出标签不得使用不可读微缩字")
		_visual_assert(screen.focus_route_coords.size() <= screen.FOCUS_ROUTE_LIMIT, "地图不得同时强高亮超过三个重点候选")
		if screen._action_feedback_sequence_active:
			_visual_assert(
				board_view.focus_reachable_coord_keys.is_empty()
				and board_view.focus_reachable_coord_order.is_empty(),
				"行动反馈期间必须暂隐A—C候选，避免与移动回放争抢视线"
			)
		else:
			_visual_assert(
				board_view.focus_reachable_coord_keys.size() == screen.focus_route_coords.size(),
				"棋盘强高亮数量必须与流程候选清单一致"
			)
			_visual_assert(
				board_view.focus_reachable_coord_order == screen.focus_route_coords,
				"地图A—C候选标签顺序必须与路线评分顺序一致"
			)
		_visual_assert(screen.dossier_meta.get_line_count() >= 2, "距离、AP、Tick与噪声必须拆行显示，避免横向挤压")
		if bool(screen.current_preview.get("valid", false)) and not screen._action_feedback_sequence_active:
			_visual_assert(screen.dossier_risk.visible, "合法路线必须在档案标题下显示世界响应预演")
			_visual_assert(
				"敌方" in screen.dossier_risk.text
				or "接战" in screen.dossier_risk.text
				or "伏击" in screen.dossier_risk.text,
				"世界响应条必须用具体敌方后果替代抽象风险"
			)
			_visual_assert(
				"敌方" in objective_detail.text
				or "接战" in objective_detail.text
				or "伏击" in objective_detail.text,
				"地图中央确认步骤必须同步移动后的敌方后果"
			)
		var help := screen.side_scroll.get_node_or_null("SideMargin/SideVBox/Help") as Label
		var action_dock := screen.dossier_action_dock as PanelContainer
		var action_button := screen.dossier_enter_button as Button
		_visual_assert(action_dock != null and action_dock.visible, "地图节点主操作必须常驻在独立行动坞")
		_visual_assert(
			action_button != null and not screen.side_scroll.is_ancestor_of(action_button),
			"地图节点主操作不得随档案内容滚动"
		)
		var action_rect: Rect2 = action_button.get_global_rect()
		var side_rect: Rect2 = screen.side_panel.get_global_rect()
		var visible_action_rect: Rect2 = action_rect.intersection(side_rect)
		_visual_assert(
			visible_action_rect.size.x >= action_rect.size.x - 1.0
			and visible_action_rect.size.y >= action_rect.size.y - 1.0,
			"地图节点主操作必须完整显示在右侧栏内"
		)
		_visual_assert(action_rect.size.y >= 50.0, "地图节点主操作点击目标不得低于50px")
		_visual_assert(
			screen.side_scroll.get_global_rect().end.y <= action_dock.get_global_rect().position.y + 1.0,
			"滚动档案与固定行动坞不得重叠"
		)
		var side_scrollbar := screen.side_scroll.get_v_scroll_bar() as VScrollBar
		var scrollbar_grabber := (
			side_scrollbar.get_theme_stylebox("grabber") as StyleBoxFlat
			if side_scrollbar != null
			else null
		)
		_visual_assert(
			scrollbar_grabber != null
			and scrollbar_grabber.bg_color.g > scrollbar_grabber.bg_color.r * 2.0,
			"地图档案滚动条必须使用橙色数据海主题，不能显示引擎默认灰条"
		)
		_visual_assert(help != null and "再次确认进入" in help.text, "键盘帮助必须说明第二次确认可直接进入节点")
		var first_move_guided: bool = bool(screen._is_first_move_guided())
		_visual_assert(screen.movement_buttons[0].visible, "首次行动必须保留基础移动")
		_visual_assert(screen.movement_title_label != null, "地图必须显示移动协议阶段标题")
		_visual_assert(screen.movement_title_label.get_theme_font_size("font_size") >= 12, "移动协议标题不得低于12px")
		_visual_assert(("首次行动" in screen.movement_title_label.text) == first_move_guided, "移动标题必须反映渐进解锁状态")
		if first_move_guided:
			_visual_assert(
				screen.movement_buttons[0].disabled
				and screen.movement_buttons[0].focus_mode == Control.FOCUS_NONE,
				"首次只有一种移动方式时必须显示为状态条，不得伪装成可执行主按钮"
			)
			_visual_assert(
				"移动方式" in screen.movement_buttons[0].text
				and "自动启用" in screen.movement_buttons[0].text,
				"首次移动状态条必须说明基础协议已自动启用"
			)
		for index in screen.movement_buttons.size():
			var movement_button := screen.movement_buttons[index] as Button
			var expected_movement_visible: bool = (
				index == 0
				or (
					not first_move_guided
					and screen._movement_item_count(str(screen.MOVEMENT_IDS[index])) > 0
				)
			)
			_visual_assert(movement_button.visible == expected_movement_visible, "高级移动只能在持有对应道具时显示")
			if not movement_button.visible:
				continue
			_visual_assert(movement_button.get_theme_font_size("font_size") >= 12, "移动协议标签不得低于12px")
			_visual_assert(movement_button.size.y >= 40.0, "PC地图移动协议双行点击目标不得低于40px")
			_visual_assert("\n" in movement_button.text, "移动协议必须用第二行持续展示关键规则")
			_visual_assert("AP" in movement_button.tooltip_text and "Tick" in movement_button.tooltip_text and "噪声" in movement_button.tooltip_text, "移动协议悬浮说明必须展示完整行动成本")
		_visual_assert("行动力" in screen.state_label.text and "追猎" in screen.state_label.text, "地图主HUD必须直接显示行动力与全局追猎")
		_visual_assert(not screen.support_button.visible, "没有道具或元精时不得显示空支援按钮")
		if interaction_state.is_empty():
			_visual_assert(screen.current_preview.is_empty(), "地图首帧不得替玩家自动选择路线")
			_visual_assert(not screen.dossier_known, "地图首帧档案必须等待玩家选择")
			_visual_assert(screen.objective_step.text == "步骤 1/2", "地图首帧必须先教玩家选择节点")
			_visual_assert(screen.dossier_enter_button.disabled, "选择节点前进入按钮必须禁用")
			_visual_assert(screen.dossier_enter_button.text == "先选择橙色节点", "等待态按钮必须说明第一步")
			var risk_summaries := {}
			for shortlist_index in screen.route_shortlist_buttons.size():
				if not screen.route_shortlist_buttons[shortlist_index].visible:
					continue
				var risk_label := screen.route_shortlist_risks[shortlist_index] as Label
				var risk_style := risk_label.get_theme_stylebox("normal") as StyleBoxFlat
				_visual_assert(
					"\n" in risk_label.text
					and risk_style != null
					and risk_style.bg_color.a >= 0.9,
					"首帧每条路线必须用两行风险卡同时展示等级与具体原因"
				)
				risk_summaries[risk_label.text] = true
			_visual_assert(
				risk_summaries.size() >= 2,
				"首帧A—C存在不同敌距时不得全部压成同一个风险摘要"
			)
		if interaction_state == "tutorial":
			_visual_assert(screen.current_preview.is_empty(), "首次移动教学出现时不得自动预览下一段路线")
			_visual_assert(not screen.dossier_known, "首次移动教学必须等待玩家重新选择节点")
			_visual_assert(screen.objective_step.text == "步骤 1/2", "首次移动后必须重新显示选点步骤")
			_visual_assert(screen.dossier_enter_button.disabled, "首次移动后不得开放连续确认自动赶路")
			var tutorial_rect: Rect2 = screen.tutorial_panel.get_global_rect()
			var scroll_rect: Rect2 = screen.side_scroll.get_global_rect()
			var visible_tutorial := tutorial_rect.intersection(scroll_rect)
			_visual_assert(visible_tutorial.size.y >= tutorial_rect.size.y - 4.0, "渐进教学卡出现后必须完整滚入右侧可视区域")
			var dossier_title_rect: Rect2 = screen.dossier_title.get_global_rect()
			var visible_dossier_title := dossier_title_rect.intersection(scroll_rect)
			_visual_assert(
				visible_dossier_title.size.y >= dossier_title_rect.size.y - 2.0,
				"渐进教学出现后仍必须完整保留节点档案标题"
			)
			_visual_assert(screen.side_scroll.scroll_vertical == 0, "渐进教学不得把整张节点档案滚出顶部")
			var keep_tutorial_image: bool = float(screen.size.y) >= 800.0
			for optional_section in screen.dossier_optional_sections:
				var should_be_visible: bool = (
					keep_tutorial_image
					and optional_section in screen.dossier_tutorial_image_sections
				)
				_visual_assert(
					optional_section.visible == should_be_visible,
					"教学专注态必须按分辨率收束次要档案段落"
				)
			_visual_assert(
				"可边看边行动" in screen.tutorial_title.text,
				"地图渐进教学必须明确说明它不是阻塞弹窗"
			)
			_visual_assert(board_view.has_focus(), "地图渐进教学出现后不得抢走棋盘焦点")
			_visual_assert(not screen._is_map_action_blocked(), "右侧渐进教学不得阻塞地图选择与移动")
	elif screen_id == "prep":
		var prep_center := screen.get_node_or_null("Center") as PanelContainer
		var subtitle := screen.get_node_or_null("Center/Margin/VBox/Subtitle") as Label
		var protocol_step := screen.get_node_or_null("Center/Margin/VBox/ProtocolStep") as Label
		var config_step := screen.get_node_or_null("Center/Margin/VBox/ConfigStep") as Label
		var protocol_detail := screen.get_node_or_null("Center/Margin/VBox/ProtocolDetail") as Label
		var advanced_button := screen.get_node_or_null("Center/Margin/VBox/RunConfig/AdvancedButton") as Button
		var seed_edit := screen.get_node_or_null("Center/Margin/VBox/RunConfig/Seed") as LineEdit
		var tester_edit := screen.get_node_or_null("Center/Margin/VBox/RunConfig/Tester") as LineEdit
		var armory_button := screen.get_node_or_null("Center/Margin/VBox/Actions/ArmoryButton") as Button
		_visual_assert(prep_center != null and prep_center.size.x >= 1080.0 and prep_center.size.y >= 600.0, "行前整备必须使用正式出征规划画布，不得继续缩成小型设置弹窗")
		_visual_assert(
			prep_center != null
			and prep_center.global_position.x >= 8.0
			and prep_center.global_position.y >= 8.0
			and prep_center.global_position.x + prep_center.size.x * prep_center.scale.x <= screen.size.x - 8.0
			and prep_center.global_position.y + prep_center.size.y * prep_center.scale.y <= screen.size.y - 8.0,
			"行前整备规划画布在窄窗口中不得被屏幕边缘裁切"
		)
		_visual_assert(subtitle != null and subtitle.visible and "第 1 步" in subtitle.text, "行前整备首帧必须说明第一步")
		_visual_assert("第 2 步" in subtitle.text and "开始远征" in subtitle.text, "行前整备必须一次展示完整两步流程")
		_visual_assert(protocol_step != null and "步骤 1/2" in protocol_step.text, "玩法协议必须拥有独立第一步标题")
		_visual_assert(config_step != null and "步骤 2/2" in config_step.text, "难度与合同必须拥有独立第二步标题")
		_visual_assert(protocol_detail != null and protocol_detail.get_line_count() >= 3 and protocol_detail.get_theme_font_size("font_size") >= 14, "协议说明必须以至少14px同时展示定位、地图效果与主动技能")
		for protocol_index in screen.protocol_buttons.size():
			var protocol_button: Button = screen.protocol_buttons[protocol_index]
			var protocol_art := protocol_button.get_node_or_null("Art") as TextureRect
			var protocol_state := protocol_button.get_node_or_null("State") as Label
			_visual_assert(protocol_button.size.x >= 300.0 and protocol_button.size.y >= 150.0, "协议必须显示为可浏览的玩法卡，不得退化成单行设置按钮")
			_visual_assert(protocol_art != null and protocol_art.texture != null, "每张协议卡必须接入已有协议徽记")
			_visual_assert(protocol_state != null and ("●" in protocol_state.text or "○" in protocol_state.text), "协议卡选中态必须同时使用形状与文字")
		_visual_assert(screen.start_button.size.x >= 188.0 and screen.start_button.size.y >= 48.0, "开始远征必须保持为整备页唯一的大型主操作")
		_visual_assert(
			armory_button != null
			and "可选" in armory_button.text
			and "直接开始" in armory_button.tooltip_text,
			"行前整备首帧必须明确仓库是可跳过的准备路径"
		)
		_visual_assert(advanced_button != null and advanced_button.visible, "种子与测试编号必须保留可发现的高级入口")
		_visual_assert(screen.protocol_buttons[0].focus_neighbor_right == screen.protocol_buttons[1].get_path(), "玩法选择必须支持横向焦点导航")
		_visual_assert(screen.protocol_buttons[0].focus_neighbor_bottom == screen.difficulty_option.get_path(), "玩法选择必须能向下进入配置")
		_visual_assert(screen.contract_option.focus_neighbor_bottom == screen.start_button.get_path(), "合同确认后必须能直接到达开始按钮")
		if interaction_state == "advanced":
			_visual_assert(seed_edit != null and seed_edit.visible, "展开高级设置后必须显示世界种子")
			_visual_assert(tester_edit != null and tester_edit.visible, "展开高级设置后必须显示记录编号")
		else:
			_visual_assert(seed_edit != null and not seed_edit.visible, "首帧不得用世界种子干扰核心选择")
			_visual_assert(tester_edit != null and not tester_edit.visible, "首帧不得显示外测记录编号")
	elif screen_id == "summary":
		var notice := screen.get_node_or_null("Margin/VBox/Notice") as Label
		var continue_button := screen.get_node_or_null("Margin/VBox/Actions/ContinueButton") as Button
		var armory_button := screen.get_node_or_null("Margin/VBox/Actions/ArmoryButton") as Button
		var gain_tiles := screen.get_node_or_null("Margin/VBox/GainPanel/Margin/VBox/Tiles") as HBoxContainer
		var contract_band := screen.get_node_or_null("Margin/VBox/Contract") as Label
		var run_band := screen.get_node_or_null("Margin/VBox/RunSummary") as Label
		var summary_content := screen.get_node_or_null("Margin/VBox") as VBoxContainer
		_visual_assert(
			summary_content != null
			and summary_content.get_global_rect().position.x >= 31.0
			and summary_content.get_global_rect().end.x <= screen.size.x - 31.0
			and summary_content.size.x <= 1181.0,
			"结算报告在4:3和超宽屏中必须保持安全边距与最大阅读宽度"
		)
		_visual_assert(gain_tiles != null and gain_tiles.get_child_count() == 3, "远征结算必须把信用、样本与经验拆成三张可扫读收益卡")
		if gain_tiles != null:
			for tile in gain_tiles.get_children():
				var value_label := tile.get_node_or_null("Margin/VBox/Value") as Label
				_visual_assert(
					value_label != null and value_label.get_theme_font_size("font_size") >= 24,
					"局外收益增量必须成为结算页第一视觉层级"
				)
		_visual_assert(not screen.run_label.text.begins_with("Run ") and "档案" in screen.run_label.text, "结算页不得把内部Run字段直接作为玩家主信息")
		if interaction_state == "loaded":
			_visual_assert(screen.cargo_label.get_line_count() >= 3, "满载结算必须逐项显示带出货物")
			_visual_assert(screen.gear_label.get_line_count() >= 3, "满载结算必须同时显示装备、蓝图与元精更新")
			_visual_assert(
				screen.cargo_label.get_global_rect().end.y
					<= screen.cargo_label.get_parent().get_global_rect().end.y
				and screen.gear_label.get_global_rect().end.y
					<= screen.gear_label.get_parent().get_global_rect().end.y,
				"满载结算多行内容不得溢出回顾卡"
			)
		else:
			_visual_assert(screen.cargo_label.get_line_count() >= 2 and "下局" in screen.cargo_label.text, "空货舱结算必须解释结果并给出下一局行动建议")
			_visual_assert(screen.gear_label.get_line_count() >= 2, "空装备结算必须使用完整空状态而不是一行占据大面板")
		_visual_assert(contract_band != null and contract_band.get_theme_font_size("font_size") >= 14, "合同结果必须成为独立可扫读状态带")
		_visual_assert(run_band != null and run_band.get_line_count() >= 3, "本局纪要必须按路线、战斗与构筑拆成三行")
		_visual_assert(notice != null and "下一步" in notice.text, "远征结算必须明确告诉玩家下一步")
		_visual_assert(notice != null and notice.get_theme_font_size("font_size") >= 14, "结算页下一步指引不得使用次要小字")
		_visual_assert(
			armory_button != null
			and armory_button.focus_neighbor_right == continue_button.get_path()
			and continue_button.focus_neighbor_left == armory_button.get_path(),
			"结算页两个后续动作必须支持显式横向焦点导航"
		)
		if interaction_state == "failure":
			_visual_assert("失联原因" in notice.text and "仓检犬" in notice.text, "战败结算必须显示可读的具体失败对象")
			_visual_assert(continue_button != null and "再试一次" in continue_button.text, "战败后必须提供明确快速重试入口")
