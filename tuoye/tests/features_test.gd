extends "res://tests/interface_test.gd"
## 使用原生点击覆盖新版岔路、停业和不同屏幕尺寸下的提示。战斗输赢另有完整实战测试。
const Journey := preload("res://core/journey.gd")
const Book := preload("res://core/catalog.gd")


func _run() -> void:
	g = Scene.instantiate()
	g.isolated = true
	root.add_child(g)
	current_scene = g
	g.set_physics_process(false)
	await frames(4)
	await press("pause")
	await press("credits")
	await snap("credits")
	await press("back")
	await press("back")
	await _routes()
	await _rumors()
	await _markets()
	await _cards()
	await _queued_cards()
	await _damage_preview()
	await _combat()
	await _dodge()
	print("FEATURES checks=%d failures=%d viewport=%s" % [checks,failures,root.get_visible_rect().size])
	g.shutdown(int(failures>0))


func _reach(world: int, id: String, n := 402) -> void:
	g.in_menu = false
	g.run.begin("fei",n)
	var s := g.run.s
	s.world = world
	s.act = world/2
	g.run._make_plan()
	check(preload("res://tests/paths.gd").reach(g.run,id,"gate" if id=="risk" else ""),"存在通往"+id+"的路线")
	g.changed()
	await frames()


func _travel_to(id: String) -> void:
	var i := g.run.choice_index(id)
	check(i>=0,"可达 "+id)
	await press("point/"+str(i))
	await press("travel")
	if g.travel.walking_to>=0: g.travel.advance(2)
	await frames()


func _routes() -> void:
	for i in 6:
		await _reach(i,"start",302+i)
		await snap("entry"+str(i))
		await _reach(i,"local",302+i)
		var options := g.run.choices()
		for k in options.size():
			await press("point/"+str(k))
			check(g.choice==k,"三路路标命中")
			await press("pin/"+str(k))
			check(g.choice==k,"直接点击路面落点命中")
		await press("point/"+str(g.run.choice_index("local")))
		await snap("roads"+str(i))
		await press("route")
		if i==2: await snap("route_new")
		var row: Array = g.run.s.plan[g.run.s.step]
		await press("station/%d/%d" % [g.run.s.step,row.find("local")])
		await press("select_route/"+str(g.run.choice_index("local")))
		check(g.modal()=="" and g.choice==g.run.choice_index("local"),"行程路标可选中并返回地图")
		await _travel_to("local")
		check(g.run.s.phase=="event" and g.mixer.world==i,"到达地图奇遇并切换音乐")
		await snap("deal"+str(i))
		await press("deal/"+str([1,1,0,1,0,0][i]))
		if i==1:
			check(g.run.s.phase=="trim","事件删牌入口")
			await press("edit/2")
			await press("apply")
		check(g.run.s.phase=="map" and g.run.s.route.back()=="local","奇遇结束")
		await _reach(i,"risk",470+i)
		await press("point/"+str(g.run.choice_index("gate")))
		await press("point/"+str(g.run.choice_index("risk")))
		await snap("risk"+str(i))
		check(g.run.choices()[g.choice].id=="risk","精英与巡夜队分别可选")


func _rumors() -> void:
	var seen := {}
	for n in range(4400,4464):
		g.run.begin("fei",n)
		for row in g.run.s.plan:
			for id in row:
				if not Journey.Tales.DATA.has(id) or seen.has(id): continue
				await _reach(0,id,n)
				g.run.s.relics = ["fire","ring"]
				await _travel_to(id)
				check(g.run.s.phase=="event" and g.run.s.choice.id==id,"读到独立传闻 "+id)
				await snap("tale_"+id)
				var index := 1 if id in ["well","lot","shell"] else 0
				await press("deal/"+str(index))
				check(g.run.s.phase=="map" and g.run.s.route.back()==id,"传闻退回地图 "+id)
				seen[id] = true
		if seen.size()==Journey.Tales.DATA.size(): break
	check(seen.size()==18,"十八种独立传闻")


func _click_now(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = pos
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)


