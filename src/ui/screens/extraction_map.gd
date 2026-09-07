extends Control
## 模因远征棋盘灰盒。所有行动先经 WorldTurnResolver 修改数据，再刷新表现。

const MovementResolverScript := preload("res://src/logic/extraction/movement_resolver.gd")
const WorldTurnResolverScript := preload("res://src/logic/extraction/world_turn_resolver.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const DeploymentDirectorScript := preload("res://src/logic/extraction/deployment_director.gd")
const ProtocolMapRulesScript := preload("res://src/logic/extraction/protocol_map_rules.gd")
const CargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const ContractSystemScript := preload("res://src/logic/extraction/contract_system.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const NodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const SupportSystemScript := preload("res://src/logic/extraction/support_system.gd")
const TutorialSystemScript := preload("res://src/logic/extraction/tutorial_system.gd")
const BehaviorLogScript := preload("res://src/logic/extraction/behavior_log.gd")

const MOVEMENT_IDS := [
	"mx_walk",
	"mx_line_dash",
	"mx_phase_jump",
	"mx_anchor_teleport",
]
const MOVEMENT_ITEM_IDS := {
	"mx_line_dash": "mx_acceleration_ticket",
	"mx_phase_jump": "mx_phase_key",
	"mx_anchor_teleport": "mx_teleport_beacon",
}
const UPGRADE_GROWTH_GLYPHS := {
	"max_hp": "♥",
	"restore_ap": "◆",
	"reveal": "◇",
	"cargo": "▣",
	"delay_deployment": "□",
	"combo_window": "↗",
	"pity_cap": "◎",
	"script_strength": "⟳",
	"heat_threshold": "✦",
}
const OBJECTIVE_STEP_COLOR := Color(0.49, 0.95, 0.9, 1.0)
const OBJECTIVE_TITLE_COLOR := Color(0.94, 0.98, 0.98, 1.0)
const OBJECTIVE_DETAIL_COLOR := Color(0.61, 0.76, 0.79, 1.0)
const IDLE_HINT_SECONDS := 5.0
const FOCUS_ROUTE_LIMIT := 3
const QUIET_ACTION_RECEIPT_DELAY_SECONDS := 0.24

@onready var back_button: Button = $Margin/VBox/Header/BackButton
@onready var state_label: Label = $Margin/VBox/Header/RunState
@onready var world_texture: TextureRect = $WorldTexture
@onready var board_view: Control = $Margin/VBox/Content/LeftColumn/BoardPanel/BoardView
@onready var objective_ribbon: PanelContainer = $Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon
@onready var objective_step: Label = $Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon/Margin/Row/Step
@onready var objective_title: Label = $Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon/Margin/Row/Copy/Title
@onready var objective_detail: Label = $Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon/Margin/Row/Copy/Detail
@onready var template_label: Label = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/Template
@onready var protocol_badge: PanelContainer = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/ProtocolBadge
@onready var protocol_badge_text: Label = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/ProtocolBadge/BadgeText
@onready var pressure_state: Label = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/PressureState
@onready var target_info: Label = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/TargetInfo
@onready var cost_preview: Label = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/CostPreview
@onready var action_feedback: Label = $Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/ActionFeedback
@onready var economy_state: Label = $Margin/VBox/Content/LeftColumn/Footer/EconomyState
@onready var contract_state: Label = $Margin/VBox/Content/LeftColumn/Footer/ContractState
@onready var mission_rail: PanelContainer = $Margin/VBox/Content/LeftColumn/MissionRail
@onready var mission_kicker: Label = $Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Kicker
@onready var mission_stage_panels: Array[PanelContainer] = [
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage1,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage2,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage3,
]
@onready var mission_stage_numbers: Array[Label] = [
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage1/Margin/Row/Number,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage2/Margin/Row/Number,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage3/Margin/Row/Number,
]
@onready var mission_stage_titles: Array[Label] = [
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage1/Margin/Row/Copy/Title,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage2/Margin/Row/Copy/Title,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage3/Margin/Row/Copy/Title,
]
@onready var mission_stage_details: Array[Label] = [
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage1/Margin/Row/Copy/Detail,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage2/Margin/Row/Copy/Detail,
	$Margin/VBox/Content/LeftColumn/MissionRail/Margin/Stages/Stage3/Margin/Row/Copy/Detail,
]
@onready var support_button: Button = $Margin/VBox/Content/LeftColumn/Footer/SupportButton
@onready var node_action_button: Button = $Margin/VBox/Content/LeftColumn/Footer/NodeActionButton
@onready var movement_buttons: Array[Button] = [
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/WalkButton,
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/DashButton,
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/JumpButton,
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/TeleportButton,
]
@onready var upgrade_panel: PanelContainer = $UpgradePanel
@onready var upgrade_context: Label = $UpgradePanel/Margin/VBox/HeaderMeta/Context
@onready var upgrade_timing: Label = $UpgradePanel/Margin/VBox/HeaderMeta/Timing
@onready var upgrade_journey_steps: Array[Label] = [
	$UpgradePanel/Margin/VBox/JourneyRail/Step1,
	$UpgradePanel/Margin/VBox/JourneyRail/Step2,
	$UpgradePanel/Margin/VBox/JourneyRail/Step3,
]
@onready var upgrade_title: Label = $UpgradePanel/Margin/VBox/Title
@onready var upgrade_queue_status: Label = $UpgradePanel/Margin/VBox/QueueStatus
@onready var upgrade_buttons: Array[Button] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1,
	$UpgradePanel/Margin/VBox/Choices/Choice2,
	$UpgradePanel/Margin/VBox/Choices/Choice3,
]
@onready var upgrade_types: Array[Label] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1/Type,
	$UpgradePanel/Margin/VBox/Choices/Choice2/Type,
	$UpgradePanel/Margin/VBox/Choices/Choice3/Type,
]
@onready var upgrade_arts: Array[TextureRect] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1/Art,
	$UpgradePanel/Margin/VBox/Choices/Choice2/Art,
	$UpgradePanel/Margin/VBox/Choices/Choice3/Art,
]
@onready var upgrade_glyphs: Array[Label] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1/Glyph,
	$UpgradePanel/Margin/VBox/Choices/Choice2/Glyph,
	$UpgradePanel/Margin/VBox/Choices/Choice3/Glyph,
]
@onready var upgrade_names: Array[Label] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1/Name,
	$UpgradePanel/Margin/VBox/Choices/Choice2/Name,
	$UpgradePanel/Margin/VBox/Choices/Choice3/Name,
]
@onready var upgrade_effects: Array[Label] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1/Effect,
	$UpgradePanel/Margin/VBox/Choices/Choice2/Effect,
	$UpgradePanel/Margin/VBox/Choices/Choice3/Effect,
]
@onready var upgrade_states: Array[Label] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1/State,
	$UpgradePanel/Margin/VBox/Choices/Choice2/State,
	$UpgradePanel/Margin/VBox/Choices/Choice3/State,
]
@onready var interaction_panel: PanelContainer = $InteractionPanel
@onready var interaction_scrim: ColorRect = $InteractionScrim
@onready var interaction_context: Label = $InteractionPanel/Margin/VBox/HeaderMeta/Context
@onready var interaction_timing: Label = $InteractionPanel/Margin/VBox/HeaderMeta/Timing
@onready var interaction_journey_steps: Array[Label] = [
	$InteractionPanel/Margin/VBox/JourneyRail/Step1,
	$InteractionPanel/Margin/VBox/JourneyRail/Step2,
	$InteractionPanel/Margin/VBox/JourneyRail/Step3,
]
@onready var interaction_title: Label = $InteractionPanel/Margin/VBox/Title
@onready var interaction_art: TextureRect = $InteractionPanel/Margin/VBox/EventArt
@onready var interaction_detail: Label = $InteractionPanel/Margin/VBox/Detail
@onready var interaction_actions_grid: GridContainer = $InteractionPanel/Margin/VBox/Actions
@onready var interaction_buttons: Array[Button] = [
	$InteractionPanel/Margin/VBox/Actions/Action1,
	$InteractionPanel/Margin/VBox/Actions/Action2,
	$InteractionPanel/Margin/VBox/Actions/Action3,
	$InteractionPanel/Margin/VBox/Actions/Action4,
	$InteractionPanel/Margin/VBox/Actions/Action5,
	$InteractionPanel/Margin/VBox/Actions/Action6,
	$InteractionPanel/Margin/VBox/Actions/Action7,
	$InteractionPanel/Margin/VBox/Actions/Action8,
]
@onready var interaction_close_button: Button = $InteractionPanel/Margin/VBox/CloseButton
@onready var tutorial_panel: PanelContainer = $TutorialPanel
@onready var tutorial_title: Label = $TutorialPanel/Margin/VBox/Title
@onready var tutorial_body: Label = $TutorialPanel/Margin/VBox/Body
@onready var tutorial_ack_button: Button = $TutorialPanel/Margin/VBox/Actions/AckButton
@onready var tutorial_skip_button: Button = $TutorialPanel/Margin/VBox/Actions/SkipButton
@onready var side_panel: PanelContainer = $Margin/VBox/Content/SidePanel
@onready var side_scroll: ScrollContainer = $Margin/VBox/Content/SidePanel/SideScroll

var state: Variant = null
var selected_movement_id := "mx_walk"
var current_preview: Dictionary = {}
var interaction_actions: Array[Dictionary] = []
var pending_tutorial_triggers: Array[String] = []
var dossier_panel: PanelContainer = null
var dossier_category: Label = null
var dossier_title: Label = null
var dossier_version: Label = null
var dossier_risk: Label = null
var dossier_meta: Label = null
var dossier_meta_panel: PanelContainer = null
var dossier_decision_outcome: Label = null
var dossier_outcome_value := ""
var dossier_image_title: Label = null
var dossier_image: TextureRect = null
var dossier_section: Label = null
var dossier_route: Label = null
var dossier_enter_button: Button = null
var route_reselect_button: Button = null
var side_layout: VBoxContainer = null
var dossier_action_dock: PanelContainer = null
var dossier_loot_icons: Array[TextureRect] = []
var dossier_loot_glyphs: Array[Label] = []
var dossier_loot_labels: Array[Label] = []
var dossier_loot_frames: Array[PanelContainer] = []
var dossier_reward_title: Label = null
var dossier_optional_sections: Array[Control] = []
var dossier_tutorial_image_sections: Array[Control] = []
var dossier_detail_sections: Array[Control] = []
var dossier_normal_min_height := 0.0
var movement_rail: HBoxContainer = null
var dossier_route_from: Label = null
var dossier_route_arrow: Label = null
var dossier_route_to: Label = null
var dossier_route_comparison: Label = null
var dossier_route_panel: PanelContainer = null
var route_shortlist_panel: PanelContainer = null
var route_shortlist_heading: Label = null
var route_shortlist_buttons: Array[Button] = []
var route_shortlist_badges: Array[Label] = []
var route_shortlist_titles: Array[Label] = []
var route_shortlist_details: Array[Label] = []
var route_shortlist_risks: Array[Label] = []
var route_shortlist_roles: Array[String] = []
var dossier_coord: Array = []
var dossier_known := false
var focus_route_coords: Array[Array] = []
var reachable_route_count := 0
var _objective_feedback_tween: Tween = null
var _action_feedback_sequence_tween: Tween = null
var _action_feedback_sequence_active := false
var _pending_action_receipt: Dictionary = {}
var movement_title_label: Label = null
var _idle_hint_timer: Timer = null
var _last_macro_goal_stage := -1
var _macro_goal_tween: Tween = null
var _dossier_tutorial_mode := false


func _ready() -> void:
	PaperTheme.schedule(self)
	world_texture.texture = ArtCatalog.background_texture("map")
	world_texture.modulate = Color.WHITE
	_configure_top_bar()
	if GameState.extraction_run_state == null:
		GameState.start_extraction_run()
	state = GameState.extraction_run_state
	_idle_hint_timer = Timer.new()
	_idle_hint_timer.one_shot = true
	_idle_hint_timer.wait_time = IDLE_HINT_SECONDS
	_idle_hint_timer.timeout.connect(_on_idle_hint_timeout)
	add_child(_idle_hint_timer)
	var generation := GameState.ensure_extraction_board()
	if not bool(generation.get("valid", false)):
		action_feedback.text = "地图生成失败：%s" % generation.get("reason", "未知错误")
	else:
		var topology_migration: Dictionary = generation.get("topology_migration", {})
		if bool(topology_migration.get("migrated", false)):
			GameState.save_extraction_checkpoint()
	back_button.pressed.connect(_return_to_world_select)
	# 悬停只负责棋盘高亮，档案与路线必须由明确选择更新。
	board_view.target_selected.connect(_preview_target_from_input)
	board_view.world_response_started.connect(_on_world_response_started)
	board_view.world_response_finished.connect(_on_world_response_finished)
	_build_archive_dossier()
	resized.connect(_fit_side_dossier_height)
	call_deferred("_fit_side_dossier_height")
	for index in movement_buttons.size():
		movement_buttons[index].pressed.connect(_select_movement.bind(MOVEMENT_IDS[index]))
	_refresh_movement_art()
	for index in upgrade_buttons.size():
		upgrade_buttons[index].pressed.connect(_select_upgrade.bind(index))
	_configure_upgrade_panel()
	for index in interaction_buttons.size():
		interaction_buttons[index].pressed.connect(_select_interaction.bind(index))
	support_button.pressed.connect(_show_support_actions)
	node_action_button.pressed.connect(_open_current_node)
	interaction_close_button.pressed.connect(_on_interaction_close_requested)
	tutorial_ack_button.pressed.connect(_close_tutorial)
	tutorial_skip_button.pressed.connect(_skip_tutorial)
	_refresh_all()
	# 档案图谱本身就是第一层教学，不再用大弹窗遮住右侧档案；首次移动后仍会给出渐进提示。
	action_feedback.text = "选择橙色节点，确认后进入。地点图标固定；红色五边形是会行动的敌方棋子。"
	if not state.encounter.is_empty():
		action_feedback.text = "检测到未完成接战，正在恢复战斗……"
		call_deferred("_resume_pending_encounter")
		return
	var last_apply = GameState.player_stats.get("last_extraction_apply", {})
	if last_apply is Dictionary and bool(last_apply.get("applied", false)):
		action_feedback.text = "战斗返回：移除 %s，获得 %d 局内经验；地图 Tick 未额外推进。" % [
			str(last_apply.get("removed_entity_id", "")),
			int(last_apply.get("run_xp", 0)),
		]
		GameState.player_stats.erase("last_extraction_apply")
		var returned_node: Dictionary = last_apply.get("node", {})
		if str(returned_node.get("kind", "")) in ["loot", "treasure"]:
			action_feedback.text += "\n%s" % _describe_node_result(returned_node)
	if not state.inventory.get("pending_reward_choices", {}).is_empty():
		call_deferred("_show_reward_choices")
	else:
		_show_pending_upgrade()
	if (
		state.inventory.get("pending_reward_choices", {}).is_empty()
		and not state.inventory.get("pending_node_reward", {}).is_empty()
	):
		call_deferred("_show_cargo_resolution")
	board_view.grab_focus()
	_restart_idle_hint_timer()


func _input(event: InputEvent) -> void:
	var active_input := false
	if event is InputEventMouseMotion:
		active_input = (event as InputEventMouseMotion).relative.length_squared() > 0.1
	elif event is InputEventMouseButton:
		active_input = (event as InputEventMouseButton).pressed
	elif event is InputEventKey:
		active_input = (event as InputEventKey).pressed and not (event as InputEventKey).echo
	elif event is InputEventJoypadButton:
		active_input = (event as InputEventJoypadButton).pressed
	elif event is InputEventJoypadMotion:
		active_input = absf((event as InputEventJoypadMotion).axis_value) >= 0.5
	if active_input:
		_restart_idle_hint_timer()


func _restart_idle_hint_timer() -> void:
	if _idle_hint_timer != null and is_inside_tree():
		_idle_hint_timer.start(IDLE_HINT_SECONDS)


func _on_idle_hint_timeout() -> void:
	if (
		state == null
		or tutorial_panel.visible
		or upgrade_panel.visible
		or interaction_panel.visible
	):
		_restart_idle_hint_timer()
		return
	var pulse_coord: Array = []
	var focus_range := _focus_candidate_range_text()
	var title_text := (
		"优先查看%s" % focus_range
		if not focus_route_coords.is_empty()
		else "选择一个橙色发光节点"
	)
	var detail_text := (
		"地图上的%s是优先候选，细橙仍可选；确认键查看，再次确认进入" % focus_range
		if reachable_route_count > focus_route_coords.size()
		else "方向键或鼠标选择；确认键查看，再次确认进入"
	)
	if node_action_button.visible and not node_action_button.disabled:
		pulse_coord = state.player.get("coord", []).duplicate()
		title_text = node_action_button.text
		detail_text = "先处理脚下节点；等待不会自动推进世界 Tick"
	elif dossier_known and bool(current_preview.get("valid", false)):
		pulse_coord = dossier_coord.duplicate()
		title_text = "%s：%s" % [
			"确认接战" if not state.board.get_entity_at(dossier_coord).is_empty() else "确认进入",
			dossier_title.text,
		]
		detail_text = "按确认键或点击右侧按钮；等待不会自动推进世界 Tick"
	elif _is_first_move_guided():
		# 首局只提示推荐节点，不替玩家完成选择。第一次选择必须由玩家自己做出。
		pulse_coord = _initial_dossier_coord()
	if not pulse_coord.is_empty():
		board_view.pulse_selection(pulse_coord)
	_show_objective_feedback(
		"下一步",
		title_text,
		detail_text,
		Color("#8ce9de")
	)
	_restart_idle_hint_timer()


func _fit_side_dossier_height() -> void:
	var side_margin := side_scroll.get_node_or_null("SideMargin") as MarginContainer
	if side_margin == null or side_scroll == null:
		return
	side_margin.custom_minimum_size.y = maxf(0.0, side_scroll.size.y)


func _configure_top_bar() -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.015, 0.035, 0.047, 0.82)
	normal.border_color = Color("#72888b")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(1)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 1
	normal.content_margin_bottom = 1
	var hovered := normal.duplicate() as StyleBoxFlat
	hovered.bg_color = Color(0.04, 0.11, 0.13, 0.94)
	hovered.border_color = Color("#67d7d8")
	back_button.add_theme_stylebox_override("normal", normal)
	back_button.add_theme_stylebox_override("hover", hovered)
	back_button.add_theme_stylebox_override("pressed", hovered)
	back_button.add_theme_stylebox_override("focus", hovered)
	back_button.custom_minimum_size = Vector2(116, 34)
	back_button.add_theme_font_size_override("font_size", 14)


func _initial_dossier_coord() -> Array:
	if state == null or state.board == null:
		return board_view.cursor_coord
	if not focus_route_coords.is_empty():
		return focus_route_coords[0].duplicate()
	var player_coord: Array = state.player.get("coord", [])
	var movement_pattern := Config.get_catalog_entry("movement", selected_movement_id)
	for coord in state.board.get_neighbor_coords(player_coord, true):
		var cell: Dictionary = state.board.get_cell(coord)
		if not bool(cell.get("revealed", false)):
			continue
		var preview: Dictionary = MovementResolverScript.preview(
			state.board,
			player_coord,
			coord,
			movement_pattern
		)
		if (
			bool(preview.get("valid", false))
			and (state.gameplay_version == 2 or int(preview.get("ap_cost", 0)) <= int(state.player.get("action_points", 0)))
		):
			return coord.duplicate()
	return board_view.cursor_coord


