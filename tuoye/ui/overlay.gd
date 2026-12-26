extends "res://ui/logbook.gd"
## 有弹窗时，主界面的按键与战斗时钟都冻结。关闭后返回原来的面板。
var inspected := ""


func paint() -> void:
	var mode: String = g.modal()
	if not mode.is_empty():
		draw_rect(FULL,Color("020812ce"))
		match mode:
			"ascent": ascent()
			"history": history()
			"report": report()
			"help": _help()
			"status": _status()
			"aid": _aid()
			"reunion":
				picture("map_"+Journey.WORLDS[s.world],FULL)
				shade(FULL,Color("070e1bb9"),Color("050b17ee"))
				_guest_choice(j.souvenir_guest(g.choice),true)
			"route": _route()
			"raid": _raid()
			"pause": _settings()
			"credits": _credits()
			"replace": _replace()
			"confirm","skip_edit": _confirm(mode)
			"gear": _gear()
			"deck","starter","remove","draw","discard","reserve","memory":
				picture("spoils",FULL)
				plaque(Rect2(53,83,1494,749),Color("0b1625bf"),HAIR,21)
				deck_edit(mode)
	if g.message_left > 0:
		plaque(Rect2(478,112,644,60),Color("0b1925fa"),GOLD)
		center(g.message,Rect2(493,113,614,58),23,HONEY,true)
	if g.arrive > 0:
		draw_rect(FULL,Color(0.015,0.026,0.045,g.arrive*0.46))


func _settings() -> void:
	plaque(Rect2(495,84,610,732),Color("0d1b2bfc"),GOLD,19)
	emblem(Vector2(800,145),1.2)
	txt("设置",523,192,38,MILK,555,MID,true)
	txt("v"+str(ProjectSettings.get_setting("application/config/version")),937,112,18,SILVER,133,END)
	var labels := ["音乐","音效","动态镜头","行动速度"]
	var keys := ["music","sound","motion","slow"]
	for i in 4:
		var y := 273+i*66
		txt(labels[i],568,y+9,23,SILVER,245)
		var flag: bool = g.profile.data.get(keys[i],false)
		var value := "开" if flag else "关"
		if i == 3: value = "舒缓  75%" if flag else "标准  100%"
		btn("toggle/"+keys[i],value,Rect2(833,y,197,51),"mint" if flag else "ink",true,22)
	draw_line(Vector2(566,555),Vector2(1032,555),HAIR)
	if not g.in_menu:
		btn("home","保存并回选角",Rect2(564,587,242,57))
		btn("help","玩法说明",Rect2(826,587,204,57))
		btn("ascent","进阶 %d    ·    查看本局规则" % s.level,Rect2(565,652,465,48),"bare",true,20)
	else:
		btn("help","玩法说明",Rect2(564,587,218,57))
		if not OS.has_feature("web"):
			btn("quit","退出游戏",Rect2(805,587,225,57))
		else:
			btn("full","切换全屏",Rect2(805,587,225,57))
		txt("单轮最高伤害   %d     ·     已通关旅人   %d / 3" % [g.profile.data.best,g.profile.data.wins.size()],550,660,20,SILVER,500,MID)
	btn("credits","曲目与授权",Rect2(564,714,206,62),"ink",true,21)
	btn("back","返回    〉",Rect2(791,714,239,62),"gold",true,25)


func _credits() -> void:
	plaque(Rect2(395,86,810,728),Color("0b1625fc"),GOLD,18)
	txt("曲目与授权",445,135,38,HONEY,710,MID,true)
	txt("作曲    PeriTune    /    peritune.com",455,197,22,MILK,690,MID)
	for i in Journey.WORLDS.size():
		var y := 261 + i*55
		var active: bool = g.mixer.world == i
		var tint := MINT if active else SILVER
		var world: String = Journey.PLACES[Journey.WORLDS[i]][0]
		txt("%02d     %s" % [i+1,world],495,y,23,tint,205,LEFT,active)
		txt(g.mixer.MUSIC[i][1],754,y,23,tint,240)
		if active:
			var state := "当前" if g.mixer.playing_world==i else ("加载中" if i in g.mixer.requests else "未播放")
			txt(state,995,y,21,MINT,120,END)
		draw_line(Vector2(490,y+42),Vector2(1110,y+42),Color("a6cbd52b"))
	txt("原曲循环版   ·   CC BY 4.0",450,609,21,MILK,700,MID)
	txt("https://creativecommons.org/licenses/by/4.0/",450,648,19,SILVER,700,MID)
	btn("back","返回设置",Rect2(673,711,255,61),"gold",true,23)


