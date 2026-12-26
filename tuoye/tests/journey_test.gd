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
	j.begin("fei",43)
	check(j.s.deck.count("guard")==1 and j.s.deck.count("seam")==1,"绯的新旅程可用绣骨防守")
	var old_fei := j.s.duplicate(true)
	old_fei.deck[6] = "guard"
	check(j.restore(old_fei) and j.travel(0),"绯的双护身旧档能继续首战")
	var old_deck: Array = j.fight.s.hand+j.fight.s.deck
	check(old_deck.size()==10 and old_deck.count("guard")==2 and not old_deck.has("seam"),"不改旧局里已持有的卡牌")
	j.begin("duo",43)
	check(j.s.deck.count("brace")==1 and j.s.deck.count("chime")==2,"老铎起手一张架锤、两张震钟")
	var prior := j.s.duplicate(true)
	prior.version = 1
	prior.erase("plan")
	prior.erase("merchant")
	prior.deck[1] = "brace"
	check(j.restore(prior) and j.travel(0),"老铎旧档能进入首战")
	var replay: Array = j.fight.s.hand + j.fight.s.deck
	check(replay.size()==10 and replay.count("brace")==2 and replay.count("chime")==1,"旧牌组保留原有防御牌")
	j.begin("fei",125)
	j.s.plan = Journey.CLASSIC.duplicate(true) # 保留旧版存档岔路的精确顺序。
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
	backed.data.music = false
	check(backed.store(),"恢复后首次写入新的主档")
	var restored := Profile.new()
	restored.path = save.path
	restored.read()
	check(restored.data.run==j.s and not restored.data.music,"首次写入会生效")
	broken = FileAccess.open(save.path,FileAccess.WRITE)
	broken.store_32(100)
	broken.close()
	var twice := Profile.new()
	twice.path = save.path
	twice.read()
	check(twice.data.run==j.s and twice.data.music,"连续两次主档损坏仍能回到原先的可用备份")
	twice.data.slow = true
	check(twice.store() and twice.store(),"恢复后继续保存")
	var previous := Profile.new()
	previous.path = save.path+".previous"
	previous.read()
	check(previous.data.run==j.s and previous.data.slow,"主档修复后正常轮换备份")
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
	_test_maps()
	_test_patrol()
	_test_shop()
	_test_loot()
	print("JOURNEY checks=%d failures=%d" % [checks, failures])
	quit(int(failures > 0))


func _reserve(hero: String) -> void:
	var j := Journey.new()
	j.begin(hero,78)
	j.s.plan = Journey.CLASSIC.duplicate(true)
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
		j.fight._hit(foe,foe.hp+foe.armor,1,"attack")
	check(j.resolve() and not j.resolve(),"战斗奖励不重复")


