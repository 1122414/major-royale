extends PanelContainer
## 卡牌视图：费用圆标 + 类型色带 + icon + 描述。

signal card_clicked(card_index: int)
signal card_rejected(card_index: int)
signal drag_started(card_index: int, pointer_global: Vector2)
signal drag_moved(card_index: int, pointer_global: Vector2)
signal drag_ended(card_index: int, pointer_global: Vector2, committed: bool)

var card_index: int = -1
var _card: Resource = null

@onready var cost_label: Label = $Margin/VBox/TopRow/CostBadge/CostLabel
@onready var name_label: Label = $Margin/VBox/TopRow/NameLabel
@onready var icon_label: Label = $Margin/VBox/IconLabel
@onready var type_label: Label = $Margin/VBox/TypeLabel
@onready var desc_label: Label = $Margin/VBox/DescLabel
@onready var major_label: Label = $Margin/VBox/MetaRow/MajorLabel
@onready var rarity_label: Label = $Margin/VBox/MetaRow/RarityLabel

var _affordable := true
var _play_cost := -1
var _hover_tween: Tween
var _recommended := false
var _drag_pressed := false
var _drag_active := false
var _drag_press_global := Vector2.ZERO
var _drag_pointer_offset := Vector2.ZERO
var _drag_origin_global := Vector2.ZERO
var _animate_entrance := true
var _entrance_animation_started := false

const DRAG_THRESHOLD := 8.0

var _type_colors := {
	"attack": UIColors.CARD_ATTACK,
	"defense": UIColors.CARD_DEFENSE,
	"skill": UIColors.CARD_SKILL,
	"control": UIColors.CARD_CONTROL,
	"heal": UIColors.CARD_HEAL,
	"finisher": UIColors.CARD_FINISHER,
}

const TYPE_ICONS := {
	"attack": "⚔",
	"defense": "🛡",
	"skill": "✦",
	"control": "◎",
	"heal": "+",
	"finisher": "◆",
}

const MAJOR_NAMES := {
	"computer": "计算机",
	"law": "法学",
	"medicine": "医学",
	"finance": "金融",
	"arts": "艺术",
	"qixu": "祈序",
	"mimo": "弥默",
	"mimo_extraction": "弥默",
	"xunji": "寻迹",
	"feilan": "斐澜",
}

const MAJOR_COLORS := {
	"computer": Color("#6DF7FF"),
	"law": Color("#75B9FF"),
	"medicine": Color("#72E39B"),
	"finance": Color("#FFD36A"),
	"arts": Color("#C78BFF"),
	"qixu": Color("#F4B84A"),
	"mimo": Color("#D86BFF"),
	"mimo_extraction": Color("#D86BFF"),
	"xunji": Color("#68E0D2"),
	"feilan": Color("#FF668C"),
}

const ARCHETYPE_NAMES := {
	"common": "基础",
	"fate": "概率校准",
	"script": "脚本复演",
	"trending": "话题热榜",
}

const RARITY_NAMES := {
	"common": "普通",
	"advanced": "进阶",
	"epic": "史诗",
	"legendary": "传说",
	"uncommon": "进阶",
	"rare": "史诗",
}

const RARITY_COLORS := {
	"common": Color("#8A9AA8"),
	"advanced": Color("#42C7D8"),
	"epic": Color("#B67CFF"),
	"legendary": Color("#E8A838"),
	"uncommon": Color("#42C7D8"),
	"rare": Color("#B67CFF"),
}

func setup(card: Resource, index: int, animate_entrance: bool = true) -> void:
	card_index = index
	_card = card
	_animate_entrance = animate_entrance
	if is_node_ready():
		_refresh()
	else:
		ready.connect(_refresh, CONNECT_ONE_SHOT)


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	gui_input.connect(_on_gui_input)
	mouse_entered.connect(_on_hover)
	mouse_exited.connect(_on_unhover)
	focus_entered.connect(_on_hover)
	focus_exited.connect(_on_unhover)
	if _card != null:
		_refresh()
	if _animate_entrance and not Settings.reduced_motion:
		_animate_draw()


