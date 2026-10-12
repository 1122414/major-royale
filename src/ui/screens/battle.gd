extends Control
## 战斗场景。

const CARD_VIEW_SCENE := preload("res://src/ui/widgets/card_view.tscn")
const STATUS_ICON_SCENE := preload("res://src/ui/widgets/status_icon.tscn")
const BattleHandLayout := preload("res://src/ui/widgets/battle_hand_layout.gd")
const RelicCatalog := preload("res://src/logic/relic.gd")
const PotionCatalog := preload("res://src/logic/potion.gd")
const ExtractionPressureSystem := preload("res://src/logic/extraction/pressure_system.gd")
const ExtractionTutorialSystem := preload("res://src/logic/extraction/tutorial_system.gd")
const CargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const BATTLE_REFERENCE_SIZE := Vector2(1280.0, 720.0)

@onready var enemy_name_label: Label = $EnemyPanel/VBoxContainer/EnemyNameLabel
@onready var enemy_hp_label: Label = $EnemyPanel/VBoxContainer/EnemyHPLabel
@onready var enemy_intent_label: Label = $EnemyPanel/VBoxContainer/EnemyIntentLabel
@onready var enemy_status_container: HBoxContainer = $EnemyPanel/VBoxContainer/EnemyStatusContainer
@onready var player_hp_label: Label = $PlayerPanel/VBoxContainer/PlayerHPLabel
@onready var player_spirit_label: Label = $PlayerPanel/VBoxContainer/PlayerSpiritLabel
@onready var energy_label: Label = $PlayerPanel/VBoxContainer/EnergyLabel
@onready var character_resource_label: Label = $PlayerPanel/VBoxContainer/CharacterResourceLabel
@onready var player_status_container: VBoxContainer = $BuffPanel/BuffCol/PlayerStatusContainer
@onready var hand_container: HBoxContainer = $HandContainer
@onready var end_turn_button: Button = $ActionPanel/VBox/EndTurnButton
@onready var skill_button: Button = $ActionPanel/VBox/SkillButton
@onready var potion_bar: HBoxContainer = $ActionPanel/VBox/PotionBar
@onready var message_label: Label = $MessageLabel
@onready var turn_label: Label = $TopBar/Margin/TopRow/TurnLabel
@onready var cargo_label: Label = $TopBar/Margin/TopRow/CargoLabel
@onready var battle_title: Label = $TopBar/Margin/TopRow/BattleTitle
@onready var player_title: Label = $TopBar/Margin/TopRow/PlayerTitle
@onready var pressure_label: Label = $TopBar/Margin/TopRow/PressureLabel
@onready var settings_button: Button = $TopBar/Margin/TopRow/SettingsButton
@onready var draw_pile_label: Label = $DeckPanel/VBox/DrawPileLabel
@onready var discard_pile_label: Label = $DeckPanel/VBox/DiscardPileLabel
@onready var deck_total_label: Label = $DeckPanel/VBox/DeckTotalLabel
@onready var relic_grid: GridContainer = $DeckPanel/VBox/RelicGrid
@onready var relic_toast: PanelContainer = $RelicToast
@onready var relic_toast_label: Label = $RelicToast/ToastLabel
@onready var relic_toast_timer: Timer = $RelicToastTimer
@onready var battle_stage: BattleStage = $Arena
@onready var ai_banner: PanelContainer = $AIBanner
@onready var ai_profile_panel: PanelContainer = $AIProfilePanel
@onready var ai_profile_body: Label = $AIProfilePanel/ProfileVBox/ProfileBody
@onready var ai_loot_preview: Label = $AIProfilePanel/ProfileVBox/LootPreview
@onready var ai_actions_panel: PanelContainer = $AIActionsPanel
@onready var ai_actions_list: VBoxContainer = $AIActionsPanel/ActionsVBox/ActionsList
@onready var ai_chat_bubble: PanelContainer = $AIChatBubble
@onready var ai_state_label: Label = $AIChatBubble/BubbleVBox/AIStateLabel
@onready var ai_bubble_text: Label = $AIChatBubble/BubbleVBox/BubbleText
@onready var ai_profile_title: Label = $AIProfilePanel/ProfileVBox/ProfileTitle
@onready var ai_profile_portrait: TextureRect = $AIProfilePanel/ProfileVBox/ProfilePortrait
@onready var ai_threat_label: Label = $AIProfilePanel/ProfileVBox/ThreatLabel
@onready var ai_adapt_label: Label = $AIProfilePanel/ProfileVBox/AdaptLabel
@onready var buff_panel: PanelContainer = $BuffPanel
@onready var defense_window: PanelContainer = $DefenseWindow
@onready var defense_title: Label = $DefenseWindow/Margin/VBox/Title
@onready var defense_countdown: Label = $DefenseWindow/Margin/VBox/CountdownLabel
@onready var defense_timing_bar: ProgressBar = $DefenseWindow/Margin/VBox/TimingBar
@onready var defense_left_button: Button = $DefenseWindow/Margin/VBox/LaneRow/LeftLaneButton
@onready var defense_center_button: Button = $DefenseWindow/Margin/VBox/LaneRow/CenterLaneButton
@onready var defense_right_button: Button = $DefenseWindow/Margin/VBox/LaneRow/RightLaneButton
@onready var defense_confirm_button: Button = $DefenseWindow/Margin/VBox/LaneRow/ConfirmButton
@onready var extraction_hud: Control = $ExtractionHUD
@onready var global_hunt_bar: ProgressBar = $ExtractionHUD/GlobalHuntBar
@onready var global_hunt_value: Label = $ExtractionHUD/GlobalHuntValue
@onready var combo_hunt_bar: ProgressBar = $ExtractionHUD/ComboHuntBar
@onready var combo_hunt_value: Label = $ExtractionHUD/ComboHuntValue
@onready var decision_ribbon: PanelContainer = $DecisionRibbon
@onready var decision_steps: HBoxContainer = $DecisionRibbon/VBox/TurnSteps
@onready var decision_intent_step: Label = $DecisionRibbon/VBox/TurnSteps/IntentStep
@onready var decision_play_step: Label = $DecisionRibbon/VBox/TurnSteps/PlayStep
@onready var decision_end_step: Label = $DecisionRibbon/VBox/TurnSteps/EndStep
@onready var decision_state_label: Label = $DecisionRibbon/VBox/StateLabel
@onready var encounter_context: PanelContainer = $EncounterContext
@onready var encounter_context_title: Label = $EncounterContext/Margin/VBox/Title
@onready var encounter_context_body: Label = $EncounterContext/Margin/VBox/Body

var _v2_slots_label: Label
var _battle: Battle
var _is_ai_battle: bool = false
var _enemy_res: EnemyResource = null
var _defense_active := false
var _defense_context: Dictionary = {}
var _defense_elapsed := 0.0
var _defense_lane := 1
var _ui_update_queued := false
var _last_ai_actions_selected := "__uninitialized__"
var _world_choice_panel: PanelContainer = null
var _relic_toast_queue: Array[Dictionary] = []
var _relic_toast_active := false
var _target_curve_layer: Control = null
var _target_line: Line2D = null
var _target_arrow: Polygon2D = null
var _target_card: Control = null
var _target_pointer_global := Vector2.ZERO
var _card_drag_active := false
var _compact_combat_hud: Control = null
var _player_vitals_row: HBoxContainer = null
var _enemy_vitals_row: HBoxContainer = null
var _enemy_intent_badge: PanelContainer = null
var _enemy_intent_title: Label = null
var _enemy_intent_value: Label = null
var _enemy_intent_detail: Label = null
var _enemy_intent_hint: Label = null
var _decision_mode := "idle"
var _decision_reset_tween: Tween = null
var _encounter_context_tween: Tween = null
var _feedback_lock := false
var _feedback_release_tween: Tween = null
var _pending_outcome_impact_delay := 0.0
var _impact_display_snapshot: Dictionary = {}
var _initial_card_focus_assigned := false
var _previous_hand_ids: Array[String] = []
var _battle_content_offset := Vector2.ZERO

const TARGET_CURVE_SAMPLES := 25


func _ready() -> void:
	var enemy_id: String = GameState.player_stats.get("current_enemy_id", "gpa_anxiety")
	var enemy_res = Config.enemies.get(enemy_id)
	if enemy_res == null:
		enemy_res = Config.enemies["gpa_anxiety"]
	if GameState.SkyCityScript.enabled(GameState.extraction_run_state):
		enemy_res = enemy_res.duplicate(true)
		enemy_res.name = str(GameState.extraction_run_state.encounter.modifiers.get("sky_name", enemy_res.name))
		enemy_res.specialty = "守卫遵循公开行动顺序"
		enemy_res.weakness = "按意图选择进攻或防御"
	_enemy_res = enemy_res
	_is_ai_battle = bool(enemy_res.is_ai_native)

	var player := _create_player()
	_battle = Battle.new(player, enemy_res)
	GameState.player_stats["battle_player"] = player
	_battle.hand_updated.connect(_request_ui_update)
	_battle.energy_updated.connect(_request_ui_update)
	_battle.turn_changed.connect(_on_turn_changed)
	_battle.battle_ended.connect(_on_battle_ended)
	_battle.skill_used.connect(_on_skill_used)
	_battle.ai_decision_requested.connect(_on_ai_decision_requested)
	_battle.boss_phase_changed.connect(_on_boss_phase_changed)
	_battle.character_resource_updated.connect(_request_ui_update)
	_battle.world_rule_feedback.connect(_on_world_rule_feedback)
	_battle.world_choice_requested.connect(_on_world_choice_requested)
	_battle.relic_triggered.connect(_on_relic_triggered)
	_battle.potion_used.connect(_on_potion_used)
	relic_grid.relic_pressed.connect(_on_relic_pressed)
	potion_bar.potion_pressed.connect(_on_potion_pressed)
	relic_toast_timer.timeout.connect(_show_next_relic_toast)

	AIClient.decision_received.connect(_on_ai_decision_received)
	AIClient.decision_failed.connect(_on_ai_decision_failed)

	end_turn_button.pressed.connect(_on_end_turn)
	end_turn_button.mouse_entered.connect(_on_end_turn_hover)
	end_turn_button.mouse_exited.connect(_on_end_turn_unhover)
	end_turn_button.focus_entered.connect(_on_end_turn_hover)
	end_turn_button.focus_exited.connect(_on_end_turn_unhover)
	skill_button.pressed.connect(_on_skill)
	skill_button.mouse_entered.connect(_on_skill_hover)
	skill_button.mouse_exited.connect(_on_skill_unhover)
	skill_button.focus_entered.connect(_on_skill_hover)
	skill_button.focus_exited.connect(_on_skill_unhover)
	settings_button.pressed.connect(_on_settings)
	defense_left_button.pressed.connect(_set_defense_lane.bind(0))
	defense_center_button.pressed.connect(_set_defense_lane.bind(1))
	defense_right_button.pressed.connect(_set_defense_lane.bind(2))
	defense_confirm_button.pressed.connect(_resolve_defense_window.bind(true))
	_build_decision_feedback()
	_build_encounter_context()

	var major: MajorResource = Config.majors[GameState.player_major_id]
	skill_button.text = major.active_skill.get("name", "技能")
	skill_button.tooltip_text = str(major.active_skill.get("description", ""))
	if GameState.current_world_id == "meme_extraction" and GameState.extraction_run_state != null:
		player_spirit_label.visible = false
		$PlayerPanel.offset_bottom = 476.0
	player_title.text = "%s新生" % major.name
	battle_title.text = "战斗"
	_setup_ai_native_ui(enemy_id, enemy_res)
	_setup_battle_art(enemy_id)
	_apply_mode_visuals()
	resized.connect(_apply_responsive_battle_layout)
	_apply_responsive_battle_layout()
	_battle.request_current_ai_decision()

	_update_ui()
	if GameState.current_world_id == "meme_extraction" and GameState.extraction_run_state != null:
		var tutorial_step: Dictionary = {} if GameState.SkyCityScript.enabled(GameState.extraction_run_state) else ExtractionTutorialSystem.claim_step(
			GameState.extraction_run_state,
			"battle_enter"
		)
		if not tutorial_step.is_empty():
			_show_encounter_context(tutorial_step)
			GameState.save_extraction_checkpoint()
	for trigger in _battle.get_relic_trigger_history():
		_queue_relic_toast(str(trigger.get("relic_id", "")), str(trigger.get("message", "")))
	if _battle.state == Battle.BattleState.PLAYER_LOST:
		call_deferred("_on_battle_ended", false)
	AudioManager.play_sfx("click")
	if _enemy_res != null and (str(_enemy_res.enemy_type) == "boss" or str(_enemy_res.id) == "employment_pressure"):
		AudioManager.play_bgm_for_phase("boss")
	else:
		AudioManager.play_bgm_for_phase("battle")


func _build_decision_feedback() -> void:
	var ribbon_style := StyleBoxFlat.new()
	ribbon_style.bg_color = Color(0.012, 0.045, 0.055, 0.88)
	ribbon_style.border_color = Color(0.28, 0.82, 0.78, 0.86)
	ribbon_style.set_border_width_all(1)
	ribbon_style.set_corner_radius_all(3)
	decision_ribbon.add_theme_stylebox_override("panel", ribbon_style)
	_target_curve_layer = Control.new()
	_target_curve_layer.name = "CardTargetCurveLayer"
	_target_curve_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_target_curve_layer.offset_top = 54.0
	_target_curve_layer.offset_bottom = -220.0
	_target_curve_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_curve_layer.clip_contents = true
	_target_curve_layer.z_index = 10
	add_child(_target_curve_layer)
	_target_line = Line2D.new()
	_target_line.name = "CardTargetLine"
	_target_line.width = 3.0
	_target_line.default_color = Color("#f1bd55")
	_target_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_target_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_target_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_target_line.z_index = 0
	_target_line.visible = false
	_target_curve_layer.add_child(_target_line)
	_target_arrow = Polygon2D.new()
	_target_arrow.name = "CardTargetArrow"
	_target_arrow.color = Color("#f1bd55")
	_target_arrow.z_index = 1
	_target_arrow.visible = false
	_target_curve_layer.add_child(_target_arrow)
	_set_decision_state("idle")


