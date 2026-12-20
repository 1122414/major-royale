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
	_test_attacks()
	_test_cycle()
	_test_relics()
	print("BATTLE checks=%d failures=%d" % [checks, failures])
	quit(int(failures > 0))


func _test_chain() -> void:
	var b := game("fei",["crow"],["shuttle"])
	b.s.hand = ["needle+","unwind","cut","unwind+"]
	for code in ["needle+","unwind","needle+","cut"]:
		var i: int = b.s.hand.find(code)
		var before := b.s.duplicate(true)
		var random_state := b.rng.state
		var p := b.preview(i)
		check(b.s == before and b.rng.state == random_state and b.preview(i)==p, "重复预览不改实战")
		if code=="unwind":
			check(p.get("return","")=="穿针+" and p.get("energy",0)==3, "拆线显示实际取回牌名和能量")
		check(b.play(i), "接上 " + code)
		check(p.get("damage", -1) == b.s.total - before.total, "实打与预告一致")
	check(b.s.total == 94 and b.s.energy == 0 and b.target().get("hp",0) == 56, "三能四牌不再击杀首领")
	check(b.s.hand==["unwind+"] and b.s.discard==["unwind","needle+","cut"],"一次回手不增删牌")
	print("FEI hits=%d energy=%d phase=%s" % [b.s.total,b.s.energy,b.s.phase])

	# 和实测相同的两张牌。模拟重复输入，暂停、切换目标均不能重置次数。
	for code in ["unwind","unwind+"]:
		b = game("fei",["crow","guard"],["shuttle"])
		b.s.hand = ["needle+",code]
		b.s.deck = []
		for i in 100:
			if not b.play(0): break
		check(b.s.played==3 and b.s.energy==2 and b.s.hand.is_empty(),"燕尾梭不会取回拆线 "+code)
		check(b.target().lines==(7 if code=="unwind" else 8),"燕尾梭每轮仅给一次额外线")
		b.s.hand = ["unwind","unwind+"]
		b.toggle()
		b.toggle()
		b.cycle()
		b.target().lines=10
		var snapshot := b.s.duplicate(true)
		for i in 2:
			check(b.blocked_reason(i).contains("本轮") and not b.play(i) and b.s==snapshot, "同名和强化共用上限")
		b.cycle()
		check(not b.play(0),"切回原目标也不能再次拆线")
		b.s.armor = 999
		b.toggle()
		advance(b,240)
		b.s.hand = ["needle+","unwind"]
		var lines: int = b.target().lines
		check(b.play(0) and b.target().lines==lines+6 and b.play(0),"换轮刷新燕尾梭和拆线")

	b = game("fei",["crow"],["shuttle"])
	b.s.hand = ["unwind"]
	b.s.discard = ["needle+","step","guard"]
	b.target().lines = 3
	var untouched := b.s.duplicate(true)
	check(not b.play(0) and b.s==untouched,"不能取出上轮丢弃的牌或空拿能量")
	b.s.hand = ["needle+","guard","unwind"]
	check(b.play(0) and b.s.hand==["guard","unwind"],"三连不会取回护身")
	check(b.play(0) and b.preview(0).get("return","")=="穿针+","跳过技能，只取回本轮刚打出的攻击")
	check(b.play(0) and b.s.hand==["needle+"] and b.s.discard==["needle+","step","guard","guard","unwind"],
		"同名攻击也按弃牌位置取回")
	b = game("fei",["crow","guard","caller"],["shuttle"])
	b.s.hand = ["sweep","tangle"]
	check(b.play(0) and not b.s.shuttled and b.target().lines==1,"横剪分击三人不算连击")
	check(b.play(0) and b.s.shuttled and b.target().lines==6 and b.foe_at(1).lines==4,"百结只给首个三连目标额外缠线")
	b = game("fei",["crow","guard"],["shuttle"])
	b.select(1)
	b.s.hand = ["needle","unwind","unwind"]
	for i in [0,0,1]: b.play(i)
	check(b.s.target==0 and b.target().hp==150 and b.s.hand==["unwind"] and not b.play(0),"击倒后不误伤下个目标，第二张拆线无效")
	b = game("fei",["crow"],["lotus"])
	b.s.hand = ["needle","sew","unwind"]
	b.s.deck = ["guard","step"]
	b.play(0)
	b.play(0)
	b.events.clear()
	var p := b.preview(0)
	check(p.get("return","")=="缝影" and p.get("drawn",0)==2 and p.get("lotus",false) and b.play(0),"并蒂莲抽牌和拆线回手可同时发生")
	check(b.s.hand==["step","sew","guard"] and b.events.any(func(e):return e.kind=="lotus" and e.value=="护身"),
		"额外抽到的护身明确标作并蒂莲")
	b = game("fei",["crow"])
	b.s.deck=[]
	b.s.hand=["needle","read","unwind"]
	b.play(0)
	b.play(0)
	check(b.s.hand.has("needle") and not b.play(0),"重洗移走的攻击不能重复取回")
	b = game("fei",["crow"])
	b.s.hand=["guard","guard+"]
	check(b.preview(0).armor==5 and b.preview(1).armor==8 and b.play(0) and b.play(0) and b.s.armor==13,"护身 5，强化 8")
	b = game("fei",["crow"],["shuttle"])
	b.s.hand = ["needle+","unwind+","cut+"]
	b.target().lines = 2
	for i in [0,0,1,0]:
		check(b.play(i),"提前攒线后的强化爆发")
	check(b.s.phase=="win" and b.s.total==174,"前轮留线和强化收线仍能击败满血首领")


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
	check(b.play(0) and b.s.armor == 5,"留费补防")
	b.toggle()
	advance(b,210)
	check(b.s.hp == 67 and b.s.spawned == 0 and b.s.total == 28,"护身挡住 5 点，召唤取消且普攻仅一次")
	check(b.s.round == 2 and b.s.phase == "plan" and b.s.energy == 3 and b.s.armor == 0,"轮末回到战术状态")


