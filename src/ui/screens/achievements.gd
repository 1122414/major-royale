extends Control
## 模因远征成就档案：从真实带出、仓库与账号数据派生进度。

@onready var title_label: Label = $TitleLabel
@onready var tabs: HBoxContainer = $Tabs
@onready var list: VBoxContainer = $Scroll/List
@onready var detail_badge: Label = $DetailPanel/Margin/VBox/Badge
@onready var detail_heading: Label = $DetailPanel/Margin/VBox/Heading
@onready var detail: Label = $DetailPanel/Margin/VBox/DetailLabel
@onready var detail_progress: ProgressBar = $DetailPanel/Margin/VBox/Progress
@onready var detail_state: Label = $DetailPanel/Margin/VBox/State
@onready var back_button: Button = $BackButton

const CATEGORIES := [
	{"id": "expedition", "name": "◇ 远征记录", "accent": "#42d5df"},
	{"id": "archive", "name": "▣ 档案收藏", "accent": "#b967ef"},
	{"id": "mastery", "name": "△ 协议熟练", "accent": "#f0b642"},
]

var _current_category := "expedition"
var _profile: Dictionary = {}


func _ready() -> void:
	back_button.pressed.connect(_on_back)
	_profile = MetaProgression.get_extraction_profile_snapshot()
	Achievements.sync_extraction_profile(_profile)
	var unlocked_count := Achievements.get_extraction_unlocked_count()
	title_label.text = "成就档案　%d / %d" % [
		unlocked_count,
		Achievements.EXTRACTION_CATALOG.size(),
	]
	title_label.tooltip_text = "模因远征成就只记录完成状态，不提供永久数值加成。"
	for category in CATEGORIES:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 46)
		button.text = str(category.get("name", "档案"))
		button.pressed.connect(_select_category.bind(str(category.get("id", ""))))
		tabs.add_child(button)
	_select_category("expedition")
	if tabs.get_child_count() > 0:
		(tabs.get_child(0) as Button).grab_focus()
	AudioManager.play_bgm_for_phase("menu")


func _select_category(category_id: String) -> void:
	_current_category = category_id
	for child in list.get_children():
		child.queue_free()
	for index in tabs.get_child_count():
		var tab := tabs.get_child(index) as Button
		var tab_id := str(CATEGORIES[index].get("id", "")) if index < CATEGORIES.size() else ""
		tab.theme_type_variation = &"PrimaryButton" if tab_id == category_id else &""
	var category := _category_info(category_id)
	_show_category_overview(category)
	for achievement in Achievements.get_extraction_by_category(category_id):
		_add_achievement_card(achievement, Color(str(category.get("accent", "#42d5df"))))


func _add_achievement_card(achievement: Dictionary, accent: Color) -> void:
	var achievement_id := str(achievement.get("id", ""))
	var progress := Achievements.get_extraction_progress(achievement_id, _profile)
	var unlocked := Achievements.is_unlocked(achievement_id)
	var card := VBoxContainer.new()
	card.custom_minimum_size = Vector2(0, 72)
	card.add_theme_constant_override("separation", 3)
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 54)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = "%s　%s　　　　　　　　　%s" % [
		str(achievement.get("icon", "◇")),
		str(achievement.get("name", achievement_id)),
		"已归档" if unlocked else "%d / %d" % [
			int(progress.get("current", 0)), int(progress.get("target", 1)),
		],
	]
	button.tooltip_text = str(achievement.get("desc", ""))
	button.modulate = Color.WHITE if unlocked else Color(0.68, 0.75, 0.8)
	button.pressed.connect(_show_detail.bind(achievement, accent))
	card.add_child(button)
	var progress_bar := ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(0, 7)
	progress_bar.max_value = maxf(1.0, float(progress.get("target", 1)))
	progress_bar.value = float(progress_bar.max_value if unlocked else progress.get("current", 0))
	progress_bar.show_percentage = false
	progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_progress(progress_bar, accent)
	card.add_child(progress_bar)
	list.add_child(card)


func _show_category_overview(category: Dictionary) -> void:
	detail_badge.text = str(category.get("name", "◇")).left(1)
	detail_badge.add_theme_color_override(
		"font_color", Color(str(category.get("accent", "#42d5df")))
	)
	detail_heading.text = str(category.get("name", "成就档案")).substr(2)
	detail.text = {
		"expedition": "记录带出次数、撤离方式与长期远征经验。",
		"archive": "记录装备、蓝图、模因样本与元精收藏。",
		"mastery": "记录账号权限、整备完成度与风险管理。",
	}.get(_current_category, "选择左侧档案查看达成条件。")
	detail_progress.max_value = Achievements.EXTRACTION_CATALOG.size()
	detail_progress.value = Achievements.get_extraction_unlocked_count()
	_style_progress(detail_progress, Color(str(category.get("accent", "#42d5df"))))
	detail_state.text = "总归档 %d / %d" % [
		Achievements.get_extraction_unlocked_count(),
		Achievements.EXTRACTION_CATALOG.size(),
	]


func _show_detail(achievement: Dictionary, accent: Color) -> void:
	AudioManager.play_sfx("click")
	var achievement_id := str(achievement.get("id", ""))
	var progress := Achievements.get_extraction_progress(achievement_id, _profile)
	var unlocked := Achievements.is_unlocked(achievement_id)
	detail_badge.text = str(achievement.get("icon", "◇"))
	detail_badge.add_theme_color_override("font_color", accent)
	detail_heading.text = str(achievement.get("name", achievement_id))
	detail.text = str(achievement.get("desc", ""))
	detail_progress.max_value = maxf(1.0, float(progress.get("target", 1)))
	detail_progress.value = float(detail_progress.max_value if unlocked else progress.get("current", 0))
	_style_progress(detail_progress, accent)
	detail_state.text = (
		"✓ 已归档 · 成就不会提供永久数值加成"
		if unlocked
		else "进行中 · %d / %d" % [
			int(progress.get("current", 0)), int(progress.get("target", 1)),
		]
	)
	detail_state.add_theme_color_override(
		"font_color", Color("#86e7cc") if unlocked else Color("#f0b642")
	)


func _category_info(category_id: String) -> Dictionary:
	for category in CATEGORIES:
		if str(category.get("id", "")) == category_id:
			return category
	return CATEGORIES[0]


func _style_progress(progress_bar: ProgressBar, accent: Color) -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.015, 0.045, 0.065, 0.95)
	background.border_color = Color(accent, 0.5)
	background.set_border_width_all(1)
	background.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(accent, 0.9)
	fill.set_corner_radius_all(2)
	progress_bar.add_theme_stylebox_override("background", background)
	progress_bar.add_theme_stylebox_override("fill", fill)


func _on_back() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()
