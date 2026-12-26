extends "res://ui/ink.gd"
## 所有非战斗的停留点。费用与收益由 Journey 决定。

func paint() -> void:
	var world: String = Journey.WORLDS[s.world]
	if s.phase in ["draft","relic","copy","upgrade","trim"]:
		picture("spoils",FULL)
		shade(FULL,Color("060f1a11"),Color("050b1726"))
		band("%s    ·    %s" % [j.place()[0],s.choice.get("title","夜渡")])
	else:
		picture(("arena_" if s.phase in ["clear","lost"] else "map_")+world,FULL)
		shade(FULL,Color("070e1bb9"),Color("050b17ee"))
	if g.profile.data.motion: fireflies(23)
	match s.phase:
		"draft": _draft()
		"relic": _relic()
		"shop": _shop()
		"spoils": _spoils()
		"event": _event()
		"copy","upgrade","trim": deck_edit(s.phase)
		"guest","wanderer": _encounter()
		"rest": _camp()
		"clear","lost": _finale()


func _heading(title: String, subtitle: String) -> void:
	for sign_dir in [-1,1]:
		var origin := Vector2(800+sign_dir*164,149)
		draw_line(origin,origin+Vector2(sign_dir*232,0),Color("af8654"),1.3)
		for i in 3: diamond(origin+Vector2(sign_dir*(13+17*i),0),6.0-i*1.3,GOLD,1.26)
	txt(title,355,109,50,MILK,890,MID,true,4)
	txt(subtitle,372,191,22,HONEY,856,MID,true,3)


func _draft() -> void:
	_heading("择 一 入 组","战斗胜利    ·    获得 %d 金" % s.reward)
	var selected := -1
	for i in s.offers.size():
		var id := "draft/"+str(i)
		var code: String = s.offers[i]
		var grade := Book.grade(code)
		var over := hot(id)
		var x: float = 228.0+399*i
		var rise := 16.0 if over else 0.0
		if g.profile.data.motion:
			rise += 2.7*sin(g.clock*1.7+i*1.4)-pow(g.arrive,2)*(35+i*19)
		var r := Rect2(x,263-rise,346,433)
		if over: selected = i
		var color: Color = RARITY[grade]
		if grade>=2 or over:
			for k in 4:
				draw_colored_polygon(clipped(r.grow(9.0+k*6),21),Color(color,0.075-k*0.014))
		card(code,r,id,true,over)
		var copies := 0
		for owned in s.deck:
			if Book.base(code)==Book.base(owned): copies += 1
		var label := "新牌" if copies==0 else "已有 %d 张" % copies
		if over: label = "收下「%s」" % Book.read(code).name
		var footer := Rect2(x+40,709-rise,266,44)
		for sign_dir in [-1,1]:
			diamond(footer.get_center()+Vector2(111*sign_dir,0),3.8,color)
		center(label,footer,22,color,over)
		# 抬起时保留原来的点击范围，不让牌沿在指针下反复跳动。
		areas[id] = r.merge(Rect2(x,263,346,480))
	if selected >= 0:
		var data := Book.read(s.offers[selected])
		var hint := "已强化" if data.up else "强化后    %d 费    %s" % [Book.read(data.id+"+").cost,Book.read(data.id+"+").text.replace("\n","，")]
		txt(hint,302,765,21,MINT,996,MID,true)
	else:
		txt("鼠标移到牌上查看强化效果",302,765,20,SILVER,996,MID)
	btn("skip","跳过选牌    +5 金",Rect2(667,809,266,60),"ink",true,23)


