extends "res://ui/ink.gd"
## 所有非战斗的停留点。费用与收益由 Journey 决定。

func paint() -> void:
	var world: String = Journey.WORLDS[s.world]
	picture(("arena_" if s.phase in ["draft","relic","clear","lost"] else "map_")+world,FULL)
	shade(FULL,Color("070e1bb9"),Color("050b17ee"))
	fireflies(37)
	if s.phase in ["draft","relic","copy","upgrade"]:
		band("%s    ·    %s" % [j.place()[0],s.choice.get("title","夜渡")])
	match s.phase:
		"draft": _draft()
		"relic": _relic()
		"shop": _shop()
		"copy","upgrade": deck_edit(s.phase)
		"guest","wanderer": _encounter()
		"rest": _camp()
		"clear","lost": _finale()


func _draft() -> void:
	txt("收 下 战 利 品",300,131,51,MILK,1000,MID,true)
	coin(Vector2(612,233),13)
	txt("已获得 %d 金     ·     选一张加入牌组" % s.reward,643,214,24,HONEY,516)
	for i in s.offers.size():
		var id := "draft/"+str(i)
		card(s.offers[i],Rect2(333+326*i,300-(13 if hot(id) else 0),282,355),id)
	btn("skip","跳过     +5 金",Rect2(665,735,270,64),"ink",true,25)
	txt("想更快抽到关键牌，可以少拿几张。",317,821,20,SILVER,966,MID)


func _relic() -> void:
	txt("挑 一 件 装 备",300,138,50,MILK,1000,MID,true)
	txt("已装备 %d / 3   ·   %s" % [s.relics.size(),"选中后可替换原有装备" if s.relics.size() == 3 else "自动生效，持续到本局结束"],300,218,24,HONEY,1000,MID)
	for i in s.offers.size():
		var id: String = s.offers[i]
		var key := "equip/"+id
		var x: int = 346+472*i
		var y := 294-(10 if hot(key) else 0)
		var r := Rect2(x,y,436,391)
		plaque(r,Color("101a29f7"),HONEY if hot(key) else HAIR,18,2.5 if hot(key) else 1.4)
		relic(id,Rect2(x+133,y+31,170,170))
		txt(Book.RELICS[id][0],x+22,y+217,34,GOLD,392,MID,true)
		lines(Book.RELICS[id][1],Rect2(x+43,y+291,350,84),23,MILK,11)
		area(key,r)
	btn("leave","放弃装备",Rect2(683,758,234,64))


func _shop() -> void:
	_portrait("",0)
	txt("阿玖的夜市",688,129,47,MILK,460,LEFT,true)
	btn("refresh","换一批    5 金",Rect2(1310,133,202,55),"ink",s.gold >= 5)
	for i in 3:
		var x := 691+i*280
		var price: int = s.shop.costs[i]
		var code: String = s.shop.cards[i]
		var r := Rect2(x,236,246,291)
		if code.is_empty():
			plaque(r,Color("131f30a6"),Color("574c45"))
			center("已售出",r,27,SILVER)
		else:
			var key := "buy/"+str(i)
			var ok: bool = s.gold >= price
			card(code,r,key if ok else "",ok)
			btn("pay/"+str(i),"购入    %d 金" % price,Rect2(x,540,246,55),"mint" if hot(key) else "ink",ok)
	var item: String = s.shop.relic
	var box := Rect2(691,626,804,116)
	if not item.is_empty():
		var info: Array = Book.RELICS[item]
		plaque(box,Color("0d1c2cee"),HAIR)
		relic(item,Rect2(705,639,90,90))
		txt(info[0],817,636,26,GOLD,450,LEFT,true)
		lines(info[1],Rect2(817,675,466,57),20,MILK,6)
		btn("equip/"+item,"%d 金" % s.shop.price,Rect2(1301,652,166,63),"gold",s.shop.price <= s.gold)
	else:
		plaque(box,Color("152131c2"),Color("516574"))
		center("装备已售出",box,23,SILVER)
	var allowed: bool = not s.shop.cut and s.deck.size() > 5 and s.gold >= j.cut_cost()
	btn("remove","已精简" if s.shop.cut else "删一张牌     %d 金" % j.cut_cost(),Rect2(690,785,265,66),"ink",allowed)
	btn("leave","离开市集   〉",Rect2(1235,784,262,67),"gold")
	txt("阿玖",76,704,51,HONEY,432,LEFT,true,4)
	txt("“挑好了再给钱，出了摊可不退。”",77,790,24,MILK,523,LEFT,false,3)


