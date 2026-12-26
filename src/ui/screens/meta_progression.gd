extends Control
## 模因远征成长档案：汇总账号等级、回收资产和最近带出记录。

const MetaProfileScript := preload("res://src/logic/extraction/meta_profile.gd")

@onready var back_button: Button = $Header/Margin/Row/BackButton
@onready var armory_button: Button = $Header/Margin/Row/ArmoryButton
@onready var gold_label: Label = $Header/Margin/Row/GoldLabel
@onready var status_label: Label = $Header/Margin/Row/TitleColumn/StatusLabel
@onready var talent_list: VBoxContainer = $Content/TalentsPanel/Margin/VBox/TalentScroll/TalentList
@onready var equipment_list: VBoxContainer = $Content/EquipmentPanel/Margin/VBox/EquipmentScroll/EquipmentList
@onready var upgrade_list: VBoxContainer = $Content/UpgradesPanel/Margin/VBox/UpgradeScroll/UpgradeList


func _ready() -> void:
	back_button.pressed.connect(_on_back)
	armory_button.pressed.connect(_open_armory)
	MetaProgression.profile_changed.connect(_rebuild)
	_rebuild()
	back_button.grab_focus()
	AudioManager.play_bgm_for_phase("menu")


func _exit_tree() -> void:
	if MetaProgression.profile_changed.is_connected(_rebuild):
		MetaProgression.profile_changed.disconnect(_rebuild)


func _rebuild() -> void:
	var profile := MetaProgression.get_extraction_profile_snapshot()
	var account_level := maxi(1, int(profile.get("account_level", 1)))
	var account_xp := maxi(0, int(profile.get("account_xp", 0)))
	var settlements: Dictionary = profile.get("settlements", {})
	var success_count := _successful_settlements(settlements)
	gold_label.text = "△ Lv.%d　◆ %d\n回收信用 %d" % [
		account_level,
		int(profile.get("meme_samples", 0)),
		int(profile.get("recovery_credits", 0)),
	]
	status_label.text = "远征结算自动写入 · 已封存 %d 局 / 成功带出 %d 局" % [
		settlements.size(),
		success_count,
	]
	_clear_entries(talent_list)
	_clear_entries(equipment_list)
	_clear_entries(upgrade_list)
	_build_account_archive(profile, account_xp, account_level, success_count)
	_build_recovery_assets(profile)
	_build_recent_runs(settlements)


func _build_account_archive(
	profile: Dictionary,
	account_xp: int,
	account_level: int,
	success_count: int
) -> void:
	_add_archive_card(
		talent_list,
		"△",
		"账号权限 Lv.%d" % account_level,
		"%d / 100 XP" % (account_xp % 100),
		"每次远征结算都会获得账号经验。",
		Color("#42d5df"),
		{"value": account_xp % 100, "max": 100},
	)
	var attempts := (profile.get("settlements", {}) as Dictionary).size()
	_add_archive_card(
		talent_list,
		"◇",
		"带出记录",
		"%d 成功 / %d 结算" % [success_count, attempts],
		"失败仍保留少量账号经验，但新货物不会入库。",
		Color("#86e7cc"),
		{"value": success_count, "max": maxi(1, attempts)},
	)
	_add_archive_card(
		talent_list,
		"▱",
		"下级权限",
		"还需 %d XP" % (100 - account_xp % 100),
		"账号等级只记录成长，不直接提高基础能量或抽牌。",
		Color("#f0b642"),
	)


