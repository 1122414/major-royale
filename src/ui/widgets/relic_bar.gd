class_name RelicBar
extends GridContainer
## 战斗内遗物栏：用紧凑图标展示本局构筑，并允许查看完整效果。

signal relic_pressed(relic_id: String)

const RelicCatalog := preload("res://src/logic/relic.gd")

const RARITY_NAMES := {
	"common": "普通",
	"uncommon": "罕见",
	"rare": "稀有",
	"elite": "精英",
}

const RARITY_COLORS := {
	"common": Color(0.38, 0.74, 0.78, 1.0),
	"uncommon": Color(0.45, 0.86, 0.48, 1.0),
	"rare": Color(0.67, 0.42, 0.94, 1.0),
	"elite": Color(1.0, 0.67, 0.18, 1.0),
}

var _signature := ""


func refresh(relic_ids: Array) -> void:
	var signature := "|".join(PackedStringArray(relic_ids))
	if signature == _signature:
		return
	_signature = signature
	for child in get_children():
		remove_child(child)
		child.queue_free()

	if relic_ids.is_empty():
		var empty_label := Label.new()
		empty_label.text = "暂无"
		empty_label.add_theme_font_size_override("font_size", 11)
		empty_label.add_theme_color_override("font_color", UIColors.TEXT_MUTED)
		add_child(empty_label)
		return

	for relic_id_value in relic_ids:
		var relic_id := str(relic_id_value)
		var info: Dictionary = RelicCatalog.get_info(relic_id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(28, 28)
		button.focus_mode = Control.FOCUS_ALL
		button.text = str(info.get("icon", "✦"))
		button.tooltip_text = "【%s · %s】\n%s\n点击查看" % [
			info.get("name", relic_id),
			RARITY_NAMES.get(str(info.get("rarity", "common")), "普通"),
			info.get("desc", ""),
		]
		button.set_meta("relic_id", relic_id)
		button.pressed.connect(_on_relic_button_pressed.bind(relic_id))
		_apply_style(button, info, false)
		add_child(button)


func pulse(relic_id: String) -> void:
	for child in get_children():
		if child is not Button or str(child.get_meta("relic_id", "")) != relic_id:
			continue
		var button := child as Button
		var info := RelicCatalog.get_info(relic_id)
		var serial := int(button.get_meta("pulse_serial", 0)) + 1
		button.set_meta("pulse_serial", serial)
		_apply_style(button, info, true)
		var tween := button.create_tween()
		tween.tween_interval(0.55)
		tween.tween_callback(_restore_after_pulse.bind(button, info, serial))
		return


func _restore_after_pulse(button: Button, info: Dictionary, serial: int) -> void:
	if is_instance_valid(button) and int(button.get_meta("pulse_serial", 0)) == serial:
		_apply_style(button, info, false)


func _apply_style(button: Button, info: Dictionary, active: bool) -> void:
	var rarity := str(info.get("rarity", "common"))
	var border_color: Color = RARITY_COLORS.get(rarity, RARITY_COLORS.common)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.12, 0.04, 0.98) if active else Color(0.025, 0.075, 0.085, 0.96)
	style.set_border_width_all(3 if active else 1)
	style.border_color = UIColors.ACCENT_GOLD_BRIGHT if active else border_color
	style.set_corner_radius_all(4)
	button.add_theme_stylebox_override("normal", style)
	var hover_style := style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.12, 0.16, 0.12, 0.98)
	hover_style.set_border_width_all(2)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("focus", hover_style)
	button.add_theme_color_override("font_color", UIColors.ACCENT_GOLD_BRIGHT if active else Color.WHITE)
	button.add_theme_font_size_override("font_size", 15)


func _on_relic_button_pressed(relic_id: String) -> void:
	relic_pressed.emit(relic_id)