func _relic() -> void:
	_heading("挑 一 件 遗 物","已装备 %d / 3    ·    %s" % [s.relics.size(),"选择后可替换原有遗物" if s.relics.size()==3 else "随身携带，本局生效"])
	for i in s.offers.size():
		var id: String = s.offers[i]
		var key := "equip/"+id
		var x: float = 296.0+529*i
		var y := 288-(12 if hot(key) else 0)
		var r := Rect2(x,y,479,436)
		var special: bool = Book.HEROES[s.hero].signature == id
		var tint := HONEY if special else MINT
		plaque(r,Color("0e1a28f5"),tint if hot(key) else HAIR,19,2.5 if hot(key) else 1.4)
		var c := r.position+Vector2(239,136)
		for k in 4: draw_circle(c,128-k*16,Color(tint,0.035),true,-1,true)
		draw_circle(c,113,Color("02060fff"),true,-1,true)
		draw_circle(c,118,Color(tint,0.54),false,1.3,true)
		for i_arc in 4:
			var a: float = i_arc*PI*.5 + g.clock*0.09
			draw_arc(c,112,a+0.04,a+PI/2-0.04,42,Color(tint,0.58),2,true)
		for n in 8: diamond(c+Vector2.from_angle(n*TAU/8.0+g.clock*0.09)*118,3,tint)
		var slot := Book.RELICS.keys().find(id)
		var cutout := PackedVector2Array()
		for k in 64: cutout.append(c+Vector2.from_angle(k*TAU/64)*105)
		_card_texture("relics" if slot<12 else "artifacts",slot%12,Vector2i(4,3),cutout,Rect2(c-Vector2(105,105),Vector2(210,210)),Color.WHITE,1.5)
		var label: String = (Book.HEROES[s.hero].name+"的专属遗物") if special else "通用遗物"
		txt(label,x+22,y+259,18,tint,435,MID)
		txt(Book.RELICS[id][0],x+22,y+286,36,MILK,435,MID,true)
		lines(Book.RELICS[id][1],Rect2(x+40,y+356,399,78),22,MILK,7)
		area(key,r)
	btn("leave","放弃遗物",Rect2(683,778,234,64))


func _shop() -> void:
	_portrait("",0)
	txt("阿玖的夜市",688,111,44,MILK,460,LEFT,true)
	var refresh := j.refresh_cost()
	var refill := "免费刷新" if refresh==0 else "刷新货架   %d 金" % refresh
	btn("refresh",refill,Rect2(1252,110,249,57),"ink",s.gold>=refresh,23)
	txt("第 %d 批" % (s.shop.refresh+1),1083,126,21,GOLD,137,END)
	for i in 3:
		var x := 690+i*281
		var price: int = s.shop.costs[i]
		var code: String = s.shop.cards[i]
		var r := Rect2(x,204,248,295)
		if code.is_empty():
			plaque(r,Color("131f30ce"),Color("574c45"))
			emblem(r.get_center()-Vector2(0,34),1.48,HAIR)
			center("已售出",Rect2(x,374,248,44),26,SILVER)
		else:
			var key := "buy/"+str(i)
			var ok: bool = s.gold >= price
			card(code,r,key if ok else "",ok)
			btn("pay/"+str(i),("购入    %d 金" if ok else "还差   %d 金") % (price if ok else price-s.gold),Rect2(x,515,248,55),"mint" if hot(key) else "ink",ok)
	var item: String = s.shop.relic
	var box := Rect2(690,600,810,127)
	if not item.is_empty():
		var info: Array = Book.RELICS[item]
		plaque(box,Color("0d1c2cfa"),HAIR)
		relic(item,Rect2(706,616,95,95))
		txt(info[0],822,615,26,GOLD,450,LEFT,true)
		lines(info[1],Rect2(822,658,451,61),20,MILK,6)
		btn("equip/"+item,"购入  %d 金" % s.shop.price,Rect2(1297,632,182,63),"gold",s.shop.price <= s.gold)
	else:
		plaque(box,Color("152131ec"),Color("516574"))
		center("遗物已售出",box,23,SILVER)
	var allowed: bool = not s.shop.cut and s.deck.size()>5 and s.gold>=j.cut_cost()
	var remove := "删一张牌    %d 金" % j.cut_cost()
	if s.shop.cut: remove = "本站已删牌"
	elif s.deck.size()<=5: remove = "至少保留 5 张"
	btn("remove",remove,Rect2(690,777,257,67),"ink",allowed)
	btn("raid","抢店   ·   挑战阿玖",Rect2(965,777,269,67),"danger",j.can_raid(),22)
	btn("leave","离开市集   〉",Rect2(1252,776,248,68),"gold")
	txt("阿玖",76,690,51,HONEY,432,LEFT,true,4)
	var words := "“挑好了再给钱，出了摊可不退。”" if s.shop.refresh==0 else "“开了新箱，看看这批合不合眼？”"
	txt(words,77,770,24,MILK,546,LEFT,false,3)
	txt("动手后，无论胜负，本局永久停业。",78,823,20,Color("ffb998"),540,LEFT,true,4)


