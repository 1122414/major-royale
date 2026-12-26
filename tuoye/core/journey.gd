extends RefCounted
## 一局的路线、交易和奖励。按地点及种子生成内容，不因开关面板或读档改变。
const Book := preload("res://core/catalog.gd")
const Battle := preload("res://core/battle.gd")
const Ascent := preload("res://core/ascent.gd")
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
	[["caller","guard"],["ranger","crane"],["drum","guard","chick"],["ranger","caller","crane"]],
	[["guard","drum"],["caller","spider"],["crane","drum","chick"],["spider","ranger","drum"]],
	[["lion","ranger"],["guard","lion","crane"],["spider","lion","chick"],["ranger","caller","lion"]],
	[["ray","ranger"],["caller","ray"],["ray","crane","chick"],["lantern","ray","spider"]],
	[["viper","ranger","guard"],["viper","lantern","chick"],["caller","viper","ranger"],["spider","drum","viper"]],
	[["crane","ranger","spider"],["crane","ray","guard"],["ranger","guard","crane"],["crane","caller","drum"]],
]
const ELITES := [
	["caller","ranger","crane"],["drum","spider","ranger"],["lion","drum","spider"],
	["ray","crane","ranger"],["viper","caller","drum"],["crane","viper","spider"],
]
const LOCAL := [
	["鹿灯彩铺","用小钱换紫卡，或直接拿彩金。"],
	["替身戏台","复制一张牌，或免费删一张牌。"],
	["地心熔炉","用生命连锻两张牌，或取走炉金。"],
	["回声泉","回复生命，或带走一份回响。"],
	["血契当铺","用生命换金，或免费删一张牌。"],
	["蜕梦花池","将一张白卡化为金卡，或取走花露。"],
]
const Itinerary := preload("res://core/itinerary.gd")
const Tales := preload("res://core/tales.gd")
const CLASSIC := Itinerary.CLASSIC
const STOPS := Itinerary.STOPS
const RESERVE_COST := 25
const SAVE_VERSION := 5
const PROMISE_USES := 2
var s: Dictionary = {}
var fight: Battle


func begin(hero: String, seed_number: int, world: int = 0, alternate: bool = false, level: int = 0) -> void:
	level = clampi(level,Ascent.BASE,Ascent.STORM)
	var data: Dictionary = Book.HEROES[hero]
	s = {"version":SAVE_VERSION,"seed":seed_number,"hero":hero,"hp":data.hp,"max_hp":data.hp,
		"aid":{"random":1},
		"level":level,"gold":26 if level>=Ascent.TOLL else 42,"deck":data.starter.duplicate(),"friends":[],"relics":[],"act":0,"step":0,
		"world":clampi(world,0,1),"route":[],"past":[],"legs":[],"phase":"map","choice":{},"offers":[],
		"found":false,"shop":{},"removed":0,"last":"","kills":0,"best":0,"played":0,"stops":0,
		"avoided":0,"turns":0,"time":0.0,"alts":alternate,"reward":0,"merchant":"open","plan":[],"boon":{},"missed":[],"reserved":""}
	_make_plan()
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
	# 即便已用完承诺，也保留这位旅人的名字，不能再从另一条路补拿被动。
	for hero in s.aid: guests.erase(hero)
	if guests.is_empty():
		return ""
	return Book.shuffled(guests,_rng(8))[0]


func _make_plan() -> void:
	s.plan = Itinerary.generate(s,_rng(241))


func total_steps() -> int:
	return s.plan.size()


func boon_text() -> String:
	var effects := PackedStringArray()
	for key in ["energy","armor","draw"]:
		if s.boon.get(key,0)==0: continue
		var name_text: String = {"energy":"能量","armor":"护甲","draw":"抽牌"}[key]
		effects.append(name_text+" %+d" % s.boon[key])
	return "" if effects.is_empty() else "下战首轮    "+"    ".join(effects)


func _matchup(index: int) -> Array:
	var base: Array = FIGHTS[s.world][index].duplicate()
	if (s.act == 0 and index == 0) or _rng(17).randi_range(0,2) > 0:
		return base
	var options := ["spider","guard","ranger","caller","lantern","lion","drum","crane","ray","viper"]
	for id in base: options.erase(id)
	base[base.size() - 1] = Book.shuffled(options, _rng(9))[0]
	return base


