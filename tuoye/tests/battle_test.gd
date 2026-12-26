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
	_test_tangle()
	_test_damage_preview()
	_test_timing()
	_test_guests()
	_test_defense()
	_test_scaling()
	_test_starters()
	_test_movement()
	_test_dodge_cost()
	_test_shock()
	_test_no_cards()
	_test_call()
	_test_simultaneous_attacks()
	_test_catalog()
	_test_attacks()
	_test_cycle()
	_test_recycling_paths()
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
	check(b.s.total == 87 and b.s.energy == 0 and b.target().get("hp",0) == 63, "三能四牌不再击杀首领")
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
	b.s.hand = ["needle+","unwind","unwind"]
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
	b.target().lines = 3
	for i in [0,0,1,0]:
		check(b.play(i),"提前攒线后的强化爆发")
	check(b.s.phase=="win" and b.s.total==156,"前轮留线和强化收线仍能击败满血首领")


func _test_damage_preview() -> void:
	var b := game("fei",["caller","guard","ranger"],[],[],"normal")
	b.s.hand = ["tangle+","guard"]
	b.target().hp = 1
	b.foe_at(1).armor = 5
	b.foe_at(2).armor = 14
	var before := b.s.duplicate(true)
	var seed_before := b.rng.state
	var p := b.preview(0)
	check(p.damage==11 and p.absorbed==17 and p.get("lost")==8 and p.get("kills")==["提铃鸦使"],
		"百结+ 分开显示破甲、实际扣血和溢出的三点")
	check(p.get("targets")=={0:{"hp":0,"armor":0},1:{"hp":21,"armor":0},2:{"hp":44,"armor":2}},
		"三名敌人分别被击杀、破甲扣血、只掉甲")
	check(b.preview(1).get("targets")=={} and b.preview(0)==p and before==b.s and seed_before==b.rng.state,
		"防御牌不预测敌方损失，重复悬停不消耗状态")
	check(b.play(0) and b.s.total==11 and b.foe_at(0).is_empty() and b.foe_at(1).hp==21 and b.foe_at(2).armor==2,
		"实际结算与血条相同，历史伤害仍含溢出")
	check(b.s.round_overkill==3 and b.events.back().overkill==3 and b.play(0) and b.events.back().overkill==0,
		"本轮溢出和单张溢出分别计算")
	b._next_round()
	check(b.s.round_overkill==0 and b.s.best==11,"换轮清空溢出，不改变历史最高伤害")
	b = game("fei",["guard","caller"],[],["qing"],"normal")
	b.target().hp = 2
	b.s.hand = ["needle"]
	p = b.preview(0)
	check(p.get("targets")=={0:{"hp":0,"armor":0},1:{"hp":23,"armor":0}} and p.get("lost")==11
		and p.dead and p.echoes==1 and b.play(0) and b.target().hp==23,"借灯重放转向幸存目标，分别预告")
	b = game("fei",["crow","chick"])
	b.target().hp = 2
	b.select(1)
	b.s.hand = ["sweep"]
	p = b.preview(0)
	check(not p.dead and p.get("kills")==["噬钟鸦"] and p.get("lost")==2 and p.get("targets")=={0:{"hp":0,"armor":0}},
		"首领倒下时撤退的雏鸦不能显示为被击杀")


