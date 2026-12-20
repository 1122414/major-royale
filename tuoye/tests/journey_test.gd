extends SceneTree
const Journey := preload("res://core/journey.gd")
const Profile := preload("res://core/profile.gd")
const Book := preload("res://core/catalog.gd")
var checks := 0
var failures := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)


func _initialize() -> void:
	var j := Journey.new()
	for hero in Book.HEROES:
		j.begin(hero,43)
		check(j.travel(0), "首战")
		var cards: Array = j.fight.s.deck + j.fight.s.hand
		var original: Array = j.s.deck.duplicate()
		cards.sort()
		original.sort()
		check(cards == original, "固定起手不增加卡牌")
		check(not j.travel(0) and not j.resolve(), "战斗不能重复进入或预领")
		j.fight.s.phase = "lose"
		j.fight.s.hp = 0
		check(j.resolve() and j.s.phase == "lost" and j.s.gold == 42,"战败没有奖励")
	j.begin("fei",125)
	j.travel(0)
	j.fight.play(0)
	var save := Profile.new()
	save.path = OS.get_cache_dir().path_join("tuoye-test-%d.save" % OS.get_process_id())
	check(save.store(j),"写入独立测试目录")
	var fresh := Profile.new()
	fresh.path = save.path
	fresh.read()
	check(j.restore(fresh.data.run) and j.fight.s.played == 0 and j.fight.s.hand[0] == "needle","重开同一种子")
	check(not j.restore({"version":111}),"拒绝不兼容档")
	_win(j)
	check(j.draft(-1) and not j.draft(-1) and j.s.gold == 57, "选牌跳过奖励仅一次")
	check(j.travel(1) and j.s.phase == "shop","岔路去市集")
	var before := j.s.duplicate(true)
	check(not j.equip("mirror") and not j.buy(-1) and j.s == before,"拒绝越权购买")
	check(j.equip("shuttle") and j.s.gold == 12 and not j.equip("shuttle"),"可从正常路线买到燕尾梭")
	check(not j.buy(0) and not j.edit(1) and j.s.gold == 12,"余额不足不扣款")
	check(save.store(j) and save.store(j),"重复持久化")
	fresh.read()
	check(fresh.data.run == j.s and j.restore(fresh.data.run),"商店读档保留售罄")
	var malformed := j.s.duplicate(true)
	malformed.shop.cards = ["wrong"]
	check(not j.restore(malformed),"拒绝缺失商品的存档")
	malformed = j.s.duplicate(true)
	malformed.route.clear()
	check(not j.restore(malformed),"拒绝缺失路线的存档")
	check(save.store(j),"保留上一份可用存档")
	var broken := FileAccess.open(save.path,FileAccess.WRITE)
	broken.store_32(200)
	broken.store_32(9)
	broken.close()
	var backed := Profile.new()
	backed.path = save.path
	backed.read()
	check(backed.data.run==j.s,"主档截断时自动读取上一份")
	check(j.leave() and j.choices().size() == 1 and j.choices()[0].id == "forge","市集错过戏台")
	check(j.travel(0) and j.edit(0) and j.s.deck[0] == "needle+" and not j.edit(1),"强化一次")
	for suffix in ["",".previous"]:
		var temp: String = save.path + suffix
		if FileAccess.file_exists(temp):
			DirAccess.remove_absolute(temp)
	for hero in Book.HEROES:
		for variant in 16:
			_route(hero,variant)
		_reserve(hero)
	print("JOURNEY checks=%d failures=%d" % [checks, failures])
	quit(int(failures > 0))


