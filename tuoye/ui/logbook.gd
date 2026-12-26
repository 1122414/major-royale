extends "res://ui/stop.gd"
## 进阶选择、历史目录和单局详情。战绩牌组只读，与正在进行的构筑分开。
const Record := preload("res://core/record.gd")
const Ascent := Journey.Ascent
const ROWS := 6
const TINT := {"clear":GOLD,"lost":Color("ff967e"),"retired":SILVER,"active":MINT}
var ongoing := {}
var book_page := 0
var cleared := 0


func ascent() -> void:
	var level: int = g.selected_level
	var hero: String = LEADS[g.lead] if g.in_menu else s.hero
	var accent := MINT if level==0 else (GOLD if level<7 else Color("ff9975"))
	var left := Rect2(60,50,480,800)
	var right := Rect2(536,50,1004,800)
	plaque(left.grow(1),INK,GOLD,16)
	poly_image(hero,Rect2(-34,50,642,803),clipped(left,16))
	shade(Rect2(61,275,479,358),Color("06132000"),Color("061320fe"))
	plaque(Rect2(61,622,488,227),Color("061320fe"),CLEAR,14)
	plaque(right,Color("091725fe"),HAIR,15)
	var best: int = g.profile.best_level(hero)
	var hero_title: String = Book.HEROES[hero].name
	txt(hero_title+"    /    "+("最高通关  进阶 %d" % best if best>=0 else "尚未通关"),97,544,23,MILK,397,LEFT,true,5)
	txt("进阶  %02d" % level,93,605,45,accent,220,LEFT,true,4)
	txt(Ascent.RULES[level][0],314,600,51,MILK,176,END,true,5)
	draw_line(Vector2(99,684),Vector2(489,684),Color(accent,0.7),1.4)
	var text := "适合首次启程，暂不附加挑战。" if level==0 else "累计生效 %d 项，含此前各层规则。" % level
	txt(text,99,705,22,accent,391,LEFT,true)
	txt("选择只影响新旅程，继续时保留原进阶。" if g.in_menu else "此行进阶已确定，下一局可重新选择。",99,755,20,SILVER,395)
	txt("选择进阶" if g.in_menu else "本局进阶",592,82,38,MILK,299,LEFT,true)
	txt("0–10 全部开放    /    点击任一层查看累积效果" if g.in_menu else "亮起的规则已生效",875,99,21,SILVER,595,END)
	for i in Ascent.RULES.size():
		var key := "level/"+str(i)
		var active: bool = i<=level and i>0
		var chosen: bool = i==level
		var r := Rect2(582,155+52*i,909,49)
		var color := accent if active or chosen else Color("a1b2c4")
		if chosen or hot(key):
			plaque(r,Color("243338"),accent if chosen else SILVER,6.0,1.7)
		else:
			draw_line(r.position+Vector2(9,50),r.end+Vector2(-9,1),Color("293442"))
		var pos := r.position+Vector2(31,24)
		if chosen: diamond(pos,21,accent)
		center("%02d" % i,Rect2(pos-Vector2(19,18),Vector2(38,36)),18,INK if chosen else color,true)
		txt(Ascent.RULES[i][0],r.position.x+79,r.position.y+9,23,color,106,LEFT,true)
		txt(Ascent.RULES[i][1],r.position.x+194,r.position.y+10,22,MILK if active or chosen else color,638)
		if active or chosen:
			diamond(r.position+Vector2(872,24),6,accent,1.45)
		if g.in_menu: area(key,r)
	if g.in_menu:
		btn("back","取消    Esc",Rect2(924,758,218,62))
		btn("apply_level","选定进阶  %d    〉" % level,Rect2(1171,754,307,69),"gold",true,25)
	else:
		btn("back","返回    Esc",Rect2(1214,758,257,62),"gold")


func open_book() -> void:
	book_page = 0
	ongoing = g.profile.current_entry()
	cleared = 0
	for row in g.profile.history:
		if row.result=="clear": cleared += 1


func entry_at(index: int) -> Dictionary:
	if not ongoing.is_empty():
		if index==0: return ongoing
		index -= 1
	var k: int = g.profile.history.size()-1-index
	return {} if k<0 or k>=g.profile.history.size() else g.profile.history[k]


