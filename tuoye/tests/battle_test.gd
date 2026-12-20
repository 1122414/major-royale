extends SceneTree
const Battle := preload("res://core/battle.gd")
const Book := preload("res://core/catalog.gd")
const Foes := preload("res://core/foes.gd")
var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func game(hero := "fei", foes := ["crow"], relics := [], friends := [], tier := "boss", n := 77) -> Battle:
	var b := Battle.new()
	var data: Dictionary = Book.HEROES[hero]
	b.start({"hero":hero,"deck":data.starter,"hp":data.hp,"relics":relics,"friends":friends},foes,tier,0,n)
	return b


func advance(b: Battle, ticks: int, dir := Vector2.ZERO) -> void:
	for i in ticks: b.tick(1.0 / 60.0, dir)


func _initialize() -> void:
	_test_chain()
	_test_timing()
	_test_guests()
	_test_movement()
	_test_call()
	_test_catalog()
	print("BATTLE checks=%d failures=%d" % [checks, failures])
	quit(int(failures > 0))


func _test_chain() -> void:
	var b := game("fei",["crow"],["shuttle"])
	b.s.hand = ["needle+","unwind","cut"]
	var sequence := ["needle+","unwind","needle+","unwind","needle+","cut"]
	for code in sequence:
		var i: int = b.s.hand.find(code)
		var before := b.s.duplicate(true)
		var p := b.preview(i)
		check(b.s == before, "预览不改实战")
		check(b.play(i), "接上 " + code)
		check(p.get("damage", -1) == b.s.total - before.total, "实打与预告一致")
	check(b.s.total == 156 and b.s.phase == "win" and b.s.energy == 0, "三能六牌打穿 150 血首领")
	print("FEI hits=%d energy=%d phase=%s" % [b.s.total,b.s.energy,b.s.phase])
	b = game("fei",["crow"],["shuttle"])
	b.s.hand = ["needle","unwind"]
	b.target().hp = 1000
	for i in 40:
		check(b.play(0) and b.play(0), "无隐藏出牌上限")
	check(b.s.total == 480 and b.s.energy == 3 and b.s.hand == ["needle"] and b.s.discard == ["unwind"],
		"40 次闭环，穿针在手里，拆线在弃牌堆")
	check(b.reprise_index() == 0,"已建立的循环允许继续")
	b.toggle()
	check(b.reprise_index() == -1,"实时走位期间不续打")
	b.toggle()
	b = game("fei",["crow","guard"],["shuttle"])
	b.s.hand = ["needle+","unwind"]
	for i in 3:
		check(b.reprise_index()==-1 and b.play(0),"先亲手建立回收链")
	check(b.reprise_index()==0,"提供下一张回手牌")
	b.select(1)
	check(b.reprise_index()==-1,"换目标后不再续打")
	b.s.hand = ["needle+","unwind"]
	b.target().hp=24
	for i in 3: b.play(0)
	check(b.s.target==0 and b.reprise_index()==-1,"敌人被击倒时停止，不能伤到下一位")
	b = game("fei",["crow"])
	b.s.hand = ["needle","unwind","unwind"]
	for i in [0,0,1]: b.play(i)
	check(b.reprise_index()==-1,"恰好有两张同名牌不代表已经能相互回收")


func _test_timing() -> void:
	var b := game("fei",["caller","guard"],[],[],"normal")
	var initial := b.s.duplicate(true)
	advance(b,600,Vector2.RIGHT)
	check(b.s == initial and b.s.hand.size() == 5 and b.s.energy == 3, "轮首冻结")
	b.s.hand = ["needle","needle","guard"]
	b.play(0)
	b.play(0)
	b.toggle()
	advance(b,30)
	b.toggle()
	check(b.s.stopped == 1 and b.target().hp == 24 and b.s.total == 28,"普攻补刀并打断召唤")
	var left: float = b.s.elapsed
	for i in 5:
		advance(b,200)
		b.toggle()
		b.toggle()
	check(b.s.elapsed == left and b.s.energy == 1 and b.s.hand == ["guard"],"暂停不刷新能量和手牌")
	check(b.play(0) and b.s.armor == 10,"留费补防")
	b.toggle()
	advance(b,210)
	check(b.s.hp == 72 and b.s.spawned == 0 and b.s.total == 28,"召唤取消，普攻仅一次")
	check(b.s.round == 2 and b.s.phase == "plan" and b.s.energy == 3 and b.s.armor == 0,"轮末回到战术状态")


func _test_guests() -> void:
	var b := game("fei",["crow"],[],["qing"])
	b.s.hand = ["needle+","cut"]
	b.play(0)
	check(b.target().lines == 12 and b.s.total == 24 and b.s.energy == 2,"青檀借灯")
	check(b.preview(0).damage == 120 and b.play(0) and b.target().hp == 6,"12 线只消耗一次")
	b = game("qing",["crow"],["mirror"])
	b.s.hand = ["light","spark","spark"]
	b.play(0)
	b.play(0)
	b.play(0)
	check(b.s.lamps == 2 and b.s.total == 36, "灯数决定流萤次数，首攻再打一次")
	b = game("duo",["guard"],["clapper"],["fei"],"normal")
	b.s.hand = ["brace","parry"]
	b.play(0)
	b.play(0)
	b.toggle()
	advance(b,240)
	check(b.s.hp == 84 and b.s.chime == 33 and b.s.total == 14,"实际格挡、铸钟、反伤")
	b = game("qing",["guard"],[],["duo"],"normal")
	b.s.hand = ["guard"]
	b.play(0)
	b.toggle()
	advance(b,240)
	check(b.s.total == 14,"铸甲反弹")
	b = game("duo",["crow"],["jade_eye","ring","sun","scarab"],["fei"])
	check(b.s.hand.size() == 6 and b.s.energy == 4 and b.s.armor == 6,"抽牌、护甲与能量装备")
	b.toggle()
	b.dodge(Vector2.LEFT)
	advance(b,20)
	check(b.s.total == 14,"飞针与鸦眼独立触发")


