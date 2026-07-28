extends Control
## 模因远征整备：选择三协议、三难度和可分享种子。

const PROTOCOLS := [
	{
		"id": "pity",
		"name": "垫池协议",
		"summary": "命运起步 · 每区首次高价值奖励可重抽一次",
		"skill": "概率校准：消耗2保底，下一次随机必定出货",
	},
	{
		"id": "record",
		"name": "录制协议",
		"summary": "脚本起步 · 每区首次移动道具不消耗",
		"skill": "执行脚本：以60%强度复演脚本槽",
	},
	{
		"id": "trending",
		"name": "嗯呢协议",
		"summary": "热榜起步 · 连猎窗口+1 Tick，击杀追猎额外+1",
		"skill": "话题引爆：消耗5热度，造成18伤害并获得6格挡",
	},
]
const DIFFICULTY_NAMES := ["标准远征", "高压搜捕", "坍缩边缘"]

@onready var protocol_buttons: Array[Button] = [
	$Center/Margin/VBox/ProtocolRow/PityButton,
	$Center/Margin/VBox/ProtocolRow/RecordButton,
	$Center/Margin/VBox/ProtocolRow/TrendingButton,
]
@onready var protocol_detail: Label = $Center/Margin/VBox/ProtocolDetail
@onready var difficulty_option: OptionButton = $Center/Margin/VBox/RunConfig/Difficulty
@onready var seed_edit: LineEdit = $Center/Margin/VBox/RunConfig/Seed
@onready var resume_button: Button = $Center/Margin/VBox/Actions/ResumeButton
@onready var start_button: Button = $Center/Margin/VBox/Actions/StartButton
@onready var back_button: Button = $Center/Margin/VBox/Actions/BackButton

var selected_protocol_id := "pity"


func _ready() -> void:
	for index in protocol_buttons.size():
		protocol_buttons[index].pressed.connect(_select_protocol.bind(str(PROTOCOLS[index].id)))
	for difficulty_name in DIFFICULTY_NAMES:
		difficulty_option.add_item(difficulty_name)
	seed_edit.text = str(int(Time.get_unix_time_from_system()))
	resume_button.visible = GameState.has_extraction_run_save()
	resume_button.pressed.connect(_resume_run)
	start_button.pressed.connect(_start_run)
	back_button.pressed.connect(func(): GameState.change_screen(GameState.Screen.WORLD_SELECT))
	_select_protocol("pity")


func _select_protocol(protocol_id: String) -> void:
	selected_protocol_id = protocol_id if protocol_id in ["pity", "record", "trending"] else "pity"
	for index in protocol_buttons.size():
		protocol_buttons[index].button_pressed = str(PROTOCOLS[index].id) == selected_protocol_id
	var info: Dictionary = PROTOCOLS[["pity", "record", "trending"].find(selected_protocol_id)]
	protocol_detail.text = "%s\n%s\n战斗主动：%s" % [
		str(info.name),
		str(info.summary),
		str(info.skill),
	]
	protocol_buttons[["pity", "record", "trending"].find(selected_protocol_id)].grab_focus()


func _start_run() -> void:
	var seed := int(seed_edit.text) if seed_edit.text.is_valid_int() else 0
	GameState.start_extraction_run(
		seed,
		clampi(difficulty_option.selected, 0, 2),
		selected_protocol_id
	)
	GameState.change_screen(GameState.Screen.EXTRACTION_MAP)


func _resume_run() -> void:
	if GameState.resume_extraction_run():
		GameState.change_screen(GameState.Screen.EXTRACTION_MAP)