func _stop(id: String, title: String, type: String, gain: String, cost: String,
		enemies: Array = [], tier: String = "normal") -> Dictionary:
	return {"id":id,"title":title,"type":type,"gain":gain,"cost":cost,"enemies":enemies,"tier":tier}


func rest_value() -> int:
	return (28 if "gourd" in s.relics else 18) - (6 if s.level>=Ascent.ASHES else 0)


func node(id: String) -> Dictionary:
	var p := place()
	if Tales.DATA.has(id):
		var tale: Array = Tales.DATA[id]
		return _stop(id,tale[1],"event",tale[2],"旅途奇遇，二选一。")
	match id:
		"start": return _stop(id,p[1],"battle","清出落脚点，得 10 金和一次选牌。","点击敌人可切换攻击目标。",_matchup(0))
		"nest":
			var cost := "去市集的路会关闭。" if s.merchant == "open" else "赶路会错过运金队。"
			return _stop(id,p[2],"battle","击败守卫，开启后续的复制岔路。",cost,_matchup(1))
		"shop": return _stop(id,"阿玖市集","shop","买牌、换货、删牌或挑战阿玖。","逛市集会错过本幕的复制岔路。")
		"flank": return _stop(id,"运金队","battle","拦下车队，得 22 金和一次选牌。","走此路将错过复制。",_matchup(3))
		"theatre": return _stop(id,p[3],"copy","复制一张牌，保留强化。","只有打赢守卫才会开放。")
		"forge": return _stop(id,"铁匠铺","upgrade","免费强化一张牌。","选择前可以对比强化效果。")
		"cross": return _stop(id,p[4],"battle","冲过伏击，得 10 金和一次选牌。","优先解决会为同伴加护甲的敌人。",_matchup(2))
		"cache": return _stop(id,"封印宝匣","battle","得 16 金，必出紫阶以上的选项。","宝匣守卫开场各有 8 护甲。",ELITES[s.world])
		"shrine":
			var guest := _friend()
			var aid := _stop(id,p[5],"guest","","")
			aid.guest = guest
			if guest.is_empty():
				aid.gain = "两位旅人留下礼物，可再强化一张。"
				aid.type = "upgrade"
			else:
				aid.gain = "遇见%s。学会「%s」或换 %d 次指定求援。" % [Book.HEROES[guest].name,Book.HEROES[guest].gift,PROMISE_USES]
				aid.cost = "技艺持续到旅程结束。求援随机出牌，可能用光能量。"
			return aid
		"camp": return _stop(id,"篝火营地","rest","恢复 %d 生命，或免费删牌。" % rest_value(),"删牌和恢复只能选一项。")
		"gate": return _stop(id,"巡夜队","battle","得 10 金和一次选牌。","普通遭遇不会掉落遗物。",_matchup(3))
		"risk": return _stop(id,"挑战精英","battle","得 18 金、一次选牌和一件遗物。","血量更高，选牌至少出现一张紫或金。",ELITES[s.world],"elite")
		"boss": return _stop(id,p[6],"battle","击败%s，结束本幕。" % Foes.MONSTERS[boss_id()][0],Foes.TIPS[boss_id()],[boss_id()],"boss")
		"patrol": return _stop(id,"落单哨兵","battle","得 7 金和一次选牌。","哨兵独自迎战，开场有 12 护甲。",[FIGHTS[s.world][1][0]])
		"convoy": return _stop(id,"押镖队","battle","得 15 金和一次选牌。","镖师们开场各有 4 护甲。",_matchup(3))
		"coins": return _stop(id,"失物匣","pickup","直接拾取 6 金。","不触发战斗。")
		"spring": return _stop(id,"小茶摊","pickup","直接恢复 5 生命。","不触发战斗。")
		"local": return _stop(id,LOCAL[s.world][0],"event",LOCAL[s.world][1],"本地奇遇，二选一。")
	return {}


func choices() -> Array:
	if s.phase != "map": return []
	var result := []
	for id in s.plan[s.step]:
		if not Itinerary.available(s,id): continue
		result.append(node(id))
	return result


func choice_index(id: String) -> int:
	var options := choices()
	for i in options.size():
		if options[i].id == id: return i
	return -1