func _test_guests() -> void:
	var b := game("fei",["crow"],[],["qing"])
	b.s.hand = ["needle+","cut"]
	b.play(0)
	check(b.target().lines == 8 and b.s.total == 24 and b.s.energy == 2,"青檀借灯")
	check(b.preview(0).damage == 80 and b.play(0) and b.target().hp == 46,"8 线只消耗一次")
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
	check(b.s.hp == 84 and b.s.chime == 20 and b.s.total == 14,"实际格挡、铸钟、反伤")
	b = game("qing",["guard"],[],["duo"],"normal")
	b.s.hand = ["guard","guard"]
	b.play(0)
	b.play(0)
	b.toggle()
	advance(b,240)
	check(b.s.total == 14,"两张护身挡满 10 点，铸甲反弹")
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
	advance(b,floori(b.target().intent.time*60.0)-2)
	check(b.dodge(Vector2.RIGHT),"首次必定发动")
	advance(b,3)
	check(b.s.stun > 0 and b.s.dash_left == 0 and b.s.hp == 60,"紫链穿透并中断")
	b = game("fei",["guard"],[],[],"normal")
	b.toggle()
	advance(b,floori(b.target().intent.time*60.0)-2)
	b.dodge(Vector2.RIGHT)
	advance(b,3)
	check(b.s.hp == 72 and b.s.avoided == 1 and not b.dodge(Vector2.RIGHT),"正常攻击无敌和冷却")
	advance(b,30)
	check(b.dodge(Vector2.UP),"第二次可发动")
	advance(b,35)
	check(not b.dodge(Vector2.UP),"禁止第三次")
	advance(b,240)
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
	advance(b,ceili((b.target().intent.time-b.target().intent.lock)*60))
	advance(b,240,Vector2.UP)
	check(b.s.hp == 72 and b.s.pos == Foes.floor_point(b.s.pos),"单纯走位避开锁链")


