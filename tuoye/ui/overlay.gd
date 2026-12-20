extends "res://ui/stop.gd"
## 有弹窗时，主界面的按键与战斗时钟都冻结。关闭后返回原来的面板。
func paint() -> void:
	var mode: String = g.modal()
	if not mode.is_empty():
		draw_rect(FULL,Color("020812ce"))
		match mode:
			"help": _help()
			"status": _status()
			"route": _route()
			"pause": _settings()
			"credits": _credits()
			"replace": _replace()
			"confirm","skip_edit": _confirm(mode)
			"gear": _gear()
			"deck","starter","remove","draw","discard","reserve":
				plaque(Rect2(53,83,1494,749),Color("0c1625fa"),HAIR,21)
				deck_edit(mode)
	if g.message_left > 0:
		plaque(Rect2(478,112,644,60),Color("0b1925fa"),GOLD)
		center(g.message,Rect2(493,113,614,58),23,HONEY,true)
	if g.arrive > 0:
		draw_rect(FULL,Color(0.015,0.026,0.045,g.arrive*0.46))


func _settings() -> void:
	plaque(Rect2(495,84,610,732),Color("0d1b2bfc"),GOLD,19)
	emblem(Vector2(800,145),1.2)
	txt("旅 途 设 置",523,192,38,MILK,555,MID,true)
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
		txt("每站自动保存。战斗中离开，回来后从本场开头打。",542,662,19,SILVER,516,MID)
	else:
		btn("help","玩法说明",Rect2(564,587,218,57))
		if not OS.has_feature("web"):
			btn("quit","退出游戏",Rect2(805,587,225,57))
		else:
			btn("full","切换全屏",Rect2(805,587,225,57))
		txt("单轮最高伤害   %d     ·     已通关旅人   %d / 3" % [g.profile.data.best,g.profile.data.wins.size()],550,660,20,SILVER,500,MID)
	btn("credits","曲目与授权",Rect2(564,714,206,62),"ink",true,21)
	btn("back","返 回    〉",Rect2(791,714,239,62),"gold",true,25)


func _credits() -> void:
	plaque(Rect2(395,86,810,728),Color("0b1625fc"),GOLD,18)
	txt("随 行 曲 目",445,135,38,HONEY,710,MID,true)
	txt("作曲    PeriTune    /    peritune.com",455,197,22,MILK,690,MID)
	for i in Journey.WORLDS.size():
		var y := 261 + i*55
		var active: bool = g.mixer.world == i
		var tint := MINT if active else SILVER
		var world: String = Journey.PLACES[Journey.WORLDS[i]][0]
		txt("%02d     %s" % [i+1,world],495,y,23,tint,205,LEFT,active)
		txt(g.mixer.MUSIC[i][1],754,y,23,tint,240)
		if active: txt("当前",995,y,21,MINT,120,END)
		draw_line(Vector2(490,y+42),Vector2(1110,y+42),Color("a6cbd52b"))
	txt("原曲循环版   ·   CC BY 4.0",450,609,21,MILK,700,MID)
	txt("https://creativecommons.org/licenses/by/4.0/",450,648,19,SILVER,700,MID)
	btn("back","返回设置",Rect2(673,711,255,61),"gold",true,23)


func _help() -> void:
	plaque(Rect2(168,82,1264,737),Color("0a1626fc"),GOLD,18)
	emblem(Vector2(262,164),1.18)
	txt("夜 行 手 记",308,133,41,MILK,560,LEFT,true)
	btn("back","返回    Esc",Rect2(1183,136,175,53))
	var hero: String = LEADS[g.lead] if g.in_menu else s.hero
	var name_text: String = Book.HEROES[hero].name
	var ability: String = Book.HEROES[hero].rule
	var tips := [
		["01   每轮先停下想一想","每轮抽 5 张，得到 3 能量。点敌人或按 Tab 选目标，点手牌或按数字键出牌。移到牌上可预览结果。"],
		["02   右键开始行动","行动持续 4 秒。角色自动普攻一次，通常造成 4 伤害。你只管用 WASD 走位。再按右键可以停下补牌。"],
		["03   走出红区，留意紫区","脚下的小点决定是否受击。虚线区会追踪，实线表示已锁定。紫色锁链能打断闪避，提前走开或叠护甲。"],
		["04   空格闪避，每轮两次","第一次稳定，第二次有 80% 成功率。失手只滑出半程且不免伤。护甲先抵消伤害，通常到下一轮清空。"],
		["05   看清敌人下一招","召唤前击杀或打断施法者，可阻止增援。新敌人下一轮才行动。击败首领后，场上随从一起撤退。"],
		["06   "+name_text+"的打法",ability+"\n轮末弃掉手牌，抽空后重洗弃牌。"],
	]
	for i in tips.size():
		var x := 238+(i%2)*598
		var y := 240+(i/2)*167
		txt(tips[i][0],x,y,25,MINT if i%2==0 else HONEY,507,LEFT,true)
		lines(tips[i][1],Rect2(x,y+45,508,108),21,MILK,8)
	draw_line(Vector2(238,740),Vector2(1362,740),HAIR)
	txt("共三幕，每幕七站。金币只在本局有效，最多同时装备三件。通关解锁另一套起始牌组。",226,760,20,GOLD,1150,MID)


func _confirm(mode: String) -> void:
	plaque(Rect2(478,269,644,358),PANEL,GOLD,17)
	var fresh := mode == "confirm"
	txt("开始新旅程？" if fresh else "放弃这次机会？",535,322,38,MILK,530,MID,true)
	var desc := "上次未完成的旅程会被替换，通关记录保留。" if fresh else "离开后，本幕无法回到这个地点。"
	txt(desc,526,410,23,SILVER,548,MID)
	btn("back","返回",Rect2(547,507,223,63))
	btn("yes","启 程" if fresh else "离 开",Rect2(819,506,225,65),"gold")