func _build_archive_dossier() -> void:
	if dossier_panel != null:
		return
	var side_vbox := protocol_badge.get_parent() as VBoxContainer
	if side_vbox == null:
		return
	var compact_layout := size.y < 800.0
	side_panel.add_theme_stylebox_override("panel", _side_shell_style())
	template_label.visible = false
	protocol_badge.visible = false
	pressure_state.visible = false
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/MovementTitle.visible = false
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/Separator.visible = false
	target_info.visible = false
	cost_preview.visible = false
	$Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/Help.visible = false
	side_layout = VBoxContainer.new()
	side_layout.name = "SideLayout"
	side_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_layout.add_theme_constant_override("separation", 0)
	side_panel.add_child(side_layout)
	side_scroll.reparent(side_layout)
	side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_feedback.custom_minimum_size = Vector2(0, 18)
	action_feedback.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	action_feedback.add_theme_font_size_override("font_size", 10)
	action_feedback.add_theme_color_override("font_color", Color("#8ca3aa"))
	action_feedback.visible = false
	movement_rail = HBoxContainer.new()
	movement_rail.name = "MovementRail"
	movement_rail.add_theme_constant_override("separation", 3)
	for button in movement_buttons:
		button.reparent(movement_rail)
		button.custom_minimum_size = Vector2(0, 42 if compact_layout else 46)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 12 if compact_layout else 13)
	for child in side_vbox.get_children():
		if child is Label:
			(child as Label).add_theme_color_override("font_color", Color("#253b43"))
	dossier_panel = PanelContainer.new()
	dossier_panel.name = "ArchiveDossier"
	dossier_panel.custom_minimum_size = Vector2(
		0,
		clampf(size.y - (200.0 if compact_layout else 210.0), 500.0, 690.0)
	)
	dossier_normal_min_height = dossier_panel.custom_minimum_size.y
	dossier_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier_panel.add_theme_stylebox_override("panel", _paper_style())
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 14 if compact_layout else 26)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8 if compact_layout else 20)
	dossier_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	margin.add_child(column)
	var archive_header := HBoxContainer.new()
	archive_header.custom_minimum_size = Vector2(0, 19 if compact_layout else 24)
	archive_header.add_theme_constant_override("separation", 8)
	column.add_child(archive_header)
	dossier_category = _dossier_label("地点详情 / 未解析", 12, Color("#5d7075"))
	dossier_category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	archive_header.add_child(dossier_category)
	dossier_version = _dossier_label("▥ ▥▥▥　VER 7.22", 10 if compact_layout else 11, Color("#66777b"))
	dossier_version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	archive_header.add_child(dossier_version)
	var archive_title_spacer := Control.new()
	archive_title_spacer.custom_minimum_size = Vector2(0, 8 if compact_layout else 12)
	archive_title_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(archive_title_spacer)
	dossier_title = _dossier_label("选择节点", 22 if compact_layout else 25, Color("#172a31"))
	column.add_child(dossier_title)
	dossier_risk = _dossier_label("世界响应预演", 12, Color("#235f5b"))
	dossier_risk.custom_minimum_size = Vector2(0, 27)
	dossier_risk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dossier_risk.clip_text = true
	dossier_risk.visible = false
	column.add_child(dossier_risk)
	var title_spacer := Control.new()
	title_spacer.custom_minimum_size = Vector2(0, 5 if compact_layout else 11)
	title_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title_spacer)
	dossier_meta_panel = PanelContainer.new()
	dossier_meta_panel.custom_minimum_size = Vector2(0, 42 if compact_layout else 48)
	dossier_meta_panel.add_theme_stylebox_override("panel", _archive_box_style(Color("#849496"), Color("#e4e8e3")))
	dossier_meta = _dossier_label("距离 —　·　消耗 — AP\nTick —　·　噪声 —", 12, Color("#344d54"))
	dossier_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dossier_meta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dossier_meta_panel.add_child(dossier_meta)
	column.add_child(dossier_meta_panel)
	dossier_decision_outcome = _dossier_label("预计结果：待选择", 12, Color("#30474e"))
	dossier_decision_outcome.custom_minimum_size = Vector2(0, 28 if compact_layout else 32)
	dossier_decision_outcome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dossier_decision_outcome.clip_text = true
	dossier_decision_outcome.visible = false
	column.add_child(dossier_decision_outcome)
	dossier_image_title = _dossier_label("回收版本影像", 12, Color("#30474e"))
	dossier_image_title.custom_minimum_size = Vector2(0, 16 if compact_layout else 20)
	column.add_child(dossier_image_title)
	var image_frame := PanelContainer.new()
	image_frame.custom_minimum_size = Vector2(0, 98 if compact_layout else 150)
	image_frame.add_theme_stylebox_override("panel", _archive_box_style(Color("#839496"), Color("#cad2cf")))
	dossier_image = TextureRect.new()
	dossier_image.custom_minimum_size = Vector2(0, 94 if compact_layout else 146)
	dossier_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dossier_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dossier_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image_frame.add_child(dossier_image)
	var image_stamp := _dossier_label("VER 7.22", 10 if compact_layout else 11, Color("#e2f1ec"))
	image_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	image_stamp.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	image_stamp.add_theme_color_override("font_outline_color", Color("#142b31", 0.92))
	image_stamp.add_theme_constant_override("outline_size", 3)
	image_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image_frame.add_child(image_stamp)
	column.add_child(image_frame)
	var section_panel := PanelContainer.new()
	section_panel.custom_minimum_size = Vector2(0, 58 if compact_layout else 66)
	section_panel.add_theme_stylebox_override("panel", _archive_box_style(Color("#9aa5a1"), Color("#e7e9e4")))
	var section_margin := MarginContainer.new()
	section_margin.add_theme_constant_override("margin_left", 8)
	section_margin.add_theme_constant_override("margin_top", 5)
	section_margin.add_theme_constant_override("margin_right", 8)
	section_margin.add_theme_constant_override("margin_bottom", 5)
	section_panel.add_child(section_margin)
	dossier_section = _dossier_label("回收档案尚未选定。", 12 if compact_layout else 13, Color("#344d54"))
	dossier_section.custom_minimum_size = Vector2(0, 46 if compact_layout else 54)
	dossier_section.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section_margin.add_child(dossier_section)
	column.add_child(section_panel)
	_build_route_shortlist(column, compact_layout)
	dossier_reward_title = _dossier_label("节点产出", 12, Color("#30474e"))
	column.add_child(dossier_reward_title)
	var loot_row := HBoxContainer.new()
	loot_row.custom_minimum_size = Vector2(0, 48 if compact_layout else 72)
	loot_row.add_theme_constant_override("separation", 4)
	column.add_child(loot_row)
	for slot_index in 4:
		var loot_frame := PanelContainer.new()
		loot_frame.custom_minimum_size = Vector2(0, 46 if compact_layout else 70)
		loot_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		loot_frame.add_theme_stylebox_override("panel", _loot_item_style())
		var loot_column := VBoxContainer.new()
		loot_column.add_theme_constant_override("separation", 0)
		loot_frame.add_child(loot_column)
		var loot_icon := TextureRect.new()
		loot_icon.custom_minimum_size = Vector2(0, 29 if compact_layout else 48)
		loot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		loot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		loot_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loot_icon.visible = false
		loot_column.add_child(loot_icon)
		var loot_glyph := _dossier_label("?", 18 if compact_layout else 24, Color("#b9d7d6"))
		loot_glyph.custom_minimum_size = loot_icon.custom_minimum_size
		loot_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		loot_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		loot_column.add_child(loot_glyph)
		var loot_label := _dossier_label("待解析", 11 if compact_layout else 12, Color("#d9e7e2"))
		loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		loot_label.clip_text = true
		loot_column.add_child(loot_label)
		loot_row.add_child(loot_frame)
		dossier_loot_frames.append(loot_frame)
		dossier_loot_icons.append(loot_icon)
		dossier_loot_glyphs.append(loot_glyph)
		dossier_loot_labels.append(loot_label)
	var dossier_spacer := Control.new()
	dossier_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(dossier_spacer)
	dossier_route_panel = PanelContainer.new()
	dossier_route_panel.custom_minimum_size = Vector2(0, 92 if compact_layout else 112)
	dossier_route_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var route_margin := MarginContainer.new()
	route_margin.add_theme_constant_override("margin_left", 8)
	route_margin.add_theme_constant_override("margin_top", 4)
	route_margin.add_theme_constant_override("margin_right", 8)
	route_margin.add_theme_constant_override("margin_bottom", 4)
	dossier_route_panel.add_child(route_margin)
	var route_column := VBoxContainer.new()
	route_column.add_theme_constant_override("separation", 2)
	route_margin.add_child(route_column)
	dossier_route = _dossier_label("路线预览", 12, Color("#30474e"))
	dossier_route.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_column.add_child(dossier_route)
	var route_row := HBoxContainer.new()
	route_row.add_theme_constant_override("separation", 5)
	route_column.add_child(route_row)
	dossier_route_from = _route_label("◆", Color("#9c77ce"))
	dossier_route_from.tooltip_text = "当前位置"
	route_row.add_child(dossier_route_from)
	dossier_route_arrow = _route_link_label("━━━━", Color("#2e9c98"))
	route_row.add_child(dossier_route_arrow)
	dossier_route_to = _route_label("?", Color("#88869f"))
	dossier_route_to.tooltip_text = "路线目标"
	route_row.add_child(dossier_route_to)
	dossier_route_comparison = _dossier_label(
		"选择目标后显示替代路线风险",
		12,
		Color("#556a70")
	)
	dossier_route_comparison.custom_minimum_size = Vector2(0, 18)
	dossier_route_comparison.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	route_column.add_child(dossier_route_comparison)
	column.add_child(dossier_route_panel)
	dossier_detail_sections.assign([
		dossier_meta_panel,
		dossier_image_title,
		image_frame,
		dossier_reward_title,
		loot_row,
		dossier_spacer,
		dossier_route_panel,
	])
	dossier_optional_sections.assign(dossier_detail_sections)
	dossier_optional_sections.append(route_shortlist_panel)
	dossier_tutorial_image_sections.assign([dossier_image_title, image_frame])
	movement_title_label = _dossier_label(
		"移动协议",
		12,
		Color("#30474e")
	)
	column.add_child(movement_title_label)
	column.add_child(movement_rail)
	var insert_index := 0
	side_vbox.add_child(dossier_panel)
	side_vbox.move_child(dossier_panel, insert_index)
	dossier_enter_button = Button.new()
	dossier_enter_button.custom_minimum_size = Vector2(0, 50 if compact_layout else 72)
	dossier_enter_button.text = "进入（消耗 1 AP）"
	dossier_enter_button.add_theme_font_size_override("font_size", 17 if compact_layout else 20)
	dossier_enter_button.add_theme_color_override("font_color", Color("#edf7f4"))
	dossier_enter_button.add_theme_color_override("font_hover_color", Color.WHITE)
	dossier_enter_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	dossier_enter_button.add_theme_color_override("font_disabled_color", Color("#667374"))
	dossier_enter_button.add_theme_stylebox_override("normal", _enter_button_style(false))
	dossier_enter_button.add_theme_stylebox_override("hover", _enter_button_style(true))
	dossier_enter_button.add_theme_stylebox_override("pressed", _enter_button_style(true))
	dossier_enter_button.add_theme_stylebox_override("focus", _enter_button_style(true))
	dossier_enter_button.add_theme_stylebox_override("disabled", _enter_button_disabled_style())
	dossier_enter_button.pressed.connect(_enter_dossier_target)
	dossier_action_dock = PanelContainer.new()
	dossier_action_dock.name = "ActionDock"
	dossier_action_dock.custom_minimum_size = Vector2(0, 62 if compact_layout else 84)
	dossier_action_dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_action_dock.add_theme_stylebox_override("panel", _action_dock_style())
	var action_margin := MarginContainer.new()
	action_margin.name = "ActionMargin"
	action_margin.add_theme_constant_override("margin_left", 5)
	action_margin.add_theme_constant_override("margin_top", 6)
	action_margin.add_theme_constant_override("margin_right", 5)
	action_margin.add_theme_constant_override("margin_bottom", 6)
	dossier_action_dock.add_child(action_margin)
	var action_row := HBoxContainer.new()
	action_row.name = "Actions"
	action_row.add_theme_constant_override("separation", 5)
	action_margin.add_child(action_row)
	route_reselect_button = Button.new()
	route_reselect_button.name = "RouteReselect"
	route_reselect_button.custom_minimum_size = Vector2(108 if compact_layout else 126, 0)
	route_reselect_button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	route_reselect_button.text = "← 重选 A—C"
	route_reselect_button.tooltip_text = "返回本步重点候选比较，不消耗 AP，不推进 Tick"
	route_reselect_button.add_theme_font_size_override("font_size", 12 if compact_layout else 13)
	route_reselect_button.add_theme_color_override("font_color", Color("#b9d9d5"))
	route_reselect_button.add_theme_color_override("font_hover_color", Color.WHITE)
	route_reselect_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	route_reselect_button.add_theme_stylebox_override("normal", _record_button_style(false))
	route_reselect_button.add_theme_stylebox_override("hover", _record_button_style(true))
	route_reselect_button.add_theme_stylebox_override("pressed", _record_button_style(true))
	route_reselect_button.add_theme_stylebox_override("focus", _record_button_style(true))
	route_reselect_button.pressed.connect(_return_to_route_shortlist)
	route_reselect_button.visible = false
	action_row.add_child(route_reselect_button)
	dossier_enter_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(dossier_enter_button)
	side_layout.add_child(dossier_action_dock)
	side_vbox.move_child(action_feedback, insert_index + 1)
	tutorial_panel.reparent(side_vbox)
	tutorial_panel.custom_minimum_size = Vector2(0, 172)
	tutorial_panel.add_theme_stylebox_override("panel", _tutorial_style())
	side_vbox.move_child(tutorial_panel, insert_index + 2)
	dossier_image.texture = ArtCatalog.background_texture("battle_zero_maintenance", PackedStringArray(["battle_corridor"]))


func _build_route_shortlist(parent: VBoxContainer, compact_layout: bool) -> void:
	route_shortlist_panel = PanelContainer.new()
	route_shortlist_panel.name = "RouteShortlist"
	route_shortlist_panel.custom_minimum_size = Vector2(0, 196 if compact_layout else 220)
	route_shortlist_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	parent.add_child(route_shortlist_panel)
	var shortlist_column := VBoxContainer.new()
	shortlist_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shortlist_column.add_theme_constant_override("separation", 4)
	route_shortlist_panel.add_child(shortlist_column)
	route_shortlist_heading = _dossier_label("候选取舍：等待路线", 12, Color("#30474e"))
	route_shortlist_heading.custom_minimum_size = Vector2(0, 18)
	route_shortlist_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shortlist_column.add_child(route_shortlist_heading)
	for shortlist_index in FOCUS_ROUTE_LIMIT:
		var button := Button.new()
		button.name = "Candidate%s" % ["A", "B", "C"][shortlist_index]
		button.custom_minimum_size = Vector2(0, 54 if compact_layout else 60)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_contents = true
		button.text = ""
		button.tooltip_text = "查看候选%s档案，不会直接移动" % ["A", "B", "C"][shortlist_index]
		button.add_theme_stylebox_override("normal", _shortlist_row_style(Color("#3b9892"), false))
		button.add_theme_stylebox_override("hover", _shortlist_row_style(Color("#3b9892"), true))
		button.add_theme_stylebox_override("pressed", _shortlist_row_style(Color("#3b9892"), true))
		button.add_theme_stylebox_override("focus", _shortlist_row_style(Color("#3b9892"), true))
		button.pressed.connect(_select_shortlist_candidate.bind(shortlist_index))
		shortlist_column.add_child(button)
		route_shortlist_buttons.append(button)
		var row_margin := MarginContainer.new()
		row_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_margin.add_theme_constant_override("margin_left", 7)
		row_margin.add_theme_constant_override("margin_top", 5)
		row_margin.add_theme_constant_override("margin_right", 7)
		row_margin.add_theme_constant_override("margin_bottom", 5)
		button.add_child(row_margin)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 7)
		row_margin.add_child(row)
		var badge := _dossier_label(["A", "B", "C"][shortlist_index], 14, Color("#dff9f4"))
		badge.custom_minimum_size = Vector2(30, 30)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("normal", _shortlist_badge_style(Color("#3b9892")))
		row.add_child(badge)
		route_shortlist_badges.append(badge)
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.add_theme_constant_override("separation", 0)
		row.add_child(copy)
		var title := _dossier_label("未知信号 → 收益待解析", 13, Color("#172a31"))
		title.clip_text = true
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.add_child(title)
		route_shortlist_titles.append(title)
		var detail := _dossier_label("1 AP · +1 Tick · 后果预演", 12, Color("#556a70"))
		detail.clip_text = true
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.add_child(detail)
		route_shortlist_details.append(detail)
		var risk := _dossier_label("安全\n无行动", 12, Color("#235f5b"))
		risk.custom_minimum_size = Vector2(58, 34)
		risk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		risk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		risk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		risk.add_theme_stylebox_override(
			"normal",
			_shortlist_risk_style(_world_response_palette("clear"))
		)
		row.add_child(risk)
		route_shortlist_risks.append(risk)