func _spoils() -> void:
	_portrait("",0)
	var won: bool = s.merchant=="won"
	txt("阿玖",76,690,51,HONEY,432,LEFT,true,4)
	txt("“你赢了。以后见面，别再跟我提生意。”" if won else "“留你一口气，下回别惦记我的货。”",76,772,24,MILK,555,LEFT,false,3)
	txt("货归你了" if won else "阿玖收了手",715,170,52,HONEY,703,LEFT,true)
	txt("本局市集已全部关闭。",720,253,24,SILVER,675)
	if won:
		var names := PackedStringArray()
		for code in s.shop.cards:
			if code != "": names.append(Book.read(code).name)
		txt("已加入牌组" if names.size() else "卡牌此前已售罄",720,346,24,MINT,705,LEFT,true)
		txt("   ·   ".join(names),720,393,31,MILK,730,LEFT,true)
		var id: String = s.shop.relic
		if id != "":
			relic(id,Rect2(721,486,117,117))
			txt(Book.RELICS[id][0],866,486,34,GOLD,609,LEFT,true)
			lines(Book.RELICS[id][1],Rect2(866,545,583,72),23,MILK,8)
			txt("已满 3 件，选择替换才能带走这件遗物。" if j.pending_loot() else "已领取遗物。",721,644,22,MINT,745)
	else:
		txt("剩余 1 生命。没有获得商品。",717,410,32,MILK,746)
		txt("阿玖让开了路，下个营地见。",717,485,24,SILVER,746)
	if j.pending_loot():
		btn("equip/"+s.shop.relic,"免费替换遗物",Rect2(718,727,296,69),"gold",true,25)
		btn("leave","放弃这件遗物",Rect2(1053,728,281,67))
	else:
		btn("leave","继续上路    〉",Rect2(718,727,296,69),"gold",true,25)


const STORY := [
	"摊主把纸鹿推到你面前。鹿腹里叮当一响。\n“领走彩金，还是拆开瞧瞧？”",
	"帘子上多了一个你。你还没抬手，影子先拔了剑。\n“这出戏，想添一笔，还是删一笔？”",
	"铁匠用指节敲了敲炉壁。\n“火快熄了。你肯添点血，还够我再敲两下。”",
	"泉水涌上来，一枚珠子在贝壳里轻轻发亮。\n你俯身的时候，听见了下一招的名字。",
	"墨还没干，青蛇已衔着印泥探出头来。\n“咬一下就好。整箱都归你。”",
	"有只蝴蝶从你的牌上飞走了。\n它在花心停了停，翅膀上一片金光。",
]


func _event() -> void:
	var art := Rect2(66,153,638,638)
	draw_colored_polygon(clipped(art.grow(8),31),INK)
	var drift := 3.0*sin(g.clock*0.4)
	var box := Rect2(art.position-Vector2(9+drift,9),art.size+Vector2(18,18))
	var tale: Array = Journey.Tales.DATA.get(s.choice.id,[])
	var picture_id: String = "stories" if tale.is_empty() else "tales_"+str(tale[0]/6)
	var slot: int = s.world if tale.is_empty() else tale[0]%6
	_card_texture(picture_id,slot,Vector2i(3,2),clipped(art,26),box,Color.WHITE,5)
	stroke(clipped(art.grow(1),26),GOLD,2)
	stroke(clipped(art.grow(7),29),Color("b28d576e"),1.6)
	for p in [Vector2(art.position.x,art.end.y),Vector2(art.end.x,art.position.y)]: diamond(p,7,GOLD,1.4)
	band(j.place()[0])
	txt("当 地 奇 遇" if tale.is_empty() else "旅 途 奇 遇",793,184,22,MINT,500,LEFT,true)
	txt(s.choice.title,786,225,56,HONEY,693,LEFT,true)
	lines(STORY[s.world] if tale.is_empty() else tale[3],Rect2(790,328,715,115),25,MILK,15)
	var deals := j.local_deals()
	for i in deals.size():
		var d: Dictionary = deals[i]
		var key := "deal/"+str(i)
		var enabled := j.deal_allowed(d)
		var r := Rect2(786,481+i*142,721,119)
		var col := MINT if hot(key) else (GOLD if enabled else SILVER)
		plaque(r,Color("123734fa") if hot(key) else Color("081622ed"),col,11,1.6)
		diamond(r.position+Vector2(28,34),5,col,1.5)
		txt(d.label,r.position.x+48,r.position.y+15,25,col,230,LEFT,true)
		txt(d.detail,r.position.x+47,r.position.y+61,22,MILK if enabled else SILVER,515)
		if enabled:
			area(key,r)
			txt("选择   〉",r.end.x-152,r.position.y+41,23,col,129,END,true)
		else:
			var reason := "生命不足" if d.get("life",0)<0 else "金币不足"
			if not d.get("valid",true): reason = "没有可用的牌"
			txt(reason,r.end.x-152,r.position.y+42,20,SILVER,129,END)
		if d.has("relic"):
			var item: Array = Book.RELICS[d.relic]
			txt(item[0]+"   ·   "+item[1],787,786,22,HONEY,724)
		if d.has("upgrade") and not d.has("result"):
			for k in d.upgrade.size():
				var code: String = s.deck[d.upgrade[k]]
				txt(Book.read(code).name+"    "+"   /   ".join(upgrade_changes(code)),787,781+35*k,20,MINT,724)
		if d.has("card"):
			var data := Book.read(d.card)
			txt("%s   ·   %d 费     %s" % [data.name,data.cost,data.text.replace("\n","，")],787,786,22,RARITY[data.grade],724)