func _portrait(id: String, index: int) -> void:
	var r := Rect2(0,0,676,900)
	if id.is_empty():
		tile("guests",index,2,1,r)
	else:
		picture(id,Rect2(-25,0,720,900))
	shade(Rect2(493,0,211,900),Color("070d1800"),Color("080f1cf0"),true)
	shade(Rect2(0,562,701,338),Color("050b1500"),Color("040a15fa"))
	shade(Rect2(0,0,700,139),Color("08111ede"),Color("08111e00"))
	band()


func _encounter() -> void:
	if s.phase == "wanderer":
		_portrait("",1)
		txt("拾途者",79,727,48,HONEY,430,LEFT,true,4)
		txt("“错过的路上，总会剩下些什么。”",80,800,23,MILK,508)
		txt("未走的那条路",762,225,48,MILK,704,LEFT,true)
		txt("他带来了两份礼物。你能留下一件。",765,321,23,SILVER,678)
		for i in s.offers.size():
			var id := "souvenir/"+str(i)
			var r := Rect2(765,433+i*119,654,92)
			plaque(r,PANEL,MINT if hot(id) else HAIR)
			txt(s.offers[i].title,792,r.position.y+27,26,HONEY,228,LEFT,true)
			txt(j.souvenir(i),1026,r.position.y+29,23,MINT,352,END)
			area(id,r)
		return
	var guest: String = s.choice.guest
	var hero: Dictionary = Book.HEROES[guest]
	_portrait(guest,0)
	txt(hero.name,75,727,50,HONEY,454,LEFT,true,4)
	txt("“"+hero.voice+"”",76,801,23,MILK,545)
	txt("路 上 相 逢",780,203,23,MINT,672)
	txt(hero.name+" · "+hero.gift,773,273,54,MILK,683,LEFT,true)
	draw_line(Vector2(780,381),Vector2(1394,381),HAIR,1.5)
	diamond(Vector2(1394,381),4,GOLD)
	lines(hero.effect,Rect2(780,429,575,90),30,HONEY,15)
	txt("从下一场战斗起生效，直到这次旅程结束。",782,565,21,SILVER,668)
	btn("leave","收下帮助   〉",Rect2(779,673,296,72),"gold",true,27)


func _camp() -> void:
	picture("map_"+Journey.WORLDS[s.world],Rect2(-1450,-971,3972,2234))
	shade(FULL,Color("070d17f8"),Color("08121a0c"),true)
	shade(Rect2(0,0,1600,200),Color("08111edc"),Color("08111e00"))
	band()
	txt("篝 火 营 地",119,235,53,MILK,610,LEFT,true)
	txt("离天亮还有一段路。",122,332,27,HONEY,522)
	var n := mini(s.max_hp - s.hp,18)
	btn("leave","休息    恢复 %d 生命" % n,Rect2(121,458,409,78),"gold",true,28)
	btn("remove","整理行装    免费删牌",Rect2(121,564,409,78),"ink",s.deck.size()>5,26)
	txt("只够做一件事。",126,697,22,SILVER,451)