func _replace() -> void:
	plaque(Rect2(242,141,1116,616),PANEL,GOLD,19)
	var id: String = g.pending
	relic(id,Rect2(301,210,130,130))
	txt("为「%s」腾出位置" % Book.RELICS[id][0],472,209,38,HONEY,773,LEFT,true)
	txt(Book.RELICS[id][1],473,290,24,MILK,749)
	txt("选择要卸下的装备，卸下后将失去它的效果。",300,386,21,SILVER,973)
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


func _status() -> void:
	var fight := j.fight.s
	plaque(Rect2(196,106,1208,688),Color("0b1727fc"),GOLD,19)
	txt("战 斗 状 态",256,160,42,MILK,463,LEFT,true)
	btn("back","返回    Esc",Rect2(1162,160,177,55))
	draw_line(Vector2(257,247),Vector2(1341,247),HAIR)
	txt("这一轮",255,273,27,MINT,495,LEFT,true)
	var buffs := PackedStringArray()
	if fight.bonus: buffs.append("每击伤害 +%d" % fight.bonus)
	if fight.bobbin: buffs.append("每次出牌缠 %d 根线" % fight.bobbin)
	if fight.echo: buffs.append("下张攻击牌额外打 %d 次" % fight.echo)
	if fight.parry: buffs.append("反弹所挡伤害 × %d" % fight.parry)
	if fight.carry: buffs.append("剩余护甲保留到下一轮")
	if fight.oil: buffs.append("每轮开始点 %d 盏灯" % fight.oil)
	if fight.bank: buffs.append("下轮额外获得 %d 能量" % fight.bank)
	if buffs.is_empty(): buffs.append("没有额外的卡牌效果")
	txt("已打出 %d 张牌    ·    累计 %d 伤害" % [fight.acted,fight.round_hit],257,329,24,HONEY,487)
	lines("\n".join(buffs),Rect2(257,386,456,220),23,MILK,10)
	txt("本局援助",793,273,27,MINT,528,LEFT,true)
	if s.friends.is_empty(): txt("路上遇见其他旅人时，可以获得帮助。",796,334,22,SILVER,540)
	for i in s.friends.size():
		var f: Dictionary = Book.HEROES[s.friends[i]]
		var y: int = 329+i*119
		face(s.friends[i],Rect2(796,y,78,78))
		txt(f.name+"  ·  "+f.gift,900,y-3,23,HONEY,426,LEFT,true)
		lines(f.effect,Rect2(900,y+34,432,80),21,MILK,5)
	draw_line(Vector2(257,618),Vector2(1341,618),HAIR)
	var caps: Array = Foes.LIMITS[fight.tier]
	txt("同场最多 %d 个敌人    ·    本场已召唤 %d / %d 次    ·    每轮最多 1 次" % [caps[0],fight.spawned,caps[1]],253,653,24,GOLD,1087,MID)
	txt("点击左上角的装备可查看效果。关掉此页后战斗会恢复到之前的状态。",250,716,20,SILVER,1098,MID)


func _route() -> void:
	var p := j.place()
	var stops := [
		[p[1],"打赢第一场，开始选牌。"],
		[p[2]+"　或　阿玖市集","打赢守卫可以过桥。逛市集能买牌、买装备或删牌。"],
		[p[3]+"　或　铁匠铺","过桥复制一张牌，或留在铁匠铺强化一张。"],
		[p[4],"击退伏击，再选一张牌。"],
		[p[5]+"　或　篝火营地","接受旅人的帮助，或在篝火旁回血、删牌。"],
		["巡夜队　或　挑战精英","挑战精英可以多得一件装备。"],
		[p[6]+"　·　"+Foes.MONSTERS[j.boss_id()][0],Foes.TIPS[j.boss_id()]],
	]
	var visited := {"start":p[1],"nest":p[2],"shop":"阿玖市集","theatre":p[3],"forge":"铁匠铺",
		"cross":p[4],"shrine":p[5],"camp":"篝火营地","gate":"巡夜队","risk":"挑战精英"}
	if "shop" in s.route:
		stops[2] = ["铁匠铺","市集已收摊，没赶上长桥。可免费强化一张牌。"]
	plaque(Rect2(126,73,1348,752),Color("091725fc"),GOLD,17)
	txt(p[0]+"   /   本幕行程",209,126,40,MILK,971,LEFT,true)
	btn("back","返回    Esc",Rect2(1212,128,176,57))
	draw_line(Vector2(222,258),Vector2(222,710),Color("705d49"),2)
	for i in stops.size():
		var y: int = 233+i*75
		var past: bool = i<s.step
		var here: bool = i==s.step
		var color := MINT if here else (Color("91a0ae") if past else HONEY)
		if here: plaque(Rect2(182,y-11,1230,66),Color("123432f5"),MINT,9)
		diamond(Vector2(222,y+22),8,color)
		txt("已走过" if past else ("下一站" if here else "第 %d 站" % (i+1)),259,y+6,22,color,113,LEFT,true)
		txt(visited[s.route[i]] if past else stops[i][0],395,y+3,25,color,349,LEFT,true)
		txt("已完成" if past else stops[i][1],764,y+6,21,SILVER if not here else MILK,604)
	txt("每站只可停一次。首领战前可以花 %d 金指定一张起手牌。" % Journey.RESERVE_COST,202,759,21,GOLD,1196,MID)