func _shortlist_row_style(accent: Color, highlighted: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#dcebe6") if highlighted else Color("#edf0eb")
	style.border_color = accent if highlighted else Color("#9aa6a2")
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(1)
	style.shadow_color = Color(accent, 0.12 if highlighted else 0.05)
	style.shadow_size = 2 if highlighted else 1
	return style


func _shortlist_risk_style(palette: Dictionary) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = palette.get("background", Color("#dceae6"))
	style.border_color = palette.get("accent", Color("#3b9892"))
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(1)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _shortlist_badge_style(accent: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#172a31")
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(15)
	return style


func _route_link_label(text: String, accent: Color) -> Label:
	var label := _dossier_label(text, 11, accent)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _dossier_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _route_label(text: String, accent: Color) -> Label:
	var label := _dossier_label(text, 18, accent.lightened(0.18))
	label.custom_minimum_size = Vector2(42, 42)
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_set_route_label_accent(label, accent)
	return label


func _set_route_label_accent(label: Label, accent: Color) -> void:
	if label == null:
		return
	label.add_theme_color_override("font_color", accent.lightened(0.18))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#15252b")
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(21)
	style.shadow_color = Color(accent, 0.22)
	style.shadow_size = 3
	label.add_theme_stylebox_override("normal", style)


func _archive_box_style(border: Color, background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(1)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _response_strip_style(accent: Color, background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = accent
	style.border_width_left = 4
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.set_corner_radius_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 6
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


func _world_response_palette(threat_level: String) -> Dictionary:
	return {
		"watch": {
			"accent": Color("#bd8630"),
			"background": Color("#f0e5cf"),
			"text": Color("#71501d"),
		},
		"danger": {
			"accent": Color("#c45b4e"),
			"background": Color("#efddd8"),
			"text": Color("#813a31"),
		},
		"contact": {
			"accent": Color("#c6423b"),
			"background": Color("#f0d5d2"),
			"text": Color("#872c28"),
		},
		"unknown": {
			"accent": Color("#76589e"),
			"background": Color("#e4dcef"),
			"text": Color("#573d76"),
		},
	}.get(threat_level, {
		"accent": Color("#3b9892"),
		"background": Color("#dceae6"),
		"text": Color("#235f5b"),
	})


func _world_response_dossier_text(response: Dictionary) -> String:
	var heading: String = str({
		"watch": "注意",
		"danger": "危险",
		"contact": "接战预告",
		"unknown": "信号异常",
	}.get(str(response.get("threat_level", "clear")), "安全窗口"))
	return "%s　%s" % [heading, _world_response_brief(response)]


func _world_response_brief(response: Dictionary) -> String:
	if not bool(response.get("valid", false)):
		return "后果暂不可用"
	if bool(response.get("will_contact", false)):
		if bool(response.get("contact_known", false)):
			var enemy_id := str(response.get("contact_enemy_id", ""))
			var enemy: Resource = Config.enemies.get(enemy_id) as Resource
			var enemy_name := str(enemy.name) if enemy != null else "已知敌方"
			return "将与%s接战" % enemy_name
		return "移动后可能遭遇伏击"
	var parts: Array[String] = []
	var acted_count := int(response.get("acted_count", 0))
	var approaching_count := int(response.get("approaching_count", 0))
	if acted_count <= 0:
		parts.append("已知敌方暂无行动")
	else:
		parts.append("敌方%d枚行动" % acted_count)
	if approaching_count > 0:
		parts.append("%d枚逼近" % approaching_count)
	var nearest_distance := int(response.get("nearest_distance", -1))
	if nearest_distance >= 0 and (acted_count > 0 or nearest_distance <= 2):
		parts.append("最近%d步" % nearest_distance)
	var stolen_count := int(response.get("stolen_count", 0))
	if stolen_count > 0:
		parts.append("%d份物资将被夺取" % stolen_count)
	var deployment_count := int(response.get("deployment_count", 0))
	if deployment_count > 0:
		parts.append("新增部署%d枚" % deployment_count)
	elif int(response.get("deployment_warning_count", 0)) > 0:
		parts.append("%s侧出现部署警报" % str(response.get("deployment_direction", "未知")))
	var pressure_damage := int(response.get("pressure_damage", 0))
	if pressure_damage > 0:
		parts.append("过载生命-%d" % pressure_damage)
	return " · ".join(parts)


func _route_choice_previews() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	if state == null or state.board == null:
		return output
	var origin: Array = state.player.get("coord", [])
	var available_ap := int(state.player.get("action_points", 0))
	var pattern: Dictionary = Config.get_catalog_entry("movement", selected_movement_id)
	var consumable_id := str(MOVEMENT_ITEM_IDS.get(selected_movement_id, ""))
	for coord in state.board.get_active_coords():
		if coord == origin:
			continue
		var preview: Dictionary = MovementResolverScript.preview(
			state.board,
			origin,
			coord,
			pattern
		)
		if (
			not bool(preview.get("valid", false))
			or (state.gameplay_version != 2 and int(preview.get("ap_cost", 0)) > available_ap)
		):
			continue
		preview["coord"] = (coord as Array).duplicate()
		preview["world_response"] = WorldTurnResolverScript.preview_action_consequences(
			state,
			pattern,
			coord,
			consumable_id,
			Config.enemies,
			Config.movement_patterns
		)
		output.append(preview)
	return output


func _route_response_bucket(response: Dictionary) -> String:
	if not bool(response.get("valid", false)):
		return "unknown"
	if bool(response.get("will_contact", false)):
		return "contact"
	var threat_level := str(response.get("threat_level", "clear"))
	return threat_level if threat_level in ["clear", "watch", "danger", "unknown"] else "clear"


func _route_shortlist_risk_text(response: Dictionary, response_bucket: String) -> String:
	var heading := str({
		"clear": "○安全",
		"watch": "△注意",
		"danger": "◇危险",
		"contact": "✣接战",
		"unknown": "?未知",
	}.get(response_bucket, "○安全"))
	if response_bucket == "contact":
		return "%s\n本步" % heading
	if response_bucket == "unknown":
		return "%s\n需侦察" % heading
	var pressure_damage := int(response.get("pressure_damage", 0))
	if pressure_damage > 0:
		return "%s\n生命-%d" % [heading, pressure_damage]
	var stolen_count := int(response.get("stolen_count", 0))
	if stolen_count > 0:
		return "%s\n失去%d份" % [heading, stolen_count]
	var deployment_count := int(response.get("deployment_count", 0))
	if deployment_count > 0:
		return "%s\n增援%d枚" % [heading, deployment_count]
	if int(response.get("deployment_warning_count", 0)) > 0:
		return "%s\n部署警报" % heading
	var nearest_distance := int(response.get("nearest_distance", -1))
	if nearest_distance >= 0:
		return "%s\n敌距%d步" % [heading, nearest_distance]
	var approaching_count := int(response.get("approaching_count", 0))
	if approaching_count > 0:
		return "%s\n%d枚逼近" % [heading, approaching_count]
	var acted_count := int(response.get("acted_count", 0))
	return "%s\n%s" % [heading, "无行动" if acted_count <= 0 else "%d枚行动" % acted_count]


func _route_shortlist_detail_brief(response: Dictionary) -> String:
	if not bool(response.get("valid", false)):
		return "后果暂不可用"
	var parts: Array[String] = []
	var acted_count := int(response.get("acted_count", 0))
	parts.append("敌方不行动" if acted_count <= 0 else "敌方%d行动" % acted_count)
	var approaching_count := int(response.get("approaching_count", 0))
	if approaching_count > 0:
		parts.append("%d逼近" % approaching_count)
	if bool(response.get("unconfirmed_activity", false)):
		parts.append("含未知")
	return " · ".join(parts)


func _route_choice_summary(
	selected_coord: Array,
	selected_valid: bool,
	is_same_coord: bool
) -> Dictionary:
	var previews := _route_choice_previews()
	var counts := {
		"clear": 0,
		"watch": 0,
		"danger": 0,
		"contact": 0,
		"unknown": 0,
	}
	for preview in previews:
		var coord: Array = preview.get("coord", [])
		if selected_valid and coord == selected_coord:
			continue
		var bucket := _route_response_bucket(preview.get("world_response", {}))
		counts[bucket] = int(counts.get(bucket, 0)) + 1
	var title := "本步取舍 · %d条可执行" % previews.size()
	if is_same_coord:
		title = "当前位置 · %d条路线可选" % previews.size()
	elif not selected_valid:
		title = (
			"当前不可达 · 无可执行路线"
			if previews.is_empty()
			else "当前不可达 · 另有%d条可执行" % previews.size()
		)
	var alternatives: Array[String] = []
	for entry in [
		["clear", "○安全"],
		["watch", "△注意"],
		["danger", "◇危险"],
		["contact", "✣接战"],
		["unknown", "?未知"],
	]:
		var count := int(counts.get(str(entry[0]), 0))
		if count > 0:
			alternatives.append("%s%d" % [str(entry[1]), count])
	var detail := "替代路线：%s" % " / ".join(alternatives)
	if alternatives.is_empty():
		detail = (
			"切换移动协议或恢复 AP"
			if not selected_valid and previews.is_empty()
			else "没有其他可执行路线"
		)
	return {"title": title, "detail": detail, "count": previews.size()}


func _route_candidate_role(coord: Array) -> String:
	var cell: Dictionary = state.board.get_cell(coord) if state != null else {}
	if cell.is_empty() or not bool(cell.get("revealed", false)):
		return "unknown"
	var node_type := str(cell.get("node_type", "empty"))
	if node_type in ["battle", "elite", "boss"]:
		return "combat"
	if node_type in ["loot", "treasure"]:
		return "resource"
	if node_type in ["merchant", "safe_house", "upgrade"]:
		return "service"
	if node_type in ["event", "teleport"]:
		return "event"
	if node_type == "exit_candidate":
		return "exit"
	return node_type


func _route_candidate_decision_role(coord: Array, response: Dictionary = {}) -> String:
	if _route_response_bucket(response) == "contact":
		return "接战"
	var entity: Dictionary = state.board.get_entity_at(coord) if state != null else {}
	var cell: Dictionary = state.board.get_cell(coord) if state != null else {}
	var revealed := not cell.is_empty() and bool(cell.get("revealed", false))
	if not entity.is_empty() and (not bool(entity.get("hidden", false)) or revealed):
		return "接战"
	if not revealed:
		return "侦察"
	return {
		"loot": "收益",
		"treasure": "收益",
		"merchant": "补给",
		"safe_house": "补给",
		"upgrade": "强化",
		"event": "事件",
		"teleport": "跃迁",
		"exit_candidate": "撤离",
		"battle": "作战",
		"elite": "作战",
		"boss": "作战",
		"empty": "推进",
		"start": "推进",
	}.get(str(cell.get("node_type", "empty")), "推进")


func _focus_route_tradeoff_summary() -> String:
	var parts: Array[String] = []
	var labels := ["A", "B", "C"]
	for index in mini(route_shortlist_roles.size(), focus_route_coords.size()):
		parts.append("%s%s" % [labels[index], route_shortlist_roles[index]])
	return " · ".join(parts)


func _route_candidate_focus_score(preview: Dictionary) -> float:
	# 分数只决定三条强高亮，不改变合法性；优先给新玩家可读的低风险与节点价值差异。
	var coord: Array = preview.get("coord", [])
	var response: Dictionary = preview.get("world_response", {})
	var score := float({
		"clear": 36,
		"watch": 16,
		"unknown": 8,
		"danger": -18,
		"contact": -48,
	}.get(_route_response_bucket(response), 0))
	var cell: Dictionary = state.board.get_cell(coord) if state != null else {}
	var revealed := not cell.is_empty() and bool(cell.get("revealed", false))
	var node_type := str(cell.get("node_type", "empty"))
	score += float(32 if not revealed else {
		"exit_candidate": 72,
		"treasure": 58,
		"safe_house": 52,
		"upgrade": 48,
		"loot": 44,
		"merchant": 38,
		"event": 34,
		"battle": 30,
		"elite": 26,
		"boss": 24,
		"teleport": 22,
		"empty": 12,
		"start": -20,
	}.get(node_type, 16))
	if bool(cell.get("visited", false)):
		score -= 18.0
	if "macro_route" in cell.get("terrain_tags", []):
		score += 6.0
	var entity: Dictionary = state.board.get_entity_at(coord) if state != null else {}
	if not entity.is_empty() and (not bool(entity.get("hidden", false)) or revealed):
		score -= 42.0
	score -= float(int(preview.get("ap_cost", 0))) * 2.0
	return score


func _focus_route_choices(previews: Array[Dictionary]) -> Array[Array]:
	var ranked: Array[Dictionary] = []
	for preview in previews:
		var candidate := preview.duplicate(true)
		candidate["focus_score"] = _route_candidate_focus_score(candidate)
		ranked.append(candidate)
	ranked.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
		var first_score := float(first.get("focus_score", -INF))
		var second_score := float(second.get("focus_score", -INF))
		if not is_equal_approx(first_score, second_score):
			return first_score > second_score
		return state.board.coord_key(first.get("coord", [])) < state.board.coord_key(second.get("coord", []))
	)
	var output: Array[Array] = []
	var used_roles := {}
	for candidate in ranked:
		var coord: Array = candidate.get("coord", [])
		var role := _route_candidate_role(coord)
		if used_roles.has(role):
			continue
		output.append(coord.duplicate())
		used_roles[role] = true
		if output.size() >= FOCUS_ROUTE_LIMIT:
			return output
	for candidate in ranked:
		var fallback_coord: Array = candidate.get("coord", [])
		if fallback_coord in output:
			continue
		output.append(fallback_coord.duplicate())
		if output.size() >= FOCUS_ROUTE_LIMIT:
			break
	return output


func _focus_candidate_range_text() -> String:
	var candidate_count := mini(focus_route_coords.size(), FOCUS_ROUTE_LIMIT)
	if candidate_count <= 0:
		return ""
	var labels := ["A", "B", "C"]
	return (
		"候选A"
		if candidate_count == 1
		else "候选A—%s" % str(labels[candidate_count - 1])
	)


func _route_target_glyph(node_type: String, revealed: bool, entity_visible: bool) -> String:
	if entity_visible:
		return "敌"
	if not revealed:
		return "?"
	return str({
		"start": "◇",
		"exit_candidate": "撤",
		"boss": "核",
		"battle": "战",
		"elite": "危",
		"loot": "资",
		"treasure": "宝",
		"merchant": "商",
		"safe_house": "安",
		"upgrade": "升",
		"event": "?",
		"teleport": "跃",
	}.get(node_type, "·"))


func _route_target_accent(node_type: String, revealed: bool, entity_visible: bool) -> Color:
	if entity_visible or node_type in ["battle", "elite", "boss"]:
		return Color("#d15354")
	if not revealed or node_type in ["event", "teleport", "exit_candidate"]:
		return Color("#8d6ab8")
	if node_type in ["treasure", "upgrade"]:
		return Color("#bd8630")
	return Color("#2e9c98")


func _reward_preview_entry(
	label: String,
	glyph: String,
	accent: Color,
	catalog: String = "",
	content_id: String = ""
) -> Dictionary:
	return {
		"label": label,
		"glyph": glyph,
		"accent": accent,
		"catalog": catalog,
		"content_id": content_id,
	}


func _event_reward_preview_entries(event_id: String) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	var seen := {}
	var event: Resource = Config.events.get(event_id) as Resource
	if event == null:
		return output
	for raw_choice in event.choices:
		if raw_choice is not Dictionary:
			continue
		for raw_effect in raw_choice.get("effects", []):
			if raw_effect is not Dictionary:
				continue
			var effect: Dictionary = raw_effect
			var effect_type := str(effect.get("type", ""))
			var entry: Dictionary = {}
			match effect_type:
				"action_points":
					entry = _reward_preview_entry("恢复AP", "AP", Color("#3b9892"))
				"local_gold":
					entry = _reward_preview_entry("金币变化", "◎", Color("#bd8630"))
				"global_hunt":
					entry = _reward_preview_entry("追猎变化", "猎", Color("#c45b4e"))
				"deployment_progress":
					entry = _reward_preview_entry("延缓部署", "缓", Color("#3b9892"))
				"reveal_radius":
					entry = _reward_preview_entry("揭示路线", "扫", Color("#8d6ab8"))
				"utility_item":
					var item_id := str(effect.get("id", ""))
					entry = _reward_preview_entry(
						str(Config.items.get(item_id, {}).get("name", "探索道具")),
						"具",
						Color("#3b9892"),
						"items",
						item_id
					)
				"reveal_extraction":
					entry = _reward_preview_entry("提前出口", "撤", Color("#8d6ab8"))
				"add_card":
					entry = _reward_preview_entry("获得卡牌", "卡", Color("#8d6ab8"))
				"add_relic":
					entry = _reward_preview_entry("获得遗物", "遗", Color("#bd8630"))
				"hit_points":
					entry = _reward_preview_entry("修复生命", "♥", Color("#3b9892"))
				"contract_core_event":
					entry = _reward_preview_entry("合同进度", "约", Color("#8d6ab8"))
			if entry.is_empty():
				continue
			var label := str(entry.get("label", ""))
			if seen.has(label):
				continue
			seen[label] = true
			output.append(entry)
			if output.size() >= 4:
				return output
	return output


func _dossier_reward_preview(
	node_type: String,
	cell: Dictionary,
	revealed: bool,
	entity: Dictionary,
	entity_visible: bool
) -> Dictionary:
	var teal := Color("#3b9892")
	var amber := Color("#bd8630")
	var purple := Color("#8d6ab8")
	var red := Color("#c45b4e")
	var muted := Color("#71858a")
	if not revealed and not entity_visible:
		return {
			"title": "节点产出 · 未解析",
			"entries": [_reward_preview_entry("未知", "?", purple)],
		}
	if state.gameplay_version == 2 and (revealed or entity_visible) and not entity.is_empty():
		var cargo: Dictionary = entity.get("carried_loot",{})
		return {"title":"卡牌三选一 + 16金币" + (" · %s估值%d" % [cargo.name,cargo.value] if not cargo.is_empty() else ""),"entries":[_reward_preview_entry("选牌或跳过+8", "卡", amber)]}
	if entity_visible:
		var enemy: Resource = Config.enemies.get(str(entity.get("enemy_id", ""))) as Resource
		var enemy_type := str(enemy.enemy_type) if enemy != null else "normal"
		var special_label := "战术装备" if enemy_type == "elite" else (
			"元精核心" if enemy_type == "boss" else "回收代币"
		)
		var special_glyph := "装" if enemy_type == "elite" else ("精" if enemy_type == "boss" else "◎")
		return {
			"title": "%s奖励 · 三选一" % ("首领" if enemy_type == "boss" else ("精英" if enemy_type == "elite" else "接战")),
			"entries": [
				_reward_preview_entry("战术卡牌", "卡", purple),
				_reward_preview_entry("模因遗物", "遗", amber),
				_reward_preview_entry(special_label, special_glyph, amber),
			],
		}
	var reward_state := str(cell.get("reward_state", "available"))
	if reward_state == "claimed" and node_type in [
		"loot", "treasure", "safe_house", "upgrade", "event", "battle", "elite", "boss",
	]:
		return {
			"title": "节点状态",
			"entries": [_reward_preview_entry("已经处理", "✓", muted)],
		}
	match node_type:
		"loot":
			return {
				"title": "随机1件 + 样本 + 金币",
				"entries": [
					_reward_preview_entry("加速券", "券", teal, "items", "mx_acceleration_ticket"),
					_reward_preview_entry("路线探针", "扫", teal, "items", "mx_route_scanner"),
					_reward_preview_entry("咖啡电池", "AP", teal, "items", "mx_coffee_cell"),
					_reward_preview_entry("样本+金币", "样", amber),
				],
			}
		"treasure":
			return {
				"title": "三选一奖励 · 追猎+4",
				"entries": [
					_reward_preview_entry("战术卡牌", "卡", purple),
					_reward_preview_entry("模因遗物", "遗", amber),
					_reward_preview_entry("元精核心", "精", purple),
					_reward_preview_entry("追猎+4", "猎", red),
				],
			}
		"battle", "elite", "boss":
			var special_label := "战术装备" if node_type == "elite" else (
				"元精核心" if node_type == "boss" else "回收代币"
			)
			return {
				"title": "战后奖励 · 三选一",
				"entries": [
					_reward_preview_entry("战术卡牌", "卡", purple),
					_reward_preview_entry("模因遗物", "遗", amber),
					_reward_preview_entry(special_label, "装" if node_type == "elite" else ("精" if node_type == "boss" else "◎"), amber),
				],
			}
		"merchant":
			return {
				"title": "游商服务 · 金币购买",
				"entries": [
					_reward_preview_entry("购买卡牌", "卡", purple),
					_reward_preview_entry("购买遗物", "遗", amber),
					_reward_preview_entry("购买道具", "具", teal),
					_reward_preview_entry("购买服务", "服", teal),
				],
			}
		"safe_house":
			return {
				"title": "安全屋服务 · 选择一项",
				"entries": [
					_reward_preview_entry("修复生命", "♥", teal),
					_reward_preview_entry("恢复AP", "AP", teal),
					_reward_preview_entry("延缓部署", "缓", purple),
					_reward_preview_entry("不推进Tick", "0", teal),
				],
			}
		"upgrade":
			return {
				"title": "升格服务 · 选择一张卡牌",
				"entries": [
					_reward_preview_entry("升级卡牌", "↑", amber),
					_reward_preview_entry("一次服务", "1", purple),
					_reward_preview_entry("不推进Tick", "0", teal),
				],
			}
		"event":
			return {
				"title": "事件结果 · 进入后选择",
				"entries": _event_reward_preview_entries(str(cell.get("payload_id", ""))),
			}
		"teleport":
			return {
				"title": "跃迁服务",
				"entries": [
					_reward_preview_entry("前往中继", "跃", purple),
					_reward_preview_entry("世界+1Tick", "+1", red),
				],
			}
		"exit_candidate":
			return {
				"title": "撤离结果",
				"entries": [
					_reward_preview_entry("带出货物", "舱", teal),
					_reward_preview_entry("合同结算", "约", purple),
					_reward_preview_entry("结束远征", "撤", amber),
				],
			}
	return {
		"title": "节点产出",
		"entries": [_reward_preview_entry("无直接产出", "—", muted)],
	}


func _reward_preview_texture(entry: Dictionary) -> Texture2D:
	var content_id := str(entry.get("content_id", ""))
	if content_id.is_empty():
		return null
	match str(entry.get("catalog", "")):
		"items": return ArtCatalog.item_texture(content_id)
		"equipment": return ArtCatalog.equipment_texture(content_id)
		"pets": return ArtCatalog.pet_texture(content_id)
	return null


func _refresh_dossier_rewards(
	node_type: String,
	cell: Dictionary,
	revealed: bool,
	entity: Dictionary,
	entity_visible: bool
) -> void:
	if dossier_reward_title == null:
		return
	var preview := _dossier_reward_preview(node_type, cell, revealed, entity, entity_visible)
	dossier_reward_title.text = str(preview.get("title", "节点产出"))
	var entries: Array = preview.get("entries", [])
	dossier_outcome_value = dossier_reward_title.text if dossier_known else ""
	if dossier_decision_outcome != null:
		dossier_decision_outcome.visible = dossier_known
		if dossier_known:
			var route_valid: bool = bool(current_preview.get("valid", false))
			var is_current: bool = (
				state != null
				and dossier_coord == state.player.get("coord", [])
			)
			var prefix: String = "预计结果"
			if is_current:
				prefix = "当前处理"
			elif not route_valid:
				prefix = "可达后结果"
			var outcome_accent := Color("#71858a")
			if not entries.is_empty():
				outcome_accent = entries[0].get("accent", outcome_accent)
			dossier_decision_outcome.text = "%s：%s" % [prefix, dossier_outcome_value]
			dossier_decision_outcome.add_theme_color_override(
				"font_color",
				outcome_accent.darkened(0.42)
			)
			dossier_decision_outcome.add_theme_stylebox_override(
				"normal",
				_response_strip_style(
					outcome_accent,
					Color(outcome_accent.lightened(0.78), 0.96)
				)
			)
	for index in dossier_loot_frames.size():
		var has_entry := index < entries.size()
		dossier_loot_frames[index].visible = has_entry
		if not has_entry:
			continue
		var entry: Dictionary = entries[index]
		var accent: Color = entry.get("accent", Color("#71858a"))
		var texture := _reward_preview_texture(entry)
		dossier_loot_icons[index].texture = texture
		dossier_loot_icons[index].visible = texture != null
		dossier_loot_glyphs[index].visible = texture == null
		dossier_loot_glyphs[index].text = str(entry.get("glyph", "?"))
		dossier_loot_glyphs[index].add_theme_color_override("font_color", accent.lightened(0.24))
		dossier_loot_labels[index].text = str(entry.get("label", "未知"))
		var tooltip := str(entry.get("label", "未知"))
		dossier_loot_frames[index].tooltip_text = tooltip
		dossier_loot_icons[index].tooltip_text = tooltip
		dossier_loot_frames[index].add_theme_stylebox_override("panel", _loot_item_style(accent))


func _visible_world_moves(ai_result: Dictionary) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for raw_move in ai_result.get("moved", []):
		if raw_move is not Dictionary:
			continue
		var move: Dictionary = raw_move
		if _is_entity_known(str(move.get("entity_id", ""))):
			output.append(move.duplicate(true))
	return output


func _visible_deployed_ids(deployment_result: Dictionary) -> Array[String]:
	var output: Array[String] = []
	for raw_entity_id in deployment_result.get("deployed", []):
		var entity_id := str(raw_entity_id)
		if _is_entity_known(entity_id):
			output.append(entity_id)
	return output


func _is_entity_known(entity_id: String) -> bool:
	if state == null or entity_id.is_empty():
		return false
	for entity in state.board.entities:
		if str(entity.get("id", "")) != entity_id:
			continue
		var cell: Dictionary = state.board.get_cell(entity.get("coord", []))
		return not bool(entity.get("hidden", false)) or bool(cell.get("revealed", false))
	return false


func _loot_item_style(accent: Color = Color("#819393")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.darkened(0.72), 0.98)
	style.border_color = accent.darkened(0.08)
	style.set_border_width_all(1)
	style.set_corner_radius_all(1)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


func _side_shell_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.047, 0.82)
	style.border_color = Color("#4daeb3", 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.38)
	style.shadow_size = 8
	style.shadow_offset = Vector2(-4, 1)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _action_dock_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.055, 0.066, 0.98)
	style.border_color = Color("#4daeb3", 0.62)
	style.set_border_width_all(1)
	style.border_width_top = 2
	style.set_corner_radius_all(1)
	style.shadow_color = Color(0, 0, 0, 0.42)
	style.shadow_size = 5
	style.shadow_offset = Vector2(-2, -1)
	return style


func _paper_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e8ebe5")
	style.border_color = Color("#829594")
	style.set_border_width_all(1)
	style.border_width_top = 3
	style.set_corner_radius_all(1)
	style.shadow_color = Color(0, 0, 0, 0.36)
	style.shadow_size = 5
	style.shadow_offset = Vector2(-3, 2)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _tutorial_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101d25")
	style.border_color = Color("#42d5df")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _enter_button_style(hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#287a72") if not hovered else Color("#329a8e")
	style.border_color = Color("#91d4c2")
	style.set_border_width_all(1)
	style.border_width_left = 5
	style.set_corner_radius_all(1)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _enter_button_disabled_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#aeb6b2")
	style.border_color = Color("#899592")
	style.set_border_width_all(1)
	style.border_width_left = 5
	style.set_corner_radius_all(1)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _record_button_style(hovered: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#172a31") if not hovered else Color("#203d44")
	style.border_color = Color("#6d8587") if not hovered else Color("#8bb5b3")
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(1)
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _movement_button_style(selected: bool, hovered: bool, disabled: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if disabled:
		style.bg_color = Color("#b9c0bc")
		style.border_color = Color("#899592")
	elif selected:
		style.bg_color = Color("#287f78") if not hovered else Color("#32978e")
		style.border_color = Color("#8ed2c2")
	else:
		style.bg_color = Color("#172a31") if not hovered else Color("#203d44")
		style.border_color = Color("#6d8587")
	style.set_border_width_all(1)
	style.border_width_bottom = 2 if selected else 1
	style.set_corner_radius_all(1)
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _movement_status_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#e5ece8")
	style.border_color = Color("#6f9f98")
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(1)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style


func _enter_dossier_target() -> void:
	if _action_feedback_sequence_active:
		_skip_action_feedback_sequence()
		return
	if not dossier_known or dossier_coord.is_empty():
		action_feedback.text = "当前节点尚未解析，无法进入。"
		return
	if dossier_coord == state.player.get("coord", []):
		_open_current_node()
		return
	if not bool(current_preview.get("valid", false)) and reachable_route_count > 0:
		_return_to_route_shortlist()
		return
	_select_target(dossier_coord)


func _return_to_route_shortlist() -> void:
	var focus_range := _focus_candidate_range_text()
	AudioManager.play_sfx("click")
	_preview_target([])
	side_scroll.scroll_vertical = 0
	if not route_shortlist_buttons.is_empty() and route_shortlist_buttons[0].visible:
		route_shortlist_buttons[0].grab_focus()
	_show_objective_feedback(
		"可达路线",
		"已返回%s" % (focus_range if not focus_range.is_empty() else "路线候选"),
		"单击一行查看档案，再确认进入；不会自动移动",
		Color("#65d8cb"),
		1.2
	)


func _select_movement(movement_id: String) -> void:
	if _action_feedback_sequence_active:
		return
	if not Config.movement_patterns.has(movement_id):
		return
	if _is_first_move_guided() and movement_id != "mx_walk":
		_show_objective_feedback(
			"首次行动",
			"先完成一次普通移动",
			"完成后显示已携带的直线推进；其他协议获得道具后再出现",
			Color("#f0bc55")
		)
		board_view.grab_focus()
		return
	var pattern: Dictionary = Config.get_catalog_entry("movement", movement_id)
	if bool(pattern.get("consumes_item", false)) and not _has_movement_item(movement_id):
		var item_id := str(MOVEMENT_ITEM_IDS.get(movement_id, ""))
		var item_name := str(Config.items.get(item_id, {}).get("name", "对应移动道具"))
		action_feedback.text = "未持有%s，%s尚未就绪。" % [item_name, str(pattern.get("display_name", movement_id))]
		_show_objective_feedback(
			"协议未就绪",
			"先获得%s" % item_name,
			"探索节点获得道具后，对应协议会自动出现",
			Color("#f0bc55")
		)
		board_view.grab_focus()
		return
	AudioManager.play_sfx("click")
	selected_movement_id = movement_id
	_refresh_movement_buttons()
	var current_coord: Array = state.player.get("coord", [])
	var current_site := ExtractionSystemScript.get_site_at_coord(state, current_coord)
	var must_resolve_current_node := (
		dossier_known
		and dossier_coord == current_coord
		and (
			(node_action_button.visible and not node_action_button.disabled)
			or interaction_panel.visible
			or upgrade_panel.visible
			or (
				not current_site.is_empty()
				and str(current_site.get("status", "hidden")) != "hidden"
			)
		)
	)
	if must_resolve_current_node:
		# 脚下节点是移动前的强制操作，切协议不能把它从档案中抹掉。
		_preview_target(current_coord)
		board_view.pulse_selection(current_coord)
	else:
		# 协议切换会改变整组可达节点与路线风险，旧路线档案不再是当前选择。
		# 回到候选比较，让玩家先看重算后的 A—C，再明确选中新目标。
		_preview_target([])
		board_view.reset_navigation_focus(current_coord)
		side_scroll.scroll_vertical = 0
	_show_objective_feedback(
		"移动协议",
		"已选：%s" % str(pattern.get("display_name", movement_id)),
		_movement_rule_detail(movement_id),
		Color("#65d8cb"),
		1.2
	)
	board_view.grab_focus()


func _preview_target_from_input(coord: Array) -> void:
	if _action_feedback_sequence_active:
		return
	_cancel_objective_feedback()
	AudioManager.play_sfx("map_select")
	_preview_target(coord)
	board_view.pulse_selection(coord)


func _preview_target(coord: Array) -> void:
	if coord.is_empty() or state == null:
		current_preview = {}
		board_view.set_preview({})
		target_info.text = "选择一个节点预览路线。"
		cost_preview.text = "AP — · Tick — · 噪声 —"
		dossier_known = false
		dossier_coord = coord.duplicate()
		_refresh_archive_dossier()
		_refresh_objective_guide()
		return
	dossier_coord = coord.duplicate()
	dossier_known = true
	var pattern := Config.get_catalog_entry("movement", selected_movement_id)
	current_preview = MovementResolverScript.preview(
		state.board,
		state.player.get("coord", []),
		coord,
		pattern
	)
	var ap_cost := int(current_preview.get("ap_cost", 0))
	var available_ap := int(state.player.get("action_points", 0))
	if bool(current_preview.get("valid", false)) and ap_cost > available_ap and state.gameplay_version != 2:
		current_preview["valid"] = false
		current_preview["reason"] = "行动力不足：需要%d AP，当前仅%d AP" % [ap_cost, available_ap]
	if bool(current_preview.get("valid", false)):
		current_preview["world_response"] = WorldTurnResolverScript.preview_action_consequences(
			state,
			pattern,
			coord,
			str(MOVEMENT_ITEM_IDS.get(selected_movement_id, "")),
			Config.enemies,
			Config.movement_patterns
		)
	board_view.set_cursor_coord(coord)
	board_view.set_preview(current_preview)
	var cell: Dictionary = state.board.get_cell(coord)
	var revealed := bool(cell.get("revealed", false))
	var reveal_text := "情报已确认" if revealed else "迷雾信号"
	var node_name := _node_name(str(cell.get("node_type", "empty"))) if revealed else "未知节点"
	var entity: Dictionary = state.board.get_entity_at(coord)
	var entity_text := ""
	if not entity.is_empty() and (not bool(entity.get("hidden", false)) or revealed):
		var enemy: Resource = Config.enemies.get(str(entity.get("enemy_id", ""))) as Resource
		entity_text = "\n敌方信号：%s · %s" % [
			str(enemy.name) if enemy != null else str(entity.get("enemy_id", "")),
			_behavior_name(str(entity.get("behavior", ""))),
		]
	target_info.text = "%s · %s\n%s%s\n%s" % [
		node_name,
		_zone_name(str(cell.get("zone", "outer"))),
		reveal_text,
		entity_text,
		str(current_preview.get("reason", "可执行")) if not bool(current_preview.get("valid", false)) else "路线合法",
	]
	cost_preview.text = "AP %d · Tick +%d · 噪声 %d · 风险 %s\n路径：%s" % [
		int(current_preview.get("ap_cost", 0)),
		int(current_preview.get("world_ticks", 0)),
		int(current_preview.get("noise", 0)),
		str(current_preview.get("risk", "未知")),
		_path_mode_name(str(current_preview.get("path_mode", "trace"))),
	]
	_refresh_archive_dossier()
	_refresh_objective_guide()


func _refresh_archive_dossier() -> void:
	PaperTheme.schedule(self)
	if dossier_panel == null or state == null:
		return
	if not dossier_known:
		_refresh_empty_dossier()
		return
	_apply_dossier_content_mode()
	var cell: Dictionary = state.board.get_cell(dossier_coord) if dossier_known else {}
	var is_revealed := dossier_known and not cell.is_empty() and bool(cell.get("revealed", false))
	var node_type := str(cell.get("node_type", "empty")) if not cell.is_empty() else ""
	var node_name := _node_name(node_type) if is_revealed else "未解析节点"
	var entity: Dictionary = state.board.get_entity_at(dossier_coord) if dossier_known else {}
	var entity_visible := (
		not entity.is_empty()
		and (not bool(entity.get("hidden", false)) or is_revealed)
	)
	var entity_name := "无已知敌方信号"
	if entity_visible:
		var enemy: Resource = Config.enemies.get(str(entity.get("enemy_id", ""))) as Resource
		entity_name = str(enemy.name) if enemy != null else str(entity.get("enemy_id", "未知信号"))
	var is_current_node: bool = dossier_known and dossier_coord == state.player.get("coord", [])
	var current_site: Dictionary = ExtractionSystemScript.get_site_at_coord(state, dossier_coord) if is_current_node else {}
	var can_open_current: bool = is_current_node and (
		node_type in [
			"merchant", "safe_house", "upgrade", "event", "teleport", "loot", "treasure", "boss",
		]
		or (not current_site.is_empty() and str(current_site.get("status", "hidden")) != "hidden")
		or not state.inventory.get("pending_reward_choices", {}).is_empty()
		or not state.inventory.get("pending_node_reward", {}).is_empty()
	)
	dossier_category.text = (
		"敌方棋子 / %s" % _behavior_name(str(entity.get("behavior", "")))
		if entity_visible
		else (_node_category(node_type) if is_revealed else "地点详情 / 未解析")
	)
	dossier_title.text = entity_name if entity_visible else node_name
	dossier_version.text = (
		"行动预告"
		if entity_visible
		else ("▥ ▥▥▥　VER 7.22" if is_revealed else "未解析")
	)
	var world_response: Dictionary = current_preview.get("world_response", {})
	var show_world_response := (
		dossier_known
		and bool(current_preview.get("valid", false))
		and bool(world_response.get("valid", false))
	)
	dossier_risk.visible = show_world_response
	if show_world_response:
		var response_palette := _world_response_palette(
			str(world_response.get("threat_level", "clear"))
		)
		dossier_risk.text = _world_response_dossier_text(world_response)
		dossier_risk.add_theme_color_override("font_color", response_palette.text)
		dossier_risk.add_theme_stylebox_override(
			"normal",
			_response_strip_style(response_palette.accent, response_palette.background)
		)
	var distance := int(current_preview.get("distance", 0))
	var ap_cost := int(current_preview.get("ap_cost", 0))
	var route_valid := bool(current_preview.get("valid", false))
	var is_same_coord: bool = dossier_known and dossier_coord == state.player.get("coord", [])
	if not current_site.is_empty():
		var site_status := str(current_site.get("status", "hidden"))
		var extraction_tick_cost := 1 if site_status in ["revealed", "charging", "contested"] else 0
		dossier_meta.text = "距离 0　·　消耗 0 AP\nTick +%d　·　噪声 +0" % extraction_tick_cost
	else:
		dossier_meta.text = "距离 %s　·　消耗 %s AP\nTick +%s　·　噪声 +%s" % [
			"0" if is_same_coord else (str(distance) if route_valid else "不可达"),
			"0" if is_same_coord else (str(ap_cost) if route_valid else "—"),
			"0" if is_same_coord else (str(int(current_preview.get("world_ticks", 0))) if route_valid else "—"),
			"0" if is_same_coord else (str(int(current_preview.get("noise", 0))) if route_valid else "—"),
		]
	if dossier_image != null:
		dossier_image_title.text = "回收版本影像"
		var texture_name := "battle_zero_maintenance"
		if entity_visible or node_type in ["boss", "elite"]:
			texture_name = "battle_treasure"
		elif node_type in ["merchant", "safe_house", "upgrade"]:
			texture_name = "archive_hall"
		elif node_type in ["battle", "event"]:
			texture_name = "battle_corridor"
		dossier_image.texture = ArtCatalog.background_texture(texture_name, PackedStringArray(["battle_corridor"]))
	if entity_visible:
		var next_coord: Array = entity.get("next_coord", dossier_coord)
		var remaining := maxi(0, int(entity.get("next_action_tick", 0)) - int(state.world_tick))
		dossier_section.text = (
			"红色五边形是会行动的敌方棋子，脚下六边形路线节点始终固定。\n"
			+ "%s将在 %d Tick 后执行“%s”。预告落点：%s。每次确认地图移动都会推进世界。" % [
				entity_name,
				remaining,
				_behavior_name(str(entity.get("behavior", ""))),
				_map_target_brief(next_coord),
			]
		)
	else:
		dossier_section.text = _node_archive_description(
			node_type,
			is_revealed,
			entity_name,
			bool(current_preview.get("valid", false)),
			str(cell.get("reward_state", "available"))
		)
	_refresh_dossier_rewards(node_type, cell, is_revealed, entity, entity_visible)
	var route_summary := _route_choice_summary(dossier_coord, route_valid, is_same_coord)
	dossier_route.text = str(route_summary.get("title", "本步取舍"))
	dossier_route_from.text = "◆"
	dossier_route_from.tooltip_text = "当前位置"
	dossier_route_to.text = _route_target_glyph(node_type, is_revealed, entity_visible)
	dossier_route_to.tooltip_text = dossier_title.text if dossier_known else "未确认目标"
	var target_accent := (
		_route_target_accent(node_type, is_revealed, entity_visible)
		if route_valid or is_same_coord
		else Color("#7d8584")
	)
	_set_route_label_accent(dossier_route_to, target_accent)
	dossier_route_arrow.text = "当前" if is_same_coord else ("━━━━" if route_valid else "┄┄┄")
	dossier_route_arrow.add_theme_color_override(
		"font_color",
		Color("#267f77") if route_valid or is_same_coord else Color("#7d8584")
	)
	dossier_route_comparison.text = str(route_summary.get("detail", "没有其他可执行路线"))
	var has_pending_choice: bool = not state.inventory.get("pending_reward_choices", {}).is_empty()
	var has_pending_cargo: bool = not state.inventory.get("pending_node_reward", {}).is_empty()
	var record_only: bool = (
		can_open_current
		and not has_pending_choice
		and not has_pending_cargo
		and _is_record_only_node_action(node_type, cell)
	)
	var route_recovery: bool = (
		not route_valid
		and not can_open_current
		and not is_same_coord
		and reachable_route_count > 0
	)
	var can_reselect_route: bool = (
		route_valid
		and not is_same_coord
		and not can_open_current
		and not focus_route_coords.is_empty()
	)
	route_reselect_button.visible = can_reselect_route
	if can_reselect_route:
		var focus_range := _focus_candidate_range_text().trim_prefix("候选")
		route_reselect_button.text = "← 重选 %s" % focus_range
		route_reselect_button.tooltip_text = (
			"返回候选%s比较，共%d条路线可达；不消耗 AP，不推进 Tick"
			% [focus_range, reachable_route_count]
		)
	dossier_enter_button.disabled = not route_valid and not can_open_current and not route_recovery
	if can_open_current and has_pending_choice:
		dossier_enter_button.text = "选择回收奖励"
	elif can_open_current and has_pending_cargo:
		dossier_enter_button.text = "处理待装货物"
	elif can_open_current and not current_site.is_empty():
		dossier_enter_button.text = _extraction_primary_action_text(current_site)
		dossier_enter_button.disabled = str(current_site.get("status", "hidden")) == "complete"
	elif can_open_current:
		dossier_enter_button.text = _current_node_action_text(node_type, cell)
	elif is_same_coord:
		dossier_enter_button.text = _current_node_complete_hint(node_type)
	elif route_recovery:
		dossier_enter_button.text = _route_recovery_button_text()
	elif not route_valid:
		dossier_enter_button.text = "当前不可达"
	elif entity_visible:
		dossier_enter_button.text = "确认接战（消耗 %d AP）" % ap_cost
	else:
		dossier_enter_button.text = "确认进入（消耗 %d AP）" % ap_cost
	if state.gameplay_version == 2 and ap_cost > int(state.player.action_points):
		dossier_enter_button.text = "透支前往 · 失去%d生命" % int(PressureSystemScript.preview_action_cost(state, ap_cost).damage)
	var secondary_action := record_only or route_recovery
	dossier_enter_button.add_theme_stylebox_override(
		"normal", _record_button_style(false) if secondary_action else _enter_button_style(false)
	)
	dossier_enter_button.add_theme_stylebox_override(
		"hover", _record_button_style(true) if secondary_action else _enter_button_style(true)
	)
	dossier_enter_button.add_theme_stylebox_override(
		"pressed", _record_button_style(true) if secondary_action else _enter_button_style(true)
	)
	dossier_enter_button.add_theme_stylebox_override(
		"focus", _record_button_style(true) if secondary_action else _enter_button_style(true)
	)


func _route_recovery_button_text() -> String:
	var focus_range := _focus_candidate_range_text()
	if focus_range.is_empty():
		return "查看%d条可达路线" % reachable_route_count
	return "返回%s · %d条可达路线" % [focus_range, reachable_route_count]


func _current_node_action_text(node_type: String, cell: Dictionary) -> String:
	var service_available := str(cell.get("reward_state", "available")) == "available"
	match node_type:
		"merchant": return "浏览商店（不推进 Tick）"
		"safe_house": return "选择安全屋服务" if service_available else "管理安全屋"
		"upgrade": return "升级一张卡牌" if service_available else "查看升格记录"
		"event": return "处理当前事件" if service_available else "查看事件记录"
		"teleport": return "使用跃迁（+1 Tick）"
		"loot": return "查看回收记录"
		"treasure": return "打开秘藏奖励" if service_available else "查看秘藏记录"
		"boss": return "查看核心档案"
	return "查看节点记录"


func _is_record_only_node_action(node_type: String, cell: Dictionary) -> bool:
	if node_type == "loot" or node_type == "boss":
		return true
	if node_type == "safe_house" and str(cell.get("reward_state", "available")) != "available":
		for raw_cargo in state.inventory.get("cargo_items", []) if state != null else []:
			if raw_cargo is Dictionary and str(raw_cargo.get("catalog", "")) == "equipment":
				return false
		return true
	return (
		node_type in ["upgrade", "event", "treasure"]
		and str(cell.get("reward_state", "available")) != "available"
	)


func _current_node_complete_hint(node_type: String) -> String:
	match node_type:
		"start": return "投放完成 · 选择下一步"
		"battle", "elite": return "战斗完成 · 选择下一步"
	return "已抵达 · 选择下一步"


func _select_shortlist_candidate(shortlist_index: int) -> void:
	if shortlist_index < 0 or shortlist_index >= focus_route_coords.size():
		return
	_preview_target_from_input(focus_route_coords[shortlist_index])
	# 候选行只负责预览。焦点交回棋盘后，确认键仍遵循“预览一次、再次确认”的两步规则。
	board_view.grab_focus()


func _refresh_route_shortlist() -> void:
	if route_shortlist_panel == null or state == null or state.board == null:
		return
	var previews_by_key := {}
	for preview in _route_choice_previews():
		var preview_coord: Array = preview.get("coord", [])
		previews_by_key[state.board.coord_key(preview_coord)] = preview
	var labels := ["A", "B", "C"]
	route_shortlist_roles.clear()
	for shortlist_index in route_shortlist_buttons.size():
		var visible := shortlist_index < focus_route_coords.size()
		route_shortlist_buttons[shortlist_index].visible = visible
		if not visible:
			continue
		var coord: Array = focus_route_coords[shortlist_index]
		var preview: Dictionary = previews_by_key.get(state.board.coord_key(coord), {})
		var cell: Dictionary = state.board.get_cell(coord)
		var revealed := not cell.is_empty() and bool(cell.get("revealed", false))
		var node_type := str(cell.get("node_type", "empty"))
		var entity: Dictionary = state.board.get_entity_at(coord)
		var entity_visible := (
			not entity.is_empty()
			and (not bool(entity.get("hidden", false)) or revealed)
		)
		var target_name := _node_name(node_type) if revealed else "未知信号"
		if entity_visible:
			var enemy: Resource = Config.enemies.get(str(entity.get("enemy_id", ""))) as Resource
			target_name = str(enemy.name) if enemy != null else "敌方信号"
		var reward_preview := _dossier_reward_preview(
			node_type,
			cell,
			revealed,
			entity,
			entity_visible
		)
		var outcome_name := str(reward_preview.get("title", "收益待解析"))
		if outcome_name == "节点产出 · 未解析":
			outcome_name = "收益待解析"
		var compact_outcome_name := outcome_name.replace(" + ", "+")
		var response: Dictionary = preview.get("world_response", {})
		var response_bucket := _route_response_bucket(response)
		var decision_role := _route_candidate_decision_role(coord, response)
		route_shortlist_roles.append(decision_role)
		var palette := _world_response_palette(
			"contact" if response_bucket == "contact" else response_bucket
		)
		var accent := _route_target_accent(node_type, revealed, entity_visible)
		route_shortlist_badges[shortlist_index].text = labels[shortlist_index]
		route_shortlist_badges[shortlist_index].add_theme_stylebox_override(
			"normal", _shortlist_badge_style(accent)
		)
		route_shortlist_titles[shortlist_index].text = "%s｜%s → %s" % [
			decision_role,
			target_name,
			compact_outcome_name,
		]
		var detail_text := "%d AP · +%d Tick · %s" % [
			int(preview.get("ap_cost", 0)),
			int(preview.get("world_ticks", 0)),
			_route_shortlist_detail_brief(response),
		]
		var full_detail_text := "%d AP · +%d Tick · %s" % [
			int(preview.get("ap_cost", 0)),
			int(preview.get("world_ticks", 0)),
			_world_response_brief(response),
		]
		route_shortlist_details[shortlist_index].text = detail_text
		route_shortlist_risks[shortlist_index].text = _route_shortlist_risk_text(
			response,
			response_bucket
		)
		route_shortlist_risks[shortlist_index].add_theme_color_override(
			"font_color", palette.text
		)
		route_shortlist_risks[shortlist_index].add_theme_stylebox_override(
			"normal",
			_shortlist_risk_style(palette)
		)
		route_shortlist_buttons[shortlist_index].tooltip_text = (
			"候选%s · %s\n%s\n单击只查看档案，不会直接移动"
			% [
				labels[shortlist_index],
				route_shortlist_titles[shortlist_index].text,
				full_detail_text,
			]
		)
		route_shortlist_buttons[shortlist_index].add_theme_stylebox_override(
			"normal", _shortlist_row_style(accent, false)
		)
		route_shortlist_buttons[shortlist_index].add_theme_stylebox_override(
			"hover", _shortlist_row_style(accent, true)
		)
		route_shortlist_buttons[shortlist_index].add_theme_stylebox_override(
			"pressed", _shortlist_row_style(accent, true)
		)
		route_shortlist_buttons[shortlist_index].add_theme_stylebox_override(
			"focus", _shortlist_row_style(accent, true)
		)
	var tradeoff_summary := _focus_route_tradeoff_summary()
	route_shortlist_heading.text = (
		"候选取舍：%s" % tradeoff_summary
		if not tradeoff_summary.is_empty()
		else "候选取舍：等待路线"
	)


func _apply_dossier_content_mode() -> void:
	if _dossier_tutorial_mode:
		return
	var show_shortlist := not dossier_known and not focus_route_coords.is_empty()
	for section in dossier_detail_sections:
		if is_instance_valid(section):
			section.visible = dossier_known
	# 等待选路时保留一张实时区域扫描，维持档案纸面的视觉完整度；
	# 它不提供节点情报，也不会与候选路线争夺输入焦点。
	if not dossier_known:
		for section in dossier_tutorial_image_sections:
			if is_instance_valid(section):
				section.visible = true
	# 没有可执行路线时保留代价与恢复提示，不能留下一个只有标题的空档案。
	if not dossier_known and not show_shortlist:
		dossier_meta_panel.visible = true
		dossier_route_panel.visible = true
	route_shortlist_panel.visible = show_shortlist


func _refresh_empty_dossier() -> void:
	PaperTheme.schedule(self)
	var focus_range := _focus_candidate_range_text()
	dossier_category.text = "地点详情 / 等待选择"
	dossier_title.text = "选择橙色节点"
	dossier_version.text = "ROUTE PREVIEW"
	dossier_risk.visible = false
	dossier_image_title.text = "当前区域"
	dossier_image.texture = ArtCatalog.background_texture("map")
	dossier_meta.text = "距离 —　·　消耗 — AP\nTick +—　·　噪声 +—"
	if not focus_range.is_empty():
		dossier_section.text = (
			"地图节点整局固定。先看%s；单击橙色节点比较代价与敌方行动，再确认进入。"
			% focus_range
		)
	else:
		dossier_section.text = "地图节点整局固定。单击橙色节点比较代价与敌方行动，再确认进入。"
	_refresh_dossier_rewards("empty", {}, false, {}, false)
	dossier_route.text = (
		"本步取舍 · %s优先 / 共%d条可执行" % [focus_range, reachable_route_count]
		if reachable_route_count > 0
		else "本步取舍 · 等待目标"
	)
	dossier_route_from.text = "◆"
	dossier_route_from.tooltip_text = "当前位置"
	dossier_route_to.text = "?"
	dossier_route_to.tooltip_text = "尚未选择目标"
	_set_route_label_accent(dossier_route_to, Color("#88869f"))
	dossier_route_arrow.text = "┄┄┄"
	dossier_route_arrow.add_theme_color_override("font_color", Color("#7d8584"))
	if reachable_route_count > focus_route_coords.size():
		dossier_route_comparison.text = "%s为优先 · 其余%d条仍可选" % [
			focus_range,
			maxi(
				0,
				reachable_route_count - focus_route_coords.size()
			),
		]
	elif not focus_range.is_empty():
		dossier_route_comparison.text = "%s均可选 · 选择后比较风险" % focus_range
	else:
		dossier_route_comparison.text = "选择节点后比较替代路线风险"
	dossier_enter_button.text = "先选择橙色节点"
	dossier_enter_button.disabled = true
	if route_reselect_button != null:
		route_reselect_button.visible = false
	_refresh_route_shortlist()
	_apply_dossier_content_mode()


func _refresh_objective_guide() -> void:
	if objective_ribbon == null or state == null:
		return
	objective_ribbon.visible = true
	if not state.inventory.get("pending_reward_choices", {}).is_empty():
		objective_step.text = "必须处理"
		objective_title.text = "选择一项回收奖励"
		objective_detail.text = "完成奖励选择后，地图行动才会继续"
		return
	if not state.inventory.get("pending_node_reward", {}).is_empty():
		objective_step.text = "必须处理"
		objective_title.text = "整理待装货物"
		objective_detail.text = "货舱已满或奖励待确认，先决定携带或放弃"
		return
	var current_site := ExtractionSystemScript.get_site_at_coord(
		state,
		state.player.get("coord", [])
	)
	if not current_site.is_empty() and str(current_site.get("status", "hidden")) != "hidden":
		var site_status := str(current_site.get("status", "hidden"))
		objective_title.text = _extraction_primary_action_text(current_site)
		match site_status:
			"revealed":
				objective_step.text = "主线 2/3"
				objective_detail.text = "使用右侧主按钮；启动后需坚守 %d Tick" % int(
					current_site.get("base_ticks", 2)
				)
			"charging":
				objective_step.text = "主线 3/3"
				objective_detail.text = "使用右侧主按钮推进 1 Tick；敌方棋子也会行动"
			"contested":
				objective_step.text = "撤离受阻"
				objective_detail.text = "先完成当前接战；胜利后从右侧继续撤离"
			"awaiting_confirmation":
				objective_step.text = "最后确认"
				objective_detail.text = "使用右侧主按钮结束本局，或暂不撤离继续深入"
			"complete":
				objective_step.text = "远征完成"
				objective_detail.text = "货物已经带出，正在生成本局结算"
		return
	if node_action_button.visible and not node_action_button.disabled:
		var current_coord: Array = state.player.get("coord", [])
		var current_cell: Dictionary = state.board.get_cell(current_coord)
		var current_node_type := str(current_cell.get("node_type", "empty"))
		objective_step.text = "当前节点"
		objective_title.text = _current_node_action_text(current_node_type, current_cell)
		objective_detail.text = (
			"进入节点的 Tick 已结算；选择一项服务后再规划路线"
			if current_node_type == "safe_house"
			else "先处理脚下节点，再规划下一段路线"
		)
		return
	if dossier_known and bool(current_preview.get("valid", false)):
		var target_entity: Dictionary = state.board.get_entity_at(dossier_coord)
		var target_has_enemy := (
			not target_entity.is_empty()
			and (
				not bool(target_entity.get("hidden", false))
				or bool(state.board.get_cell(dossier_coord).get("revealed", false))
			)
		)
		objective_step.text = "步骤 2/2"
		objective_title.text = "%s：%s%s" % [
			"确认接战" if target_has_enemy else "确认进入",
			dossier_title.text,
			" → %s" % dossier_outcome_value if not dossier_outcome_value.is_empty() else "",
		]
		objective_detail.text = "单击 / 确认键 · %d AP / +%d Tick · %s" % [
			int(current_preview.get("ap_cost", 0)),
			int(current_preview.get("world_ticks", 0)),
			_world_response_brief(current_preview.get("world_response", {})),
		]
		return
	objective_step.text = "步骤 1/2"
	var focus_range := _focus_candidate_range_text()
	if not focus_route_coords.is_empty():
		var tradeoff_summary := _focus_route_tradeoff_summary()
		objective_title.text = "选择路线：%s" % (
			tradeoff_summary if not tradeoff_summary.is_empty() else focus_range
		)
		objective_detail.text = (
			"鼠标/方向键选择%s · 细橙仍可选 · 红棋随 Tick 行动" % focus_range.trim_prefix("候选")
			if reachable_route_count > focus_route_coords.size()
			else "鼠标/方向键选择%s · 红棋随 Tick 行动" % focus_range.trim_prefix("候选")
		)
	else:
		objective_title.text = "选择一个橙色发光节点"
		objective_detail.text = "鼠标单击橙色节点；方向键移动光标后按确认 · 节点固定，红棋会行动"


func _select_target(coord: Array) -> void:
	if state == null or coord.is_empty():
		return
	if _action_feedback_sequence_active:
		return
	if _is_map_action_blocked():
		action_feedback.text = "请先完成当前选择。"
		_show_objective_feedback(
			"无法行动",
			"先完成当前选择",
			"奖励、货物或节点事件处理完毕后才能继续移动",
			Color("#ef6b70")
		)
		return
	if state.gameplay_version == 2 and state.board.get_cell(coord).get("v2_deep", false) and not state.journey.deep_entered:
		_show_deep_choice(coord)
		return
	_preview_target(coord)
	if not bool(current_preview.get("valid", false)):
		action_feedback.text = "无法行动：%s" % current_preview.get("reason", "目标无效")
		_show_objective_feedback(
			"无法行动",
			"这条路线不可执行",
			str(current_preview.get("reason", "目标无效")),
			Color("#ef6b70")
		)
		return
	var origin_coord: Array = state.player.get("coord", []).duplicate()
	var path_mode := str(current_preview.get("path_mode", "trace"))
	var action_ap_cost := int(current_preview.get("ap_cost", 0))
	var committed_world_response: Dictionary = (
		current_preview.get("world_response", {}) as Dictionary
	).duplicate(true)
	var consumable_id := str(MOVEMENT_ITEM_IDS.get(selected_movement_id, ""))
	var result: Dictionary = WorldTurnResolverScript.resolve_action(
		state,
		Config.get_catalog_entry("movement", selected_movement_id),
		coord,
		consumable_id,
		Config.enemies,
		Config.movement_patterns
	)
	if not bool(result.get("success", false)):
		action_feedback.text = "行动失败：%s" % result.get("reason", "未知错误")
		_show_objective_feedback(
			"行动失败",
			"地图状态没有改变",
			str(result.get("reason", "未知错误")),
			Color("#ef6b70")
		)
		return
	BehaviorLogScript.record_movement(state, selected_movement_id, result)
	GameState.save_extraction_checkpoint()
	var destination: Array = result.get("destination", coord)
	AudioManager.play_sfx("map_move")
	board_view.play_route_feedback(origin_coord, destination, path_mode)
	var encounter: Dictionary = result.get("encounter", {})
	if not encounter.is_empty():
		action_feedback.text = ""
		GameState.begin_extraction_encounter(encounter)
		return
	var ai_result: Dictionary = result.get("ai", {})
	var deployment_result: Dictionary = result.get("deployment", {})
	var moved_count := (ai_result.get("moved", []) as Array).size()
	var deployed_count := (deployment_result.get("deployed", []) as Array).size()
	var node_result: Dictionary = result.get("node", {})
	var destination_kind := str(node_result.get(
		"kind",
		state.board.get_cell(destination).get("node_type", "empty")
	))
	var action_receipt_text := "%s完成：已抵达%s；世界只推进 %d Tick。" % [
		str(current_preview.get("movement_name", "移动")),
		_node_name(destination_kind),
		int(result.get("tick_advanced", 0)),
	]
	if moved_count > 0 or deployed_count > 0:
		action_receipt_text += "\n敌人行动 %d；新部署 %d。" % [moved_count, deployed_count]
	var pressure_result: Dictionary = result.get("pressure", {})
	if bool(pressure_result.get("overload", false)):
		action_receipt_text += "\n过载%d层：生命-%d，追猎+%d。" % [
			int(pressure_result.get("next_stack", 0)),
			int(pressure_result.get("damage", 0)),
			int(pressure_result.get("hunt_gain", 0)),
		]
	if not str(result.get("item_rule_reason", "")).is_empty():
		action_receipt_text += "\n%s。" % str(result.item_rule_reason)
	if not node_result.is_empty():
		action_receipt_text += "\n%s" % _describe_node_result(node_result)
	var combo_decay: Dictionary = result.get("combo_decay", {})
	if bool(combo_decay.get("decayed", false)):
		action_receipt_text += "\n连猎衰减：%d → %d。" % [
			int(combo_decay.get("before", 0)),
			int(combo_decay.get("after", 0)),
		]
	var warnings: Array = state.hunt.get("deployment_warnings", [])
	if not warnings.is_empty():
		action_receipt_text += "\n部署预告：%s方向，Tick %d抵达。" % [
			str(warnings[0].get("direction", "未知")),
			int(warnings[0].get("arrives_at_tick", state.world_tick + 1)),
		]
	if selected_movement_id != "mx_walk" and not _has_movement_item(selected_movement_id):
		selected_movement_id = "mx_walk"
	var visible_world_moves := _visible_world_moves(ai_result)
	var visible_deployed_ids := _visible_deployed_ids(deployment_result)
	_refresh_all()
	var response_palette := _world_response_palette(
		str(committed_world_response.get("threat_level", "clear"))
	)
	_begin_action_feedback_sequence({
		"action_text": action_receipt_text,
		"destination_name": _node_name(destination_kind),
		"detail": "%d AP / +%d Tick · %s" % [
			action_ap_cost,
			int(result.get("tick_advanced", 0)),
			_world_response_brief(committed_world_response),
		],
		"accent": response_palette.accent.lightened(0.1),
		"node_kind": str(node_result.get("kind", "")),
	}, not visible_world_moves.is_empty() or not visible_deployed_ids.is_empty())
	board_view.play_world_response_feedback(visible_world_moves, visible_deployed_ids)
	board_view.pulse_selection(destination)


func _is_map_action_blocked() -> bool:
	return (
		_action_feedback_sequence_active
		or upgrade_panel.visible
		or interaction_panel.visible
		or not state.inventory.get("pending_reward_choices", {}).is_empty()
	)


func _begin_action_feedback_sequence(receipt: Dictionary, has_visible_response: bool) -> void:
	if _action_feedback_sequence_tween != null and _action_feedback_sequence_tween.is_valid():
		_action_feedback_sequence_tween.kill()
	_pending_action_receipt = receipt.duplicate(true)
	_action_feedback_sequence_active = true
	board_view.set_preview({})
	board_view.set_reachable_coords([])
	if dossier_enter_button != null:
		dossier_enter_button.disabled = false
		dossier_enter_button.text = str(receipt.get(
			"skip_action_text",
			"快速结算 · 不额外推进 Tick"
		))
	action_feedback.text = str(receipt.get("progress_text", "行动进行中：玩家正在移动。"))
	_set_action_feedback_phase(
		str(receipt.get("action_step", "行动中")),
		str(receipt.get(
			"action_title",
			"正在抵达 %s" % str(receipt.get("destination_name", "目标节点"))
		)),
		str(receipt.get(
			"action_detail",
			"固定节点不动 · 白色玩家沿橙线移动 · 红棋随后响应 Tick"
		)) + " · 确认键快速结算",
		receipt.get("action_accent", Color("#65d8cb"))
	)
	if has_visible_response:
		return
	_action_feedback_sequence_tween = create_tween()
	_action_feedback_sequence_tween.tween_interval(
		0.04 if Settings.reduced_motion else QUIET_ACTION_RECEIPT_DELAY_SECONDS
	)
	_action_feedback_sequence_tween.tween_callback(_finish_action_feedback_sequence)


func _on_world_response_started(moved_count: int, deployed_count: int) -> void:
	if not _action_feedback_sequence_active:
		return
	AudioManager.play_sfx("world_response")
	action_feedback.text = str(_pending_action_receipt.get(
		"response_progress_text",
		"世界响应中：红棋正在按本次 Tick 行动。"
	))
	var response_prefix := str(_pending_action_receipt.get(
		"response_detail_prefix",
		"固定节点不动"
	))
	_set_action_feedback_phase(
		str(_pending_action_receipt.get("response_step", "世界响应")),
		str(_pending_action_receipt.get("response_title", "红棋正在行动")),
		"%s · %d 枚红棋位移 · %d 枚红棋部署" % [
			response_prefix,
			moved_count,
			deployed_count,
		] + " · 确认键快速结算",
		_pending_action_receipt.get("response_accent", Color("#ee5b67"))
	)


func _on_world_response_finished() -> void:
	_finish_action_feedback_sequence()


func _skip_action_feedback_sequence() -> void:
	if not _action_feedback_sequence_active:
		return
	board_view.finish_action_feedback_immediately()
	_finish_action_feedback_sequence()


func _finish_action_feedback_sequence() -> void:
	if not _action_feedback_sequence_active:
		return
	if _action_feedback_sequence_tween != null and _action_feedback_sequence_tween.is_valid():
		_action_feedback_sequence_tween.kill()
	_action_feedback_sequence_tween = null
	_action_feedback_sequence_active = false
	var receipt := _pending_action_receipt.duplicate(true)
	_pending_action_receipt.clear()
	_refresh_all()
	action_feedback.text = str(receipt.get("action_text", "本次行动已经结算。"))
	_show_objective_feedback(
		str(receipt.get("receipt_step", "刚才结算")),
		str(receipt.get(
			"receipt_title",
			"已抵达 %s · 世界已结算" % str(receipt.get("destination_name", "目标节点"))
		)),
		str(receipt.get("detail", "状态已经落地")),
		receipt.get("accent", Color("#65d8cb")),
		1.32
	)
	_present_post_action_resolution(receipt)


func _present_post_action_resolution(receipt: Dictionary) -> void:
	if bool(receipt.get("reopen_extraction", false)):
		var active_site := ExtractionSystemScript.get_active_site(state)
		if not active_site.is_empty() and str(active_site.get("status", "")) != "complete":
			_show_extraction_actions(active_site)
		return
	var node_kind := str(receipt.get("node_kind", ""))
	if not state.inventory.get("pending_reward_choices", {}).is_empty():
		_show_reward_choices()
	else:
		_show_pending_upgrade()
	if (
		state.inventory.get("pending_reward_choices", {}).is_empty()
		and not state.inventory.get("pending_node_reward", {}).is_empty()
	):
		_show_cargo_resolution()
	if (
		node_kind == "event"
		and state.inventory.get("pending_reward_choices", {}).is_empty()
		and state.inventory.get("pending_node_reward", {}).is_empty()
		and not upgrade_panel.visible
		and not interaction_panel.visible
	):
		_open_current_node()
	_show_tutorial("first_move")


func _set_action_feedback_phase(
	step_text: String,
	title_text: String,
	detail_text: String,
	color: Color
) -> void:
	_cancel_objective_feedback(false)
	objective_step.text = step_text
	objective_title.text = title_text
	objective_detail.text = detail_text
	objective_step.add_theme_color_override("font_color", color)
	objective_title.add_theme_color_override("font_color", color.lightened(0.18))
	objective_detail.add_theme_color_override("font_color", color.lightened(0.34))
	objective_ribbon.modulate = Color.WHITE


func _show_objective_feedback(
	step_text: String,
	title_text: String,
	detail_text: String,
	color: Color,
	hold_seconds: float = 0.72
) -> void:
	_cancel_objective_feedback(false)
	objective_step.text = step_text
	objective_title.text = title_text
	objective_detail.text = detail_text
	objective_step.add_theme_color_override("font_color", color)
	objective_title.add_theme_color_override("font_color", color.lightened(0.18))
	objective_ribbon.modulate = Color("#d9ffff")
	_objective_feedback_tween = create_tween()
	_objective_feedback_tween.tween_property(
		objective_ribbon, "modulate", Color.WHITE, 0.18
	)
	_objective_feedback_tween.tween_interval(maxf(0.2, hold_seconds))
	_objective_feedback_tween.tween_callback(_finish_objective_feedback)


func _cancel_objective_feedback(refresh_guide: bool = true) -> void:
	if _objective_feedback_tween != null and _objective_feedback_tween.is_valid():
		_objective_feedback_tween.kill()
	_objective_feedback_tween = null
	objective_ribbon.modulate = Color.WHITE
	objective_step.add_theme_color_override("font_color", OBJECTIVE_STEP_COLOR)
	objective_title.add_theme_color_override("font_color", OBJECTIVE_TITLE_COLOR)
	objective_detail.add_theme_color_override("font_color", OBJECTIVE_DETAIL_COLOR)
	if refresh_guide and state != null:
		_refresh_objective_guide()


func _finish_objective_feedback() -> void:
	_cancel_objective_feedback(true)


func _refresh_all() -> void:
	PaperTheme.schedule(self)
	if state == null:
		return
	board_view.set_snapshot(state.board, state.player.get("coord", []), state.world_tick)
	var template: Dictionary = Config.get_catalog_entry("maps", state.board.template_id)
	var active_count: int = state.board.get_active_coords().size()
	var revealed_count: int = 0
	for cell in state.board.cells:
		if bool(cell.get("revealed", false)):
			revealed_count += 1
	template_label.text = "%s　·　%d 节点　·　已解码 %d" % [
		str(template.get("name", state.board.template_id)),
		active_count,
		revealed_count,
	]
	var phase := PressureSystemScript.get_hunt_phase(int(state.hunt.get("global", 0)))
	var protocol_name := ProtocolMapRulesScript.get_protocol_name(state.protocol_id)
	_refresh_protocol_badge(protocol_name)
	var combo_expire := int(state.hunt.get("combo_expire_tick", -1))
	var global_hunt := int(state.hunt.get("global", 0))
	state_label.text = "步数 %02d　生命 %d/%d　行动力 %d/%d　%s" % [
		state.world_tick,
		int(state.player.get("hp", 0)),
		int(state.player.get("max_hp", 72)),
		int(state.player.get("action_points", 0)),
		int(state.player.get("max_action_points", 18)),
		_hunt_escalation_summary(global_hunt),
	]
	if state.gameplay_version == 2:
		state_label.text = "步数%d　生命%d/%d　行动力%d/%d　携带估值%d" % [state.world_tick,state.player.hp,state.player.max_hp,state.player.action_points,state.player.max_action_points,CargoSystemScript.total_value(state)]
		if not state.hunt.deployment_warnings.is_empty():
			var warning: Dictionary = state.hunt.deployment_warnings[0]
			state_label.text += "　追兵第%d步到达%s" % [warning.arrives_at_tick,str(warning.coord)]
	state_label.tooltip_text = "%s\n协议等级 %d · 敌方棋子 %d · 本局种子 %d" % [
		_hunt_escalation_tooltip(global_hunt),
		int(state.player.get("run_level", 1)),
		state.board.entities.size(),
		state.seed,
	]
	state_label.add_theme_color_override(
		"font_color",
		Color("#ff7d74") if global_hunt >= 80 else (
			Color("#f1bd55") if global_hunt >= 60 else Color("#89dcdf")
		)
	)
	pressure_state.text = (
		"%s协议　XP %d/%d\n"
		+ "行动力 %d/%d　不足时无法移动\n"
		+ "全局追猎 %d/100 · %s\n"
		+ "连猎 %d/5 · %s"
	) % [
		protocol_name,
		int(state.player.get("run_xp", 0)),
		int(state.player.get("next_xp", 30)),
		int(state.player.get("action_points", 0)),
		int(state.player.get("max_action_points", 18)),
		int(state.hunt.get("global", 0)),
		str(phase.get("name", "潜伏")),
		int(state.hunt.get("combo", 0)),
		(
			"Tick %d前续杀" % combo_expire
			if int(state.hunt.get("combo", 0)) > 0
			else "未激活"
		),
	]
	if state.gameplay_version == 2:
		pressure_state.text = "每步消耗1行动力 · 不足时可透支生命\n回收关键宝物或主动深入后，预告并部署追兵"
	var used_slots := CargoSystemScript.used_slots(state)
	var cargo_capacity := int(state.inventory.get("cargo_capacity", 6))
	var cargo_value := CargoSystemScript.total_value(state)
	var local_gold := int(state.inventory.get("local_gold", 0))
	economy_state.text = (
		"▣ 携带 %d/%d" % [used_slots, cargo_capacity]
		if cargo_value <= 0 and local_gold <= 0
		else "▣ 携带 %d/%d　◇ 估值 %d　◎ 金币 %d" % [
			used_slots,
			cargo_capacity,
			cargo_value,
			local_gold,
		]
	)
	_refresh_macro_goal_track()
	_refresh_support_button()
	_refresh_node_action()
	_refresh_movement_buttons()
	var current_site := ExtractionSystemScript.get_site_at_coord(
		state,
		state.player.get("coord", [])
	)
	var must_resolve_current_node := (
		(node_action_button.visible and not node_action_button.disabled)
		or (
			not current_site.is_empty()
			and str(current_site.get("status", "hidden")) != "hidden"
		)
	)
	if must_resolve_current_node:
		_preview_target(state.player.get("coord", []).duplicate())
	else:
		# 每段路线都必须由玩家明确选择。结算后只保留可达节点高亮，
		# 不把推荐节点直接推进到“步骤 2/2”，避免连续确认变成自动赶路。
		_preview_target([])
	_refresh_archive_dossier()
	_refresh_objective_guide()
	_maybe_show_extraction_tutorial()


func _hunt_escalation_summary(global_hunt: int) -> String:
	var normalized := clampi(global_hunt, 0, 100)
	var phase := PressureSystemScript.get_hunt_phase(normalized)
	var current_parameters := DeploymentDirectorScript.get_phase_parameters(normalized)
	var current_interval := int(current_parameters.get("interval", 6))
	if normalized >= 100:
		return "追猎 100%% · %s · 每Tick出现新敌" % str(phase.get("name", "坍缩"))
	var next_threshold := mini(100, int(phase.get("maximum", normalized)) + 1)
	var next_parameters := DeploymentDirectorScript.get_phase_parameters(next_threshold)
	var next_interval := int(next_parameters.get("interval", current_interval))
	var distance := maxi(1, next_threshold - normalized)
	var escalation := (
		"%d%%后每Tick出现新敌" % distance
		if next_interval <= 1
		else "%d%%后新敌 %d→%d Tick/次" % [distance, current_interval, next_interval]
	)
	return "追猎 %d%% · %s · %s" % [
		normalized,
		str(phase.get("name", "潜伏")),
		escalation,
	]


func _hunt_escalation_tooltip(global_hunt: int) -> String:
	var normalized := clampi(global_hunt, 0, 100)
	var phase := PressureSystemScript.get_hunt_phase(normalized)
	var current_parameters := DeploymentDirectorScript.get_phase_parameters(normalized)
	var current_interval := int(current_parameters.get("interval", 6))
	var current_budget := int(current_parameters.get("budget", 2))
	var current_rate := (
		"每 Tick 出现新敌"
		if current_interval <= 1
		else "每 %d Tick 出现新敌" % current_interval
	)
	if normalized >= 100:
		return "追猎阶段：%s · %s · 新敌强度 %d\n已达最高强度，不会因等待自行下降。" % [
			str(phase.get("name", "坍缩")),
			current_rate,
			current_budget,
		]
	var next_threshold := mini(100, int(phase.get("maximum", normalized)) + 1)
	var next_phase := PressureSystemScript.get_hunt_phase(next_threshold)
	var next_parameters := DeploymentDirectorScript.get_phase_parameters(next_threshold)
	var next_interval := int(next_parameters.get("interval", current_interval))
	var next_budget := int(next_parameters.get("budget", current_budget))
	var next_rate := (
		"每 Tick 出现新敌"
		if next_interval <= 1
		else "每 %d Tick 出现新敌" % next_interval
	)
	return "当前：%s · %s · 新敌强度 %d\n下一阶段：%s（%d%%）· %s · 强度 %d→%d" % [
		str(phase.get("name", "潜伏")),
		current_rate,
		current_budget,
		str(next_phase.get("name", "警觉")),
		next_threshold,
		next_rate,
		current_budget,
		next_budget,
	]


func _refresh_macro_goal_track() -> void:
	if state == null or contract_state == null or mission_rail == null:
		return
	var stage := _macro_goal_stage()
	var contract_summary := ContractSystemScript.summary(state, Config.contracts)
	var current_accent := Color("#65ded8")
	var details: Array[String] = [
		"Tick %d/%d · 合同可选" % [
			mini(int(state.world_tick), _stable_extraction_unlock_tick()),
			_stable_extraction_unlock_tick(),
		],
		"出口尚未开放",
		"启动后坚守 2 Tick",
	]
	mission_kicker.text = "远征主线\n%s" % (
		"全部完成" if stage >= 4 else "当前阶段 %d/3" % stage
	)
	match stage:
		1:
			pass
		2:
			var nearest_distance := _nearest_revealed_extraction_distance()
			details[0] = "✓ 出口已开放"
			details[1] = (
				"已抵达 · 右侧启动"
				if nearest_distance == 0
				else "最近 %d 步 · 到达后启动" % nearest_distance
			)
		3:
			current_accent = Color("#efbd63")
			details[0] = "✓ 出口已开放"
			details[1] = "✓ 撤离点已抵达"
			var extraction_status := str(state.extraction.get("status", "charging"))
			match extraction_status:
				"contested":
					details[2] = "受阻 · 接战后续计 %d Tick" % int(
						state.extraction.get("remaining_ticks", 0)
					)
				"awaiting_confirmation":
					details[2] = "倒计时完成 · 右侧确认带出"
				_:
					details[2] = "剩%d Tick · 红棋也会行动" % int(
						state.extraction.get("remaining_ticks", 0)
					)
		4:
			current_accent = Color("#89e1b1")
			details = ["✓ 出口已开放", "✓ 撤离点已抵达", "✓ 货物已带出"]
	contract_state.text = "可选合同：%s\n捷径 / 额外奖励 · 非撤离条件" % contract_summary
	contract_state.add_theme_color_override("font_color", Color("#c3abe8"))
	contract_state.tooltip_text = (
		"远征主线\n"
		+ "1. 稳定出口在 Tick %d 开放；完成合同或追猎达到60%%可提前开放快速出口。\n" % _stable_extraction_unlock_tick()
		+ "2. 前往发光撤离点并启动撤离。\n"
		+ "3. 等待倒计时结束后确认带出。\n"
		+ "合同只提供额外奖励与更早出口，不是撤离硬条件。\n"
		+ "当前合同：%s" % contract_summary
	)
	var titles: Array[String] = ["探索至出口开放", "抵达撤离点", "坚守并确认带出"]
	for index in mission_stage_panels.size():
		var step_number := index + 1
		var status := "locked"
		if stage >= 4 or step_number < stage:
			status = "complete"
		elif step_number == stage:
			status = "current"
		var accent := (
			Color("#89e1b1")
			if status == "complete"
			else current_accent if status == "current" else Color("#73848d")
		)
		mission_stage_numbers[index].text = "%s %02d" % [
			"✓" if status == "complete" else "●" if status == "current" else "○",
			step_number,
		]
		mission_stage_titles[index].text = titles[index]
		mission_stage_details[index].text = details[index]
		mission_stage_numbers[index].add_theme_color_override("font_color", accent)
		mission_stage_titles[index].add_theme_color_override(
			"font_color", accent.lightened(0.2) if status != "locked" else accent
		)
		mission_stage_details[index].add_theme_color_override(
			"font_color", accent.lightened(0.34) if status != "locked" else accent.darkened(0.08)
		)
		mission_stage_panels[index].add_theme_stylebox_override(
			"panel", _macro_stage_style(status, accent)
		)
		mission_stage_panels[index].tooltip_text = "%d. %s\n%s" % [
			step_number,
			titles[index],
			details[index],
		]
	if _last_macro_goal_stage >= 0 and stage != _last_macro_goal_stage:
		_pulse_macro_goal_track(current_accent, stage)
	_last_macro_goal_stage = stage


func _macro_stage_style(status: String, accent: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent, 0.17 if status == "current" else 0.08 if status == "complete" else 0.035)
	style.border_color = Color(accent, 0.92 if status == "current" else 0.48 if status == "complete" else 0.25)
	style.set_border_width_all(1)
	style.border_width_left = 3 if status == "current" else 1
	style.set_corner_radius_all(2)
	return style


func _macro_goal_stage() -> int:
	var extraction_status := str(state.extraction.get("status", "inactive"))
	if extraction_status == "complete":
		return 4
	if extraction_status in ["charging", "contested", "awaiting_confirmation"]:
		return 3
	for site in state.extraction.get("sites", []):
		if str(site.get("status", "hidden")) != "hidden":
			return 2
	return 1


func _stable_extraction_unlock_tick() -> int:
	var unlock_tick := 8
	for site in state.extraction.get("sites", []):
		if str(site.get("reveal_rule", "")) == "tick":
			unlock_tick = mini(unlock_tick, maxi(1, int(site.get("reveal_tick", 8))))
	return unlock_tick


func _nearest_revealed_extraction_distance() -> int:
	var nearest := 999
	var player_coord: Array = state.player.get("coord", [])
	for site in state.extraction.get("sites", []):
		if str(site.get("status", "hidden")) == "hidden":
			continue
		nearest = mini(nearest, _map_distance(player_coord, site.get("coord", [])))
	return -1 if nearest == 999 else nearest


func _map_distance(first: Array, second: Array) -> int:
	if first.size() != 2 or second.size() != 2:
		return 999
	return maxi(
		absi(int(first[0]) - int(second[0])),
		absi(int(first[1]) - int(second[1]))
	)


func _map_target_brief(coord: Array) -> String:
	if state == null or coord.size() != 2:
		return "地图标记位置"
	var cell: Dictionary = state.board.get_cell(coord)
	var target_name := "未知节点"
	if not cell.is_empty() and bool(cell.get("revealed", false)):
		target_name = _node_name(str(cell.get("node_type", "empty")))
	var distance := _map_distance(state.player.get("coord", []), coord)
	if distance >= 999:
		return "%s（地图已标记）" % target_name
	return "%s（距你 %d 步，地图已标记）" % [target_name, distance]


func _pulse_macro_goal_track(accent: Color, stage: int) -> void:
	if _macro_goal_tween != null and _macro_goal_tween.is_valid():
		_macro_goal_tween.kill()
	for panel in mission_stage_panels:
		panel.modulate = Color.WHITE
	var target_panel: PanelContainer = mission_stage_panels[clampi(stage - 1, 0, 2)]
	target_panel.modulate = accent.lightened(0.22)
	_macro_goal_tween = create_tween()
	_macro_goal_tween.tween_property(target_panel, "modulate", Color.WHITE, 0.36).set_trans(
		Tween.TRANS_CUBIC
	).set_ease(Tween.EASE_OUT)


func _refresh_protocol_badge(protocol_name: String) -> void:
	var colors := {
		"pity": Color("#F0A83A"),
		"record": Color("#36C7D8"),
		"trending": Color("#D660E8"),
	}
	var accent: Color = colors.get(str(state.protocol_id), Color("#36C7D8"))
	protocol_badge_text.text = "◆ %s协议" % protocol_name
	protocol_badge_text.add_theme_color_override("font_color", accent.darkened(0.22))
	protocol_badge_text.add_theme_font_size_override("font_size", 13)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent, 0.08)
	style.border_color = accent.darkened(0.12)
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(1)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	protocol_badge.add_theme_stylebox_override("panel", style)


func _refresh_movement_buttons() -> void:
	var compact_names: Array[String] = ["普通移动", "直线推进", "相位跳跃", "锚点传送"]
	var first_move_guided := _is_first_move_guided()
	if first_move_guided or (
		selected_movement_id != "mx_walk"
		and not _has_movement_item(selected_movement_id)
	):
		selected_movement_id = "mx_walk"
	var available_advanced_count := 0
	for movement_id_value in MOVEMENT_IDS.slice(1):
		if _has_movement_item(str(movement_id_value)):
			available_advanced_count += 1
	if movement_title_label != null:
		if first_move_guided:
			movement_title_label.text = "首次行动 · 当前协议已自动启用"
		elif available_advanced_count == 0:
			movement_title_label.text = "移动方式 · 高级协议需道具"
		else:
			movement_title_label.text = "移动协议 · 仅显示当前可用"
	for index in movement_buttons.size():
		var movement_id := str(MOVEMENT_IDS[index])
		var pattern: Dictionary = Config.get_catalog_entry("movement", movement_id)
		var charges := _movement_item_count(movement_id)
		var available := index == 0 or charges > 0
		var passive_status := first_move_guided and index == 0
		var suffix := ""
		if bool(pattern.get("consumes_item", false)):
			suffix = " ×%d" % charges
		movement_buttons[index].visible = index == 0 or (not first_move_guided and available)
		movement_buttons[index].text = (
			"移动方式：普通移动\n1格 · 自动启用"
			if passive_status
			else "%s%s\n%s" % [
				compact_names[index],
				suffix,
				_movement_button_summary(movement_id),
			]
		)
		movement_buttons[index].tooltip_text = (
			"当前协议已自动启用\n%s" % _movement_rule_detail(movement_id)
			if passive_status
			else "%d · %s\n%s" % [
				index + 1,
				str(pattern.get("display_name", movement_id)),
				_movement_rule_detail(movement_id),
			]
		)
		movement_buttons[index].disabled = (
			passive_status
			or (
				bool(pattern.get("consumes_item", false))
				and charges <= 0
			)
		)
		movement_buttons[index].focus_mode = (
			Control.FOCUS_NONE if passive_status else Control.FOCUS_ALL
		)
		movement_buttons[index].mouse_default_cursor_shape = (
			Control.CURSOR_ARROW if passive_status else Control.CURSOR_POINTING_HAND
		)
		movement_buttons[index].button_pressed = movement_id == selected_movement_id
		var selected := movement_id == selected_movement_id
		var disabled := movement_buttons[index].disabled
		movement_buttons[index].add_theme_stylebox_override(
			"normal", _movement_button_style(selected, false, disabled)
		)
		movement_buttons[index].add_theme_stylebox_override(
			"hover", _movement_button_style(selected, true, disabled)
		)
		movement_buttons[index].add_theme_stylebox_override(
			"pressed", _movement_button_style(true, true, disabled)
		)
		movement_buttons[index].add_theme_stylebox_override(
			"focus", _movement_button_style(true, true, disabled)
		)
		movement_buttons[index].add_theme_stylebox_override(
			"disabled",
			_movement_status_style()
			if passive_status
			else _movement_button_style(false, false, true)
		)
		movement_buttons[index].add_theme_color_override(
			"font_color", Color("#f0f6f4") if not disabled else Color("#6f7c7d")
		)
		movement_buttons[index].add_theme_color_override("font_hover_color", Color.WHITE)
		movement_buttons[index].add_theme_color_override("font_pressed_color", Color.WHITE)
		movement_buttons[index].add_theme_color_override(
			"font_disabled_color",
			Color("#294a4b") if passive_status else Color("#6f7c7d")
		)
	_refresh_board_reachability()


func _movement_button_summary(movement_id: String) -> String:
	match movement_id:
		"mx_walk":
			return "邻近1格 · 噪0"
		"mx_line_dash":
			return "2–3格 · 噪+1"
		"mx_phase_jump":
			return "2–3格 · 噪+2"
		"mx_anchor_teleport":
			return "已揭示 · AP0"
	return "规则见说明"


func _movement_rule_detail(movement_id: String) -> String:
	var pattern: Dictionary = Config.get_catalog_entry("movement", movement_id)
	if pattern.is_empty():
		return "协议规则不可用"
	var target_rule := "选择合法节点"
	match str(pattern.get("target_rule", "")):
		"adjacent_8":
			target_rule = "邻近八方向1格"
		"line":
			target_rule = "八方向直线2–3格，路径须贯通"
		"radius":
			target_rule = "任意方向2–3格，目标须已揭示"
		"any_revealed":
			target_rule = "任意已揭示节点，不能落在敌人处"
	var noise := int(pattern.get("noise", 0))
	var detail := "%s · %d AP · +%d Tick · 噪声%s" % [
		target_rule,
		int(pattern.get("ap_cost", 0)),
		int(pattern.get("world_ticks", 0)),
		("+%d" % noise) if noise > 0 else "0",
	]
	if bool(pattern.get("consumes_item", false)):
		var item_id := str(MOVEMENT_ITEM_IDS.get(movement_id, ""))
		var item_name := str(Config.items.get(item_id, {}).get("name", "移动道具"))
		detail += " · 消耗%s（持有%d）" % [item_name, _movement_item_count(movement_id)]
	return detail


func _is_first_move_guided() -> bool:
	if state == null:
		return false
	var metrics: Dictionary = state.inventory.get("run_metrics", {})
	var route: Array = metrics.get("route", [])
	return int(state.world_tick) == 0 and route.size() <= 1


func _refresh_board_reachability() -> void:
	if state == null or state.board == null:
		focus_route_coords.clear()
		reachable_route_count = 0
		board_view.set_reachable_coords([])
		return
	var previews := _route_choice_previews()
	var reachable: Array = []
	for preview in previews:
		reachable.append((preview.get("coord", []) as Array).duplicate())
	reachable_route_count = reachable.size()
	focus_route_coords = _focus_route_choices(previews)
	board_view.set_reachable_coords(reachable, focus_route_coords)


func _movement_item_count(movement_id: String) -> int:
	var item_id := str(MOVEMENT_ITEM_IDS.get(movement_id, ""))
	if item_id.is_empty() or state == null:
		return 0
	var count := 0
	for carried_id in state.inventory.get("movement_items", []):
		if str(carried_id) == item_id:
			count += 1
	return count


func _has_movement_item(movement_id: String) -> bool:
	return _movement_item_count(movement_id) > 0


func _refresh_node_action() -> void:
	node_action_button.visible = false
	if state == null:
		node_action_button.disabled = true
		return
	if not state.inventory.get("pending_reward_choices", {}).is_empty():
		node_action_button.text = "选择回收奖励"
		node_action_button.disabled = false
		node_action_button.visible = true
		return
	if not state.inventory.get("pending_node_reward", {}).is_empty():
		node_action_button.text = "处理待装货物"
		node_action_button.disabled = false
		node_action_button.visible = true
		return
	var coord: Array = state.player.get("coord", [])
	var site := ExtractionSystemScript.get_site_at_coord(state, coord)
	if not site.is_empty():
		# 撤离点的唯一主操作固定在右侧档案卡，避免与底栏产生两个同级按钮。
		node_action_button.text = _extraction_primary_action_text(site)
		node_action_button.disabled = true
		node_action_button.visible = false
		return
	var cell: Dictionary = state.board.get_cell(coord)
	var node_type := str(cell.get("node_type", "empty"))
	node_action_button.text = "当前节点：%s" % _node_name(node_type)
	node_action_button.disabled = node_type not in [
		"merchant", "safe_house", "upgrade", "event", "teleport", "loot", "treasure", "boss",
	]
	if _is_record_only_node_action(node_type, cell):
		node_action_button.disabled = true
	node_action_button.visible = not node_action_button.disabled


func _extraction_primary_action_text(site: Dictionary) -> String:
	match str(site.get("status", "hidden")):
		"revealed":
			return "启动%s撤离" % _extraction_kind_name(str(site.get("kind", "stable")))
		"charging":
			return "继续撤离（剩%d Tick）" % int(state.extraction.get("remaining_ticks", 0))
		"contested":
			return "处理撤离受阻"
		"awaiting_confirmation":
			return "确认带出货物"
		"complete":
			return "撤离已完成"
		_:
			return "撤离信号尚未开放"


func _refresh_support_button() -> void:
	if state == null:
		support_button.disabled = true
		support_button.visible = false
		return
	var item_count: int = state.inventory.get("utility_items", []).size()
	var pet_id := str(state.inventory.get("active_pet_id", ""))
	var pet_name := str(Config.pets.get(pet_id, {}).get("name", "无元精"))
	support_button.text = "支援 %d · %s" % [item_count, pet_name]
	support_button.disabled = item_count <= 0 and pet_id.is_empty()
	support_button.visible = not support_button.disabled


func _open_current_node() -> void:
	if state == null or upgrade_panel.visible or _action_feedback_sequence_active:
		return
	if not state.inventory.get("pending_reward_choices", {}).is_empty():
		_show_reward_choices()
		return
	if not state.inventory.get("pending_node_reward", {}).is_empty():
		_show_cargo_resolution()
		return
	var coord: Array = state.player.get("coord", [])
	var site := ExtractionSystemScript.get_site_at_coord(state, coord)
	if not site.is_empty() and str(site.get("status", "hidden")) != "hidden":
		_show_extraction_actions(site)
		return
	var cell: Dictionary = state.board.get_cell(coord)
	var node_type := str(cell.get("node_type", "empty"))
	match node_type:
		"merchant":
			_show_shop()
		"safe_house":
			_show_safe_house_actions(cell)
		"upgrade":
			if str(cell.get("reward_state", "")) != "available":
				_show_interaction("升级节点已使用", "这处确定性升级节点已经耗尽。", [])
			else:
				var choices := NodeEconomyScript.get_upgrade_choices(state, coord, Config.cards)
				var actions: Array[Dictionary] = []
				for choice in choices:
					actions.append({
						"kind": "node",
						"action": "upgrade:%d" % int(choice.deck_index),
						"text": "升级「%s」\n确定性强化，不经过三选一" % str(choice.name),
					})
				_show_interaction("确定性升级", "选择牌组中一张尚未升级的牌。", actions)
		"event":
			if str(cell.get("reward_state", "")) != "available":
				_show_interaction("事件已处理", "这个异常节点已经稳定。", [])
			else:
				var event_id := str(cell.get("payload_id", ""))
				var event_view := NodeEconomyScript.get_event_view(event_id)
				var actions: Array[Dictionary] = []
				var event_choices: Array = event_view.get("choices", [])
				for choice_index in event_choices.size():
					var choice: Dictionary = event_choices[choice_index]
					var required_gold := 0
					for effect in choice.get("effects", []):
						if str(effect.get("type", "")) == "local_gold":
							required_gold = maxi(required_gold, -int(effect.get("value", 0)))
					var can_afford := int(state.inventory.get("local_gold", 0)) >= required_gold
					actions.append({
						"kind": "node",
						"action": str(choice.get("id", "")),
						"text": "方案 %s / %s\n%s%s" % [
							char(65 + choice_index),
							str(choice.get("label", "处理")),
							str(choice.get("description", "")),
							"\n金币不足（需%d）" % required_gold if not can_afford else "",
						],
						"disabled": not can_afford,
					})
				_show_interaction(
					str(event_view.get("name", "异常事件")),
					str(event_view.get("description", "选择处理方式。")),
					actions,
					ArtCatalog.event_texture(event_id),
					"event"
				)
				_set_interaction_header("异常事件 / 风险决策", "选择不额外推进 Tick")
				_set_interaction_journey("抵达事件", "选择方案（可稍后）", "返回路线")
				interaction_close_button.text = "返回地图 · 保留事件"
		"teleport":
			var target := NodeEconomyScript.get_teleport_target(state, coord)
			_show_interaction("传送中继", "使用节点传送会推进1个世界 Tick，但不消耗锚点信标。", [
				{
					"kind": "teleport",
					"target": target,
					"text": "传送至%s\n+1 Tick" % _map_target_brief(target),
				} if target.size() == 2 else {},
			])
		"loot":
			_show_interaction(
				_node_name(node_type),
				"补给已在抵达时完成回收。",
				[]
			)
		"treasure":
			_show_reward_choices()
		"boss":
			_show_interaction("核心节点", "零号维护者锁定此处。击败 Boss 后将开放核心撤离。", [])


func _show_safe_house_actions(cell: Dictionary) -> void:
	if state.gameplay_version == 2:
		var usable := str(cell.get("reward_state", "")) == "available"
		_show_interaction("修整", "恢复18生命，或升级一张自选卡牌；本地点只能使用一次。", [{"kind": "node", "action": "heal", "text": "恢复生命 +18", "disabled": not usable or int(state.player.hp) >= int(state.player.max_hp)}, {"kind": "deck_page", "mode": "upgrade", "offer_id": "", "page": 0, "text": "选择一张牌升级", "disabled": not usable}], null, "service")
		return
	var actions: Array[Dictionary] = []
	var service_available := str(cell.get("reward_state", "")) == "available"
	if service_available:
		var hp := int(state.player.get("hp", 0))
		var max_hp := int(state.player.get("max_hp", 72))
		var healed_hp := mini(max_hp, hp + 18)
		var action_points := int(state.player.get("action_points", 0))
		var max_action_points := int(state.player.get("max_action_points", 18))
		var recovered_ap := mini(max_action_points, action_points + 6)
		var overload_stacks := int(state.player.get("overload_stacks", 0))
		var deployment_progress := int(state.hunt.get("deployment_progress", 0))
		actions.append({
			"kind": "node",
			"action": "heal",
			"text": "01 / 修复生命\n%d → %d / %d · 不推进 Tick" % [hp, healed_hp, max_hp],
			"disabled": healed_hp <= hp,
		})
		actions.append({
			"kind": "node",
			"action": "recover_ap",
			"text": "02 / 行动充能\nAP %d → %d · 清除过载%d" % [action_points, recovered_ap, overload_stacks],
			"disabled": recovered_ap <= action_points and overload_stacks <= 0,
		})
		actions.append({
			"kind": "node",
			"action": "delay",
			"text": "03 / 部署干扰\n部署 %d → %d · 不推进 Tick" % [
				deployment_progress,
				maxi(0, deployment_progress - 3),
			],
			"disabled": deployment_progress <= 0,
		})
	for cargo in state.inventory.get("cargo_items", []):
		if str(cargo.get("catalog", "")) != "equipment":
			continue
		var equipment_id := str(cargo.get("content_id", ""))
		var equipment: Dictionary = Config.equipment.get(equipment_id, {})
		actions.append({
			"kind": "temp_equip",
			"cargo_id": str(cargo.get("cargo_id", "")),
			"text": "临时换装「%s」\n%s · 撤离成功后入库" % [
				str(equipment.get("name", equipment_id)),
				str(equipment.get("slot", "")),
			],
		})
	var detail := (
		"进入节点已支付世界 Tick；选择一项安全屋服务。"
		if service_available
		else "此处服务已使用；仍可管理本局找到的装备。"
	)
	if actions.is_empty():
		detail += "\n货物栏中没有可换装的新装备。"
	_show_interaction("安全屋", detail, actions, null, "service")
	_set_interaction_header("节点服务 / 安全屋", "三选一 · 不推进 Tick")
	_set_interaction_journey("抵达安全屋", "选择服务（三选一）", "返回路线")
	interaction_close_button.text = "返回地图 · 保留服务"


func _show_support_actions() -> void:
	if state == null:
		return
	var actions: Array[Dictionary] = []
	var counts := {}
	for raw_item_id in state.inventory.get("utility_items", []):
		var item_id := str(raw_item_id)
		counts[item_id] = int(counts.get(item_id, 0)) + 1
	for item_id in counts:
		var item: Dictionary = Config.items.get(str(item_id), {})
		actions.append({
			"kind": "map_item",
			"item_id": str(item_id),
			"text": "%s ×%d\n不推进世界 Tick" % [
				str(item.get("name", item_id)),
				int(counts[item_id]),
			],
		})
	var pet := SupportSystemScript.get_active_pet(state)
	if not pet.is_empty():
		var cooldown_until := int(state.inventory.get("pet_cooldown_until_tick", 0))
		var cooling := int(state.world_tick) < cooldown_until
		actions.append({
			"kind": "pet_active",
			"text": "%s · 地图主动\n%s" % [
				str(pet.get("name", "元精")),
				"冷却至 Tick %d" % cooldown_until if cooling else "立即使用，不推进世界 Tick",
			],
			"disabled": cooling,
		})
	_show_interaction(
		"地图支援",
		"地图道具与元精主动不会额外推进 Tick；移动类道具请通过右侧移动按钮使用。",
		actions
	)


func _show_shop() -> void:
	var coord: Array = state.player.get("coord", [])
	var shop := NodeEconomyScript.ensure_shop(state, coord, Config.cards, Config.items)
	var actions: Array[Dictionary] = []
	var current_gold := int(state.inventory.get("local_gold", 0))
	for offer in shop.get("offers", []):
		var offer_type := str(offer.get("type", ""))
		var offer_type_name: String = str({
			"card": "卡牌",
			"relic": "遗物",
			"item": "道具",
			"service": "服务",
		}.get(offer_type, "商品"))
		var price := int(offer.get("price", 0))
		var sold := bool(offer.get("sold", false))
		var affordable := current_gold >= price
		var purchase_hint := (
			"已售出"
			if sold
			else "购买后剩 %d" % (current_gold - price)
			if affordable
			else "还差 %d 金币" % (price - current_gold)
		)
		actions.append({
			"kind": "shop",
			"offer_id": str(offer.get("offer_id", "")),
			"offer_type": offer_type,
			"content_id": str(offer.get("content_id", "")),
			"text": "%s / %d 金币\n%s\n%s" % [
				offer_type_name,
				price,
				str(offer.get("name", "商品")),
				purchase_hint,
			],
			"disabled": sold or not affordable,
		})
	_show_interaction(
		"游商终端",
		"固定库存：2卡、1遗物、2道具、1服务。浏览与购买均不推进 Tick。当前金币 %d。"
		% current_gold,
		actions,
		null,
		"shop"
	)
	_set_interaction_header("物资交易 / 游商终端", "金币 %d · 不推进 Tick" % current_gold)
	_set_interaction_journey("抵达终端", "浏览购买（可连续）", "离开终端")
	interaction_close_button.text = "离开终端 · 不推进 Tick"


func _show_extraction_actions(site: Dictionary) -> void:
	var status := str(site.get("status", "hidden"))
	var kind_name := _extraction_kind_name(str(site.get("kind", "stable")))
	var current_tick := int(state.world_tick)
	var remaining := int(state.extraction.get("remaining_ticks", 0))
	var countdown_before := int(site.get("base_ticks", 2)) if status == "revealed" else remaining
	var countdown_after := maxi(0, countdown_before - 1)
	var title := "%s撤离" % kind_name
	var detail := ""
	match status:
		"revealed":
			title = "撤离 1/3 · 启动信标"
			detail = "① 启动（%s）　② 坚守 %d Tick　③ 确认带出\n本次推进 1 Tick：Tick %02d → %02d · 倒计时 %d → %d · %s\n带出估值 %d · %s\n应急抛载：追猎80且最高货物估值至少60" % [
				kind_name,
				int(site.get("base_ticks", 2)),
				current_tick,
				current_tick + 1,
				countdown_before,
				countdown_after,
				_extraction_enemy_tick_forecast(),
				CargoSystemScript.total_value(state),
				ContractSystemScript.summary(state, Config.contracts),
			]
		"charging":
			title = "撤离 2/3 · 信标坚守"
			detail = "① 启动（%s）✓　② 坚守（剩 %d Tick）　③ 确认带出\n本次推进 1 Tick：Tick %02d → %02d · 倒计时 %d → %d · %s\n带出估值 %d · 取消不会返还已消耗进度" % [
				kind_name,
				remaining,
				current_tick,
				current_tick + 1,
				countdown_before,
				countdown_after,
				_extraction_enemy_tick_forecast(),
				CargoSystemScript.total_value(state),
			]
		"contested":
			title = "撤离受阻 · %s" % kind_name
			detail = "① 启动 ✓　② 坚守受阻　③ 确认带出\n先完成撤离点接战；胜利后保留剩余 %d Tick\n固定节点不动，战斗结束后返回本撤离点" % remaining
		"awaiting_confirmation":
			title = "撤离 3/3 · 最终确认"
			detail = "① 启动 ✓　② 坚守 ✓　③ 确认带出\n倒计时已经归零；确认或暂不撤离都不推进 Tick\n带出估值 %d · %s" % [
				CargoSystemScript.total_value(state),
				ContractSystemScript.summary(state, Config.contracts),
			]
		_:
			detail = "撤离信号尚未开放。"
	var actions: Array[Dictionary] = []
	match status:
		"revealed":
			actions.append({
				"kind": "extraction",
				"action": "start",
				"site_id": str(site.id),
				"text": "启动并结算 Tick %02d → %02d\n倒计时 %d → %d · 红棋会行动%s" % [
					current_tick,
					current_tick + 1,
					countdown_before,
					countdown_after,
					" · 追猎+8" if str(site.get("kind", "")) == "fast" else "",
				],
			})
			if int(state.hunt.get("global", 0)) >= ExtractionSystemScript.EMERGENCY_HUNT_THRESHOLD:
				var emergency := ExtractionSystemScript.get_emergency_preview(
					state,
					str(site.id)
				)
				var cargo: Dictionary = emergency.get("cargo", {})
				actions.append({
					"kind": "extraction",
					"action": "emergency",
					"site_id": str(site.id),
					"text": (
						"应急抛载撤离\n丢弃「%s」（估值 %d），立即带出" % [
							str(cargo.get("name", "最高价值货物")),
							int(emergency.get("cargo_value", 0)),
						]
						if bool(emergency.get("available", false))
						else "应急抛载撤离\n%s" % str(emergency.get("reason", "当前不可用"))
					),
					"disabled": not bool(emergency.get("available", false)),
				})
		"charging", "contested":
			actions.append({
				"kind": "extraction",
				"action": "wait",
				"site_id": str(site.id),
				"text": "推进 Tick %02d → %02d\n倒计时 %d → %d · 红棋会行动" % [
					current_tick,
					current_tick + 1,
					countdown_before,
					countdown_after,
				],
			})
			actions.append({"kind": "extraction", "action": "cancel", "site_id": str(site.id), "text": "取消撤离\n不推进 Tick · 已消耗进度不返还"})
		"awaiting_confirmation":
			actions.append({"kind": "extraction", "action": "confirm", "site_id": str(site.id), "text": "确认带出货物\n不推进 Tick · 成功结束本局"})
			actions.append({"kind": "extraction", "action": "cancel", "site_id": str(site.id), "text": "暂不撤离\n不推进 Tick · 继续深入"})
	if state.gameplay_version == 2 and not state.journey.deep_entered:
		detail += "\n还可选择深入：8处地点、精英与Boss，转译总线估值180；已有货物继续承担风险。"
	_show_interaction(title, detail, actions, null, "extraction")
	_set_interaction_header(
		"撤离协议 / 三步流程",
		"本次 +0 Tick" if status == "awaiting_confirmation" else "本次 +1 Tick"
	)
	_set_interaction_journey(
		"抵达信标",
		(
			"确认带出"
			if status == "awaiting_confirmation"
			else "处理撤离受阻"
			if status == "contested"
			else "推进撤离"
		),
		"进入结算" if status == "awaiting_confirmation" else "返回路线"
	)
	interaction_close_button.text = "返回地图（不推进 Tick）"


func _extraction_enemy_tick_forecast() -> String:
	var known_due := 0
	var next_tick := int(state.world_tick) + 1
	for entity in state.board.entities:
		if state.gameplay_version == 2 and entity.get("v2_fixed",false): continue
		var coord: Array = entity.get("coord", [])
		var cell: Dictionary = state.board.get_cell(coord)
		if bool(entity.get("hidden", false)) and not bool(cell.get("revealed", false)):
			continue
		if int(entity.get("next_action_tick", next_tick + 1)) <= next_tick:
			known_due += 1
	return (
		"已知 %d 枚红棋将响应" % known_due
		if known_due > 0
		else "已知红棋暂无行动"
	)


func _play_extraction_tick_feedback(
	result: Dictionary,
	tick_before: int,
	remaining_before_action: int
) -> void:
	var countdown: Dictionary = result.get("countdown", {})
	var started: Dictionary = result.get("started", {})
	var countdown_before := (
		int(started.get("remaining_ticks", remaining_before_action))
		if not started.is_empty()
		else remaining_before_action
	)
	var countdown_after := int(countdown.get("remaining_ticks", countdown_before))
	var tick_after := int(result.get("world_tick", tick_before + 1))
	var ready := bool(countdown.get("ready", false)) or str(
		state.extraction.get("status", "")
	) == "awaiting_confirmation"
	var visible_world_moves := _visible_world_moves(result.get("ai", {}))
	var visible_deployed_ids := _visible_deployed_ids(result.get("deployment", {}))
	var has_visible_response := (
		not visible_world_moves.is_empty()
		or not visible_deployed_ids.is_empty()
	)
	_refresh_all()
	AudioManager.play_sfx("extraction_tick")
	_begin_action_feedback_sequence({
		"progress_text": "撤离计时中：正在结算本次世界 Tick。",
		"action_step": "撤离计时",
		"action_title": "信标同步 Tick %02d → %02d" % [tick_before, tick_after],
		"action_detail": "固定节点不动 · 倒计时 %d → %d · 红棋随后响应" % [
			countdown_before,
			countdown_after,
		],
		"action_accent": Color("#efbd63"),
		"response_progress_text": "撤离世界响应中：红棋正在按本次 Tick 行动。",
		"response_step": "撤离计时",
		"response_title": "撤离区红棋正在行动",
		"response_detail_prefix": "固定节点不动 · 倒计时已推进 %d → %d" % [
			countdown_before,
			countdown_after,
		],
		"response_accent": Color("#ee5b67"),
		"receipt_step": "撤离回执",
		"receipt_title": (
			"倒计时完成 · 等待最终确认"
			if ready
			else "撤离倒计时剩余 %d Tick" % countdown_after
		),
		"detail": "Tick %02d → %02d · 倒计时 %d → %d · %s" % [
			tick_before,
			tick_after,
			countdown_before,
			countdown_after,
			"下一步：确认带出货物" if ready else "下一步：继续坚守撤离点",
		],
		"action_text": "撤离 Tick 已结算：%d → %d；倒计时 %d → %d。" % [
			tick_before,
			tick_after,
			countdown_before,
			countdown_after,
		],
		"accent": Color("#efbd63"),
		"reopen_extraction": true,
	}, has_visible_response)
	board_view.play_world_response_feedback(visible_world_moves, visible_deployed_ids)
	board_view.pulse_selection(state.player.get("coord", []))


func _show_cargo_resolution() -> void:
	var pending: Dictionary = state.inventory.get("pending_node_reward", {}) if state != null else {}
	if pending.is_empty():
		return
	var reward: Dictionary = pending.get("reward", {})
	var actions: Array[Dictionary] = []
	for cargo in state.inventory.get("cargo_items", []):
		actions.append({
			"kind": "cargo_replace",
			"cargo_id": str(cargo.get("cargo_id", "")),
			"text": "替换「%s」\n估值 %d，占%d格" % [
				str(cargo.get("name", "货物")),
				int(cargo.get("value", 0)) * int(cargo.get("quantity", 1)),
				int(cargo.get("slots", 1)),
			],
		})
	actions.append({"kind": "cargo_abandon", "text": "放弃新货物\n保留当前货舱"})
	_show_interaction(
		"货物栏已满",
		"新货物「%s」估值 %d，占%d格。选择替换或放弃。" % [
			str(reward.get("name", "未知货物")),
			int(reward.get("value", 0)),
			int(reward.get("slots", 1)),
		],
		actions
	)
	_set_interaction_header("货舱整理 / 空间抉择", "选择不推进 Tick")
	_set_interaction_journey("发现货物", "替换或放弃", "继续路线")


func _show_reward_choices() -> void:
	var pending: Dictionary = state.inventory.get("pending_reward_choices", {}) if state != null else {}
	if pending.is_empty():
		return
	var actions: Array[Dictionary] = []
	for raw_choice in pending.get("choices", []):
		if raw_choice is not Dictionary:
			continue
		var choice: Dictionary = raw_choice
		var kind := str(choice.get("kind", ""))
		var kind_name: String = str({
			"card": "卡牌",
			"relic": "遗物",
			"equipment": "装备",
			"pet": "元精",
			"gold": "代币",
		}.get(kind, "奖励"))
		var kind_glyph: String = str({
			"card": "▤",
			"relic": "✦",
			"equipment": "▣",
			"pet": "◇",
			"gold": "◎",
		}.get(kind, "◆"))
		var ownership := "撤离入库" if kind in ["equipment", "pet"] else "立即生效"
		actions.append({
			"kind": "reward_choice",
			"choice_id": str(choice.get("id", "")),
			"reward_kind": kind,
			"content_id": str(choice.get("content_id", "")),
			"card_type": str(choice.get("card_type", "skill")),
			"text": "%s %s · %s\n%s\n%s%s" % [
				kind_glyph,
				str(kind_name),
				ownership,
				str(choice.get("name", "未知奖励")),
				str(choice.get("description", "")),
				(
					"\n局内金币 +%d" % int(choice.get("value", 0))
					if kind == "gold"
					else ""
				),
			],
		})
	_show_interaction(
		"回收奖励 · 三选一",
		"卡牌与遗物立即生效；装备和元精需成功撤离后入库。",
		actions,
		null,
		"reward"
	)
	_set_interaction_header("战利结算 / 强制三选一", "选择不推进 Tick")
	_set_interaction_journey("战斗完成", "选择 1 项（必选）", "自动回图")
	interaction_close_button.disabled = true
	interaction_close_button.text = "请选择一项奖励"
	if state.gameplay_version == 2:
		interaction_detail.text = "基础战利品：16金币；选一张牌，或跳过再得8金币。"
		_set_interaction_header("构筑奖励", "不消耗行动力")
		_set_interaction_journey("战斗完成", "选择或跳过", "继续探索")
		interaction_close_button.show()
		interaction_close_button.disabled = false
		interaction_close_button.text = "跳过选牌 · 共获得24金币"


func _show_interaction(
	title: String,
	detail: String,
	actions: Array,
	art_texture: Texture2D = null,
	layout_mode: String = ""
) -> void:
	PaperTheme.schedule(self)
	interaction_title.text = title
	_set_interaction_header("节点行动 / 数据海", "不额外推进 Tick")
	_set_interaction_journey("抵达节点", "选择行动", "返回路线")
	interaction_art.texture = art_texture
	interaction_art.visible = art_texture != null
	interaction_detail.text = detail
	interaction_close_button.disabled = false
	interaction_close_button.text = "返回地图 · 不推进 Tick"
	interaction_actions.clear()
	for raw_action in actions:
		if raw_action is Dictionary and not (raw_action as Dictionary).is_empty():
			interaction_actions.append((raw_action as Dictionary).duplicate(true))
	var reward_choice_layout := not interaction_actions.is_empty()
	for interaction_action in interaction_actions:
		if str(interaction_action.get("kind", "")) != "reward_choice":
			reward_choice_layout = false
			break
	var resolved_layout_mode := (
		"reward" if reward_choice_layout else layout_mode if not layout_mode.is_empty() else "default"
	)
	_configure_interaction_layout(resolved_layout_mode)
	for index in interaction_buttons.size():
		var button := interaction_buttons[index]
		if index >= interaction_actions.size():
			button.icon = null
			button.visible = false
			continue
		var action: Dictionary = interaction_actions[index]
		button.visible = true
		button.icon = _interaction_action_texture(action)
		button.add_theme_constant_override("icon_max_width", 64 if reward_choice_layout else 48)
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = str(action.get("text", "选择"))
		button.disabled = bool(action.get("disabled", false))
	_wire_interaction_focus()
	interaction_panel.visible = true
	interaction_scrim.visible = true
	if not interaction_actions.is_empty():
		for button in interaction_buttons:
			if button.visible and not button.disabled:
				button.grab_focus()
				break
	else:
		interaction_close_button.grab_focus()


func _set_interaction_header(context_text: String, timing_text: String) -> void:
	interaction_context.text = context_text
	interaction_timing.text = timing_text


func _set_interaction_journey(step_1: String, step_2: String, step_3: String) -> void:
	var labels: Array[String] = ["01 %s ✓" % step_1, "02 %s" % step_2, "03 %s" % step_3]
	var colors: Array[Color] = [Color("#66d6d1"), Color("#f0be55"), Color("#72878d")]
	for index in interaction_journey_steps.size():
		var label := interaction_journey_steps[index]
		label.text = labels[index]
		label.add_theme_color_override("font_color", colors[index])
		var style := StyleBoxFlat.new()
		style.bg_color = Color(colors[index], 0.13 if index == 1 else 0.055)
		style.border_width_bottom = 2 if index == 1 else 1
		style.border_color = Color(colors[index], 0.9 if index == 1 else 0.34)
		style.set_corner_radius_all(2)
		label.add_theme_stylebox_override("normal", style)


func _configure_interaction_layout(layout_mode: String) -> void:
	var is_reward_choice := layout_mode == "reward"
	var is_extraction := layout_mode == "extraction"
	var is_event := layout_mode == "event"
	var is_service := layout_mode == "service"
	var is_shop := layout_mode == "shop"
	var action_count := interaction_actions.size()
	var panel_size := (
		Vector2(800.0, 416.0)
		if action_count <= 2
		else Vector2(860.0, 486.0)
		if action_count <= 4
		else Vector2(920.0, 612.0)
	)
	var columns := 2
	var button_size := Vector2(350.0, 84.0) if action_count <= 2 else Vector2(380.0, 84.0)
	var detail_height := 60.0 if action_count <= 2 else 70.0
	match layout_mode:
		"extraction":
			panel_size = Vector2(780.0, 452.0)
			button_size = Vector2(350.0, 88.0)
			detail_height = 96.0
		"reward":
			panel_size = Vector2(920.0, 438.0)
			columns = 3
			button_size = Vector2(270.0, 150.0)
			detail_height = 54.0
		"event":
			panel_size = Vector2(920.0, 545.0)
			columns = 2
			button_size = Vector2(400.0, 82.0)
			detail_height = 54.0
		"service":
			panel_size = Vector2(840.0, 438.0)
			columns = 3
			button_size = Vector2(240.0, 112.0)
			detail_height = 62.0
		"shop":
			panel_size = Vector2(920.0, 525.0)
			columns = 3
			button_size = Vector2(270.0, 104.0)
			detail_height = 54.0
	interaction_panel.offset_left = -panel_size.x * 0.5
	interaction_panel.offset_right = panel_size.x * 0.5
	interaction_panel.offset_top = -panel_size.y * 0.5
	interaction_panel.offset_bottom = panel_size.y * 0.5
	interaction_actions_grid.columns = columns
	interaction_actions_grid.size_flags_vertical = (
		Control.SIZE_SHRINK_CENTER
		if is_reward_choice or is_extraction or is_event or is_service or is_shop
		else Control.SIZE_EXPAND_FILL
	)
	interaction_actions_grid.add_theme_constant_override("h_separation", 10)
	interaction_actions_grid.add_theme_constant_override("v_separation", 10)
	interaction_detail.custom_minimum_size.y = detail_height
	interaction_art.custom_minimum_size.y = 150.0 if is_event else 0.0
	for button in interaction_buttons:
		button.custom_minimum_size = button_size
		if is_reward_choice:
			button.add_theme_font_size_override("font_size", 15)
		elif is_shop or is_service:
			button.add_theme_font_size_override("font_size", 16)
		else:
			button.remove_theme_font_size_override("font_size")
	interaction_close_button.flat = is_reward_choice
	interaction_close_button.visible = not is_reward_choice
	interaction_close_button.custom_minimum_size = Vector2(
		280.0 if is_extraction else (360.0 if is_reward_choice else 240.0),
		32.0 if is_reward_choice else 44.0
	)


func _wire_interaction_focus() -> void:
	var focusable: Array[Button] = []
	interaction_close_button.focus_neighbor_left = NodePath()
	interaction_close_button.focus_neighbor_right = NodePath()
	interaction_close_button.focus_neighbor_top = NodePath()
	interaction_close_button.focus_neighbor_bottom = NodePath()
	interaction_close_button.focus_next = NodePath()
	interaction_close_button.focus_previous = NodePath()
	for button in interaction_buttons:
		button.focus_neighbor_left = NodePath()
		button.focus_neighbor_right = NodePath()
		button.focus_neighbor_top = NodePath()
		button.focus_neighbor_bottom = NodePath()
		button.focus_next = NodePath()
		button.focus_previous = NodePath()
		if button.visible and not button.disabled:
			focusable.append(button)
	if focusable.is_empty():
		return
	var column_count := maxi(1, interaction_actions_grid.columns)
	var can_close := interaction_close_button.visible and not interaction_close_button.disabled
	for index in focusable.size():
		var button := focusable[index]
		var previous := focusable[(index - 1 + focusable.size()) % focusable.size()]
		var next := focusable[(index + 1) % focusable.size()]
		button.focus_previous = previous.get_path()
		button.focus_next = next.get_path()
		var row_start := index - index % column_count
		var row_end := mini(focusable.size() - 1, row_start + column_count - 1)
		button.focus_neighbor_left = focusable[maxi(row_start, index - 1)].get_path()
		button.focus_neighbor_right = focusable[mini(row_end, index + 1)].get_path()
		button.focus_neighbor_top = focusable[maxi(0, index - column_count)].get_path()
		if index + column_count < focusable.size():
			button.focus_neighbor_bottom = focusable[index + column_count].get_path()
		elif can_close:
			button.focus_neighbor_bottom = interaction_close_button.get_path()
		else:
			button.focus_neighbor_bottom = button.get_path()
	if can_close:
		interaction_close_button.focus_previous = focusable.back().get_path()
		interaction_close_button.focus_next = focusable.front().get_path()
		interaction_close_button.focus_neighbor_top = focusable.back().get_path()


func _refresh_movement_art() -> void:
	for index in range(1, movement_buttons.size()):
		var item_id := str(MOVEMENT_ITEM_IDS.get(MOVEMENT_IDS[index], ""))
		movement_buttons[index].icon = ArtCatalog.item_texture(item_id)
		movement_buttons[index].add_theme_constant_override("icon_max_width", 16)
		movement_buttons[index].expand_icon = true
		movement_buttons[index].alignment = HORIZONTAL_ALIGNMENT_CENTER


func _interaction_action_texture(action: Dictionary) -> Texture2D:
	match str(action.get("kind", "")):
		"map_item":
			return ArtCatalog.item_texture(str(action.get("item_id", "")))
		"pet_active":
			return ArtCatalog.pet_texture(
				str(state.inventory.get("active_pet_id", "")),
				"map"
			)
		"shop":
			match str(action.get("offer_type", "")):
				"card":
					return ArtCatalog.card_texture(
						str(action.get("content_id", "")),
						"skill",
						"mimo_extraction"
					)
				"item":
					return ArtCatalog.item_texture(str(action.get("content_id", "")))
		"reward_choice":
			match str(action.get("reward_kind", "")):
				"card":
					return ArtCatalog.card_texture(
						str(action.get("content_id", "")),
						str(action.get("card_type", "skill")),
						"mimo_extraction"
					)
				"equipment":
					return ArtCatalog.equipment_texture(str(action.get("content_id", "")))
				"pet":
					return ArtCatalog.pet_texture(str(action.get("content_id", "")), "main")
	return null


func _reward_claim_receipt(claimed: Dictionary) -> Dictionary:
	var choice: Dictionary = claimed.get("choice", {})
	var result: Dictionary = claimed.get("result", {})
	var reward_name := str(choice.get("name", "回收奖励"))
	var next_step := _next_step_after_reward()
	match str(choice.get("kind", "")):
		"card":
			return {
				"title": "卡牌已入列：%s" % reward_name,
				"detail": "本局牌库 %d 张 · %s" % [
					state.inventory.get("deck", []).size(),
					next_step,
				],
			}
		"relic":
			return {
				"title": "遗物已生效：%s" % reward_name,
				"detail": "本局遗物 %d 件 · %s" % [
					state.inventory.get("relic_ids", []).size(),
					next_step,
				],
			}
		"gold":
			return {
				"title": "回收代币已到账：+%d" % int(result.get("gold", choice.get("value", 0))),
				"detail": "局内金币 %d · %s" % [
					int(state.inventory.get("local_gold", 0)),
					next_step,
				],
			}
		"equipment", "pet":
			if not state.inventory.get("pending_node_reward", {}).is_empty():
				return {
					"title": "货物待整理：%s" % reward_name,
					"detail": "货舱空间不足 · 下一步：选择替换或放弃",
				}
			return {
				"title": "回收物已封装：%s" % reward_name,
				"detail": "已进入货舱，成功撤离后入库 · %s" % next_step,
			}
	return {
		"title": "已获得：%s" % reward_name,
		"detail": next_step,
	}


func _next_step_after_reward() -> String:
	if not state.inventory.get("pending_node_reward", {}).is_empty():
		return "下一步：整理待装货物"
	if node_action_button.visible and not node_action_button.disabled:
		var coord: Array = state.player.get("coord", [])
		var cell: Dictionary = state.board.get_cell(coord)
		return "下一步：%s" % _current_node_action_text(str(cell.get("node_type", "empty")), cell)
	return "下一步：选择一个橙色发光节点继续路线"


func _select_interaction(index: int) -> void:
	if index < 0 or index >= interaction_actions.size():
		return
	var action: Dictionary = interaction_actions[index]
	var kind := str(action.get("kind", ""))
	match kind:
		"reward_choice":
			var claimed := GameState.claim_extraction_reward_choice(
				str(action.get("choice_id", ""))
			)
			if not bool(claimed.get("claimed", false)):
				action_feedback.text = "奖励领取失败：%s" % claimed.get("reason", "未知错误")
				return
			var reward_name := str(claimed.get("choice", {}).get("name", "回收奖励"))
			action_feedback.text = "已选择：%s" % reward_name
			AudioManager.play_sfx("reward")
			_close_interaction()
			_refresh_all()
			var receipt := _reward_claim_receipt(claimed)
			_show_objective_feedback(
				"战利回执",
				str(receipt.get("title", "已获得：%s" % reward_name)),
				str(receipt.get("detail", "奖励已经写入本局配置")),
				Color("#f3c761"),
				2.6
			)
			if not state.inventory.get("pending_node_reward", {}).is_empty():
				_show_cargo_resolution()
			else:
				_show_pending_upgrade()
		"deep_confirm":
			var entered := ExtractionSystemScript.enter_deep(state)
			if not entered.get("entered",false):
				action_feedback.text = entered.get("reason", "无法深入")
				return
			GameState.save_extraction_checkpoint()
			_close_interaction()
			_refresh_all()
			_select_target(action.coord)
		"deck_page":
			_show_v2_deck_choice(str(action.mode), str(action.offer_id), int(action.page))
		"remove_card":
			var removed: Dictionary = load("res://src/logic/extraction/v2_rewards.gd").remove_card(state, state.player.coord, str(action.offer_id), int(action.deck_index))
			action_feedback.text = "已删牌" if removed.get("purchased", false) else str(removed.get("reason", "删牌失败"))
			GameState.save_extraction_checkpoint()
			_refresh_all()
			_show_shop()
		"shop":
			if state.gameplay_version == 2:
				var shop: Dictionary = state.inventory.shop_inventories.get(state.board.coord_key(state.player.coord), {})
				for offer in shop.get("offers", []):
					if str(offer.offer_id) == str(action.offer_id) and str(offer.content_id) == "remove_card":
						_show_v2_deck_choice("remove", str(action.offer_id))
						return
			var tick_before := int(state.world_tick)
			var purchase := GameState.purchase_extraction_offer(str(action.get("offer_id", "")))
			action_feedback.text = (
				"购买成功：%s；商店交互未推进 Tick。"
				% purchase.get("offer", {}).get("name", "商品")
				if bool(purchase.get("purchased", false))
				else "购买失败：%s" % purchase.get("reason", "未知错误")
			)
			assert(int(state.world_tick) == tick_before, "商店浏览和购买不得推进世界Tick")
			_refresh_all()
			_show_shop()
		"node":
			var node_result := GameState.interact_extraction_node(str(action.get("action", "")))
			var node_message := (
				str(node_result.get("message", "节点已处理"))
				if bool(node_result.get("applied", false))
				else "节点交互失败：%s" % node_result.get("reason", "未知错误")
			)
			action_feedback.text = node_message
			_close_interaction()
			_refresh_all()
			if bool(node_result.get("applied", false)):
				_show_objective_feedback(
					"节点回执",
					node_message,
					"地图 Tick 未推进 · %s" % _next_step_after_reward(),
					Color("#72d8ce"),
					2.4
				)
				_show_tutorial("node_resolved")
		"extraction":
			var extraction_action_id := str(action.get("action", ""))
			var tick_before := int(state.world_tick)
			var remaining_before := int(state.extraction.get("remaining_ticks", 0))
			var extraction_result := GameState.resolve_extraction_action(
				extraction_action_id,
				str(action.get("site_id", ""))
			)
			if not bool(extraction_result.get("success", false)):
				action_feedback.text = "撤离行动失败：%s" % extraction_result.get("reason", "未知错误")
				return
			if not state.encounter.is_empty():
				return
			var countdown: Dictionary = extraction_result.get("countdown", {})
			if bool(extraction_result.get("extraction", {}).get("completed", false)):
				action_feedback.text = "撤离成功：货物与合同将进入带出结算。"
				GameState.change_screen(GameState.Screen.EXTRACTION_SUMMARY)
				return
			if extraction_action_id in ["start", "wait"] and not countdown.is_empty():
				_close_interaction()
				_play_extraction_tick_feedback(
					extraction_result,
					tick_before,
					remaining_before
				)
				return
			action_feedback.text = (
				"撤离已取消；本次未推进 Tick。"
				if extraction_action_id == "cancel"
				else "撤离状态已更新。"
			)
			_close_interaction()
			_refresh_all()
			if extraction_action_id == "cancel":
				_show_objective_feedback(
					"撤离回执",
					"撤离流程已取消",
					"Tick 未推进 · 已消耗的撤离进度不返还 · 可重新启动或继续深入",
					Color("#efbd63"),
					1.8
				)
		"cargo_replace":
			var replaced := GameState.claim_extraction_node_reward(
				"replace",
				str(action.get("cargo_id", ""))
			)
			action_feedback.text = "货物已替换。" if bool(replaced.get("claimed", false)) else "替换失败：%s" % replaced.get("reason", "")
			_close_interaction()
			_refresh_all()
		"cargo_abandon":
			GameState.claim_extraction_node_reward("abandon")
			action_feedback.text = "已放弃新货物，保留当前货舱。"
			_close_interaction()
			_refresh_all()
		"teleport":
			var teleported := GameState.use_extraction_node_teleport(action.get("target", []))
			action_feedback.text = "传送中继完成，世界推进1 Tick。" if bool(teleported.get("success", false)) else "传送失败：%s" % teleported.get("reason", "")
			_close_interaction()
			_refresh_all()
		"map_item":
			var item_result := GameState.use_extraction_map_item(str(action.get("item_id", "")))
			action_feedback.text = (
				str(item_result.get("message", "地图道具已使用。"))
				if bool(item_result.get("used", false))
				else "道具使用失败：%s" % item_result.get("reason", "未知错误")
			)
			_close_interaction()
			_refresh_all()
		"pet_active":
			var pet_result := GameState.use_extraction_pet_active()
			action_feedback.text = (
				str(pet_result.get("message", "元精主动已使用。"))
				if bool(pet_result.get("used", false))
				else "元精使用失败：%s" % pet_result.get("reason", "未知错误")
			)
			_close_interaction()
			_refresh_all()
		"temp_equip":
			var equip_result := GameState.equip_extraction_cargo_at_safe_house(
				str(action.get("cargo_id", ""))
			)
			action_feedback.text = (
				"安全屋换装完成：%s。原有仓库装备归属不变。"
				% Config.equipment.get(
					str(equip_result.get("equipment_id", "")),
					{}
				).get("name", "临时装备")
				if bool(equip_result.get("equipped", false))
				else "换装失败：%s" % equip_result.get("reason", "未知错误")
			)
			_close_interaction()
			_refresh_all()


func _close_interaction() -> void:
	interaction_panel.visible = false
	interaction_scrim.visible = false
	interaction_actions.clear()
	interaction_close_button.disabled = false
	interaction_close_button.text = "关闭"
	if not pending_tutorial_triggers.is_empty():
		var next_trigger: String = str(pending_tutorial_triggers.pop_front())
		call_deferred("_show_tutorial", next_trigger)
	else:
		board_view.grab_focus()


func _show_tutorial(trigger: String) -> void:
	if state == null:
		return
	if tutorial_panel.visible or upgrade_panel.visible or interaction_panel.visible:
		if trigger not in pending_tutorial_triggers:
			pending_tutorial_triggers.append(trigger)
		return
	var step := TutorialSystemScript.claim_step(state, trigger)
	if step.is_empty():
		return
	tutorial_title.text = "%s · 可边看边行动" % str(step.get("title", "远征提示"))
	tutorial_body.text = str(step.get("body", ""))
	var progress := TutorialSystemScript.progress(state)
	tutorial_ack_button.text = "收起提示（%d/%d）" % [
		int(progress.get("seen", 0)),
		int(progress.get("total", 0)),
	]
	_set_tutorial_sidebar_mode(true)
	tutorial_panel.visible = true
	board_view.grab_focus()
	GameState.save_extraction_checkpoint()
	call_deferred("_scroll_tutorial_into_view")


func _set_tutorial_sidebar_mode(enabled: bool) -> void:
	if dossier_panel == null:
		return
	_dossier_tutorial_mode = enabled
	var keep_image := enabled and size.y >= 800.0
	if enabled:
		for section in dossier_optional_sections:
			if is_instance_valid(section):
				section.visible = keep_image and section in dossier_tutorial_image_sections
	else:
		_apply_dossier_content_mode()
	dossier_panel.size_flags_vertical = (
		Control.SIZE_SHRINK_BEGIN if enabled else Control.SIZE_EXPAND_FILL
	)
	dossier_panel.custom_minimum_size.y = (
		480.0 if keep_image else (320.0 if enabled else dossier_normal_min_height)
	)
	if enabled and side_scroll != null:
		side_scroll.scroll_vertical = 0


func _scroll_tutorial_into_view() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if tutorial_panel.visible:
		side_scroll.scroll_vertical = 0


func _close_tutorial() -> void:
	tutorial_panel.visible = false
	_set_tutorial_sidebar_mode(false)
	side_scroll.scroll_vertical = 0
	if not pending_tutorial_triggers.is_empty():
		var next_trigger: String = str(pending_tutorial_triggers.pop_front())
		call_deferred("_show_tutorial", next_trigger)
	else:
		board_view.grab_focus()


func _skip_tutorial() -> void:
	TutorialSystemScript.dismiss(state)
	pending_tutorial_triggers.clear()
	tutorial_panel.visible = false
	_set_tutorial_sidebar_mode(false)
	side_scroll.scroll_vertical = 0
	GameState.save_extraction_checkpoint()
	board_view.grab_focus()


func _maybe_show_extraction_tutorial() -> void:
	if state == null:
		return
	for site in state.extraction.get("sites", []):
		if str(site.get("status", "hidden")) != "hidden":
			_show_tutorial("extraction_revealed")
			return


func _describe_node_result(node_result: Dictionary) -> String:
	match str(node_result.get("kind", "")):
		"loot":
			return "物资搜索：金币+%d，获得%s；%s。" % [
				int(node_result.get("gold", 0)),
				str(Config.items.get(str(node_result.get("item_id", "")), {}).get("name", "补给")),
				"模因样本入舱" if bool(node_result.get("claimed", false)) else "货舱已满，等待处理",
			]
		"treasure":
			return "秘藏已解锁：请选择卡牌、遗物或元精奖励；追猎+4。"
		"merchant":
			return "发现游商终端；浏览与购买不推进 Tick。"
		"safe_house":
			return "抵达安全屋；可选择一次恢复或部署干扰。"
		"upgrade":
			return "抵达升级节点；可确定性升级一张牌。"
		"event":
			return "发现异常事件；可选择稳定或冒险处理。"
		"teleport":
			return "发现传送中继；使用时推进1 Tick。"
		"exit_candidate":
			return "抵达撤离候选；抵达不会立即结束。"
	return "抵达%s。" % _node_name(str(node_result.get("kind", "empty")))


func _node_name(node_type: String) -> String:
	match node_type:
		"start": return "投放信标"
		"battle": return "冲突信号"
		"elite": return "高危目标"
		"loot": return "物资缓存"
		"treasure": return "失落秘藏"
		"merchant": return "灰域商人"
		"safe_house": return "安全屋"
		"upgrade": return "协议升格"
		"event": return "未知事件"
		"teleport": return "跃迁锚点"
		"exit_candidate": return "撤离锚点"
		"boss": return "污染核心"
		"core": return "核心信号"
	return "漂移信号"


func _node_category(node_type: String) -> String:
	match node_type:
		"loot": return "物资点 / 缓存"
		"treasure": return "物资点 / 秘藏"
		"battle": return "作战点 / 冲突"
		"elite": return "作战点 / 高危"
		"boss": return "污染区 / 核心"
		"merchant": return "服务点 / 商人"
		"safe_house": return "服务点 / 安全屋"
		"upgrade": return "协议点 / 升格"
		"event": return "漂移点 / 事件"
		"teleport": return "中继点 / 跃迁"
		"exit_candidate": return "撤离点 / 锚定"
		"start": return "投放点 / 信标"
	return "地点详情 / 漂移信号"


func _node_archive_description(
	node_type: String,
	is_revealed: bool,
	entity_name: String,
	valid_route: bool,
	reward_state: String = "available"
) -> String:
	if not is_revealed:
		return "信号仍被漂移噪声覆盖。接近节点后，档案类型、风险与可回收物资才会完成解析。"
	var description := ""
	match node_type:
		"start":
			description = "投放协议已完成。该信标记录本次远征的起始位置，并持续回传局内状态。"
		"loot":
			description = (
				"这处缓存已经结算，可查看本次回收记录；下一步请选择其他橙色节点。"
				if reward_state != "available"
				else "旧式缓存节点。可搜索局内金币、道具与模因样本，货舱容量不足时需要现场取舍。"
			)
		"treasure":
			description = (
				"秘藏奖励已经领取，可查看记录；下一步请选择其他橙色节点。"
				if reward_state != "available"
				else "高价值秘藏信号。完成回收后可从卡牌、遗物或元精奖励中选择一项。"
			)
		"battle", "elite":
			description = "敌方信号：%s。进入后将触发作战，移动路径与世界 Tick 会继续结算。" % entity_name
		"boss":
			description = "污染核心持续向数据海扩散高危信号。进入前应确认生命、协议牌组与撤离余量。"
		"merchant":
			description = "灰域交易终端。可浏览与购买局内补给，交易本身不会推进世界 Tick。"
		"safe_house":
			description = (
				"安全屋服务已经使用，仍可管理本局找到的装备。"
				if reward_state != "available"
				else "暂时稳定的安全节点。可选择恢复生命，或部署一次针对追猎压力的干扰。"
			)
		"upgrade":
			description = (
				"协议升格已经完成，可查看记录；下一步请选择其他橙色节点。"
				if reward_state != "available"
				else "确定性协议升格节点。抵达后可选择一张局内卡牌完成升级。"
			)
		"event":
			description = (
				"异常事件已经处理并归档，可查看结果；下一步请选择其他橙色节点。"
				if reward_state != "available"
				else "异常记录尚未归档。抵达后可在稳定处理与冒险处理之间做出选择。"
			)
		"teleport":
			description = "跨区传送中继。启动后可改变路线位置，并推进一个世界 Tick。"
		"exit_candidate":
			description = "撤离候选锚点。抵达并不立即结束远征，仍需启动并完成对应撤离流程。"
		_:
			description = "一处已确认的漂移信号。地点详情已同步，可根据当前资源决定是否接近。"
	if valid_route:
		description += " 当前移动协议可抵达。"
	return description


func _extraction_kind_name(kind: String) -> String:
	match kind:
		"fast": return "快速"
		"core": return "核心"
	return "稳定"


func _return_to_world_select() -> void:
	GameState.save_extraction_checkpoint()
	GameState.current_world_id = GameState.DEFAULT_WORLD_ID
	GameState.change_screen(GameState.Screen.WORLD_SELECT)


func _resume_pending_encounter() -> void:
	if state != null and not state.encounter.is_empty():
		GameState.begin_extraction_encounter(state.encounter)


func _configure_upgrade_panel() -> void:
	var step_colors: Array[Color] = [
		Color("#66d6d1"),
		Color("#f0be55"),
		Color("#72878d"),
	]
	for index in upgrade_journey_steps.size():
		var step := upgrade_journey_steps[index]
		var step_style := StyleBoxFlat.new()
		step_style.bg_color = Color(step_colors[index], 0.13 if index == 1 else 0.055)
		step_style.border_width_bottom = 2 if index == 1 else 1
		step_style.border_color = Color(step_colors[index], 0.9 if index == 1 else 0.34)
		step_style.set_corner_radius_all(2)
		step.add_theme_stylebox_override("normal", step_style)
	for button in upgrade_buttons:
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.add_theme_font_size_override("font_size", 1)


func _upgrade_card_style(accent: Color, state_name: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.045, 0.055, 0.98)
	style.border_color = Color(accent, 0.72)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.content_margin_left = 0
	style.content_margin_top = 0
	style.content_margin_right = 0
	style.content_margin_bottom = 0
	match state_name:
		"hover":
			style.bg_color = Color(accent.darkened(0.88), 0.99)
			style.border_color = accent.lightened(0.12)
		"pressed":
			style.bg_color = Color(accent.darkened(0.76), 1.0)
			style.border_color = Color.WHITE
		"focus":
			style.bg_color = Color(0.015, 0.045, 0.055, 1.0)
			style.border_color = Color("#f8d679")
			style.set_border_width_all(2)
			style.border_width_left = 4
			style.shadow_color = Color(accent, 0.44)
			style.shadow_size = 7
	return style


func _style_upgrade_button(button: Button, choice: Dictionary) -> void:
	var accent := (
		Color("#e5b85a")
		if str(choice.get("type", "")) == "card_upgrade"
		else Color("#64d3ce")
	)
	button.add_theme_stylebox_override("normal", _upgrade_card_style(accent, "normal"))
	button.add_theme_stylebox_override("hover", _upgrade_card_style(accent, "hover"))
	button.add_theme_stylebox_override("pressed", _upgrade_card_style(accent, "pressed"))
	button.add_theme_stylebox_override("focus", _upgrade_card_style(accent, "focus"))


func _upgrade_choice_texture(choice: Dictionary) -> Texture2D:
	if str(choice.get("type", "")) != "card_upgrade" or state == null:
		return null
	var deck: Array = state.inventory.get("deck", [])
	var deck_index := int(choice.get("deck_index", -1))
	if deck_index < 0 or deck_index >= deck.size():
		return null
	var card_id := str(deck[deck_index])
	var card_type := "skill"
	var card_resource: Variant = Config.cards.get(card_id)
	if card_resource != null:
		card_type = str(card_resource.type)
	return ArtCatalog.card_texture(card_id, card_type, "mimo_extraction")


func _wire_upgrade_focus(visible_count: int) -> void:
	for index in upgrade_buttons.size():
		var button := upgrade_buttons[index]
		button.focus_neighbor_left = NodePath()
		button.focus_neighbor_right = NodePath()
		button.focus_neighbor_top = NodePath()
		button.focus_neighbor_bottom = NodePath()
		button.focus_previous = NodePath()
		button.focus_next = NodePath()
	if visible_count <= 0:
		return
	for index in visible_count:
		var button := upgrade_buttons[index]
		var previous := upgrade_buttons[(index - 1 + visible_count) % visible_count]
		var next := upgrade_buttons[(index + 1) % visible_count]
		button.focus_neighbor_left = upgrade_buttons[maxi(0, index - 1)].get_path()
		button.focus_neighbor_right = upgrade_buttons[mini(visible_count - 1, index + 1)].get_path()
		button.focus_neighbor_top = button.get_path()
		button.focus_neighbor_bottom = button.get_path()
		button.focus_previous = previous.get_path()
		button.focus_next = next.get_path()


func _show_pending_upgrade() -> void:
	if state == null:
		upgrade_panel.visible = false
		if not interaction_panel.visible:
			interaction_scrim.visible = false
		return
	var choices: Array = state.progression.get("pending_choices", [])
	upgrade_panel.visible = not choices.is_empty()
	if choices.is_empty():
		if not interaction_panel.visible:
			interaction_scrim.visible = false
		if not interaction_panel.visible and not tutorial_panel.visible:
			board_view.grab_focus()
		return
	interaction_scrim.visible = true
	var queued_count := maxi(1, int(state.progression.get("queued_level_ups", 0)))
	upgrade_context.text = "局内成长 / 强制三选一"
	upgrade_timing.text = "剩余 %d 次 · 选择 +0 Tick" % queued_count
	upgrade_title.text = "等级 %d · 选择本次成长" % int(state.player.get("run_level", 1))
	upgrade_queue_status.text = "待处理 %d 次 · 确认后立即生效" % queued_count
	for index in upgrade_buttons.size():
		var button := upgrade_buttons[index]
		if index >= choices.size():
			button.visible = false
			continue
		button.visible = true
		var choice: Dictionary = choices[index]
		var is_card_upgrade := str(choice.get("type", "")) == "card_upgrade"
		var texture := _upgrade_choice_texture(choice)
		button.text = ""
		button.tooltip_text = "%s：%s" % [
			str(choice.get("name", "成长")),
			str(choice.get("description", "")),
		]
		upgrade_types[index].text = "▤ 卡牌强化" if is_card_upgrade else "◇ 本局成长"
		upgrade_types[index].add_theme_color_override(
			"font_color",
			Color("#e9bb5b") if is_card_upgrade else Color("#72ded7")
		)
		upgrade_arts[index].texture = texture
		upgrade_arts[index].visible = is_card_upgrade and texture != null
		upgrade_glyphs[index].visible = not upgrade_arts[index].visible
		upgrade_glyphs[index].text = str(UPGRADE_GROWTH_GLYPHS.get(
			str(choice.get("growth_id", "")),
			"▤" if is_card_upgrade else "◇"
		))
		upgrade_names[index].text = str(choice.get("name", "成长"))
		upgrade_effects[index].text = str(choice.get("description", ""))
		upgrade_states[index].text = "确认即生效 · 不推进 Tick"
		_style_upgrade_button(button, choice)
	_wire_upgrade_focus(mini(choices.size(), upgrade_buttons.size()))
	upgrade_buttons[0].grab_focus()


func _select_upgrade(index: int) -> void:
	var choices: Array = state.progression.get("pending_choices", []) if state != null else []
	if index < 0 or index >= choices.size():
		return
	var selected_choice: Dictionary = (choices[index] as Dictionary).duplicate(true)
	var result := GameState.apply_extraction_upgrade(str(selected_choice.get("id", "")))
	if not bool(result.get("applied", false)):
		action_feedback.text = "升级失败：%s" % result.get("reason", "未知错误")
		return
	var selected_name := str(selected_choice.get("name", "成长"))
	action_feedback.text = "升级完成：%s" % selected_name
	_refresh_all()
	_show_pending_upgrade()
	if not upgrade_panel.visible:
		_show_objective_feedback(
			"升级回执",
			"已获得：%s" % selected_name,
			"立即生效 · 下一步：选择橙色发光节点继续路线",
			Color("#c49ae8"),
			2.4
		)


func _unhandled_input(event: InputEvent) -> void:
	if _action_feedback_sequence_active and event.is_action_pressed("ui_accept"):
		_skip_action_feedback_sequence()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if tutorial_panel.visible:
			_close_tutorial()
			get_viewport().set_input_as_handled()
			return
		if upgrade_panel.visible:
			get_viewport().set_input_as_handled()
			return
		if interaction_panel.visible:
			if interaction_close_button.disabled:
				get_viewport().set_input_as_handled()
				return
			_close_interaction()
			get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		_return_to_world_select()
		return
	if interaction_panel.visible:
		# 模态面板拥有全部键盘输入；数字协议、地图移动与缩放不得穿透到背后。
		get_viewport().set_input_as_handled()
		return
	if upgrade_panel.visible:
		get_viewport().set_input_as_handled()
		return
	var map_pan_handled := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			match key_event.keycode:
				KEY_1: _select_movement(MOVEMENT_IDS[0])
				KEY_2: _select_movement(MOVEMENT_IDS[1])
				KEY_3: _select_movement(MOVEMENT_IDS[2])
				KEY_4: _select_movement(MOVEMENT_IDS[3])
				KEY_EQUAL, KEY_KP_ADD: board_view.zoom_in()
				KEY_MINUS, KEY_KP_SUBTRACT: board_view.zoom_out()
				KEY_0, KEY_KP_0: board_view.reset_view()
				KEY_A:
					if key_event.shift_pressed:
						board_view.pan_by(Vector2(28, 0))
						map_pan_handled = true
				KEY_D:
					if key_event.shift_pressed:
						board_view.pan_by(Vector2(-28, 0))
						map_pan_handled = true
				KEY_W:
					if key_event.shift_pressed:
						board_view.pan_by(Vector2(0, 28))
						map_pan_handled = true
				KEY_S:
					if key_event.shift_pressed:
						board_view.pan_by(Vector2(0, -28))
						map_pan_handled = true
	if map_pan_handled:
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("move_left"):
		_move_cursor(Vector2i.LEFT)
	elif event.is_action_pressed("move_right"):
		_move_cursor(Vector2i.RIGHT)
	elif event.is_action_pressed("move_up"):
		_move_cursor(Vector2i.UP)
	elif event.is_action_pressed("move_down"):
		_move_cursor(Vector2i.DOWN)
	elif event.is_action_pressed("ui_accept") and board_view.has_focus():
		if (
			dossier_known
			and dossier_coord == board_view.cursor_coord
			and bool(current_preview.get("valid", false))
		):
			_select_target(board_view.cursor_coord)
		else:
			_preview_target_from_input(board_view.cursor_coord)
	else:
		return
	get_viewport().set_input_as_handled()


func _move_cursor(direction: Vector2i) -> void:
	if _action_feedback_sequence_active:
		return
	var before: Array = board_view.cursor_coord.duplicate()
	var after: Array = board_view.move_cursor(direction)
	if after != before:
		_cancel_objective_feedback()
		AudioManager.play_sfx("map_select")
		board_view.pulse_selection(after)


func _zone_name(zone: String) -> String:
	match zone:
		"core": return "核心污染区"
		"deep": return "深层噪声带"
	return "外缘回收带"


func _behavior_name(behavior: String) -> String:
	match behavior:
		"guard": return "封锁"
		"chase": return "追击"
		"patrol": return "巡逻"
		"loot": return "抢夺"
	return "待机"


func _path_mode_name(path_mode: String) -> String:
	match path_mode:
		"jump": return "跳跃（只处理落点）"
		"teleport": return "传送（忽略路径）"
	return "经过（检查并揭示沿途）"


func _on_interaction_close_requested() -> void:
	if state != null and state.gameplay_version == 2 and not state.inventory.pending_reward_choices.is_empty():
		interaction_actions.append({"kind": "reward_choice", "choice_id": "skip"})
		_select_interaction(interaction_actions.size() - 1)
		return
	_close_interaction()

func _show_v2_deck_choice(mode: String, offer_id: String, page: int = 0) -> void:
	var entries: Array[Dictionary] = []
	var core = load("res://src/logic/extraction/core_v2.gd")
	for index in state.inventory.deck.size():
		var card: Resource = core.card(Config.cards.get(str(state.inventory.deck[index])))
		if card == null: continue
		if mode == "upgrade" and (index in state.inventory.upgraded_indices or card.upgrade_data.is_empty()): continue
		entries.append({"kind": "node" if mode == "upgrade" else "remove_card", "action": "upgrade:%d" % index, "deck_index": index, "offer_id": offer_id, "text": "%s「%s」\n%s" % ["升级" if mode == "upgrade" else "删除", str(card.name), str(card.upgrade_data.get("description", "")) if mode == "upgrade" else "确认后支付30金币"]})
	var actions: Array = entries.slice(page * 6, page * 6 + 6)
	if page > 0: actions.append({"kind": "deck_page", "mode": mode, "offer_id": offer_id, "page": page - 1, "text": "上一页"})
	if entries.size() > page * 6 + 6: actions.append({"kind": "deck_page", "mode": mode, "offer_id": offer_id, "page": page + 1, "text": "下一页"})
	_show_interaction("选择具体卡牌", "点击卡牌确认；返回不消耗服务。" if not entries.is_empty() else "没有符合条件的卡牌。", actions)

func _show_deep_choice(coord: Array) -> void:
	var preview := ExtractionSystemScript.deep_preview(state)
	if not preview.allowed:
		action_feedback.text = preview.reason
		return
	var warning: Dictionary = preview.warning
	_show_interaction("继续深入？", "再探索8处地点，挑战精英与Boss。Boss携带转译总线（估值180），击败后可直接确认撤离。\n当前生命%d，携带估值%d：不回血、不换牌、不提前入库；可沿原路返回常规出口。\n确认后追猎+20；第%d步在%s部署追踪犬。" % [state.player.hp,preview.cargo_value,warning.arrives_at_tick,str(warning.coord)], [{"kind":"deep_confirm","coord":coord.duplicate(),"text":"确认深入 · 保留当前状态"}], null, "extraction")