func _help() -> void:
	plaque(Rect2(168,82,1264,737),Color("0a1626fc"),GOLD,18)
	emblem(Vector2(262,164),1.18)
	txt("玩法说明",308,133,41,MILK,560,LEFT,true)
	btn("lesson","战斗教学",Rect2(937,136,218,53),"mint")
	btn("back","返回    Esc",Rect2(1183,136,175,53))
	var hero: String = LEADS[g.lead] if g.in_menu else s.hero
	var name_text: String = Book.HEROES[hero].name
	var ability: String = Book.HEROES[hero].rule
	var tips := [
		["出牌","每轮基础抽 5 张，获得 3 能量。\n点击敌人或按 Tab 切换目标。\n点击手牌或按数字键出牌。"],
		["行动","右键或 E 开始、暂停，WASD 移动。\n每轮 4 秒，出牌后可普攻和反击。\n敌人和普攻出手后按 F 换轮。"],
		["预警","命中判定看脚下的点。虚线追踪，金色虚线预判走向，实线锁定。紫色锁链可打断闪避。"],
		["闪避","行动中按空格，消耗 1 能量。下轮禁闪，少抽 1 张。闪避被打断也会休整。"],
		["震场","第 2、5、8…轮的全场攻击无法闪避。\nX 破招消耗 2 能量和 1 张攻击牌，每战限一次。"],
		[name_text,ability+"\n轮末弃手牌。出牌时每轮可重洗一次弃牌。"],
	]
	for i in tips.size():
		var x := 238+(i%2)*598
		var y := 240+(i/2)*167
		txt(tips[i][0],x,y,25,MINT if i%2==0 else HONEY,507,LEFT,true)
		lines(tips[i][1],Rect2(x,y+45,508,108),21,MILK,8)
	draw_line(Vector2(238,715),Vector2(1362,715),HAIR)
	txt("Q  求援    ·    开局 1 次随机求援，相逢可获得指定求援。至少需要 1 能量，每战限 1 次。",226,728,21,MINT,1150,MID,true)
	txt("共三幕，每幕 15 站后迎战首领。金币仅本局有效，遗物上限 3 件。",226,767,20,GOLD,1150,MID)


func _confirm(mode: String) -> void:
	plaque(Rect2(478,269,644,358),PANEL,GOLD,17)
	var fresh := mode == "confirm"
	var action: String = "启程" if fresh else "跳过"+{"upgrade":"强化","trim":"删牌","copy":"复制"}[s.phase]
	txt("开始新旅程？" if fresh else action+"？",535,322,38,MILK,530,MID,true)
	var desc := "当前旅程将记为放弃。" if fresh else "离开后无法返回。"
	txt(desc,526,410,23,SILVER,548,MID)
	btn("back","返回",Rect2(547,507,223,63))
	btn("yes",action,Rect2(819,506,225,65),"gold")


func _raid() -> void:
	var r := Rect2(385,175,830,548)
	plaque(r,Color("150f1afb"),BRICK,18,2)
	txt("抢店",449,225,42,MILK,720,MID,true)
	var hp: int = Foes.make("ajiu",0,s.act,"duel").hp
	txt("阿玖    /    %d 生命    ·    三连钱镖、截击、破闪" % hp,461,308,24,HONEY,680,MID)
	draw_line(Vector2(463,369),Vector2(1137,369),Color("764239"))
	txt("胜利    获得货架上剩余的卡牌和遗物",462,399,24,MILK,686,MID)
	txt("失败    生命降至 1，无法获得商品",462,450,24,MILK,686,MID)
	txt("无论胜负，本局所有市集关闭",462,512,26,BRICK,686,MID,true)
	btn("back","返回市集",Rect2(475,597,293,67),"ink",true,25)
	btn("duel","确认抢店",Rect2(833,597,293,67),"gold",true,25)


