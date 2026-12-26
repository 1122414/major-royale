extends "res://tests/features_test.gd"
## 用真实按钮和按键确认求援，正式存档与演练场分开。

func _run() -> void:
	g = Scene.instantiate()
	g.isolated = true
	root.add_child(g)
	current_scene = g
	g.set_physics_process(false)
	await frames(4)
	await _meeting()
	await _battle_menu()
	await _last_hit()
	print("AID_UI checks=%d failures=%d viewport=%s" % [checks,failures,root.get_visible_rect().size])
	g.shutdown(int(failures>0))


func _meeting() -> void:
	await _reach(0,"shrine")
	await _travel_to("shrine")
	var first: String = g.run.s.choice.guest
	await snap("guest_choice")
	await press("learn")
	check(g.run.s.friends==[first] and g.run.s.aid=={"random":1},"技艺只给被动")
	_setup("qing","map",4,3)
	g.run.travel(0)
	g.changed()
	check(g.run.s.choice.guest=="duo","鲸腹灯都遇到老铎")
	await snap("promise_choice")
	check(not g.stop.areas.learn.intersects(g.stop.areas.promise),"被动与承诺按钮互不遮挡")
	check(g.stop.aid_cost(Book.HEROES.duo.aid)=="0–2 能量" and g.stop.aid_cost(Book.HEROES.qing.aid)=="0–1 能量","相逢预告依据旅人的实际牌费")
	var promise: Vector2 = g.stop.areas.promise.get_center()
	var learn: Vector2 = g.stop.areas.learn.get_center()
	_click_now(promise)
	_click_now(learn)
	await frames()
	check(g.run.s.phase=="map" and g.run.s.friends.is_empty() and g.run.s.aid.duo==2,"同帧重复点击只收一次承诺")
	await press("deck")
	await snap("promise_inventory")
	await press("back")
	var snapshot := g.run.s.duplicate(true)
	check(not snapshot.last.is_empty(),"领取时显示承诺回执")
	await press("pause")
	await press("home")
	await press("resume")
	check(g.run.s.aid.duo==2,"承诺跨菜单存取")
	check(g.run.s.last.is_empty() and g.run.s.deck==snapshot.deck and g.run.s.gold==snapshot.gold and g.run.s.aid==snapshot.aid,
		"续档不重播地图提示，保留牌组、金币和求援次数")
	await press("travel")
	if g.travel.walking_to>=0: g.travel.advance(2)
	await frames()
	var b := g.run.fight
	check(b.s.aid.duo==2 and b.s.aid.random==1 and b.s.friends.is_empty(),"两种来源分开")
	key(KEY_E)
	var before := b.s.duplicate(true)
	await press("aid")
	g._physics_process(0.1)
	check(g.modal()=="aid" and b.s==before,"行动中打开求援时冻结敌人和费用")
	await snap("aid_options")
	_click_now(Vector2(700,370),MOUSE_BUTTON_RIGHT)
	check(g.panels.is_empty() and b.s==before,"右键取消回到行动")
	key(KEY_Q)
	await frames()
	key(KEY_ESCAPE)
	check(g.panels.is_empty() and b.s==before,"Esc 取消不消耗")
	key(KEY_Q)
	await frames()
	var call_pos: Vector2 = g.overlay.areas["call/duo"].get_center()
	_click_now(call_pos)
	_click_now(call_pos)
	await frames()
	var result: Dictionary = b.s.aid_result
	check(result.hero=="duo" and b.s.phase=="plan" and b.s.played==0 and b.s.aid.duo==1 and b.s.aid.random==1,
		"确认承诺后老铎入场一次，停在出牌阶段")
	check(b.s.energy==before.energy-result.cost and g.arena.aid_time>0,"扣费和提示同步")
	check(result.card=="anvil" and g.arena.aid_effects(result)=="6 伤害  ·  钟鸣 +3","提示包括砧火附带的钟鸣")
	await snap("aid_arrival")
	for id in g.arena.areas:
		if id.begins_with("mark/") or id.begins_with("card/"):
			check(not g.arena.aid_box().intersects(g.arena.areas[id]),"出手提示不遮状态或手牌 "+id)
	await press("status")
	await snap("aid_receipt")
	await press("back")
	key(KEY_Q)
	check(g.panels.is_empty() and g.arena.toast.contains("本场") and not g.arena.areas.has("aid"),"本场不重复求援")
	await press("card/0")
	check(b.s.played==1 and b.s.aid_result==result and b.s.aid.duo==1,"求援后照常出牌，不改写收据")
	await press("pause")
	await press("home")
	await press("resume")
	b = g.run.fight
	key(KEY_Q)
	await frames()
	key(KEY_2)
	check(b.s.aid_result==result and b.s.aid.duo==1,"本场重开同条件同牌，只花一次")
	b.s.phase = "win"
	g.finish_fight()
	check(g.run.s.aid.duo==1 and g.profile.data.run.aid.duo==1,"战后存盘扣除承诺")
	# 拾途者仍可退回选择另一件物品。
	_setup("fei","map")
	var s := g.run.s
	s.phase = "wanderer"
	s.offers = [{"id":"shrine","title":"蝶灯亭"},{"id":"camp","title":"篝火营地"}]
	var guest := g.run.souvenir_guest(0)
	g.changed()
	await snap("wanderer")
	await press("souvenir/0")
	await snap("reunion")
	check(not g.overlay.areas.back.intersects(g.overlay.areas.promise),"重逢可以独立返回拾途者")
	await press("back")
	check(s.phase=="wanderer" and s.friends.is_empty() and s.aid.size()==1,"拾途者未选不收礼")
	await press("souvenir/0")
	await press("promise")
	check(s.phase=="passage" and s.friends.is_empty() and s.aid[guest]==2,"补遇同行者也能选承诺")