func _build_recovery_assets(profile: Dictionary) -> void:
	var warehouse: Array = profile.get("warehouse", [])
	var blueprints: Array = profile.get("blueprint_ids", [])
	var pets: Array = profile.get("owned_pet_ids", [])
	var equipped: Dictionary = profile.get("equipped_instance_ids", {})
	_add_archive_card(
		equipment_list, "▣", "装备实例", "%d 件" % warehouse.size(),
		"带出装备会成为有耐久的独立实例。", Color("#42d5df")
	)
	_add_archive_card(
		equipment_list, "⌘", "制造蓝图", "%d / %d" % [blueprints.size(), Config.equipment.size()],
		"首次成功带出装备时解锁对应蓝图。", Color("#b967ef"),
		{"value": blueprints.size(), "max": maxi(1, Config.equipment.size())},
	)
	_add_archive_card(
		equipment_list, "◉", "元精档案", "%d / %d" % [pets.size(), Config.pets.size()],
		"元精提供一个地图主动与一个战斗被动。", Color("#f0b642"),
		{"value": pets.size(), "max": maxi(1, Config.pets.size())},
	)
	_add_archive_card(
		equipment_list, "▦", "三槽整备", "%d / %d 已装配" % [
			equipped.size(), MetaProfileScript.EQUIPMENT_SLOTS.size(),
		],
		"战斗协议、防护模块、探索工具各可装配一件。", Color("#86e7cc"),
		{"value": equipped.size(), "max": MetaProfileScript.EQUIPMENT_SLOTS.size()},
	)


func _build_recent_runs(settlements: Dictionary) -> void:
	if settlements.is_empty():
		_add_archive_card(
			upgrade_list, "○", "暂无远征记录", "等待第一次结算",
			"从行前整备开始远征，撤离或失联后都会写入这里。", Color("#738899")
		)
		return
	var run_ids: Array = settlements.keys()
	run_ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int(settlements[a].get("settled_at", 0)) > int(settlements[b].get("settled_at", 0))
	)
	for run_id in run_ids.slice(0, 5):
		var result: Dictionary = settlements[run_id]
		var succeeded := bool(result.get("success", false))
		var gains := "信用 +%d · 样本 +%d · XP +%d" % [
			int(result.get("credits_gain", 0)),
			int(result.get("samples_gain", 0)),
			int(result.get("account_xp_gain", 0)),
		]
		_add_archive_card(
			upgrade_list,
			"✓" if succeeded else "×",
			"成功带出" if succeeded else "带出失败",
			gains,
			"Run %s · %s" % [str(run_id), _method_name(str(result.get("method", "")))],
			Color("#86e7cc") if succeeded else Color("#e45b68"),
		)


func _add_archive_card(
	parent: VBoxContainer,
	icon: String,
	title: String,
	value: String,
	detail: String,
	accent: Color,
	progress: Dictionary = {},
) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 78 if progress.is_empty() else 92)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	margin.add_child(row)
	var icon_label := Label.new()
	icon_label.custom_minimum_size = Vector2(34, 0)
	icon_label.text = icon
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_label.add_theme_color_override("font_color", accent)
	icon_label.add_theme_font_size_override("font_size", 27)
	row.add_child(icon_label)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 1)
	row.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title_label := Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 16)
	header.add_child(title_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_color_override("font_color", accent)
	value_label.add_theme_font_size_override("font_size", 14)
	header.add_child(value_label)
	var detail_label := Label.new()
	detail_label.text = detail
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_label.add_theme_color_override("font_color", Color("#91a6b2"))
	detail_label.add_theme_font_size_override("font_size", 12)
	column.add_child(detail_label)
	if not progress.is_empty():
		var progress_bar := ProgressBar.new()
		progress_bar.custom_minimum_size = Vector2(0, 7)
		progress_bar.max_value = maxf(1.0, float(progress.get("max", 1)))
		progress_bar.value = clampf(float(progress.get("value", 0)), 0.0, progress_bar.max_value)
		progress_bar.show_percentage = false
		progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_progress(progress_bar, accent)
		column.add_child(progress_bar)
	parent.add_child(panel)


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


func _successful_settlements(settlements: Dictionary) -> int:
	var count := 0
	for raw_result in settlements.values():
		if raw_result is Dictionary and bool(raw_result.get("success", false)):
			count += 1
	return count


func _method_name(method: String) -> String:
	match method:
		"fast": return "快速撤离"
		"core": return "核心撤离"
		"emergency": return "应急抛载"
	return "稳定撤离" if not method.is_empty() else "未完成撤离"


func _clear_entries(container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()


func _open_armory() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.EXTRACTION_ARMORY)


func _on_back() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()
