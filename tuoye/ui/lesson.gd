extends "res://ui/arena.gd"
## 隔离的演练场。复用战斗的移动、预警、范围和受击判定，只指定敌人和出手时刻。
const SHOCK := 5
const NAMES := ["移动","锁定","变向","闪避","破闪","震场"]
const RIVALS := ["chick","chick","crane","ranger","spider","crow"]
const GOAL := Vector2(744,489)
const START := [
	"右键或 E 开始行动，按住 D 走到右侧光圈。\nW 上，A 左，S 下，D 右。暂停时能出牌，不能走动。",
	"4 秒是整轮时长。敌人会在中途出招。观察红圈，虚线会跟着你的脚点移动。",
	"金色准星会瞄向你前方。开始后先按住 D 右行。\n边缘变成实线时，松开 D，再按 W 向上走。",
	"闪避花 1 能量。下轮不能闪，少抽 1 张。\n等追射锁定，继续行动，按住方向加空格。",
	"紫链能打断闪避。这次没有自动暂停。\n等紫线锁定，再按住 W 或 S 走出整条紫带。"
]
const PASSED := [
	"脚下的青色亮点决定是否受击。\n实战中也能用右键或 E 暂停，想好再出牌。",
	"已避开啄击。敌人的圈变成实线后，留在原地的是攻击范围，你还可以移动。",
	"避开了截击。一直沿原方向跑容易撞上预判，实线出现时转向更安全。",
	"这次闪避花掉 1 能量。下轮禁闪，少抽 1 张。\n按早或被打断也要休整。脚下的红色禁令图标会提醒你。",
	"来不及走开时可先暂停，用护甲牌抵消伤害。\n实战中敌人会在 4 秒内分开出招，记得观察下一个落点。"
]
var lesson := 0
var outcome := ""
var feedback := ""
var held_lock := false
var normal_speed := false
var hit_zone := PackedVector2Array()


func open(hero: String, world: int) -> void:
	j = Journey.new()
	j.begin(hero,193,world)
	j.s.world = world
	normal_speed = false
	reset_lesson(0)


func reset_lesson(index: int) -> void:
	lesson = clampi(index,0,NAMES.size()-1)
	outcome = ""
	feedback = ""
	held_lock = false
	hit_zone.clear()
	g.held.clear()
	g._clear_focus()
	areas.clear()
	j.fight = Battle.new()
	j.fight.start(j.s,[RIVALS[lesson]],"boss" if lesson==SHOCK else "normal",0,193+lesson)
	if lesson==SHOCK:
		j.fight._next_round()
		j.fight.events.clear()
	begin()
	if lesson==0:
		state.auto = true
		b.target().intent = {}
	else:
		b.target().intent.time = 1.75
	if lesson==SHOCK:
		state.hand = ["guard","wave"]
		state.energy = Battle.BREAK_COST


func handle(action: String, index := 0) -> void:
	g._clear_focus()
	match action:
		"lesson": reset_lesson(index)
		"again_lesson": reset_lesson(lesson)
		"speed":
			normal_speed = not normal_speed
			reset_lesson(lesson)
		"next_lesson":
			if outcome!="pass": return
			if lesson<NAMES.size()-1: reset_lesson(lesson+1)
			else: g.back()
		"break":
			if lesson==SHOCK and outcome.is_empty(): toggle_break()
		"card":
			if lesson!=SHOCK or not outcome.is_empty(): return
			choose_card(index)
			if b.shock_source().is_empty():
				_finish_lesson(true,"弃掉风切，打断了震场。你没有受伤，这一轮也没打出伤害。")
		"playtime":
			if breaking:
				toggle_break()
				return
			if not outcome.is_empty():
				handle("next_lesson" if outcome=="pass" else "again_lesson")
				return
			b.toggle()
			walking = false
			notice_left = 0
		"dodge":
			if not outcome.is_empty(): return
			if state.phase!="live": _notify("先右键或 E 开始行动，再按空格。",1.6)
			elif lesson<3: _notify("这一步先练走位，第四步会练闪避。",1.7)
			elif b.dodge(g.movement()): consume()
			else: _notify(b.dodge_reason(),1.3)