func _replace() -> void:
	plaque(Rect2(242,141,1116,616),PANEL,GOLD,19)
	var id: String = g.pending
	relic(id,Rect2(301,210,130,130))
	txt("装备「%s」" % Book.RELICS[id][0],472,209,38,HONEY,773,LEFT,true)
	txt(Book.RELICS[id][1],473,290,24,MILK,749)
	txt("替换遗物",300,380,24,SILVER,973)
	for i in s.relics.size():
		var key := "swap/"+str(i)
		var item: String = s.relics[i]
		var r := Rect2(300+338*i,446,318,173)
		plaque(r,INK,BRICK if hot(key) else HAIR)
		relic(item,Rect2(r.position+Vector2(15,14),Vector2(61,61)))
		txt(Book.RELICS[item][0],r.position.x+96,r.position.y+26,26,GOLD,197,LEFT,true)
		lines(Book.RELICS[item][1],Rect2(r.position+Vector2(16,82),Vector2(290,85)),18,MILK,6)
		area(key,r)
	btn("back","保留原装备",Rect2(687,659,226,61))


func _gear() -> void:
	var id: String = g.pending
	plaque(Rect2(480,201,640,498),PANEL,GOLD,14)
	relic(id,Rect2(728,253,144,144))
	txt(Book.RELICS[id][0],510,417,38,HONEY,580,MID,true)
	lines(Book.RELICS[id][1],Rect2(553,506,494,100),24,MILK,7)
	btn("back","返回",Rect2(698,607,204,56),"gold")


func _aid() -> void:
	var b := j.fight
	var sources := []
	for id in b.s.aid:
		if b.s.aid[id]>0: sources.append(id)
	var height := 268+sources.size()*136
	var top := (900-height)/2
	plaque(Rect2(320,top,960,height),Color("091625fc"),GOLD,20,2)
	emblem(Vector2(401,top+74),1.32)
	txt("求援",451,top+43,41,MILK,430,LEFT,true)
	var target := b.target()
	txt("目标  %s   ·   %d 血   %d 甲" % [target.name,target.hp,target.armor],795,top+59,22,HONEY,417,END,true)
	txt("当前能量 %d    ·    随机打出 1 张牌，按牌费扣能量" % b.s.energy,388,top+118,23,MILK,826)
	for i in sources.size():
		_aid_row(sources[i],i,top+169+136*i)
	var y := top+height-88
	txt("每战限 1 次    ·    次数跨幕保留    ·    不计出牌数",388,y+16,21,SILVER,573)
	btn("back","取消    Esc",Rect2(999,y,211,58),"ink",true,22)


func _aid_row(source: String, index: int, y: float) -> void:
	var key := "call/"+source
	var b := j.fight
	var random_guest := source=="random"
	var heroes := LEADS.duplicate() if random_guest else [source]
	heroes.erase(s.hero)
	var names := PackedStringArray()
	var pool := []
	for id in heroes:
		names.append(Book.HEROES[id].name)
		pool.append_array(b.aid_pool(id))
	var tint := GOLD if random_guest else MINT
	var r := Rect2(385,y,830,114)
	plaque(r,Color("1c3240") if hot(key) else Color("122335"),tint if hot(key) else Color(tint,0.53),11,2.1 if hot(key) else 1.3)
	var tag := Rect2(406,y+39,35,36)
	plaque(tag,INK,tint,5)
	center(str(index+1),tag,21,tint,true)
	for i in heroes.size():
		var size_px := 62 if random_guest else 82
		var box := Rect2(466+i*41,y+(13+i*26 if random_guest else 16),size_px,size_px)
		face(heroes[i],box)
		draw_rect(box,tint,false,1.3)
	var title: String = "随机求援" if random_guest else Book.HEROES[source].name
	var hint: String = "、".join(names)+"各 50%" if random_guest else Book.HEROES[source].specialty
	txt(title,592,y+14,28,tint,245,LEFT,true)
	txt("剩 %d 次" % b.s.aid[source],771,y+22,20,MILK,119)
	txt(hint,593,y+61,21,SILVER,351)
	txt("消耗 "+aid_cost(pool),903,y+37,24,MILK,242,END,true)
	txt("〉",1157,y+32,31,tint,47,MID,true)
	area(key,r)


