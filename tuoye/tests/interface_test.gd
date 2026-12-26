extends SceneTree
## 在原生窗口中以游戏实际使用的命中区驱动，不写入玩家存档。
const Main := preload("res://main.gd")
const Scene := preload("res://main.tscn")
var g: Main
var failures := 0
var checks := 0
var out := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): out = arg.trim_prefix("--capture=")
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(out)
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)


func frames(n := 2) -> void:
	for i in n: await process_frame


func snap(label: String) -> void:
	if OS.is_stdout_verbose(): print("CAPTURE ",label)
	g.arrive = 0
	await frames()
	for rect in g.interactive().areas.values():
		check(Rect2(0,0,1600.1,900.1).encloses(rect), label+" 按钮越界 "+str(rect))
	if not out.is_empty():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.save_png(out.path_join(label+".png")) == OK,"截图 "+label)


func press(key: String, hover_only := false) -> void:
	await frames()
	var areas: Dictionary = g.interactive().areas
	if not areas.has(key):
		check(false,"找不到 " + key + " / " + str(areas.keys()))
		return
	var pos: Vector2 = areas[key].get_center()
	var event := InputEventMouseMotion.new()
	event.position = pos
	root.push_input(event,true)
	check(g.hover == key,"命中 "+key+" 实际 "+g.hover)
	if not hover_only:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = pos
		click.pressed = true
		root.push_input(click,true)
		click.pressed = false
		root.push_input(click,true)
	await frames()


func key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event,true)


func _shock_ui() -> void:
	_setup("fei","map",6,0)
	g.run.travel(0)
	g.changed()
	var b := g.run.fight
	b._next_round()
	g.arena.consume()
	b.s.hand = ["guard","needle+","unwind","cut","guard"]
	await snap("shock")
	check(not b.shock_source().is_empty() and g.arena.areas.has("break"),"震场和破招按钮同时出现")
	await press("card/0")
	check(b.s.armor==5 and b.s.energy==2,"先叠甲再决定是否破招")
	await snap("shock_guard")
	var before := b.s.duplicate(true)
	await press("break")
	check(g.arena.breaking and before==b.s,"破招选择时不扣费")
	key(KEY_2)
	check(b.s==before and g.arena.breaking and g.arena.toast.contains("攻击牌"),"技能牌不能用于破招")
	key(KEY_ESCAPE)
	check(not g.arena.breaking and g.panels.is_empty() and before==b.s,"Esc 无损撤销")
	key(KEY_E)
	key(KEY_X)
	check(b.s.phase=="plan" and g.arena.breaking,"实时按 X 会先暂停")
	await press("card/0",true)
	await snap("break_choice")
	check(g.arena.preview.reason=="" and b.s.energy==2,"悬停攻击牌显示可以弃牌")
	await press("card/0")
	check(not g.arena.breaking and b.s.played==1 and b.s.energy==0 and b.s.total==0 and b.s.discard.back()=="needle+","鼠标破招，弃牌不出牌")
	check(b.shock_source().is_empty() and b.s.stopped==1 and not g.arena.areas.has("break"),"打断后隐藏破招按钮")
	await snap("broken")
	key(KEY_E)
	key(KEY_SPACE)
	check(b.s.dashes==0 and g.arena.toast.contains("1 能量"),"没有能量时闪避说明原因")