func _test_call() -> void:
	var shop := game("fei",["ajiu"],[],[],"duel")
	check(shop._free_slot()==-1 and shop.target().boss,"商人单挑没有援军")
	for tier in ["normal","elite","boss"]:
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
			if key=="unwind":
				b.s.hand=["needle"]
				b.play(0)
			b.s.hand = [key + suffix]
			check(Book.read(key + suffix).grade == Book.grade(key),"等阶独立于强化")
			var before := b.s.duplicate(true)
			var random_state := b.rng.state
			var result := b.preview(0)
			check(b.rng.state == random_state and b.s == before, "安全预览 " + key)
			check(result.reason == "" and b.play(0) and b.s != before, "可出牌 " + key)
			check(result.damage == b.s.total-before.total and result.armor == b.s.armor - 6 and result.energy == b.s.energy, "结算 " + key)
	for key in Foes.MONSTERS:
		var b := game("fei",[key])
		b.target().hp = 1000
		for i in 5:
			var move: Dictionary = b.target().intent
			if move.id not in Foes.SUPPORT:
				check(Foes.contains(move,b.s.pos),"预警包含原站位 " + key + " " + move.id)
			b.s.armor = 999
			b.toggle()
			advance(b,240)


func _test_attacks() -> void:
	var stamps := {}
	for seed_num in 64:
		var b := game("fei",["crane","guard","drum"],[],[],"normal",seed_num)
		var twin := game("fei",["crane","guard","drum"],[],[],"normal",seed_num)
		check(b.s.foes == twin.s.foes and b.s.hand == twin.s.hand,"同种子出手和起手均可复现")
		var times := []
		for foe in b.s.foes:
			var t: float = foe.intent.time
			check(t > foe.intent.lock and t < Battle.ROUND_TIME and t not in times,"错峰出手且保留反应时间")
			times.append(t)
		var intent: Dictionary = b.target().intent
		stamps[roundi(intent.time*60)] = true
		b.toggle()
		advance(b,4,Vector2.RIGHT)
		check(intent.aim.x > b.s.pos.x,"截击能预判前方位置")
		advance(b,ceili((intent.time-intent.lock)*60)-4,Vector2.RIGHT)
		var locked: Vector2 = intent.aim
		advance(b,3,Vector2.LEFT)
		check(intent.aim == locked,"锁定后反向不会继续被追踪")
	check(stamps.size() > 30,"出手时间随种子变化")
	var b := game("fei",["crane"],[],[],"normal",3)
	var twin := game("fei",["crane"],[],[],"normal",3)
	var clock: float = b.target().intent.time
	var lock_ticks := ceili((clock - b.target().intent.lock)*60)
	b.toggle()
	twin.toggle()
	advance(b,lock_ticks,Vector2.RIGHT)
	advance(twin,lock_ticks,Vector2.RIGHT)
	advance(b,ceili(clock*60)-lock_ticks,Vector2.RIGHT)
	advance(twin,ceili(clock*60)-lock_ticks,Vector2.LEFT)
	check(b.s.elapsed < Battle.ROUND_TIME and b.s.hp == 61 and twin.s.hp == 72,"同一截击直走会受伤，锁定后反向可躲开")
	b = game("fei",["lion","drum","crane"],[],[],"normal")
	b.toggle()
	advance(b,240)
	check(b.s.hp == 61 and b.target().armor == 6 and b.target().rage == 2,"护甲和战鼓不伤人，原有攻击不暗改")
	check(b.target().intent.damage == 16,"战鼓从下一招起生效")
	b.s.hand = ["needle"]
	var preview := b.preview(0)
	check(preview.absorbed == 6 and preview.damage == 6,"预览拆开吸收与实际伤害")
	check(b.play(0) and b.target().hp == 30 and b.target().armor == 0 and b.target().lines == 3,"多段先扣甲，缠线仍按命中数")
	for turn in 10:
		b.s.armor = 999
		b.toggle()
		advance(b,240)
		for enemy in b.s.foes:
			check(enemy.armor <= Foes.MAX_ARMOR and enemy.rage <= Foes.MAX_RAGE,"防御和增益有上限")
	b = game("fei",["drum"],[],[],"normal")
	b.s.hand = ["bracelet"]
	b.play(0)
	b.toggle()
	advance(b,240)
	check(b.target().rage == 0 and b.s.stopped == 1,"断招可阻止增益")


