extends RefCounted
## 每站自动保存。战斗只保存进入时的牌组和种子，读档回到同一场的开头。
const Journey := preload("res://core/journey.gd")
const Book := preload("res://core/catalog.gd")
const Record := preload("res://core/record.gd")
var path := "user://tuoye.save"
var data := {"run":{}, "wins":[], "sound":true, "motion":true, "music":true, "best":0, "slow":false, "level":0, "blocks":[]}
var web_storage: Variant = null
var history: Array = []
var last_closed: Dictionary = {}
var _from_backup := false


func read() -> void:
	if OS.has_feature("web"):
		# 普通网站没有宿主存档接口，读取可选属性后沿用浏览器的 user://。
		web_storage = JavaScriptBridge.get_interface("window").tuoyeProgress
	if web_storage != null:
		for value in [web_storage.current,web_storage.previous]:
			if value is String and value.length()>0 and value.length()<524288:
				if _load_data(Marshalls.base64_to_variant(value,false)):
					_from_backup = value != web_storage.current
					return
		return
	for file_name in [path, path + ".previous"]:
		if not FileAccess.file_exists(file_name): continue
		var file := FileAccess.open(file_name,FileAccess.READ)
		if file == null: continue
		if file.get_length()<8 or file.get_32()!=file.get_length()-4:
			file.close()
			continue
		file.seek(0)
		var state = file.get_var(false)
		file.close()
		if _load_data(state):
			_from_backup = file_name != path
			return


func _load_data(state: Variant) -> bool:
	if not state is Dictionary or not state.get("run") is Dictionary: return false
	var current := Journey.new()
	if not state.run.is_empty() and not current.restore(state.run): return false
	if not state.get("wins") is Array: return false
	for hero in state.wins:
		if not Book.HEROES.has(hero): return false
	for key in ["sound","motion","music","slow"]:
		if not state.get(key,data[key]) is bool: return false
	if not state.get("best",0) is int: return false
	if not Journey.Ascent.valid(state.get("level",0)): return false
	var entries = Record.unpack(state.get("blocks",[]))
	if entries==null: return false
	history = entries
	data.merge(state,true)
	data.run = current.s
	return true


func current_entry() -> Dictionary:
	var current := Journey.new()
	if data.run.is_empty() or not current.restore(data.run): return {}
	return Record.capture(current,"active")


func retire() -> void:
	var entry := current_entry()
	if entry.is_empty(): return
	entry.result = "retired"
	Record.append(history,data.blocks,entry)
	data.run = {}


func best_level(hero: String) -> int:
	var highest := 0 if hero in data.wins else -1
	for row in history:
		if row.hero==hero and row.result=="clear": highest = maxi(row.level,highest)
	return highest


func store(run: Journey = null) -> bool:
	if run != null and not run.s.is_empty():
		data.best = maxi(data.best, run.s.best)
		if run.s.phase == "clear" and run.s.hero not in data.wins:
			data.wins.append(run.s.hero)
		if run.s.phase in ["lost","clear"]:
			# 结算、回到首页、保存设置可多次抵达这里，同种子重开仍算新的一局。
			if not is_same(last_closed,run.s):
				Record.append(history,data.blocks,Record.capture(run,run.s.phase))
				last_closed = run.s
			data.run = {}
		else:
			data.run = run.checkpoint()
	if path.is_empty(): return true
	if web_storage != null:
		var encoded := Marshalls.variant_to_base64(data,false)
		if encoded.length()>=524288 or not web_storage.write(encoded,_from_backup): return false
		_from_backup = false
		return true
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null: return false
	file.store_var(data,false)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok: return false
	# 从备份恢复后的首次写入只替换损坏的主档，成功后再恢复正常轮换。
	if not _from_backup and FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,path + ".previous") != OK: return false
	if DirAccess.rename_absolute(path + ".new",path) != OK: return false
	_from_backup = false
	return true