func _test_tangle() -> void:
	var b := game("fei",["crow","guard","caller"])
	b.s.hand = ["tangle"]
	check(b.play(0) and b.s.energy==1 and b.s.total==27 and b.s.foes.all(
		func(f): return f.lines==3 and f.max_hp-f.hp==9),"普通百结仍为每敌 9 伤害、3 线")
	for shuttle in [false,true]:
		b = game("fei",["crow"],["shuttle"] if shuttle else [])
		b.s.hand = ["tangle+","cut"]
		b.s.energy = 4
		var lines := 6 if shuttle else 4
		var p := b.preview(0)
		check(p.damage==12 and p.lines==lines and p.energy==2 and b.target().lines==0,"百结+ 预览显示三击和实际缠线")
		check(b.play(0) and b.target().lines==lines and b.s.energy==2,"百结+ 仅在燕尾梭补线后达到六线")
		check(b.play(0) and b.s.total==(66 if shuttle else 36) and b.s.energy==0,"百结+ 接收线的四能量伤害")
	b = game("fei",["chick","guard","caller"],["shuttle"])
	b.s.hand = ["tangle+"]
	b.target().hp = 4
	b.foe_at(1).armor = 12
	check(b.play(0) and b.foe_at(0).is_empty() and b.s.absorbed==12 and b.s.total==16
		and b.foe_at(1).lines==6 and b.foe_at(2).lines==4,"提前击杀不占三连，挡下三击也缠线，燕尾梭只触发一次")
	b = game("fei",["lion","ranger","viper"],["fire","fan"],[],"elite")
	b.s.hand = ["focus+","tangle+"]
	check(b.play(0) and b.preview(0).damage==126 and b.play(0) and b.s.total==126
		and b.s.foes.all(func(f): return f.lines==4 and f.max_hp-f.hp==42),"百结+ 对每个敌人的每一击都享受聚锋和遗物增伤")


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
	check(b.s.stopped == 0 and b.target().hp == 10 and b.s.total == 22,"两次普通穿针加普攻不再秒杀鸦使")
	var left: float = b.s.elapsed
	for i in 5:
		advance(b,200)
		b.toggle()
		b.toggle()
	check(b.s.elapsed == left and b.s.energy == 1 and b.s.hand == ["guard"],"暂停不刷新能量和手牌")
	check(b.play(0) and b.s.armor == 5,"留费补防")
	b.toggle()
	advance(b,210)
	check(b.s.hp == 67 and b.s.spawned == 1 and b.s.total == 22,"护身挡住 5 点，召唤成功且普攻仅一次")
	check(b.s.round == 2 and b.s.phase == "plan" and b.s.energy == 3 and b.s.armor == 0,"轮末回到战术状态")


func _test_guests() -> void:
	var b := game("fei",["crow"],[],["qing"])
	b.s.hand = ["needle+","cut"]
	b.play(0)
	check(b.target().lines == 8 and b.s.total == 24 and b.s.energy == 2,"青檀借灯")
	check(b.preview(0).damage == 72 and b.play(0) and b.target().hp == 54,"8 线只消耗一次")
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
	check(b.s.hp == 84 and b.s.chime == 17 and b.s.total == 14,"实际格挡、铸钟、反伤")
	b = game("qing",["guard"],[],["duo"],"normal")
	b.s.hand = ["guard","guard"]
	b.play(0)
	b.play(0)
	b.toggle()
	advance(b,240)
	check(b.s.total == 14,"两张护身挡满 10 点，铸甲反弹")
	b = game("duo",["crow"],["jade_eye","ring","sun","scarab"],["fei"])
	check(b.s.hand.size() == 6 and b.s.energy == 4 and b.s.armor == 4,"抽牌、护甲与能量装备")
	b.toggle()
	b.dodge(Vector2.LEFT)
	advance(b,20)
	check(b.s.total == 0 and b.s.energy==3,"空闪不触发飞针和普攻")
	b.s.hand = ["guard"]
	b.play(0)
	advance(b,1)
	check(b.s.total==6 and b.s.auto,"较晚出第一张牌也只普攻一次")
	b = game("duo",["guard"],["jade_eye","leaf"],["fei"],"normal")
	b.s.hand = ["guard"]
	b.play(0)
	b.toggle()
	advance(b,floori(b.target().intent.time*60)-2)
	check(b.dodge(Vector2.RIGHT) and b.s.total==6,"按下闪避时没有额外伤害")
	advance(b,3)
	check(b.s.slipped and b.s.total==14,"挡下原本会命中的攻击，飞针与鸦眼分别生效")
	advance(b,240)
	check(b.s.hand.size()==5 and b.s.get("fatigued",false) and not b.s.slipped,"回风叶补回一张牌，仍须休整")
	b.toggle()
	advance(b,240)
	check(b.s.hand.size()==5,"闪避奖励不延续到第三轮")


