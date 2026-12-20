extends RefCounted
## 每站自动保存。战斗只保存进入时的牌组和种子，读档回到同一场的开头。
const Journey := preload("res://core/journey.gd")
const Book := preload("res://core/catalog.gd")
var path := "user://tuoye.save"
var data := {"run":{}, "wins":[], "sound":true, "motion":true, "music":true, "best":0, "slow":false}
var web_storage: Variant = null


func read() -> void:
	if OS.has_feature("web"):
		# 普通网站没有宿主存档接口，读取可选属性后沿用浏览器的 user://。
		web_storage = JavaScriptBridge.get_interface("window").tuoyeProgress
	if web_storage != null:
		for value in [web_storage.current,web_storage.previous]:
			if value is String and value.length()>0 and value.length()<524288:
				if _load_data(Marshalls.base64_to_variant(value,false)): return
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
		if _load_data(state): return


func _load_data(state: Variant) -> bool:
	if not state is Dictionary or not state.get("run") is Dictionary: return false
	if not state.run.is_empty() and not Journey.new().restore(state.run): return false
	if not state.get("wins") is Array: return false
	for hero in state.wins:
		if not Book.HEROES.has(hero): return false
	for key in ["sound","motion","music","slow"]:
		if not state.get(key,data[key]) is bool: return false
	if not state.get("best",0) is int: return false
	data.merge(state,true)
	return true


func store(run: Journey = null) -> bool:
	if run != null and not run.s.is_empty():
		data.best = maxi(data.best, run.s.best)
		if run.s.phase == "clear" and run.s.hero not in data.wins:
			data.wins.append(run.s.hero)
		data.run = {} if run.s.phase in ["lost","clear"] else run.s.duplicate(true)
	if path.is_empty(): return true
	if web_storage != null:
		return web_storage.write(Marshalls.variant_to_base64(data,false))
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null: return false
	file.store_var(data,false)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok: return false
	if FileAccess.file_exists(path):
		if DirAccess.rename_absolute(path,path + ".previous") != OK: return false
	return DirAccess.rename_absolute(path + ".new",path) == OK
