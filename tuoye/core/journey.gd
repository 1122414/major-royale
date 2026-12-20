extends RefCounted
## 一局的路线、交易和奖励。按地点及种子生成内容，不因开关面板或读档改变。
const Book := preload("res://core/catalog.gd")
const Battle := preload("res://core/battle.gd")
const Foes := preload("res://core/foes.gd")
const WORLDS := ["deer","centipede","tortoise","whale","snake","butterfly"]
const PLACES := {
	"deer":["鹿背夜市","鹿尾渡口","鸦巢","百足戏台","长桥口","蝶灯亭","鹿角巨钟",
		"有人把黎明锁进了铜钟。鹿角上的鸦，已经守了整整七夜。"],
	"centipede":["百足长街","落枫关","面具哨","鹿背小戏台","百足戏廊","戏神龛","千面戏楼",
		"末班戏开场时，每个观众都戴着同一张脸。"],
	"tortoise":["龟甲王庭","霜关渡","烽火台","巡天行宫","淬火桥","祈铁殿","不落王座",
		"雪在落到城头以前就化了。铁王还在等一柄能杀死自己的剑。"],
	"whale":["鲸腹灯都","鲸尾湾","守灯塔","海蜇剧场","琉璃廊","回音亭","沉潮灯塔",
		"海面在头顶。循着鲸歌往前，别让最后一盏灯熄灭。"],
	"snake":["蛇骨黑市","蜕鳞口","蛇牙哨","浮空宝船","契约桥","碧火祠","吞金宝殿",
		"这里什么都能买到，除了你昨天卖出去的名字。"],
	"butterfly":["梦蝶花园","入梦渡","花枝哨","流萤花舫","蝶翼花径","月下亭","织梦天台",
		"梦里天就快亮了。要带走真正的太阳，得先叫醒她。"],
}
const FIGHTS := [
	[["caller","guard"],["ranger","chick"],["spider","guard"],["ranger","caller"]],
	[["guard","lantern"],["caller","spider"],["ranger","lantern"],["spider","ranger"]],
	[["guard","ranger"],["guard","guard","lantern"],["spider","guard","chick"],["ranger","caller","guard"]],
	[["lantern","ranger"],["caller","lantern"],["ranger","spider","chick"],["lantern","guard","spider"]],
	[["spider","ranger","guard"],["ranger","lantern","chick"],["caller","spider","ranger"],["spider","guard","lantern"]],
	[["caller","ranger","spider"],["lantern","spider","guard"],["ranger","guard","ranger"],["spider","caller","lantern"]],
]
const STOPS := 7
const RESERVE_COST := 25
const SAVE_VERSION := 1
var s: Dictionary = {}
var fight: Battle


func begin(hero: String, seed_number: int, world: int = 0, alternate: bool = false) -> void:
	var data: Dictionary = Book.HEROES[hero]
	s = {"version":SAVE_VERSION,"seed":seed_number,"hero":hero,"hp":data.hp,"max_hp":data.hp,
		"gold":42,"deck":data.starter.duplicate(),"friends":[],"relics":[],"act":0,"step":0,
		"world":clampi(world,0,1),"route":[],"past":[],"phase":"map","choice":{},"offers":[],
		"found":false,"shop":{},"removed":0,"last":"","kills":0,"best":0,"played":0,"stops":0,
		"avoided":0,"turns":0,"time":0.0,"alts":alternate,"reward":0,"missed":[],"reserved":""}
	if alternate:
		var keys: Array = {"fei":["tangle","ribbon"],"qing":["night","wick"],"duo":["quake","forge"]}[hero]
		s.deck[1] = keys[0]
		s.deck[7] = keys[1]
	fight = null