func _test_defense() -> void:
	var b := game("fei")
	b.s.hand=["seam","seam+"]
	b.target().lines=8
	check(b.preview(0).armor==5 and b.play(0) and b.target().lines==10,"绣骨固定五甲，缠线仍累积")
	check(b.preview(0).armor==8 and b.play(0) and b.target().lines==13,"强化绣骨固定八甲，另缠三线")
	b = game("qing",["queen"],["mirror"])
	b.s.hand=["light+","light+","prism+","spark+"]
	for i in 4: check(b.play(0),"点灯、琉璃镜、流萤")
	check(b.s.lamps==10 and b.s.total==90,"琉璃镜最多新增四灯，引魂镜重放的两次流萤各打九击")
	b._next_round()
	b.s.hand=["veil","veil+","spark"]
	check(b.play(0) and b.s.armor==5 and b.play(0) and b.s.armor==13 and b.s.lamps==12,"灯罩固定五甲，强化八甲，有灯就多点一盏")
	check(b.preview(0).echoes==0,"偶数轮引魂镜不重放")
	b._next_round()
	b.s.hand=["spark"]
	check(b.preview(0).echoes==1,"第三轮引魂镜再次可用")
	b=game("duo")
	b.s.hand=["guard","slam","slam"]
	for i in 3: b.play(0)
	check(b.s.total==20 and b.s.armor==5,"两次盾击各加 2 伤害，余下的护甲能挡伤害")
	b=game("duo")
	b.s.hand=["guard+","temper","toll+","chime+"]
	b.play(0)
	b.play(0)
	var before := b.s.duplicate(true)
	var p := b.preview(0)
	check(p.armor==-16 and p.chime==32 and before==b.s,"共鸣明确预告失去的护甲")
	check(b.play(0) and b.s.armor==0 and b.s.chime==32 and b.play(0) and b.s.total==110,"用尽护甲爆发后要另想办法防守")


func _test_scaling() -> void:
	for code in ["quake","quake+"]:
		check(Book.read(code).text.contains("最多加 30 伤害"),"地动写明单敌加成上限 "+code)
		for power in [0,29,30,31,60]:
			var b := game("duo",["queen","king"],["fan","fire"])
			b.s.hand = [code,"chime+"]
			b.s.chime = power
			var per_foe := (18 if code=="quake+" else 12)+mini(power,30)+5
			var p := b.preview(0)
			check(p.damage==per_foe*2 and p.chime==power and p.energy==1 and b.s.total==0,
				"地动不消耗钟鸣，遗物仍对每个目标生效 %s %d" % [code,power])
			check(b.play(0) and b.s.chime==power and b.s.foes.all(func(f): return f.max_hp-f.hp==per_foe),
				"地动最多计三十点钟鸣，多目标独立结算")
			if power>30:
				check(b.preview(0).damage==16+3*power and b.play(0) and b.s.chime==0 and b.s.total==per_foe*2+16+3*power,
					"地动后震钟仍可用光超过三十点的钟鸣")
	for code in ["step","step+"]:
		var b := game("duo",["king"],["clapper"])
		b.s.hand = [code]
		b.s.deck = ["guard"]
		var armor := 3 if code=="step+" else 2
		var p := b.preview(0)
		check(Book.read(code).text.begins_with("得 %d 护甲" % armor) and p.armor==armor and p.drawn==1 and p.energy==3,
			"侧身零费抽一，牌面与预览一致 "+code)
		check(b.play(0) and b.s.armor==armor and b.s.hand==["guard"] and b.s.energy==3 and b.s.chime==1,
			"侧身获得的护甲按单次下取整转钟鸣 "+code)
	for code in ["spark","spark+"]:
		check(Book.read(code).text.contains("最多追加 8 击"),"流萤牌面明确追加次数 "+code)
		for lamps in [0,1,7,8,9,24]:
			var b := game("qing",["queen"],["fire"])
			b.s.hand = [code,"burst"]
			b.s.lamps = lamps
			b.s.bonus = 3
			var before := b.s.duplicate(true)
			var rng_state := b.rng.state
			var damage := (10 if code=="spark+" else 9) * (1+mini(8,lamps))
			var p := b.preview(0)
			check(p.damage==damage and p.lamps==lamps and before==b.s and rng_state==b.rng.state,
				"流萤预览按击加成且不灭灯 %s %d" % [code,lamps])
			check(b.play(0) and b.s.total==damage and b.s.lamps==lamps and b.s.energy==2,
				"流萤单次至多九击 %s %d" % [code,lamps])
			if lamps>8:
				check(b.preview(0).damage==lamps*7+5 and b.play(0) and b.s.lamps==0 and b.s.total==damage+lamps*7+5,
					"万灯落仍耗尽并结算全部灯火")