func _status() -> void:
	var fight := j.fight.s
	plaque(Rect2(196,106,1208,688),Color("0b1727fc"),GOLD,19)
	txt("战斗状态",256,160,42,MILK,463,LEFT,true)
	btn("back","返回    Esc",Rect2(1162,160,177,55))
	draw_line(Vector2(257,247),Vector2(1341,247),HAIR)
	txt("本轮",255,273,27,MINT,495,LEFT,true)
	var buffs := PackedStringArray()
	for info in g.arena.marks(j.fight):
		buffs.append("%s  %s" % [info[1],info[2]])
	if j.fight.has("shuttle"): buffs.append("燕尾梭已触发" if fight.shuttled else "燕尾梭可用")
	if fight.unwound: buffs.append("本轮已拆线")
	if j.fight.has("mirror") and fight.round % 2 == 1: buffs.append("引魂镜可用" if fight.first_attack else "引魂镜已触发")
	if j.fight.has("clapper"): buffs.append("金钟舌存入  %d / 10" % fight.converted)
	txt("已打出 %d 张牌    ·    累计 %d 伤害" % [fight.acted,fight.round_hit],257,329,24,HONEY,487)
	for i in buffs.size():
		txt(buffs[i],257+(i%2)*244,380+(i/2)*38,22,MILK,226)
	txt("求援   Q",793,273,27,MINT,210,LEFT,true)
	txt("随机  × %d    /    共余 %d 次" % [fight.aid.random,j.fight.aid_left()],996,280,21,HONEY,341,END,true)
	var receipt: Dictionary = fight.aid_result
	if not receipt.is_empty():
		var note := "本场    %s · %s    花费 %d 能量" % [Book.HEROES[receipt.hero].name,Book.read(receipt.card).name,receipt.cost]
		txt(note,795,327,21,MILK,542)
		txt(g.arena.aid_effects(receipt),795,354,19,SILVER,542)
	var companions: Array = s.friends.duplicate()
	for id in fight.aid:
		if id!="random": companions.append(id)
	for i in companions.size():
		var id: String = companions[i]
		var f: Dictionary = Book.HEROES[id]
		var y := (330 if receipt.is_empty() else 389)+i*108
		var passive: bool = id in s.friends
		face(id,Rect2(796,y,78,78))
		var name_text: String = f.gift if passive else "承诺  × %d" % fight.aid[id]
		txt(f.name+"  ·  "+name_text,900,y-3,23,HONEY if passive else MINT,426,LEFT,true)
		lines(f.effect if passive else f.specialty,Rect2(900,y+32,432,73),20,MILK,4)
	draw_line(Vector2(257,618),Vector2(1341,618),HAIR)
	var caps: Array = Foes.LIMITS[fight.tier]
	txt("同场最多 %d 个敌人    ·    本场已召唤 %d / %d 次    ·    每轮最多 1 次" % [caps[0],fight.spawned,caps[1]],253,653,24,GOLD,1087,MID)
	var counter := "破招本场已用" if fight.broke else "破招本场可用 1 次"
	txt(counter,250,716,20,SILVER,1098,MID)


func _station(i: int, k: int) -> Vector2:
	var width: int = s.plan[i].size()
	var gap := minf(208,1350.0/(j.total_steps()-1))
	var x := 800+gap*(i-(j.total_steps()-1)*0.5)
	return Vector2(x,397+(k-(width-1)*0.5)*97)