func _build_encounter_context() -> void:
	var context_style := StyleBoxFlat.new()
	context_style.bg_color = Color(0.008, 0.028, 0.038, 0.94)
	context_style.border_color = Color(0.38, 0.82, 0.79, 0.84)
	context_style.set_border_width_all(1)
	context_style.border_width_left = 3
	context_style.set_corner_radius_all(2)
	encounter_context.add_theme_stylebox_override("panel", context_style)


func _show_encounter_context(tutorial_step: Dictionary) -> void:
	if _encounter_context_tween != null and _encounter_context_tween.is_valid():
		_encounter_context_tween.kill()
	_encounter_context_tween = null
	encounter_context.modulate = Color.WHITE
	encounter_context_title.text = "地图结算 ✓ · 接战 +0 Tick"
	encounter_context_body.text = "胜利：移除红色棋子并结算掉落"
	encounter_context.tooltip_text = "%s\n%s" % [
		str(tutorial_step.get("title", "接战规则")),
		str(tutorial_step.get("body", "")),
	]
	if GameState.extraction_run_state != null and GameState.extraction_run_state.gameplay_version == 2:
		encounter_context_title.text = tutorial_step.get("title", "组合")
		encounter_context_body.text = tutorial_step.get("body", "")
	encounter_context.visible = true


func _dismiss_encounter_context() -> void:
	if not encounter_context.visible:
		return
	if _encounter_context_tween != null and _encounter_context_tween.is_valid():
		_encounter_context_tween.kill()
	_encounter_context_tween = create_tween()
	_encounter_context_tween.tween_property(
		encounter_context,
		"modulate",
		Color(1.0, 1.0, 1.0, 0.0),
		0.12
	)
	_encounter_context_tween.tween_callback(func() -> void:
		encounter_context.visible = false
		encounter_context.modulate = Color.WHITE
		_encounter_context_tween = null
	)


func _build_compact_combat_hud() -> void:
	if _compact_combat_hud != null:
		return
	_compact_combat_hud = Control.new()
	_compact_combat_hud.name = "CompactCombatHUD"
	_compact_combat_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_compact_combat_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compact_combat_hud.z_index = 15
	add_child(_compact_combat_hud)

	_player_vitals_row = HBoxContainer.new()
	_player_vitals_row.name = "PlayerVitals"
	_player_vitals_row.position = Vector2(174.0, 442.0)
	_player_vitals_row.size = Vector2(384.0, 38.0)
	_player_vitals_row.add_theme_constant_override("separation", 5)
	_compact_combat_hud.add_child(_player_vitals_row)

	_enemy_vitals_row = HBoxContainer.new()
	_enemy_vitals_row.name = "EnemyVitals"
	_enemy_vitals_row.position = Vector2(794.0, 432.0)
	_enemy_vitals_row.size = Vector2(356.0, 38.0)
	_enemy_vitals_row.add_theme_constant_override("separation", 5)
	_compact_combat_hud.add_child(_enemy_vitals_row)

	_enemy_intent_badge = PanelContainer.new()
	_enemy_intent_badge.name = "EnemyIntentBadge"
	_enemy_intent_badge.position = Vector2(804.0, 66.0)
	_enemy_intent_badge.size = Vector2(276.0, 88.0)
	_enemy_intent_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_compact_combat_hud.add_child(_enemy_intent_badge)
	var intent_margin := MarginContainer.new()
	intent_margin.add_theme_constant_override("margin_left", 12)
	intent_margin.add_theme_constant_override("margin_top", 6)
	intent_margin.add_theme_constant_override("margin_right", 12)
	intent_margin.add_theme_constant_override("margin_bottom", 6)
	_enemy_intent_badge.add_child(intent_margin)
	var intent_column := VBoxContainer.new()
	intent_column.add_theme_constant_override("separation", 1)
	intent_margin.add_child(intent_column)
	_enemy_intent_title = Label.new()
	_enemy_intent_title.name = "IntentTitle"
	_enemy_intent_title.add_theme_font_size_override("font_size", 12)
	_enemy_intent_title.add_theme_color_override("font_color", Color("#a9c7c9"))
	_enemy_intent_title.text = "敌方下一步"
	intent_column.add_child(_enemy_intent_title)
	_enemy_intent_value = Label.new()
	_enemy_intent_value.name = "IntentValue"
	_enemy_intent_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_enemy_intent_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_enemy_intent_value.add_theme_font_size_override("font_size", 18)
	_enemy_intent_value.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_enemy_intent_value.add_theme_constant_override("shadow_offset_x", 2)
	_enemy_intent_value.add_theme_constant_override("shadow_offset_y", 2)
	_enemy_intent_value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intent_column.add_child(_enemy_intent_value)
	_enemy_intent_detail = Label.new()
	_enemy_intent_detail.name = "IntentDetail"
	_enemy_intent_detail.add_theme_font_size_override("font_size", 12)
	_enemy_intent_detail.add_theme_color_override("font_color", Color("#d5e4e2"))
	_enemy_intent_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	intent_column.add_child(_enemy_intent_detail)
	_enemy_intent_hint = Label.new()
	_enemy_intent_hint.name = "IntentHint"
	_enemy_intent_hint.add_theme_font_size_override("font_size", 11)
	_enemy_intent_hint.add_theme_color_override("font_color", Color("#8ce9de"))
	_enemy_intent_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_enemy_intent_hint.visible = false
	intent_column.add_child(_enemy_intent_hint)


