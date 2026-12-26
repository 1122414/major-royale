extends RefCounted
## 兽背行商的十八个传闻。插画序号、地图预告与现场对白共用一行。
const Book := preload("res://core/catalog.gd")
const DATA := {
	"swift":[0,"雨燕邮亭","获得蓝卡，或下战起手多抽 2 张","雨燕衔来两封一模一样的信。"],
	"skiff":[1,"月牙渡口","9 金恢复 14 生命，或得 9 金","船家打了个哈欠，把桨递过来。\n“到对岸前，咱俩总得有个人醒着。”"],
	"mask":[2,"真假狐面","白卡换强化蓝卡，或得 7 金","两张面具争着说自己是真的。"],
	"qin":[3,"空弦亭","下战首轮多 1 能量，或花 6 金强化","雨点落在琴弦上，琴亭里空无一人。"],
	"tonic":[4,"流灯药房","4 生命换下战首轮 2 能量，或恢复 7 生命","伙计要借一滴血，替灯下那株药催花。"],
	"shell":[5,"螺壳赌局","掷骰（赢 36 金或输 4 金），或得 7 金","桌旁无人，海螺里却挤满了看客。"],
	"puppet":[6,"羊角戏班","复制 1 张牌，优先强化牌，或得 7 金","布偶演了你上一场战斗，还擅自改了结尾。"],
	"kite":[7,"鱼灯纸鸢","下战起手多抽 2 张，或获得 12 护甲","纸鱼逆风钻进云里，线轴上系着一块护心镜。"],
	"well":[8,"照骨井","免费删牌，或获得通用牌","你收了手，井里的倒影还在翻你的牌。"],
	"salt":[9,"盐商独轮车","5 生命换 22 金，或下战得 7 护甲、多抽 1 张","独轮车陷进鳞缝，整车盐都卸在了路边。"],
	"lot":[10,"无字签","抽签或领取下战补给","竹签一冷一热。手刚伸进去，两支签就换了位置。"],
	"anchor":[11,"悬空铁锚","交换遗物或获得补给，也可得 7 金","铁锚悬在半空，绳子绷得笔直。"],
	"go":[12,"枫下残局","下战首轮少 1 能量得 24 金，或多 1 能量","对面那颗黑子烧了半宿。"],
	"blade":[13,"断剑匣","5 生命换紫卡，或下战获得 12 护甲","剑匣里只剩一截红刃。"],
	"hare":[14,"雪地来客","4 金恢复 10 生命，或得 7 金","雪兔叼着红花，轻轻撞了撞你的靴尖。"],
	"meteor":[15,"落星冶场","免费强化，或下战首轮多 1 能量","星星落进了炉子。掌炉人抢出一粒火。\n“快，就够敲一下！”"],
	"toy":[16,"铜鲸作坊","8 金购买强化通用牌，或下战获得 12 护甲","铜鲸吐出一串泡泡，每只里面都藏着同一招。"],
	"dream":[17,"收梦人","蓝卡换金卡，或得 7 金","屋檐下的瓶子里封着许多没做完的梦。"],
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
	var money := {"label":"零钱","detail":"得 7 金","coins":7}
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
			return [_card("替身",s.deck[pick.front()],0,2),money]
		"kite": return [draw,guard]
		"well": return [{"label":"忘招","detail":"免费删去一张牌","edit":"trim","valid":s.deck.size()>5},_card("学招",common)]
		"salt": return [{"label":"搬盐","detail":"失去 5 生命，得 22 金","coins":22,"life":-5},
			{"label":"歇脚","detail":"下场战斗开场获得 7 护甲，多抽 1 张","armor":7,"draw":1}]
		"lot":
			var offer := _forge(s,pick,0)
			if not offer.get("valid",true): return [money,draw]
			var hot := rng.randi_range(0,1)==1
			var prize := "强化「%s」" % Book.read(s.deck[offer.upgrade[0]]).name
			return [{"label":"抽签","detail":"50%% %s，50%% 得 12 金" % prize,"coins":0 if hot else 12,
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
		"toy": return [_card("买泡泡",common+"+",-8),guard]
		"dream": return [_change(s,pick,1,Book.offer(pool,[0,0,0,1],rng)),money]
	return []
