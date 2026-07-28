extends Node
## 全局配置加载器：读取 JSON 数据并解析为自定义 Resource。

const GAME_CFG_PATH := "res://config/game.cfg"
const DATA_DIR := "res://data"

const MajorResourceScript := preload("res://src/resources/major_resource.gd")
const CardResourceScript := preload("res://src/resources/card_resource.gd")
const CardEffectScript := preload("res://src/resources/card_effect.gd")
const EnemyResourceScript := preload("res://src/resources/enemy_resource.gd")
const EventResourceScript := preload("res://src/resources/event_resource.gd")
const WorldResourceScript := preload("res://src/resources/world_resource.gd")

var _game_cfg: ConfigFile

## 专业 ID -> MajorResource
var majors: Dictionary = {}
## 卡牌 ID -> CardResource
var cards: Dictionary = {}
## 敌人 ID -> EnemyResource
var enemies: Dictionary = {}
## 事件 ID -> EventResource
var events: Dictionary = {}
## 世界 ID -> WorldResource
var worlds: Dictionary = {}
## 通用命名别名；迁移期间与 majors 指向同一份角色字典。
var characters: Dictionary = {}
## 搜打撤扩展目录；均保存为不可变原型 Dictionary，运行时必须复制后使用。
var map_templates: Dictionary = {}
var movement_patterns: Dictionary = {}
var items: Dictionary = {}
var equipment: Dictionary = {}
var pets: Dictionary = {}
var loot_tables: Dictionary = {}
var contracts: Dictionary = {}


func _ready() -> void:
	_load_game_cfg()
	_load_all_json_data()
	print("Config loaded. Worlds: %d, Characters: %d, Cards: %d, Enemies: %d, Events: %d, Extraction catalogs: %d" % [
		worlds.size(), characters.size(), cards.size(), enemies.size(), events.size(),
		map_templates.size() + movement_patterns.size() + items.size() + equipment.size() + pets.size() + loot_tables.size() + contracts.size(),
	])


func _load_game_cfg() -> void:
	_game_cfg = ConfigFile.new()
	var err := _game_cfg.load(GAME_CFG_PATH)
	if err != OK:
		push_error("无法加载游戏配置文件: %s" % GAME_CFG_PATH)


func get_game_value(section: String, key: String, default_value: Variant = null) -> Variant:
	return _game_cfg.get_value(section, key, default_value)


func _load_all_json_data() -> void:
	majors = _load_major_folder("%s/majors" % DATA_DIR)
	characters = majors
	cards = _load_card_folder("%s/cards" % DATA_DIR)
	enemies = _load_enemy_folder("%s/enemies" % DATA_DIR)
	events = _load_event_folder("%s/events" % DATA_DIR)
	worlds = _load_world_folder("%s/worlds" % DATA_DIR)
	map_templates = _load_catalog_folder("%s/maps" % DATA_DIR, "templates", ["name"])
	movement_patterns = _load_catalog_folder("%s/movement" % DATA_DIR, "movement_patterns", ["display_name", "path_mode"])
	items = _load_catalog_folder("%s/items" % DATA_DIR, "items", ["name", "category"])
	equipment = _load_catalog_folder("%s/equipment" % DATA_DIR, "equipment", ["name", "slot"])
	pets = _load_catalog_folder("%s/pets" % DATA_DIR, "pets", ["name", "map_active", "battle_passive"])
	loot_tables = _load_catalog_folder("%s/loot" % DATA_DIR, "loot_tables", ["entries"])
	contracts = _load_catalog_folder("%s/contracts" % DATA_DIR, "contracts", ["name", "type", "target"])
	_validate_world_references()
	_validate_extraction_references()


func _load_world_folder(folder_path: String) -> Dictionary:
	var result := {}
	for file_name in _list_json_files(folder_path):
		var data := _load_json_file("%s/%s" % [folder_path, file_name])
		if data.is_empty():
			continue
		var world = WorldResourceScript.new()
		world.load_from_dict(data)
		if not world.id.is_empty():
			result[world.id] = world
	return result


func _validate_world_references() -> void:
	for world in worlds.values():
		if world.availability == "available" and not world.is_playable():
			push_error("可用世界缺少角色或场景入口: %s" % world.id)
		for character_id in world.character_ids:
			if not characters.has(character_id):
				push_error("世界 %s 引用了未知角色: %s" % [world.id, character_id])
		for card_id in world.shared_card_ids:
			if not cards.has(card_id):
				push_error("世界 %s 引用了未知共享卡牌: %s" % [world.id, card_id])


func get_world(world_id: String) -> Resource:
	return worlds.get(world_id) as Resource


func get_character_world_id(character_id: String) -> String:
	for world_id in worlds:
		var world: Resource = worlds[world_id]
		if world.has_character(character_id):
			return str(world_id)
	return ""


func get_catalog_entry(catalog_name: String, entry_id: String) -> Dictionary:
	var catalog := _get_catalog(catalog_name)
	var entry = catalog.get(entry_id, {})
	return entry.duplicate(true) if entry is Dictionary else {}


func _load_major_folder(folder_path: String) -> Dictionary:
	var result := {}
	for file_name in _list_json_files(folder_path):
		var data := _load_json_file("%s/%s" % [folder_path, file_name])
		if data.is_empty():
			continue
		var major = MajorResourceScript.from_dict(data)
		if major.id != "":
			result[major.id] = major
	return result