func _make_compact_chip(
	glyph: String,
	value: Variant,
	accent: Color,
	detail: String,
	minimum_width: float = 50.0
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minimum_width, 34.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = detail
	var style := _make_hud_style(Color(0.012, 0.035, 0.05, 0.9), accent)
	style.content_margin_left = 7.0
	style.content_margin_top = 3.0
	style.content_margin_right = 7.0
	style.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = "%s%s" % [glyph, value]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", accent)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return panel


func _clear_compact_row(row: HBoxContainer) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()


func _status_glyph(status_id: String) -> String:
	return {
		"bug": "⌁",
		"举证失败": "×",
		"vulnerable": "◇",
		"bleed": "滴",
		"pressure": "●",
		"shield": "◆",
		"resistance": "▣",
		"adrenaline": "↑",
		"counter": "↶",
		"charged": "⚡",
	}.get(status_id, "◎")


func _intent_glyph(intent_id: String) -> String:
	if intent_id in ["attack", "heavy_attack", "bleed_attack", "ask_algorithm", "resume_challenge", "question_method", "desk_reject"]:
		return "⚔"
	return {
		"shield": "◆",
		"defend": "◆",
		"heal": "+",
		"stack_pressure": "●",
		"charge": "⚡",
		"counter": "↶",
		"hand_limit": "▥",
	}.get(intent_id, "◎")


func _append_status_chips(row: HBoxContainer, statuses: Dictionary) -> void:
	var ids := statuses.keys()
	ids.sort()
	for status_id_variant in ids:
		var status_id := str(status_id_variant)
		var stacks := int(statuses[status_id_variant])
		var info := Status.get_status_info(status_id)
		var accent := UIColors.DANGER_RED if bool(info.get("is_debuff", false)) else UIColors.SUCCESS_GREEN
		row.add_child(_make_compact_chip(
			_status_glyph(status_id),
			stacks,
			accent,
			"%s ×%d\n%s" % [info.get("name", status_id), stacks, info.get("description", "")]
		))


func _refresh_compact_combat_hud() -> void:
	if _compact_combat_hud == null or not extraction_hud.visible:
		return
	_clear_compact_row(_player_vitals_row)
	_clear_compact_row(_enemy_vitals_row)
	var display_player_hp := int(_impact_display_snapshot.get("player_hp", _battle.player.hp))
	var display_player_shield := int(
		_impact_display_snapshot.get("player_shield", _battle.player.shield)
	)
	var display_enemy_hp := int(_impact_display_snapshot.get("enemy_hp", _battle.enemy.hp))
	var display_enemy_shield := int(
		_impact_display_snapshot.get("enemy_shield", _battle.enemy.shield)
	)
	var display_player_statuses: Dictionary = _impact_display_snapshot.get(
		"player_statuses", _battle.player.statuses
	)
	var display_enemy_statuses: Dictionary = _impact_display_snapshot.get(
		"enemy_statuses", _battle.enemy.statuses
	)
	_player_vitals_row.add_child(_make_compact_chip(
		"♥ ", "%d/%d" % [display_player_hp, _battle.player.max_hp], Color("#ffaaa3"),
		"生命 %d/%d" % [display_player_hp, _battle.player.max_hp], 82.0
	))
	if display_player_shield > 0:
		_player_vitals_row.add_child(_make_compact_chip(
			"护盾 ", display_player_shield, UIColors.BORDER_CYAN_BRIGHT,
			"护盾 %d\n优先抵消本次受到的伤害。" % display_player_shield, 70.0
		))
	_player_vitals_row.add_child(_make_compact_chip(
		"能量 ", "%d/%d" % [_battle.energy, _battle.max_energy], UIColors.ACCENT_GOLD_BRIGHT,
		"能量 %d/%d\n打出卡牌会消耗能量。" % [_battle.energy, _battle.max_energy], 82.0
	))
	var run_state = GameState.extraction_run_state
	var resource := _battle.get_world_resource_snapshot()
	if run_state.gameplay_version == 2:
		_refresh_v2_slots(resource)
	match str(run_state.protocol_id):
		"record":
			_player_vitals_row.add_child(_make_compact_chip(
				"脚本 ", "%d/2" % resource.get("script_slots", []).size() if run_state.gameplay_version == 2 else "%d%%" % int(resource.get("script_strength", 60)), UIColors.AI_PURPLE,
				"脚本：%s\n复演强度 %d%%" % [resource.get("script_label", "空槽"), resource.get("script_strength", 60)], 88.0
			))
		"trending":
			_player_vitals_row.add_child(_make_compact_chip(
				"蓄势 " if run_state.gameplay_version == 2 else "热度 ", "%d/%d" % [resource.get("heat", 0), resource.get("heat_cap", 10)], UIColors.DANGER_RED,
				"热度 %d/%d\n达到阈值后可执行话题引爆。" % [resource.get("heat", 0), resource.get("heat_cap", 10)], 88.0
			))
		_:
			_player_vitals_row.add_child(_make_compact_chip(
				"保底 ", "%d/%d" % [resource.get("pity", 0), resource.get("pity_cap", 6)], UIColors.AI_PURPLE,
				"保底 %d/%d\n最近结果：%s" % [
					resource.get("pity", 0),
					resource.get("pity_cap", 6),
					{"miss": "歪", "hit": "出货"}.get(str(resource.get("last_fate_outcome", "")), "—"),
				], 88.0
			))
	_append_status_chips(_player_vitals_row, display_player_statuses)

	_enemy_vitals_row.add_child(_make_compact_chip(
		"♥ ", "%d/%d" % [display_enemy_hp, _battle.enemy.max_hp], Color("#ff7979"),
		"%s\n生命 %d/%d" % [_battle.enemy.display_name, display_enemy_hp, _battle.enemy.max_hp], 96.0
	))
	if display_enemy_shield > 0:
		_enemy_vitals_row.add_child(_make_compact_chip(
			"护盾 ", display_enemy_shield, Color("#ffb075"),
			"%s护盾 %d" % [_battle.enemy.display_name, display_enemy_shield], 70.0
		))
	_append_status_chips(_enemy_vitals_row, display_enemy_statuses)

	var preview: Dictionary = _impact_display_snapshot.get(
		"intent_preview", _battle.get_enemy_intent_preview()
	)
	var intent_id := str(_impact_display_snapshot.get(
		"intent_id", preview.get("intent_id", "")
	))
	var intent_text := str(_impact_display_snapshot.get(
		"intent_text", _battle.get_enemy_intent_text()
	))
	var is_attack := bool(preview.get("is_attack", false))
	var accent := UIColors.DANGER_RED if is_attack else UIColors.ACCENT_GOLD
	var badge_style := _make_hud_style(Color(0.045, 0.018, 0.026, 0.94), accent)
	badge_style.set_border_width_all(1)
	badge_style.border_width_left = 4
	_enemy_intent_badge.add_theme_stylebox_override("panel", badge_style)
	_enemy_intent_value.add_theme_color_override("font_color", accent)
	_enemy_intent_title.text = "敌方下一步 · %s" % _battle.enemy.display_name
	_enemy_intent_value.text = (
		"%s  %s · %d 伤害" % [
			_intent_glyph(intent_id),
			_intent_short_name(intent_id),
			int(preview.get("incoming_damage", 0)),
		]
		if is_attack
		else "%s  %s" % [_intent_glyph(intent_id), _intent_short_name(intent_id)]
	)
	var response_type := str(_impact_display_snapshot.get(
		"intent_response_type", _battle.get_intent_response_type()
	))
	var response_name := str({"attack": "攻击", "defense": "防御", "control": "控制"}.get(response_type, "任意"))
	if is_attack:
		var shield_absorbed := int(preview.get("shield_absorbed", 0))
		var hp_loss := int(preview.get("hp_loss", 0))
		_enemy_intent_detail.text = (
			"◆%d 抵消 · 生命无损 · 可转攻" % shield_absorbed
			if hp_loss <= 0
			else "◆%d 抵消 · ♥-%d · 建议【%s】" % [
				shield_absorbed,
				hp_loss,
				response_name,
			]
		)
		_enemy_intent_hint.visible = false
		_enemy_intent_hint.text = intent_text
	elif response_type.is_empty():
		_enemy_intent_detail.text = intent_text
		_enemy_intent_hint.visible = false
		_enemy_intent_hint.text = "本回合可自由出牌 · 留意后续状态"
	else:
		_enemy_intent_detail.text = intent_text
		_enemy_intent_hint.visible = false
		_enemy_intent_hint.text = "建议优先打出【%s】牌" % response_name
	end_turn_button.text = (
		"结束回合\n预计 -%d 生命" % int(preview.get("hp_loss", 0))
		if is_attack and int(preview.get("hp_loss", 0)) > 0
		else "结束回合\n敌人行动"
	)
	end_turn_button.tooltip_text = "结束你的出牌阶段，随后结算：%s" % intent_text
	var specialty := str(_enemy_res.specialty) if _enemy_res != null else ""
	if is_attack:
		_enemy_intent_badge.tooltip_text = (
			"%s：%s\n本次生命损失 %d\n结算伤害 %d，护盾吸收 %d\n%s"
		) % [
			_battle.enemy.display_name,
			intent_text,
			int(preview.get("hp_loss", 0)),
			int(preview.get("incoming_damage", 0)),
			int(preview.get("shield_absorbed", 0)),
			specialty,
		]
	else:
		_enemy_intent_badge.tooltip_text = "%s：%s\n%s" % [
			_battle.enemy.display_name,
			intent_text,
			specialty,
		]

	if GameState.extraction_run_state.gameplay_version == 2:
		_enemy_intent_value.text = "攻击 %d" % int(preview.get("incoming_damage",0)) if is_attack else "敌人准备行动"
		_enemy_intent_detail.text = intent_text + ("\n预计失去%d生命" % int(preview.get("hp_loss",0)) if is_attack else "")

func _set_decision_state(mode: String, detail: String = "") -> void:
	_decision_mode = mode
	var text := "待机 · 选择一张卡牌"
	var color := Color("#8ce9de")
	var is_extraction := extraction_hud != null and extraction_hud.visible and _battle != null
	var turn_summary := _decision_turn_summary() if is_extraction else ""
	match mode:
		"targeting":
			text = (
				"预演【%s】· %s\n单击 / 确认打出；%s\n%s" % [
					detail if not detail.is_empty() else "所选卡牌",
					_card_immediate_preview_text(),
					_card_drag_instruction(),
					turn_summary,
				]
				if is_extraction
				else "瞄准 · %s" % (detail if not detail.is_empty() else "锁定敌方节点")
			)
			color = Color("#ffd36a")
		"resolution":
			text = (
				"已打出【%s】· 数值已更新\n%s" % [
					detail if not detail.is_empty() else "协议卡",
					turn_summary,
				]
				if is_extraction
				else "结算 · %s" % (detail if not detail.is_empty() else "协议生效")
			)
			color = Color("#ff8b78")
		"enemy":
			text = "敌人行动中\n正在结算已公开的敌方意图" if is_extraction else "结算 · 敌方意图"
			color = Color("#ff7b79")
		"end_ready":
			text = (
				"结束回合 · 单击 / 确认，随后敌人行动\n%s" % turn_summary
				if is_extraction
				else "结束回合 · 敌人随后行动"
			)
			color = Color("#ffd36a")
		"skill":
			var skill_state := _active_skill_ui_state()
			text = "主动技能【%s】· %s\n%s\n%s" % [
				str(skill_state.get("name", "专业技能")),
				str(skill_state.get("status", "查看使用条件")),
				str(skill_state.get("effect", "每场战斗限用一次")),
				turn_summary,
			]
			color = (
				Color("#8ce9de")
				if bool(skill_state.get("available", false))
				else Color("#9baeb1")
			)
		"skill_used":
			text = "主动技能【%s】已生效 · 本战不可再次使用\n%s" % [
				detail if not detail.is_empty() else "专业技能",
				turn_summary,
			]
			color = Color("#70cfc7")
		"defense":
			text = "瞄准 · 答辩窗口"
			color = Color("#ffd36a")
		_:
			if is_extraction:
				var cards_played := _battle.get_cards_played_this_turn()
				text = (
					"已打出 %d 张 · 可继续出牌，或选择结束回合\n%s" % [
						cards_played,
						turn_summary,
					]
					if cards_played > 0
					else "选择卡牌 · 单击 / 确认打出；攻击牌可拖向敌人\n%s" % turn_summary
				)
	decision_state_label.text = text
	decision_state_label.add_theme_color_override("font_color", PaperTheme.ink(color) if GameState.current_world_id == "meme_extraction" else color)
	_refresh_decision_steps(mode)
	_refresh_end_turn_emphasis()


func _refresh_decision_steps(mode: String) -> void:
	if decision_steps == null or not decision_steps.visible or _battle == null:
		return
	var muted := Color("#55757b")
	var complete := Color("#70cfc7")
	var active := Color("#ffd36a")
	var danger := Color("#ff8b78")
	if GameState.current_world_id == "meme_extraction":
		complete = PaperTheme.ink(complete)
		active = PaperTheme.ORANGE
		danger = PaperTheme.ink(danger)
	var cards_played := _battle.get_cards_played_this_turn()
	var can_continue := _has_playable_card()
	var active_step := 1
	if mode == "end_ready" or (cards_played > 0 and not can_continue):
		active_step = 2
	elif mode == "enemy":
		active_step = 2

	decision_intent_step.text = "01 看意图"
	decision_play_step.text = "02 继续出牌" if cards_played > 0 and can_continue else "02 出牌"
	decision_end_step.text = "03 敌人行动" if mode == "enemy" else (
		"03 可结束" if cards_played > 0 else "03 结束"
	)
	decision_intent_step.add_theme_color_override(
		"font_color",
		danger if bool(_battle.get_enemy_intent_preview().get("is_attack", false)) else complete
	)
	decision_play_step.add_theme_color_override(
		"font_color",
		(active if active_step == 1 else complete) if mode != "enemy" else muted
	)
	decision_end_step.add_theme_color_override(
		"font_color",
		danger if mode == "enemy" else (active if active_step == 2 else muted)
	)


func _has_playable_card() -> bool:
	if _battle == null or _battle.state != Battle.BattleState.PLAYER_TURN:
		return false
	for card_index in _battle.player.hand.size():
		if _battle.can_play_card(card_index):
			return true
	return false


func _refresh_end_turn_emphasis() -> void:
	if end_turn_button == null:
		return
	var is_extraction := extraction_hud != null and extraction_hud.visible
	if not is_extraction:
		end_turn_button.theme_type_variation = &"PrimaryButton"
		return
	var end_turn_is_next := (
		_decision_mode == "end_ready"
		or (
			_battle != null
			and _battle.state == Battle.BattleState.PLAYER_TURN
			and not _has_playable_card()
		)
	)
	end_turn_button.theme_type_variation = (
		&"PrimaryButton" if end_turn_is_next else &"Button"
	)


func _on_end_turn_hover() -> void:
	if (
		_battle == null
		or _defense_active
		or _feedback_lock
		or _decision_mode == "resolution"
		or _battle.state != Battle.BattleState.PLAYER_TURN
	):
		return
	_set_decision_state("end_ready")


func _on_end_turn_unhover() -> void:
	if _decision_mode == "end_ready" and not _defense_active and not _feedback_lock:
		_set_decision_state("idle")


func _on_skill_hover() -> void:
	if (
		_battle == null
		or _feedback_lock
		or _decision_mode in ["resolution", "enemy", "skill_used"]
		or not extraction_hud.visible
	):
		return
	_set_decision_state("skill")


func _on_skill_unhover() -> void:
	if _decision_mode == "skill" and not _defense_active and not _feedback_lock:
		_set_decision_state("idle")


func _active_skill_ui_state() -> Dictionary:
	var major: MajorResource = Config.majors[GameState.player_major_id]
	var fallback_name := str(major.active_skill.get("name", "专业技能"))
	var fallback_effect := str(major.active_skill.get("description", "每场战斗限用一次。"))
	if (
		GameState.current_world_id != "meme_extraction"
		or GameState.extraction_run_state == null
		or _battle == null
	):
		return {
			"name": fallback_name,
			"effect": fallback_effect,
			"meter": "每场战斗限用一次",
			"status": "可用" if _battle != null and _battle.can_use_active_skill() else "不可用",
			"available": _battle != null and _battle.can_use_active_skill(),
		}

	var protocol_id := str(GameState.extraction_run_state.protocol_id)
	var resource := _battle.get_world_resource_snapshot()
	var name := "概率校准"
	var effect := "下一次随机结果必定出货"
	var meter := "保底 %d/%d · 消耗 2" % [
		int(resource.get("pity", 0)),
		int(resource.get("pity_cap", 6)),
	]
	if int(resource.get("pity", 0)) < 2:
		meter += " · 差 %d" % (2 - int(resource.get("pity", 0)))
	match protocol_id:
		"record":
			name = "执行脚本"
			var strength := int(resource.get("script_strength", 60))
			var script_label := str(resource.get("script_label", "空槽"))
			effect = "以 %d%% 强度复演脚本槽效果" % strength
			if bool(resource.get("script_ready", false)):
				meter = "%s · %d%% 复演" % [script_label, strength]
			elif bool(resource.get("record_armed", false)):
				meter = "录制中 · 再打出 1 张牌"
			else:
				meter = "脚本槽空 · 先打出【录制】"
		"trending":
			name = "话题引爆"
			effect = "对敌造成 18 伤害，并获得 6 格挡"
			meter = "热度 %d/%d · 消耗 5" % [
				int(resource.get("heat", 0)),
				int(resource.get("heat_cap", 10)),
			]
			if int(resource.get("heat", 0)) < 5:
				meter += " · 差 %d" % (5 - int(resource.get("heat", 0)))

	var available := (
		_battle.can_use_active_skill()
		and not _defense_active
		and not _feedback_lock
	)
	var status := "可用" if available else _battle.get_active_skill_unavailable_reason()
	if _battle.is_active_skill_used():
		status = "本战已使用"
	elif _feedback_lock:
		status = "正在结算"
	elif _defense_active:
		status = "先完成当前应对"
	return {
		"name": name,
		"effect": effect,
		"meter": meter,
		"status": status,
		"available": available,
		"used": _battle.is_active_skill_used(),
	}


func _make_skill_button_style(background: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(3)
	style.content_margin_left = 6.0
	style.content_margin_top = 4.0
	style.content_margin_right = 6.0
	style.content_margin_bottom = 4.0
	return style


func _refresh_active_skill_button() -> void:
	if skill_button == null or _battle == null:
		return
	var state := _active_skill_ui_state()
	var used := bool(state.get("used", false))
	var available := bool(state.get("available", false))
	var name := str(state.get("name", "专业技能"))
	var status := str(state.get("status", "不可用"))
	var meter := str(state.get("meter", "每场战斗限用一次"))
	if used:
		skill_button.text = "✓ %s　已使用\n本战限用 1 次" % name
	elif available:
		skill_button.text = "◆ %s　可用\n%s" % [name, meter]
	else:
		skill_button.text = "◇ %s　未就绪\n%s" % [name, meter]
	skill_button.tooltip_text = "【%s】\n%s\n当前：%s\n每场战斗限用一次。" % [
		name,
		str(state.get("effect", "")),
		status,
	]
	skill_button.add_theme_color_override(
		"font_color",
		Color("#8ce9de") if available else Color("#91a9ad")
	)
	skill_button.add_theme_color_override(
		"font_disabled_color",
		Color("#6fb9b4") if used else Color("#91a9ad")
	)
	var normal_border := Color("#57c9be") if available else Color("#4b696d")
	skill_button.add_theme_stylebox_override(
		"normal",
		_make_skill_button_style(Color(0.018, 0.09, 0.09, 0.96), normal_border)
	)
	skill_button.add_theme_stylebox_override(
		"hover",
		_make_skill_button_style(Color(0.035, 0.15, 0.145, 0.98), Color("#8ce9de"), 2)
	)
	skill_button.add_theme_stylebox_override(
		"focus",
		_make_skill_button_style(Color(0.035, 0.15, 0.145, 0.98), Color("#f1bd55"), 2)
	)
	skill_button.add_theme_stylebox_override(
		"pressed",
		_make_skill_button_style(Color(0.02, 0.07, 0.07, 1.0), Color("#f1bd55"), 2)
	)
	skill_button.add_theme_stylebox_override(
		"disabled",
		_make_skill_button_style(
			Color(0.018, 0.045, 0.052, 0.9),
			Color("#46807c") if used else Color("#455b60")
		)
	)


func _decision_turn_summary() -> String:
	if _battle == null:
		return "本回合目标 · 读取敌方意图"
	var preview := _battle.get_enemy_intent_preview()
	if bool(preview.get("is_attack", false)):
		var incoming_damage := int(preview.get("incoming_damage", 0))
		var shield_absorbed := int(preview.get("shield_absorbed", 0))
		var hp_loss := int(preview.get("hp_loss", 0))
		if hp_loss <= 0:
			return "本回合目标 · %d 伤害已被护盾覆盖" % incoming_damage
		return "本回合目标 · %d 伤害；护盾抵消 %d，生命 -%d；防御牌可减伤" % [
			incoming_damage,
			shield_absorbed,
			hp_loss,
		]
	var guide := _battle.get_turn_guide()
	guide = guide.trim_prefix("本回合：").trim_suffix("。")
	return "本回合目标 · %s" % guide


func _card_display_name(card_view: Control) -> String:
	var label := card_view.get_node_or_null("Margin/VBox/TopRow/NameLabel") as Label
	return label.text if label != null and not label.text.is_empty() else "协议卡"


func _card_immediate_preview_text() -> String:
	if _battle == null or not is_instance_valid(_target_card):
		return "查看立即结果"
	var card_index := int(_target_card.get("card_index"))
	var preview := _battle.get_card_immediate_preview(card_index)
	if preview.is_empty():
		return "查看立即结果"
	if not bool(preview.can_play):
		if not str(preview.get("reason", "")).is_empty(): return str(preview.reason)
		return "能量 %d / 费用 %d · 当前不可打出" % [
			int(preview.energy_before),
			int(preview.cost),
		]
	var segments := PackedStringArray([
		"能量 %d→%d" % [int(preview.energy_before), int(preview.energy_after)],
	])
	if int(preview.enemy_shield_before) != int(preview.enemy_shield_after):
		segments.append("敌盾 %d→%d" % [
			int(preview.enemy_shield_before),
			int(preview.enemy_shield_after),
		])
	if int(preview.enemy_hp_before) != int(preview.enemy_hp_after):
		segments.append("敌生命 %d→%d" % [
			int(preview.enemy_hp_before),
			int(preview.enemy_hp_after),
		])
	if int(preview.player_shield_before) != int(preview.player_shield_after):
		segments.append("我方护盾 %d→%d" % [
			int(preview.player_shield_before),
			int(preview.player_shield_after),
		])
	if int(preview.player_hp_before) != int(preview.player_hp_after):
		segments.append("生命 %d→%d" % [
			int(preview.player_hp_before),
			int(preview.player_hp_after),
		])
	if not str(preview.get("rule_detail", "")).is_empty(): segments.append(str(preview.rule_detail))
	if int(preview.draw_count) > 0:
		segments.append("抽 %d 张" % int(preview.draw_count))
	if bool(preview.has_unlisted_effects):
		segments.append("另有卡面效果")
	return " · ".join(segments)


func _card_targets_enemy(card_index: int) -> bool:
	if _battle == null or card_index < 0 or card_index >= _battle.player.hand.size():
		return true
	var preview := _battle.get_card_immediate_preview(card_index)
	if not preview.is_empty():
		if (
			int(preview.enemy_hp_before) != int(preview.enemy_hp_after)
			or int(preview.enemy_shield_before) != int(preview.enemy_shield_after)
		):
			return true
		if (
			int(preview.player_hp_before) != int(preview.player_hp_after)
			or int(preview.player_shield_before) != int(preview.player_shield_after)
		):
			return false
	var card: Resource = _battle.player.hand[card_index]
	return str(card.type) in ["attack", "control", "finisher"]


func _target_card_targets_enemy() -> bool:
	if not is_instance_valid(_target_card):
		return true
	return _card_targets_enemy(int(_target_card.get("card_index")))


func _card_drag_instruction() -> String:
	return "也可拖向敌人" if _target_card_targets_enemy() else "也可拖向我方"


func _on_card_hover(card_view: Control) -> void:
	if (
		_defense_active
		or _feedback_lock
		or _decision_mode in ["resolution", "skill_used"]
		or not is_instance_valid(card_view)
	):
		return
	_target_card = card_view
	_set_decision_state("targeting", _card_display_name(card_view))


func _on_card_unhover(card_view: Control) -> void:
	if _target_card != card_view or _card_drag_active:
		return
	_target_card = null
	_hide_target_line()
	if not _defense_active and _decision_mode == "targeting":
		_set_decision_state("idle")


func _update_target_line() -> void:
	if (
		_target_line == null
		or _target_curve_layer == null
		or not _card_drag_active
		or not is_instance_valid(_target_card)
		or not _target_card.visible
	):
		_hide_target_line()
		return
	var layer_rect := _target_curve_layer.get_global_rect()
	var source: Vector2 = _target_pointer_global
	source.x = clampf(source.x, layer_rect.position.x + 8.0, layer_rect.end.x - 8.0)
	source.y = clampf(source.y, layer_rect.position.y + 8.0, layer_rect.end.y - 4.0)
	var targets_enemy := _target_card_targets_enemy()
	var target_figure: TextureRect = (
		battle_stage.enemy_figure if targets_enemy else battle_stage.player_figure
	)
	var target_rect := target_figure.get_global_rect()
	var target := Vector2(
		target_rect.get_center().x,
		target_rect.position.y + target_rect.size.y * 0.48
	)
	var target_color := Color("#f1bd55") if targets_enemy else Color("#70cfc7")
	_target_line.default_color = target_color
	_target_arrow.color = target_color
	var source_local: Vector2 = source - layer_rect.position
	var target_local: Vector2 = target - layer_rect.position
	var control := Vector2(
		lerpf(source_local.x, target_local.x, 0.54),
		minf(source_local.y, target_local.y) - clampf(absf(source_local.x - target_local.x) * 0.18, 44.0, 118.0)
	)
	var points := PackedVector2Array()
	for sample in TARGET_CURVE_SAMPLES:
		var t := float(sample) / float(TARGET_CURVE_SAMPLES - 1)
		var inverse := 1.0 - t
		points.append(
			inverse * inverse * source_local
			+ 2.0 * inverse * t * control
			+ t * t * target_local
		)
	_target_line.points = points
	_target_line.visible = true
	var direction := (points[-1] - points[-2]).normalized()
	var perpendicular := Vector2(-direction.y, direction.x)
	var arrow_tip := target_local - direction * 9.0
	_target_arrow.polygon = PackedVector2Array([
		arrow_tip,
		arrow_tip - direction * 14.0 + perpendicular * 6.0,
		arrow_tip - direction * 14.0 - perpendicular * 6.0,
	])
	_target_arrow.visible = true


func _on_card_drag_started(index: int, pointer_global: Vector2, card_view: Control) -> void:
	if _defense_active or _feedback_lock or index < 0 or index >= _battle.player.hand.size():
		return
	_card_drag_active = true
	_target_card = card_view
	_target_pointer_global = pointer_global
	_set_decision_state("targeting", _card_display_name(card_view))
	_update_target_line()


func _on_card_drag_moved(_index: int, pointer_global: Vector2, card_view: Control) -> void:
	if not _card_drag_active or _target_card != card_view:
		return
	_target_pointer_global = pointer_global
	_update_target_line()


func _on_card_drag_ended(index: int, pointer_global: Vector2, _affordable: bool, card_view: Control) -> void:
	if _target_card != card_view:
		return
	var dropped_in_arena := battle_stage.get_global_rect().has_point(pointer_global)
	_card_drag_active = false
	_hide_target_line()
	if dropped_in_arena and _battle.can_play_card(index):
		_on_card_clicked(index)
	else:
		_target_card = null
		_set_decision_state("idle")
		if dropped_in_arena and index >= 0 and index < _battle.player.hand.size():
			_on_card_rejected(index)


func _hide_target_line() -> void:
	if _target_line != null:
		_target_line.visible = false
	if _target_arrow != null:
		_target_arrow.visible = false


func _queue_decision_reset(delay: float = 0.5) -> void:
	if _decision_reset_tween != null and _decision_reset_tween.is_valid():
		_decision_reset_tween.kill()
	_decision_reset_tween = create_tween()
	_decision_reset_tween.tween_interval(delay)
	_decision_reset_tween.tween_callback(_reset_decision_state)


func _reset_decision_state() -> void:
	_target_card = null
	_hide_target_line()
	if _defense_active:
		return
	if _battle == null or _battle.state != Battle.BattleState.PLAYER_TURN:
		_set_decision_state("idle")
		return
	var focus_owner := get_viewport().gui_get_focus_owner() as Control
	if focus_owner == end_turn_button:
		_set_decision_state("end_ready")
		return
	if focus_owner != null and hand_container.is_ancestor_of(focus_owner):
		var focus_index := int(focus_owner.get("card_index"))
		if _battle.can_play_card(focus_index):
			_target_card = focus_owner
			_set_decision_state("targeting", _card_display_name(focus_owner))
			return
	var preferred_index := _preferred_card_focus_index()
	if preferred_index < 0:
		end_turn_button.grab_focus()
		_set_decision_state("end_ready")
		return
	if preferred_index < hand_container.get_child_count():
		var preferred_card := hand_container.get_child(preferred_index) as Control
		preferred_card.grab_focus()
		_target_card = preferred_card
		_set_decision_state("targeting", _card_display_name(preferred_card))
		return
	_set_decision_state("idle")


func _process(delta: float) -> void:
	if _target_line != null and _target_line.visible:
		_update_target_line()
	if not _defense_active:
		return
	var duration := maxf(0.01, float(_defense_context.get("duration", 1.5)))
	_defense_elapsed = minf(_defense_elapsed + delta, duration)
	var normalized := _defense_elapsed / duration
	defense_timing_bar.value = normalized * 100.0
	var remaining := maxf(0.0, duration - _defense_elapsed)
	var perfect_center := float(_defense_context.get("perfect_center", 0.72))
	var perfect_width := float(_defense_context.get("perfect_width", 0.1))
	var in_perfect_window := absf(normalized - perfect_center) <= perfect_width
	if _defense_lane == int(_defense_context.get("danger_lane", 1)) and in_perfect_window:
		defense_countdown.text = "金色刻度！现在反驳　%.1fs" % remaining
		defense_countdown.add_theme_color_override("font_color", UIColors.ACCENT_GOLD)
		defense_timing_bar.modulate = UIColors.ACCENT_GOLD
	else:
		defense_countdown.text = "避开红色落点，或留在危险位等待金色刻度　%.1fs" % remaining
		defense_countdown.add_theme_color_override("font_color", UIColors.BORDER_CYAN_BRIGHT)
		defense_timing_bar.modulate = Color.WHITE
	if _defense_elapsed >= duration:
		_resolve_defense_window(false)


func _exit_tree() -> void:
	if AIClient.decision_received.is_connected(_on_ai_decision_received):
		AIClient.decision_received.disconnect(_on_ai_decision_received)
	if AIClient.decision_failed.is_connected(_on_ai_decision_failed):
		AIClient.decision_failed.disconnect(_on_ai_decision_failed)
	if _battle != null:
		_disconnect_battle_signals()
		_battle = null
	_enemy_res = null
	GameState.player_stats.erase("battle_player")


func _disconnect_battle_signals() -> void:
	var connections := [
		[_battle.hand_updated, _request_ui_update],
		[_battle.energy_updated, _request_ui_update],
		[_battle.turn_changed, _on_turn_changed],
		[_battle.battle_ended, _on_battle_ended],
		[_battle.skill_used, _on_skill_used],
		[_battle.ai_decision_requested, _on_ai_decision_requested],
		[_battle.boss_phase_changed, _on_boss_phase_changed],
		[_battle.character_resource_updated, _request_ui_update],
		[_battle.world_rule_feedback, _on_world_rule_feedback],
		[_battle.world_choice_requested, _on_world_choice_requested],
		[_battle.relic_triggered, _on_relic_triggered],
		[_battle.potion_used, _on_potion_used],
	]
	for connection in connections:
		if connection[0].is_connected(connection[1]):
			connection[0].disconnect(connection[1])


func _setup_ai_native_ui(enemy_id: String, enemy_res: EnemyResource) -> void:
	ai_banner.visible = _is_ai_battle
	ai_profile_panel.visible = _is_ai_battle
	ai_actions_panel.visible = _is_ai_battle
	ai_chat_bubble.visible = _is_ai_battle
	buff_panel.visible = not _is_ai_battle
	battle_stage.set_ai_mode(_is_ai_battle)
	# 精英战隐藏右侧标准敌人面板，避免与「可选行动」重叠
	$EnemyPanel.visible = not _is_ai_battle
	if not _is_ai_battle:
		return
	battle_title.text = "AI 精英遭遇"
	battle_title.add_theme_color_override("font_color", UIColors.ACCENT_GOLD)
	var banner: Label = ai_banner.get_node("BannerLabel")
	banner.text = "⚠ 精英遭遇：%s　生命 %d/%d" % [enemy_res.name, enemy_res.hp, enemy_res.hp]
	var trait_str := " / ".join(PackedStringArray(enemy_res.traits)) if enemy_res.traits.size() > 0 else "AI Native"
	ai_profile_title.text = enemy_res.name
	ai_profile_body.text = "%s\n弱点：%s" % [
		trait_str,
		enemy_res.weakness if enemy_res.weakness != "" else "未知",
	]
	var threat_blocks := clampi(int(ceil(float(enemy_res.hp) / 18.0)), 1, 5)
	ai_threat_label.text = "强度　%s%s" % ["■".repeat(threat_blocks), "□".repeat(5 - threat_blocks)]
	var adapt_blocks := clampi(enemy_res.actions.size(), 1, 5)
	ai_adapt_label.text = "适应性　%s%s" % ["■".repeat(adapt_blocks), "□".repeat(5 - adapt_blocks)]
	if enemy_id == "paper_reviewer":
		ai_loot_preview.text = "掉落预览\n稀有卡 / 审稿意见遗物"
	else:
		ai_loot_preview.text = "掉落预览\n稀有卡 / 算法幸存者称号"
	if Settings.ai_enabled:
		_set_ai_strategy_ui("本地策略已装载", enemy_res.specialty, UIColors.AI_PURPLE)
	else:
		_set_ai_strategy_ui("离线策略已就绪", _battle.get_enemy_intent_text(), UIColors.AI_PURPLE)
	_refresh_ai_actions("")
	# 左档案窄栏，右行动贴顶不挡立绘
	ai_profile_panel.offset_left = 12.0
	ai_profile_panel.offset_top = 100.0
	ai_profile_panel.offset_right = 226.0
	ai_profile_panel.offset_bottom = 326.0
	ai_actions_panel.offset_left = 1032.0
	ai_actions_panel.offset_top = 100.0
	ai_actions_panel.offset_right = 1268.0
	ai_actions_panel.offset_bottom = 364.0
	# 把敌人状态/意图写到横幅下方短提示
	enemy_name_label.text = enemy_res.name
	enemy_hp_label.text = "HP: %d/%d" % [enemy_res.hp, enemy_res.hp]

func _refresh_ai_actions(selected_id: String) -> void:
	if not _is_ai_battle or _enemy_res == null:
		return
	if selected_id == _last_ai_actions_selected and ai_actions_list.get_child_count() == _enemy_res.actions.size():
		return
	_last_ai_actions_selected = selected_id
	for child in ai_actions_list.get_children():
		ai_actions_list.remove_child(child)
		child.queue_free()
	for action in _enemy_res.actions:
		var aid: String = str(action.get("id", ""))
		var row := PanelContainer.new()
		var label := Label.new()
		var name_map := {
			"ask_algorithm": "算法追问",
			"ask_ethics": "职业伦理",
			"resume_challenge": "简历质疑",
			"praise_then_pressure": "先夸后压",
			"silent_observe": "沉默观察",
			"reject_core_card": "拒绝核心卡",
			"demand_revision": "要求大修",
			"question_method": "质疑方法",
			"accept_minor": "小修接收",
			"desk_reject": "直接拒稿",
		}
		label.text = "%s %s\n%s" % ["▶" if aid == selected_id else "•", name_map.get(aid, aid), action.get("description", "")]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 10)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.12, 0.15, 0.94)
		style.set_border_width_all(1)
		style.set_corner_radius_all(2)
		style.content_margin_left = 6
		style.content_margin_right = 6
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		if aid == selected_id:
			label.add_theme_color_override("font_color", UIColors.ACCENT_GOLD)
			style.border_color = UIColors.ACCENT_GOLD
		else:
			label.add_theme_color_override("font_color", UIColors.TEXT_MUTED)
			style.border_color = UIColors.BORDER_CYAN_DIM
		row.add_theme_stylebox_override("panel", style)
		row.add_child(label)
		ai_actions_list.add_child(row)