func _battle_menu() -> void:
	_setup("fei","map")
	g.run.travel(0)
	g.changed()
	var b := g.run.fight
	await snap("aid_ready")
	await press("help")
	await snap("aid_help")
	await press("back")
	var origin: Vector2 = b.s.pos
	b.s.pos = b.Foes.floor_point(Vector2(300,551))
	b.s.bonus = 2
	b.s.bank = 1
	b.s.echo = 1
	await snap("aid_corner")
	check(not g.arena.areas["mark/armor"].intersects(g.arena.areas.aid.grow(8)),"左下角密集状态避开求援")
	b.s.pos = origin
	b.s.bonus = 0
	b.s.bank = 0
	b.s.echo = 0
	key(KEY_1)
	key(KEY_1)
	key(KEY_Q)
	await snap("aid_last_energy")
	check(g.overlay.aid_cost(b.aid_pool("duo"))=="0–1 能量","战斗中只预告当前能付的牌费")
	check(g.overlay.areas.has("call/random") and g.overlay.areas.size()==2,"只有随机来源和取消按钮")
	key(KEY_Q)
	key(KEY_3)
	key(KEY_Q)
	check(b.s.energy==0 and g.panels.is_empty() and b.s.aid.random==1 and g.arena.toast.contains("1 能量"),"零能量按键不结算")
	await snap("aid_empty")
	b._next_round()
	g.arena.consume()
	key(KEY_X)
	key(KEY_Q)
	check(g.arena.breaking and g.panels.is_empty(),"破招选牌和求援互斥")
	key(KEY_ESCAPE)
	b.s.broke = true
	b.s.hp = 6
	g.arena.advance(1.5)
	await snap("aid_shock")
	check(not b.shock_source().is_empty() and g.arena.areas.has("aid"),"破招用尽，震场预警仍可求援")
	await press("lesson")
	key(KEY_Q)
	check(g.modal()=="lesson" and b.s.aid.random==1,"教学中不能消费实战援助")
	key(KEY_ESCAPE)
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	root.push_input(pad,true)
	await frames()
	g.key_press(KEY_RIGHT,false,true)
	check(g.focus=="call/random","手柄左肩键打开，方向键选中求援")
	g.key_press(KEY_ENTER,false,true)
	check(b.s.aid.random==0 and b.s.aid_result.hero!="fei" and b.s.aid_result.source=="random","手柄确认随机求援")
	b._next_round()
	g.arena.consume()
	await frames()
	check(not g.arena.areas.has("aid"),"换轮不刷新")
	_setup("duo","map",6)
	g.run.s.aid = {"random":1,"fei":2,"qing":1}
	g.run.travel(0)
	g.changed()
	await press("aid")
	await snap("aid_all")
	check(g.overlay.areas.size()==4,"两份承诺和随机求援可以单独选择")
	for id in ["call/random","call/fei","call/qing"]:
		check(not g.overlay.areas.back.intersects(g.overlay.areas[id]),"取消按钮不遮挡求援 "+id)
	key(KEY_3)
	check(g.run.fight.s.aid_result.hero=="qing" and g.run.fight.s.aid=={"random":1,"fei":2,"qing":0},"数字键对应显示顺序")
	await snap("aid_qing")


func _last_hit() -> void:
	_setup("duo","map",6)
	g.run.s.aid = {"random":0,"qing":1}
	g.run.travel(0)
	g.changed()
	var b := g.run.fight
	await press("aid")
	await press("call/qing")
	check(b.active() and g.arena.aid_time>0,"求援后敌人仍活着")
	b.target().hp = 1
	b.s.hand = ["slam"]
	await press("card/0")
	check(b.s.phase=="win" and not b.s.aid_result.finished and g.arena.cut_in and g.arena.aid_time==0,"援助后自己补刀，终幕归玩家")
	g.arena.advance(0.45)
	await snap("aid_followup")
	await _guest_kill(true)
	await _guest_kill(false)


func _guest_kill(motion: bool) -> void:
	g.profile.data.motion = motion
	_setup("duo","map",6)
	g.run.s.seed = 302
	g.run.s.aid = {"random":0,"fei":1}
	g.run.travel(0)
	g.changed()
	var b := g.run.fight
	b.target().hp = 1
	await press("aid")
	await press("call/fei")
	if b.s.phase=="win":
		check(b.s.aid_result.finished and g.arena.cut_in and g.arena.ending_max>=1.5 and g.arena.aid_time>0,"旅人击杀时出现本人终幕")
		check(b.s.aid_result.overkill==b.s.aid_result.damage-1 and g.arena.aid_effects(b.s.aid_result).contains("扣血 1  ·  溢出"),
			"旅人收尾区分剩余一点生命和溢出伤害")
		g.arena.advance(0.46)
		await snap("aid_final" if motion else "aid_still")
	else:
		check(false,"核对固定种子的绯收尾 "+str(b.s.aid_result))