func travel(index: int) -> bool:
	var path := choices()
	if index < 0 or index >= path.size():
		return false
	s.choice = path[index]
	for i in path.size():
		if i == index: continue
		var missed: Dictionary = path[i]
		s.missed.append({"id":missed.id,"title":missed.title})
	s.phase = s.choice.type
	match s.phase:
		"battle":
			_start_fight()
		"pickup":
			if s.choice.id=="coins":
				s.gold += 6
				s.last = "打开失物匣，得 6 金。"
			else:
				s.last = "喝了杯热茶，恢复 %d 生命。" % heal(5)
			_finish()
		"shop":
			s.shop = {"refresh":0,"cut":false}
			_stock()
	return true


func reserve(index: int) -> bool:
	if s.phase != "map" or s.step != total_steps()-1 or not s.reserved.is_empty(): return false
	if index < 0 or index >= s.deck.size() or s.gold < RESERVE_COST: return false
	s.gold -= RESERVE_COST
	s.reserved = s.deck[index]
	s.last = "「%s」会出现在这场首领战的起手里。" % Book.read(s.reserved).name
	return true


func _start_fight() -> void:
	fight = Battle.new()
	fight.start(s, s.choice.enemies, s.choice.tier, s.act, _rng(41).randi())
	var armor: int = {"cache":8,"patrol":12,"convoy":4}.get(s.choice.id,0)
	for foe in fight.s.foes: foe.armor += armor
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
		wanted = wanted.slice(0,fight.s.hand.size())
		var stack: Array = fight.s.deck + fight.s.hand
		for code in wanted: stack.erase(code)
		fight.s.deck = stack
		fight.s.hand = wanted.duplicate()


func _tally(target: Dictionary, end: Dictionary) -> void:
	target.best = maxi(target.best,end.best)
	target.avoided += end.avoided
	target.played += end.played
	target.stops += end.stopped
	target.turns += end.round


func checkpoint() -> Dictionary:
	# 同一场保存多次都从未结算的旅程重算。读档会重打本场，已出的牌继续计入实绩。
	var copy := s.duplicate(true)
	if fight!=null and s.phase=="battle" and (fight.s.played>0 or fight.s.elapsed>0 or fight.s.round>1):
		_tally(copy,fight.s)
	return copy


func leg() -> Dictionary:
	var places := []
	for id in s.route: places.append(node(id).title)
	if not s.choice.is_empty() and s.step<total_steps(): places.append(s.choice.title)
	return {"world":s.world,"size":total_steps(),"places":places}


func resolve() -> bool:
	if s.phase != "battle" or fight == null or fight.active(): return false
	var end := fight.s
	s.reserved = ""
	s.boon = {}
	s.hp = end.hp
	# 读档从战前重打，求援和本场其他消耗一样随战果一起结算，包含阿玖单挑。
	s.aid = end.aid.duplicate()
	_tally(s,end)
	fight = null
	if s.choice.tier == "duel":
		_settle_raid(end.phase == "win")
		return true
	if end.phase == "lose":
		s.cause = end.get("cause",s.choice.title)
		s.phase = "lost"
		return true
	s.kills += 1
	_victory_relics()
	s.reward = {"normal":10,"elite":18,"boss":25}[s.choice.tier]
	if s.choice.id == "flank": s.reward = 22
	s.reward = {"cache":16,"convoy":15,"patrol":7}.get(s.choice.id,s.reward)
	s.gold += s.reward
	if s.act == 2 and s.step == total_steps()-1:
		s.phase = "clear"
		return true
	s.phase = "draft"
	_draft_cards()
	return true


func _victory_relics() -> void:
	var low: bool = s.hp*2 < s.max_hp
	if "jade" in s.relics: heal(5)
	if low and "seed" in s.relics: heal(8)


func _draft_cards() -> void:
	var rng := _rng(111)
	var weights: Array = {"normal":[50,33,14,3],"elite":[20,37,33,10],"boss":[5,30,43,22]}[s.choice.tier]
	var first := weights
	if s.choice.tier == "elite" or s.choice.id == "cache": first = [0,0,82,18]
	if s.choice.tier == "boss": first = [0,0,0,1]
	var pool := Book.pool(s.hero)
	# 第一张始终来自当前角色。稀有度和强化分别决定，强化不修改等阶。
	var signature := Book.offer(Book.HEROES[s.hero].pool,first,rng)
	pool.erase(signature)
	s.offers = [signature]
	for i in 2:
		var next := Book.offer(pool,weights,rng)
		pool.erase(next)
		s.offers.append(next)
	if s.choice.tier == "boss" or (s.act > 0 and _rng(31).randf() < 0.32):
		s.offers[0] += "+"