func _route(hero: String, variant: int) -> void:
	var j := Journey.new()
	j.begin(hero,variant + 77,variant % 2,variant > 7)
	var previous := 0
	for n in 230:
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
				var pick := (n+variant)%options.size()
				for id in ["start","cross","risk","boss"]:
					if j.choice_index(id) >= 0: pick = j.choice_index(id)
				if j.choice_index("nest") >= 0: pick = j.choice_index(["nest","shop"][(variant+j.s.act)%2])
				if j.choice_index("forge") >= 0:
					pick = j.choice_index("theatre" if j.choice_index("theatre")>=0 and (variant>>1)%2==0 else "forge")
				if j.choice_index("camp")>=0 and j.choice_index("shrine")>=0: pick = j.choice_index(["shrine","camp"][(variant>>2)%2])
				check(not j.travel(options.size()) and j.travel(pick), "只能前往可达地点")
			"battle":
				check(j.fight.s.hand == r.fight.s.hand,"重进战斗起手相同")
				_win(j)
			"shop":
				var total: int = j.s.gold
				var cost := j.cut_cost()
				check(j.edit(0) and not j.edit(0) and j.s.gold == total - cost, "商店限删一次")
				check(j.buy(0) and not j.buy(0),"商品限购")
				var price := j.refresh_cost()
				var balance: int = j.s.gold
				check(j.refresh() == (balance >= price) and j.s.shop.refresh == int(balance >= price)
					and j.s.gold == (balance-price if balance>=price else balance),"刷新或余额不足原样保留")
				j.leave()
			"event":
				var deals := j.local_deals()
				var index := variant%2
				if not j.deal_allowed(deals[index]): index = 1-index
				check(j.accept(index),"旅途事件可结算")
			"trim":
				check(j.edit(0),"旅途删牌")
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
				if j.s.phase=="upgrade": j.leave()
			"guest":
				var visitor: String = j.s.choice.guest
				check(visitor != hero and visitor not in j.s.friends and j.leave() and visitor in j.s.friends,"援助无自身和重复")
			"rest":
				j.s.hp = j.s.max_hp-11
				check(j.leave() and j.s.hp == j.s.max_hp,"营地生命上限")
			"wanderer":
				previous += 1
				var before := j.s.duplicate(true)
				var gift := j.souvenir(0)
				check(not gift.is_empty() and j.s == before and j.souvenir(0,true) == gift,"拾途者赠礼和说明一致")
			"passage":
				check(not j.sail(0) and j.sail((j.s.act + 1)*2 + ((variant >> (j.s.act + 1)) % 2)), "换乘仅能前往下一幕")
			"clear":
				check(j.s.relics.size() == 3 and j.s.kills >= 15 and j.s.step == 15 and previous == 1, "三幕终局")
				return
	check(false,"路线未结束 " + j.s.phase)


func _at_node(world: int, id: String, seed_num := 555) -> Journey:
	var j := Journey.new()
	j.begin("fei",seed_num)
	j.s.world = world
	j.s.act = world / 2
	j._make_plan()
	check(preload("res://tests/paths.gd").reach(j,id),"可达前缀 "+id)
	check(j.travel(j.choice_index(id)),"实际路网可达 "+id)
	return j


func _test_patrol() -> void:
	for world in Journey.WORLDS.size():
		var j := _at_node(world,"patrol")
		var id: String = Journey.FIGHTS[world][1][0]
		var base: int = Journey.Foes.make(id,0,j.s.act,"normal").hp
		var expected: int = {2:58,3:68}.get(world,base)
		for level in [0,5,10]:
			j.s.level = level
			var armor := 12 if level==0 else 16
			var note: String = j.node("patrol").cost
			check(note.contains("%d 生命" % expected) and note.contains("%d 护甲" % armor),
				"地图注明哨兵开场生命与实际总甲 %d/%d" % [world,level])
			check(j.restore(j.s),"重载哨兵战 %d/%d" % [world,level])
			var foe := j.fight.target()
			check(j.fight.s.foes.size()==1 and foe.id==id and foe.hp==expected and foe.max_hp==expected and foe.armor==armor,
				"只加强第二幕落单哨兵，重载不叠加 %d/%d" % [world,level])
		j.s.choice = j.node("nest")
		j._start_fight()
		check(j.fight.target().hp==base and j.fight.target().armor==4,"同种敌人在小队中保留原数值")