func update_drill(delta: float, direction: Vector2) -> void:
	if state.phase!="live" or not outcome.is_empty(): return
	var dt := delta*(1.0 if normal_speed or lesson==0 else 0.5)
	var intent: Dictionary = b.target().intent
	if lesson>0 and state.elapsed+dt>=intent.time:
		hit_zone = Foes.zone(intent)
	move(dt,direction)
	if lesson==0:
		if ((state.pos-GOAL)/Foes.SCALE).length()<=71:
			_finish_lesson(true)
		elif state.round>1:
			_finish_lesson(false,"光圈在起点右侧。先右键或 E，再只按住 D 向右移动。")
		return
	if lesson==SHOCK:
		if intent.done:
			var lost: int = j.s.hp-state.hp
			var recap := "掉了 %d 血，打出 %d 伤害。" % [lost,state.total]
			if state.acted == 0:
				_finish_lesson(false,recap+"震场不能走开或闪避。试试打护身，或按 X 破招。")
			else:
				_finish_lesson(true,recap+("用 5 血换一轮进攻。也可以再试一次，改用破招保血。" if state.total==14 and lost==5 else "试试先出护身再出风切，或把风切用来破招。"))
		return
	if intent.done:
		if state.avoided==0:
			var tip: String = ["","命中时脚点还在红圈内。等实线锁定，向上或向下持续走。",
				"预判击中了脚点。锁定后松开 D，再按住 W 或 S 改变方向。",
				"避开锁定后的落点。按住 W，行动中再按空格，这轮只能闪一次。",
				"锁链打中了脚点。它能破闪，线变实后用 W 或 S 离开紫带。"][lesson]
			_finish_lesson(false,tip)
		elif lesson==3 and state.dashes==0:
			_finish_lesson(false,"这次靠走位躲开了。锁定后按住方向并按空格练习闪避。")
		else:
			_finish_lesson(true)
	elif not normal_speed and lesson in [1,2,3] and not held_lock and intent.time-state.elapsed<=intent.lock:
		held_lock = true
		b.toggle()
		walking = false
		g.sound("ui")


func _finish_lesson(success: bool, reason := "") -> void:
	outcome = "pass" if success else "retry"
	feedback = reason if lesson==SHOCK or not success else PASSED[lesson]
	if state.phase=="live": b.toggle()
	walking = false
	notice_left = 0
	g._clear_focus()
	if success: g.sound("gold")


func _cue() -> String:
	if not outcome.is_empty(): return feedback
	if held_lock and state.phase=="plan":
		if lesson==3: return "追射已锁定。右键或 E 继续，马上按住 W 并按一次空格向上闪避。"
		if lesson==2: return "落点已锁定。松开 D，按住 W 并右键或 E 继续。别再沿原方向直跑。"
		return "已在锁定瞬间暂停。按住 W，再右键或 E 继续。\n把青色脚点移出红圈，衣服碰到边缘也没事。"
	if lesson==0 and state.phase=="live":
		return "按住 D 向右，走到青色光圈里。也可以用 W 向上、S 向下、A 向左。"
	if lesson>0 and state.phase=="live":
		var intent: Dictionary = b.target().intent
		if intent.time-state.elapsed<=intent.lock:
			return ["","已锁定！按住 W 向上走，直到脚点离开红区。","变向！松开 D，按住 W 或 S。","方向键或 WASD 加空格，离开落点。","按住 W 或 S，离开紫带！"][lesson]
	return START[lesson]


func paint() -> void:
	if b==null: return
	picture("arena_"+Journey.WORLDS[s.world],Rect2(-13,-59,1626,915))
	shade(Rect2(0,0,1600,237),Color("041220f8"),Color("04122000"))
	if g.profile.data.motion: fireflies(16)
	if lesson==0:
		_ellipse(GOAL,74,39,Color("52e1cb66"))
		_ellipse(GOAL,74,39,MINT,true)
		_ellipse(GOAL,66,34,Color("ffe1a699"),true)
		diamond(GOAL,6,HONEY)
		if outcome.is_empty():
			draw_dashed_line(state.pos,GOAL,Color(MINT,0.86),3,9,true,true)
			txt("走到这里",GOAL.x-115,GOAL.y-96,25,MINT,230,MID,true,5)
		_player()
	else:
		if not hit_zone.is_empty():
			var tone := LILAC if lesson==4 else (GOLD if lesson==SHOCK else BRICK)
			draw_colored_polygon(hit_zone,Color(tone,0.31))
			stroke(hit_zone,tone,2.6)
		_warning(b.target())
		_actors()
		areas.erase("foe/0")
		_show_effects()
	draw_circle(state.pos,11,INK,true,-1,true)
	draw_circle(state.pos,7,MINT,true,-1,true)
	if state.dash_left>0: draw_circle(state.pos,15,HONEY,false,2,true)
	if lesson==0 and outcome.is_empty() and state.phase=="plan":
		var end: Vector2 = state.pos+Vector2(-115,50)
		draw_line(state.pos+Vector2(-11,6),end,MINT,2.6,true)
		txt("脚下判定点",end.x-167,end.y-16,24,MINT,159,END,true,5)
	_header()
	if lesson==SHOCK: _shock_coach()
	else: _coach()


