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
const PROTOCOL_COLORS := [
	Color("#e8bd5f"),
	Color("#58d9df"),
	Color("#d476e7"),
]
const PREP_REFERENCE_SIZE := Vector2(1100.0, 630.0)
const PREP_VIEWPORT_MARGIN := Vector2(32.0, 32.0)

@onready var prep_panel: PanelContainer = $Center
@onready var protocol_buttons: Array[Button] = [
	$Center/Margin/VBox/ProtocolRow/PityButton,
	$Center/Margin/VBox/ProtocolRow/RecordButton,
	$Center/Margin/VBox/ProtocolRow/TrendingButton,
]
@onready var protocol_arts: Array[TextureRect] = [
	$Center/Margin/VBox/ProtocolRow/PityButton/Art,
	$Center/Margin/VBox/ProtocolRow/RecordButton/Art,
	$Center/Margin/VBox/ProtocolRow/TrendingButton/Art,
]
@onready var protocol_kickers: Array[Label] = [
	$Center/Margin/VBox/ProtocolRow/PityButton/Kicker,
	$Center/Margin/VBox/ProtocolRow/RecordButton/Kicker,
	$Center/Margin/VBox/ProtocolRow/TrendingButton/Kicker,
]
@onready var protocol_names: Array[Label] = [
	$Center/Margin/VBox/ProtocolRow/PityButton/Name,
	$Center/Margin/VBox/ProtocolRow/RecordButton/Name,
	$Center/Margin/VBox/ProtocolRow/TrendingButton/Name,
]
@onready var protocol_states: Array[Label] = [
	$Center/Margin/VBox/ProtocolRow/PityButton/State,
	$Center/Margin/VBox/ProtocolRow/RecordButton/State,
	$Center/Margin/VBox/ProtocolRow/TrendingButton/State,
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

var selected_protocol_id := "record"
var gameplay_version := 2
var use_sky_city := true
var dungeon_option: OptionButton
var contract_ids: Array[String] = []


func _ready() -> void:
	PaperTheme.schedule(self)
	resized.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	for index in protocol_buttons.size():
		protocol_buttons[index].pressed.connect(_select_protocol.bind(str(PROTOCOLS[index].id)))
		protocol_buttons[index].text = ""
		protocol_kickers[index].text = str(PROTOCOLS[index].role)
		protocol_names[index].text = str(PROTOCOLS[index].name)
		protocol_arts[index].texture = ArtCatalog.mimo_protocol_texture(str(PROTOCOLS[index].id))
		protocol_buttons[index].tooltip_text = "%s\n%s" % [
			PROTOCOLS[index].summary,
			PROTOCOLS[index].skill,
		]
		_configure_protocol_card(index)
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
	if gameplay_version == 2:
		$Center/Margin/VBox/Subtitle.text = "第 1 步选择卡牌组合，找到物资，再决定撤离还是深入。"
		$Center/Margin/VBox/ConfigStep.text = "开始前 · 确认难度"
		protocol_buttons[0].hide()
		protocol_names[1].text = "复制"
		protocol_names[2].text = "蓄势"
		protocol_kickers[1].text = "记录两张牌，按顺序复演"
		protocol_kickers[2].text = "积攒力量，再一次释放"
		protocol_buttons[1].tooltip_text = "录制 → 攻击或防御 → 复演；存档可保留脚本"
		protocol_buttons[2].tooltip_text = "启动或转发攒蓄势 → 释放造成伤害"
	_select_protocol("record" if gameplay_version == 2 else "pity")
	dungeon_option = difficulty_option
	dungeon_option.clear()
	dungeon_option.add_item("流云遗城 · 四层入门副本")
	for difficulty_name in DIFFICULTY_NAMES:
		dungeon_option.add_item("原版 · " + difficulty_name)
	dungeon_option.item_selected.connect(_select_dungeon)
	$Center/Margin/VBox/RunConfig/DifficultyLabel.text = "副本"
	_select_dungeon(0)
	_configure_focus_navigation()
	start_button.tooltip_text = "使用当前玩法、难度与合同创建一局新远征。"


func _apply_responsive_layout() -> void:
	## 设计稿按 1100×630 排布；窄窗口整体等比收拢，避免协议卡与字段被裁切。
	var available_size := Vector2(
		maxf(1.0, size.x - PREP_VIEWPORT_MARGIN.x),
		maxf(1.0, size.y - PREP_VIEWPORT_MARGIN.y)
	)
	var layout_scale := minf(
		1.0,
		minf(
			available_size.x / PREP_REFERENCE_SIZE.x,
			available_size.y / PREP_REFERENCE_SIZE.y
		)
	)
	prep_panel.pivot_offset = PREP_REFERENCE_SIZE * 0.5
	prep_panel.scale = Vector2.ONE * layout_scale


func _select_protocol(protocol_id: String) -> void:
	PaperTheme.schedule(self)
	if gameplay_version == 2 and protocol_id == "pity": protocol_id = "record"
	selected_protocol_id = protocol_id if protocol_id in ["pity", "record", "trending"] else "pity"
	for index in protocol_buttons.size():
		var selected := str(PROTOCOLS[index].id) == selected_protocol_id
		protocol_buttons[index].button_pressed = selected
		protocol_states[index].text = "● 当前协议" if selected else "○ 选择协议"
		protocol_states[index].add_theme_color_override(
			"font_color", PROTOCOL_COLORS[index] if selected else Color("#71858d")
		)
		protocol_arts[index].modulate = Color.WHITE if selected else Color(0.72, 0.76, 0.8, 0.72)
	var info: Dictionary = PROTOCOLS[["pity", "record", "trending"].find(selected_protocol_id)]
	protocol_detail.text = "%s\n地图被动｜%s\n战斗主动｜%s" % [
		str(info.role),
		str(info.summary),
		str(info.skill).trim_prefix("主动："),
	]
	protocol_detail.tooltip_text = "%s\n%s\n战斗主动：%s" % [str(info.name), str(info.summary), str(info.skill)]
	if gameplay_version == 2:
		protocol_detail.text = "先录制，再打攻防牌，最后复演；存档可把双槽留到下一回合。" if selected_protocol_id == "record" else "先用启动、转发积攒蓄势，再用释放打出高伤害；蓄势跨回合保留。"
		protocol_detail.tooltip_text = protocol_detail.text
	protocol_buttons[["pity", "record", "trending"].find(selected_protocol_id)].grab_focus()


func _configure_protocol_card(index: int) -> void:
	var button := protocol_buttons[index]
	var accent: Color = PROTOCOL_COLORS[index]
	button.add_theme_stylebox_override("normal", _protocol_card_style(accent, "normal"))
	button.add_theme_stylebox_override("hover", _protocol_card_style(accent, "hover"))
	button.add_theme_stylebox_override("focus", _protocol_card_style(accent, "focus"))
	button.add_theme_stylebox_override("pressed", _protocol_card_style(accent, "selected"))
	protocol_kickers[index].add_theme_color_override("font_color", accent.lightened(0.12))
	protocol_names[index].add_theme_color_override("font_color", Color("#edf7f5"))


func _protocol_card_style(accent: Color, state_name: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var highlighted := state_name in ["hover", "focus", "selected"]
	var base_color := Color("#07171d")
	if state_name == "selected":
		style.bg_color = base_color.lerp(accent, 0.17)
	elif highlighted:
		style.bg_color = base_color.lerp(accent, 0.08)
	else:
		style.bg_color = base_color
	style.border_color = accent if highlighted else Color("#49616a")
	style.set_border_width_all(2 if highlighted else 1)
	if state_name in ["focus", "selected"]:
		style.border_width_left = 4
	style.set_corner_radius_all(2)
	style.shadow_color = Color(accent, 0.2 if highlighted else 0.05)
	style.shadow_size = 4 if highlighted else 1
	return style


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
	if gameplay_version == 2:
		protocol_buttons[1].focus_neighbor_left = protocol_buttons[1].get_path()
		difficulty_option.focus_neighbor_top = protocol_buttons[1].get_path()
	_toggle_advanced_config(advanced_button.button_pressed)


func _toggle_advanced_config(enabled: bool) -> void:
	$Center/Margin/VBox/RunConfig/SeedLabel.visible = enabled
	seed_edit.visible = enabled
	$Center/Margin/VBox/RunConfig/TesterLabel.visible = enabled
	tester_edit.visible = enabled
	advanced_button.text = "收起高级设置" if enabled else "高级设置"
	if gameplay_version == 2:
		var show_contract := enabled and not use_sky_city
		$Center/Margin/VBox/ContractConfig.visible = show_contract
		difficulty_option.focus_neighbor_bottom = contract_option.get_path() if show_contract else start_button.get_path()
		advanced_button.focus_neighbor_bottom = difficulty_option.focus_neighbor_bottom
		for button in [back_button, armory_button, resume_button, start_button]:
			button.focus_neighbor_top = contract_option.get_path() if show_contract else difficulty_option.get_path()


func _refresh_contract_art(index: int) -> void:
	if index < 0 or index >= contract_ids.size():
		contract_art.texture = null
		return
	contract_art.texture = ArtCatalog.contract_texture(contract_ids[index])


func _start_run() -> void:
	var seed := int(seed_edit.text) if seed_edit.text.is_valid_int() else 0
	GameState.start_extraction_run(
		seed,
		clampi(difficulty_option.selected - 1, 0, 2),
		selected_protocol_id,
		(
			contract_ids[contract_option.selected]
			if contract_option.selected >= 0 and contract_option.selected < contract_ids.size()
			else "mx_contract_samples"
		),
		tester_edit.text,
		gameplay_version,
		"sky_city_01" if use_sky_city else ""
	)
	GameState.change_screen(GameState.Screen.EXTRACTION_MAP)


func _resume_run() -> void:
	if GameState.resume_extraction_run():
		GameState.change_screen(GameState.Screen.EXTRACTION_MAP)


func _select_dungeon(index: int) -> void:
	use_sky_city = index == 0
	$Center/Margin/VBox/Subtitle.text = (
		"选择卡牌组合，探索流云遗城的四层桥网。行动点6 / 8 / 10 / 12。"
		if use_sky_city else "选择卡牌组合，找到物资，再决定撤离还是深入。"
	)
	difficulty_option.tooltip_text = "流云遗城为固定入门难度；原版棋盘保留三档挑战难度。"
	start_button.text = "进入流云遗城" if use_sky_city else "开始远征"
	_toggle_advanced_config(advanced_button.button_pressed)
