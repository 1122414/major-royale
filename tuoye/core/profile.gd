extends RefCounted
## 每站自动保存。战斗只保存进入时的牌组和种子，读档回到同一场的开头。
const Journey := preload("res://core/journey.gd")
const Book := preload("res://core/catalog.gd")
var path := "user://tuoye.save"
var data := {"run":{}, "wins":[], "sound":true, "motion":true, "music":true, "best":0, "slow":false}


func read() -> void:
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
		if not state is Dictionary or not state.get("run") is Dictionary: continue
		if not state.run.is_empty() and not Journey.new().restore(state.run): continue
		if not state.get("wins") is Array: continue
		var valid := true
		for hero in state.wins:
			if not Book.HEROES.has(hero): valid = false
		for key in ["sound","motion","music","slow"]:
			if not state.get(key,data[key]) is bool: valid = false
		if not state.get("best",0) is int: valid = false
		if not valid: continue
		data.merge(state,true)
		return


func store(run: Journey = null) -> bool:
	if run != null and not run.s.is_empty():
		data.best = maxi(data.best, run.s.best)
		if run.s.phase == "clear" and run.s.hero not in data.wins:
			data.wins.append(run.s.hero)
		data.run = {} if run.s.phase in ["lost","clear"] else run.s.duplicate(true)
	if path.is_empty(): return true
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
