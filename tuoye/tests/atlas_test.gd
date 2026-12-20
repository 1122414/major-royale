extends SceneTree
## 不用固定站序推断可达性。逐边传播最短战斗数、分支和最少可选事件。
const Journey := preload("res://core/journey.gd")
const Roads := preload("res://ui/roads.gd")
const Paths := preload("res://tests/paths.gd")
const Book := preload("res://core/catalog.gd")
const Map := Journey.Itinerary
var checks := 0
var failures := 0
var entries := 0
var maps := 0
var sizes := {}
var market_rows := {}
var visited := {}
var min_battles := 48
var max_battles := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures<=8: printerr("FAIL ",message)


func _initialize() -> void:
	for seed_num in 150:
		var j := Journey.new()
		j.begin("fei",4400+seed_num)
		var bag := {}
		for world in 6:
			j.s.world = world
			j.s.act = world/2
			j.s.merchant = "open" if world<2 or seed_num%3 else "won"
			j._make_plan()
			_graph(j)
			if world%2!=seed_num%2: continue
			for row in j.s.plan:
				for id in row:
					if not Journey.Tales.DATA.has(id): continue
					check(not bag.has(id),"跨幕不重复旅途传闻")
					bag[id] = true
		check(bag.size()==18,"一局三幕能看到十八种传闻")
	for hero in Book.HEROES:
		_interactions(hero)
		_trade_prices(hero)
	_legacy()
	print("ATLAS checks=%d maps=%d cells=%d sizes=%s combat_range=%d-%d events=%d failures=%d" % [
		checks,maps,entries,sizes,min_battles,max_battles,visited.size(),failures])
	quit(int(failures>0))


func _trade_prices(hero: String) -> void:
	for id in ["blade","toy"]:
		var j := Journey.new()
		j.begin(hero,8821 if id=="blade" else 8826)
		check(Paths.reach(j,id) and j.travel(j.choice_index(id)),"到达付费奇遇 "+id)
		var blood: bool = id=="blade"
		var balance := "hp" if blood else "gold"
		var price := 5 if blood else 8
		var minimum := 6 if blood else 8
		var saved := j.s.duplicate(true)
		for amount in [minimum-1,minimum,minimum+1]:
			saved[balance] = amount
			check(j.restore(saved),"奇遇交易前续档")
			var offer: Dictionary = j.local_deals()[0]
			check(offer.detail.contains("失去 5 生命" if blood else "花 8 金"),"标明实际代价")
			var before := j.s.duplicate(true)
			if amount<minimum:
				check(not j.deal_allowed(offer) and not j.accept(0) and j.s==before,"余额不足或会致命，不能白拿卡牌")
			else:
				check(j.accept(0) and j.s[balance]==amount-price and j.s.deck==before.deck+[offer.card],"支付指定价格后只得一张牌")


func _graph(j: Journey) -> void:
	var s := j.s
	check(j.total_steps()==16 and j.restore(s),"新路网可读")
	s = j.s
	var roads := Roads.new()
	var points := {}
	var cells := []
	var routes := {"start":[1,1]}
	var stories := 0
	for i in j.total_steps():
		var row: Array = s.plan[i]
		cells.append_array(row)
		if "shop" in row: market_rows[i] = true
		for id in row:
			if Journey.Tales.DATA.has(id): stories += 1
			points[roads.anchor(s,i,id)] = true
		if i==0: continue
		var next := {}
		for prev in routes:
			var edges := 0
			for id in row:
				if not Map.linked(s.plan,i,prev,id): continue
				edges += 1
				var before: Array = next.get(id,[99,0])
				var fight := int(id in ["start","nest","cross","risk","gate","boss","cache","patrol","convoy","flank"])
				next[id] = [mini(routes[prev][0]+fight,before[0]),maxi(routes[prev][1]+fight,before[1])]
			check(edges>=1 and edges<=3,"每处均有出口，下一站最多三处可选")
		check(next.size()==row.size(),"每一列所有地点都能被访问")
		routes = next
	min_battles = mini(min_battles,routes.boss[0])
	max_battles = maxi(max_battles,routes.boss[1])
	check(routes.boss[0]>=5 and routes.boss[0]<=8 and routes.boss[1]>=10,"有轻装探索和多战斗两条路线")
	check(points.size()==cells.size(),"整幕所有站点独立落脚")
	check(cells.size() in range(48,52) and stories==6 and cells.count("local")==1,"本幕数量和七处事件")
	check(cells.count("shop")==int(s.merchant=="open"),"阿玖停业后无商店")
	sizes[cells.size()] = sizes.get(cells.size(),0)+1
	entries += cells.size()
	maps += 1