func has_started_entrance_animation() -> bool:
	return _entrance_animation_started


func set_affordable(value: bool) -> void:
	_affordable = value
	if is_node_ready():
		_apply_affordability()


func set_play_cost(value: int) -> void:
	_play_cost = value
	if is_node_ready() and _card != null:
		cost_label.text = str(_play_cost)


func set_recommended(value: bool) -> void:
	_recommended = value
	if is_node_ready() and _card != null:
		_refresh()


func _refresh() -> void:
	if _card == null:
		return
	name_label.text = _card.name
	cost_label.text = str(_play_cost if _play_cost >= 0 else _card.cost)
	type_label.text = "★ 优先 · %s" % _type_name(_card.type) if _recommended else "— %s —" % _type_name(_card.type)
	desc_label.text = _effective_description(_card)
	var major_id := str(_card.major_id)
	var major_name := str(MAJOR_NAMES.get(major_id, "通用"))
	var archetype_id := str(_card.archetype)
	var archetype_name := str(ARCHETYPE_NAMES.get(archetype_id, archetype_id))
	major_label.text = "%s · %s" % [major_name, archetype_name] if not archetype_name.is_empty() else major_name
	major_label.tooltip_text = "牌组流派：%s" % archetype_name if not archetype_name.is_empty() else ""
	major_label.add_theme_color_override("font_color", MAJOR_COLORS.get(major_id, UIColors.TEXT_MUTED))
	var rarity := str(_card.get_rarity_tier())
	rarity_label.text = RARITY_NAMES.get(rarity, rarity)
	rarity_label.add_theme_color_override("font_color", RARITY_COLORS.get(rarity, UIColors.TEXT_MUTED))
	icon_label.text = ""
	_apply_frame(_frame_color(str(_card.type), rarity))
	_apply_card_icon(str(_card.id), str(_card.type), major_id)
	_apply_affordability()
	if str(_card.id).begins_with("mx_"):
		PaperTheme.schedule(self)


func _apply_card_icon(card_id: String, card_type: String, major_id: String) -> void:
	var texture := ArtCatalog.card_texture(card_id, card_type, major_id)
	var parent := icon_label.get_parent()
	var existing := parent.get_node_or_null("IconTex") as TextureRect
	if texture != null:
		if existing == null:
			existing = TextureRect.new()
			existing.name = "IconTex"
			existing.custom_minimum_size = Vector2(64, 64)
			existing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			existing.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			existing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			parent.add_child(existing)
			parent.move_child(existing, icon_label.get_index())
		existing.texture = texture
		existing.visible = true
		icon_label.visible = false
	else:
		if existing != null:
			existing.visible = false
		icon_label.text = TYPE_ICONS.get(card_type, "●")
		icon_label.visible = true


func _apply_frame(accent: Color) -> void:
	var frame_color := UIColors.ACCENT_GOLD if _recommended else accent
	var style := StyleBoxFlat.new()
	style.bg_color = UIColors.PANEL
	style.set_border_width_all(2)
	style.border_color = frame_color
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	if _card != null and str(_card.id).begins_with("mx_"):
		style.bg_color = PaperTheme.PAPER
		style.border_color = PaperTheme.ORANGE if _recommended else PaperTheme.MUTED
		style.set_meta("paper_style", true)
	add_theme_stylebox_override("panel", style)
	type_label.add_theme_color_override("font_color", frame_color)
	icon_label.add_theme_color_override("font_color", frame_color)
	var cost_style := StyleBoxFlat.new()
	cost_style.bg_color = Color(0.02, 0.06, 0.08, 0.96)
	cost_style.set_border_width_all(2)
	cost_style.border_color = frame_color
	cost_style.set_corner_radius_all(3)
	$Margin/VBox/TopRow/CostBadge.add_theme_stylebox_override("panel", cost_style)


func _frame_color(card_type: String, rarity: String) -> Color:
	if rarity == "legendary":
		return RARITY_COLORS.legendary
	if rarity == "epic":
		return RARITY_COLORS.epic
	if rarity == "advanced":
		return RARITY_COLORS.advanced
	return _type_colors.get(card_type, UIColors.BORDER_CYAN)


