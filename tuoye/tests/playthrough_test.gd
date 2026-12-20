extends "res://tests/interface_test.gd"
## 以真实菜单、鼠标和键盘打穿一局。测试时按固定步长快进，不设置角色数值、敌人或手牌。
const Pilot := preload("res://tests/pilot_test.gd")
const Book := preload("res://core/catalog.gd")
var boss_damage: Array = []
var turns := 0


func _run() -> void:
	g = Scene.instantiate()
	g.isolated = true
	root.add_child(g)
	current_scene = g
	# 在同一线程内逐帧快进，让战斗的结果独立于录屏和 GPU 速度。
	g.set_physics_process(false)
	await frames(4)
	await press("lead/0")
	seed(20261220)
	await press("new")
	for i in 230:
		if failures: break
		var s := g.run.s
		match s.phase:
			"map":
				var option := Pilot.route_option(g.run,1-s.act)
				if option > 0: await press("choose/"+str(option))
				await press("travel")
				if g.travel.walking_to >= 0: g.travel.advance(2)
				await frames()
			"battle": await _fight()
			"event": await press("deal/"+str(Pilot.deal_option(g.run)))
			"trim":
				await press("edit/0")
				await press("apply")
			"shop":
				if s.relics.size() < 3 and s.gold >= s.shop.price:
					await press("equip/"+s.shop.relic)
				if s.deck.size() > 5 and s.deck.has("guard") and s.gold >= g.run.cut_cost():
					await press("remove")
					await press("edit/"+str(s.deck.find("guard")))
					await press("apply")
				await press("leave")
			"upgrade","copy":
				var id: int = -1
				for k in s.deck.size():
					if not s.deck[k].ends_with("+") and s.deck[k] in Pilot.PICKS:
						id = k
						break
				if id >= 0:
					for page in (id / (10 if s.phase=="upgrade" else 14)): await press("next")
					await press("edit/"+str(id))
					await press("apply")
				else:
					await press("skip_edit")
					await press("yes")
			"draft":
				var button := "skip"
				for k in s.offers.size():
					if Book.base(s.offers[k]) in Pilot.PICKS:
						button = "draft/"+str(k)
						break
				await press(button)
			"relic":
				var taken := false
				for id in Pilot.PRIORITY:
					if id not in s.offers: continue
					if s.relics.size() < 3:
						await press("equip/"+id)
						taken = true
					else:
						for k in 3:
							if Pilot.PRIORITY.find(s.relics[k]) > Pilot.PRIORITY.find(id):
								await press("equip/"+id)
								await press("swap/"+str(k))
								taken = true
								break
					if taken: break
				if not taken: await press("leave")
			"guest","rest": await press("leave")
			"wanderer": await press("souvenir/0")
			"passage": await press("board/"+str((s.act+1)*2))
			"clear","lost": break
			_: check(false,"未覆盖的阶段 "+s.phase)
	var end := g.run.s
	check(end.phase == "clear" and end.kills==15 and end.step==15 and end.past.size()==2 and boss_damage.size()==3,"自然三幕通关")
	if end.phase=="clear":
		await snap("actual_ending")
		await press("recap")
		var record := g.viewed
		check(record.result=="clear" and record.played==end.played and record.deck==end.deck and record.level==0 and record.kills==end.kills,"真实通关战绩与结算一致")
		check(record.legs.size()==3 and record.legs.all(func(leg): return leg.places.size()==16),"真实通关 48 个地点")
		await snap("actual_record")
		await press("memory")
		await snap("actual_memory")
		await press("back")
		await press("back")
		await press("home")
		check(g.profile.data.wins==["fei"] and g.profile.data.run.is_empty(),"通关后解锁异构并清理途中档")
		await press("alt")
		await press("starter")
		await snap("alternate")
	print("PLAYTHROUGH checks=%d failures=%d seed=%s wins=%d cards=%d turns=%d bosses=%s best=%d" % [
		checks,failures,end.seed,end.kills,end.played,turns,boss_damage,end.best])
	g.shutdown(int(failures>0))


func _set_move(dir: Vector2) -> void:
	for k in [KEY_W,KEY_A,KEY_S,KEY_D]:
		if g.held.has(k): key(k,false)
	if dir.x < 0: key(KEY_A)
	if dir.x > 0: key(KEY_D)
	if dir.y < 0: key(KEY_W)
	if dir.y > 0: key(KEY_S)


func _fight() -> void:
	var b := g.run.fight
	var boss: bool = b.s.tier == "boss"
	if boss: await snap("live_boss_"+str(g.run.s.act))
	for turn in 40:
		if not b.active() or failures: break
		turns += 1
		for n in 70:
			if not b.active(): break
			var i := Pilot.best_card(b)
			if i == -1: break
			var played: int = b.s.played
			key(KEY_1+i)
			key(KEY_1+i,false)
			check(b.s.played==played+1,"数字键成功出牌")
			if failures: break
			await frames(1)
		if not b.active() or failures: break
		key(KEY_ENTER)
		key(KEY_ENTER,false)
		for tick in 240:
			if b.s.phase != "live": break
			if tick%12==0: _set_move(Pilot.avoid(b))
			g._physics_process(1.0/60.0)
		_set_move(Vector2.ZERO)
		await frames(1)
	check(not b.active(),"战斗在限时内结束")
	if boss:
		boss_damage.append(b.s.best)
		if b.s.phase=="win" and not out.is_empty():
			await create_timer(0.41).timeout
			await snap("live_kill_"+str(g.run.s.act))
	if g.is_fighting():
		key(KEY_ENTER)
		key(KEY_ENTER,false)
	await frames()