func _run() -> void:
	g = Scene.instantiate()
	g.isolated = true
	root.add_child(g)
	current_scene = g
	await frames(4)
	await snap("title")
	await press("lead/1")
	await snap("qing")
	await press("lead/2")
	await snap("duo")
	await press("lead/0")
	await press("starter")
	await snap("starter")
	await press("back")
	await press("new")
	await snap("landing")
	await press("travel")
	await frames(4)
	check(g.run.s.phase == "battle","正常开战")
	await snap("battle")
	await press("status")
	await snap("status")
	key(KEY_ESCAPE)
	g.key_press(KEY_RIGHT,false,true)
	await frames()
	g.key_press(KEY_RIGHT,false,true)
	check(g.focus=="card/1","手柄顺序选择手牌")
	await press("foe/1")
	check(g.run.fight.s.target == 1,"鼠标选择副目标")
	key(KEY_TAB)
	check(g.run.fight.s.target == 0,"Tab 切回首要目标")
	await press("card/0",true)
	await snap("aim")
	await press("card/0")
	check(g.hover.is_empty() and g.arena.preview_index == -1,"出牌后不沿用旧位置的预览")
	key(KEY_1)
	check(g.run.fight.target().hp == 14 and g.run.fight.s.energy == 1,"两张穿针打掉十八血")
	await snap("combo")
	await press("playtime")
	await create_timer(0.35).timeout
	key(KEY_ENTER)
	check(g.run.fight.s.phase == "plan" and g.run.fight.s.stopped == 0 and g.run.fight.target().hp == 10,"普攻仅补四点，鸦使仍会召唤")
	await press("help")
	await snap("help")
	key(KEY_ESCAPE)
	await press("deck")
	await snap("deck")
	key(KEY_ESCAPE)
	await press("pause")
	await snap("settings")
	await press("toggle/motion")
	check(not g.profile.data.motion,"减少动态")
	await press("toggle/motion")
	await press("back")
	check(g.run.fight.s.energy==1,"留最后一点给闪避")
	key(KEY_ENTER)
	key(KEY_W)
	await create_timer(0.14).timeout
	key(KEY_SPACE)
	await frames()
	check(g.run.fight.s.dashes == 1 and g.run.fight.s.energy==0 and g.run.fight.s.pos.y < 489, "实体移动和付费闪避")
	key(KEY_W,false)
	key(KEY_ENTER)
	await snap("dodge")
	key(KEY_A)
	key(KEY_ENTER)
	await create_timer(0.47).timeout
	key(KEY_A,false)
	key(KEY_ENTER)
	check(g.arena.look<0,"向左走位时人物朝向同步")
	await snap("left")
	await press("pause")
	await press("home")
	await snap("resume")
	await press("new")
	await snap("confirm")
	await press("back")
	await press("resume")
	check(g.run.s.phase=="battle" and g.run.fight.s.played==0 and g.run.fight.s.hand.size()==5,"继续本场从同样的起手重打")
	# 在测试用的不同节点上检查具有真实交易逻辑的面板和预览。
	_setup("fei","draft")
	await snap("draft")
	var gold_before: int = g.run.s.gold
	await press("skip")
	check(g.run.s.gold==gold_before+5 and g.run.s.last.contains("5 金"),"跳过选牌保留金币回执")
	await snap("fork")
	await press("route")
	await snap("itinerary")
	key(KEY_ESCAPE)
	await press("choose/1")
	await snap("market_route")
	await press("travel")
	g.travel.advance(2)
	await snap("shop")
	await press("equip/shuttle")
	check(g.run.s.relics == ["shuttle"],"买到装备")
	await press("gear/0")
	await snap("gear")
	key(KEY_ESCAPE)
	await press("leave")
	check(g.run.s.last.is_empty(),"离开市集不重放购买反馈")
	await press("route")
	await snap("itinerary_shop")
	key(KEY_ESCAPE)
	await press("travel")
	g.travel.advance(2)
	await press("edit/0")
	await snap("upgrade")
	await press("apply")
	check(g.run.s.deck[0] == "needle+","强化应用")
	_setup("fei","map",2)
	await snap("bridge")
	await press("travel")
	g.travel.advance(0.4)
	await snap("on_bridge")
	g.travel.advance(2.0)
	check(g.run.s.phase=="copy","过桥到戏台")
	var deck_before: Array = g.run.s.deck.duplicate()
	await press("skip_edit")
	await snap("skip_copy")
	await press("back")
	check(g.run.s.phase=="copy","取消跳过后仍可复制")
	await press("skip_edit")
	await press("yes")
	check(g.run.s.phase=="map" and g.run.s.last.is_empty() and g.run.s.deck==deck_before,"确认跳过复制时牌组不变，不添加旁白")
	for i in 6:
		_setup(["fei","qing","duo"][i%3],"map",1,i)
		await snap("fork"+str(i))
		await press("point/1")
		check(g.choice==1,"直接点击地图选择市集")
		await press("point/0")
		check(g.choice==0,"直接点击地图选择守卫")
	_setup("qing","map",4,3)
	await snap("whale")
	g.run.travel(0)
	g.changed()
	await snap("aid")
	_setup("duo","map",4,2)
	g.run.travel(1)
	g.changed()
	await snap("rest")
	await press("leave")
	check(g.run.s.hp==g.run.s.max_hp and g.run.s.last.is_empty(),"满血离开营地不显示零回复")
	_setup("duo","map",4,2)
	g.run.s.hp -= 9
	g.run.travel(1)
	g.changed()
	await snap("camp_heal")
	await press("leave")
	check(g.run.s.hp==g.run.s.max_hp and g.run.s.last.contains("9 生命"),"营地显示实际回复量")
	_setup("fei","map",6,0)
	await snap("boss_gate")
	await press("reserve")
	await press("edit/3")
	await snap("pick_first")
	await press("back")
	check(g.run.s.gold==42 and g.run.s.reserved=="","返回不扣费")
	await press("reserve")
	await press("edit/3")
	await press("apply")
	check(g.run.s.gold==17 and g.run.s.reserved=="unwind","确认后只收一次费用")
	await press("travel")
	g.travel.advance(2.0)
	check(g.run.s.phase=="battle" and "unwind" in g.run.fight.s.hand,"指定牌在首领战起手")
	for i in 6:
		var hero: String = ["fei","qing","duo"][i%3]
		_setup(hero,"map",6,i)
		g.run.travel(0)
		g.changed()
		await snap("boss"+str(i))
	_setup("duo","map",5,5)
	g.run.travel(1)
	g.changed()
	await snap("elite")
	var b := g.run.fight
	b.s.pos = Vector2(1094,345)
	b.s.foes.append(g.arena.Foes.make("chick",3,2,"elite"))
	b.s.hand = ["slam","slam","anvil","quake","forge","toll","temper","parry","chime"]
	b.s.friends = ["fei","qing"]
	g.run.s.friends = b.s.friends
	b.s.bonus = 3
	b.s.parry = 1
	await snap("crowd")
	await press("card/8",true)
	await snap("nine")
	await press("status")
	await snap("aid_status")
	key(KEY_ESCAPE)
	await _shock_ui()
	_setup("fei","map",6,0)
	g.run.travel(0)
	g.changed()
	b = g.run.fight
	b.s.relics = ["shuttle"]
	g.run.s.relics = b.s.relics
	b.s.hand = ["needle+","unwind+","cut+","guard","guard"]
	b.target().lines = 3
	for code in ["needle+","unwind+","needle+"]:
		var i: int = b.s.hand.find(code)
		check(i>=0,"连招回手 "+code)
		if i>=0: key(KEY_1+i)
		await frames()
	await snap("unwound")
	key(KEY_R)
	await create_timer(0.24).timeout
	key(KEY_R,false)
	check(b.s.played==3 and b.s.round_hit==24 and b.s.unwound and not b.s.hand.has("unwind+"),"按住 R 不会代打或回手技能牌")
	key(KEY_1+b.s.hand.find("cut+"))
	check(b.s.phase=="win" and b.s.round_hit==156,"提前留线和强化收线仍可爆发斩首")
	await create_timer(0.4).timeout
	await snap("finisher")
	key(KEY_ENTER)
	await frames()
	check(g.run.s.phase == "draft","跳过演出后只结算一次")
	_setup("qing","relic")
	await snap("relic")
	g.run.s.relics = ["ring","fire","scarab"]
	await press("equip/mirror")
	await snap("replace")
	await press("swap/1")
	await snap("passage")
	_setup("fei","map",0,0)
	g.run.s.phase = "clear"
	g.changed()
	await snap("ending")
	print("INTERFACE checks=%d failures=%d viewport=%s" % [checks,failures,root.get_visible_rect().size])
	g.shutdown(int(failures > 0))


func _setup(hero: String, phase: String, step := 0, world := 0) -> void:
	g.in_menu = false
	g.run.begin(hero,301)
	var s := g.run.s
	s.world = world
	s.plan = g.run.CLASSIC.duplicate(true) # 旧档固定路线的回归夹具。新种子路网另测。
	s.act = world/2
	s.step = step
	s.route = ["start","nest","forge","cross","shrine","gate"].slice(0,step)
	if phase == "draft":
		g.run.travel(0)
		g.run.fight.s.phase = "win"
		g.run.resolve()
	elif phase == "relic":
		s.step = 6
		s.choice = {"tier":"boss","title":"鹿角巨钟","id":"boss"}
		s.route = ["start","nest","forge","cross","shrine","gate"]
		s.phase = "relic"
		s.offers = ["mirror","sun"]
		s.found = true
	g.changed()
