extends Control
## 模因远征棋盘灰盒。所有行动先经 WorldTurnResolver 修改数据，再刷新表现。

const MovementResolverScript := preload("res://src/logic/extraction/movement_resolver.gd")
const WorldTurnResolverScript := preload("res://src/logic/extraction/world_turn_resolver.gd")
const PressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const ProtocolMapRulesScript := preload("res://src/logic/extraction/protocol_map_rules.gd")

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

@onready var back_button: Button = $Margin/VBox/Header/BackButton
@onready var state_label: Label = $Margin/VBox/Header/RunState
@onready var board_view: Control = $Margin/VBox/Content/BoardPanel/BoardView
@onready var template_label: Label = $Margin/VBox/Content/SidePanel/SideMargin/SideVBox/Template
@onready var pressure_state: Label = $Margin/VBox/Content/SidePanel/SideMargin/SideVBox/PressureState
@onready var target_info: Label = $Margin/VBox/Content/SidePanel/SideMargin/SideVBox/TargetInfo
@onready var cost_preview: Label = $Margin/VBox/Content/SidePanel/SideMargin/SideVBox/CostPreview
@onready var action_feedback: Label = $Margin/VBox/Content/SidePanel/SideMargin/SideVBox/ActionFeedback
@onready var movement_buttons: Array[Button] = [
	$Margin/VBox/Content/SidePanel/SideMargin/SideVBox/WalkButton,
	$Margin/VBox/Content/SidePanel/SideMargin/SideVBox/DashButton,
	$Margin/VBox/Content/SidePanel/SideMargin/SideVBox/JumpButton,
	$Margin/VBox/Content/SidePanel/SideMargin/SideVBox/TeleportButton,
]
@onready var upgrade_panel: PanelContainer = $UpgradePanel
@onready var upgrade_title: Label = $UpgradePanel/Margin/VBox/Title
@onready var upgrade_buttons: Array[Button] = [
	$UpgradePanel/Margin/VBox/Choices/Choice1,
	$UpgradePanel/Margin/VBox/Choices/Choice2,
	$UpgradePanel/Margin/VBox/Choices/Choice3,
]

var state: Variant = null
var selected_movement_id := "mx_walk"
var current_preview: Dictionary = {}


func _ready() -> void:
	if GameState.extraction_run_state == null:
		GameState.start_extraction_run()
	state = GameState.extraction_run_state
	var generation := GameState.ensure_extraction_board()
	if not bool(generation.get("valid", false)):
		action_feedback.text = "地图生成失败：%s" % generation.get("reason", "未知错误")
	back_button.pressed.connect(_return_to_world_select)
	board_view.target_hovered.connect(_preview_target)
	board_view.target_selected.connect(_select_target)
	for index in movement_buttons.size():
		movement_buttons[index].pressed.connect(_select_movement.bind(MOVEMENT_IDS[index]))
	for index in upgrade_buttons.size():
		upgrade_buttons[index].pressed.connect(_select_upgrade.bind(index))
	_refresh_all()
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
	_show_pending_upgrade()
	board_view.grab_focus()
	_preview_target(board_view.cursor_coord)


func _select_movement(movement_id: String) -> void:
	if not Config.movement_patterns.has(movement_id):
		return
	selected_movement_id = movement_id
	_refresh_movement_buttons()
	_preview_target(board_view.cursor_coord)
	board_view.grab_focus()


func _preview_target(coord: Array) -> void:
	if coord.is_empty() or state == null:
		current_preview = {}
		board_view.set_preview({})
		target_info.text = "选择一个节点预览路线。"
		cost_preview.text = "AP — · Tick — · 噪声 —"
		return
	var pattern := Config.get_catalog_entry("movement", selected_movement_id)
	current_preview = MovementResolverScript.preview(
		state.board,
		state.player.get("coord", []),
		coord,
		pattern
	)
	board_view.set_cursor_coord(coord)
	board_view.set_preview(current_preview)
	var pressure_preview := PressureSystemScript.preview_action_cost(
		state,
		int(current_preview.get("ap_cost", 0))
	)
	var cell: Dictionary = state.board.get_cell(coord)
	var reveal_text := "已揭示" if bool(cell.get("revealed", false)) else "迷雾"
	var entity: Dictionary = state.board.get_entity_at(coord)
	var entity_text := ""
	if not entity.is_empty() and (not bool(entity.get("hidden", false)) or bool(cell.get("revealed", false))):
		var enemy: Resource = Config.enemies.get(str(entity.get("enemy_id", ""))) as Resource
		entity_text = " · 敌人：%s [%s]" % [
			str(enemy.name) if enemy != null else str(entity.get("enemy_id", "")),
			str(entity.get("state", "idle")),
		]
	target_info.text = "坐标 %d,%d · %s · %s%s\n%s" % [
		int(coord[0]),
		int(coord[1]),
		_zone_name(str(cell.get("zone", "outer"))),
		reveal_text,
		entity_text,
		str(current_preview.get("reason", "可执行")) if not bool(current_preview.get("valid", false)) else "路线合法",
	]
	cost_preview.text = "AP %d · Tick +%d · 噪声 %d · 风险 %s\n路径：%s%s" % [
		int(current_preview.get("ap_cost", 0)),
		int(current_preview.get("world_ticks", 0)),
		int(current_preview.get("noise", 0)),
		str(current_preview.get("risk", "未知")),
		_path_mode_name(str(current_preview.get("path_mode", "trace"))),
		(
			"\n过载预览：生命-%d，追猎+%d"
			% [int(pressure_preview.damage), int(pressure_preview.hunt_gain)]
			if bool(pressure_preview.overload)
			else ""
		),
	]


