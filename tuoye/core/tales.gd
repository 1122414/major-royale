extends RefCounted
## 兽背行商的十八个传闻。插画序号、地图预告与现场对白共用一行。
const Book := preload("res://core/catalog.gd")
const DATA := {
	"swift":[0,"雨燕邮亭","收一封招式信，或留给下一战多抽两张牌。","雨燕衔来两封同样的信。拆开一封，\n另一封就得往明天寄。"],
	"skiff":[1,"月牙渡口","付船钱疗伤，或摇橹赚取船资。","船家打了个长长的哈欠，把桨递过来。\n“到对岸前，咱俩总得有个人醒着。”"],
	"mask":[2,"真假狐面","用一张白卡换强化蓝卡，或卖面具。","两张面具都开口说自己是真的。\n那张白瓷的倒不慌，要拿你的旧招换张脸。"],
	"qin":[3,"空弦亭","拨弦加强下一战，或出钱强化一张牌。","雨点在琴弦上试了几声。跟着弹下去，\n你认出这是自己最常用的那一招。"],
	"tonic":[4,"流灯药房","以血换取出手先机，或喝下药汤。","伙计要借你一滴血，替灯下那株药催花。\n柜台边还温着今天最后一碗汤。"],
	"shell":[5,"螺壳赌局","掷骰赢彩金，或拿走保底的钱。","桌旁无人，海螺里却挤满了看客。\n“抛一回！六面里有两面能赢。”"],
	"puppet":[6,"羊角戏班","复制一张指定的牌，优先强化牌，或拿票钱。","布偶演了你上一场战斗，还擅自改了结尾。\n它摘下羊角，问你要不要再看一遍。"],
	"kite":[7,"鱼灯纸鸢","让下一战多抽牌，或带上开场护甲。","纸鱼逆着风，拼命往云里钻。\n线轴的另一头，竟然系着一块旧护心镜。"],
	"well":[8,"照骨井","找井底的影子删牌，或换一张通用牌。","井里的倒影总慢你一拍。你收了手，\n它还在翻你的牌，指着其中一张摇头。"],
	"salt":[9,"盐商独轮车","背盐换金，或领下一战的补给。","车轮陷进了兽背的鳞缝。盐商怕误了早市，\n指着背篓开了个好价钱。"],
	"lot":[10,"无字签","抽签决定强化或得金，或稳取补给。","签筒里有两支竹签，一支滚烫，一支冰凉。\n手一伸进去，它们倒换起位置来了。"],
	"anchor":[11,"悬空铁锚","卸下一件旧遗物换新，或收走锚上的碎银。","绳子绷紧，夜色里有什么东西要浮上来。\n守锚人伸出手。“得拿一样东西坠着它。”"],
	"go":[12,"枫下残局","用下一战首轮能量换金，或抢先手。","对面那颗黑子烧了半宿，等的是你。\n吃掉它就能得钱，只是开局得让一手。"],
	"blade":[13,"断剑匣","付出生命带走一张紫卡，或取剑鞘防身。","剑匣里剩下短短一截红刃。手指刚靠近，\n刀口便映出了你下一场战斗的样子。"],
	"hare":[14,"雪地来客","喂养雪兔换药，或跟随脚印寻找钱袋。","雪兔叼着红花轻轻撞你的靴尖。\n它盯着你的干粮，身后留着一串小脚印。"],
	"meteor":[15,"落星冶场","强化一张预告的牌，或带一把星火上路。","星星落进了炉子。掌炉人眼疾手快，\n抢出一粒火。“快，就够敲一下！”"],
	"toy":[16,"铜鲸作坊","买一张强化通用牌，或借铜鲸保护自己。","铜鲸吐出一串泡泡。每只泡泡里都藏着\n同样一招，最后一只停在你的掌心。"],
	"dream":[17,"收梦人","拿一张蓝卡换金卡，或卖掉昨晚的梦。","屋檐下的瓶子里封着许多没做完的梦。\n“用你最熟悉的一招，换一段别人的梦？”"],
}


static func _card(label: String, code: String, coins := 0, life := 0) -> Dictionary:
	var cost := "花 %d 金，" % -coins if coins<0 else ("失去 %d 生命，" % -life if life<0 else "")
	var detail := cost+"获得「%s」" % Book.read(code).name
	if life>0: detail += "，恢复 %d 生命" % life
	return {"label":label,"detail":detail,"card":code,"coins":coins,"life":life}


static func _change(s: Dictionary, pick: Array, grade: int, code: String) -> Dictionary:
	for i in pick:
		if Book.grade(s.deck[i])==grade:
			return {"label":"交换","detail":"「%s」换成「%s」" % [Book.read(s.deck[i]).name,Book.read(code).name],"replace":i,"card":code}
	return {"label":"交换","detail":"需要一张"+["白卡","蓝卡"][grade],"valid":false}