func history() -> void:
	var count: int = g.profile.history.size()
	var total := count+int(not ongoing.is_empty())
	var pages := maxi(1,ceili(float(total)/ROWS))
	book_page = clampi(book_page,0,pages-1)
	plaque(Rect2(50,47,1500,808),Color("071522fc"),GOLD,16)
	emblem(Vector2(130,116),1.2)
	txt("旅 程 记 录",173,84,41,MILK,371,LEFT,true)
	txt("已结束  %d 局       通关  %d 局" % [count,cleared],646,105,23,GOLD,571,END,true)
	btn("back","返回    Esc",Rect2(1284,87,184,57))
	if total==0:
		var base := Rect2(102,199,1396,490)
		poly_image("map_deer",Rect2(102,113,1396,785),clipped(base,16),Color("9898ab"))
		shade(base,Color("05111b22"),Color("041121fc"))
		emblem(Vector2(800,431),1.46)
		txt("还没有旅程记录",216,507,40,MILK,1168,MID,true)
		txt("启程后可在这里查看进度。旅程结束时会留下战绩和牌组。",214,589,24,HONEY,1172,MID)
		txt("旧版只保存通关角色和最高伤害，早期对局没有逐局记录。",212,748,21,SILVER,1176,MID)
		return
	for item in [["旅人",179,118],["结果",309,107],["进阶",443,94],["到达地点",573,287],
			["打出牌数",878,122],["牌组张数",1014,113],["用时",1151,111],["结束时间",1275,190]]:
		txt(item[0],item[1],180,20,SILVER,item[2],MID)
	var start := book_page*ROWS
	for i in mini(ROWS,total-start):
		var entry := entry_at(start+i)
		var key := "record/"+str(start+i)
		var box := Rect2(99,221+85*i,1402,76)
		var y := box.position.y
		var color: Color = TINT[entry.result]
		var leg: Dictionary = entry.legs.back()
		var place: String = Journey.PLACES[Journey.WORLDS[leg.world]][0]
		var over := hot(key)
		plaque(box,Color("15363a") if over else Color("102134"),MINT if over else Color("354454"),7)
		draw_rect(Rect2(99,y+10,4,56),color)
		face(entry.hero,Rect2(116,y+8,60,60))
		txt(Book.HEROES[entry.hero].name,179,y+20,24,MILK,118,MID,true)
		center(Record.RESULTS[entry.result],Rect2(309,y+4,107,68),24,color,true)
		txt("%02d" % entry.level,443,y+18,26,GOLD,94,MID,true)
		txt(place,570,y+20,23,MILK,159,END,true)
		txt("待出发" if leg.places.is_empty() else "%02d / %02d" % [leg.places.size(),leg.size],748,y+23,19,color,107,LEFT)
		txt(str(entry.played),878,y+19,24,HONEY,122,MID,true)
		txt(str(entry.deck.size()),1014,y+19,24,MILK,113,MID)
		txt(Record.duration(entry.seconds),1151,y+20,22,MILK,111,MID,true)
		txt(entry.date if entry.result!="active" else "仍可继续",1275,y+23,18,MINT if entry.result=="active" else SILVER,190,MID)
		center("〉",Rect2(1468,y+3,34,70),22,GOLD if over else SILVER,true)
		area(key,box)
	txt("选择一局查看实际路线、遗物和牌组。",107,777,21,SILVER,780)
	if pages>1:
		btn("prev","上一页",Rect2(1039,757,153,59),"ink",book_page>0)
		txt("%d / %d" % [book_page+1,pages],1205,771,23,HONEY,118,MID,true)
		btn("next","下一页",Rect2(1340,757,153,59),"ink",book_page<pages-1)


