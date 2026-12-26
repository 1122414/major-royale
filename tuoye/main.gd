extends Control
## 驮夜行。战斗按固定步长执行，栈道和演出只改变表现。
const Journey := preload("res://core/journey.gd")
const Profile := preload("res://core/profile.gd")
const Ink := preload("res://ui/ink.gd")
const Sound := preload("res://ui/sound.gd")
const Travel := preload("res://ui/travel.gd")
const Arena := preload("res://ui/arena.gd")
const Stop := preload("res://ui/stop.gd")
const Lesson := preload("res://ui/lesson.gd")
const Overlay := preload("res://ui/overlay.gd")

var run := Journey.new()
var profile := Profile.new()
var travel := Travel.new()
var arena := Arena.new()
var stop := Stop.new()
var overlay := Overlay.new()
var lesson := Lesson.new()
var mixer := Sound.new()
var textures: Dictionary = {}
var in_menu := true
var lead := 0
var first := 0
var alt := false
var choice := 0
var selected_level := 0
var viewed: Dictionary = {}
var autosave := 0.0
var foreground := true
var page := 0
var edit_at := -1
var clock := 0.0
var arrive := 0.0
var message := ""
var message_left := 0.0
var hover := ""
var focus := ""
var pending := ""
var panels: Array[String] = []
var isolated := false
var held: Dictionary = {}
var pointer := Vector2(-1,-1)
var saved_phase := ""
var closing := false


func _ready() -> void:
	isolated = isolated or "--test" in OS.get_cmdline_user_args() or "--tuoye-smoke" in OS.get_cmdline_user_args()
	if isolated: profile.path = ""
	else: profile.read()
	add_child(mixer)
	lesson.visible = false
	for layer in [travel,stop,arena,overlay,lesson]:
		add_child(layer)
		layer.attach(self)
	get_tree().auto_accept_quit = false
	changed()
	if "--tuoye-smoke" in OS.get_cmdline_user_args():
		call_deferred("_smoke")


func _smoke() -> void:
	await get_tree().process_frame
	_new_game(565)
	travel.walk(0)
	travel.advance(2.0)
	await get_tree().process_frame
	if run.s.phase != "battle" or not arena.areas.has("card/0"):
		shutdown(1)
		return
	print("TUOYE_SMOKE_OK ", run.s.hero," ",run.fight.s.hand.size())
	shutdown()


func _notification(what: int) -> void:
	if not is_node_ready(): return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		foreground = false
		held.clear()
		if lesson.visible and lesson.state.phase=="live": lesson.handle("playtime")
		if not isolated and is_fighting() and not run.fight.active(): finish_fight()
		elif not isolated and not in_menu: _store()
		if not isolated and is_fighting() and run.fight.s.phase == "live":
			run.fight.toggle()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		foreground = true
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()


func shutdown(code := 0) -> void:
	if closing: return
	closing = true
	if not isolated and is_fighting() and not run.fight.active(): finish_fight()
	elif not isolated: _store()
	set_process_input(false)
	set_physics_process(false)
	set_process(false)
	await mixer.silence()
	get_tree().quit(code)


func is_fighting() -> bool:
	return not in_menu and run.s.get("phase") == "battle"


func modal() -> String:
	return panels.back() if not panels.is_empty() else ""


func interactive() -> Ink:
	if lesson.visible: return lesson
	if not panels.is_empty(): return overlay
	if in_menu or run.s.phase in ["map","passage"]: return travel
	if is_fighting(): return arena
	return stop


func _process(dt: float) -> void:
	if profile.data.motion: clock += dt
	arrive = maxf(0,arrive-dt*4.5)
	message_left = maxf(0,message_left-dt)
	if not in_menu and panels.is_empty() and run.s.phase not in ["clear","lost"]:
		if foreground or isolated:
			run.s.time += minf(dt,0.25)
			autosave += dt
			if autosave>=20 and not isolated: _store()
		if travel.walking_to >= 0: travel.advance(dt)
		elif is_fighting():
			arena.advance(dt)
	if lesson.visible:
		lesson.advance(dt)
		lesson.queue_redraw()
		return
	if travel.visible: travel.queue_redraw()
	if stop.visible: stop.queue_redraw()
	if arena.visible: arena.queue_redraw()
	overlay.queue_redraw()


func _physics_process(dt: float) -> void:
	if lesson.visible:
		lesson.update_drill(dt,movement())
		return
	if not panels.is_empty() or not is_fighting() or not run.fight.active(): return
	arena.move(dt * (0.75 if profile.data.slow else 1.0),movement())


