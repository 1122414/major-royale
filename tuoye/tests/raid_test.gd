extends "res://tests/tactics_test.gd"
## 按公开预览出牌和破招，分别试主动应战和原地等待。种子、货物和通关条件固定。
var fights := 0
var cleared := 0


func _initialize() -> void:
	tactic = "judge"
	for city in 2:
		for hero in Book.HEROES:
			_trial(hero,city,301)
	print("RAID duels=%d cleared=%d breaks=%d failures=%d" % [fights,cleared,breaks,failures])
	quit(int(failures>0))


func _trial(hero: String, city: int, number: int) -> void:
	var j := Journey.new()
	# 商店位置随路网变动，从固定区间找一条保留首战后立即抢店的真实路线。
	for n in range(number,number+64):
		j.begin(hero,n,city)
		if "shop" in j.s.plan[1]:
			number = n
			break
	if not j.travel(0): return _fail("未能出发")
	_fight(j.fight)
	if not j.resolve() or not j.draft(-1) or not j.travel(j.choice_index("shop")):
		return _fail("首战后未进入市集")
	if not j.refresh() or not j.buy(0): return _fail("首战收入与换货、购买")
	var before := j.s.duplicate(true)
	for win in [false,true]:
		if not j.restore(before) or not j.raid(): return _fail("挑战入口")
		var b := j.fight
		if win:
			_fight(b)
		else:
			for turn in 12:
				if not b.active(): break
				b.toggle()
				for step in 240: b.tick(1.0/60,Vector2.ZERO)
		fights += 1
		if not j.resolve() or j.s.phase!="spoils" or j.s.gold!=before.gold: return _fail("对战结算")
		var stock: Dictionary = before.shop
		if win:
			if j.s.merchant!="won" or j.s.deck!=before.deck+stock.cards.slice(1) or j.s.relics!=[stock.relic]:
				return _fail("胜利只拿剩下的货")
		elif j.s.merchant!="lost" or j.s.hp!=1 or j.s.deck!=before.deck or j.s.relics!=before.relics:
			return _fail("失手后保留一命")
		if not j.leave() or not j.restore(j.s) or j.can_raid(): return _fail("离场与读档")
		if not win: continue
		_play(j,city)
		if j.s.phase=="clear": cleared += 1
		print("RAID ",hero," world=",city," seed=",number," end=",j.s.phase," state=",j.s.merchant)
		if j.s.merchant!="won" or j.s.phase!="clear": return _fail("成功后走完三幕")


func _fail(reason: String) -> void:
	failures += 1
	printerr("FAIL ",reason)