func _queued_inputs() -> void:
	await _reach(0,"shop")
	await _travel_to("shop")
	var s := g.run.s
	s.gold = 120
	var original: Array = s.deck.duplicate()
	var shown: String = s.shop.cards[0]
	var pay: Vector2 = g.stop.areas["pay/0"].get_center()
	_click_now(g.stop.areas.refresh.get_center())
	var next: String = s.shop.cards[0]
	var cost: int = s.shop.costs[0]
	_click_now(pay)
	await frames()
	check(shown!=next and s.shop.cards[0]==next and s.gold==115 and s.deck==original,"货架重绘前不能从旧按钮买下未展示的新牌")
	await press("pay/0")
	check(s.deck==original+[next] and s.gold==115-cost,"新货架显示后只买一张、扣一次钱")
	s.deck.append_array(["guard","guard","guard","guard"])
	await press("deck")
	for i in 6: _click_now(Vector2(600,300),MOUSE_BUTTON_WHEEL_DOWN)
	await frames()
	check(g.page==1 and not g.overlay.areas.has("next"),"连续滚动不会超过牌组末页")
	await press("prev")
	check(g.page==0 and not g.overlay.areas.has("prev"),"从第二页点一次就能回到首页")
	await press("back")


func _markets() -> void:
	await _queued_inputs()
	await _reach(0,"shop")
	await _travel_to("shop")
	var s := g.run.s
	var first: Array = s.shop.cards.duplicate()
	s.gold = 120
	await press("refresh")
	check(s.gold==115 and first!=s.shop.cards,"付费刷新")
	await press("remove")
	await press("edit/1")
	await snap("delete")
	await press("apply")
	check(s.deck.size()==9 and s.gold==95 and not g.stop.areas.has("remove"),"付费删牌")
	var price: int = s.shop.costs[0]
	await press("pay/0")
	check(s.shop.cards[0]=="" and s.gold==95-price,"牌款仅扣一次")
	await press("raid")
	await snap("raid_prompt")
	await press("back")
	check(g.modal()=="" and s.merchant=="open","取消抢店仍可交易")
	await press("raid")
	await press("duel")
	check(s.merchant=="duel" and g.run.fight.target().id=="ajiu","确认抢店")
	await snap("ajiu")
	await press("pause")
	await press("home")
	await press("resume")
	s = g.run.s
	check(s.phase=="battle" and s.merchant=="duel" and s.shop.cards[0]=="","抢店进度保留")
	g.run.fight.s.phase = "win"
	g.finish_fight()
	await snap("spoils")
	check(s.deck.size()==12 and s.shop.relic in s.relics and s.gold==95-price,"胜利收取库存")
	await press("leave")
	check(s.phase=="map" and s.merchant=="won","本局停业")
	_setup("fei","map",4,3)
	g.run.s.merchant = "won"
	await _travel_to("camp")
	await snap("closed")
	check(not g.stop.areas.has("refresh") and not g.stop.areas.has("raid"),"营地偶遇不再卖货")
	await _reach(1,"shop")
	await _travel_to("shop")
	await press("raid")
	await press("duel")
	g.run.fight.s.phase = "lose"
	g.run.fight.s.hp = 0
	g.finish_fight()
	await snap("spared")
	await press("leave")
	check(g.run.s.hp==1 and g.run.s.merchant=="lost" and g.run.s.phase=="map","败北仍上路")
	await _reach(5,"shop")
	g.run.s.relics = ["fire","lotus","trap"]
	await _travel_to("shop")
	await press("raid")
	await press("duel")
	g.run.fight.s.phase = "win"
	g.finish_fight()
	await snap("loot_full")
	var item: String = g.run.s.shop.relic
	await press("equip/"+item)
	await press("swap/0")
	check(g.run.s.relics[0]==item and not g.run.pending_loot(),"满槽免费手动替换")


func _cards() -> void:
	_setup("fei","draft")
	var s := g.run.s
	s.offers = ["stitch","unwind","ribbon+"]
	await press("draft/1",true)
	await snap("rare_draft")
	await press("draft/2")
	check(s.deck.back()=="ribbon+","选中金阶强化牌")
	await press("deck")
	await snap("rarities")
	await press("back")
	await _reach(2,"forge")
	s = g.run.s
	s.deck.append_array(["ribbon","tangle","speed","needle+"])
	await _travel_to("forge")
	await press("edit/0")
	await snap("upgrade_power")
	check(g.stop.upgrade_changes("needle")==PackedStringArray(["3 伤害 × 3   →   4 伤害 × 3","共缠 3 根线   →   共缠 4 根线"]),"强化效果单独标注")
	check(g.stop.upgrade_changes("chime")==PackedStringArray(["费用降低    2 → 1","12 伤害，耗尽钟鸣   →   14 伤害，耗尽钟鸣","每点再加 2 伤害   →   每点再加 3 伤害"]),"震钟同时预告降费、基础伤害和钟鸣倍率")
	check(g.stop.upgrade_changes("guard")==PackedStringArray(["得 5 护甲   →   得 8 护甲"]),"护身强化只增加 3 点")
	await press("next")
	check(g.edit_at==-1 and not g.stop.areas.has("apply"),"翻页清除过期选择")
	check(not g.stop.areas.has("edit/13"),"已经强化的牌不能重复强化")
	await press("edit/10")
	await snap("upgrade_cost")
	check(g.stop.upgrade_changes("ribbon")==PackedStringArray(["费用降低    1 → 0"]),"强化降费单独标注")
	await press("apply")
	check(s.deck[10]=="ribbon+" and Book.read(s.deck[10]).cost==0,"降费预览和结算")
	_setup("qing","relic")
	g.run.s.offers=["gourd","trap"]
	await snap("artifacts")