func movement() -> Vector2:
	var axis := Vector2(int(held.has(KEY_D) or held.has(KEY_RIGHT))-int(held.has(KEY_A) or held.has(KEY_LEFT)),
		int(held.has(KEY_S) or held.has(KEY_DOWN))-int(held.has(KEY_W) or held.has(KEY_UP)))
	if axis.is_zero_approx() and Input.get_connected_joypads().size() > 0:
		var pad := Input.get_connected_joypads()[0]
		var analog := Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		if analog.length()>0.28: return analog.normalized()
	return axis.normalized()


func _store() -> void:
	autosave = 0.0
	if not profile.store(null if in_menu else run): notify("存档写入失败，请检查可用空间。")


func _clear_focus() -> void:
	focus = ""
	hover = ""
	edit_at = -1
	page = 0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func changed() -> void:
	panels.clear()
	lesson.visible = false
	choice = 0
	_clear_focus()
	message_left = 0.0
	travel.walking_to = -1
	travel.visible = in_menu or run.s.phase in ["map","passage"]
	arena.visible = is_fighting()
	stop.visible = not travel.visible and not arena.visible
	if arena.visible:
		arena.begin()
	# 货架和地图会在同一页面换内容，重绘前不能继续响应旧按钮。
	interactive().areas.clear()
	var next: String = "menu" if in_menu else run.s.phase
	if saved_phase != next:
		arrive = 1.0 if profile.data.motion else 0.0
		saved_phase = next
	mixer.mix(profile.data,arena.visible,first if in_menu else run.s.world)
	if not in_menu:
		if run.s.act<2 and run.s.phase in ["map","battle","passage"] and run.s.step>=run.total_steps()-1:
			var next_world: int = (run.s.act+1)*2
			mixer.prepare(next_world)
			mixer.prepare(next_world+1)
		_store()


func finish_fight() -> void:
	if run.resolve(): changed()


func sound(key: String) -> void:
	mixer.cue(key)


func notify(text: String) -> void:
	message = text
	message_left = 1.6


func push(mode: String) -> void:
	if arena.breaking: arena.toggle_break()
	if mode=="lesson":
		if is_fighting() and run.fight.s.phase=="live":
			run.fight.toggle()
			arena.walking = false
		lesson.open(Ink.LEADS[lead] if in_menu else run.s.hero,first if in_menu else run.s.world)
		lesson.visible = true
	if mode=="route": overlay.inspected = ""
	if mode=="history": overlay.open_book()
	if mode=="ascent": selected_level = profile.data.level if in_menu else run.s.level
	panels.append(mode)
	overlay.areas.clear()
	_clear_focus()


func back() -> void:
	if lesson.visible:
		lesson.visible = false
		held.clear()
	if not panels.is_empty(): panels.pop_back()
	overlay.areas.clear()
	_clear_focus()


func _new_game(n: int = -1) -> void:
	if n < 0: n = randi_range(100000,999999)
	in_menu = false
	run.begin(Ink.LEADS[lead],n,first,alt,profile.data.level)
	sound("open")
	changed()


func _home() -> void:
	_store()
	in_menu = true
	alt = false
	changed()


