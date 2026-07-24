class_name PotionBar
extends HBoxContainer
## 三槽能力药水栏。

signal potion_pressed(slot_index: int)

const PotionCatalog := preload("res://src/logic/potion.gd")
const CAPACITY := 3

var _signature := ""


func refresh(potion_ids: Array, usable_slots: Array[bool]) -> void:
	var usability_parts := PackedStringArray()
	for usable in usable_slots:
		usability_parts.append("1" if usable else "0")
	var signature := "%s:%s" % ["|".join(PackedStringArray(potion_ids)), "|".join(usability_parts)]
	if signature == _signature:
		return
	_signature = signature
	for child in get_children():
		remove_child(child)
		child.queue_free()

	for slot_index in CAPACITY:
		var button := Button.new()
		button.custom_minimum_size = Vector2(34, 34)
		button.focus_mode = Control.FOCUS_ALL
		if slot_index < potion_ids.size():
			var potion_id := str(potion_ids[slot_index])
			var info := PotionCatalog.get_info(potion_id)
			button.text = str(info.get("icon", "?"))
			button.tooltip_text = "【%s】\n%s\n点击立即使用" % [
				info.get("name", potion_id),
				info.get("desc", ""),
			]
			button.disabled = slot_index >= usable_slots.size() or not usable_slots[slot_index]
			button.pressed.connect(_on_potion_pressed.bind(slot_index))
			_apply_style(button, str(info.get("rarity", "common")), false)
		else:
			button.text = "·"
			button.tooltip_text = "空药水槽"
			button.disabled = true
			_apply_style(button, "empty", true)
		add_child(button)


func _apply_style(button: Button, rarity: String, empty: bool) -> void:
	var border_color: Color = {
		"common": UIColors.SUCCESS_GREEN,
		"uncommon": UIColors.AI_PURPLE,
	}.get(rarity, UIColors.TEXT_MUTED)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.07, 0.08, 0.96)
	style.set_border_width_all(1)
	style.border_color = UIColors.BORDER_CYAN_DIM if empty else border_color
	style.set_corner_radius_all(4)
	button.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.08, 0.16, 0.13, 1.0)
	hover.set_border_width_all(2)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_font_size_override("font_size", 14)


func _on_potion_pressed(slot_index: int) -> void:
	potion_pressed.emit(slot_index)