func _test_starters() -> void:
	for hero in Book.HEROES:
		for id in Book.HEROES[hero].starter:
			var b := game(hero)
			b.target().lines = 12
			b.s.lamps = 12
			b.s.hand = [id]
			var p := b.preview(0)
			check(p.get("armor",0)<=5,"未强化初始牌最多给 5 甲 "+id)
			if id not in ["guard","seam","veil","brace","parry"]: continue
			check(Book.read(id).text.begins_with("得 5 护甲") and p.armor==5 and b.play(0) and b.s.armor==5,
				"起始防御牌面、预览、实得均为 5 甲 "+id)
			b.s.hand = [id+"+"]
			check(Book.read(id+"+").text.begins_with("得 8 护甲") and b.preview(0).armor==8 and b.play(0) and b.s.armor==13,
				"原有护甲不重复计算，强化再加 8 甲 "+id)
	var empty := game("qing")
	empty.s.hand = ["veil"]
	check(empty.play(0) and empty.s.lamps==0 and empty.s.armor==5,"无灯时灯罩不能起灯")
	for code in ["cut","cut+"]:
		for n in [5,6]:
			var b := game()
			b.target().lines = n
			b.s.hand = [code]
			var expected: int = {"cut":[30,54],"cut+":[45,72]}[code][n-5]
			check(b.preview(0).damage==expected and b.play(0) and b.s.total==expected and b.target().lines==0,"收线在六根时增伤并耗尽缠线")
	var rush := game("fei",["caller","guard"],[],[],"normal")
	rush.s.hand = ["needle","needle","unwind","cut","guard"]
	for id in ["needle","unwind","needle","cut"]:
		check(rush.play(rush.s.hand.find(id)),"用完能量截住召唤 "+id)
	rush.toggle()
	check(rush.s.total==36 and rush.s.stopped==1 and rush.s.energy==0 and not rush.dodge(Vector2.UP),"击杀鸦使后不能再闪避")
	advance(rush,240)
	check(rush.s.spawned==0 and rush.s.hp==62 and rush.target().hp==24,"不走位会吃满横扫，普攻转向鸦卫")
	var lamps := game("qing",["caller","guard"],[],[],"normal")
	lamps.s.hand = ["light","burst"]
	check(lamps.play(0) and lamps.play(0) and lamps.s.total==28 and lamps.s.lamps==0 and lamps.s.foes.size()==2,
		"两盏灯的万灯落每人十四点，不再清掉鸦卫")
	var bell := game("duo")
	bell.s.hand = ["brace","chime","guard"]
	check(bell.play(0) and bell.s.chime==3 and bell.s.armor==5,"架锤既给五甲也存三点钟鸣")
	check(bell.preview(0).damage==18 and bell.play(0) and bell.s.energy==0 and bell.s.chime==0 and not bell.play(0),"两费震钟耗尽钟鸣，不能同时再打护身")
	check(Book.read("chime").cost==2 and Book.read("chime+").cost==1,"强化震钟降回一费")
	check(Foes.make("chick",0,0,"normal").hp==12 and Foes.make("guard",0,1,"normal").hp==43
		and Foes.make("guard",0,2,"normal").hp==64,"第一幕普通战调整不影响雏鸦和后续两幕")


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
	check(b.dodge(Vector2.RIGHT) and b.s.energy==2,"按下闪避就扣 1 能量")
	advance(b,3)
	check(b.s.stun > 0 and b.s.dash_left == 0 and b.s.hp == 60 and b.s.energy == 2 and not b.s.slipped,"紫链穿透并中断，不退能量")
	check(b.events.any(func(e):return e.kind=="hook" and e.interrupted),"紫链真打断才提示打断")
	b = game("fei",["spider"],[],[],"normal")
	b.toggle()
	advance(b,210)
	check(b.events.any(func(e):return e.kind=="hook" and not e.interrupted),"没闪避的锁链没有打断")
	b = game("fei",["guard"],[],[],"normal")
	b.toggle()
	advance(b,floori(b.target().intent.time*60.0)-2)
	b.dodge(Vector2.RIGHT)
	advance(b,3)
	check(b.s.hp == 72 and b.s.avoided == 1 and not b.dodge(Vector2.RIGHT),"闪避挡住普通攻击")
	advance(b,30)
	b.toggle()
	b.toggle()
	check(not b.dodge(Vector2.UP) and b.s.energy==2,"闪避完毕和暂停都不能再闪")
	advance(b,240)
	check(b.s.round == 2 and b.s.dashes == 0 and b.s.energy==3 and b.s.hand.size()==4,"成功闪避也要休整一轮，少抽一张")
	for i in 300:
		b = game("fei",["guard"],["leaf"] if i%2 else [],[],"normal",i)
		var random_state := b.rng.state
		check(not b.dodge(Vector2.RIGHT) and b.s.energy==3,"计划中不扣费")
		b.toggle()
		var from: Vector2 = b.s.pos
		check(b.dodge(Vector2.RIGHT) and b.s.energy==2,"每轮花一能量")
		advance(b,15)
		check(absf(from.distance_to(b.s.pos) - 191.0) < 0.01 and not b.dodge(Vector2.RIGHT) and b.rng.state==random_state,"每次只滑一次，不影响抽牌")
		advance(b,225)
		check(b.s.hand.size()==4 and b.s.hp==62,"过早闪避会挨打，休整且不触发回风叶")
	b = game()
	b.s.energy = 0
	b.toggle()
	var before := b.s.duplicate(true)
	check(not b.dodge(Vector2.UP) and b.s==before,"没能量不闪也不记次")
	b = game("fei",["spider"],[],[],"normal")
	b.toggle()
	advance(b,ceili((b.target().intent.time-b.target().intent.lock)*60))
	advance(b,240,Vector2.UP)
	check(b.s.hp == 72 and b.s.pos == Foes.floor_point(b.s.pos),"单纯走位避开锁链")