func report() -> void:
	var e: Dictionary = g.viewed
	var accent: Color = TINT[e.result]
	var last: Dictionary = e.legs.back()
	var title: String = Journey.PLACES[Journey.WORLDS[last.world]][0]
	var art := Rect2(51,48,444,804)
	plaque(art.grow(2),INK,GOLD,16)
	poly_image(e.hero,Rect2(-11,48,642,803),clipped(art,16))
	shade(Rect2(52,233,442,404),Color("04111f00"),Color("04111ffe"))
	plaque(Rect2(52,625,445,227),Color("04111ffe"),CLEAR,13)
	txt(Record.RESULTS[e.result],91,457,66,accent,346,LEFT,true,6)
	txt("%s   /   进阶 %d" % [Book.HEROES[e.hero].name,e.level],95,556,29,MILK,337,LEFT,true,5)
	var stop_text := "待出发" if last.places.is_empty() else "%02d / %02d" % [last.places.size(),last.size]
	txt("%s    ·    %s" % [title,stop_text],95,616,24,HONEY,351,LEFT,true)
	var text := "已穿过三座兽城。"
	if e.result=="lost": text = "败于 "+e.cause
	elif e.result=="retired": text = "开始新旅程时放弃。"
	elif e.result=="active": text = "可从首页继续。"
	txt(text,95,667,22,SILVER,354)
	txt("旅程编号   %d" % e.seed,95,745,20,SILVER,359)
	txt(e.date if e.result!="active" else "旅程进行中",95,785,20,SILVER,359)
	plaque(Rect2(492,47,1057,806),Color("081727fd"),HAIR,15)
	txt("本 局 战 绩",548,83,36,MILK,390,LEFT,true)
	btn("back","返回    Esc",Rect2(1292,81,189,58))
	var metrics := [["打出牌数",e.played],["牌组张数",e.deck.size()],["旅程用时",Record.duration(e.seconds)],["战斗胜利",e.kills],
		["经历回合",e.turns],["单轮最高伤害",e.best],["避开攻击",e.avoided],["打断行动",e.stops]]
	for i in metrics.size():
		var x := 548+i%4*242
		var y := 166+i/4*94
		txt(metrics[i][0],x,y,19,SILVER,207)
		txt(str(metrics[i][1]),x,y+26,31,HONEY if i<3 else MILK,216,LEFT,true)
	draw_line(Vector2(548,353),Vector2(1481,353),HAIR,1.2)
	txt("实际路线",548,369,24,MINT,217,LEFT,true)
	txt("余 %d 金     ·     生命 %d / %d" % [e.gold,e.hp,Book.HEROES[e.hero].hp],901,375,20,SILVER,579,END)
	for i in e.legs.size():
		var leg: Dictionary = e.legs[i]
		var y: int = 422+i*78
		var name_text: String = Journey.PLACES[Journey.WORLDS[leg.world]][0]
		diamond(Vector2(557,y+15),5,accent)
		txt(name_text,576,y,21,MILK,133,LEFT,true)
		if leg.places.is_empty():
			txt("旧档只记录了换乘地点" if i<e.legs.size()-1 else "尚未走到第一站",722,y,19,SILVER,747)
		for k in 2:
			var stations: Array = leg.places.slice(k*8,k*8+8)
			txt(" · ".join(stations),722,y+k*29,19,SILVER,759)
	draw_line(Vector2(548,657),Vector2(1481,657),Color("685842"))
	txt("遗物",548,686,21,GOLD,90,LEFT,true)
	if e.relics.is_empty(): txt("本局没有装备遗物",639,686,20,SILVER,508)
	for i in e.relics.size():
		var r := Rect2(630+i*245,670,53,53)
		relic(e.relics[i],r)
		txt(Book.RELICS[e.relics[i]][0],r.end.x+9,686,20,MILK,164)
	var companions := PackedStringArray()
	for hero in e.friends: companions.append(Book.HEROES[hero].name+"·"+Book.HEROES[hero].gift)
	for hero in e.get("aid",{}):
		if hero!="random": companions.append("%s·承诺余%d" % [Book.HEROES[hero].name,e.aid[hero]])
	var label := "同行    "+("独行" if companions.is_empty() else "、".join(companions))
	if e.has("aid") and e.aid.random==0: label += "    /    已用随机求援"
	if e.merchant in ["won","lost"]: label += "     /     "+("击败阿玖" if e.merchant=="won" else "败给阿玖")
	txt(label,548,770,21,SILVER,567)
	btn("memory","查看牌组   %d 张    〉" % e.deck.size(),Rect2(1174,750,303,66),"gold",true,24)