func _select_target(coord: Array) -> void:
	if state == null or coord.is_empty():
		return
	if upgrade_panel.visible:
		action_feedback.text = "请先完成本次局内升级。"
		return
	_preview_target(coord)
	if not bool(current_preview.get("valid", false)):
		action_feedback.text = "无法行动：%s" % current_preview.get("reason", "目标无效")
		return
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
		return
	GameState.save_extraction_checkpoint()
	var encounter: Dictionary = result.get("encounter", {})
	if not encounter.is_empty():
		action_feedback.text = "接战：%s；地图已结算且不会因战斗再推进 Tick。" % encounter.get("contact_type", "active_engage")
		GameState.begin_extraction_encounter(encounter)
		return
	var ai_result: Dictionary = result.get("ai", {})
	var deployment_result: Dictionary = result.get("deployment", {})
	var moved_count := (ai_result.get("moved", []) as Array).size()
	var deployed_count := (deployment_result.get("deployed", []) as Array).size()
	action_feedback.text = "%s完成：移动到 %d,%d；世界只推进 %d Tick。" % [
		str(current_preview.get("movement_name", "移动")),
		int(result.destination[0]),
		int(result.destination[1]),
		int(result.get("tick_advanced", 0)),
	]
	if moved_count > 0 or deployed_count > 0:
		action_feedback.text += "\n敌人行动 %d；新部署 %d。" % [moved_count, deployed_count]
	var pressure_result: Dictionary = result.get("pressure", {})
	if bool(pressure_result.get("overload", false)):
		action_feedback.text += "\n过载%d层：生命-%d，追猎+%d。" % [
			int(pressure_result.get("next_stack", 0)),
			int(pressure_result.get("damage", 0)),
			int(pressure_result.get("hunt_gain", 0)),
		]
	if not str(result.get("item_rule_reason", "")).is_empty():
		action_feedback.text += "\n%s。" % str(result.item_rule_reason)
	var combo_decay: Dictionary = result.get("combo_decay", {})
	if bool(combo_decay.get("decayed", false)):
		action_feedback.text += "\n连猎衰减：%d → %d。" % [
			int(combo_decay.get("before", 0)),
			int(combo_decay.get("after", 0)),
		]
	var warnings: Array = state.hunt.get("deployment_warnings", [])
	if not warnings.is_empty():
		action_feedback.text += "\n部署预告：%s方向，Tick %d抵达。" % [
			str(warnings[0].get("direction", "未知")),
			int(warnings[0].get("arrives_at_tick", state.world_tick + 1)),
		]
	if selected_movement_id != "mx_walk" and not _has_movement_item(selected_movement_id):
		selected_movement_id = "mx_walk"
	_refresh_all()
	_show_pending_upgrade()
	board_view.modulate = Color("#bdefff")
	var tween := create_tween()
	tween.tween_property(board_view, "modulate", Color.WHITE, 0.16)


func _refresh_all() -> void:
	if state == null:
		return
	board_view.set_snapshot(state.board, state.player.get("coord", []), state.world_tick)
	var template: Dictionary = Config.get_catalog_entry("maps", state.board.template_id)
	template_label.text = "%s · 11×11 / %d 活跃格" % [
		str(template.get("name", state.board.template_id)),
		state.board.cells.size(),
	]
	var phase := PressureSystemScript.get_hunt_phase(int(state.hunt.get("global", 0)))
	var protocol_name := ProtocolMapRulesScript.get_protocol_name(state.protocol_id)
	var combo_expire := int(state.hunt.get("combo_expire_tick", -1))
	state_label.text = "Tick %d　生命 %d/%d　等级 %d　敌人 %d　种子 %d" % [
		state.world_tick,
		int(state.player.get("hp", 0)),
		int(state.player.get("max_hp", 72)),
		int(state.player.get("run_level", 1)),
		state.board.entities.size(),
		state.seed,
	]
	pressure_state.text = (
		"%s协议　XP %d/%d\n"
		+ "AP %d/%d　过载 %d（下次-%d生命）\n"
		+ "全局追猎 %d/100 · %s\n"
		+ "连猎 %d/5 · %s"
	) % [
		protocol_name,
		int(state.player.get("run_xp", 0)),
		int(state.player.get("next_xp", 30)),
		int(state.player.get("action_points", 0)),
		int(state.player.get("max_action_points", 18)),
		int(state.player.get("overload_stacks", 0)),
		int(state.player.get("overload_stacks", 0)) + 3,
		int(state.hunt.get("global", 0)),
		str(phase.get("name", "潜伏")),
		int(state.hunt.get("combo", 0)),
		(
			"Tick %d前续杀" % combo_expire
			if int(state.hunt.get("combo", 0)) > 0
			else "未激活"
		),
	]
	_refresh_movement_buttons()
	_preview_target(board_view.cursor_coord)