func _queued_cards() -> void:
	_setup("fei","map",0)
	g.run.travel(0)
	g.changed()
	await frames()
	var b := g.run.fight
	var pos: Vector2 = g.arena.areas["card/0"].get_center()
	_click_now(pos)
	_click_now(pos)
	check(b.s.played==1 and b.s.energy==2 and b.target().hp==23,"重绘前连点只打出一张穿针")
	key(KEY_1)
	check(b.s.played==2 and b.s.energy==1 and b.target().hp==14,"键盘可以立即按新序号接牌")
	await frames()
	_click_now(g.arena.areas["card/0"].get_center())
	check(b.s.unwound and b.s.hand.back()=="needle","显示新手牌后正常点击拆线")
	await frames()
	pos = g.arena.areas["card/0"].get_center()
	b._next_round()
	b.s.hand = ["needle","guard","cut"]
	g.arena.consume()
	_click_now(pos)
	check(b.s.acted==0 and b.s.energy==3,"换轮重绘前不点击下一手")
	await frames()
	pos = g.arena.areas["card/0"].get_center()
	key(KEY_X)
	_click_now(pos)
	check(g.arena.breaking and not b.s.broke,"进入破招后不能用上一帧的普通手牌按钮弃牌")
	await frames()
	_click_now(pos)
	_click_now(pos)
	check(b.s.broke and b.s.acted==0 and b.s.energy==1 and b.s.hand==["guard","cut"],"破招后连点不误打护身")


func _damage_preview() -> void:
	_setup("fei","map",0)
	g.run.travel(0)
	var b := g.run.fight
	b.start(g.run.s,["caller","guard","ranger"],"normal",0,301)
	b.s.hand = ["needle","tangle+","guard","cut","needle"]
	b.target().hp = 4
	b.foe_at(1).armor = 5
	b.foe_at(2).armor = 14
	b.foe_at(2).lines = 7
	b.foe_at(2).rage = 3
	g.changed()
	await press("card/1",true)
	var p: Dictionary = g.arena.preview
	check(p.lost==11 and p.absorbed==17 and p.targets.size()==3 and p.targets[2].armor==2,
		"群攻悬停同时预告击杀、掉血和破甲")
	await snap("damage_preview")
	await press("card/0",true)
	check(g.arena.preview.dead and g.arena.preview.lost==4 and g.arena.preview.damage==6,"致命伤只扣剩余生命")
	key(KEY_TAB)
	await frames()
	check(g.arena.preview.targets.keys()==[1] and g.arena.preview.lost==4 and not g.arena.preview.dead,
		"手牌不动时 Tab 换目标会重算预览")
	await press("card/3",true)
	check(not g.arena.preview.reason.is_empty() and not g.arena.preview.has("targets"),"不可出的牌不会沿用上一次扣血")
	await press("foe/1",true)
	check(g.arena.preview_index<0 and g.arena.preview.is_empty(),"移开鼠标后清除血条预测")
	key(KEY_1)
	key(KEY_1,false)
	key(KEY_4)
	key(KEY_4,false)
	var numbers := g.arena.effects.filter(func(e): return e.type=="damage")
	check(numbers.size()==1 and numbers[0].lane==1 and numbers[0].value=={"lost":13,"hits":6},
		"同一敌人的连击合并显示实扣血量与命中次数")
	await snap("damage_combo")
	g.arena.advance(0.82)
	check(not g.arena.effects.any(func(e): return e.type=="damage"),"连击飘字按时退场")