func _test_maps() -> void:
	var j := Journey.new()
	for world in Journey.WORLDS.size():
		var variants := {}
		var markets := {}
		for seed_num in range(20,68):
			j.begin("fei",seed_num)
			j.s.world = world
			j.s.act = world/2
			j._make_plan()
			var plan: Array = j.s.plan.duplicate(true)
			var all := []
			for i in plan.size():
				var row: Array = plan[i]
				all.append_array(row)
				if "shop" in row: markets[i] = true
				check(row.size() in [1,2,3,4],"最多四个落脚点")
			check(plan.size()==16 and all.size()>=48 and all.size()<=51,"16 站、48 至 51 个落脚点")
			variants[str(plan)] = true
			check(all.count("local")==1 and all.find("nest")<all.find("theatre") and all.front()=="start" and all.back()=="boss","特色和首尾站、守卫开路")
			check(j.restore(j.s) and j.s.plan == plan,"读档后无重抽")
			j._make_plan()
			check(j.s.plan == plan,"同一种子可复现完整路网")
		print("MAP ",Journey.WORLDS[world]," seeds=48 plans=",variants.size()," shop_rows=",markets.size())
		check(variants.size()>=30 and markets.size()>=3,"同一张地图可改变顺序、分支方向与商店站点")
		for choice in 2:
			j = _at_node(world,"local")
			var deals := j.local_deals()
			check(j.s.phase=="event" and deals.size()==2 and j.restore(j.s) and j.local_deals()==deals,"本地事件读档不重抽")
			var deal: Dictionary = deals[choice]
			var before := j.s.duplicate(true)
			check(j.accept(choice) and not j.accept(choice),"事件只能结算一次")
			check(j.s.gold==before.gold+deal.get("coins",0) and j.s.hp==mini(before.max_hp,before.hp+deal.get("life",0)),"事件扣款与回血一致")
			if deal.has("edit"):
				check(j.restore(j.s) and j.edit(0) and j.s.deck.size()==before.deck.size()+(1 if deal.edit=="copy" else -1),"事件复制或删牌")
			if deal.has("card"): check(deal.card in j.s.deck,"事件获得预告的牌")
			if deal.has("upgrade"):
				check(deal.upgrade.size()==2,"熔炉强化两张")
				for index in deal.upgrade: check(j.s.deck[index]==before.deck[index]+"+","按预览强化")
			check(j.s.phase=="map" and j.s.route.back()=="local" and j.restore(j.s),"事件后回图可存读")
	j = _at_node(4,"local")
	j.s.hp = 10
	var before := j.s.duplicate(true)
	check(not j.accept(0) and j.s==before,"拒绝致命血契")
	check(j.node("local").gain.contains("删牌") and j.local_deals()[1].edit=="trim","血契预告可删牌")
	j.s.deck.resize(5)
	check(j.node("local").gain.contains("恢复 6 生命") and j.local_deals()[1].life==6,"五张牌时血契预告随恢复选项变化")
	check(j.accept(1) and j.s.hp==16 and j.s.deck.size()==5,"小牌组领取预告的回复")
	j = _at_node(0,"local")
	j.s.gold = 5
	before = j.s.duplicate(true)
	check(not j.accept(1) and j.s==before,"兑彩不足不扣款")
	j.begin("fei",250)
	var legacy := j.s.duplicate(true)
	legacy.erase("plan")
	legacy.erase("merchant")
	legacy.version = 1
	legacy.step = 1
	legacy.route = ["start"]
	check(j.restore(legacy) and j.s.plan==Journey.CLASSIC and j.choice_index("shop")==1,"旧档当前幕保留原路线")
	j.travel(1)
	legacy = j.s.duplicate(true)
	legacy.erase("plan")
	legacy.erase("merchant")
	legacy.shop.erase("stock")
	legacy.version = 1
	legacy.shop.cards[0] = ""
	check(j.restore(legacy) and j.s.shop.cards[0]=="" and j.refresh(),"旧版商店售罄与换货兼容")
	j.begin("fei",300)
	legacy = j.s.duplicate(true)
	legacy.plan[1] = ["unknown"]
	check(not j.restore(legacy),"拒绝无法渲染的路线")