func _test_dodge_cost() -> void:
	for hero in Book.HEROES:
		for relics in [[],["glass","ring","leaf"]]:
			var b := game(hero,["crow"],relics)
			b.s.hand = ["guard","guard","guard"]
			for i in 3: check(b.play(0),"实际出牌耗尽能量 "+hero)
			b.toggle()
			for i in 2:
				var before := b.s.duplicate(true)
				check(not b.dodge(Vector2.UP) and b.s==before,"没能量连按也不位移、不免伤、不休整")
				advance(b,22)
				b.toggle()
				b.toggle()
			advance(b,200)
			var hand := 5 + int("ring" in relics)
			check(b.s.hand.size()==hand and b.s.round==2,"拒绝闪避不会少抽牌")
			b.toggle()
			check(b.dodge(Vector2.UP) and b.s.energy==2,"换轮后第一闪扣费")
			advance(b,220)
			check(not b.dodge(Vector2.DOWN) and b.s.energy==2,"同轮有余能也不能再闪")
			check(b.end_round() and b.s.round==3 and b.s.hand.size()==hand-1,"提前结束照常扣一张，额外抽牌独立计算")
			b.toggle()
			var resting := b.s.duplicate(true)
			check(b.dodge_reason().contains("休整") and not b.dodge(Vector2.DOWN) and b.s==resting,"休整轮不能用闪避，也不重复扣费")
			advance(b,240)
			b.toggle()
			check(b.s.round==4 and b.s.hand.size()==hand and b.dodge(Vector2.DOWN),"休整结束恢复正常抽牌和闪避")
	var hooked := game("fei",["spider"],["leaf"],[],"normal")
	hooked.toggle()
	advance(hooked,floori(hooked.target().intent.time*60)-2)
	check(hooked.dodge(Vector2.RIGHT),"锁链前发动闪避")
	advance(hooked,240)
	hooked.toggle()
	check(hooked.s.round==2 and hooked.s.hand.size()==4 and not hooked.dodge(Vector2.UP),"破闪也要休整，不能用回风叶抵销")
	var refill := game()
	refill.s.hand = ["guard","guard","guard","speed","speed"]
	for i in 3: refill.play(0)
	refill.toggle()
	check(not refill.dodge(Vector2.UP) and refill.play(0) and refill.dodge(Vector2.UP),"用牌回到一能量时才能闪避")
	check(refill.play(0) and refill.s.energy==1 and not refill.dodge(Vector2.UP),"回能不刷新已用闪避")