func upgrade_changes(code: String) -> PackedStringArray:
	var before := Book.read(code)
	var after := Book.read(code+"+")
	var old_lines: PackedStringArray = before.text.split("\n")
	var new_lines: PackedStringArray = after.text.split("\n")
	var changes := PackedStringArray()
	if before.cost != after.cost: changes.append("费用降低    %d → %d" % [before.cost,after.cost])
	for i in new_lines.size():
		var previous: String = old_lines[i] if i < old_lines.size() else ""
		if previous != new_lines[i]: changes.append(previous+"   →   "+new_lines[i])
	return changes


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
			var guest := j.souvenir_guest(i)
			var caption := j.souvenir(i) if guest.is_empty() else "遇见%s · 技艺或承诺  〉" % Book.HEROES[guest].name
			txt(caption,1026,r.position.y+29,23,MINT,352,END)
			area(id,r)
		return
	_guest_choice(s.choice.guest)


func _guest_choice(guest: String, reunion := false) -> void:
	var hero: Dictionary = Book.HEROES[guest]
	_portrait(guest,0)
	txt(hero.name,75,727,50,HONEY,454,LEFT,true,4)
	txt("“"+hero.promise+"”",76,801,25,MILK,563)
	txt("拾 途 者   /   重 逢" if reunion else "路 上 相 逢",756,137,23,MINT,552,LEFT,true)
	txt("只带走一样",750,183,52,MILK,696,LEFT,true)
	for i in 2:
		var passive := i==0
		var key := "learn" if passive else "promise"
		var tint := GOLD if passive else MINT
		var r := Rect2(751,296+i*223,707,196)
		var y := r.position.y
		plaque(r,Color("0a1524f5"),tint if hot(key) else Color(tint,0.57),15,2.5 if hot(key) else 1.4)
		shade(r.grow(-6),Color(tint,0.19 if hot(key) else 0.08),Color(tint,0),true)
		diamond(Vector2(786,y+46),8,tint,1.4)
		var title: String = "传授技艺   ·   "+hero.gift if passive else "许下承诺   ·   "+hero.name+"来援"
		txt(title,813,y+24,30,tint,435,LEFT,true)
		txt("本局被动" if passive else "主动  × %d" % Journey.PROMISE_USES,1253,y+31,22,tint,135,END,true)
		draw_line(Vector2(785,y+78),Vector2(1420,y+78),Color(tint,0.31))
		var detail: String = hero.effect if passive else "擅长%s。按 Q 求援，每战限一次。\n随机出一张牌，费用从你的能量中扣除。" % hero.specialty
		lines(detail,Rect2(786,y+99,588,86),24,MILK,10)
		txt("〉",1393,y+94,34,tint,52,MID,true)
		area(key,r)
	txt("选定后无法改选。承诺可留到后面几幕，用完就没有了。",755,754,22,SILVER,708)
	if reunion: btn("back","返回拾途者",Rect2(753,803,214,54),"ink",true,21)