func _refresh_movement_buttons() -> void:
	for index in movement_buttons.size():
		var movement_id := str(MOVEMENT_IDS[index])
		var pattern: Dictionary = Config.get_catalog_entry("movement", movement_id)
		var charges := _movement_item_count(movement_id)
		var suffix := ""
		if bool(pattern.get("consumes_item", false)):
			suffix = " ×%d" % charges
		movement_buttons[index].text = "%d  %s%s" % [
			index + 1,
			str(pattern.get("display_name", movement_id)),
			suffix,
		]
		movement_buttons[index].disabled = (
			bool(pattern.get("consumes_item", false))
			and charges <= 0
		)
		movement_buttons[index].button_pressed = movement_id == selected_movement_id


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


func _return_to_world_select() -> void:
	GameState.save_extraction_checkpoint()
	GameState.current_world_id = GameState.DEFAULT_WORLD_ID
	GameState.change_screen(GameState.Screen.WORLD_SELECT)


func _resume_pending_encounter() -> void:
	if state != null and not state.encounter.is_empty():
		GameState.begin_extraction_encounter(state.encounter)


func _show_pending_upgrade() -> void:
	if state == null:
		upgrade_panel.visible = false
		return
	var choices: Array = state.progression.get("pending_choices", [])
	upgrade_panel.visible = not choices.is_empty()
	if choices.is_empty():
		return
	upgrade_title.text = "局内升级 · 等级 %d（三选一）" % int(state.player.get("run_level", 1))
	for index in upgrade_buttons.size():
		var button := upgrade_buttons[index]
		if index >= choices.size():
			button.visible = false
			continue
		button.visible = true
		var choice: Dictionary = choices[index]
		button.text = "%s\n%s" % [
			str(choice.get("name", "成长")),
			str(choice.get("description", "")),
		]
	upgrade_buttons[0].grab_focus()


func _select_upgrade(index: int) -> void:
	var choices: Array = state.progression.get("pending_choices", []) if state != null else []
	if index < 0 or index >= choices.size():
		return
	var result := GameState.apply_extraction_upgrade(str(choices[index].get("id", "")))
	if not bool(result.get("applied", false)):
		action_feedback.text = "升级失败：%s" % result.get("reason", "未知错误")
		return
	action_feedback.text = "升级完成：%s" % choices[index].get("name", "成长")
	_refresh_all()
	_show_pending_upgrade()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if upgrade_panel.visible:
			return
		get_viewport().set_input_as_handled()
		_return_to_world_select()
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			match key_event.keycode:
				KEY_1: _select_movement(MOVEMENT_IDS[0])
				KEY_2: _select_movement(MOVEMENT_IDS[1])
				KEY_3: _select_movement(MOVEMENT_IDS[2])
				KEY_4: _select_movement(MOVEMENT_IDS[3])
	if event.is_action_pressed("move_left"):
		_move_cursor(Vector2i.LEFT)
	elif event.is_action_pressed("move_right"):
		_move_cursor(Vector2i.RIGHT)
	elif event.is_action_pressed("move_up"):
		_move_cursor(Vector2i.UP)
	elif event.is_action_pressed("move_down"):
		_move_cursor(Vector2i.DOWN)
	elif event.is_action_pressed("ui_accept") and board_view.has_focus():
		_select_target(board_view.cursor_coord)
	else:
		return
	get_viewport().set_input_as_handled()


func _move_cursor(direction: Vector2i) -> void:
	var coord: Array = board_view.move_cursor(direction)
	_preview_target(coord)


func _zone_name(zone: String) -> String:
	match zone:
		"core": return "核心"
		"deep": return "深层"
	return "外缘"


func _path_mode_name(path_mode: String) -> String:
	match path_mode:
		"jump": return "跳跃（只处理落点）"
		"teleport": return "传送（忽略路径）"
	return "经过（检查并揭示沿途）"