func _test_shock() -> void:
	for act in 3:
		var guard := Foes.make("guard",0,act,"normal")
		var boss := Foes.make("crow",0,act,"boss")
		check(Foes.form(guard,Foes.CENTER,act,1.0,-1).damage==[10,12,14][act],"横扫每幕加 2 点")
		check(Foes.form(guard,Foes.CENTER,act,1.0,-1,3.0,true).damage==[8,14,20][act],"普通震场分幕伤害")
		check(Foes.form(boss,Foes.CENTER,act,1.0,-1,3.0,true).damage==[10,16,22][act],"首领震场分幕伤害")
	for tier in ["normal","elite","boss","duel"]:
		var foes := ["ajiu"] if tier=="duel" else (["crow"] if tier=="boss" else ["guard","ranger"])
		var trial := game("fei",foes,[],[],tier)
		for round_no in range(1,10):
			var expected: bool = round_no%3==2
			var count := 0
			for foe in trial.s.foes:
				if foe.intent.get("id") == "shock": count+=1
			check(count==int(expected),"每三轮最多一名敌人震场 "+tier)
			if expected:
				var a: Dictionary = trial.shock_source().intent
				check(not a.tracking and not a.has("follow") and Foes.zone(a).size()==64,"震场提前明示且没有额外追击")
				for i in 16:
					check(Foes.contains(a,Foes.CENTER+Vector2.from_angle(TAU*i/16)*Foes.BOUNDS),"震场覆盖边界")
			trial._next_round()

	for hero in Book.HEROES:
		var b := game(hero,["crow"])
		b._next_round()
		var hit: Dictionary = b.shock_source().intent
		b.s.hand = ["guard","guard"]
		check(hit.damage==10 and b.play(0),"震场显示实际伤害且护身可用 "+hero)
		b.toggle()
		advance(b,floori(hit.time*60)-2,Vector2.UP)
		check(b.dodge(Vector2.UP),"闪避可以发动，但不能免疫震场")
		advance(b,3)
		check(b.s.hp==Book.HEROES[hero].hp-5 and b.s.armor==0 and b.s.energy==1 and not b.s.slipped and b.s.avoided==0,"贴边、闪避均照常扣甲和生命")
		check(b.shock_source().is_empty() and b.break_reason(1)!="","落地后不能再破招")
		b = game(hero,["crow"])
		b._next_round()
		b.s.hand = ["guard","guard"]
		check(b.play(0) and b.play(0) and b.s.energy==1,"两张护身抵一次 10 伤害震场")
		b.toggle()
		advance(b,239)
		check(b.s.hp==Book.HEROES[hero].hp and b.s.armor==0,"护甲足够不掉血")
	var b := game("fei",["crow","guard"],["shuttle","lotus","mirror"])
	for i in 4: b._next_round()
	b.s.hand = ["needle","guard","cut+","unwind"]
	check(b.play(0) and b.play(0),"打出两张用于测试回手与触发顺序")
	b.s.energy = 2
	b.cycle()
	var src := b.shock_source()
	var before := b.s.duplicate(true)
	for i in [-2,-1,1,2,99]:
		check(not b.break_shock(i) and b.s==before,"错误牌位、技能牌不能破招或扣费")
	b.s.energy = 1
	check(not b.break_shock(0) and b.s.hand.size()==2 and b.s.energy==1 and not src.intent.done,"不足两能量不能破招")
	b.s.energy = 2
	check(b.break_shock(0) and b.s.energy==0 and b.s.hand==["unwind"] and b.s.discard.back()=="cut+","破招费用固定，弃掉选择的攻击牌")
	check(src.intent.cancelled and not b.target().intent.done and b.s.stopped==1,"切换目标后仍然只取消震场")
	check(b.s.total==18 and b.s.played==2 and b.s.acted==2,"弃牌不伤害敌人，不触发并蒂莲")
	b.cycle()
	check(b.preview(0).get("return","")=="穿针" and b.play(0) and b.s.hand[0]=="needle","拆线不会取回为破招丢弃的牌")
	before=b.s.duplicate(true)
	check(not b.break_shock(0) and before==b.s,"已打断不能重复收费")
	for turn in 3: b._next_round()
	b.s.hand=["needle","bracelet"]
	before=b.s.duplicate(true)
	check(not b.shock_source().is_empty() and b.break_reason(0).contains("本场") and not b.break_shock(0) and b.s==before,"同一场第二次震场不能再用通用破招")
	check(b.preview(1).stops_shock and b.play(1) and b.shock_source().is_empty(),"用过破招后仍能打断招")
	b = game("fei",["crow"],["horn"])
	b._next_round()
	b.s.hand=["bracelet"]
	check(b.play(0) and b.s.total==14 and b.s.armor==8 and b.shock_source().is_empty(),"金卡断招与镇潮螺正常生效")
	b = game("fei",["crow"])
	b._next_round()
	b.target().hp=12
	b.s.hand=["needle+"]
	check(b.preview(0).stops_shock and b.play(0) and b.s.phase=="win" and b.shock_source().is_empty(),"提前击杀阻止震场")

	# 第六课同一手牌的斩杀线。敌人仅多一滴血，进攻就从无伤取胜变成致死。
	for enemy_hp in [14,15]:
		for use_break in [false,true]:
			b = game("fei",["crow"])
			b._next_round()
			b.s.hand = ["guard","wave"]
			b.s.energy = 2
			b.s.hp = 5
			b.target().hp = enemy_hp
			if use_break:
				check(b.break_shock(1),"弃风切打断震场")
			else:
				check(b.play(0) and b.play(0),"护身、风切用完两点能量")
			b.toggle()
			advance(b,239)
			if use_break:
				check(b.s.hp==5 and b.s.broke and b.s.total==0 and b.target().hp==enemy_hp,"保命也付出本轮的斩杀机会")
			elif enemy_hp==14:
				check(b.s.phase=="win" and b.s.hp==5 and not b.s.broke,"风切加普攻及时击杀")
			else:
				check(b.s.phase=="lose" and b.target().hp==1,"未能击杀时震场穿过护身扣掉最后五血")