func _setup_battle_art(enemy_id: String) -> void:
	var bg := $PixelBackground as SceneBackground
	bg.texture = _battle_background_texture(enemy_id)
	if GameState.current_world_id == "meme_extraction":
		bg.modulate = Color.WHITE
		for overlay in bg.get_children():
			if overlay is ColorRect:
				overlay.color = Color.TRANSPARENT
	var player_texture := ArtCatalog.player_battle_texture(GameState.player_major_id)
	var enemy_fallback := (
		"res://assets/sprites/chars/enemy_ai.png"
		if GameState.current_world_id == "version_loop"
		else "res://assets/sprites/chars/enemy_anxiety.png"
	)
	var enemy_texture := ArtCatalog.enemy_battle_texture(enemy_id, enemy_fallback)
	battle_stage.setup_art(player_texture, enemy_texture)
	if _is_ai_battle:
		ai_profile_portrait.texture = enemy_texture


func _apply_mode_visuals() -> void:
	var is_extraction := (
		GameState.current_world_id == "meme_extraction"
		and GameState.extraction_run_state != null
	)
	extraction_hud.visible = is_extraction
	battle_stage.apply_extraction_layout(is_extraction)
	if not is_extraction:
		return
	_build_compact_combat_hud()
	var glass_style := _make_hud_style(
		Color(0.012, 0.035, 0.05, 0.84),
		Color(0.24, 0.72, 0.76, 0.72)
	)
	var action_style := _make_hud_style(
		Color(0.018, 0.07, 0.073, 0.92),
		Color(0.32, 0.86, 0.76, 0.9)
	)
	for panel: PanelContainer in [$TopBar, $DeckPanel]:
		panel.add_theme_stylebox_override("panel", glass_style)
	$ActionPanel.add_theme_stylebox_override("panel", action_style)
	$RelicToast.add_theme_stylebox_override("panel", glass_style)
	$PixelBackground.modulate = Color.WHITE
	$BottomShade.color = Color(0.004, 0.014, 0.022, 0.72)
	$BottomShade.offset_top = 496.0
	$TopBar.offset_left = 0.0
	$TopBar.offset_top = 0.0
	$TopBar.offset_right = 1280.0
	$TopBar.offset_bottom = 54.0
	$TopBar/Margin.add_theme_constant_override("margin_left", 24)
	$TopBar/Margin.add_theme_constant_override("margin_right", 18)
	player_title.custom_minimum_size = Vector2(110.0, player_title.custom_minimum_size.y)
	player_title.add_theme_font_size_override("font_size", 13)
	battle_title.add_theme_font_size_override("font_size", 18)
	pressure_label.visible = false
	turn_label.custom_minimum_size = Vector2(72.0, turn_label.custom_minimum_size.y)
	cargo_label.custom_minimum_size = Vector2(72.0, cargo_label.custom_minimum_size.y)
	settings_button.custom_minimum_size = Vector2(44, 38)
	$Arena.offset_top = 54.0
	$Arena.offset_bottom = 500.0
	$BuffPanel.visible = false
	$PlayerPanel.visible = false
	$EnemyPanel.visible = false
	$MessageLabel.visible = false
	$DecisionRibbon.visible = true
	$DecisionRibbon.offset_left = 390.0
	$DecisionRibbon.offset_top = 58.0
	$DecisionRibbon.offset_right = 792.0
	$DecisionRibbon.offset_bottom = 168.0
	$DecisionRibbon/VBox/TurnSteps.visible = true
	$DecisionRibbon/VBox/StateLabel.add_theme_font_size_override("font_size", 14)
	$RelicToast.offset_left = 426.0
	$RelicToast.offset_top = 66.0
	$RelicToast.offset_right = 854.0
	$RelicToast.offset_bottom = 122.0
	$RelicToast/ToastLabel.add_theme_font_size_override("font_size", 12)
	$DeckPanel.offset_left = 18.0
	$DeckPanel.offset_top = 622.0
	$DeckPanel.offset_right = 150.0
	$DeckPanel.offset_bottom = 708.0
	$DeckPanel/VBox/DeckHeader.visible = false
	$DeckPanel/VBox/DeckRule.visible = false
	$DeckPanel/VBox/RelicHeader.visible = false
	$DeckPanel/VBox/RelicGrid.visible = false
	$ActionPanel.offset_left = 1084.0
	$ActionPanel.offset_top = 536.0
	$ActionPanel.offset_right = 1264.0
	$ActionPanel.offset_bottom = 708.0
	$ActionPanel/VBox/ActionTitle.visible = false
	$ActionPanel/VBox/PotionHeader.visible = false
	$ActionPanel/VBox/SkillButton.custom_minimum_size = Vector2(0, 58)
	$ActionPanel/VBox/SkillButton.add_theme_font_size_override("font_size", 12)
	$ActionPanel/VBox/EndTurnButton.custom_minimum_size = Vector2(0, 48)
	$ActionPanel/VBox/EndTurnButton.add_theme_font_size_override("font_size", 15)
	$ActionPanel/VBox/EndTurnButton.text = "结束回合\n敌人行动"