func _reserve(hero: String) -> void:
	var j := Journey.new()
	j.begin(hero,78)
	check(not j.reserve(0),"不能提前指定")
	j.s.step = 6
	j.s.route = ["start","shop","forge","cross","camp","gate"]
	j.s.gold = Journey.RESERVE_COST-1
	check(not j.reserve(0) and j.s.reserved=="","钱不够不扣款")
	j.s.gold += 1
	var base := j.s.duplicate(true)
	var normal := Journey.new()
	check(normal.restore(base) and normal.travel(0),"建立首领战随机起手")
	for i in base.deck.size():
		check(j.restore(base) and j.reserve(i) and not j.reserve(i),"保留一次 "+hero)
		var paid := j.s.duplicate(true)
		check(j.restore(paid) and j.s.gold==0 and j.travel(0) and not j.reserve(i),"读档后零余额不重复扣款")
		check(base.deck[i] in j.fight.s.hand and j.fight.s.hand.size()==5,"选中的牌进入起手")
		var cards: Array = j.fight.s.deck + j.fight.s.hand
		cards.sort()
		var expected: Array = base.deck.duplicate()
		expected.sort()
		check(cards==expected,"指定起手不复制或丢牌")
		if base.deck[i] in normal.fight.s.hand:
			check(j.fight.s.hand==normal.fight.s.hand,"原本在手中时保持其余牌的顺序")
		var hand: Array = j.fight.s.hand.duplicate()
		check(j.restore(j.s) and j.fight.s.hand==hand and j.s.gold==0,"首领战读档起手不变")
		_win(j)
		check(j.s.reserved=="" and j.s.gold==25,"战利品只领一次并消耗选择")


func _win(j: Journey) -> void:
	# 仅隔离检验出战后的事务。无修改的实战全程由 pilot_test 负责。
	for foe in j.fight.s.foes.duplicate():
		j.fight._hit(foe,foe.hp,1,"attack")
	check(j.resolve() and not j.resolve(),"战斗奖励不重复")


func _route(hero: String, variant: int) -> void:
	var j := Journey.new()
	j.begin(hero,variant + 77,variant % 2,variant > 7)
	var previous := 0
	for n in 100:
		var r := Journey.new()
		if j.s.phase == "clear":
			var profile := Profile.new()
			profile.path = ""
			check(profile.store(j) and not r.restore(j.s) and profile.data.run.is_empty()
				and profile.data.wins == [hero],"通关不能重复读档领奖，仅记录角色解锁")
		else:
			check(r.restore(j.s) and r.s == j.s,"状态回放 " + j.s.phase)
		match j.s.phase:
			"map":
				var options := j.choices()
				var pick := 0
				if j.s.step == 1: pick = (variant + j.s.act) % 2
				if j.s.step == 2 and options.size() > 1: pick = (variant >> 1) % 2
				if j.s.step == 4: pick = (variant >> 2) % 2
				if j.s.step == 5: pick = 1
				check(not j.travel(options.size()) and j.travel(pick), "只能前往可达地点")
			"battle":
				check(j.fight.s.hand == r.fight.s.hand,"重进战斗起手相同")
				_win(j)
			"shop":
				var total: int = j.s.gold
				var cost := j.cut_cost()
				check(j.edit(0) and not j.edit(0) and j.s.gold == total - cost, "商店限删一次")
				check(j.buy(0) and not j.buy(0),"商品限购")
				check(j.refresh() and j.s.shop.refresh == 1,"刷新商品")
				j.leave()
			"draft":
				check(j.s.offers.size() == 3 and j.draft(0),"选牌")
			"relic":
				var id: String = j.s.offers[0]
				if j.s.relics.size() == 3:
					check(not j.equip(id) and j.equip(id,1) and j.s.relics[1] == id,"第四件装备需明确替换")
				else:
					check(j.equip(id),"装备入槽")
			"copy":
				var count: int = j.s.deck.size()
				check(j.edit(0) and j.s.deck.size() == count + 1 and j.s.deck.back() == j.s.deck.front(),"戏台复制")
			"upgrade":
				for i in j.s.deck.size():
					if j.edit(i): break
			"guest":
				var visitor: String = j.s.choice.guest
				check(visitor != hero and visitor not in j.s.friends and j.leave() and visitor in j.s.friends,"援助无自身和重复")
			"rest":
				j.s.hp -= 11
				check(j.leave() and j.s.hp == j.s.max_hp,"营地生命上限")
			"wanderer":
				previous += 1
				var before := j.s.duplicate(true)
				var gift := j.souvenir(0)
				check(not gift.is_empty() and j.s == before and j.souvenir(0,true) == gift,"拾途者赠礼和说明一致")
			"passage":
				check(not j.sail(0) and j.sail((j.s.act + 1)*2 + ((variant >> (j.s.act + 1)) % 2)), "换乘仅能前往下一幕")
			"clear":
				check(j.s.relics.size() == 3 and j.s.kills >= 12 and j.s.step == 6 and previous == 1, "三幕终局")
				return
	check(false,"路线未结束 " + j.s.phase)