func _settle_raid(won: bool) -> void:
	s.phase = "spoils"
	s.merchant = "won" if won else "lost"
	s.reward = 0
	if not won:
		s.hp = 1
		s.last = "阿玖放你一马，只剩 1 生命。市集不再营业。"
		return
	s.kills += 1
	_victory_relics()
	for code in s.shop.cards:
		if code != "": s.deck.append(code)
	var relic: String = s.shop.relic
	if relic != "" and s.relics.size() < 3:
		s.relics.append(relic)
	s.last = "剩余商品归你了。阿玖收了摊。"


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
		if s.merchant != "open" or s.shop.relic != id or s.gold < s.shop.price: return false
		s.gold -= s.shop.price
		s.shop.relic = ""
	elif s.phase == "relic":
		if id not in s.offers: return false
	elif s.phase == "spoils":
		if not pending_loot() or s.shop.relic != id: return false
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
	var rng := _rng(127+n)
	var pool := Book.pool(s.hero)
	for code in s.shop.get("stock",[]):
		pool.erase(Book.base(code))
	var cards := []
	var prices := []
	for i in 3:
		var weights: Array = [[65,35,0,0],[15,40,36,9],[10,43,37,10]][i]
		var code := Book.offer(pool,weights,rng)
		pool.erase(code)
		cards.append(code + ("+" if i==2 else ""))
		prices.append(Ascent.price([14,18,25,34][Book.grade(code)] + (9 if i==2 else 0),s.level))
	s.shop.stock = cards.duplicate()
	s.shop.cards = cards
	s.shop.costs = prices
	var relics := _relics(4,512+n)
	if n > 0:
		relics.erase(s.shop.get("relic",""))
		relics = Book.shuffled(relics,rng)
	s.shop.relic = relics[0]
	s.shop.price = Ascent.price(45 if s.shop.relic == Book.HEROES[s.hero].signature else 36,s.level)


func refresh_cost() -> int:
	return 0 if "dice" in s.relics and s.shop.get("refresh",0)==0 else 5


func refresh() -> bool:
	if s.phase != "shop" or s.merchant != "open" or s.gold < refresh_cost(): return false
	s.gold -= refresh_cost()
	s.shop.refresh += 1
	_stock()
	return true


func can_raid() -> bool:
	if s.phase != "shop" or s.merchant != "open": return false
	return s.shop.relic != "" or s.shop.cards.any(func(code): return code != "")


func raid() -> bool:
	if not can_raid(): return false
	# 开战即封店。战斗重开只允许重试原库存，不能返回购物或刷新。
	s.merchant = "duel"
	s.choice = _stop("shop","阿玖的最后一单","battle","","",["ajiu"],"duel")
	s.phase = "battle"
	_start_fight()
	return true


func pending_loot() -> bool:
	return s.phase == "spoils" and s.merchant == "won" and s.shop.relic != "" and s.shop.relic not in s.relics


func buy(index: int) -> bool:
	if s.phase != "shop" or s.merchant != "open" or index < 0 or index >= s.shop.cards.size(): return false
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
		"shop","rest","trim":
			if s.deck.size() <= 5: return false
			if s.phase == "shop":
				if s.merchant != "open" or s.shop.cut or s.gold < cut_cost(): return false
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