func _rng(salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s.seed * 1171 + s.world * 607 + s.step * 23 + salt
	return r


func place() -> Array:
	return PLACES[WORLDS[s.world]]


func boss_id() -> String:
	return Foes.BOSSES[s.world]


func _friend() -> String:
	var guests := Book.HEROES.keys()
	guests.erase(s.hero)
	for hero in s.friends: guests.erase(hero)
	if guests.is_empty():
		return ""
	return Book.shuffled(guests,_rng(8))[0]


func _matchup(index: int) -> Array:
	var base: Array = FIGHTS[s.world][index].duplicate()
	if (s.act == 0 and index == 0) or _rng(17).randi_range(0,2) > 0:
		return base
	var options := ["spider","guard","ranger","caller","lantern"]
	for id in base: options.erase(id)
	base[base.size() - 1] = Book.shuffled(options, _rng(9))[0]
	return base


func _stop(id: String, title: String, type: String, gain: String, cost: String,
		enemies: Array = [], tier: String = "normal") -> Dictionary:
	return {"id":id,"title":title,"type":type,"gain":gain,"cost":cost,"enemies":enemies,"tier":tier}


func choices() -> Array:
	if s.phase != "map": return []
	var p := place()
	match s.step:
		0:
			return [_stop("start",p[1],"battle","清出落脚点，得 10 金和一次选牌。","点击敌人可切换攻击目标。",_matchup(0))]
		1:
			return [
				_stop("nest",p[2],"battle","打赢守卫，赶上长桥去复制牌。","市集会在你回来前收摊。",_matchup(1)),
				_stop("shop","阿玖市集","shop","买牌、买装备或精简牌组。","错过长桥，只能去铁匠铺。")]
		2:
			var options := []
			if s.route.back() == "nest":
				options.append(_stop("theatre",p[3],"copy","复制一张牌，保留强化。","过桥后错过铁匠铺。"))
			options.append(_stop("forge","铁匠铺","upgrade","免费强化一张牌。","选定后本次停留结束。"))
			return options
		3:
			return [_stop("cross",p[4],"battle","冲过伏击，得 10 金和一次选牌。","击杀施法者可以阻止召唤。",_matchup(2))]
		4:
			var guest := _friend()
			var aid := _stop("shrine",p[5],"guest","有位同行者在等你。","接受帮助会错过营地。")
			aid.guest = guest
			if guest.is_empty():
				aid.gain = "两位旅人留下了礼物，可再强化一张。"
				aid.type = "upgrade"
			else:
				aid.gain = "遇见%s，获得本局援助「%s」。" % [Book.HEROES[guest].name,Book.HEROES[guest].gift]
			return [aid,_stop("camp","篝火营地","rest","休息恢复 18 生命，或免费删牌。","错过这次路上的相遇。")]
		5:
			var elite := ["caller","ranger","spider"]
			if s.world % 2 == 1: elite = ["guard","lantern","ranger"]
			return [
				_stop("gate","巡夜队","battle","得 10 金和一次选牌。","绕开精英，少一件装备。",_matchup(3)),
				_stop("risk","挑战精英","battle","得 18 金、一次选牌和一件装备。","精英血量更高，能多召一只雏鸦。",elite,"elite")]
		6:
			return [_stop("boss",p[6],"battle","击败%s，结束本幕。" % Foes.MONSTERS[boss_id()][0],
				Foes.TIPS[boss_id()],[boss_id()],"boss")]
	return []


func travel(index: int) -> bool:
	var path := choices()
	if index < 0 or index >= path.size():
		return false
	s.choice = path[index]
	if path.size() > 1:
		var missed: Dictionary = path[1-index]
		s.missed.append({"id":missed.id,"title":missed.title})
	s.phase = s.choice.type
	match s.phase:
		"battle":
			_start_fight()
		"shop":
			s.shop = {"refresh":0,"cut":false}
			_stock()
	return true


func reserve(index: int) -> bool:
	if s.phase != "map" or s.step != STOPS-1 or not s.reserved.is_empty(): return false
	if index < 0 or index >= s.deck.size() or s.gold < RESERVE_COST: return false
	s.gold -= RESERVE_COST
	s.reserved = s.deck[index]
	s.last = "「%s」会出现在这场首领战的起手里。" % Book.read(s.reserved).name
	return true


func _start_fight() -> void:
	fight = Battle.new()
	fight.start(s, s.choice.enemies, s.choice.tier, s.act, _rng(41).randi())
	if s.choice.tier=="boss" and not s.reserved.is_empty() and not fight.s.hand.has(s.reserved):
		# 保留牌只和牌堆中对应的一张对换，不额外抽牌，也不消耗随机数。
		var index: int = fight.s.deck.find(s.reserved)
		if index >= 0:
			fight.s.deck[index] = fight.s.hand.back()
			fight.s.hand[-1] = s.reserved
	# 初次登船给出可直接验证的起手，其余遭遇按种子洗牌。
	if s.act == 0 and s.step == 0 and s.world == 0 and not s.alts:
		var wanted: Array = {"fei":["needle","needle","unwind","cut","guard"],
			"qing":["light","spark","swarm","guard","burst"],
			"duo":["brace","slam","clang","guard","chime"]}[s.hero]
		var stack: Array = fight.s.deck + fight.s.hand
		for code in wanted: stack.erase(code)
		fight.s.deck = stack
		fight.s.hand = wanted.duplicate()


func resolve() -> bool:
	if s.phase != "battle" or fight == null or fight.active(): return false
	var end := fight.s
	s.reserved = ""
	s.hp = end.hp
	s.best = maxi(s.best,end.best)
	s.avoided += end.avoided
	s.played += end.played
	s.stops += end.stopped
	s.turns += end.round
	fight = null
	if end.phase == "lose":
		s.phase = "lost"
		return true
	s.kills += 1
	if s.relics.has("jade"): heal(5)
	s.reward = {"normal":10,"elite":18,"boss":25}[s.choice.tier]
	s.gold += s.reward
	if s.act == 2 and s.step == 6:
		s.phase = "clear"
		return true
	s.phase = "draft"
	var options := Book.shuffled(Book.pool(s.hero),_rng(111))
	# 至少一张本角色的牌，确保通用牌不会挤掉全部流派选择。
	var signature: String = Book.shuffled(Book.HEROES[s.hero].pool,_rng(79))[0]
	options.erase(signature)
	s.offers = [signature,options[0],options[1]]
	if s.choice.tier == "boss" or (s.act > 0 and _rng(31).randf() < 0.32):
		s.offers[0] += "+"
	return true


func draft(index: int) -> bool:
	if s.phase != "draft" or index < -1 or index >= s.offers.size(): return false
	if index == -1:
		s.gold += 5
		s.last = "跳过选牌，额外获得 5 金。"
	else:
		var code: String = s.offers[index]
		s.deck.append(code)
		s.last = "「%s」加入了牌组。" % Book.read(code).name
	s.offers = []
	if s.choice.tier in ["elite","boss"]:
		s.phase = "relic"
		s.offers = _relics(2, 7)
	else:
		_finish()
	return true


func _relics(count: int, salt: int) -> Array:
	var possible := Book.UNIVERSAL.duplicate()
	for id in s.relics: possible.erase(id)
	var rolled := Book.shuffled(possible,_rng(salt))
	var signature: String = Book.HEROES[s.hero].signature
	if signature not in s.relics:
		rolled.push_front(signature)
	return rolled.slice(0,count)


func equip(id: String, replace: int = -1) -> bool:
	if id in s.relics or (s.relics.size() >= 3 and (replace < 0 or replace >= 3)):
		return false
	if s.phase == "shop":
		if s.shop.relic != id or s.gold < s.shop.price: return false
		s.gold -= s.shop.price
		s.shop.relic = ""
	elif s.phase == "relic":
		if id not in s.offers: return false
	else:
		return false
	if s.relics.size() >= 3:
		s.relics[replace] = id
	else:
		s.relics.append(id)
	s.last = "装备了「%s」。" % Book.RELICS[id][0]
	if s.phase == "relic": _finish()
	return true


func _stock() -> void:
	var n: int = s.shop.refresh
	s.shop.cards = Book.shuffled(Book.pool(s.hero),_rng(127 + n)).slice(0,3)
	s.shop.cards[2] += "+"
	s.shop.relic = _relics(2,512+n)[0 if n == 0 else 1]
	s.shop.price = 45 if n == 0 else 36
	s.shop.costs = [14,18,29]


func refresh() -> bool:
	if s.phase != "shop" or s.gold < 5: return false
	s.gold -= 5
	s.shop.refresh += 1
	_stock()
	return true


func buy(index: int) -> bool:
	if s.phase != "shop" or index < 0 or index >= s.shop.cards.size(): return false
	var code: String = s.shop.cards[index]
	var price: int = s.shop.costs[index]
	if code.is_empty() or s.gold < price: return false
	s.gold -= price
	s.deck.append(code)
	s.shop.cards[index] = ""
	s.last = "购入「%s」。" % Book.read(code).name
	return true


func cut_cost() -> int:
	return 20 + s.removed * 5


func edit(index: int) -> bool:
	if index < 0 or index >= s.deck.size(): return false
	var code: String = s.deck[index]
	var title: String = Book.read(code).name
	match s.phase:
		"upgrade":
			if code.ends_with("+"): return false
			s.deck[index] = code + "+"
			s.last = "强化了「%s」。" % title
		"copy":
			s.deck.append(code)
			s.last = "戏台多留了一张「%s」。" % title
		"shop","rest":
			if s.deck.size() <= 5: return false
			if s.phase == "shop":
				if s.shop.cut or s.gold < cut_cost(): return false
				s.gold -= cut_cost()
				s.shop.cut = true
				s.removed += 1
			s.deck.remove_at(index)
			s.last = "从牌组中删去了「%s」。" % title
			if s.phase == "shop": return true
		_:
			return false
	_finish()
	return true


func heal(value: int) -> int:
	var restored := mini(value, s.max_hp - s.hp)
	s.hp += restored
	return restored


func leave() -> bool:
	match s.phase:
		"rest":
			s.last = "篝火旁休息，恢复 %d 生命。" % heal(18)
		"guest":
			var guest: String = s.choice.guest
			s.friends.append(guest)
			s.last = "%s送来了「%s」。" % [Book.HEROES[guest].name,Book.HEROES[guest].gift]
		"shop":
			s.last = "告别阿玖，带着 %d 金上路。" % s.gold
		"copy","upgrade","relic":
			s.last = "把这次机会留给下一个旅人。"
		_:
			return false
	_finish()
	return true


func _finish() -> void:
	s.route.append(s.choice.id)
	s.choice = {}
	s.offers = []
	s.shop = {}
	s.step += 1
	if s.step < STOPS:
		s.phase = "map"
		return
	s.past.append(s.world)
	s.phase = "passage"
	heal(15)
	if not s.found and (s.act == 1 or _rng(37).randf() < 0.4):
		s.found = true
		s.phase = "wanderer"
		s.offers = Book.shuffled(s.missed,_rng(53)).slice(0,2)


func souvenir(index: int, take: bool = false) -> String:
	if s.phase != "wanderer" or index < 0 or index >= s.offers.size(): return ""
	var id: String = s.offers[index].id
	var result := "拾回 25 金"
	if id == "camp" and s.hp < s.max_hp:
		result = "恢复 18 点生命"
		if take: heal(18)
	elif id in ["shrine","nest"] and not _friend().is_empty():
		var guest := _friend()
		result = "得到%s的「%s」" % [Book.HEROES[guest].name,Book.HEROES[guest].gift]
		if take: s.friends.append(guest)
	else:
		if take: s.gold += 25
	if take:
		s.offers = []
		s.phase = "passage"
		s.last = result
	return result


func sail(world: int) -> bool:
	if s.phase != "passage" or world / 2 != s.act + 1 or world >= WORLDS.size(): return false
	s.act += 1
	s.world = world
	s.route = []
	s.missed = []
	s.step = 0
	s.last = ""
	s.phase = "map"
	return true


func restore(state: Variant) -> bool:
	if not state is Dictionary or state.get("version") != SAVE_VERSION: return false
	for key in ["hp","max_hp","gold","act","step","world","seed","removed","reward","best","turns","played","kills","stops","avoided"]:
		if not state.get(key) is int or state[key]<0: return false
	for key in ["deck","friends","relics","route","past","missed","offers"]:
		if not state.get(key) is Array: return false
	for key in ["choice","shop"]:
		if not state.get(key) is Dictionary: return false
	if not state.get("last") is String or not state.get("time") is float: return false
	if not state.get("found") is bool or not state.get("alts") is bool: return false
	if not Book.HEROES.has(state.get("hero")) or state.world not in range(6) or state.act != state.world / 2: return false
	if state.hp<=0 or state.max_hp!=Book.HEROES[state.hero].hp or state.hp>state.max_hp: return false
	if state.get("phase") not in ["map","battle","shop","draft","relic","guest","upgrade","copy","rest","passage","wanderer"]: return false
	if state.step not in range(8) or (state.step == STOPS) != (state.phase in ["passage","wanderer"]): return false
	if state.step == STOPS and state.act==2: return false
	if state.route.size()!=state.step or state.deck.size()<5 or state.relics.size()>3 or state.friends.size()>2: return false
	for step in state.route:
		if step not in ["start","nest","shop","theatre","forge","cross","camp","shrine","gate","risk","boss"]: return false
	for world in state.past:
		if world not in range(6): return false
	for hero in state.friends:
		if not Book.HEROES.has(hero) or hero==state.hero: return false
	for code in state.deck:
		if not code is String or not Book.CARDS.has(Book.base(code)): return false
	for id in state.relics:
		if not Book.RELICS.has(id): return false
	var kept = state.get("reserved","")
	if kept!="" and (kept not in state.deck or state.step!=STOPS-1 or state.phase not in ["map","battle"]): return false
	if not _valid_stop(state): return false
	s = state.duplicate(true)
	s.reserved = kept
	fight = null
	if s.phase == "battle": _start_fight()
	return true


func _valid_stop(state: Dictionary) -> bool:
	for route in state.missed:
		if not route is Dictionary or not route.get("title") is String or not route.get("id") is String: return false
	if state.phase == "wanderer":
		if state.offers.size()!=2: return false
		for offer in state.offers:
			if offer not in state.missed: return false
	if state.phase in ["map","passage","wanderer"]: return true
	var c: Dictionary = state.choice
	if not c.get("title") is String or not c.get("id") is String: return false
	if state.phase in ["battle","draft","relic"]:
		if c.get("type")!="battle" or not Foes.LIMITS.has(c.get("tier")): return false
		if not c.get("enemies") is Array or c.enemies.is_empty() or c.enemies.size()>Foes.LIMITS[c.tier][0]: return false
		for id in c.enemies:
			if not Foes.MONSTERS.has(id): return false
	elif c.get("type")!=state.phase: return false
	match state.phase:
		"guest":
			if not Book.HEROES.has(c.get("guest")) or c.guest==state.hero: return false
		"draft":
			if state.offers.size()!=3: return false
			for code in state.offers:
				if not code is String or not Book.CARDS.has(Book.base(code)): return false
		"relic":
			if state.offers.size()!=2: return false
			for id in state.offers:
				if not Book.RELICS.has(id): return false
		"shop":
			var shop: Dictionary = state.shop
			if not shop.get("refresh") is int or not shop.get("cut") is bool: return false
			if shop.get("relic")!="" and not Book.RELICS.has(shop.get("relic")): return false
			if not shop.get("price") is int or shop.price<0: return false
			if not shop.get("cards") is Array or shop.cards.size()!=3: return false
			if not shop.get("costs") is Array or shop.costs.size()!=3: return false
			for code in shop.cards:
				if not code is String or (code!="" and not Book.CARDS.has(Book.base(code))): return false
			for price in shop.costs:
				if not price is int or price<0: return false
	return true