func _effective_description(card: Resource) -> String:
	var description := str(card.description)
	if bool(card.exhausts):
		description += "\n消耗：本场仅用一次"
	var total_base_damage := 0
	for effect in card.effects:
		if str(effect.type) == "damage":
			total_base_damage += int(effect.value)
	if total_base_damage <= 0 or GameState.player_major_id.is_empty():
		return description
	if GameState.current_world_id == "meme_extraction" and GameState.extraction_run_state != null and GameState.extraction_run_state.gameplay_version == 2: return description
	var knowledge_bonus := int(GameState.get_effective_stat("学识") / 3)
	var hit_count := 0
	for effect in card.effects:
		if str(effect.type) == "damage":
			hit_count += 1
	var expected := total_base_damage + knowledge_bonus * hit_count
	return "%s\n本局预估：%d 伤害" % [description, expected]


func _apply_affordability() -> void:
	if _affordable:
		modulate = Color.WHITE
		cost_label.add_theme_color_override("font_color", UIColors.ACCENT_GOLD)
		tooltip_text = "优先打出：可应对当前敌方意图" if _recommended else "点击打出"
	else:
		modulate = Color(0.52, 0.55, 0.58, 0.88)
		cost_label.add_theme_color_override("font_color", UIColors.DANGER_RED)
		tooltip_text = "能量不足"


func _animate_draw() -> void:
	_entrance_animation_started = true
	modulate.a = 0.0
	pivot_offset = size * 0.5
	scale = Vector2(0.94, 0.94)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.16)
	tween.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_hover() -> void:
	pivot_offset = size * 0.5
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_BACK)
	z_index = 12


func _on_unhover() -> void:
	if _drag_active:
		return
	if has_focus():
		return
	if _hover_tween and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.tween_property(self, "scale", Vector2.ONE, 0.08)
	z_index = 0


func _type_name(card_type: String) -> String:
	match card_type:
		"attack": return "攻击"
		"defense": return "防御"
		"skill": return "技能"
		"control": return "控制"
		"heal": return "治疗"
		"finisher": return "终结"
	return card_type


func _on_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and event is not InputEventMouseButton:
		accept_event()
		if _affordable:
			card_clicked.emit(card_index)
		else:
			_play_rejected_feedback()
			card_rejected.emit(card_index)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			_drag_pressed = true
			_drag_active = false
			_drag_press_global = event.global_position
			_drag_pointer_offset = event.global_position - global_position
			_drag_origin_global = global_position
			return
		var was_dragging := _drag_active
		_drag_pressed = false
		_drag_active = false
		if was_dragging:
			drag_ended.emit(card_index, event.global_position, _affordable)
			_restore_drag_position()
		elif _affordable:
			card_clicked.emit(card_index)
		else:
			_play_rejected_feedback()
			card_rejected.emit(card_index)
		return
	if event is InputEventMouseMotion and _drag_pressed:
		accept_event()
		if not _drag_active and event.global_position.distance_to(_drag_press_global) >= DRAG_THRESHOLD:
			_drag_active = true
			z_index = 40
			drag_started.emit(card_index, event.global_position)
		if _drag_active:
			global_position = event.global_position - _drag_pointer_offset
			drag_moved.emit(card_index, event.global_position)


func _restore_drag_position() -> void:
	if _drag_origin_global == Vector2.ZERO:
		return
	if Settings.reduced_motion:
		global_position = _drag_origin_global
		z_index = 0
		return
	var tween := create_tween()
	tween.tween_property(self, "global_position", _drag_origin_global, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: z_index = 0)


func _play_rejected_feedback() -> void:
	var base := position
	var tween := create_tween()
	tween.tween_property(self, "position", base + Vector2(-5, 0), 0.035)
	tween.tween_property(self, "position", base + Vector2(5, 0), 0.035)
	tween.tween_property(self, "position", base, 0.05)
