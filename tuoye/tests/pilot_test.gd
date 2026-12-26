extends SceneTree
## 用完全公开的走位与选牌操作走通三幕。只验证可达性、卡死和数量级，不替代真人试玩。
const Journey := preload("res://core/journey.gd")
const Book := preload("res://core/catalog.gd")
const Battle := preload("res://core/battle.gd")
const Foes := preload("res://core/foes.gd")
const PICKS := ["speed","step","tangle","needle","stitch","light","spark","moth","anvil","quake","brace","still"]
const PRIORITY := ["shuttle","mirror","clapper","sun","lotus","fire","ring","scarab","jade_eye","jade","thorn","leaf","trap","pin","fan","crane","arrow","seed","horn","fang","glass","drum","gourd","dice"]
var failures := 0
var routes := 0
var starter_only := false
var promise_guests := []
var period := 12
var lost_hp := 0
var enemy_hits := 0


func _initialize() -> void:
	for gap in [0,36,12]:
		period = gap
		_sample()
	print("PILOT runs=%d failures=%d" % [routes,failures])
	quit(int(failures > 0))


func _sample() -> void:
	var count := 32 if "--extended" in OS.get_cmdline_user_args() else 8
	for hero in Book.HEROES:
		lost_hp = 0
		enemy_hits = 0
		var wins := 0
		var actions := 0
		var rounds := 0
		var best := 0
		var remaining := 0
		for i in count:
			var run := Journey.new()
			run.begin(hero,301 + i, i % 2)
			_play(run,i)
			if run.s.phase == "clear": wins += 1
			remaining += run.s.hp
			actions += run.s.played
			rounds += run.s.turns
			best = maxi(run.s.best,best)
		print("PILOT %s gap=%d wins=%d/%d mean_hp=%.1f lost=%.1f hits=%.1f plays=%.1f rounds=%.1f best=%d" % [
			hero,period,wins,count,float(remaining)/count,float(lost_hp)/count,float(enemy_hits)/count,
			float(actions)/count,float(rounds)/count,best])
		if period in [-1,-2] and wins==count:
			printerr("FAIL ",hero," 无视敌人意图仍能通过全部样本")
			failures += 1
		if wins == 0 and period == 12: failures += 1


func _play(j: Journey, variant: int) -> void:
	for n in 230:
		var s := j.s
		if starter_only:
			if s.deck!=Book.HEROES[s.hero].starter or not s.relics.is_empty():
				failures+=1
				return
			if s.phase=="draft":
				j.draft(-1)
				continue
			if s.phase in ["trim","shop","upgrade","copy","relic"]:
				j.leave()
				continue
		match s.phase:
			"map":
				j.travel(route_option(j,variant))
			"battle":
				_fight(j.fight)
				if j.fight.active():
					printerr("卡住 ",s.hero," ",s.world," ",s.step)
					failures += 1
					return
				lost_hp += s.hp - j.fight.s.hp
				j.resolve()
			"event":
				j.accept(deal_option(j,starter_only))
			"trim":
				if not j.edit(maxi(s.deck.find("guard"),0)): j.leave()
			"shop":
				if s.relics.size() < 3: j.equip(s.shop.relic)
				if s.deck.has("guard"): j.edit(s.deck.find("guard"))
				j.leave()
			"draft":
				var index := -1
				for i in s.offers.size():
					if Book.base(s.offers[i]) in PICKS:
						index = i
						break
				j.draft(index)
			"upgrade","copy":
				for i in s.deck.size():
					if Book.base(s.deck[i]) in PICKS and j.edit(i): break
				if s.phase != "map": j.leave()
			"relic":
				var taken := false
				for id in PRIORITY:
					if id not in s.offers: continue
					if s.relics.size() < 3:
						taken = j.equip(id)
					else:
						for k in 3:
							if PRIORITY.find(s.relics[k]) > PRIORITY.find(id):
								taken = j.equip(id,k)
								break
					if taken: break
				if not taken: j.leave()
			"passage":
				j.sail((s.act + 1)*2 + ((variant >> (s.act+1)) % 2))
			"wanderer": j.souvenir(0,true,j.souvenir_guest(0) in promise_guests)
			"guest": j.choose_guest(s.choice.guest in promise_guests)
			"rest": j.leave()
			"lost","clear":
				routes += 1
				return
	failures += 1