func _test_shop() -> void:
	var j := _at_node(0,"shop")
	j.s.relics = ["dice"]
	var sum: int = j.s.gold
	var old: Dictionary = j.s.shop.duplicate(true)
	check(j.refresh_cost()==0 and j.refresh() and j.s.gold==sum and j.refresh_cost()==5,"海蓝骰首次刷新免费")
	for code in j.s.shop.cards:
		check(Book.base(code) not in old.cards.map(Book.base),"换货不重复上一批牌")
	check(j.s.shop.relic != old.relic,"换货更新遗物")
	check(j.edit(0) and j.refresh() and not j.edit(1) and j.s.gold==sum-25,"换货不能重置删牌次数")
	j.s.gold = 4
	var before := j.s.duplicate(true)
	check(not j.refresh() and j.s==before,"余额不足，库存和现金不变")
	for win in [true,false]:
		for full in [true,false]:
			j = _at_node(0,"shop")
			if full: j.s.relics = ["lotus","fire","ring"]
			check(j.buy(0),"开战前允许正常交易")
			var stock: Dictionary = j.s.shop.duplicate(true)
			before = j.s.duplicate(true)
			check(j.raid() and not j.raid() and j.s.merchant=="duel" and j.fight.target().id=="ajiu","开战即封店")
			check(j.restore(j.s) and j.s.shop == stock and j.s.phase=="battle" and not j.buy(1) and not j.refresh(),"单挑读档无法回店")
			var corrupt := j.s.duplicate(true)
			corrupt.merchant = "open"
			check(not j.restore(corrupt),"拒绝重开商店的单挑存档")
			if win:
				_win(j)
				check(j.s.deck==before.deck+[stock.cards[1],stock.cards[2]] and j.s.merchant=="won","只收下未售出商品")
				check(j.pending_loot()==full,"满槽时等待手动替换")
				if full:
					check(j.restore(j.s) and not j.equip(stock.relic) and j.equip(stock.relic,1) and not j.equip(stock.relic,2),"免费选择替换且只领一次")
				check(stock.relic in j.s.relics and not j.pending_loot(),"胜利获得剩余遗物")
			else:
				j.fight.s.hp = 0
				j.fight.s.phase = "lose"
				check(j.resolve() and j.s.merchant=="lost" and j.s.hp==1 and not j.pending_loot(),"败北留一命")
				check(j.s.deck==before.deck and j.s.relics==before.relics and not j.equip(stock.relic,0),"败北不给货")
			check(j.s.phase=="spoils" and j.restore(j.s) and j.s.gold==before.gold,"单挑没有重复金币")
			check(j.leave() and not j.leave() and j.restore(j.s),"结算推进一次")
			for world in [2,4]:
				j.s.phase = "passage"
				check(j.sail(world),"换乘")
				for row in j.s.plan: check("shop" not in row,"后续不出现销售节点")
				check(j.restore(j.s) and not j.raid() and not j.refresh(),"读档仍然停业")
	j = _at_node(0,"shop")
	j.s.gold = 300
	for i in 3: j.buy(i)
	j.equip(j.s.shop.relic)
	check(not j.can_raid() and not j.raid(),"无剩余货物不开放空抢")
	j.begin("fei",511)
	check(j.s.merchant=="open","新旅程重置")


func _test_loot() -> void:
	for hero in Book.HEROES:
		var rates := [0,0,0,0]
		for n in 200:
			var j := Journey.new()
			j.begin(hero,n)
			j.travel(0)
			_win(j)
			var seen := []
			for code in j.s.offers:
				var base := Book.base(code)
				check(base not in seen,"三张奖励不重样")
				seen.append(base)
				rates[Book.grade(code)] += 1
			check(seen[0] in Book.HEROES[hero].pool,"首格一定是角色牌")
			for tier in ["elite","boss"]:
				j.s.choice.tier = tier
				j._draft_cards()
				check(Book.grade(j.s.offers[0]) >= (3 if tier=="boss" else 2),"精英保紫，首领保金")
		print("GRADES ",hero," 600 normal cards ",rates)
		check(rates[0]>rates[1] and rates[1]>rates[2] and rates[2]>rates[3] and rates[3]>0,"四阶均能出现且高阶更稀有")
	var j := _at_node(0,"camp")
	j.s.relics = ["gourd"]
	j.s.hp = 10
	check(j.leave() and j.s.hp == 38,"春露葫芦提升实际营地回复")
	j.begin("fei",10)
	j.s.hp = 35
	j.s.relics = ["seed","jade"]
	j.travel(0)
	_win(j)
	check(j.s.hp == 48,"长青种按胜利时的血量判断")