func _apply_responsive_battle_layout() -> void:
	_battle_content_offset = Vector2(
		maxf(0.0, (size.x - BATTLE_REFERENCE_SIZE.x) * 0.5),
		maxf(0.0, size.y - BATTLE_REFERENCE_SIZE.y)
	)
	var offset_x := _battle_content_offset.x
	var bottom_offset := _battle_content_offset.y
	var center_offset_y := bottom_offset * 0.5
	var is_extraction := (
		GameState.current_world_id == "meme_extraction"
		and GameState.extraction_run_state != null
	)

	$BottomShade.offset_left = 0.0
	$BottomShade.offset_right = size.x
	$BottomShade.offset_top = (496.0 if is_extraction else 456.0) + bottom_offset
	$BottomShade.offset_bottom = size.y
	_set_horizontal_span($TopBar, 0.0 if is_extraction else 12.0, 1280.0 if is_extraction else 1268.0, offset_x)
	_set_horizontal_span($Arena, 0.0, 1280.0, offset_x)
	_set_horizontal_span($BuffPanel, 12.0, 205.0, offset_x)
	_set_horizontal_span($PlayerPanel, 12.0, 276.0, offset_x)
	_set_horizontal_span($EnemyPanel, 1018.0, 1268.0, offset_x)
	_set_horizontal_span($MessageLabel, 300.0, 980.0, offset_x)
	_set_horizontal_span($DefenseWindow, 332.0, 948.0, offset_x)
	$DefenseWindow.offset_top = 300.0 + center_offset_y
	$DefenseWindow.offset_bottom = 474.0 + center_offset_y
	_set_horizontal_span($AIBanner, 322.0, 958.0, offset_x)
	_set_horizontal_span($AIChatBubble, 720.0, 1006.0, offset_x)
	_set_horizontal_span($AIProfilePanel, 12.0, 226.0, offset_x)
	_set_horizontal_span($AIActionsPanel, 1032.0, 1268.0, offset_x)

	if is_extraction:
		_set_horizontal_span($EncounterContext, 18.0, 374.0, offset_x)
		_set_horizontal_span($DecisionRibbon, 390.0, 792.0, offset_x)
		_set_horizontal_span($RelicToast, 426.0, 854.0, offset_x)
		_set_horizontal_span($DeckPanel, 18.0, 150.0, offset_x)
		_set_horizontal_span($ActionPanel, 1084.0, 1264.0, offset_x)
		$DeckPanel.offset_top = 622.0 + bottom_offset
		$DeckPanel.offset_bottom = 708.0 + bottom_offset
		$ActionPanel.offset_top = 536.0 + bottom_offset
		$ActionPanel.offset_bottom = 708.0 + bottom_offset
		_set_horizontal_span(global_hunt_bar, 520.0, 720.0, offset_x)
		_set_horizontal_span(global_hunt_value, 520.0, 720.0, offset_x)
		_set_horizontal_span(combo_hunt_bar, 744.0, 842.0, offset_x)
		_set_horizontal_span(combo_hunt_value, 744.0, 842.0, offset_x)
		if _player_vitals_row != null:
			_player_vitals_row.position.x = 174.0 + offset_x
		if _enemy_vitals_row != null:
			_enemy_vitals_row.position.x = 794.0 + offset_x
		if _enemy_intent_badge != null:
			_enemy_intent_badge.position.x = 804.0 + offset_x
	else:
		_set_horizontal_span($DecisionRibbon, 478.0, 802.0, offset_x)
		_set_horizontal_span($RelicToast, 300.0, 980.0, offset_x)
		_set_horizontal_span($DeckPanel, 12.0, 158.0, offset_x)
		_set_horizontal_span($ActionPanel, 1128.0, 1268.0, offset_x)
		$DeckPanel.offset_top = 480.0 + bottom_offset
		$DeckPanel.offset_bottom = 708.0 + bottom_offset
		$ActionPanel.offset_top = 480.0 + bottom_offset
		$ActionPanel.offset_bottom = 708.0 + bottom_offset

	_apply_hand_container_rect()
	if _world_choice_panel != null and is_instance_valid(_world_choice_panel):
		_world_choice_panel.position = Vector2(
			360.0 + offset_x,
			250.0 + center_offset_y
		)


func _set_horizontal_span(control: Control, left: float, right: float, offset_x: float) -> void:
	control.offset_left = left + offset_x
	control.offset_right = right + offset_x


func _apply_hand_container_rect() -> void:
	var layout := BattleHandLayout.calculate(hand_container.get_child_count())
	var start_x := float(layout.start_x) + _battle_content_offset.x
	var total_width := maxf(float(layout.total_width), 1.0)
	hand_container.offset_left = start_x
	hand_container.offset_right = start_x + total_width
	hand_container.offset_top = (
		500.0 if GameState.current_world_id == "meme_extraction" else 492.0
	) + _battle_content_offset.y
	hand_container.offset_bottom = 708.0 + _battle_content_offset.y


func _make_hud_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 10.0
	style.content_margin_top = 8.0
	style.content_margin_right = 10.0
	style.content_margin_bottom = 8.0
	return style


func _battle_background_texture(enemy_id: String) -> Texture2D:
	if GameState.current_world_id == "meme_extraction":
		var context: Dictionary = (
			GameState.extraction_run_state.encounter
			if GameState.extraction_run_state != null
			else {}
		)
		if str(context.get("contact_type", "")) == "extraction_contest":
			return ArtCatalog.background_texture("battle_extraction")
		if enemy_id == "mx_nest_master":
			return ArtCatalog.background_texture(
				"battle_nest_courtyard",
				PackedStringArray(["battle_treasure"])
			)
		if enemy_id == "mx_zero_maintainer":
			return ArtCatalog.background_texture(
				"battle_zero_maintenance",
				PackedStringArray(["battle_treasure"])
			)
		if enemy_id == "mx_vault_guardian":
			return ArtCatalog.background_texture("battle_treasure")
		return ArtCatalog.background_texture(
			"battle_version_garden",
			PackedStringArray(["battle_corridor"])
		)
	if GameState.current_world_id == "version_loop":
		var act_index := int(GameState.get_world_run_state_value("act_index", 1))
		if act_index == 3:
			return ArtCatalog.texture_from_path(
				"res://assets/sprites/bg/version_loop_graveyard.png"
			)
		if act_index == 2:
			return ArtCatalog.texture_from_path(
				"res://assets/sprites/bg/version_loop_tide_plaza.png"
			)
		return ArtCatalog.texture_from_path(
			"res://assets/sprites/bg/version_loop_warmup.png"
		)
	if enemy_id == "employment_pressure":
		return ArtCatalog.texture_from_path(
			"res://assets/sprites/bg/battle_finale.png"
		)
	if _is_ai_battle:
		return ArtCatalog.texture_from_path(
			"res://assets/sprites/bg/battle_interview.png"
		)
	return ArtCatalog.texture_from_path(
		"res://assets/sprites/bg/battle_classroom.png"
	)

func _create_player() -> Character:
	return GameState.create_battle_player()


func _request_ui_update() -> void:
	if _ui_update_queued:
		return
	_ui_update_queued = true
	call_deferred("_flush_ui_update")


func _flush_ui_update() -> void:
	_ui_update_queued = false
	if not is_inside_tree() or _battle == null:
		return
	_update_ui()