func _point(pos: Vector2) -> void:
	pointer = pos
	focus = ""
	hover = interactive().at(pos)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW if hover.is_empty() else Input.CURSOR_POINTING_HAND)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point(event.position)
	elif event is InputEventMouseButton and event.pressed:
		_point(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if is_fighting() and arena.ending>0 and panels.is_empty(): finish_fight()
			elif not hover.is_empty(): command(hover)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if lesson.visible: command("playtime")
			elif not panels.is_empty(): back()
			elif is_fighting(): command("playtime")
		elif event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var key := "prev" if event.button_index == MOUSE_BUTTON_WHEEL_UP else "next"
			if interactive().areas.has(key): command(key)
	elif event is InputEventKey:
		var code: int = event.keycode
		var physical: int = event.physical_keycode if event.physical_keycode else code
		if event.pressed: held[physical] = true
		else: held.erase(physical)
		if event.pressed and not event.echo: key_press(code,event.shift_pressed)
	elif event is InputEventJoypadButton and event.pressed:
		var table := {JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_SPACE,
			JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_Y:KEY_TAB,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
			JOY_BUTTON_LEFT_SHOULDER:KEY_Q,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}
		key_press(table.get(event.button_index,0),false,true)


func _navigate(backwards: bool) -> void:
	var options := interactive().areas.keys()
	if options.is_empty(): return
	# 手牌悬停时会最后绘制，导航顺序仍按屏幕从左到右。
	if panels.is_empty() and is_fighting():
		var cards: Array = options.filter(func(k): return k.begins_with("card/"))
		for id in cards: options.erase(id)
		cards.sort()
		options = cards + options
	if focus not in options: focus = options.back() if backwards else options.front()
	else: focus = options[posmod(options.find(focus)+(-1 if backwards else 1),options.size())]
	hover = ""


func key_press(code: int, shift: bool = false, pad: bool = false) -> void:
	if travel.walking_to >= 0: return
	if code == KEY_ESCAPE:
		if lesson.visible and lesson.breaking: lesson.toggle_break()
		elif not panels.is_empty(): back()
		elif is_fighting() and arena.breaking: arena.toggle_break()
		elif is_fighting() and arena.ending>0: finish_fight()
		else: push("pause")
		return
	if code == KEY_F11:
		command("full")
		return
	if lesson.visible:
		if code in [KEY_ENTER,KEY_KP_ENTER] and not focus.is_empty() and lesson.areas.has(focus): command(focus)
		elif code in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: command("playtime")
		elif code==KEY_SPACE: command("dodge")
		elif code==KEY_X: command("break")
		elif code>=KEY_1 and code<=KEY_9: command("card/"+str(code-KEY_1))
		elif code==KEY_TAB or (pad and code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]): _navigate(shift or code in [KEY_LEFT,KEY_UP])
		elif code in [KEY_W,KEY_A,KEY_S,KEY_D] and lesson.state.phase=="plan" and lesson.outcome.is_empty():
			lesson._notify("右键或 E 继续行动",1.1)
		return
	if code == KEY_F1 and panels.is_empty(): push("help")
	if modal()=="aid":
		if code==KEY_Q:
			back()
			return
		if code>=KEY_1 and code<=KEY_3:
			var sources := overlay.areas.keys().filter(func(k): return k.begins_with("call/"))
			if code-KEY_1<sources.size(): command(sources[code-KEY_1])
			return
	if panels.is_empty() and is_fighting():
		if arena.ending > 0:
			if code in [KEY_ENTER,KEY_SPACE]: finish_fight()
			return
		if code == KEY_TAB:
			run.fight.cycle()
			arena.preview_index = -1
			sound("ui")
			return
		if code in [KEY_W,KEY_A,KEY_S,KEY_D] and run.fight.s.phase=="plan":
			arena._notify("右键或 E 开始行动    ·    WASD 移动",2.4)
			return
		if code == KEY_X:
			command("break")
			return
		if code == KEY_Q:
			command("aid")
			return
		if code == KEY_F:
			command("end_round")
			return
		if code == KEY_SPACE:
			command("dodge")
			return
		if code == KEY_E:
			command("playtime")
			return
		if code >= KEY_1 and code <= KEY_9:
			command("card/"+str(code-KEY_1))
			return
		if not pad and code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]: return
	if code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_TAB]:
		_navigate(shift or code in [KEY_LEFT,KEY_UP])
	elif code in [KEY_ENTER,KEY_KP_ENTER]:
		if not focus.is_empty() and interactive().areas.has(focus): command(focus)
		elif not panels.is_empty(): back()
		elif in_menu: command("new" if profile.data.run.is_empty() else "resume")
		elif is_fighting(): command("playtime")
		elif run.s.phase == "map": command("travel")


