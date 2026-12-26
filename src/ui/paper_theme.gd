class_name PaperTheme
extends RefCounted
## 模因远征纸面皮肤：仅调整表现，沿用控件原有边距、焦点和禁用语义。

const PAPER := Color("#eee8db")
const INK := Color("#302b29")
const MUTED := Color("#736b61")
const ORANGE := Color("#b95620")
const PURPLE := Color("#66527c")


static func ink(color: Color) -> Color:
	if color.v <= 0.5:
		return color
	if color.s < 0.22:
		return Color(INK, color.a)
	return Color.from_hsv(color.h, minf(color.s, 0.7), 0.42, color.a)


static func box(source: StyleBox, primary := false) -> StyleBoxFlat:
	if source is StyleBoxFlat and source.has_meta("paper_style"):
		return source as StyleBoxFlat
	var result := StyleBoxFlat.new()
	if source is StyleBoxFlat:
		result = source.duplicate() as StyleBoxFlat
	result.bg_color = Color("#cf793a") if primary else Color(PAPER, 0.96)
	result.border_color = INK if primary else Color(MUTED, 0.7)
	result.set_border_width_all(1)
	result.set_corner_radius_all(3)
	result.shadow_size = 2
	result.shadow_offset = Vector2(1, 2)
	result.shadow_color = Color(INK, 0.1)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		result.set_content_margin(side, source.get_content_margin(side))
	result.set_meta("paper_style", true)
	return result


static func schedule(root: Node) -> void:
	if root.has_meta("paper_pending"):
		return
	root.set_meta("paper_pending", true)
	apply.call_deferred(root)


static func apply(root: Node) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	if root.has_meta("paper_pending"):
		root.remove_meta("paper_pending")
	_apply_control(root)
	for child in root.get_children():
		apply(child)


static func _apply_control(node: Node) -> void:
	if node is not Control:
		return
	var control := node as Control
	if control is Label or control is Button or control is LineEdit or control is RichTextLabel:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "default_color"]:
			var current := control.get_theme_color(key)
			var next := ink(current)
			if current != next:
				control.add_theme_color_override(key, next)
		control.add_theme_color_override("font_disabled_color", MUTED)
		control.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		control.add_theme_color_override("font_outline_color", Color.TRANSPARENT)
	if control is Label and control.has_theme_stylebox_override("normal"):
		control.add_theme_stylebox_override("normal", box(control.get_theme_stylebox("normal")))
	if control is HSeparator or control is VSeparator:
		var separator := StyleBoxLine.new()
		separator.color = Color(MUTED, 0.4)
		separator.vertical = control is VSeparator
		control.add_theme_stylebox_override("separator", separator)
	if control is RichTextLabel:
		var color_tags := RegEx.new()
		color_tags.compile("\\[color=(#[0-9a-fA-F]{6})\\]")
		var rich_text := control as RichTextLabel
		for color_tag in color_tags.search_all(rich_text.text):
			var original := color_tag.get_string(1)
			rich_text.text = rich_text.text.replace(original, "#" + ink(Color(original)).to_html(false))
	if control is ProgressBar:
		control.add_theme_stylebox_override("background", box(control.get_theme_stylebox("background")))
		var fill := box(control.get_theme_stylebox("fill")).duplicate() as StyleBoxFlat
		fill.bg_color = ORANGE
		control.add_theme_stylebox_override("fill", fill)
	if control is PanelContainer or control is Panel:
		control.add_theme_stylebox_override("panel", box(control.get_theme_stylebox("panel")))
	elif control is Button:
		var primary := control.theme_type_variation == &"PrimaryButton" or str(control.name) in [
			"StartButton", "EndTurnButton", "DossierEnterButton", "NodeActionButton",
		]
		for state_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			var previous := control.get_theme_stylebox(state_name)
			if previous.has_meta("paper_style"):
				continue
			var style := box(previous, primary).duplicate() as StyleBoxFlat
			if state_name == "hover":
				style.bg_color = Color("#e4cfb2")
			elif state_name == "pressed":
				style.bg_color = Color("#d8bc96")
			elif state_name == "disabled":
				style.bg_color = Color("#ddd7cc")
			elif state_name == "focus":
				style.bg_color = Color.TRANSPARENT
				style.border_color = ORANGE
				style.set_border_width_all(2)
			control.add_theme_stylebox_override(state_name, style)
	elif control is LineEdit:
		control.add_theme_stylebox_override("normal", box(control.get_theme_stylebox("normal")))
		control.add_theme_color_override("caret_color", INK)
	elif control is ColorRect and "Ground" not in str(control.name):
		var color_rect := control as ColorRect
		if color_rect.color.v < 0.3 and "Dim" not in str(control.name):
			color_rect.color = Color(PAPER, color_rect.color.a)