func _update_ui() -> void:
	if GameState.extraction_run_state != null and GameState.current_world_id == "meme_extraction" and GameState.extraction_run_state.gameplay_version == 2:
		skill_button.hide()
	if GameState.current_world_id == "meme_extraction":
		PaperTheme.schedule(self)
	if not _is_ai_battle:
		enemy_name_label.text = _battle.enemy.display_name
		var specialty := ""
		if _enemy_res != null:
			specialty = str(_enemy_res.specialty)
		var affix_text := _battle.get_elite_affix_text()
		if not affix_text.is_empty():
			specialty = "%s\n词缀：%s" % [specialty, affix_text] if not specialty.is_empty() else "词缀：%s" % affix_text
		enemy_hp_label.text = "HP: %d/%d 护盾: %d" % [_battle.enemy.hp, _battle.enemy.max_hp, _battle.enemy.shield]
		if specialty != "":
			enemy_intent_label.text = "特长：%s\n意图: %s" % [specialty, _battle.get_enemy_intent_text()]
		else:
			enemy_intent_label.text = "意图: %s" % _battle.get_enemy_intent_text()
		if _enemy_res != null and _enemy_res.weakness != "":
			enemy_intent_label.tooltip_text = "弱点：%s" % _enemy_res.weakness
	else:
		var banner: Label = ai_banner.get_node("BannerLabel")
		banner.text = "⚠ 精英遭遇：%s　生命 %d/%d　护盾 %d" % [
			_battle.enemy.display_name,
			_battle.enemy.hp,
			_battle.enemy.max_hp,
			_battle.enemy.shield,
		]
		_refresh_ai_actions(_battle.get_enemy_intent_id())

	player_hp_label.text = "♥ 生命 %d/%d　护盾 %d" % [_battle.player.hp, _battle.player.max_hp, _battle.player.shield]
	player_spirit_label.text = "◆ 精神 %d/%d" % [_battle.player.spirit, _battle.player.max_spirit]
	energy_label.text = "⚡ 能量 %d/%d" % [_battle.energy, _battle.max_energy]
	if GameState.current_world_id == "meme_extraction" and GameState.extraction_run_state != null:
		var run_state = GameState.extraction_run_state
		var resource := _battle.get_world_resource_snapshot()
		var phase := ExtractionPressureSystem.get_hunt_phase(
			int(run_state.hunt.get("global", 0))
		)
		battle_title.text = "%s协议" % {
			"pity": "概率校准",
			"record": "复演脚本",
			"trending": "话题热榜",
		}.get(run_state.protocol_id, "概率校准")
		if run_state.gameplay_version == 2: battle_title.text = "复制" if run_state.protocol_id == "record" else "蓄势"
		player_title.text = "弥默"
		player_title.tooltip_text = "弥默 · 模因回收员"
		turn_label.text = "回合 %d" % _battle.turn_count
		turn_label.tooltip_text = "战斗回合 %d" % _battle.turn_count
		cargo_label.text = "货物 %d/%d" % [
			CargoSystemScript.used_slots(run_state),
			int(run_state.inventory.get("cargo_capacity", 6)),
		]
		cargo_label.tooltip_text = "携带空间 %d/%d" % [
			CargoSystemScript.used_slots(run_state),
			int(run_state.inventory.get("cargo_capacity", 6)),
		]
		pressure_label.text = "◉ %d%%" % [
			int(run_state.hunt.get("global", 0)),
		]
		global_hunt_bar.value = int(run_state.hunt.get("global", 0))
		global_hunt_value.text = "追猎 %d%%" % int(run_state.hunt.get("global", 0))
		global_hunt_value.tooltip_text = "世界追猎 %d%% · %s" % [int(run_state.hunt.get("global", 0)), str(phase.get("name", "潜伏"))]
		combo_hunt_bar.value = int(run_state.hunt.get("combo", 0))
		combo_hunt_value.text = "连猎 %d/5" % int(run_state.hunt.get("combo", 0))
		combo_hunt_value.tooltip_text = "连续狩猎 %d/5" % int(run_state.hunt.get("combo", 0))
		character_resource_label.visible = true
		var script_label := str(resource.get("script_label", "空槽"))
		character_resource_label.text = (
			"◆ 保底 %d/%d　最近 %s\n"
			+ "▣ 脚本 %s　复演 %d%%\n"
			+ "● 热度 %d/%d　%s　短评 %d\n"
			+ "↔ 协议转译 %d/2"
		) % [
			int(resource.get("pity", 0)),
			int(resource.get("pity_cap", 6)),
			{"miss": "歪", "hit": "出货"}.get(str(resource.get("last_fate_outcome", "")), "—"),
			script_label,
			int(resource.get("script_strength", 60)),
			int(resource.get("heat", 0)),
			int(resource.get("heat_cap", 10)),
			"热榜" if int(resource.get("heat", 0)) >= int(resource.get("heat_threshold", 5)) else "蓄势",
			int(resource.get("comments", 0)),
			int(resource.get("translation", 0)),
		]
		if run_state.gameplay_version == 2:
			character_resource_label.text = "复制双槽" if run_state.protocol_id == "record" else "蓄势 %d/10" % int(resource.get("heat",0))
		character_resource_label.add_theme_color_override("font_color", UIColors.BORDER_CYAN_BRIGHT)
	elif GameState.current_world_id == "version_loop":
		var act_index := int(GameState.get_world_run_state_value("act_index", 1))
		var act_name := "版本坟场" if act_index == 3 else ("活动高峰" if act_index == 2 else "新服预热")
		battle_title.text = "版本回环 · %s" % act_name
		var title := "模因回收员" if GameState.player_character_id == "mimo" else ("流程代行员" if GameState.player_character_id == "xunji" else ("舆潮主播" if GameState.player_character_id == "feilan" else "概率校准师"))
		player_title.text = "%s · %s" % [Config.characters[GameState.player_character_id].name, title]
		turn_label.text = "第%d幕　第 %d 回合" % [act_index, _battle.turn_count]
		var maintenance := int(GameState.get_world_run_state_value("maintenance_clock", 0))
		pressure_label.text = "维护 %s" % ("●".repeat(maintenance) + "○".repeat(4 - maintenance))
		character_resource_label.visible = true
		if GameState.player_character_id == "feilan":
			var heat := int(GameState.get_character_run_state_value("heat", 0))
			var comments := int(GameState.get_character_run_state_value("short_comments_played", 0))
			character_resource_label.text = "◉ 热度 %d/10　%s　短评 %d" % [heat, "热榜" if heat >= 5 else "蓄势", comments]
			character_resource_label.add_theme_color_override("font_color", UIColors.DANGER_RED if heat >= 5 else UIColors.AI_PURPLE)
		elif GameState.player_character_id == "xunji":
			var script_label := str(GameState.get_character_run_state_value("script_label", "空脚本"))
			var sequence := str(GameState.get_character_run_state_value("recent_sequence", ""))
			character_resource_label.text = "◉ 脚本：%s　牌序：%s" % [script_label, sequence if not sequence.is_empty() else "—"]
			character_resource_label.add_theme_color_override("font_color", UIColors.BORDER_CYAN_BRIGHT)
		elif GameState.player_character_id == "mimo":
			var shards := int(GameState.get_character_run_state_value("meme_shards", 0))
			var meme_tag := str(GameState.get_character_run_state_value("meme_tag", "空白"))
			character_resource_label.text = "◉ 模因片 %d/12　标签：%s" % [shards, meme_tag]
			character_resource_label.add_theme_color_override("font_color", UIColors.AI_PURPLE)
		else:
			var pity := int(GameState.get_character_run_state_value("pity", 0))
			var last_result := str(GameState.get_character_run_state_value("last_random_outcome", ""))
			var result_text: String = str({"miss": "歪", "hit": "出货"}.get(last_result, "未结算"))
			character_resource_label.text = "◉ 保底 %d/6　最近：%s" % [pity, result_text]
			character_resource_label.add_theme_color_override("font_color", UIColors.ACCENT_GOLD if pity >= 6 else UIColors.BORDER_CYAN_BRIGHT)
	else:
		player_spirit_label.visible = true
		turn_label.text = "第%d天 第%d回合" % [GameState.day_count, _battle.turn_count]
		pressure_label.text = "压力等级 %d" % maxi(1, GameState.run_progress + 1)
		cargo_label.text = ""
		character_resource_label.visible = false
	var deck_total := _battle.player.deck.size()
	var is_extraction_battle := GameState.current_world_id == "meme_extraction"
	draw_pile_label.text = ("抽牌 %d" if is_extraction_battle else "▤ %d") % _battle.player.draw_pile.size()
	deck_total_label.text = ("牌库 %d" if is_extraction_battle else "▦ %d") % deck_total
	draw_pile_label.tooltip_text = "开局会先抽到手牌；抽完后从弃牌堆洗回。"
	deck_total_label.tooltip_text = "牌库共 %d 张牌" % deck_total
	discard_pile_label.text = ("弃牌 %d" if is_extraction_battle else "▥ %d") % _battle.player.discard_pile.size()
	discard_pile_label.tooltip_text = "弃牌堆 %d 张；抽牌堆为空时会洗回。" % _battle.player.discard_pile.size()
	relic_grid.refresh(GameState.run_relic_ids)
	var usable_potion_slots: Array[bool] = []
	for slot_index in GameState.POTION_CAPACITY:
		usable_potion_slots.append(_battle.can_use_potion(slot_index))
	potion_bar.refresh(GameState.run_potion_ids, usable_potion_slots)
	if extraction_hud.visible:
		potion_bar.visible = not GameState.run_potion_ids.is_empty()

	_update_status_icons(enemy_status_container, _battle.enemy.statuses)
	_update_status_icons(player_status_container, _battle.player.statuses)
	if extraction_hud.visible:
		buff_panel.visible = false
		_refresh_compact_combat_hud()
	if not _defense_active and not _battle.has_world_choice_pending():
		message_label.text = _battle.get_turn_guide()
	if _decision_mode == "idle":
		_set_decision_state("idle")

	_rebuild_hand()

	end_turn_button.disabled = (
		_battle.state != Battle.BattleState.PLAYER_TURN
		or _defense_active
		or _feedback_lock
		or _battle.has_world_choice_pending()
	)
	skill_button.disabled = (
		not _battle.can_use_active_skill()
		or _defense_active
		or _feedback_lock
	)
	_refresh_active_skill_button()


func _rebuild_hand() -> void:
	## 手牌始终相对底部居中；牌多时自动缩宽，避免挤向右侧。
	_card_drag_active = false
	_target_card = null
	_hide_target_line()
	var previous_focus_owner := get_viewport().gui_get_focus_owner()
	var should_restore_card_focus := (
		not _initial_card_focus_assigned
		or previous_focus_owner == null
		or hand_container.is_ancestor_of(previous_focus_owner)
	)
	var previous_hand_counts := {}
	for card_id in _previous_hand_ids:
		previous_hand_counts[card_id] = int(previous_hand_counts.get(card_id, 0)) + 1
	while hand_container.get_child_count() > 0:
		var child: Node = hand_container.get_child(0)
		hand_container.remove_child(child)
		child.queue_free()

	var n: int = _battle.player.hand.size()
	var layout := BattleHandLayout.calculate(n)
	var card_w: float = layout.card_width
	var total_w: float = layout.total_width
	var start_x: float = layout.start_x + _battle_content_offset.x
	var sep: float = layout.separation

	hand_container.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_container.offset_left = start_x
	hand_container.offset_top = (
		500.0 if GameState.current_world_id == "meme_extraction" else 492.0
	) + _battle_content_offset.y
	hand_container.offset_right = start_x + maxf(total_w, 1.0)
	hand_container.offset_bottom = 708.0 + _battle_content_offset.y

	hand_container.add_theme_constant_override("separation", int(sep))
	var card_views: Array[Control] = []
	var current_hand_ids: Array[String] = []
	for i in n:
		var card: Resource = _battle.player.hand[i]
		var card_id := str(card.id)
		var matching_previous_count := int(previous_hand_counts.get(card_id, 0))
		var animate_entrance := matching_previous_count <= 0
		if matching_previous_count > 0:
			previous_hand_counts[card_id] = matching_previous_count - 1
		current_hand_ids.append(card_id)
		var card_view: Control = CARD_VIEW_SCENE.instantiate()
		card_view.custom_minimum_size = Vector2(
			card_w,
			188.0 if GameState.current_world_id == "meme_extraction" else 200.0
		)
		card_view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card_view.setup(card, i, animate_entrance)
		card_view.set_play_cost(_battle.get_card_cost(i))
		card_view.set_affordable(_battle.can_play_card(i))
		card_view.set_recommended(_battle.is_card_recommended(_battle.player.hand[i]))
		card_view.card_clicked.connect(_on_card_clicked)
		card_view.card_rejected.connect(_on_card_rejected)
		card_view.drag_started.connect(_on_card_drag_started.bind(card_view))
		card_view.drag_moved.connect(_on_card_drag_moved.bind(card_view))
		card_view.drag_ended.connect(_on_card_drag_ended.bind(card_view))
		card_view.mouse_entered.connect(_on_card_hover.bind(card_view))
		card_view.mouse_exited.connect(_on_card_unhover.bind(card_view))
		card_view.focus_entered.connect(_on_card_hover.bind(card_view))
		card_view.focus_exited.connect(_on_card_unhover.bind(card_view))
		var fan_center := float(n - 1) * 0.5
		card_view.rotation = deg_to_rad(clampf((float(i) - fan_center) * 3.6, -10.0, 10.0))
		hand_container.add_child(card_view)
		card_views.append(card_view)
	_previous_hand_ids = current_hand_ids
	call_deferred("_apply_hand_fan")
	_configure_hand_focus_navigation(card_views)
	var preferred_index := _preferred_card_focus_index()
	if (
		should_restore_card_focus
		and preferred_index >= 0
		and preferred_index < card_views.size()
	):
		_initial_card_focus_assigned = true
		card_views[preferred_index].call_deferred("grab_focus")
	elif should_restore_card_focus and preferred_index < 0:
		_initial_card_focus_assigned = true
		end_turn_button.call_deferred("grab_focus")


func _preferred_card_focus_index() -> int:
	for index in _battle.player.hand.size():
		if _battle.can_play_card(index) and _battle.is_card_recommended(_battle.player.hand[index]):
			return index
	for index in _battle.player.hand.size():
		if _battle.can_play_card(index):
			return index
	return -1