func _test_no_cards() -> void:
	for hero in Book.HEROES:
		for ids in [[],["trap","thorn","scarab"],["pin","jade_eye","arrow"]]:
			var b := game(hero,["guard"],ids,["fei","duo"],"normal")
			for turn in 45:
				if not b.active(): break
				b.toggle()
				for i in 240:
					if i==20: b.dodge(Vector2.DOWN)
					b.tick(1.0/60, Vector2.RIGHT if i<120 else Vector2.LEFT)
				b.events.clear()
			check(b.s.phase=="lose" and b.s.total==0 and b.s.played==0,"全程只走位、空闪、被动反击不能获胜 "+hero)
	var b := game()
	b.toggle()
	advance(b,235)
	check(b.s.total==0 and not b.s.auto and b.end_round(),"不出牌时不用等普攻就能结束一轮")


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


func _test_simultaneous_attacks() -> void:
	# 232 号战斗第三轮，班主与雏鸦在同一个物理帧出招。普攻后雏鸦正好剩 8 血。
	for with_fei in [true,false]:
		var b := game("duo",["mask"],[],["fei"] if with_fei else [],"boss",232)
		for i in 2:
			b.toggle()
			advance(b,240)
		check(b.play(b.s.hand.find("guard")),"第三轮打出护身")
		b.select(1)
		b.toggle()
		var frame := ceili(b.target().intent.time*60)
		advance(b,frame-1)
		check(ceili(b.foe_at(0).intent.time*60)==frame and b.target().hp==8,"首领与雏鸦同帧命中")
		var avoided: int = b.s.avoided
		b.events.clear()
		check(b.dodge(Vector2.UP),"迎击时发动闪避")
		advance(b,1)
		var actions := b.events.filter(func(e): return e.kind=="action")
		var expected := 1 if with_fei else 2
		check(b.foe_at(1).is_empty()==with_fei and b.foe_at(0).intent.name=="变脸","飞针击杀雏鸦，班主照常追击")
		check(actions.size()==expected and b.s.avoided==avoided+expected,"被飞针击杀的敌人不再出手，也不多记闪避")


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
	check(b.target().intent.id=="shock" and b.target().intent.damage==10,"战鼓从下一轮震场起生效")
	b.s.hand = ["needle"]
	var preview := b.preview(0)
	check(preview.absorbed == 6 and preview.damage == 3,"预览拆开吸收与实际伤害")
	check(b.play(0) and b.target().hp == 43 and b.target().armor == 0 and b.target().lines == 3,"多段先扣甲，缠线仍按命中数")
	for turn in 10:
		b.s.armor = 999
		b.toggle()
		advance(b,240)
		if turn==0: check(b.target().intent.id=="slam" and b.target().intent.damage==16,"震场后继续原招式，战鼓仍生效")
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
	for sample in [[7,3],[12,6],[24,10]]:
		var player := {"hero":"duo","hp":84,"deck":Book.HEROES.duo.starter,"relics":["clapper"],
			"friends":[],"boon":{"armor":sample[0]}}
		b.start(player,["king"],"boss",1,77)
		check(b.s.armor==sample[0] and b.s.chime==sample[1],"奇遇护甲触发金钟舌，奇数向下取整并遵守上限")
		b._block(20)
		check(b.s.chime==10,"开场补给和后续叠甲共用一轮转化上限")
		player.relics = ["scarab"]
		b.start(player,["king"],"boss",1,77)
		check(b.s.armor==sample[0]+4 and b.s.chime==0,"未装备金钟舌只获得护甲")
	b = game("fei",["crow","guard"],["fan","fang"])
	b.target().armor = 5
	b.s.hand = ["sweep"]
	var p := b.preview(0)
	check(p.damage == 18 and p.absorbed == 5 and b.play(0) and b.s.total == p.damage,"赤羽扇与碎甲牙按各目标分开结算")
	b = game("fei",["crow"],["drum","pin","crane"])
	check(b.s.energy == 4 and b.s.armor == 0,"首轮催阵鼓")
	b.toggle()
	advance(b,240)
	check(b.s.energy == 4 and b.s.armor == 7,"余能触发折纸鹤，偶数轮触发月白簪")
	b.s.energy = 0
	b.toggle()
	advance(b,240)
	check(b.s.energy == 3 and b.s.armor == 0,"用尽能量不能结转")
	b = game("fei",["caller","guard"],["horn","arrow","glass"],[],"normal")
	b.s.hand = ["needle+","needle+"]
	b.play(0)
	b.play(0)
	b.toggle()
	b.dodge(Vector2.UP)
	check(is_equal_approx(b.s.dash_left,0.30) and b.s.energy==0,"流沙盏延长闪避，照常付费")
	advance(b,17)
	check(b.s.total == 32 and b.s.armor == 8 and b.s.stopped == 1,"焰尾矢补刀，镇潮螺打断回甲")
	b = game("fei",["crow"],["trap"])
	b.s.hand = ["guard"]
	b.play(0)
	b.s.armor = 100
	b.target().intent.tracking = false
	b.target().intent.aim = Vector2(1102,200)
	b.toggle()
	advance(b,150)
	check(b.s.total == 11 and b.s.avoided == 3,"三段羽刃都避开，捕风夹只反击一次")
	check(Book.RELICS.size()==24 and Book.UNIVERSAL.size()==21,"专属和通用遗物数量")