# 先生成具体的两份报价，界面、支付和读档后使用同一份确定性结果。
func local_deals() -> Array:
	if s.phase != "event": return []
	var rng := _rng(814)
	if Tales.DATA.has(s.choice.id): return Tales.deals(s,rng)
	var pool: Array = Book.HEROES[s.hero].pool
	var gold := Book.offer(pool,[0,0,0,1],rng)
	var purple := Book.offer(pool,[0,0,1,0],rng)
	var trim := {"label":"轻装","detail":"免费删去一张牌","edit":"trim","valid":s.deck.size()>5}
	var copy := {"label":"留影","detail":"复制牌组中的一张牌","edit":"copy"}
	match s.world:
		0:
			return [{"label":"兑彩","detail":"得 14 金","coins":14},
				{"label":"拆灯","detail":"花 6 金，得紫卡「%s」" % Book.read(purple).name,"coins":-6,"card":purple}]
		1: return [copy,trim]
		2:
			var targets := []
			var titles := PackedStringArray()
			for i in Book.shuffled(range(s.deck.size()),rng):
				if s.deck[i].ends_with("+"): continue
				targets.append(i)
				titles.append(Book.read(s.deck[i]).name)
				if targets.size()==2: break
			var detail := "失去 8 生命，强化" + "、".join(titles) if targets.size()>0 else "所有牌都已强化"
			return [{"label":"血淬","detail":detail,"life":-8,"upgrade":targets,"valid":not targets.is_empty()},
				{"label":"拾金","detail":"得 20 金","coins":20}]
		3:
			return [{"label":"泉水","detail":"恢复 18 生命","life":18},
				{"label":"回声","detail":"获得强化牌「%s」" % Book.read(purple+"+").name,"card":purple+"+"}]
		4:
			return [{"label":"签契","detail":"失去 10 生命，得 45 金","life":-10,"coins":45},
				trim if s.deck.size()>5 else {"label":"作罢","detail":"恢复 6 生命","life":6}]
		5:
			var index := -1
			for i in Book.shuffled(range(s.deck.size()),rng):
				if Book.grade(s.deck[i]) == 0:
					index = i
					break
			var desc := "没有可转化的白卡" if index == -1 else "用「%s」换金卡「%s」" % [Book.read(s.deck[index]).name,Book.read(gold).name]
			return [{"label":"破茧","detail":desc,"replace":index,"card":gold,"valid":index>=0},
				{"label":"采露","detail":"恢复 12 生命，得 6 金","life":12,"coins":6}]
	return []


func deal_allowed(offer: Dictionary) -> bool:
	return (s.phase == "event" and offer.get("valid",true) and s.hp + offer.get("life",0)>0
		and s.gold>=offer.get("stake",0) and s.gold + offer.get("coins",0)>=0)


func accept(index: int) -> bool:
	var deals := local_deals()
	if index < 0 or index >= deals.size() or not deal_allowed(deals[index]): return false
	var deal: Dictionary = deals[index]
	if deal.has("edit"):
		s.phase = deal.edit
		s.choice.type = s.phase
		return true
	s.gold += deal.get("coins",0)
	var change: int = deal.get("life",0)
	if change > 0: heal(change)
	else: s.hp += change
	if deal.has("replace"):
		s.deck[deal.replace] = deal.card
	elif deal.has("card"):
		s.deck.append(deal.card)
	for i in deal.get("upgrade",[]): s.deck[i] += "+"
	if deal.has("swap"): s.relics[deal.swap] = deal.relic
	for key in ["energy","armor","draw"]:
		if deal.has(key): s.boon[key] = s.boon.get(key,0) + deal[key]
	s.last = deal.get("result",deal.detail)
	_finish()
	return true


func heal(value: int) -> int:
	var restored := mini(value, s.max_hp - s.hp)
	s.hp += restored
	return restored


func _guest_reward(guest: String, promise: bool, take: bool) -> String:
	if guest==s.hero or guest in s.friends or guest in s.aid or not Book.HEROES.has(guest): return ""
	var hero: Dictionary = Book.HEROES[guest]
	if promise:
		if take: s.aid[guest] = PROMISE_USES
		return "%s许下承诺，可指定求援 %d 次。" % [hero.name,PROMISE_USES]
	if take: s.friends.append(guest)
	return "%s传授了「%s」。" % [hero.name,hero.gift]


func choose_guest(promise: bool) -> bool:
	if s.phase!="guest": return false
	var reward := _guest_reward(s.choice.guest,promise,true)
	if reward.is_empty(): return false
	s.last = reward
	_finish()
	return true


func leave() -> bool:
	match s.phase:
		"rest":
			s.last = "篝火旁休息，恢复 %d 生命。" % heal(rest_value())
		"guest":
			return choose_guest(false)
		"shop":
			s.last = "告别阿玖，带着 %d 金上路。" % s.gold
		"spoils":
			if pending_loot():
				s.last = "拿走剩余卡牌，留下「%s」。" % Book.RELICS[s.shop.relic][0]
		"trim","copy","upgrade","relic":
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
	if s.step < total_steps():
		s.phase = "map"
		return
	s.past.append(s.world)
	s.phase = "passage"
	heal(15)
	if not s.found and (s.act == 1 or _rng(37).randf() < 0.4):
		s.found = true
		s.phase = "wanderer"
		s.offers = Book.shuffled(s.missed,_rng(53)).slice(0,2)