func _camp() -> void:
	picture("map_"+Journey.WORLDS[s.world],Rect2(-1450,-971,3972,2234))
	shade(FULL,Color("070d17f8"),Color("08121a0c"),true)
	shade(Rect2(0,0,1600,200),Color("08111edc"),Color("08111e00"))
	if s.merchant in ["won","lost"]:
		tile("guests",0,2,1,Rect2(891,0,675,900))
		shade(Rect2(848,0,181,900),Color("08121aff"),Color("08121a00"),true)
		shade(Rect2(890,578,710,322),Color("060c1800"),Color("060c18fc"))
		txt("阿玖   ·   已收摊",991,688,31,GOLD,544,LEFT,true,3)
		txt("“借个火而已。别看了，没货卖给你。”",991,758,23,MILK,556,LEFT,true,3)
	band()
	txt("篝 火 营 地",119,235,53,MILK,610,LEFT,true)
	txt("离天亮还有一段路。",122,332,27,HONEY,522)
	var n := mini(s.max_hp - s.hp,j.rest_value())
	btn("leave","休息    恢复 %d 生命" % n,Rect2(121,458,409,78),"gold",true,28)
	btn("remove","整理行装    免费删牌",Rect2(121,564,409,78),"ink",s.deck.size()>5,26)
	txt("只够做一件事。",126,697,22,SILVER,451)


func _compare(code: String, confirmed: bool) -> void:
	var before := Book.read(code)
	var after := Book.read(code+"+")
	var panel := Rect2(960,197,575,506)
	plaque(panel,Color("071523f7"),Color("978157"),14,1.5)
	txt("当前",990,214,22,SILVER,230,MID,true)
	txt("强化后",1272,214,22,MINT,230,MID,true)
	card(code,Rect2(990,264,229,278))
	card(code+"+",Rect2(1273,264,229,278))
	diamond(Vector2(1246,409),7,HONEY,1.4)
	var cost := "费用不变    %d 能量" % before.cost
	var same: bool = before.cost == after.cost
	if not same: cost = "费用降低     %d     →     %d 能量" % [before.cost,after.cost]
	txt(cost,984,570,23,SILVER if same else MINT,522,MID,true)
	var changes := upgrade_changes(code)
	if not same: changes.remove_at(0)
	if changes.is_empty(): changes.append("效果不变")
	for i in changes.size():
		txt(changes[i],980,615+i*34,22,MINT if after.text!=before.text else SILVER,530,MID,true)
	if not confirmed: txt("先选左侧的牌，再确认强化。",92,749,23,HONEY,824)


