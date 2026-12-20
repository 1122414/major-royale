extends SceneTree
const Profile := preload("res://core/profile.gd")
const Journey := preload("res://core/journey.gd")
const Record := Profile.Record
var checks := 0
var failures := 0


func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures<=9: printerr("FAIL ",name)


func _initialize() -> void:
	var p := Profile.new()
	p.path = OS.get_cache_dir().path_join("tuoye-journal-%d.save" % OS.get_process_id())
	var j := Journey.new()
	j.begin("fei",191038,0,false,10)
	j.s.time = 3722.3
	check(j.travel(0) and j.fight.play(0) and j.fight.play(0),"真实打出两张牌")
	p.data.level = 10
	check(p.store(j) and p.store(j),"连续保存进行中战斗")
	check(p.current_entry().played==2 and p.history.is_empty() and j.s.played==0,"未结算战斗存盘不重复计数")
	var fresh := Profile.new()
	fresh.path = p.path
	fresh.read()
	check(fresh.data.run==p.data.run and fresh.data.level==10 and fresh.history.is_empty(),"持久化当前战斗与选项")
	check(j.restore(fresh.data.run) and j.s.played==2 and j.fight.s.played==0,"重打保留此前实绩")
	check(j.fight.play(0),"再次出牌")
	j.fight.s.hp = 1
	j.fight._execute(j.fight.s.foes[1])
	check(j.resolve() and j.s.phase=="lost","真实敌方致死")
	check(fresh.store(j) and fresh.store(j) and fresh.store() and fresh.history.size()==1,"重复结算同一场只归档一次")
	var item: Dictionary = fresh.history.back()
	check(item.result=="lost" and item.played==3 and item.deck.size()==10 and item.seconds==3722 and item.level==10,"出牌、总牌数、时长与进阶")
	check(item.legs[0].world==0 and item.legs[0].places==["鹿尾渡口"] and item.cause.contains("横扫"),"失败地图、位置和来源")
	check(Record.duration(3722)=="1:02:02" and Record.duration(9)=="00:09","跨小时与秒表")
	p.read()
	check(p.history==fresh.history and p.data.run.is_empty() and p.best_level("fei")==-1,"磁盘回读终局")
	for i in 2:
		j.begin("fei",191038,0,false,10-i)
		j.s.act = 2
		j.s.world = 5
		j.s.legs = [{"world":0,"size":16,"places":["鹿尾渡口"]},{"world":2,"size":16,"places":["霜关渡"]}]
		j._make_plan()
		check(preload("res://tests/paths.gd").reach(j,"boss") and j.travel(0),"从可达路线进入首领")
		j.fight.s.phase = "win"
		check(j.resolve() and j.s.phase=="clear" and p.store(j) and p.store(j),"归档通关")
		check(p.history.back().legs.size()==3 and p.history.back().legs[2].places.size()==16 and p.history.back().legs[2].places.back()=="织梦天台","最后一击包含第三幕首领")
	check(p.history.size()==3 and p.best_level("fei")==10 and p.data.wins==["fei"],"同种子重试单独记，最高难度不回退")
	var frozen: Array = p.history[2].deck.duplicate()
	j.s.deck.pop_back()
	check(p.history[2].deck==frozen,"牌组历史快照独立")
	j.begin("duo",55,1,false,5)
	check(p.store(j) and p.current_entry().legs[0].places.is_empty(),"启程后未进站也能查看")
	p.retire()
	p.retire()
	check(p.history.size()==4 and p.history[3].result=="retired" and p.data.run.is_empty(),"确认覆盖形成一次放弃")
	check(p.store() and p.store(),"保存主副本")
	var malformed := p.data.duplicate(true)
	var fake: Dictionary = p.history[0].duplicate(true)
	fake.deck[0] = "bad"
	malformed.blocks = [var_to_bytes([fake]).compress(FileAccess.COMPRESSION_DEFLATE)]
	check(not Profile.new()._load_data(malformed),"拒绝未知战绩卡牌")
	var file := FileAccess.open(p.path,FileAccess.WRITE)
	file.store_var(malformed,false)
	file.close()
	fresh = Profile.new()
	fresh.path = p.path
	fresh.read()
	check(fresh.history==p.history,"结构损坏回退上一档")
	var legacy := j.s.duplicate(true)
	legacy.version = 2
	legacy.plan = Journey.CLASSIC.duplicate(true)
	for k in ["legs","boon","level"]: legacy.erase(k)
	var old := Profile.new()
	check(old._load_data({"run":legacy,"wins":["duo"],"best":42}),"旧版存档升级")
	check(old.data.run.level==0 and old.current_entry().level==0 and old.history.is_empty() and old.data.best==42 and old.data.wins==["duo"],"旧进度不虚构已结束对局")
	var bulk := Profile.new()
	bulk.path = ""
	for k in 1024:
		var entry := item.duplicate(true)
		entry.seed = 100000+k
		entry.played = 100+k
		entry.seconds = 42*k
		entry.deck.append(["chime","guard+","cut","night"][k%4])
		Record.append(bulk.history,bulk.data.blocks,entry)
	var payload := Marshalls.variant_to_base64(bulk.data,false)
	var history := Profile.new()
	check(history._load_data(Marshalls.base64_to_variant(payload,false)) and history.history==bulk.history,"1024 局二进制、网页编码和多块顺序")
	check(bulk.data.blocks.size()==16 and payload.length()<524288,"长记录分块与私有网页容量")
	for suffix in ["",".previous"]:
		if FileAccess.file_exists(p.path+suffix): DirAccess.remove_absolute(p.path+suffix)
	print("RECORDS checks=%d entries=%d chars=%d failures=%d" % [checks,bulk.history.size(),payload.length(),failures])
	quit(int(failures>0))
