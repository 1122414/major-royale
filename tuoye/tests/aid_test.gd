extends SceneTree
## 同一局面下既能押中斩杀，也能放弃本来可以保命的护身而落败。
const Journey := preload("res://core/journey.gd")
const Book := Journey.Book
const Battle := Journey.Battle
const Profile := preload("res://core/profile.gd")
const Paths := preload("res://tests/paths.gd")
var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures<=12: printerr("FAIL ",label)


func _initialize() -> void:
	_pools()
	_stakes()
	_encounters()
	_checkpoints()
	print("AID checks=%d failures=%d" % [checks,failures])
	quit(int(failures>0))


func _battle(hero: String, n: int, energy: int) -> Battle:
	var b := Battle.new()
	var supply := {"random":1}
	for guest in Book.HEROES:
		if guest!=hero: supply[guest] = Journey.PROMISE_USES
	b.start({"hero":hero,"hp":60,"deck":Book.HEROES[hero].starter,"friends":[],
		"relics":[],"aid":supply},["crow"],"boss",0,n)
	b.s.energy = energy
	b.events.clear()
	return b


func _pools() -> void:
	for hero in Book.HEROES:
		var others := Book.HEROES.keys()
		others.erase(hero)
		for energy in [1,2,3]:
			var seen := {}
			var cards := {}
			for source in ["random"]+others:
				for n in 80:
					var b := _battle(hero,n,energy)
					var before := b.s.duplicate(true)
					var rng := b.rng.state
					var timing := b.timing.state
					check(b.call_aid(source),"有能量和次数可以求援")
					var a: Dictionary = b.s.aid_result
					if a.is_empty(): continue
					var card := Book.read(a.card)
					cards[a.card] = true
					if source=="random": seen[a.hero] = true
					check(a.hero in others and (source=="random" or a.hero==source),"只来指定旅人或未上场的其他人")
					check(a.card in Book.HEROES[a.hero].pool and a.card in Book.HEROES[a.hero].aid,
						"旅人只打自己的援助牌")
					check(a.cost==card.cost and b.s.energy==energy-card.cost and b.s.energy>=0,"实际费用不超过当时能量")
					check(b.rng.state==rng and b.timing.state==timing,"求援抽签不改变洗牌或敌方时钟")
					check(b.s.acted==0 and b.s.played==0 and b.s.first_attack and b.s.gone==[] and b.s.discard==[],
						"援助不计手牌、不入弃牌和消耗堆")
					check(b.s.hand.size()+b.s.deck.size()==10 and b.s.hand.size()==5+a.draw,"援助抽牌守恒")
					check(a.damage==b.s.total and a.blocked==b.s.absorbed and a.armor==b.s.armor
						and a.chime==b.s.chime and a.lamps==b.s.lamps and a.lines==b.target().lines,"登场反馈与实际结算一致")
					var expected: Dictionary = before.aid
					expected[source] -= 1
					check(b.s.aid==expected and b.events[0].kind=="aid","只扣所选来源，独立标记演出")
					var settled := b.s.duplicate(true)
					check(not b.call_aid(others[0]) and settled==b.s,"同一战切换来源也不能连用")
			check(seen.size()==2,"两位候选均可响应")
			for guest in others:
				var free := false
				for code in Book.HEROES[guest].aid:
					var cost: int = Book.read(code).cost
					if cost==0: free = true
					check(cards.has(code)==(cost<=energy),"只抽得到付得起的牌 "+code)
				check(free,"每位旅人的求援都有机会零费")
	var b := _battle("fei",55,0)
	var before := b.s.duplicate(true)
	check(not b.call_aid("random") and b.s==before and b.events.is_empty(),"零能量不能赌免费牌")
	b.s.energy = 3
	b.s.aid.duo = 0
	check(not b.call_aid("duo") and not b.call_aid("fei") and not b.call_aid("unknown") and b.events.is_empty(),"耗尽、自己和未知来源均拒绝")
	for phase in ["win","lose"]:
		b.s.phase = phase
		check(not b.call_aid("random"),"战后不能扣次数")
	var lit := false
	for n in 80:
		var full := _battle("fei",n,1)
		full._draw(Battle.HAND_LIMIT-full.s.hand.size())
		full.call_aid("qing")
		if full.s.aid_result.card!="light": continue
		lit = true
		check(full.s.aid_result.draw==0 and full.s.aid_result.lamps==2 and full.s.hand.size()==Battle.HAND_LIMIT,
			"满手点灯仍加灯火，不虚报抽牌")
		break
	check(lit,"点灯样本")