func souvenir_guest(index: int) -> String:
	if s.phase!="wanderer" or index<0 or index>=s.offers.size(): return ""
	return _friend() if s.offers[index].id in ["shrine","nest"] else ""


func souvenir(index: int, take: bool = false, promise: bool = false) -> String:
	if s.phase != "wanderer" or index < 0 or index >= s.offers.size(): return ""
	var id: String = s.offers[index].id
	var guest := souvenir_guest(index)
	if promise and guest.is_empty(): return ""
	var result := "拾回 25 金"
	if id == "camp" and s.hp < s.max_hp:
		result = "恢复 18 点生命"
		if take: heal(18)
	elif not guest.is_empty():
		result = _guest_reward(guest,promise,take)
	else:
		if take: s.gold += 25
	if take:
		s.offers = []
		s.phase = "passage"
		s.last = result
	return result


func sail(world: int) -> bool:
	if s.phase != "passage" or world / 2 != s.act + 1 or world >= WORLDS.size(): return false
	s.legs.append(leg())
	s.act += 1
	s.world = world
	s.route = []
	s.missed = []
	s.step = 0
	_make_plan()
	s.last = ""
	s.phase = "map"
	return true


static func valid_aid(aid: Variant, hero: String, friends: Array) -> bool:
	if not aid is Dictionary or not aid.has("random"): return false
	for id in aid:
		if not id is String or not aid[id] is int: return false
		if id!="random" and (not Book.HEROES.has(id) or id==hero or id in friends): return false
		if aid[id]<0 or aid[id]>(1 if id=="random" else PROMISE_USES): return false
	return true


func restore(state: Variant) -> bool:
	if not state is Dictionary or state.get("version") not in [1,2,3,4,SAVE_VERSION]: return false
	if state.version<SAVE_VERSION:
		state = state.duplicate(true)
		state.aid = {"random":1}
	if state.version<4:
		state.level = 0
		state.legs = []
		if state.version<3: state.boon = {}
	if state.version == 1:
		# 旧档保留所在幕的路线和已售商品，下一次换乘才启用新路网。
		state.plan = CLASSIC.duplicate(true)
		state.merchant = "open"
	if state.version<4:
		if state.version<3 and (not state.get("plan") is Array or state.plan.size()!=CLASSIC.size()): return false
		if not state.get("past") is Array or state.get("act") not in [0,1,2] or not state.act is int: return false
		for previous in state.past.slice(0,state.act):
			state.legs.append({"world":previous,"size":CLASSIC.size(),"places":[]})
	if state.version<SAVE_VERSION: state.version = SAVE_VERSION
	if not Ascent.valid(state.get("level")): return false
	if not state.get("boon") is Dictionary: return false
	for key in state.boon:
		if key not in ["energy","armor","draw"] or not state.boon[key] is int: return false
		if state.boon[key]<(-1 if key=="energy" else 0) or state.boon[key]>64: return false
	for key in ["hp","max_hp","gold","act","step","world","seed","removed","reward","best","turns","played","kills","stops","avoided"]:
		if not state.get(key) is int or state[key]<0: return false
	for key in ["deck","friends","relics","route","past","missed","offers"]:
		if not state.get(key) is Array: return false
	for key in ["choice","shop"]:
		if not state.get(key) is Dictionary: return false
	if not state.get("last") is String or not state.get("time") is float or not is_finite(state.time) or state.time<0: return false
	if not state.get("found") is bool or not state.get("alts") is bool: return false
	if not Book.HEROES.has(state.get("hero")) or state.world not in range(6) or state.act != state.world / 2: return false
	if state.hp<=0 or state.max_hp!=Book.HEROES[state.hero].hp or state.hp>state.max_hp: return false
	if state.get("phase") not in ["map","battle","shop","draft","relic","guest","upgrade","copy","rest","passage","wanderer","event","trim","spoils"]: return false
	if state.deck.size()<5 or state.relics.size()>3 or state.friends.size()>2: return false
	if state.get("merchant") not in ["open","duel","won","lost"]: return false
	if not Itinerary.valid(state): return false
	if not state.get("legs") is Array or state.legs.size()>state.act: return false
	for saved_leg in state.legs:
		if not valid_leg(saved_leg): return false
	for world in state.past:
		if world not in range(6): return false
	for hero in state.friends:
		if not Book.HEROES.has(hero) or hero==state.hero or state.friends.count(hero)>1: return false
	if not valid_aid(state.get("aid"),state.hero,state.friends): return false
	for code in state.deck:
		if not code is String or not Book.CARDS.has(Book.base(code)): return false
	for id in state.relics:
		if not Book.RELICS.has(id): return false
	var kept = state.get("reserved","")
	if kept!="" and (kept not in state.deck or state.step!=state.plan.size()-1 or state.phase not in ["map","battle"]): return false
	if not _valid_stop(state): return false
	s = state.duplicate(true)
	s.reserved = kept
	fight = null
	if s.phase == "battle": _start_fight()
	return true