func _route() -> void:
	plaque(Rect2(51,41,1498,818),Color("071423fb"),GOLD,17)
	var count := j.total_steps()
	var total := 0
	for row in s.plan: total += row.size()
	txt(j.place()[0]+"    /    本幕行程",104,75,38,MILK,640,LEFT,true)
	txt("第 %02d / %02d 站    ·    共 %d 处地点" % [s.step+1,count,total],747,85,25,HONEY,497,END,true)
	btn("back","返回    Esc",Rect2(1300,74,182,56))
	var options := j.choices()
	var current: String = options[clampi(g.choice,0,options.size()-1)].id
	var selected := "station/%d/%d" % [s.step,s.plan[s.step].find(current)]
	for k in [inspected,g.focus,g.hover]:
		if k.begins_with("station/"): selected = k
	var col := selected.get_slice("/",1).to_int()
	var lane := selected.get_slice("/",2).to_int()
	var state_color := Color("5a697b")
	var reachable := []
	for i in count:
		var here: bool = i==s.step
		var x := _station(i,0).x
		var row: Array = s.plan[i]
		var live := []
		if here:
			plaque(Rect2(x-36,157,72,448),Color("153331be"),Color("4fdbb866"),12)
		txt("%02d" % (i+1),x-33,164,21,MINT if here else SILVER,66,MID,true)
		for k in row.size():
			var id: String = row[k]
			var pos := _station(i,k)
			var path: bool = i<s.step and s.route[i]==id
			var possible := i==0
			if i>0:
				for a in s.plan[i-1].size():
					var prev: String = s.plan[i-1][a]
					if not Journey.Itinerary.linked(s.plan,i,prev,id): continue
					var on_route: bool = prev in reachable[i-1]
					if on_route: possible = true
					var chosen: bool = on_route and (path or here or (i==s.step+1 and prev==current))
					var color := Color("d5b177") if path else MINT
					if not chosen: color = Color("506172") if on_route and i>s.step else Color("253544")
					draw_line(_station(i-1,a),pos,color,3.2 if chosen else 1.5,true)
			if i<s.step: possible = path
			elif here: possible = j.choice_index(id)>=0
			elif id=="theatre" and ("shop" in s.route or "flank" in s.route): possible = false
			if possible: live.append(id)
		reachable.append(live)
	for i in count:
		for k in s.plan[i].size():
			var id: String = s.plan[i][k]
			var key := "station/%d/%d" % [i,k]
			var pos := _station(i,k)
			var active: bool = id in reachable[i]
			var visited: bool = i<s.step and active
			var accent: Color = g.travel._pin_color(id) if active else state_color
			var stamp := Rect2(pos-Vector2(24,24),Vector2(48,48))
			if key==selected: plaque(stamp.grow(7),Color("153b41"),MINT,10,2.4)
			var lit: bool = active and i==s.step
			plaque(stamp,MINT if lit else (HONEY if visited else INK),accent,8,2)
			center(g.travel.badge(id),stamp,25,INK if (lit or visited) else accent,true)
			area(key,stamp.grow(6))
	var id: String = s.plan[col][lane]
	var chosen := j.node(id)
	var enabled: bool = id in reachable[col]
	var can_go: bool = enabled and col==s.step
	var label := "现在可选" if can_go else ("已到访" if col<s.step else "后续站点")
	if not enabled: label = "已错过" if col<s.step else "无法到达"
	var color: Color = MINT if can_go else (g.travel._pin_color(id) if enabled else SILVER)
	draw_line(Vector2(107,623),Vector2(1493,623),HAIR,1.4)
	txt("第 %02d 站    /    %s" % [col+1,label],115,651,21,color,298,LEFT,true)
	txt(chosen.title,110,691,34,MILK,304,LEFT,true)
	txt(chosen.gain,446,672 if chosen.cost.is_empty() else 650,23,MILK,727,LEFT,true)
	if not chosen.cost.is_empty(): txt(chosen.cost,446,698,21,SILVER,727,LEFT)
	if can_go:
		btn("select_route/"+str(j.choice_index(id)),"下一站    〉",Rect2(1211,658,259,68),"gold")
	elif col>=s.step and id=="theatre" and enabled:
		txt("需击败守卫",1191,674,23,color,274,MID,true)
	txt("金色 已到访    ·    青色 可选    ·    灰色 无法到达",119,783,21,SILVER,1357,MID)