func _header() -> void:
	emblem(Vector2(63,57),1.04)
	txt("战斗教学",101,30,35,MILK,186,LEFT,true,4)
	for i in NAMES.size():
		var x := 283+143*i
		btn("lesson/"+str(i),"0%d   %s" % [i+1,NAMES[i]],Rect2(x,30,132,51),"mint" if i==lesson else "ink",true,22)
	btn("speed","实战速度  〉" if normal_speed else "教学速度  〉",Rect2(1159,30,176,51),"ink",true,22)
	btn("back","返回   Esc",Rect2(1354,30,192,51))
	if lesson==SHOCK:
		if outcome.is_empty():
			_shock_warning(b.target().intent)
			if notice_left>0: txt(toast,46,220,21,HONEY,410,LEFT,true,4)
		return
	var running: bool = state.phase=="live"
	var status := "行动中" if running else "战术暂停"
	var accent := MINT if running else HONEY
	if not outcome.is_empty():
		status = "成功" if outcome=="pass" else "再试一次"
		accent = MINT if outcome=="pass" else BRICK
	elif held_lock and not running: status = "锁定暂停"
	plaque(Rect2(48,120,330,82),Color("081423de"),Color(accent,0.65),8)
	txt(status,70,131,23,accent,147,LEFT,true)
	if lesson>0:
		var intent: Dictionary = b.target().intent
		var lock: bool = intent.time-state.elapsed<=intent.lock
		var cue := "已出招" if intent.done else ("实线锁定" if lock else ("金色预判" if lesson==2 else "虚线追踪"))
		txt(cue,211,134,20,MILK,140,END,true)
		var line := Rect2(73,179,280,6)
		draw_rect(line,Color("536071"))
		line.size.x *= clampf(1-state.elapsed/intent.time,0,1)
		draw_rect(line,LILAC if lesson==4 else (BRICK if lock else GOLD))
		diamond(Vector2(73+280*intent.lock/intent.time,182),6,MILK)
	else:
		txt("WASD",227,129,25,MILK,125,END,true)
		txt("先开始行动，才能走动",70,166,18,SILVER,285)
	if notice_left>0:
		txt(toast,55,210,20,HONEY,395,LEFT,true,4)


func _shock_coach() -> void:
	if outcome.is_empty():
		_controls(state.phase=="live",b.shock_source(),true)
		_hand()
		plaque(Rect2(440,114,470,94),Color("0a1726ec"),HAIR,9)
		txt("还剩 %d 能量" % state.energy,460,124,24,MINT,425,LEFT,true)
		var tip := "打护身和风切，或按 X 弃风切保血。"
		if breaking: tip = "点风切弃掉它，取消这次震场。"
		elif state.acted==1: tip = "还可以打出另一张牌。"
		elif state.acted==2: tip = "开始行动，看护身能挡住多少伤害。"
		txt(tip,460,161,22,MILK,428,LEFT)
		return
	shade(Rect2(0,545,1600,156),Color("07131f00"),Color("07131ffa"))
	draw_rect(Rect2(0,701,1600,199),Color("07131ffa"))
	txt("震场已打断" if b.target().intent.get("cancelled",false) else "震场结算",81,711,32,HONEY,461,LEFT,true)
	lines(feedback,Rect2(82,769,958,103),25,MILK,9)
	btn("again_lesson","换个打法",Rect2(1132,721,330,62),"mint",true,25)
	if outcome=="pass": btn("next_lesson","完成教学   〉",Rect2(1132,799,330,62),"gold",true,25)


func _coach() -> void:
	shade(Rect2(0,584,1600,94),Color("07131f00"),Color("07131ffa"))
	draw_rect(Rect2(0,678,1600,222),Color("07131ffa"))
	draw_line(Vector2(39,677),Vector2(1561,677),HAIR,1.3)
	var direction: Vector2 = g.movement()
	for i in 4:
		var r := Rect2([124,57,124,191][i],[717,780,780,780][i],58,54)
		var pressed: bool = direction.dot([Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT][i])>0.3
		var hint := outcome.is_empty() and ((i==3 and (lesson==0 or (lesson==2 and not held_lock))) or (i==0 and held_lock))
		plaque(r,MINT if pressed else Color("152638"),HONEY if hint else HAIR,7,2.5 if hint else 1.5)
		center(["W","A","S","D"][i],r,26,INK if pressed else (HONEY if hint else MILK),true)
	txt("WASD 走位",47,846,18,SILVER,209,MID)
	var header: String = ["用 WASD 移动","等红圈变实线","让预判落空","按空格闪避","用走位躲开锁链"][lesson]
	if not outcome.is_empty(): header = "这一招学会了" if outcome=="pass" else "看看刚才的落点"
	var color := MINT if outcome=="pass" else (BRICK if outcome=="retry" else HONEY)
	txt(header,307,704,32,color,607,LEFT,true)
	lines(_cue(),Rect2(309,756,860,88),24,MILK,10)
	var note := "独立练习，不计入旅程。"
	if lesson>0:
		note += "    "+("实战速度，不自动暂停。" if normal_speed else "半速演练，实战中出手时刻会变。")
	txt(note,309,850,18,SILVER,856)
	if outcome=="pass":
		btn("next_lesson","下一步   〉",Rect2(1233,716,301,71),"gold",true,27)
	elif outcome=="retry":
		btn("again_lesson","再试一次   〉",Rect2(1233,716,301,71),"gold",true,27)
	else:
		var label := "暂停" if state.phase=="live" else ("继续行动" if state.elapsed>0 else "开始行动")
		btn("playtime",label+"    E",Rect2(1233,716,301,71),"gold",true,27)
	if outcome!="retry":
		btn("again_lesson","重新练习",Rect2(1249,810,131,52),"bare",true,21)
		txt("右键 / E",1388,821,20,SILVER,129,END)
	else: txt("右键 / E   重试",1212,817,22,SILVER,337,MID)