static func valid_leg(value: Variant) -> bool:
	if not value is Dictionary or not value.get("world") is int or value.world not in range(6): return false
	if value.get("size") not in [CLASSIC.size(),STOPS] or not value.get("places") is Array: return false
	if value.places.size()>value.size: return false
	for title in value.places:
		if not title is String or title.is_empty() or title.length()>64: return false
	return true


func _valid_stop(state: Dictionary) -> bool:
	for route in state.missed:
		if not route is Dictionary or not route.get("title") is String or not route.get("id") is String: return false
	if state.phase == "wanderer":
		if state.offers.size()!=2: return false
		for offer in state.offers:
			if offer not in state.missed: return false
	if state.merchant == "duel" and state.phase != "battle": return false
	if state.phase in ["map","passage","wanderer"]: return true
	var c: Dictionary = state.choice
	if not c.get("title") is String or not c.get("id") is String: return false
	if not Itinerary.available(state,c.id): return false
	if state.phase in ["event","trim"] and c.id != "local" and not Tales.DATA.has(c.id): return false
	if state.phase == "shop" and (state.merchant!="open" or c.id!="shop"): return false
	if state.phase in ["battle","draft","relic","spoils"]:
		if c.get("type")!="battle" or not Foes.LIMITS.has(c.get("tier")): return false
		if not c.get("enemies") is Array or c.enemies.is_empty() or c.enemies.size()>Foes.LIMITS[c.tier][0]: return false
		if c.tier == "duel":
			if c.id!="shop" or c.enemies!=["ajiu"] or not _valid_shop(state.shop): return false
			if state.phase == "battle": return state.merchant == "duel"
			return state.phase == "spoils" and state.merchant in ["won","lost"]
		if state.phase=="spoils" or state.merchant=="duel": return false
		for id in c.enemies:
			if not Foes.MONSTERS.has(id) or id == "ajiu": return false
	elif c.get("type")!=state.phase: return false
	match state.phase:
		"guest":
			if not Book.HEROES.has(c.get("guest")) or c.guest==state.hero: return false
			if c.guest in state.friends or c.guest in state.aid: return false
		"draft":
			if state.offers.size()!=3: return false
			for code in state.offers:
				if not code is String or not Book.CARDS.has(Book.base(code)): return false
		"relic":
			if state.offers.size()!=2: return false
			for id in state.offers:
				if not Book.RELICS.has(id): return false
		"shop": return _valid_shop(state.shop)
	return true


func _valid_shop(shop: Dictionary) -> bool:
	if not shop.get("refresh") is int or shop.refresh < 0 or not shop.get("cut") is bool: return false
	if shop.get("relic")!="" and not Book.RELICS.has(shop.get("relic")): return false
	if not shop.get("price") is int or shop.price<0: return false
	if not shop.get("cards") is Array or shop.cards.size()!=3: return false
	if not shop.get("costs") is Array or shop.costs.size()!=3: return false
	if not shop.get("stock",[]) is Array or shop.get("stock",[]).size() not in [0,3]: return false
	for code in shop.cards + shop.get("stock",[]):
		if not code is String or (code!="" and not Book.CARDS.has(Book.base(code))): return false
	for price in shop.costs:
		if not price is int or price<0: return false
	return true
