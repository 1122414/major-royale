extends "res://tests/interface_test.gd"
## 教学使用和实战相同的键盘、鼠标与物理时钟。手动逐帧推进，确保锁定与命中可复现。
var demo


func _right() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = Vector2(785,341)
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)


func _tap(code: Key) -> void:
	key(code)
	key(code,false)


func _step(frames_count: int) -> void:
	for i in frames_count:
		g._physics_process(1.0/60)


func _slide(code: Key, frames_count := 150) -> void:
	key(code)
	_step(frames_count)
	key(code,false)


func _run() -> void:
	g = Scene.instantiate()
	g.isolated = true
	root.add_child(g)
	current_scene = g
	g.set_physics_process(false)
	demo = g.lesson
	await frames(4)
	await press("lesson")
	check(g.modal()=="lesson" and g.interactive()==demo and demo.b!=g.run.fight,"独立练习场")
	await snap("lesson_intro")
	var first: Vector2 = demo.state.pos
	_slide(KEY_D,12)
	check(demo.state.phase=="plan" and demo.state.pos==first,"暂停时不能移动")
	_right()
	_slide(KEY_D,19)
	check(demo.state.phase=="live" and demo.state.pos.x>first.x,"右键开始与向右走")
	_tap(KEY_E)
	var middle: Vector2 = demo.state.pos
	_slide(KEY_S,16)
	check(demo.state.pos==middle,"E 暂停不继续移动")
	_tap(KEY_ENTER)
	_slide(KEY_D,40)
	check(demo.outcome=="pass","进入练习圈")
	await snap("lesson_goal")
	await press("next_lesson")
	_tap(KEY_E)
	_step(190)
	check(demo.held_lock and demo.state.phase=="plan" and demo.outcome=="","虚线转实线时自动暂停")
	await snap("lesson_lock")
	_tap(KEY_E)
	_step(100)
	check(demo.outcome=="retry" and demo.state.hp<demo.j.s.hp,"原地等待实际被击中")
	await snap("lesson_fail")
	await press("again_lesson")
	check(demo.state.hp==demo.j.s.hp,"重试恢复练习生命")
	_tap(KEY_E)
	_step(145)
	_tap(KEY_E)
	_slide(KEY_W)
	check(demo.outcome=="pass" and demo.state.avoided==1,"W 走出已锁定的红圈")
	await press("next_lesson")
	_tap(KEY_E)
	_slide(KEY_D,87)
	await snap("lesson_gold")
	_slide(KEY_D,103)
	check(demo.held_lock,"预判锁定可读")
	_tap(KEY_E)
	_slide(KEY_D)
	check(demo.outcome=="retry","预判能击中一路直行")
	_tap(KEY_E)
	_tap(KEY_E)
	_slide(KEY_D,190)
	_tap(KEY_E)
	_slide(KEY_W)
	check(demo.outcome=="pass","实线变向成功")
	_tap(KEY_E)
	_tap(KEY_E)
	_step(180)
	_tap(KEY_E)
	key(KEY_W)
	_tap(KEY_SPACE)
	_step(7)
	await snap("lesson_dash")
	_step(110)
	key(KEY_W,false)
	check(demo.state.dashes==1 and demo.outcome=="pass","空格触发真实闪避")
	_tap(KEY_E)
	_tap(KEY_E)
	_step(154)
	await snap("lesson_hook")
	_step(50)
	_tap(KEY_SPACE)
	_step(12)
	check(demo.outcome=="retry" and demo.state.stun>0,"紫色锁链实际打断闪避")
	_tap(KEY_E)
	_tap(KEY_E)
	_step(145)
	_slide(KEY_W)
	check(demo.outcome=="pass","走开躲过紫链")
	await snap("lesson_pass")
	await press("next_lesson")
	check(g.modal()=="" and g.in_menu and g.run.s.is_empty() and g.profile.history.is_empty() and g.profile.data.run.is_empty(),"完成教学不产生存档、战绩或消耗")
	await press("help")
	await press("lesson")
	await press("lesson/1")
	await press("speed")
	_right()
	_step(109)
	check(demo.normal_speed and not demo.held_lock and demo.outcome=="retry","实战速度不停顿")
	_tap(KEY_ESCAPE)
	check(g.modal()=="help","嵌套返回帮助")
	await press("back")
	for i in 3:
		await press("lead/"+str(i))
		await press("new")
		if g.modal()=="confirm": await press("yes")
		await press("travel")
		await frames(4)
		var title_width := g.arena.bold.get_string_size("第 99 轮  ·  战术暂停",HORIZONTAL_ALIGNMENT_LEFT,-1,31).x
		var training: Rect2 = g.arena.areas["lesson"]
		check(training.end.x+6<800-title_width/2 and training.end.y<=66,"走位教学与双位数回合标题和计时条相隔")
		_right()
		_step(6)
		await press("lesson")
		var prior: Dictionary = g.run.s.duplicate(true)
		var battle: Dictionary = g.run.fight.s.duplicate(true)
		check(demo.state.hero==prior.hero and battle.phase=="plan","实战打开会暂停，练习沿用旅人")
		_right()
		_slide(KEY_D,98)
		check(demo.outcome=="pass" and g.run.s==prior and g.run.fight.s==battle,"练习不改变实战和计时")
		_tap(KEY_ESCAPE)
		check(g.is_fighting() and g.modal()=="" and g.held.is_empty() and g.run.fight.s==battle,"退出不泄漏按键")
		await press("pause")
		await press("home")
	print("LESSON checks=%d failures=%d viewport=%s" % [checks,failures,root.get_visible_rect().size])
	g.shutdown(int(failures>0))