func _configure_hand_focus_navigation(card_views: Array[Control]) -> void:
	if card_views.is_empty():
		return
	for index in card_views.size():
		var card := card_views[index]
		card.focus_neighbor_left = card_views[maxi(0, index - 1)].get_path()
		card.focus_neighbor_right = (
			end_turn_button.get_path()
			if index == card_views.size() - 1
			else card_views[index + 1].get_path()
		)
		card.focus_neighbor_top = end_turn_button.get_path() if not skill_button.visible else skill_button.get_path()
		card.focus_neighbor_bottom = end_turn_button.get_path()
	var last_card: Control = card_views.back() as Control
	skill_button.focus_neighbor_left = last_card.get_path()
	skill_button.focus_neighbor_bottom = end_turn_button.get_path()
	end_turn_button.focus_neighbor_left = last_card.get_path()
	end_turn_button.focus_neighbor_top = last_card.get_path() if not skill_button.visible else skill_button.get_path()


func _apply_hand_fan() -> void:
	var count := hand_container.get_child_count()
	if count <= 1:
		return
	var center := float(count - 1) * 0.5
	for index in count:
		var card := hand_container.get_child(index) as Control
		if card == null:
			continue
		var base_y := float(card.get_meta("fan_base_y", card.position.y))
		card.set_meta("fan_base_y", base_y)
		card.position.y = base_y + absf(float(index) - center) * 4.0


func _update_status_icons(container: Control, statuses: Dictionary) -> void:
	var status_ids := statuses.keys()
	status_ids.sort()
	var signature_parts: PackedStringArray = []
	for status_id in status_ids:
		signature_parts.append("%s:%s" % [status_id, statuses[status_id]])
	var signature := "|".join(signature_parts)
	if str(container.get_meta("status_signature", "__uninitialized__")) == signature:
		return
	container.set_meta("status_signature", signature)
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	for status_id in status_ids:
		var icon: Control = STATUS_ICON_SCENE.instantiate()
		container.add_child(icon)
		icon.setup(status_id, statuses[status_id])