func _load_card_folder(folder_path: String) -> Dictionary:
	var result := {}
	for file_name in _list_json_files(folder_path):
		var data := _load_json_file("%s/%s" % [folder_path, file_name])
		if data.is_empty():
			continue

		var card_list: Array = []
		if data.has("cards"):
			card_list = data["cards"]
		else:
			card_list.append(data)

		for card_dict in card_list:
			if card_dict is Dictionary:
				var card = CardResourceScript.from_dict(card_dict)
				if card.id != "":
					result[card.id] = card
	return result


func _load_enemy_folder(folder_path: String) -> Dictionary:
	var result := {}
	for file_name in _list_json_files(folder_path):
		var data := _load_json_file("%s/%s" % [folder_path, file_name])
		if data.is_empty():
			continue

		var enemy_list: Array = []
		if data.has("enemies"):
			enemy_list = data["enemies"]
		else:
			enemy_list.append(data)

		for enemy_dict in enemy_list:
			if enemy_dict is Dictionary:
				var enemy = EnemyResourceScript.from_dict(enemy_dict)
				if enemy.id != "":
					result[enemy.id] = enemy
	return result


func _load_event_folder(folder_path: String) -> Dictionary:
	var result := {}
	for file_name in _list_json_files(folder_path):
		var data := _load_json_file("%s/%s" % [folder_path, file_name])
		if data.is_empty():
			continue

		var event_list: Array = []
		if data.has("events"):
			event_list = data["events"]
		else:
			event_list.append(data)

		for event_dict in event_list:
			if event_dict is Dictionary:
				var event = EventResourceScript.from_dict(event_dict)
				if event.id != "":
					result[event.id] = event
	return result


func _load_catalog_folder(folder_path: String, collection_key: String, required_fields: Array[String]) -> Dictionary:
	var result := {}
	for file_name in _list_json_files(folder_path):
		var data := _load_json_file("%s/%s" % [folder_path, file_name])
		var records = data.get(collection_key, [])
		if records is not Array:
			push_error("目录 %s 的 %s 必须是数组" % [folder_path, collection_key])
			continue
		for raw_record in records:
			if raw_record is not Dictionary:
				continue
			var record: Dictionary = (raw_record as Dictionary).duplicate(true)
			var entry_id := str(record.get("id", "")).strip_edges()
			if entry_id.is_empty():
				push_error("目录 %s 存在缺少 ID 的记录" % folder_path)
				continue
			if result.has(entry_id):
				push_error("目录 %s 存在重复 ID: %s" % [folder_path, entry_id])
				continue
			var complete := true
			for field in required_fields:
				if not record.has(field):
					push_error("目录 %s 的 %s 缺少字段 %s" % [folder_path, entry_id, field])
					complete = false
			if complete:
				record["id"] = entry_id
				result[entry_id] = record
	return result


func _validate_extraction_references() -> void:
	var extraction_event_count := 0
	for event in events.values():
		if str(event.area) != "meme_extraction":
			continue
		extraction_event_count += 1
		if event.choices.size() != 2:
			push_error("模因远征事件 %s 必须提供两个明确选项" % event.id)
		for choice in event.choices:
			if (
				str(choice.get("id", "")).is_empty()
				or str(choice.get("label", "")).is_empty()
				or choice.get("effects", []) is not Array
			):
				push_error("模因远征事件 %s 的选项契约不完整" % event.id)
	if extraction_event_count != 10:
		push_error("模因远征事件数量必须为10，当前为%d" % extraction_event_count)
	for enemy in enemies.values():
		if not str(enemy.id).begins_with("mx_"):
			continue
		if str(enemy.map_behavior) not in ["guard", "chase", "patrol", "loot"]:
			push_error("模因远征敌人 %s 的地图行为非法: %s" % [enemy.id, enemy.map_behavior])
		if not movement_patterns.has(str(enemy.movement_pattern_id)):
			push_error("模因远征敌人 %s 引用了未知移动方式 %s" % [enemy.id, enemy.movement_pattern_id])
		if not loot_tables.has(str(enemy.loot_table_id)):
			push_error("模因远征敌人 %s 引用了未知掉落表 %s" % [enemy.id, enemy.loot_table_id])
	for item in items.values():
		var movement_pattern_id := str(item.get("movement_pattern_id", ""))
		if not movement_pattern_id.is_empty() and not movement_patterns.has(movement_pattern_id):
			push_error("道具 %s 引用了未知移动方式 %s" % [item.id, movement_pattern_id])
	for table in loot_tables.values():
		for raw_entry in table.get("entries", []):
			if raw_entry is not Dictionary:
				continue
			var catalog_name := str(raw_entry.get("catalog", ""))
			var entry_id := str(raw_entry.get("id", ""))
			if not _get_catalog(catalog_name).has(entry_id):
				push_error("掉落表 %s 引用了未知条目 %s/%s" % [table.id, catalog_name, entry_id])


func _get_catalog(catalog_name: String) -> Dictionary:
	match catalog_name:
		"maps": return map_templates
		"movement": return movement_patterns
		"items": return items
		"equipment": return equipment
		"pets": return pets
		"loot": return loot_tables
		"contracts": return contracts
	return {}


func _list_json_files(folder_path: String) -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(folder_path)
	if dir == null:
		push_error("无法打开数据目录: %s" % folder_path)
		return result

	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			result.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	return result


func _load_json_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("无法读取 JSON 文件: %s" % path)
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var err := json.parse(text)
	if err != OK:
		push_error("JSON 解析失败 %s: %s" % [path, json.get_error_message()])
		return {}
	return json.data as Dictionary
