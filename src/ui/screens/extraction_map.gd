extends Control
## 模因远征开发入口。阶段 0 只验证独立路由，不承载正式一局状态。

@onready var back_button: Button = $Center/Panel/Margin/VBox/BackButton


func _ready() -> void:
	back_button.pressed.connect(_return_to_world_select)
	back_button.grab_focus()


func _return_to_world_select() -> void:
	GameState.current_world_id = GameState.DEFAULT_WORLD_ID
	GameState.change_screen(GameState.Screen.WORLD_SELECT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_world_select()