static func _forge(s: Dictionary, pick: Array, cost: int) -> Dictionary:
	for i in pick:
		if not s.deck[i].ends_with("+"):
			var price := "花 %d 金，" % cost if cost>0 else ""
			return {"label":"淬炼","detail":price+"强化「%s」" % Book.read(s.deck[i]).name,"upgrade":[i],"coins":-cost}
	return {"label":"淬炼","detail":"所有牌都已强化","valid":false}


static func deals(s: Dictionary, rng: RandomNumberGenerator) -> Array:
	var pool: Array = Book.HEROES[s.hero].pool
	var pick := Book.shuffled(range(s.deck.size()),rng)
	var blue := Book.offer(pool,[0,1,0,0],rng)
	var common := Book.offer(Book.COMMON,[0,1,1,0],rng)
	var money := {"label":"收下零钱","detail":"得 7 金","coins":7}
	var guard := {"label":"借甲","detail":"下场战斗开场获得 12 护甲","armor":12}
	var draw := {"label":"借风","detail":"下场战斗起手多抽 2 张","draw":2}
	var power := {"label":"抢先手","detail":"下场战斗首轮多 1 能量","energy":1}
	match s.choice.id:
		"swift": return [_card("拆信",blue),draw]
		"skiff": return [{"label":"小睡","detail":"花 9 金，恢复 14 生命","coins":-9,"life":14},
			{"label":"掌舵","detail":"得 9 金","coins":9}]
		"mask": return [_change(s,pick,0,blue+"+"),money]
		"qin": return [power,_forge(s,pick,6)]
		"tonic": return [{"label":"催花","detail":"失去 4 生命，下场战斗首轮多 2 能量","energy":2,"life":-4},
			{"label":"喝汤","detail":"恢复 7 生命","life":7}]
		"shell":
			var lucky := rng.randi_range(1,6)<=2
			return [{"label":"掷骰","detail":"1/3 得 36 金，2/3 失去 4 金","stake":4,
				"coins":36 if lucky else -4,"result":"掷出彩面，得 36 金。" if lucky else "掷出空面，失去 4 金。"},money]
		"puppet":
			for i in pick:
				if s.deck[i].ends_with("+"): return [_card("再演一场",s.deck[i]),money]
			return [_card("请来替身",s.deck[pick.front()],0,2),money]
		"kite": return [draw,guard]
		"well": return [{"label":"忘招","detail":"免费删去一张牌","edit":"trim","valid":s.deck.size()>5},_card("学招",common)]
		"salt": return [{"label":"搬盐","detail":"失去 5 生命，得 22 金","coins":22,"life":-5},
			{"label":"歇脚","detail":"下场战斗开场获得 7 护甲，多抽 1 张","armor":7,"draw":1}]
		"lot":
			var offer := _forge(s,pick,0)
			if not offer.get("valid",true): return [money,draw]
			var hot := rng.randi_range(0,1)==1
			var prize := "强化「%s」" % Book.read(s.deck[offer.upgrade[0]]).name
			return [{"label":"抽一支","detail":"各半机会，%s或得 12 金" % prize,"coins":0 if hot else 12,
				"upgrade":offer.upgrade if hot else [],"result":"上签，"+prize if hot else "财签，得 12 金。"},guard]
		"anchor":
			if s.relics.is_empty(): return [{"label":"拾起锚链","detail":"下场战斗开场获得 16 护甲","armor":16},money]
			var pool_relics := Book.UNIVERSAL.duplicate()
			for r in s.relics: pool_relics.erase(r)
			var slot := rng.randi_range(0,s.relics.size()-1)
			var swap: String = Book.shuffled(pool_relics,rng)[0]
			return [{"label":"起锚","detail":"「%s」换成「%s」" % [Book.RELICS[s.relics[slot]][0],Book.RELICS[swap][0]],"swap":slot,"relic":swap},money]
		"go": return [{"label":"让一手","detail":"得 24 金，下场战斗首轮少 1 能量","coins":24,"energy":-1},power]
		"blade": return [_card("取刃",Book.offer(pool,[0,0,1,0],rng),0,-5),guard]
		"hare": return [{"label":"换花入药","detail":"花 4 金，恢复 10 生命","life":10,"coins":-4},money]
		"meteor": return [_forge(s,pick,0),power]
		"toy": return [_card("买下泡泡",common+"+",-8),guard]
		"dream": return [_change(s,pick,1,Book.offer(pool,[0,0,0,1],rng)),money]
	return []
