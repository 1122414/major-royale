class_name ExtractionSaveStore
extends RefCounted
## 模因远征独立原子存档。路径与 legacy run_save 完全隔离。

const DEFAULT_SAVE_PATH := "user://meme_extraction_run.json"
const DEFAULT_BACKUP_PATH := "user://meme_extraction_run.backup.json"
const DEFAULT_TEMP_PATH := "user://meme_extraction_run.tmp.json"
const ExtractionRunStateScript := preload("res://src/logic/extraction/extraction_run_state.gd")

var save_path: String
var backup_path: String
var temp_path: String


func _init(
	custom_save_path: String = DEFAULT_SAVE_PATH,
	custom_backup_path: String = DEFAULT_BACKUP_PATH,
	custom_temp_path: String = DEFAULT_TEMP_PATH
) -> void:
	save_path = custom_save_path
	backup_path = custom_backup_path
	temp_path = custom_temp_path


func has_valid_save() -> bool:
	return load_state() != null


func save_state(state: Variant) -> bool:
	if state == null or not state.validate():
		return false
	var absolute_save := ProjectSettings.globalize_path(save_path)
	var absolute_backup := ProjectSettings.globalize_path(backup_path)
	var absolute_temp := ProjectSettings.globalize_path(temp_path)
	var dir_error := DirAccess.make_dir_recursive_absolute(absolute_save.get_base_dir())
	if dir_error != OK:
		return false
	var file := FileAccess.open(absolute_temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(state.to_dict()))
	file.close()
	if FileAccess.file_exists(absolute_backup):
		DirAccess.remove_absolute(absolute_backup)
	if FileAccess.file_exists(absolute_save):
		if DirAccess.rename_absolute(absolute_save, absolute_backup) != OK:
			DirAccess.remove_absolute(absolute_temp)
			return false
	if DirAccess.rename_absolute(absolute_temp, absolute_save) != OK:
		if FileAccess.file_exists(absolute_backup) and not FileAccess.file_exists(absolute_save):
			DirAccess.rename_absolute(absolute_backup, absolute_save)
		return false
	return true


func load_state() -> Variant:
	for path in [save_path, backup_path]:
		var state: Variant = _read_state(path)
		if state != null:
			return state
	return null


func clear() -> void:
	for path in [save_path, backup_path, temp_path]:
		var absolute_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute_path):
			DirAccess.remove_absolute(absolute_path)


func _read_state(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or json.data is not Dictionary:
		return null
	return ExtractionRunStateScript.from_dict(json.data)