func _test_movement() -> void:
	for id in Foes.BOSSES:
		var boss := game("fei",[id])
		var primary: Dictionary = boss.target().intent
		if primary.id == "call":
			check(not primary.has("follow"), "召唤消耗整次行动")
			continue
		check(primary.has("follow"),"首领有追击预告")
		boss.toggle()
		advance(boss,160)
		check(boss.target().intent.name == Foes.FOLLOW[id][0],"第一招后按预告追击")
		advance(boss,80)
		var wanted: int = 72 - primary.damage * (3 if primary.id == "feather" else 1) - primary.follow.damage
		check(boss.s.hp == wanted, "站桩承受预告总伤害")
	var b := game("fei",["spider"],[],[],"normal")
	check(Foes.contains(b.target().intent,b.s.pos), "紫区命中初始位置")
	b.toggle()
	advance(b,129)
	check(b.dodge(Vector2.RIGHT),"首次必定发动")
	advance(b,3)
	check(b.s.stun > 0 and b.s.dash_left == 0 and b.s.hp == 60,"紫链穿透并中断")
	b = game("fei",["guard"],[],[],"normal")
	b.toggle()
	advance(b,129)
	b.dodge(Vector2.RIGHT)
	advance(b,3)
	check(b.s.hp == 72 and b.s.avoided == 1 and not b.dodge(Vector2.RIGHT),"正常攻击无敌和冷却")
	advance(b,30)
	check(b.dodge(Vector2.UP),"第二次可发动")
	advance(b,35)
	check(not b.dodge(Vector2.UP),"禁止第三次")
	advance(b,43)
	check(b.s.round == 2 and b.s.dashes == 0,"仅换轮刷新")
	var success := 0
	for i in 300:
		b = game()
		b.rng.seed = i
		b.toggle()
		b.dodge(Vector2.RIGHT)
		advance(b,30)
		var from: Vector2 = b.s.pos
		b.dodge(Vector2.RIGHT)
		advance(b,14)
		var distance := from.distance_to(b.s.pos)
		success += int(b.s.evading)
		check(absf(distance - (191.0 if b.s.evading else 95.5)) < 0.01, "失败仅半程")
	check(success > 210 and success < 270, "有成功也有失手")
	print("DODGE fixed_sample=%d/300" % success)
	b = game("fei",["spider"],[],[],"normal")
	b.toggle()
	advance(b,240,Vector2.UP)
	check(b.s.hp == 72 and b.s.pos == Foes.floor_point(b.s.pos),"单纯走位避开锁链")


func _test_call() -> void:
	for tier in Foes.LIMITS:
		var b := game("fei",["caller","caller"],[],[],tier)
		b.target().hp = 1000 # 隔离普攻补刀，专测多轮召唤配额。
		var limit: Array = Foes.LIMITS[tier]
		for i in 7:
			b.toggle()
			b.s.armor = 999
			var previous: int = b.s.spawned
			advance(b,220)
			check(b.s.spawned <= previous + 1 and b.s.foes.size() <= limit[0],"每轮与场上上限")
			for enemy in b.s.foes.duplicate():
				if enemy.id == "chick":
					check(enemy.intent.is_empty(), "召唤当轮不行动")
					b._hit(enemy,12,1,"attack")
			advance(b,20)
		check(b.s.spawned == limit[1], "整场上限 " + tier)
	var b := game("fei",["caller"],[],[],"normal")
	b.toggle()
	advance(b,240)
	check(b.s.foes.size() == 2 and b.s.foes[1].intent.id == "peck","雏鸦下轮行动")
	b.s.hand = ["bracelet"]
	b.play(0)
	check(b.target().intent.get("cancelled",false),"主动打断")


func _test_catalog() -> void:
	for key in Book.CARDS:
		for suffix in ["","+"]:
			var b := game()
			b.s.lamps = 3
			b.s.armor = 6
			b.s.chime = 8
			b.target().lines = 4
			b.s.hand = [key + suffix]
			var before := b.s.duplicate(true)
			var random_state := b.rng.state
			var result := b.preview(0)
			check(b.rng.state == random_state and b.s == before, "安全预览 " + key)
			check(result.reason == "" and b.play(0) and b.s != before, "可出牌 " + key)
			check(result.damage == b.s.total and result.armor == b.s.armor - 6 and result.energy == b.s.energy, "结算 " + key)
	for key in Foes.MONSTERS:
		var b := game("fei",[key])
		b.target().hp = 1000
		for i in 5:
			var move: Dictionary = b.target().intent
			if move.id not in ["call","heal"]:
				check(Foes.contains(move,b.s.pos),"预警包含原站位 " + key + " " + move.id)
			b.s.armor = 999
			b.toggle()
			advance(b,240)
