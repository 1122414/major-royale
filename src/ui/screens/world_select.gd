extends Control
## 中枢世界选择：只展示已发现且已具备完整入口的世界，不提前暴露空内容。

const PRIMARY_WORLD_ORDER := ["meme_extraction"]
const LEGACY_WORLD_ORDER := ["campus", "version_loop"]

var _legacy_entries: HBoxContainer
var _primary_entries: HBoxContainer
var _archive_button: Button


func _ready() -> void:
	_build_background()
	_build_selector()


func _build_background() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var path := "res://assets/sprites/bg/meme_extraction_archive_hall.png"
	if ResourceLoader.exists(path):
		background.texture = load(path)
	background.modulate = Color(0.72, 0.78, 0.84, 1.0)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.025, 0.045, 0.54)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_selector() -> void:
	var panel := PanelContainer.new()
	panel.name = "SelectorPanel"
	panel.position = Vector2(120, 52)
	panel.size = Vector2(1040, 616)
	add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.text = "世界档案"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", UIColors.BORDER_CYAN_BRIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var hint := Label.new()
	hint.text = "◇  选择一条世界线"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", UIColors.TEXT_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	_primary_entries = HBoxContainer.new()
	_primary_entries.name = "PrimaryEntries"
	_primary_entries.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_primary_entries.add_theme_constant_override("separation", 20)
	_primary_entries.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_primary_entries)
	for world_id in PRIMARY_WORLD_ORDER:
		var world: Resource = Config.get_world(world_id)
		if world == null:
			continue
		if world.is_playable() or _is_foundation_visible(world):
			_primary_entries.add_child(_make_world_card(world))
	if _primary_entries.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "模因远征正在稳定，正式构建暂不开放。"
		_primary_entries.add_child(empty)

	_legacy_entries = HBoxContainer.new()
	_legacy_entries.name = "LegacyEntries"
	_legacy_entries.visible = false
	_legacy_entries.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_legacy_entries.add_theme_constant_override("separation", 12)
	_legacy_entries.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_legacy_entries)
	for world_id in LEGACY_WORLD_ORDER:
		if not MetaProgression.is_world_unlocked(world_id):
			continue
		var world: Resource = Config.get_world(world_id)
		if world != null and world.is_playable():
			_legacy_entries.add_child(_make_world_card(world, true))

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 12)
	column.add_child(nav)
	_archive_button = Button.new()
	_archive_button.text = "◇ 旧版档案"
	_archive_button.custom_minimum_size = Vector2(174, 40)
	_archive_button.pressed.connect(_toggle_legacy_archive)
	nav.add_child(_archive_button)
	var back := Button.new()
	back.text = "← 返回"
	back.custom_minimum_size = Vector2(144, 40)
	back.pressed.connect(func(): GameState.change_screen(GameState.Screen.MENU))
	nav.add_child(back)


func _make_world_card(world: Resource, compact: bool = false) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(300 if compact else 760, 210 if compact else 350)
	card.tooltip_text = "%s\n%s" % [world.chapter_title, world.description]
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.04, 0.06, 0.32)
	style.set_border_width_all(3 if world.id == GameState.current_world_id else 2)
	style.border_color = UIColors.ACCENT_GOLD if world.id == GameState.current_world_id else UIColors.BORDER_CYAN
	style.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", style)
	var cover := TextureRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var art_path := _world_art_path(str(world.id))
	if ResourceLoader.exists(art_path):
		cover.texture = load(art_path)
	card.add_child(cover)
	var shade := ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color(0.005, 0.018, 0.03, 0.5)
	card.add_child(shade)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	margin.add_child(column)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	var name_label := Label.new()
	name_label.text = world.name
	name_label.add_theme_font_size_override("font_size", 21 if compact else 28)
	name_label.add_theme_color_override("font_color", UIColors.ACCENT_GOLD if world.id == "version_loop" else UIColors.BORDER_CYAN_BRIGHT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name_label)
	var chapter := Label.new()
	chapter.text = (
		"漂移数据海 · 独立远征档案"
		if str(world.id) == "meme_extraction"
		else world.chapter_title
	)
	chapter.add_theme_font_size_override("font_size", 11 if compact else 13)
	chapter.add_theme_color_override("font_color", UIColors.TEXT_MUTED)
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(chapter)
	if not compact:
		var features := Label.new()
		features.text = "⌁ 路线规划　⚔ 卡牌接战　▣ 三选奖励"
		features.add_theme_font_size_override("font_size", 12)
		features.add_theme_color_override("font_color", UIColors.TEXT_PRIMARY)
		features.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(features)
	var fragment := Label.new()
	fragment.text = "◆ %s" % (world.fragment_name if MetaProgression.has_fragment(world.fragment_id) else "规则碎片未取得")
	fragment.add_theme_color_override("font_color", UIColors.ACCENT_GOLD)
	fragment.visible = not world.fragment_id.is_empty()
	column.add_child(fragment)
	var enter := Button.new()
	enter.text = "进入  ▶" if compact else "进入远征  ▶"
	enter.custom_minimum_size = Vector2(0, 42)
	enter.pressed.connect(_enter_world.bind(world.id))
	column.add_child(enter)
	return card


func _world_art_path(world_id: String) -> String:
	return {
		"meme_extraction": "res://assets/sprites/bg/meme_extraction_map.png",
		"campus": "res://assets/sprites/bg/menu_campus.png",
		"version_loop": "res://assets/sprites/bg/version_loop_warmup.png",
	}.get(world_id, "res://assets/sprites/bg/meme_extraction_archive_hall.png")


func _enter_world(world_id: String) -> void:
	AudioManager.play_sfx("click")
	GameState.current_world_id = world_id
	var world: Resource = Config.get_world(world_id)
	if world != null and world.id == "meme_extraction":
		GameState.change_screen(GameState.Screen.EXTRACTION_PREP)
		return
	GameState.change_screen(GameState.Screen.MAJOR_SELECT)


func _is_foundation_visible(world: Resource) -> bool:
	return (
		world.availability == "foundation"
		and OS.is_debug_build()
		and bool(Config.get_game_value("features", "meme_extraction_development", false))
	)


func _toggle_legacy_archive() -> void:
	_legacy_entries.visible = not _legacy_entries.visible
	_primary_entries.visible = not _legacy_entries.visible
	_archive_button.text = ("◆ 当前远征" if _legacy_entries.visible else "◇ 旧版档案")
