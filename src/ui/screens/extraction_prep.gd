extends Control
## 模因远征整备：选择三协议、三难度和可分享种子。

const PROTOCOLS := [
	{
		"id": "pity",
		"name": "概率校准",
		"role": "稳健 · 首次推荐",
		"summary": "每个区域首次遇到高价值奖励时，可以免费重抽一次。",
		"skill": "主动：消耗 2 点保底，让下一次随机结果必定成功。",
	},
	{
		"id": "record",
		"name": "脚本复演",
		"role": "连携 · 规划牌序",
		"summary": "每个区域首次使用移动道具时不消耗该道具。",
		"skill": "主动：以 60% 强度再次执行当前脚本槽。",
	},
	{
		"id": "trending",
		"name": "话题热榜",
		"role": "爆发 · 连续战斗",
		"summary": "连续狩猎窗口延长 1 Tick，但击杀会额外提高 1 点追猎。",
		"skill": "主动：消耗 5 点热度，造成 18 伤害并获得 6 护盾。",
	},
]
const DIFFICULTY_NAMES := [
	"标准远征 · 推荐首次",
	"高压搜捕 · 追猎更快",
	"坍缩边缘 · 敌人更强",
]
const CONTRACT_OBJECTIVES := {
	"collect_samples": "带出 %d 份样本",
	"defeat_elite": "击败 %d 名精英",
	"reveal_percent": "揭示 %d%% 棋盘",
	"open_treasure": "开启 %d 个宝藏",
	"resolve_core_event": "解决 %d 次核心异常",
	"defeat_boss": "击败 %d 名首领",
}

@onready var protocol_buttons: Array[Button] = [
	$Center/Margin/VBox/ProtocolRow/PityButton,
	$Center/Margin/VBox/ProtocolRow/RecordButton,
	$Center/Margin/VBox/ProtocolRow/TrendingButton,
]
@onready var protocol_detail: Label = $Center/Margin/VBox/ProtocolDetail
@onready var difficulty_option: OptionButton = $Center/Margin/VBox/RunConfig/Difficulty
@onready var seed_edit: LineEdit = $Center/Margin/VBox/RunConfig/Seed
@onready var tester_edit: LineEdit = $Center/Margin/VBox/RunConfig/Tester
@onready var advanced_button: Button = $Center/Margin/VBox/RunConfig/AdvancedButton
@onready var contract_art: TextureRect = $Center/Margin/VBox/ContractConfig/ContractArt
@onready var contract_option: OptionButton = $Center/Margin/VBox/ContractConfig/Contract
@onready var profile_summary: Label = $Center/Margin/VBox/ProfileSummary
@onready var resume_button: Button = $Center/Margin/VBox/Actions/ResumeButton
@onready var start_button: Button = $Center/Margin/VBox/Actions/StartButton
@onready var back_button: Button = $Center/Margin/VBox/Actions/BackButton
@onready var armory_button: Button = $Center/Margin/VBox/Actions/ArmoryButton

var selected_protocol_id := "pity"
var contract_ids: Array[String] = []


func _ready() -> void:
	for index in protocol_buttons.size():
		protocol_buttons[index].pressed.connect(_select_protocol.bind(str(PROTOCOLS[index].id)))
		protocol_buttons[index].text = "%s\n%s" % [
			PROTOCOLS[index].role,
			PROTOCOLS[index].name,
		]
		protocol_buttons[index].tooltip_text = "%s\n%s" % [
			PROTOCOLS[index].summary,
			PROTOCOLS[index].skill,
		]
	for difficulty_name in DIFFICULTY_NAMES:
		difficulty_option.add_item(difficulty_name)
	for raw_contract_id in Config.contracts.keys():
		contract_ids.append(str(raw_contract_id))
	contract_ids.sort()
	for contract_id in contract_ids:
		var contract: Dictionary = Config.contracts.get(contract_id, {})
		var objective_template := str(
			CONTRACT_OBJECTIVES.get(str(contract.get("type", "")), "完成 %d 项目标")
		)
		contract_option.add_item("%s · %s" % [
			str(contract.get("name", contract_id)),
			objective_template % int(contract.get("target", 0)),
		])
		if contract_id == "mx_contract_samples":
			contract_option.select(contract_ids.find(contract_id))
	contract_option.item_selected.connect(_refresh_contract_art)
	_refresh_contract_art(contract_option.selected)
	seed_edit.text = str(int(Time.get_unix_time_from_system()))
	profile_summary.text = "账号 Lv.%d　经验 %d　信用 %d　样本 %d" % [
		MetaProgression.get_extraction_account_level(),
		MetaProgression.get_extraction_account_xp(),
		MetaProgression.get_extraction_recovery_credits(),
		MetaProgression.get_extraction_meme_samples(),
	]
	profile_summary.tooltip_text = "账号等级 · XP · 回收信用 · 模因样本"
	difficulty_option.tooltip_text = "远征难度会改变追猎速度和敌方伤害。"
	seed_edit.tooltip_text = "相同世界种子会生成相同棋盘。"
	tester_edit.tooltip_text = "可选的外测记录编号。"
	advanced_button.toggled.connect(_toggle_advanced_config)
	_toggle_advanced_config(false)
	contract_option.tooltip_text = "合同提供额外撤离目标与局外奖励。"
	resume_button.visible = GameState.has_extraction_run_save()
	resume_button.pressed.connect(_resume_run)
	start_button.pressed.connect(_start_run)
	armory_button.pressed.connect(
		func(): GameState.change_screen(GameState.Screen.EXTRACTION_ARMORY)
	)
	back_button.pressed.connect(func(): GameState.change_screen(GameState.Screen.WORLD_SELECT))
	_select_protocol("pity")
	_configure_focus_navigation()
	start_button.tooltip_text = "使用当前玩法、难度与合同创建一局新远征。"