func _test_relics() -> void:
	var b := game("duo",["king"],["clapper"])
	b._block(17)
	b._block(21)
	check(b.s.chime == 10 and b.s.armor == 38,"护甲可以继续增加，金钟舌每轮最多转十点")
	b = game("fei",["crow","guard"],["fan","fang"])
	b.target().armor = 5
	b.s.hand = ["sweep"]
	var p := b.preview(0)
	check(p.damage == 18 and p.absorbed == 5 and b.play(0) and b.s.total == p.damage,"赤羽扇与碎甲牙按各目标分开结算")
	b = game("fei",["crow"],["drum","pin","crane"])
	check(b.s.energy == 4 and b.s.armor == 0,"首轮催阵鼓")
	b.toggle()
	advance(b,240)
	check(b.s.energy == 4 and b.s.armor == 9,"余能触发折纸鹤，偶数轮触发月白簪")
	b.s.energy = 0
	b.toggle()
	advance(b,240)
	check(b.s.energy == 3 and b.s.armor == 0,"用尽能量不能结转")
	b = game("fei",["caller","guard"],["horn","arrow","glass"],[],"normal")
	b.s.hand = ["needle","needle"]
	b.play(0)
	b.play(0)
	b.toggle()
	b.dodge(Vector2.UP)
	check(is_equal_approx(b.s.cooldown,0.28),"流沙盏缩短间隔")
	advance(b,17)
	check(b.s.total == 32 and b.s.armor == 8 and b.s.stopped == 1,"焰尾矢补刀，镇潮螺打断回甲")
	b = game("fei",["crow"],["trap"])
	b.s.armor = 100
	b.target().intent.tracking = false
	b.target().intent.aim = Vector2(1102,200)
	b.toggle()
	advance(b,150)
	check(b.s.total == 11 and b.s.avoided == 3,"三段羽刃都避开，捕风夹只反击一次")
	check(Book.RELICS.size()==24 and Book.UNIVERSAL.size()==21,"专属和通用遗物数量")


func _test_cycle() -> void:
	var b := Battle.new()
	var deck := ["step","step","brace","slam","slam"]
	b.start({"hero":"duo","deck":deck,"hp":84,"relics":[],"friends":[]},["crow"],"boss",0,303)
	for i in 100:
		var k: int = b.s.hand.find("step")
		if k<0: break
		var before := b.s.duplicate(true)
		var result := b.preview(k)
		check(b.s==before and result.exhausted==(i==2),"重洗次数不会被预览消耗")
		b.play(k)
	check(b.s.acted==3 and b.s.armor==6 and not b.s.can_shuffle,"两张零费侧身不再无限相互抽取")
	check(b.s.energy==3 and b.s.hand.size()+b.s.discard.size()==5,"截断闭环不吞牌，不额外扣费")
	check(not b.end_round(),"计划中不可跳过敌方行动")
	b.toggle()
	advance(b,80)
	check(not b.end_round(),"多段、追击均不可跳过")
	var tick_count := 80
	while not b.can_end_round() and tick_count<238:
		advance(b,1)
		tick_count += 1
	check(b.end_round() and b.s.round==2 and b.s.elapsed==0 and b.s.phase=="plan","敌人出招后可以提前结束")
	check(b.s.hand.size()==5 and b.s.can_shuffle and not b.end_round(),"轮首补牌不挤占新一轮主动重洗")