static func route_option(j: Journey, variant: int) -> int:
	var s := j.s
	if j.choice_index("nest") >= 0:
		var shop := j.choice_index("shop")
		return shop if shop >= 0 and (variant+s.act)%3 != 0 else j.choice_index("nest")
	if j.choice_index("camp")>=0 and s.hp < s.max_hp*0.52: return j.choice_index("camp")
	if j.choice_index("shrine")>=0: return j.choice_index("shrine")
	if j.choice_index("risk")>=0 and s.hp>32 and j.choice_index("gate")>=0: return j.choice_index("risk")
	for id in ["forge","local","camp","coins","spring"]:
		if j.choice_index(id)>=0: return j.choice_index(id)
	for item in j.choices():
		if item.type=="event": return j.choice_index(item.id)
	for id in ["patrol","gate","cross","start","boss"]:
		if j.choice_index(id)>=0: return j.choice_index(id)
	return 0


static func deal_option(j: Journey, keep_deck := false) -> int:
	var deals := j.local_deals()
	var best := -1
	var value := -INF
	for i in deals.size():
		var d: Dictionary = deals[i]
		if not j.deal_allowed(d): continue
		if keep_deck and (d.has("card") or d.has("upgrade") or d.has("swap")): continue
		var score: float = mini(j.s.max_hp-j.s.hp,d.get("life",0)) + d.get("energy",0)*6 + d.get("draw",0)*2
		score += d.get("armor",0)*0.26
		if not d.has("result"):
			score += d.get("coins",0)*0.2+d.get("upgrade",[]).size()*5
		if Book.base(d.get("card","")) in PICKS: score += 5
		if value<score:
			best = i
			value = score
	return best


static func best_card(b: Battle) -> int:
	var which := -1
	var value := -1.0
	for k in b.s.hand.size():
		var p := b.preview(k)
		if not p.reason.is_empty(): continue
		var score: float = p.damage + p.absorbed + p.armor * 0.47 + p.drawn * 7 + (p.energy-b.s.energy)*7
		score += (p.chime-b.s.chime)*0.62 + (p.lamps-b.s.lamps)*4.2
		score += (p.lines-b.target().lines)*1.1 + (20 if p.dead else 0)
		if score > value:
			which = k
			value = score
	return which


func _fight(b: Battle) -> void:
	for turn in 40:
		if not b.active(): return
		for card in 70:
			if not b.active(): return
			var which := best_card(b)
			if which == -1: break
			if not b.play(which):
				failures += 1
				return
		if not b.active(): return
		b.toggle()
		var dir := Vector2.ZERO
		for step in 240:
			if b.s.phase != "live": break
			if period > 0 and step % period == 0: dir = avoid(b)
			b.tick(1.0/60,dir)
		for event in b.events:
			if event.kind == "hurt": enemy_hits += 1
		b.events.clear()


static func avoid(b: Battle) -> Vector2:
	var best := Vector2.ZERO
	var lowest := 1e7
	for d in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT,
			Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
		var score := 0.0
		for foe in b.s.foes:
			var move: Dictionary = foe.intent
			if move.is_empty() or move.done or move.id in Foes.SUPPORT: continue
			var left: float = move.time - b.s.elapsed
			var pos := Foes.floor_point(b.s.pos + d.normalized() * Foes.SCALE * Battle.WALK * minf(0.8,left))
			if Foes.contains(move,pos): score += move.damage / (left + 0.2)
		if score < lowest:
			lowest = score
			best = d
	return best