func _stakes() -> void:
	var observed := {}
	for n in 160:
		var b := _battle("fei",n,2)
		b._next_round()
		b.s.hp = 6
		b.target().hp = 15
		b.s.energy = 2
		b.s.hand = ["needle","guard"]
		b.s.acted = 1
		b.s.auto = true
		if n==0:
			check(b.play(0) and b.play(0),"穿针和护身")
			b._execute(b.target())
			check(b.s.hp==1 and b.target().hp==6,"稳妥打法保住 1 血")
			continue
		b.call_aid("random")
		var code: String = b.s.aid_result.card
		if code in observed: continue
		observed[code] = true
		match code:
			"echo":
				# 第五针已经击杀，最后一针不再落下。
				var preview := b.preview(0)
				check(preview.echoes==1 and preview.damage==15 and preview.dead and b.play(0)
					and b.s.total==15 and b.s.phase=="win","青檀回光后穿针斩杀，预览符合实际命中")
			"clang":
				check(b.s.armor==3 and b.s.total==6 and b.play(0) and b.s.phase=="win","老铎撞铃接穿针")
			"chime","quake":
				check(b.s.energy==0 and b.target().hp==3 and not b.play(1),"两费援助没有救命保底")
				b._execute(b.target())
				check(b.s.phase=="lose","震场真实结算落败")
			"brace":
				check(b.play(1) and b.s.armor==10,"主动补甲接护身")
				b._execute(b.target())
				check(b.s.hp==6 and b.s.phase=="plan","完整格挡")
	for code in ["echo","clang","chime","quake","brace"]: check(observed.has(code),"覆盖 "+code)
	var b := _battle("qing",72,3)
	b.s.relics = ["lotus","mirror"]
	b.s.echo = 1
	b.s.acted = 2
	b.s.armor = 8
	b.s.lamps = 3
	b.s.hand = ["spark"]
	check(b.call_aid("fei") and b.s.acted==2 and b.s.first_attack and b.s.echo==1 and b.s.lamps==3 and b.s.armor>=8,
		"不抢走下一次重放或消耗原有防御资源")
	check(b.preview(0).echoes==2 and b.play(0) and b.s.acted==3 and b.s.hand.size()==1,"亲手出牌仍能触发并蒂莲和双重放")
	b._next_round()
	check(not b.call_aid("random"),"换轮不重置求援")


func _encounters() -> void:
	for hero in Book.HEROES:
		var j := Journey.new()
		j.begin(hero,402)
		check(Paths.reach(j,"shrine") and j.travel(j.choice_index("shrine")),"走到同行者")
		var guest: String = j.s.choice.guest
		var original := j.checkpoint()
		check(j.choose_guest(true) and j.s.friends.is_empty() and j.s.aid[guest]==2 and not j.choose_guest(false),"承诺与技艺二选一")
		j.s.aid[guest] = 0
		check(j.restore(j.s) and j._friend()!=guest,"承诺用完仍不能补拿同一人的被动")
		check(j.restore(original) and j.choose_guest(false) and j.s.friends==[guest] and j.s.aid=={"random":1},"读档改选被动不赠指定次数")
		j.s.phase = "wanderer"
		j.s.offers = [{"id":"nest"},{"id":"shrine"}]
		var other := j.souvenir_guest(1)
		var before := j.s.duplicate(true)
		var description := j.souvenir(1,false,true)
		check(other!=hero and other!=guest and j.s==before and description.contains("承诺"),"拾途者可选另一人，预览不兑现")
		check(j.souvenir(1,true,true)==description and j.s.phase=="passage" and j.s.aid[other]==2 and j._friend().is_empty(),"拾途者也可以选择指定求援")
		check(j.sail(2) and j.s.aid=={"random":1,other:2} and j.node("shrine").type=="upgrade","换幕不刷新，已遇两人改为强化")


func _checkpoints() -> void:
	var j := Journey.new()
	j.begin("fei",111,0,false,7)
	var old := j.s.duplicate(true)
	old.version = 4
	old.erase("aid")
	old.friends = ["qing"]
	check(j.restore(old) and j.s.level==7 and j.s.friends==["qing"] and j.s.aid=={"random":1} and not old.has("aid"),"四版旧档保留进阶、被动，迁移不改原档")
	for bad in [null,{},{"random":2},{"random":-1},{"random":1.0},{"random":1,"duo":3},
			{"random":1,"fei":1},{"random":1,"qing":0},{"random":1,"x":1}]:
		var malformed := j.checkpoint()
		malformed.aid = bad
		check(not j.restore(malformed),"不接收非法援助存档 "+str(bad))
	check(not j._guest_reward("duo",true,true).is_empty() and j.restore(j.s),"旧档获得承诺后仍可继续")
	check(j.travel(0) and j.fight.call_aid("duo"),"使用承诺")
	var result: Dictionary = j.fight.s.aid_result
	var entry := j.checkpoint()
	check(j.checkpoint()==entry and entry.aid.duo==2 and j.fight.s.aid.duo==1,"重打本场恢复战前次数，重复保存不篡改实战")
	check(j.restore(entry),"本场重开")
	for i in 12:
		j.fight.preview(0)
		j.fight.aid_pool("duo")
	check(j.fight.call_aid("duo") and j.fight.s.aid_result==result,"相同费用条件下反复预览、读档不改求援结果")
	j.fight.s.phase = "win"
	check(j.resolve() and not j.resolve() and j.s.aid.duo==1,"战果只扣一次")
	var p := Profile.new()
	p.path = ""
	check(p.store(j) and j.restore(p.data.run) and j.s.aid.duo==1,"战后读档保留余额")
	check(p.current_entry().get("aid")==j.s.aid,"途中记录余次")
	p.retire()
	var archived: Dictionary = p.history.back().duplicate(true)
	check(archived.get("aid")==j.s.aid and Profile.Record.valid(archived),"战绩记录余次")
	archived.erase("aid")
	check(Profile.Record.valid(archived),"旧战绩无需伪造援助历史")
	check(j.draft(-1) and Paths.reach(j,"shop") and j.travel(j.choice_index("shop")) and j.raid(),"挑战阿玖")
	check(j.fight.call_aid("duo") and j.fight.s.friends==["qing"],"下一场使用最后一次，技艺独立生效")
	j.fight.s.phase = "lose"
	j.fight.s.hp = 0
	check(j.resolve() and j.s.phase=="spoils" and j.s.aid.duo==0 and j.restore(j.s),"单挑失败后仍消耗承诺")
