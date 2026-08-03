extends Control
## 模因远征仓库：三槽装备、耐久、保险、蓝图制造与元精选择。

const MetaProfileScript := preload("res://src/logic/extraction/meta_profile.gd")

@onready var summary_label: Label = $Margin/VBox/Header/Summary
@onready var back_button: Button = $Margin/VBox/Header/BackButton
@onready var loadout_list: VBoxContainer = $Margin/VBox/Content/LoadoutPanel/Margin/VBox/LoadoutScroll/LoadoutList
@onready var warehouse_list: VBoxContainer = $Margin/VBox/Content/WarehousePanel/Margin/VBox/WarehouseScroll/WarehouseList
@onready var blueprint_list: VBoxContainer = $Margin/VBox/Content/BlueprintPanel/Margin/VBox/BlueprintScroll/BlueprintList
@onready var feedback_label: Label = $Margin/VBox/Feedback


func _ready() -> void:
	back_button.pressed.connect(
		func(): GameState.change_screen(GameState.Screen.EXTRACTION_PREP)
	)
	MetaProgression.profile_changed.connect(_refresh)
	_refresh()
	back_button.grab_focus()


func _exit_tree() -> void:
	if MetaProgression.profile_changed.is_connected(_refresh):
		MetaProgression.profile_changed.disconnect(_refresh)


func _refresh() -> void:
	var profile := MetaProgression.get_extraction_profile_snapshot()
	summary_label.text = "账号 Lv.%d · XP %d · 回收信用 %d · 模因样本 %d" % [
		int(profile.get("account_level", 1)),
		int(profile.get("account_xp", 0)),
		int(profile.get("recovery_credits", 0)),
		int(profile.get("meme_samples", 0)),
	]
	_clear_list(loadout_list)
	_clear_list(warehouse_list)
	_clear_list(blueprint_list)
	_build_loadout(profile)
	_build_warehouse(profile)
	_build_blueprints(profile)


func _build_loadout(profile: Dictionary) -> void:
	var equipped: Dictionary = profile.get("equipped_instance_ids", {})
	for slot_id in MetaProfileScript.EQUIPMENT_SLOTS:
		var instance_id := str(equipped.get(slot_id, ""))
		var entry := MetaProfileScript.get_warehouse_entry(profile, instance_id)
		var equipment_id := str(entry.get("equipment_id", ""))
		var definition: Dictionary = Config.equipment.get(equipment_id, {})
		var row := HBoxContainer.new()
		row.add_child(
			_art_thumbnail(
				ArtCatalog.equipment_texture(equipment_id) if not entry.is_empty() else null,
				64.0
			)
		)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text = "%s\n%s" % [
			str(MetaProfileScript.EQUIPMENT_SLOTS[slot_id]),
			(
				"%s · 耐久 %d/%d%s" % [
					str(definition.get("name", equipment_id)),
					int(entry.get("durability", 0)),
					int(entry.get("max_durability", 1)),
					" · 已投保" if bool(entry.get("insured", false)) else "",
				]
				if not entry.is_empty()
				else "未装配"
			),
		]
		row.add_child(label)
		var unequip_button := Button.new()
		unequip_button.custom_minimum_size = Vector2(90, 50)
		unequip_button.text = "卸下"
		unequip_button.disabled = entry.is_empty()
		unequip_button.pressed.connect(_unequip_slot.bind(str(slot_id)))
		row.add_child(unequip_button)
		loadout_list.add_child(row)
	var pet_title := Label.new()
	pet_title.text = "元精 · 一个地图主动 + 一个战斗被动"
	pet_title.add_theme_font_size_override("font_size", 18)
	loadout_list.add_child(pet_title)
	var active_pet_id := str(profile.get("active_pet_id", ""))
	var clear_pet := Button.new()
	clear_pet.text = "不携带元精%s" % ("（当前）" if active_pet_id.is_empty() else "")
	clear_pet.disabled = active_pet_id.is_empty()
	clear_pet.pressed.connect(_select_pet.bind(""))
	loadout_list.add_child(clear_pet)
	for pet_id in profile.get("owned_pet_ids", []):
		var pet: Dictionary = Config.pets.get(str(pet_id), {})
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 60)
		button.icon = ArtCatalog.pet_texture(str(pet_id), "main")
		button.add_theme_constant_override("icon_max_width", 52)
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s%s\n地图：%s · 战斗：%s" % [
			str(pet.get("name", pet_id)),
			"（当前）" if str(pet_id) == active_pet_id else "",
			str(pet.get("map_active", {}).get("id", "")),
			str(pet.get("battle_passive", {}).get("id", "")),
		]
		button.disabled = str(pet_id) == active_pet_id
		button.pressed.connect(_select_pet.bind(str(pet_id)))
		loadout_list.add_child(button)
	if profile.get("owned_pet_ids", []).is_empty():
		var empty_pet := Label.new()
		empty_pet.text = "尚未成功带出元精核心。"
		loadout_list.add_child(empty_pet)