func _select_protocol(protocol_id: String) -> void:
	selected_protocol_id = protocol_id if protocol_id in ["pity", "record", "trending"] else "pity"
	for index in protocol_buttons.size():
		protocol_buttons[index].button_pressed = str(PROTOCOLS[index].id) == selected_protocol_id
	var info: Dictionary = PROTOCOLS[["pity", "record", "trending"].find(selected_protocol_id)]
	protocol_detail.text = "%s\n%s\n%s" % [
		str(info.role),
		str(info.summary),
		str(info.skill),
	]
	protocol_detail.tooltip_text = "%s\n%s\n战斗主动：%s" % [str(info.name), str(info.summary), str(info.skill)]
	protocol_buttons[["pity", "record", "trending"].find(selected_protocol_id)].grab_focus()


func _configure_focus_navigation() -> void:
	## 键盘与手柄按画面阅读顺序移动：玩法 → 配置 → 合同 → 开始。
	for index in protocol_buttons.size():
		var button := protocol_buttons[index]
		button.focus_neighbor_left = protocol_buttons[maxi(0, index - 1)].get_path()
		button.focus_neighbor_right = protocol_buttons[mini(protocol_buttons.size() - 1, index + 1)].get_path()
		button.focus_neighbor_bottom = difficulty_option.get_path()
	difficulty_option.focus_neighbor_top = protocol_buttons[0].get_path()
	difficulty_option.focus_neighbor_right = advanced_button.get_path()
	difficulty_option.focus_neighbor_bottom = contract_option.get_path()
	advanced_button.focus_neighbor_left = difficulty_option.get_path()
	advanced_button.focus_neighbor_top = protocol_buttons[2].get_path()
	advanced_button.focus_neighbor_bottom = contract_option.get_path()
	contract_option.focus_neighbor_top = difficulty_option.get_path()
	contract_option.focus_neighbor_bottom = start_button.get_path()

	var action_buttons: Array[Button] = [back_button, armory_button]
	if resume_button.visible:
		action_buttons.append(resume_button)
	action_buttons.append(start_button)
	for index in action_buttons.size():
		var button := action_buttons[index]
		button.focus_neighbor_left = action_buttons[maxi(0, index - 1)].get_path()
		button.focus_neighbor_right = action_buttons[mini(action_buttons.size() - 1, index + 1)].get_path()
		button.focus_neighbor_top = contract_option.get_path()


func _toggle_advanced_config(enabled: bool) -> void:
	$Center/Margin/VBox/RunConfig/SeedLabel.visible = enabled
	seed_edit.visible = enabled
	$Center/Margin/VBox/RunConfig/TesterLabel.visible = enabled
	tester_edit.visible = enabled
	advanced_button.text = "收起高级设置" if enabled else "高级设置"


func _refresh_contract_art(index: int) -> void:
	if index < 0 or index >= contract_ids.size():
		contract_art.texture = null
		return
	contract_art.texture = ArtCatalog.contract_texture(contract_ids[index])


func _start_run() -> void:
	var seed := int(seed_edit.text) if seed_edit.text.is_valid_int() else 0
	GameState.start_extraction_run(
		seed,
		clampi(difficulty_option.selected, 0, 2),
		selected_protocol_id,
		(
			contract_ids[contract_option.selected]
			if contract_option.selected >= 0 and contract_option.selected < contract_ids.size()
			else "mx_contract_samples"
		),
		tester_edit.text
	)
	GameState.change_screen(GameState.Screen.EXTRACTION_MAP)


func _resume_run() -> void:
	if GameState.resume_extraction_run():
		GameState.change_screen(GameState.Screen.EXTRACTION_MAP)