func command(key: String) -> void:
	if key.is_empty() or travel.walking_to >= 0: return
	var parts := key.split("/")
	var action := parts[0]
	var arg := parts[1] if parts.size() > 1 else ""
	var i := int(arg)
	var s := run.s
	if action not in ["card","dodge","playtime"]: sound("ui")
	if lesson.visible and action!="back":
		lesson.handle(action,i)
		return
	match action:
		"lead":
			lead = i
			alt = false
			arrive = 0.6 if profile.data.motion else 0.0
		"alt": alt = not alt
		"first":
			first = 1-first
			mixer.mix(profile.data,false,first)
		"again":
			lead = Ink.LEADS.find(s.hero)
			first = s.past.front() if not s.past.is_empty() else s.world
			alt = s.alts
			profile.data.level = s.level
			_new_game(s.seed)
		"resume":
			if run.restore(profile.data.run):
				# 地图回执只在刚完成操作时展示，续档不重放旧版提示。
				run.s.last = ""
				in_menu = false
				lead = Ink.LEADS.find(run.s.hero)
				changed()
			else:
				notify("这份存档无法恢复。")
		"new":
			if profile.data.run.is_empty(): _new_game()
			else: push("confirm")
		"yes":
			if modal()=="confirm":
				profile.retire()
				_new_game()
			elif modal()=="skip_edit" and run.leave(): changed()
		"raid":
			if run.can_raid(): push("raid")
		"duel":
			if modal()=="raid" and run.raid(): changed()
		"deal":
			if run.accept(i):
				sound("gold")
				changed()
		"help","pause","deck","starter","draw","discard","remove","skip_edit","status","reserve","route","credits": push(action)
		"ascent","history","memory","lesson": push(action)
		"level":
			if modal()=="ascent" and in_menu and Journey.Ascent.valid(i): selected_level = i
		"apply_level":
			if modal()=="ascent" and in_menu:
				profile.data.level = selected_level
				_store()
				back()
		"record":
			if modal()=="history":
				viewed = overlay.entry_at(i)
				if not viewed.is_empty(): push("report")
		"recap":
			if s.get("phase") in ["clear","lost"] and not profile.history.is_empty():
				viewed = profile.history.back()
				push("report")
		"station": overlay.inspected = key
		"select_route":
			if modal()=="route" and i>=0 and i<run.choices().size():
				choice = i
				back()
		"back": back()
		"gear":
			pending = s.relics[i]
			push("gear")
		"home": _home()
		"quit":
			shutdown()
		"toggle":
			profile.data[arg] = not profile.data[arg]
			mixer.mix(profile.data,is_fighting(),first if in_menu else run.s.world)
			_store()
		"full":
			get_window().mode = Window.MODE_FULLSCREEN if get_window().mode != Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
		"prev","next":
			if modal()=="history": overlay.book_page = maxi(0,overlay.book_page+(1 if action=="next" else -1))
			else: page = maxi(0,page + (1 if action=="next" else -1))
			interactive().areas.clear()
			edit_at = -1
			hover = ""
		"choose","point","pin":
			choice = i
		"travel":
			if s.phase != "map": return
			sound("step")
			travel.walk(choice)
		"break":
			arena.toggle_break()
		"aid":
			if not is_fighting() or not panels.is_empty(): return
			if arena.breaking:
				arena._notify("X 取消破招")
				return
			var limit := run.fight.aid_limit()
			if not limit.is_empty():
				arena._notify(limit)
				return
			push("aid")
		"call":
			if modal()!="aid" or not is_fighting() or not overlay.areas.has(key): return
			if run.fight.call_aid(arg):
				back()
				# 确认后给玩家接牌的时间，重绘前的旧手牌、目标和按钮也随之失效。
				if run.fight.s.phase=="live": run.fight.toggle()
				arena.walking = false
				arena.areas.clear()
				arena.consume()
		"card":
			arena.choose_card(i)
		"dodge":
			if run.fight.dodge(movement()): arena.consume()
			else: arena._notify(run.fight.dodge_reason())
		"end_round":
			if run.fight.end_round():
				arena.walking = false
				arena.consume()
		"playtime":
			if arena.breaking:
				arena.toggle_break()
				return
			run.fight.toggle()
			_clear_focus()
			arena.preview_index = -1
			arena.walking = false
			sound("ui")
		"mark": push("status")
		"foe":
			run.fight.select(i)
			arena.preview_index = -1
		"draft","skip":
			if run.draft(-1 if action == "skip" else i):
				sound("gold")
				changed()
		"equip":
			if s.relics.size() == 3:
				pending = arg
				push("replace")
			elif run.equip(arg):
				sound("gold")
				changed()
		"swap":
			if run.equip(pending,i):
				sound("gold")
				changed()
		"buy","pay":
			if run.buy(i):
				sound("gold")
				changed()
		"refresh":
			if run.refresh():
				sound("gold")
				changed()
		"edit": edit_at = i
		"apply":
			var done := run.reserve(edit_at) if modal()=="reserve" else run.edit(edit_at)
			if done:
				sound("gold")
				changed()
		"leave":
			if run.leave(): changed()
		"learn","promise":
			var promise := action=="promise"
			if modal()=="reunion":
				if not run.souvenir_guest(choice).is_empty() and not run.souvenir(choice,true,promise).is_empty(): changed()
			elif panels.is_empty() and run.choose_guest(promise): changed()
		"souvenir":
			if not run.souvenir_guest(i).is_empty():
				choice = i
				push("reunion")
			elif not run.souvenir(i,true).is_empty(): changed()
		"board","sail":
			if run.sail(i):
				sound("open")
				changed()
