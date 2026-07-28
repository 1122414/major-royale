extends Control
## 模因远征开发入口。阶段 0 只验证独立路由，不承载正式一局状态。

@onready var back_button: Button = $Center/Panel/Margin/VBox/BackButton
@onready var state_label: Label = $Center/Panel/Margin/VBox/State
@onready var description_label: Label = $Center/Panel/Margin/VBox/Description


func _ready() -> void:
	if GameState.extraction_run_state == null:
		GameState.start_extraction_run()
	var state: Variant = GameState.extraction_run_state
	state_label.text = "独立一局状态已建立 · 种子 %d" % state.seed
	description_label.text = (
		"存档：meme_extraction_run.json（与旧模式隔离）\n"
		+ "状态版本：%d　协议：%s　世界 Tick：%d"
	) % [state.schema_version, state.protocol_id, state.world_tick]
	back_button.pressed.connect(_return_to_world_select)
	back_button.grab_focus()


func _return_to_world_select() -> void:
	GameState.current_world_id = GameState.DEFAULT_WORLD_ID
	GameState.change_screen(GameState.Screen.WORLD_SELECT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_world_select()