func deck_edit(mode: String) -> void:
	var titles := {"copy":"复制一张牌","upgrade":"强化一张牌","remove":"移除一张牌","trim":"免费删去一张牌",
		"memory":"本局牌组","deck":"旅途牌组","draw":"抽牌堆  ·  不按顺序显示","discard":"弃牌堆","starter":"起始牌组",
		"reserve":"指定一张首领战起手牌  ·  %d 金" % Journey.RESERVE_COST}
	var cards: Array
	if mode == "starter":
		var sample := Journey.new()
		sample.begin(LEADS[g.lead],0,0,g.alt)
		cards = sample.s.deck
	elif mode=="memory":
		cards = g.viewed.deck
	elif mode in ["draw","discard"]:
		cards = j.fight.s.deck.duplicate() if mode == "draw" else j.fight.s.discard.duplicate()
		if mode == "draw": cards.sort()
	else:
		cards = s.deck
	var can_choose := mode in ["copy","upgrade","remove","trim","reserve"]
	var upgrade := mode == "upgrade"
	var caption: String = titles[mode]
	if mode == "remove": caption += "   /   "+(str(j.cut_cost())+" 金" if s.phase == "shop" else "免费")
	txt(caption,88,120,38,MILK,757,LEFT,true)
	var columns := 5 if upgrade else 7
	var per_page := columns*2
	var pages := maxi(1,ceili(float(cards.size())/per_page))
	var page: int = clampi(g.page,0,pages-1)
	var count_x := 499 if upgrade else 1043
	txt("%d 张" % cards.size(),count_x,136,23,GOLD,191,END,true)
	if pages > 1:
		btn("prev","〈",Rect2(count_x+214,123,49,48),"ink",page>0)
		center("%d / %d" % [page+1,pages],Rect2(count_x+264,122,103,50),20)
		btn("next","〉",Rect2(count_x+369,123,49,48),"ink",page<pages-1)
	if not upgrade and not can_choose:
		for i in 4:
			var count := 0
			for code in cards:
				if Book.grade(code)==i: count += 1
			var x := 485+i*120
			diamond(Vector2(x,151),6,RARITY[i],1.35)
			txt(Book.GRADES[i]+"阶 "+str(count),x+14,137,19,RARITY[i],94)
	var preview_index := -1
	var index: int = g.edit_at
	for i in mini(per_page,cards.size()-page*per_page):
		var k := page*per_page+i
		var code: String = cards[k]
		var allowed := not upgrade or not code.ends_with("+")
		var key := "edit/"+str(k)
		var r := Rect2(91+i%columns*205,209+i/columns*244,184,225)
		if upgrade: r = Rect2(68+i%columns*176,208+i/columns*250,162,228)
		if allowed and (preview_index<0 or hot(key)): preview_index = k
		var selected := can_choose and k==index
		card(code,r,key if can_choose and allowed else "",allowed,selected)
		if selected:
			var marker := Rect2(r.end.x-62,r.position.y+6,56,28)
			plaque(marker,MINT,INK,4)
			center("已选",marker,17,INK,true)
	if cards.is_empty(): center("这里还没有牌。",Rect2(140,368,1320,140),29,SILVER)
	if can_choose:
		var valid := index>=page*per_page and index<mini(cards.size(),(page+1)*per_page)
		if upgrade:
			if valid: preview_index = index
			if preview_index>=0:
				_compare(cards[preview_index],valid)
				if valid: txt("已选「%s」    ·    强化永久保留到本局结束" % Book.read(cards[index]).name,91,749,23,HONEY,815)
			else: txt("本页的牌均已强化",962,350,27,HONEY,516,MID)
		elif valid:
			var line := "已选「%s」" % Book.read(cards[index]).name
			if mode in ["remove","trim"]: line += "    将从本局牌组移除。"
			if mode == "reserve": line += "    仅限这场首领战，起手张数不变。"
			if mode == "copy": line += "    保留原牌的强化效果。"
			txt(line,94,749,23,HONEY,832,LEFT,true)
		else:
			txt("点一张牌查看结果，再确认。",94,750,23,SILVER,770)
		var confirm := {"copy":"复制","upgrade":"确认强化","trim":"移除","remove":"移除","reserve":"支付 %d 金" % Journey.RESERVE_COST}
		btn("apply",confirm[mode],Rect2(1280,732,206,67),"gold",valid,25)
		var modal_edit := mode in ["remove","reserve"]
		btn("back" if modal_edit else "skip_edit","返回" if modal_edit else "跳过",Rect2(1082,737,160,57))
	else:
		if mode=="memory":
			txt("%s    ·    进阶 %d    ·    打出 %d 张牌    ·    旅程编号 %d" % [Book.HEROES[g.viewed.hero].name,g.viewed.level,g.viewed.played,g.viewed.seed],93,742,23,GOLD,1087)
		if mode == "deck":
			var effects := PackedStringArray([Book.HEROES[s.hero].weapon])
			for friend in s.friends: effects.append(Book.HEROES[friend].name+" · "+Book.HEROES[friend].gift)
			txt("    /    ".join(effects),94,734,24,GOLD,950,LEFT,true)
			var aid: Dictionary = j.fight.s.aid if g.is_fighting() else s.aid
			var remaining := PackedStringArray()
			for id in aid:
				remaining.append(("随机" if id=="random" else Book.HEROES[id].name)+" × "+str(aid[id]))
			txt("求援    "+"    /    ".join(remaining),94,775,20,MINT,742)
			txt("旅程编号  %d" % s.seed,853,778,18,SILVER,243,END)
		if mode in ["draw","discard"]:
			var left := "本轮还可重洗一次" if j.fight.s.can_shuffle else "本轮已使用重洗"
			txt(left+"。出牌期间每轮最多重洗一次，轮首补牌不占次数。",95,744,22,HONEY,1057)
		if mode == "starter": lines(Book.HEROES[LEADS[g.lead]].rule,Rect2(94,722,1080,75),23,GOLD)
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
	txt("%s    /    %s    /    %s    /    进阶 %d" % [hero.name,j.place()[0],CHAPTERS[s.act],s.level],101,208,27,GOLD,695)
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
	if not g.profile.history.is_empty(): btn("recap","本局战绩",Rect2(655,745,163,60))
	txt("旅程编号  %d" % s.seed,103,845,18,SILVER)