func deck_edit(mode: String) -> void:
	var titles := {"copy":"戏台 · 复制一张牌","upgrade":"铁匠铺 · 强化一张牌","remove":"移除一张牌",
		"deck":"旅途牌组","draw":"抽牌堆  ·  不按顺序显示","discard":"弃牌堆","starter":"起始牌组",
		"reserve":"指定一张首领战起手牌  ·  %d 金" % Journey.RESERVE_COST}
	var cards: Array
	if mode == "starter":
		var sample := Journey.new()
		sample.begin(LEADS[g.lead],0,0,g.alt)
		cards = sample.s.deck
	elif mode in ["draw","discard"]:
		cards = j.fight.s.deck.duplicate() if mode == "draw" else j.fight.s.discard.duplicate()
		if mode == "draw": cards.sort()
	else:
		cards = s.deck
	var can_choose := mode in ["copy","upgrade","remove","reserve"]
	var pricing := "免费"
	if mode == "remove" and s.phase == "shop": pricing = str(j.cut_cost())+" 金"
	var caption: String = titles[mode]
	if mode == "remove": caption += "  ·  " + pricing
	txt(caption,94,123,37,MILK,870,LEFT,true)
	txt("%d 张" % cards.size(),1040,136,23,GOLD,215,END,true)
	var page: int = g.page
	var pages := maxi(1,ceili(cards.size()/14.0))
	if pages > 1:
		btn("prev","〈",Rect2(1293,123,49,48),"ink",page>0)
		center("%d / %d" % [page+1,pages],Rect2(1342,122,89,50),20)
		btn("next","〉",Rect2(1434,123,49,48),"ink",page<pages-1)
	for i in mini(14,cards.size()-page*14):
		var index := page*14+i
		var code: String = cards[index]
		var allowed := mode != "upgrade" or not code.ends_with("+")
		var key := "edit/"+str(index)
		var r := Rect2(91+i%7*205,209+i/7*244,184,225)
		card(code,r,key if can_choose and allowed else "",allowed,can_choose and index == g.edit_at)
	if cards.is_empty(): center("这里还没有牌。",Rect2(140,368,1320,140),29,SILVER)
	if can_choose:
		var index: int = g.edit_at
		if index >= 0 and index < cards.size():
			var code: String = cards[index]
			var line: String = "已选「%s」" % Book.read(code).name
			if mode == "upgrade":
				line += "    强化后    " + Book.read(code+"+").text.replace("\n","，")
			if mode == "remove":
				line += "    将从本局牌组移除。"
			if mode == "reserve":
				line += "    仅限这场首领战，起手张数不变。"
			txt(line,94,749,23,HONEY,832,LEFT,true)
		else:
			txt("点一张牌查看结果，再确认。",94,750,23,SILVER,770)
		var confirm := {"copy":"复制","upgrade":"强化","remove":"移除","reserve":"支付 %d 金" % Journey.RESERVE_COST}
		btn("apply",confirm[mode],Rect2(1280,732,206,67),"gold",index>=0,25)
		var modal_edit := mode in ["remove","reserve"]
		btn("back" if modal_edit else "skip_edit","返回" if modal_edit else "跳过",Rect2(1082,737,160,57))
	else:
		if mode == "deck":
			var effects := PackedStringArray([Book.HEROES[s.hero].weapon])
			for friend in s.friends: effects.append(Book.HEROES[friend].name+" · "+Book.HEROES[friend].gift)
			txt("    /    ".join(effects),94,744,24,GOLD,950,LEFT,true)
			txt("旅程编号  %d" % s.seed,94,792,18,SILVER)
		if mode == "starter":
			lines(Book.HEROES[LEADS[g.lead]].rule,Rect2(94,722,1080,75),23,GOLD)
		btn("back","返回",Rect2(1290,735,193,60),"gold")


func _finale() -> void:
	var won: bool = s.phase == "clear"
	var hero: Dictionary = Book.HEROES[s.hero]
	picture(s.hero,Rect2(867,0,735,920),Color.WHITE if won else Color("80777c"))
	shade(FULL,Color("07101ded"),Color("07101d00"),true)
	shade(Rect2(835,0,220,900),Color("07101dbf"),Color("07101d00"),true)
	fireflies(44)
	emblem(Vector2(122,131),1.23)
	txt("风停了，天亮了。" if won else "夜路未尽",173,92,58,MILK,690,LEFT,true)
	txt("%s    /    %s    /    %s" % [hero.name,j.place()[0],CHAPTERS[s.act]],101,208,27,GOLD,695)
	var summary := ["战斗胜利", "打出卡牌", "单轮最高伤害", "避开攻击", "打断行动", "旅程用时"]
	var stats := [str(s.kills),str(s.played),str(s.best),str(s.avoided),str(s.stops),"%02d 分 %02d 秒" % [int(s.time)/60,int(s.time)%60]]
	for i in summary.size():
		var x := 100+358*(i%2)
		var y := 323+98*(i/2)
		txt(summary[i],x,y,22,SILVER,155)
		txt(stats[i],x+162,y-7,29,HONEY,143,END,true)
		draw_line(Vector2(x,y+57),Vector2(x+305,y+57),Color("796c56"))
	if won:
		txt("已解锁%s的另一套起始牌组，可在选角时切换。" % hero.name,99,628,24,MINT,719)
	else:
		txt("败在了「%s」。下一局可以换一位旅人再试。" % s.choice.title,99,628,24,SILVER,740)
	btn("home","回到选角    〉",Rect2(95,738,278,74),"gold",true,27)
	btn("again","同一旅程重试",Rect2(399,745,232,60))
	txt("旅程编号  %d" % s.seed,103,845,18,SILVER)