func _interactions(hero: String) -> void:
	for n in 18:
		var j := Journey.new()
		j.begin(hero,8821+n)
		for id in Journey.Tales.DATA:
			j.s.step = 0
			j.s.route = []
			if not Paths.reach(j,id): continue
			j.s.gold = 61
			j.s.hp = 32
			j.s.relics = ["thorn","fire"]
			j.s.deck[0] = Book.base(j.s.deck[0])+"+"
			var step: int = j.s.step
			check(j.travel(j.choice_index(id)),"进入 "+id)
			var saved := j.s.duplicate(true)
			var offers := j.local_deals()
			check(offers.size()==2 and j.restore(saved) and j.local_deals()==offers,"传闻报价读档一致 "+id)
			if id=="puppet":
				check(offers[0].card==saved.deck[0] and not offers[0].detail.contains("恢复") and offers[0].life==0,
					"有强化牌时只复制，不承诺额外治疗")
				var plain := Journey.new()
				var state := saved.duplicate(true)
				state.deck[0] = Book.base(state.deck[0])
				check(plain.restore(state),"羊角戏班普通牌组读档")
				var copy: Dictionary = plain.local_deals()[0]
				check(copy.detail.contains("恢复 2 生命") and copy.detail.contains(Book.read(copy.card).name),
					"无强化牌时预告复制的牌和额外治疗")
				check(plain.accept(0) and plain.s.hp==34 and plain.s.deck==state.deck+[copy.card],"复制普通牌并恢复 2 生命")
			for i in 2:
				var d: Dictionary = offers[i]
				var outcome := Journey.new()
				check(outcome.restore(saved),"分支初始状态")
				if not outcome.deal_allowed(d): continue
				check(outcome.accept(i) and not outcome.accept(i),"选择不可重复")
				if d.has("edit"): check(outcome.restore(outcome.s) and outcome.edit(0),"删牌选择后读档")
				var s := outcome.s
				check(s.step==step+1 and s.phase=="map" and s.route.back()==id,"事件正确推进")
				check(s.hp==saved.hp+d.get("life",0) and s.gold==saved.gold+d.get("coins",0),"实际扣款与预览一致")
				if d.has("swap"): check(s.relics[d.swap]==d.relic and s.relics.size()==2,"遗物原位互换")
				if d.has("card"): check(d.card in s.deck and s.deck.size()==saved.deck.size()+int(not d.has("replace")),"给牌或换牌")
				for x in d.get("upgrade",[]): check(s.deck[x]==saved.deck[x]+"+","签文、淬炼实际强化")
				if not s.boon.is_empty():
					var held: Dictionary = s.boon.duplicate()
					check(outcome.restore(s) and outcome.s.boon==held,"补给可以跨站读档")
					check(Paths.reach(outcome,"boss") and outcome.travel(0),"带补给进入首领战")
					var battle := outcome.fight.s
					check(battle.energy==3+d.get("energy",0) and battle.hand.size()==5+d.get("draw",0)
						and battle.armor==d.get("armor",0),"首轮补给数值")
					check(outcome.restore(outcome.s) and outcome.fight.s.hand==battle.hand and outcome.fight.s.energy==battle.energy,"重进战斗重放")
					outcome.fight.s.phase = "win"
					check(outcome.resolve() and outcome.s.boon.is_empty(),"每份补给只用一场")
				visited[id+str(i)] = true
			j.s.hp = 1
			j.s.gold = 0
			j.s.relics = []
			j.s.deck = ["guard+","guard+","guard+","guard+","guard+"]
			var valid := 0
			for d in j.local_deals():
				if j.deal_allowed(d): valid += 1
				if d.get("stake",0)>0 or d.get("life",0)<0 or d.get("coins",0)<0:
					check(not j.deal_allowed(d),"无本金、费用不足或致命不能交易")
			check(valid>0,"极限条件下仍能离开 "+id)
			j.begin(hero,8821+n)
	check(visited.size()==36,"每个事件的两种结算均已覆盖")


func _legacy() -> void:
	var j := Journey.new()
	j.begin("fei",42)
	var s := j.s
	s.version = 2
	s.erase("boon")
	s.missed = [{"id":"camp","title":"篝火营地"},{"id":"shop","title":"阿玖市集"}]
	s.plan = [["start"],["cross","local"],["nest","shop"],["theatre","forge"],["camp","shrine"],["gate","risk"],["boss"]]
	s.route = ["start","local","nest","theatre","shrine","gate"]
	s.step = 6
	check(j.restore(s) and j.total_steps()==7 and j.reserve(0) and j.travel(0),"旧版随机档保留七站并可指定起手")
	check(j.restore(j.s) and j.fight.s.tier=="boss","旧首领重开")
	j.fight.s.phase = "win"
	check(j.resolve() and j.draft(-1) and j.leave(),"旧首领奖励")
	if j.s.phase=="wanderer": check(not j.souvenir(0,true).is_empty(),"完成旧版拾途者")
	check(j.sail(3) and j.total_steps()==16 and j.restore(j.s),"换乘后才升级新路网")
	var bad := j.s.duplicate(true)
	bad.plan[1]=["start"]
	check(not j.restore(bad),"无法前进的异常路网不载入")
	bad = j.s.duplicate(true)
	bad.boon = {"draw":"many"}
	check(not j.restore(bad),"补给类型异常不载入")