func _on_world_choice_requested(context: Dictionary) -> void:
	if _world_choice_panel != null and is_instance_valid(_world_choice_panel):
		_world_choice_panel.queue_free()
	_world_choice_panel = PanelContainer.new()
	_world_choice_panel.set_anchors_preset(Control.PRESET_CENTER)
	_world_choice_panel.position = Vector2(
		360.0 + _battle_content_offset.x,
		250.0 + _battle_content_offset.y * 0.5
	)
	_world_choice_panel.size = Vector2(560, 190)
	_world_choice_panel.z_index = 20
	add_child(_world_choice_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	_world_choice_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title := Label.new()
	title.text = str(context.get("title", "选择效果"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UIColors.ACCENT_GOLD)
	column.add_child(title)
	var description := Label.new()
	description.text = str(context.get("description", ""))
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	for choice in context.get("choices", []):
		if choice is not Dictionary:
			continue
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 42)
		button.text = str(choice.get("label", choice.get("id", "确认")))
		button.tooltip_text = str(choice.get("description", ""))
		button.pressed.connect(_resolve_world_choice.bind(str(choice.get("id", ""))))
		row.add_child(button)
	if row.get_child_count() > 0:
		(row.get_child(0) as Control).grab_focus()
	message_label.text = "等待选择：%s" % str(context.get("title", "效果"))
	_update_ui()


func _resolve_world_choice(choice_id: String) -> void:
	if choice_id.is_empty() or _battle == null or not _battle.resolve_world_choice(choice_id):
		return
	AudioManager.play_sfx("click")
	if _world_choice_panel != null and is_instance_valid(_world_choice_panel):
		_world_choice_panel.queue_free()
	_world_choice_panel = null
	message_label.text = ""
	_update_ui()


func _on_card_clicked(index: int) -> void:
	if _defense_active or _feedback_lock:
		return
	if index < 0 or index >= _battle.player.hand.size():
		return
	var card: Resource = _battle.player.hand[index]
	var card_type: String = str(card.type)
	_set_decision_state("targeting", str(card.name))
	_hide_target_line()
	var before := _combat_snapshot()
	_pending_outcome_impact_delay = (
		BattleStage.ATTACK_IMPACT_DELAY_SECONDS if card_type == "attack" else 0.0
	)
	if card_type == "attack":
		_hold_impact_display(before)
	if _battle.play_card(index):
		_dismiss_encounter_context()
		var after := _combat_snapshot()
		_set_decision_state("resolution", str(card.name))
		AudioManager.play_sfx("card_play")
		if card_type == "attack":
			_play_attack_animation(true, func() -> void:
				_release_impact_display()
				AudioManager.play_sfx("attack")
				_show_card_feedback(before, after)
			)
		elif card_type == "defense":
			AudioManager.play_sfx("shield")
			_show_card_feedback(before, after)
		elif card_type == "heal":
			AudioManager.play_sfx("heal")
			_show_card_feedback(before, after)
		else:
			_flash_intent()
			_show_card_feedback(before, after)
		if _battle.state == Battle.BattleState.PLAYER_TURN:
			_pending_outcome_impact_delay = 0.0
		if GameState.current_world_id != "version_loop":
			message_label.text = ""
		_queue_decision_reset(0.62)
	else:
		_pending_outcome_impact_delay = 0.0
		_release_impact_display()
		message_label.text = "能量不足或无法出牌"
		_set_decision_state("targeting", message_label.text)
		_queue_decision_reset(0.4)


func _on_card_rejected(_index: int) -> void:
	var reason := str(_battle.get_card_immediate_preview(_index).get("reason", ""))
	message_label.text = reason if not reason.is_empty() else "能量不足：请选择费用不高于当前能量的卡牌"
	_set_decision_state("targeting", "能量不足")
	_queue_decision_reset(0.4)
	AudioManager.play_sfx("click")


func _combat_snapshot() -> Dictionary:
	return {
		"player_hp": _battle.player.hp,
		"player_shield": _battle.player.shield,
		"player_spirit": _battle.player.spirit,
		"player_statuses": _battle.player.statuses.duplicate(true),
		"enemy_hp": _battle.enemy.hp,
		"enemy_shield": _battle.enemy.shield,
		"enemy_statuses": _battle.enemy.statuses.duplicate(true),
		"intent_id": _battle.get_enemy_intent_id(),
		"intent_text": _battle.get_enemy_intent_text(),
		"intent_preview": _battle.get_enemy_intent_preview().duplicate(true),
		"intent_response_type": _battle.get_intent_response_type(),
	}


func _hold_impact_display(snapshot: Dictionary) -> void:
	_impact_display_snapshot = snapshot.duplicate(true)


func _release_impact_display() -> void:
	if _impact_display_snapshot.is_empty():
		return
	_impact_display_snapshot.clear()
	_request_ui_update()


func _show_card_feedback(before: Dictionary, after: Dictionary) -> void:
	if not is_instance_valid(battle_stage):
		return
	var enemy_damage := int(before.enemy_hp) - int(after.enemy_hp)
	var enemy_shield_loss := maxi(0, int(before.enemy_shield) - int(after.enemy_shield))
	var player_damage := int(before.player_hp) - int(after.player_hp)
	var player_shield_loss := maxi(0, int(before.player_shield) - int(after.player_shield))
	var shield_gain := int(after.player_shield) - int(before.player_shield)
	var heal_gain := int(after.player_hp) - int(before.player_hp)
	var spirit_loss := int(before.player_spirit) - int(after.player_spirit)
	if enemy_damage > 0 or enemy_shield_loss > 0:
		var enemy_feedback := "-%d" % enemy_damage if enemy_damage > 0 else ""
		if enemy_shield_loss > 0:
			enemy_feedback += "%s破盾 -%d" % [
				" · " if not enemy_feedback.is_empty() else "",
				enemy_shield_loss,
			]
		battle_stage.show_feedback(
			enemy_feedback,
			true,
			UIColors.DANGER_RED if enemy_damage > 0 else UIColors.ACCENT_GOLD
		)
	if player_damage > 0 or player_shield_loss > 0:
		var player_feedback := "-%d" % player_damage if player_damage > 0 else ""
		if player_shield_loss > 0:
			player_feedback += "%s护盾 -%d" % [
				" · " if not player_feedback.is_empty() else "",
				player_shield_loss,
			]
		battle_stage.show_feedback(player_feedback, false, UIColors.DANGER_RED)
	if shield_gain > 0:
		battle_stage.show_feedback("+%d 护盾" % shield_gain, false, UIColors.BORDER_CYAN_BRIGHT)
		battle_stage.pulse_figure(false, Color(0.55, 1.25, 1.35))
	if heal_gain > 0:
		battle_stage.show_feedback("+%d 生命" % heal_gain, false, UIColors.SUCCESS_GREEN)
		battle_stage.pulse_figure(false, Color(0.65, 1.35, 0.75))
	if spirit_loss > 0:
		battle_stage.show_feedback("-%d 精神" % spirit_loss, false, UIColors.SPIRIT_BLUE)
	_show_status_delta(before.enemy_statuses, after.enemy_statuses, true)
	_show_status_delta(before.player_statuses, after.player_statuses, false)


func _show_status_delta(before: Dictionary, after: Dictionary, on_enemy: bool) -> void:
	for status_id in after:
		var added := int(after[status_id]) - int(before.get(status_id, 0))
		if added > 0:
			var info := Status.get_status_info(str(status_id))
			var color := UIColors.DANGER_RED if info.get("is_debuff", false) else UIColors.SUCCESS_GREEN
			battle_stage.show_feedback("%s +%d" % [info.get("name", status_id), added], on_enemy, color)


func _flash_intent() -> void:
	var tw := create_tween()
	tw.tween_property(enemy_intent_label, "modulate", UIColors.ACCENT_GOLD, 0.08)
	tw.tween_property(enemy_intent_label, "modulate", Color.WHITE, 0.18)


func _play_attack_animation(
	from_player: bool,
	impact_callback: Callable = Callable()
) -> void:
	battle_stage.play_attack(from_player, impact_callback)


func _on_end_turn() -> void:
	if _defense_active or _feedback_lock:
		return
	AudioManager.play_sfx("click")
	var context := _battle.begin_defense_window()
	if bool(context.get("enabled", false)):
		_start_defense_window(context)
		return
	_complete_enemy_turn_without_window()


func _complete_enemy_turn_without_window() -> void:
	var intent_id: String = _battle.get_enemy_intent_id()
	var before := _combat_snapshot()
	if _is_attack_intent(intent_id):
		_hold_impact_display(before)
	_pending_outcome_impact_delay = (
		BattleStage.ATTACK_IMPACT_DELAY_SECONDS if _is_attack_intent(intent_id) else 0.0
	)
	_battle.end_player_turn()
	_pending_outcome_impact_delay = 0.0
	var after := _combat_snapshot()
	_show_enemy_turn_feedback(intent_id, before, after, "")


func _start_defense_window(context: Dictionary) -> void:
	_defense_active = true
	_defense_context = context
	_defense_elapsed = 0.0
	# 窗口总从敌方落点开始，玩家必须主动换位或承担精准反驳风险。
	_defense_lane = int(context.get("danger_lane", 1))
	defense_window.visible = true
	_set_decision_state("defense")
	_hide_target_line()
	message_label.visible = false
	end_turn_button.disabled = true
	skill_button.disabled = true
	end_turn_button.text = "答辩中…"
	defense_title.text = "答辩窗口 · %s" % _intent_short_name(str(context.get("intent_id", "")))
	defense_timing_bar.value = 0.0
	battle_stage.show_defense_lanes(int(context.get("danger_lane", 1)), _defense_lane)
	_refresh_defense_lane_buttons()
	defense_confirm_button.grab_focus()


func _set_defense_lane(lane: int) -> void:
	if not _defense_active:
		return
	_defense_lane = clampi(lane, 0, 2)
	battle_stage.show_defense_lanes(int(_defense_context.get("danger_lane", 1)), _defense_lane)
	_refresh_defense_lane_buttons()
	AudioManager.play_sfx("click")


func _refresh_defense_lane_buttons() -> void:
	var buttons := [defense_left_button, defense_center_button, defense_right_button]
	for i in buttons.size():
		var button := buttons[i] as Button
		button.modulate = UIColors.ACCENT_GOLD if i == _defense_lane else Color.WHITE
		button.text = ["A / ←  左位", "中位", "D / →  右位"][i]
		if i == int(_defense_context.get("danger_lane", 1)):
			button.text += "  ⚠"


func _resolve_defense_window(confirmed: bool) -> void:
	if not _defense_active:
		return
	var duration := maxf(0.01, float(_defense_context.get("duration", 1.5)))
	var normalized := clampf(_defense_elapsed / duration, 0.0, 1.0)
	var danger_lane := int(_defense_context.get("danger_lane", 1))
	var perfect_center := float(_defense_context.get("perfect_center", 0.72))
	var perfect_width := float(_defense_context.get("perfect_width", 0.1))
	var outcome := "miss"
	if _defense_lane != danger_lane:
		outcome = "dodge"
	elif confirmed and absf(normalized - perfect_center) <= perfect_width:
		outcome = "perfect"
	elif confirmed:
		outcome = "brace"

	var context := _defense_context.duplicate(true)
	var intent_id := _battle.get_enemy_intent_id()
	var before := _combat_snapshot()
	_defense_active = false
	_defense_context.clear()
	defense_window.visible = false
	message_label.visible = true
	end_turn_button.text = "结束回合"
	battle_stage.hide_defense_lanes(outcome)
	_set_decision_state("resolution", _intent_short_name(intent_id))
	_queue_decision_reset(0.8)
	_pending_outcome_impact_delay = (
		BattleStage.ATTACK_IMPACT_DELAY_SECONDS
		if (_is_attack_intent(intent_id) or outcome == "perfect")
		else 0.0
	)
	if _pending_outcome_impact_delay > 0.0:
		_hold_impact_display(before)
	if not _battle.resolve_defense_window(outcome, context):
		_pending_outcome_impact_delay = 0.0
		_release_impact_display()
		return
	_pending_outcome_impact_delay = 0.0
	var after := _combat_snapshot()
	_show_enemy_turn_feedback(intent_id, before, after, outcome)


func _show_enemy_turn_feedback(intent_id: String, before: Dictionary, after: Dictionary, outcome: String) -> void:
	var damage_taken := int(before.player_hp) - int(after.player_hp)
	var shield_lost := maxi(0, int(before.player_shield) - int(after.player_shield))
	var counter_damage := int(before.enemy_hp) - int(after.enemy_hp)
	_feedback_lock = true
	end_turn_button.disabled = true
	skill_button.disabled = true
	_set_decision_state("enemy", _intent_short_name(intent_id))
	var impact_feedback := func() -> void:
		_release_impact_display()
		if (damage_taken > 0 or shield_lost > 0) and is_instance_valid(battle_stage):
			var player_feedback := "-%d" % damage_taken if damage_taken > 0 else ""
			if shield_lost > 0:
				player_feedback += "%s护盾 -%d" % [
					" · " if not player_feedback.is_empty() else "",
					shield_lost,
				]
			battle_stage.show_feedback(player_feedback, false, UIColors.DANGER_RED)
			_vibrate_controllers(0.25, 0.65, 0.18)
		if counter_damage > 0 and outcome == "perfect":
			battle_stage.show_feedback(
				"反驳 -%d" % counter_damage, true, UIColors.ACCENT_GOLD
			)
		match outcome:
			"perfect":
				message_label.text = "精准反驳：打断行动并反击，下回合 +1 能量"
				AudioManager.play_sfx("perfect")
				_vibrate_controllers(0.45, 0.35, 0.16)
			"dodge":
				message_label.text = "换位成功：伤害减半并避开控制效果"
				AudioManager.play_sfx("dodge")
			"brace":
				message_label.text = "正面招架：获得护盾并降低 25% 伤害"
				AudioManager.play_sfx("brace")
			"miss":
				message_label.text = "答辩失误：承受完整行动"
				AudioManager.play_sfx("damage")
			_:
				message_label.text = "敌方行动已结算：%s" % _intent_short_name(intent_id)
				if damage_taken > 0:
					AudioManager.play_sfx("damage")
		_set_decision_state("resolution", _intent_short_name(intent_id))
		_queue_decision_reset(0.62)

	if outcome == "perfect" and counter_damage > 0:
		_play_attack_animation(true, impact_feedback)
	elif _is_attack_intent(intent_id):
		_play_attack_animation(false, impact_feedback)
	else:
		impact_feedback.call()
	_queue_feedback_release(0.46 if _is_attack_intent(intent_id) or outcome == "perfect" else 0.28)


func _is_attack_intent(intent_id: String) -> bool:
	return intent_id in [
		"attack",
		"multi_attack",
		"heavy_attack",
		"drain",
		"special_attack",
		"ask_algorithm",
		"resume_challenge",
		"question_method",
		"desk_reject",
		"bleed_attack",
	]


func _queue_feedback_release(delay: float) -> void:
	if _feedback_release_tween != null and _feedback_release_tween.is_valid():
		_feedback_release_tween.kill()
	_feedback_release_tween = create_tween()
	_feedback_release_tween.tween_interval(delay)
	_feedback_release_tween.tween_callback(_release_feedback_lock)


func _release_feedback_lock() -> void:
	_feedback_lock = false
	_feedback_release_tween = null
	_request_ui_update()

func _on_skill() -> void:
	if _defense_active or _feedback_lock:
		return
	if _battle.use_active_skill():
		AudioManager.play_sfx("heal")
		_refresh_active_skill_button()
	else:
		var reason := _battle.get_active_skill_unavailable_reason()
		message_label.text = "主动技能不可用：%s" % reason
		_set_decision_state("skill")
		_refresh_active_skill_button()


func _on_turn_changed(is_player_turn: bool) -> void:
	if is_player_turn:
		message_label.text = "第 %d 回合" % _battle.turn_count
		if not _defense_active:
			_set_decision_state("idle")
	else:
		# 下一玩家回合会抽取一整手新牌，不能被上一回合的同 ID 误判为旧牌。
		_previous_hand_ids.clear()
		message_label.text = "敌人回合"
		_set_decision_state("enemy")


func _on_skill_used(skill_name: String) -> void:
	message_label.text = "使用了 %s" % skill_name
	_set_decision_state("skill_used", skill_name)
	_queue_decision_reset(0.9)


func _on_world_rule_feedback(text: String) -> void:
	message_label.text = text
	_request_ui_update()


func _on_relic_triggered(relic_id: String, message: String) -> void:
	relic_grid.pulse(relic_id)
	_queue_relic_toast(relic_id, message)


func _on_relic_pressed(relic_id: String) -> void:
	var info := RelicCatalog.get_info(relic_id)
	_queue_relic_toast(relic_id, "%s：%s" % [
		info.get("name", relic_id),
		info.get("desc", ""),
	])


func _queue_relic_toast(relic_id: String, message: String) -> void:
	if relic_id.is_empty() or message.is_empty():
		return
	var info := RelicCatalog.get_info(relic_id)
	_queue_combat_toast(str(info.get("icon", "✦")), message)


func _on_potion_pressed(slot_index: int) -> void:
	if _battle.use_potion(slot_index):
		AudioManager.play_sfx("heal")
	else:
		message_label.text = "当前状态不需要或无法使用这瓶药水"


func _on_potion_used(potion_id: String, message: String) -> void:
	var info := PotionCatalog.get_info(potion_id)
	_queue_combat_toast(str(info.get("icon", "◈")), message)


func _queue_combat_toast(icon: String, message: String) -> void:
	if message.is_empty():
		return
	_relic_toast_queue.append({"icon": icon, "message": message})
	if not _relic_toast_active:
		_show_next_relic_toast()


func _show_next_relic_toast() -> void:
	if _relic_toast_queue.is_empty():
		relic_toast.visible = false
		_relic_toast_active = false
		return
	_relic_toast_active = true
	var trigger: Dictionary = _relic_toast_queue.pop_front()
	relic_toast_label.text = "%s  %s" % [trigger.get("icon", "✦"), trigger.get("message", "")]
	relic_toast.visible = true
	relic_toast_timer.start()


func _on_ai_decision_requested(context: Dictionary) -> void:
	_set_ai_strategy_ui("正在实时分析", "正在分析你的出牌、状态与资源，并调整应对策略……", UIColors.BORDER_CYAN_BRIGHT)
	AIClient.request_decision(context)


func _on_ai_decision_received(action_id: String, intent_text: String, ending_flag: String, source: String, request_token: int = -1) -> void:
	if request_token >= 0 and request_token != _battle.get_pending_ai_request_token():
		return
	var accepted := _battle.set_ai_decision(action_id, intent_text, ending_flag, request_token)
	GameState.player_stats["last_ending_flag"] = ending_flag
	var selected_id := _battle.get_enemy_intent_id()
	_refresh_ai_actions(selected_id)
	if not accepted:
		_set_ai_strategy_ui("安全策略已接管", _battle.get_enemy_intent_text(), UIColors.WARNING_ORANGE)
	elif source == "fallback":
		_set_ai_strategy_ui("安全策略已就绪", intent_text, UIColors.AI_PURPLE)
	else:
		_set_ai_strategy_ui("实时策略已更新", intent_text, UIColors.SUCCESS_GREEN)
	_update_ui()


func _on_ai_decision_failed(request_token: int = -1) -> void:
	if _is_ai_battle:
		if request_token >= 0 and not _battle.fail_ai_decision(request_token):
			return
		var selected_id := _battle.get_enemy_intent_id()
		_refresh_ai_actions(selected_id)
		_set_ai_strategy_ui("离线策略已就绪", _battle.get_enemy_intent_text(), UIColors.AI_PURPLE)
		message_label.text = "敌人已完成策略调整"


func _set_ai_strategy_ui(status: String, text: String, color: Color) -> void:
	if not _is_ai_battle:
		return
	ai_state_label.text = "策略状态：%s" % status
	ai_state_label.add_theme_color_override("font_color", color)
	ai_bubble_text.text = text if not text.is_empty() else "敌人正在观察你的行动。"


func _on_boss_phase_changed(phase_name: String) -> void:
	message_label.text = "Boss 进入阶段：%s" % phase_name
	AudioManager.play_bgm_for_phase("boss")


func _on_battle_ended(victory: bool) -> void:
	var outcome_impact_delay := _pending_outcome_impact_delay
	_pending_outcome_impact_delay = 0.0
	end_turn_button.disabled = true
	skill_button.disabled = true
	GameState.player_stats["last_battle_victory"] = victory
	GameState.player_stats["last_enemy_was_ai"] = _is_ai_battle
	if _battle != null and _battle.player != null:
		GameState.sync_from_battle_character(_battle.player)
	var is_extraction_battle := GameState.current_world_id == "meme_extraction"
	if is_extraction_battle:
		var remaining_hp := _battle.player.hp if _battle != null and _battle.player != null else 0
		GameState.complete_extraction_battle(victory, remaining_hp, _battle.enemy_escaped)
		if _battle.enemy_escaped:
			GameState.change_screen(GameState.Screen.EXTRACTION_MAP)
			return
	if outcome_impact_delay > 0.0:
		await get_tree().create_timer(outcome_impact_delay).timeout
	AudioManager.play_sfx("win" if victory else "lose")
	if victory:
		AudioManager.play_bgm_for_phase("victory")
		if not is_extraction_battle:
			var etype := str(_enemy_res.enemy_type) if _enemy_res else "normal"
			var ename := str(_enemy_res.name) if _enemy_res else _battle.enemy.display_name
			var eid := str(_enemy_res.id) if _enemy_res else _battle.enemy.id
			GameState.record_enemy_defeat(eid, ename, etype)
	await get_tree().create_timer(0.35).timeout
	await battle_stage.play_outcome(victory)
	if is_extraction_battle:
		GameState.change_screen(
			GameState.Screen.EXTRACTION_MAP
			if victory or GameState.SkyCityScript.enabled(GameState.extraction_run_state)
			else GameState.Screen.EXTRACTION_SUMMARY
		)
	else:
		GameState.change_screen(GameState.Screen.RESULT)


func _on_settings() -> void:
	GameState.change_screen(GameState.Screen.SETTINGS)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		_on_settings()
		get_viewport().set_input_as_handled()
		return
	if not _defense_active:
		return
	if event.is_action_pressed("move_left"):
		_set_defense_lane(_defense_lane - 1)
	elif event.is_action_pressed("move_right"):
		_set_defense_lane(_defense_lane + 1)
	elif event.is_action_pressed("ui_accept"):
		_resolve_defense_window(true)
	else:
		return
	get_viewport().set_input_as_handled()


func _vibrate_controllers(weak: float, strong: float, duration: float) -> void:
	if not Settings.controller_vibration:
		return
	for device_id in Input.get_connected_joypads():
		Input.start_joy_vibration(device_id, weak, strong, duration)


func _intent_short_name(intent_id: String) -> String:
	var names := {
		"attack": "快速追问",
		"heavy_attack": "高压重问",
		"shield": "建立护盾",
		"defend": "防守准备",
		"heal": "恢复生命",
		"counter": "反击蓄势",
		"charge": "蓄力准备",
		"stack_pressure": "压力施加",
		"ask_algorithm": "算法追问",
		"ask_ethics": "职业伦理",
		"resume_challenge": "简历质疑",
		"praise_then_pressure": "先夸后压",
		"reject_core_card": "拒绝核心",
		"demand_revision": "要求大修",
		"question_method": "质疑方法",
		"desk_reject": "直接拒稿",
		"hand_limit": "限制表达",
		"bleed_attack": "灵魂拷问",
	}
	return str(names.get(intent_id, intent_id))

func _refresh_v2_slots(resource: Dictionary) -> void:
	if _v2_slots_label == null:
		_v2_slots_label = Label.new()
		_v2_slots_label.name = "ScriptSlots"
		_v2_slots_label.position = Vector2(18, 116)
		_v2_slots_label.size = Vector2(265, 120)
		_v2_slots_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_v2_slots_label.add_theme_font_size_override("font_size", 14)
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("#eee8da")
		paper.content_margin_left = 8
		paper.content_margin_top = 6
		paper.content_margin_right = 8
		paper.content_margin_bottom = 6
		_v2_slots_label.add_theme_stylebox_override("normal", paper)
		_v2_slots_label.add_theme_color_override("font_color", Color("#322c24"))
		_compact_combat_hud.add_child(_v2_slots_label)
	var run = GameState.extraction_run_state
	if run.protocol_id == "record":
		var lines: Array[String] = []
		for i in 2:
			var entries: Array = resource.get("script_slots", [])
			if i >= entries.size():
				lines.append("%d  空槽" % (i+1))
				continue
			var entry: Dictionary = entries[i]
			var effects: Array[String] = []
			for effect in entry.effects:
				var kind := str(effect.type)
				var names := {"damage":"伤害","shield":"护盾","heal":"治疗","draw":"抽牌"}
				effects.append("%s%d" % [str(names.get(kind,effect.get("status_id",kind))), int(effect.get("value",0)) if names.has(kind) else int(effect.get("status_stacks",0))])
			lines.append("%d  %s · %s" % [i+1,entry.name," → ".join(effects)])
		lines.append("已存档：跨过本次回合结束" if resource.get("preserve_script",false) else "回合结束清空 · 存档可保留")
		if resource.get("record_armed",false): lines.append("正在录制：下一张可记录牌进入槽")
		_v2_slots_label.text = "\n".join(lines)
	else:
		_v2_slots_label.text = "蓄势 %d/10\n跨回合保留 · 释放每点造成2伤害" % int(resource.get("heat",0))
	combo_hunt_bar.hide()
	combo_hunt_value.hide()
	if GameState.SkyCityScript.enabled(run):
		global_hunt_bar.hide()
		global_hunt_value.hide()
		pressure_label.hide()
	_enemy_intent_detail.text = _battle.get_enemy_intent_text()
	_enemy_intent_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_enemy_intent_detail.custom_minimum_size.x = 250
	_enemy_intent_detail.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