# 在五张手牌中穷举每一步合法出法，包括抢在拆线前重洗和两张拆线争用同一次回手。
func _fei_paths(b: Battle, cards: Array) -> int:
	var piles: Array = b.s.hand+b.s.deck+b.s.discard+b.s.gone
	piles.sort()
	check(piles==cards,"回收和抽牌都不增删牌")
	var paths := 0
	for i in b.s.hand.size():
		if not b.blocked_reason(i).is_empty(): continue
		# 每张牌最多随原始牌堆和一次重洗各打一次，额外回手最多再打一次。
		if b.s.played>=2*cards.size()+1:
			check(false,"五张牌不能无限出牌")
			return 0
		var child := Battle.new()
		child.s = b.s.duplicate(true)
		child.rng.state = b.rng.state
		if not child.play(i):
			check(false,"合法出牌应成功")
			return 0
		for e in child.events:
			if e.kind=="return":
				check(not b.s.unwound and child.s.unwound and e.value in ["穿针+","回针"],"每条路径只回手一次攻击牌")
		paths += _fei_paths(child,cards)
	return maxi(1,paths)


func _test_recycling_paths() -> void:
	var count := 0
	for draw in ["step","read+"]:
		var cards := ["needle+","unwind","unwind+","stitch",draw]
		cards.sort()
		var b := Battle.new()
		b.start({"hero":"fei","deck":cards,"hp":72,"relics":["shuttle","lotus"],"friends":["qing"]},["crow"],"boss",0,303)
		b.target().hp = 2000
		var paths := _fei_paths(b,cards)
		check(paths>1,"同一副手牌应能走出多种出法 "+draw)
		count += paths
	print("FEI paths=%d" % count)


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