func _combat() -> void:
	_setup("fei","map",0)
	g.run.travel(0)
	g.changed()
	var b := g.run.fight
	key(KEY_W)
	key(KEY_W,false)
	check(g.arena.toast.contains("右键") and b.s.elapsed==0,"战术暂停时提示如何开始走位")
	b.s.hand = ["focus","guard","needle","bobbin"]
	await press("card/0")
	await press("card/0")
	await press("mark/armor",true)
	check(g.arena.tooltip_id=="armor" and b.s.armor==5,"脚下护甲提示")
	await snap("marks")
	await press("mark/bonus",true)
	check(g.arena.tooltip_id=="bonus","增益提示")
	await snap("bonus")
	await press("mark/bonus")
	check(g.modal()=="status","点击图标展开状态")
	await press("back")
	b.s.pos = Vector2(800,614)
	b.s.bobbin = 2
	b.s.echo = 1
	b.s.bank = 1
	b.s.stun = 0.15
	await press("mark/stun",true)
	check(g.arena.tooltip_id=="stun" and g.arena.areas["mark/stun"].end.y<662,"边缘不遮手牌")
	await snap("marks_bottom")
	b.toggle()
	for i in 239:
		g.arena.move(1.0/60,Vector2.ZERO)
		if b.can_end_round(): break
	await frames()
	await press("end_round")
	check(b.s.round==2 and b.s.phase=="plan","点击提前结束不跳过敌方或多推进一轮")
	for n in 2:
		_setup(["qing","duo"][n],"map",0,n+2)
		g.run.travel(0)
		b = g.run.fight
		b.start(g.run.s,["lion","drum","crane"] if n==0 else ["ray","viper","drum"],"elite",1,301)
		g.changed()
		if n==0:
			await snap("buffs")
			b.toggle()
			for i in 240: g.arena.move(1.0/60,Vector2.ZERO)
			check(b.target().armor>0 and b.target().rage>0,"敌方攻防均显示")
			await snap("armored")
		else:
			b.toggle()
			var attack: Dictionary = b.s.foes[1].intent
			for i in ceili((attack.time-attack.lock)*60)+2: g.arena.move(1.0/60,Vector2.RIGHT)
			b.toggle()
			await snap("locked")
		var effect: String = ["lamps","chime"][n]
		await press("mark/"+effect,true)
		check(g.arena.tooltip_id==effect,"职业资源 "+effect)


func _dodge() -> void:
	_setup("fei","map")
	g.run.travel(0)
	g.changed()
	var b := g.run.fight
	for button in [KEY_5,KEY_1,KEY_1]: key(button)
	check(b.s.armor==5 and b.s.energy==0,"鹿背夜市，护身加两张穿针正好耗尽能量")
	await press("playtime")
	var feet: Vector2 = b.s.pos
	for i in 2:
		key(KEY_SPACE)
		key(KEY_SPACE,false)
		for frame in 22: g.arena.move(1.0/60,Vector2.ZERO)
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_X
	root.push_input(pad,true)
	check(b.s.energy==0 and b.s.pos==feet and b.s.dashes==0 and b.s.dash_left==0,"零能量行动后，两次空格与手柄均不能闪避")
	check(g.arena.toast.contains("1 能量") and not g.arena.areas.has("mark/fatigue"),"提示费用，没有休整")
	await snap("zero_energy")
	_setup("fei","map")
	g.run.travel(0)
	g.changed()
	b = g.run.fight
	key(KEY_1)
	key(KEY_E)
	key(KEY_SPACE)
	for frame in 22: g.arena.move(1.0/60,Vector2.ZERO)
	key(KEY_E)
	await press("mark/fatigue",true)
	check(g.arena.tooltip_id=="fatigue" and b.s.energy==1,"闪避后脚下可查看代价")
	await snap("dodge_cost")
	key(KEY_E)
	key(KEY_SPACE)
	check(b.s.dashes==1 and b.s.energy==1 and g.arena.toast.contains("已闪避"),"暂停和继续不刷新闪避")
	for frame in 218: g.arena.move(1.0/60,Vector2.ZERO)
	check(b.s.phase=="plan" and b.s.hand.size()==4 and b.s.energy==3,"下轮只发 4 张牌")
	await snap("dodge_rest")
	key(KEY_E)
	key(KEY_SPACE)
	check(b.s.dashes==0 and b.s.energy==3 and g.arena.toast.contains("休整"),"有能量的休整轮也无法闪避")
	for frame in 240: g.arena.move(1.0/60,Vector2.ZERO)
	await frames()
	check(b.s.hand.size()==5 and not g.arena.areas.has("mark/fatigue"),"休整后图标消失，正常发牌")