func _build_warehouse(profile: Dictionary) -> void:
	var warehouse: Array = profile.get("warehouse", [])
	if warehouse.is_empty():
		var empty := Label.new()
		empty.text = "仓库为空。\n标准难度无需装备也可完成；宝藏与 Boss 可掉落装备。"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warehouse_list.add_child(empty)
		return
	for raw_entry in warehouse:
		var entry: Dictionary = raw_entry
		var equipment_id := str(entry.get("equipment_id", ""))
		var definition: Dictionary = Config.equipment.get(equipment_id, {})
		var panel := PanelContainer.new()
		var row := HBoxContainer.new()
		panel.add_child(row)
		row.add_child(_art_thumbnail(ArtCatalog.equipment_texture(equipment_id), 72.0))
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s · %s\n耐久 %d/%d%s · %s" % [
			str(definition.get("name", equipment_id)),
			str(MetaProfileScript.EQUIPMENT_SLOTS.get(str(definition.get("slot", "")), "未知槽")),
			int(entry.get("durability", 0)),
			int(entry.get("max_durability", 1)),
			" · 已投保" if bool(entry.get("insured", false)) else "",
			_format_effect(definition.get("effect", {})),
		]
		row.add_child(label)
		for action in [
			{"text": "装配", "callable": _equip_instance.bind(str(entry.instance_id)), "disabled": int(entry.durability) <= 0},
			{"text": "修理", "callable": _repair_instance.bind(str(entry.instance_id)), "disabled": int(entry.durability) >= int(entry.max_durability)},
			{"text": "投保", "callable": _insure_instance.bind(str(entry.instance_id)), "disabled": bool(entry.insured) or int(entry.durability) <= 0},
		]:
			var button := Button.new()
			button.custom_minimum_size = Vector2(78, 58)
			button.text = str(action.text)
			button.disabled = bool(action.disabled)
			button.pressed.connect(action.callable)
			row.add_child(button)
		warehouse_list.add_child(panel)


func _build_blueprints(profile: Dictionary) -> void:
	var blueprint_ids: Array = profile.get("blueprint_ids", [])
	if blueprint_ids.is_empty():
		var empty := Label.new()
		empty.text = "成功带出装备后解锁对应蓝图。"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blueprint_list.add_child(empty)
		return
	for equipment_id in blueprint_ids:
		var definition: Dictionary = Config.equipment.get(str(equipment_id), {})
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 70)
		button.icon = ArtCatalog.equipment_texture(str(equipment_id))
		button.add_theme_constant_override("icon_max_width", 56)
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "制造「%s」\n%s" % [
			str(definition.get("name", equipment_id)),
			_format_effect(definition.get("effect", {})),
		]
		button.pressed.connect(_craft_equipment.bind(str(equipment_id)))
		blueprint_list.add_child(button)


func _equip_instance(instance_id: String) -> void:
	var result := MetaProgression.equip_extraction_instance(instance_id)
	feedback_label.text = (
		"装备已装入%s。"
		% MetaProfileScript.EQUIPMENT_SLOTS.get(str(result.get("slot_id", "")), "槽位")
		if bool(result.get("equipped", false))
		else "装配失败：%s" % result.get("reason", "未知错误")
	)


func _unequip_slot(slot_id: String) -> void:
	feedback_label.text = (
		"已卸下%s。" % MetaProfileScript.EQUIPMENT_SLOTS.get(slot_id, slot_id)
		if MetaProgression.unequip_extraction_slot(slot_id)
		else "卸下失败。"
	)


func _repair_instance(instance_id: String) -> void:
	var result := MetaProgression.repair_extraction_instance(instance_id)
	feedback_label.text = (
		"修理完成，消耗%d回收信用。" % int(result.get("cost", 0))
		if bool(result.get("repaired", false))
		else "修理失败：%s" % result.get("reason", "未知错误")
	)


func _insure_instance(instance_id: String) -> void:
	var result := MetaProgression.insure_extraction_instance(instance_id)
	feedback_label.text = (
		"投保完成；下一次带出失败免除耐久损耗。"
		if bool(result.get("insured", false))
		else "投保失败：%s" % result.get("reason", "未知错误")
	)


func _craft_equipment(equipment_id: String) -> void:
	var result := MetaProgression.craft_extraction_equipment(equipment_id)
	feedback_label.text = (
		"蓝图制造完成：%s。" % Config.equipment.get(equipment_id, {}).get("name", equipment_id)
		if bool(result.get("crafted", false))
		else "制造失败：%s" % result.get("reason", "未知错误")
	)


func _select_pet(pet_id: String) -> void:
	feedback_label.text = (
		"元精配置已更新。"
		if MetaProgression.select_extraction_pet(pet_id)
		else "元精配置失败。"
	)


func _clear_list(container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()


func _art_thumbnail(texture: Texture2D, size: float) -> TextureRect:
	var thumbnail := TextureRect.new()
	thumbnail.custom_minimum_size = Vector2(size, size)
	thumbnail.texture = texture
	thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumbnail.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return thumbnail


func _format_effect(value: Variant) -> String:
	if value is not Dictionary or value.is_empty():
		return "无固定效果"
	var parts: PackedStringArray = []
	for effect_id in value:
		parts.append("%s %+d" % [str(effect_id), int(value[effect_id])])
	return "；".join(parts)
