extends "res://ui/combat_marks.gd"
## 物理时钟由 Battle 推进。特效只读取已经结算的事件，不反向决定命中。
const BASELINES := {
	"fei":[474,438,456,429,426,450], "qing":[471,462,456,450,435,453],
	"duo":[474,450,438,456,447,462]
}
var b: Battle
var state: Dictionary
var effects: Array = []
var pose := 0
var pose_left := 0.0
var recoil := {}
var strike := {}
var walking := false
var running_time := 0.0
var last_pose := Vector2.ZERO
var impulse := 0.0
var focus_at := Vector2.ZERO
var ending := 0.0
var ending_max := 0.0
var toast := ""
var notice_left := 0.0
var flash_left := 0.0
var combo := ""
var combo_time := 0.0
var cut_in := false
var preview := {}
var preview_index := -1
var breaking := false
var look := 1.0
var aid_time := 0.0
var guest_pos := Vector2.ZERO


func begin() -> void:
	b = j.fight
	state = b.s
	effects.clear()
	recoil.clear()
	strike.clear()
	ending = 0.0
	impulse = 0.0
	pose_left = 0.0
	combo_time = 0.0
	cut_in = false
	walking = false
	pose = 0
	preview_index = -1
	breaking = false
	notice_left = 0.0
	flash_left = 0.0
	look = 1.0
	aid_time = 0.0
	consume()


func _invalidate_hand() -> void:
	# 手牌会重排，破招也会改变点击的含义。等重绘再接受鼠标，数字键始终按当前手牌结算。
	for key in areas.keys():
		if key.begins_with("card/"): areas.erase(key)
	preview_index = -1
	g._clear_focus()


func toggle_break() -> void:
	if not breaking:
		var reason := b.break_reason()
		if not reason.is_empty():
			_notify(reason)
			return
		if state.phase == "live":
			b.toggle()
			walking = false
	breaking = not breaking
	_invalidate_hand()


func choose_card(index: int) -> void:
	if breaking:
		if not b.break_shock(index):
			_notify(b.break_reason(index))
			return
		toggle_break()
	elif b.play(index):
		_invalidate_hand()
	else:
		if index < state.hand.size(): _notify(b.blocked_reason(index))
		return
	consume()


func _notify(label: String, duration := 1.05) -> void:
	toast = label
	notice_left = duration


func _fx(kind: String, at_point: Vector2, value: Variant, color: Color, life: float, wait := 0.0, lane := 0) -> void:
	effects.append({"type":kind,"point":at_point,"value":value,"color":color,"left":life+wait,"life":life,"lane":lane})


func _damage_number(hit: Dictionary) -> void:
	if hit.lost<=0: return
	# 连击保留每一刀的轨迹，每个敌人同时只有一个扣血数字。
	for e in effects:
		if e.type!="damage" or e.lane!=hit.slot: continue
		e.value.lost += hit.lost
		e.value.hits += hit.hits
		e.left = e.life
		return
	_fx("damage",hit.pos,{"lost":hit.lost,"hits":hit.hits},HONEY,0.79,0,hit.slot)


func consume() -> void:
	preview_index = -1
	var repeats := 0
	var actor: String = state.hero
	var recent := ""
	var recovered := ""
	var visual_lane := 0
	for e in b.events:
		match e.kind:
			"aid":
				actor = e.hero
				guest_pos = state.pos+Vector2(150 if state.pos.x<310 else -150,-17)
				guest_pos.y = clampf(guest_pos.y,307,565)
				aid_time = 2.65
				combo_time = 0
				notice_left = 0
				_fx("ring",guest_pos,0,Color(Book.HEROES[actor].color).lightened(0.24),0.63)
				g.sound("open")
			"card":
				aid_time = 0
				g.sound("play")
				pose = 3 if e.attack else 5
				pose_left = 0.27
				recent = e.name
				look = 1 if state.pos.x < b.target().get("pos",Vector2(1100,417)).x else -1
			"repeat":
				repeats += 1
			"return":
				recovered = "拆线取回「%s」" % e.value
				_notify(recovered,1.55)
			"lotus":
				var draw := "并蒂莲回 1 能量"
				if not e.value.is_empty(): draw += "，抽到「%s」" % e.value
				_notify(draw if recovered.is_empty() else recovered + " · " + draw,2.1)
			"shuttle":
				_fx("text",e.pos-Vector2(0,118),"燕尾梭 +2 线",MINT,0.94,0.12)
			"break":
				combo_time = 0
				_notify("弃掉「%s」，已打断震场" % e.value,1.75)
			"stop":
				_fx("text",e.pos-Vector2(0,78),"已打断",MINT,1.0,0.18)
				g.sound("stop")
			"round":
				aid_time = 0
				if e.value > 1:
					_invalidate_hand()
					g.sound("round")
					if state.fatigued:
						_notify("休整中 · 回风叶补回 1 张" if state.leaf_saved else "闪避后休整 · 少抽 1 张",1.8)
					else:
						notice_left = 0.0
			"block":
				_fx("ring",e.pos,0,MINT,0.45)
				_fx("text",e.pos-Vector2(0,90),"护甲 +%d" % e.value,MINT,0.76)
				g.sound("shield")
			"hit":
				recoil[e.slot] = 0.25
				impulse = 0.21 if e.source == "attack" else 0.13
				focus_at = e.pos-Vector2(0,99)
				var color := Color(Book.HEROES[actor].color).lightened(0.16)
				if e.source == "auto":
					_notify("普攻   ·   %d" % e.value,0.67)
					pose = 3
					pose_left = 0.19
				elif e.source == "counter":
					_notify("反弹   ·   %d" % e.value)
					color = HONEY
				if e.lethal:
					_fx("ghost",e.pos,e.id,Color.WHITE,0.39)
				if e.blocked > 0:
					_fx("text",e.pos+Vector2(-75,14),"抵消 %d" % e.blocked,MINT,0.8)
				_damage_number(e)
				var count := mini(e.hits,5)
				for i in count:
					var delay := i*0.059 + minf(visual_lane*0.045,0.14)
					var origin: Vector2 = (state.pos if actor==state.hero else guest_pos)-Vector2(0,96)
					_fx("cut",focus_at,{"origin":origin,"hero":actor},color,0.27,delay,i)
				visual_lane += 1
				if visual_lane == 1: g.sound("heavy" if e.value*e.hits >= 28 or e.lethal else actor)
			"end_card":
				combo = recent + ("  × %d" % (repeats+1) if repeats else "")
				if e.value>0: combo += "    " + _damage_text(e.value,e.overkill)
				combo_time = 1.18
			"miss":
				_fx("text",e.pos-Vector2(0,89),"避开",MINT,0.54)
			"action":
				strike[e.slot] = 0.27
				if not e.zone.is_empty(): _fx("zone",e.pos,e.zone,LILAC if e.id == "hook" else BRICK,0.19)
				if e.id not in Foes.SUPPORT: g.sound("slash")
			"armor","rage":
				if e.value > 0:
					var armor: bool = e.kind=="armor"
					_fx("ring",e.pos,0,MINT if armor else BRICK,0.46)
					_fx("text",e.pos-Vector2(0,97),("护甲 +%d" if armor else "攻击 +%d") % e.value,MINT if armor else BRICK,0.9)
					g.sound("shield" if armor else "round")
			"hurt":
				pose = 5
				pose_left = 0.27
				if e.value > 0:
					_fx("num",e.pos-Vector2(0,123),"−"+str(e.value),BRICK,0.88)
					flash_left = 0.24
					g.sound("hurt")
				else:
					_fx("text",e.pos-Vector2(0,97),"格挡 %d" % e.blocked,MINT,0.72)
					g.sound("shield")
			"dodge":
				g.sound("step")
				_notify("闪避 −%d 能量 · 下轮休整" % Battle.DODGE_COST,1.4)
			"leaf": _notify("回风叶补回 1 张 · 下轮仍禁闪",1.6)
			"empty": _notify("本轮已重洗")
			"hook": _notify("锁链打断了闪避" if e.interrupted else "锁链禁锢")
			"heal": _fx("text",e.pos-Vector2(0,112),"+%d" % e.value,MINT,0.65)
			"summon":
				_fx("ring",e.pos,0,GOLD,0.46)
				_notify("雏鸦到场    ·    下轮行动")
				g.sound("round")
			"follow":
				_notify("追击    ·    " + e.value,0.72)
	b.events.clear()
	if not b.active() and ending <= 0:
		var assisted: bool = state.aid_result.get("finished",false)
		if not assisted: aid_time = 0
		cut_in = state.phase == "win" and (assisted or state.tier in ["boss","duel"] or state.round_hit >= 100)
		ending_max = 0.81 if g.profile.data.motion else 0.4
		if assisted or (cut_in and g.profile.data.motion): ending_max = 1.55
		ending = ending_max
		g.sound("win" if state.phase == "win" else "loss")


func advance(dt: float) -> void:
	aid_time = maxf(0,aid_time-dt)
	pose_left = maxf(0,pose_left-dt)
	impulse = maxf(0,impulse-dt)
	notice_left = maxf(0,notice_left-dt)
	combo_time = maxf(0,combo_time-dt)
	flash_left = maxf(0,flash_left-dt)
	for entry in [recoil,strike]:
		for id in entry.keys():
			entry[id] -= dt
			if entry[id] <= 0: entry.erase(id)
	for i in range(effects.size()-1,-1,-1):
		effects[i].left -= dt
		if effects[i].left <= 0: effects.remove_at(i)
	if walking: running_time += dt
	if ending > 0:
		ending -= dt
		if ending <= 0: g.finish_fight()


func move(dt: float, direction: Vector2) -> void:
	last_pose = state.pos
	b.tick(dt,direction)
	walking = state.phase == "live" and not state.pos.is_equal_approx(last_pose)
	if walking and absf(state.dir.x) > 0.1:
		look = signf(state.dir.x)
	if not b.events.is_empty(): consume()


func paint() -> void:
	if b == null: return
	var motion: bool = g.profile.data.motion
	var finishing: bool = ending > 0 and cut_in and motion
	var hit := minf(impulse / 0.21,1.0) if motion else 0.0
	var zoom := 1.0 + (0.035 * hit if state.phase != "live" else 0.0)
	if finishing: zoom += 0.085 * smoothstep(0.0,0.48,ending_max-ending)
	var offset := focus_at*(1-zoom)+Vector2(cos(impulse*140),sin(impulse*130))*hit*3
	draw_set_transform(offset,0,Vector2.ONE*zoom)
	picture("arena_"+Journey.WORLDS[s.world],Rect2(-13,-59,1626,915))
	shade(Rect2(0,580,1600,340),Color("08122500"),INK)
	if motion: fireflies(17,HONEY)
	for e in state.foes: _warning(e)
	for e in effects:
		if e.type == "zone" and motion:
			draw_colored_polygon(e.value,Color(e.color,0.55*e.left/e.life))
	if aid_time>1.4: _guest_sprite()
	_actors(not finishing or ending_max-ending < 0.32)
	# 受击判定点永远在最上方。近身时怪物、数字和区域颜色都不应挡住它。
	draw_circle(state.pos,7.5,INK,true,-1,true)
	draw_circle(state.pos,5,BRICK if state.stun>0 else MINT,true,-1,true)
	if state.dash_left>0:
		draw_circle(state.pos,11,HONEY,false,2,true)
	draw_set_transform(Vector2.ZERO)
	if flash_left > 0 and motion:
		shade(Rect2(0,0,1600,180),Color(1,.12,.04,flash_left*1.45),Color(1,0,0,0))
	if ending > 0:
		_closing(finishing)
		return
	_hud()
	foot_marks(b,offset+state.pos*zoom)
	_hand()


func _guest_sprite() -> void:
	var hero: String = state.aid_result.hero
	var elapsed := 2.65-aid_time
	var fade := 1.0-smoothstep(0.81,1.25,elapsed)
	var tint := Color(Book.HEROES[hero].color).lightened(0.35)
	var frame := 3 if Book.read(state.aid_result.card).attack else 5
	var h := 221.0 if hero=="duo" else 205.0
	var at := guest_pos
	if g.profile.data.motion:
		at.x -= 65.0*(1.0-smoothstep(0.0,0.18,elapsed))
		if elapsed>0.56: frame = 0
	_ellipse(at,67,14,Color(tint,fade*0.28))
	_ellipse(at,67,14,Color(tint,fade),true)
	var rect := Rect2(at.x-h/2,at.y-h*BASELINES[hero][frame]/512.0,h,h)
	if b.target().get("pos",Vector2(1200,400)).x<at.x: rect.size.x = -h
	tile("pose_"+hero,frame,3,2,rect,Color(1.12,1.12,1.12,fade*0.94))
	txt(Book.HEROES[hero].name+" · 援",at.x-65,at.y+15,20,Color(tint,fade),130,MID,true,4)


func _warning(e: Dictionary) -> void:
	var a: Dictionary = e.intent
	var shape := Foes.zone(a)
	if shape.is_empty(): return
	var left: float = a.time - state.elapsed
	var urgent := 1.0-clampf(left,0,1)
	if a.id == "shock":
		draw_colored_polygon(shape,Color("ffa435",0.095+0.18*urgent))
		stroke(shape,Color(HONEY,0.88),3.6)
		var ratio := clampf(left/a.time,0.0,1.0)
		var radius := Foes.BOUNDS*(0.05+ratio*0.95)
		_ellipse(Foes.CENTER,radius.x,radius.y,Color(HONEY,0.48+urgent*0.4),true)
		_ellipse(Foes.CENTER,radius.x*0.985,radius.y*0.985,Color(HONEY,0.2+urgent*0.23),true)
		for i in 24:
			var dir := Vector2.from_angle(TAU*i/24)
			var point := Foes.CENTER + dir*Foes.BOUNDS
			draw_line(point,point - dir*Vector2(23,11),GOLD,3.3,true)
		return
	var locked: bool = not a.tracking or left <= a.lock
	var tint := LILAC if a.id == "hook" else (GOLD if a.id == "call" else Color("ff5038"))
	if a.id in ["pin","coin"] and not locked: tint = Color("ffb755")
	var color := Color(tint,(0.22 if locked else 0.095)+urgent*0.2)
	var boundary := PackedVector2Array()
	for i in 60:
		boundary.append(Foes.CENTER + Vector2.from_angle(i*TAU/60) * (Foes.BOUNDS+Vector2(38,22)))
	var clipped_shapes := Geometry2D.intersect_polygons(boundary,shape)
	for p in clipped_shapes:
		if p.size() < 3: continue
		draw_colored_polygon(p,color)
		if locked: stroke(p,Color(tint,0.86),2.6+urgent*1.5)
		else:
			for i in p.size():
				var end: Vector2 = p[(i+1)%p.size()]
				if p[i].distance_to(end) < 20:
					if i%2 == 0: draw_line(p[i],end,tint,2.3,true)
				else: draw_dashed_line(p[i],end,tint,2.3,10.0)
	if a.id == "call":
		emblem(a.aim,0.87,tint)
		txt("援军",a.aim.x-44,a.aim.y+42,19,HONEY,88,MID,true,3)
	elif a.tracking:
		if locked:
			draw_arc(a.aim,26,-PI/2,-PI/2 + TAU*clampf(left/a.lock,0,1),48,Color(tint,0.97),3.2,true)
		elif a.id in ["pin","coin"]:
			draw_dashed_line(state.pos,a.aim,Color(tint,0.85),2,5)
		for v in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			draw_line(a.aim+v*9,a.aim+v*20,tint,3,true)


func _actors(show_effects := true) -> void:
	_prepare_preview()
	var order: Array = state.foes.duplicate()
	order.sort_custom(func(a,other): return a.pos.y < other.pos.y)
	var drawn := false
	for foe in order:
		if not drawn and state.pos.y < foe.pos.y:
			_player()
			drawn = true
		_enemy(foe)
	if not drawn: _player()
	# 血条、出招与倒计时始终在特效上方，战斗和教学共用此绘制顺序。
	if show_effects: _show_effects()
	for foe in order: _enemy_label(foe)


func _ellipse(c: Vector2, w: float, h: float, color: Color, outline := false) -> void:
	var pts := PackedVector2Array()
	for i in 40: pts.append(c+Vector2.from_angle(i*TAU/40)*Vector2(w,h))
	if outline: stroke(pts,color,2)
	else: draw_colored_polygon(pts,color)


func _enemy_size(foe: Dictionary) -> float:
	if foe.id in Foes.VISITORS:
		return [199.0,182.0,174.0,188.0,184.0,272.0][foe.art]
	if foe.boss: return 314.0 if foe.id == "crow" else 282.0
	var h: float = [187,185,119,142,139,183][foe.art]
	return h * lerpf(0.92,1.09,(foe.pos.y-290)/250.0)


func _foe_sprite(id: String, p: Vector2, h: float, tint := Color.WHITE) -> void:
	var idx: int = Foes.MONSTERS[id][2]
	if id in Foes.VISITORS:
		var baselines := [475,467,467,486,487,477]
		var left := [1,508,1007,1,517,1033]
		var right := [495,982,1535,503,995,1535]
		var src := Rect2(left[idx],512*(idx/3)+1,right[idx]-left[idx],509)
		var size := src.size*h/512.0
		draw_texture_rect_region(tex("visitors"),Rect2(p-Vector2(size.x/2,h*baselines[idx]/512.0),size),src,tint)
	else:
		tile("bosses" if id in Foes.BOSSES else "foes",idx,3,2,Rect2(p.x-h*0.5,p.y-h*0.94,h,h),tint,0.7)


func _enemy(foe: Dictionary) -> void:
	var p: Vector2 = foe.pos
	var h := _enemy_size(foe)
	var active: bool = foe.slot == state.target
	_ellipse(p,h*0.42,h*0.085,Color("120b1d92"))
	if active:
		_ellipse(p,h*0.49,h*0.135,Color("fcc674"),true)
		_ellipse(p,h*0.44,h*0.11,Color("f5d16a8a"),true)
		diamond(p+Vector2(-h*0.49,0),6,HONEY)
	var sprite := p
	if g.profile.data.motion:
		var knock: float = recoil.get(foe.slot,0.0)
		var lunge: float = strike.get(foe.slot,0.0)
		var dir: Vector2 = (state.pos - p).normalized()
		sprite += dir * (sin(PI*lunge/0.27)*46.0 - sin(PI*knock/0.25)*16.0)
		if foe.id in ["lantern","chick","queen","singer","crane","ray"]:
			sprite.y -= 7.0+5.2*sin(g.clock*3.2+foe.slot)
	if foe.lines > 0:
		for k in mini(foe.lines,5):
			var y := p.y-h*0.22-k*8
			draw_polyline(PackedVector2Array([state.pos-Vector2(0,88),Vector2(p.x-h*0.25,y),
				Vector2(p.x+h*0.28,y-12)]),Color("ff3428be"),1.5,true)
	var body := Rect2(p.x-h*0.44,p.y-h*0.91,h*0.88,h*0.96)
	var tint := Color(1.65,1.42,1.36) if recoil.get(foe.slot,0)>0.15 else Color.WHITE
	if state.pos.y < p.y and body.grow(28).has_point(state.pos): tint.a = 0.53
	_foe_sprite(foe.id,sprite,h,tint)
	area("foe/"+str(foe.slot),body)


func _enemy_label(foe: Dictionary) -> void:
	var id := "foe/"+str(foe.slot)
	var p: Vector2 = foe.pos
	var h := _enemy_size(foe)
	var aim: Dictionary = foe.intent
	var active: bool = foe.slot == state.target
	var w := 275.0 if foe.boss else 196.0
	var r := Rect2(p.x-w/2,maxf(85,p.y-h*.88-75),w,68)
	r.position.x += [-8.0,-18.0,26.0,0.0,54.0][foe.slot]
	if r.grow(13).has_point(state.pos):
		r.position.y -= 82
		draw_line(Vector2(p.x,r.end.y),p-Vector2(0,h*.82),Color("e0c49499"),2,true)
	var tint := HONEY if active or hot(id) else SILVER
	var intent_color := Color("ffb092")
	if aim.is_empty() or aim.done: intent_color = SILVER
	elif aim.id == "hook": intent_color = LILAC
	elif aim.id in Foes.SUPPORT: intent_color = MINT
	elif aim.id in ["coin","pin","shock"]: intent_color = GOLD
	plaque(r,Color("0a111ee9"),GOLD if active or hot(id) else Color("5d6172"),6,1.7)
	var projected: Dictionary = preview.get("targets",{}).get(foe.slot,{})
	var hp: int = projected.get("hp",foe.hp)
	var armor: int = projected.get("armor",foe.armor)
	var health := "%d / %d" % [foe.hp,foe.max_hp]
	if hp<foe.hp: health = "%d → %d" % [foe.hp,hp]
	var space := 110 if foe.boss else 85
	txt(foe.name,r.position.x+9,r.position.y+3,20,tint,w-space-17,LEFT,true)
	txt(health,r.end.x-space-8,r.position.y+5,18,HONEY if hp<foe.hp else MILK,space,END,true)
	var bar := Rect2(r.position.x+8,r.position.y+31,w-16,5)
	draw_rect(bar,Color("643034"))
	var unit: float = bar.size.x/foe.max_hp
	if hp<foe.hp:
		draw_rect(Rect2(bar.position,Vector2(unit*foe.hp,5)),HONEY)
	bar.size.x = unit*hp
	draw_rect(bar,Color("f86345"))
	var caption := Foes.caption(aim)
	if not aim.is_empty() and not aim.done:
		if aim.has("follow"): caption += " 〉%s %d" % [aim.follow.name,aim.follow.damage]
		elif aim.tracking and aim.time-state.elapsed > aim.lock: caption = "追踪 " + caption
		txt("%.1f秒" % maxf(0,aim.time-state.elapsed),r.end.x-67,r.position.y+39,17,HONEY,57,END)
	txt(caption,r.position.x+9,r.position.y+37,19,intent_color,w-73,LEFT,true)
	var x := r.position.x
	for badge in [[foe.armor,"甲",Color("0d575b"),MINT],[foe.rage,"攻",Color("87342b"),HONEY],[foe.lines,"线",Color("7f191a"),Color("ffb699")]]:
		if badge[0] <= 0: continue
		var text := "%s %d" % [badge[1],badge[0]]
		var width := 64
		if armor<foe.armor:
			width = 52
			if badge[1]=="甲":
				width = 88
				text = "甲 %d→%d" % [foe.armor,armor]
		var stamp := Rect2(x,r.end.y+3,width,28)
		plaque(stamp,badge[2],badge[3],4)
		center(text,stamp,17,MILK,true)
		x += width+2
	areas[id] = r.merge(areas[id])


func _player() -> void:
	var p: Vector2 = state.pos
	var frame := 0
	if state.dash_left > 0.0: frame = 4
	elif state.stun > 0.0: frame = 5
	elif pose_left > 0.0: frame = pose
	elif walking:
		frame = 1+int(running_time*8.5)%2
	var h := 235.0 * lerpf(0.84,1.11,(p.y-200.0)/420.0)
	if state.hero == "duo": h *= 1.08
	var base_height: float = BASELINES[state.hero][frame]/512.0
	var adjusted := p
	if frame == 3 and g.profile.data.motion:
		adjusted.x += 39*look*sin(PI*pose_left/0.27)
	if frame in [1,2]: adjusted.y -= 4.0*absf(sin(running_time*26.7))
	var rect := Rect2(adjusted.x-h*0.5,adjusted.y-h*base_height,h,h)
	if look < 0:
		rect.size.x = -h
	_ellipse(p,h*0.31,h*0.064,Color("0a0819a3"))
	_ellipse(p,h*0.32,h*0.073,MINT if state.dash_left <= 0 else HONEY,true)
	if frame == 4 and g.profile.data.motion:
		for i in [3,2,1]:
			var trail := rect
			trail.position -= state.dir*Foes.SCALE*25*i
			tile("pose_"+state.hero,frame,3,2,trail,Color(0.54,0.96,1.0,0.32/i))
	tile("pose_"+state.hero,frame,3,2,rect)
	if state.armor > 0:
		draw_arc(p-Vector2(0,h*.38),h*.47,-1.05,1.22,36,Color("7deeeac5"),3.6,true)
	if state.lamps > 0:
		var count := mini(state.lamps,Book.SPARK_EXTRA_LIMIT)
		for i in count:
			var a: float = i*TAU/count+g.clock*.83
			var d := p+Vector2(96*cos(a),33*sin(a)-100)
			draw_circle(d,14,Color("26f6ba44"))
			diamond(d,7,MINT,1.5)
			diamond(d,4,MILK,1.3)


func _show_effects() -> void:
	for e in effects:
		if e.left > e.life: continue
		var progress: float = 1.0-e.left/e.life
		var alpha := 1.0 - smoothstep(0.45,1,progress)
		var p: Vector2 = e.point
		var c := Color(e.color,alpha)
		match e.type:
			"ring":
				_ellipse(p,48+progress*84,12+progress*31,c,true)
			"ghost":
				var h := 292.0 if e.value in Foes.BOSSES or e.value == "ajiu" else 166.0
				_foe_sprite(e.value,p+Vector2(progress*30,progress*8),h,Color(1.7,0.95,0.53,1.0-progress))
			"num","text":
				var size_px := (44 if e.type == "num" else 25)
				var fall := 85.0*(1.0-pow(1.0-progress,2))
				txt(str(e.value),p.x-91,p.y-34-fall,size_px,c,182,MID,true,7)
			"cut":
				if not g.profile.data.motion: continue
				var from: Vector2 = e.value.origin
				var d := Vector2.from_angle(0.83+e.lane*1.74)
				var r := 40*(1.0-progress)
				if e.value.hero == "duo":
					draw_arc(p,119*progress,0,TAU,36,c,5*alpha+1,true)
				else:
					var now := from.lerp(p,minf(progress*4.5,1.0))
					draw_line(from.lerp(now,progress),now,c,3.5,true)
					draw_line(p-d*109,p+d*105,c,7.0*alpha+1,true)
					draw_line(p-d*78,p+d*78,Color(MILK,alpha),2.8,true)
				diamond(p,r*0.53,c,1.74)
				diamond(p,r*0.3,Color(MILK,alpha),2.0)
				for k in 9:
					var v := Vector2.from_angle(k*2.4)
					var at_pos := p+v*(12+progress*(68+k*7))
					draw_line(at_pos,at_pos+v*(16*alpha+1),c,2.5,true)
	# 避免后续斩击划过前一击的数字。
	for e in effects:
		if e.type!="damage": continue
		var progress: float = 1.0-e.left/e.life
		var alpha := 1.0-smoothstep(0.45,1,progress)
		var y: float = e.point.y-74-32*(1.0-pow(1.0-progress,2))
		txt(str(e.value.lost),e.point.x+27,y,41,Color(HONEY,alpha),112,MID,true,6)
		if e.value.hits>1:
			txt("%d 击" % e.value.hits,e.point.x+27,y+43,18,Color(MILK,alpha),112,MID,true,4)


func _hud() -> void:
	var live: bool = state.phase == "live"
	var heading := "行动中" if live else "战术暂停"
	band("第 %d 轮  ·  %s" % [state.round,heading],true)
	btn("lesson","战斗教学",Rect2(522,21,109,43),"mint" if s.step==0 and s.act==0 and state.round==1 else "ink",true,21)
	btn("status","状态",Rect2(1127,24,85,48))
	var bar := Rect2(613,66,374,6)
	draw_rect(bar,Color("09111fea"))
	var fill := bar
	fill.size.x *= (Battle.ROUND_TIME-state.elapsed)/Battle.ROUND_TIME
	draw_rect(fill,MINT if live else GOLD)
	var imminent := {}
	for foe in state.foes:
		if foe.intent.is_empty() or foe.intent.done: continue
		var aim: Dictionary = foe.intent
		var x: float = bar.end.x - bar.size.x*aim.time / Battle.ROUND_TIME
		var color := MINT if aim.id in Foes.SUPPORT else (LILAC if aim.id=="hook" else BRICK)
		if aim.id == "shock": color = GOLD
		diamond(Vector2(x,bar.get_center().y),6,color)
		if aim.has("follow"):
			diamond(Vector2(bar.end.x-bar.size.x*aim.follow.time/Battle.ROUND_TIME,bar.get_center().y),4,BRICK)
		if aim.id not in Foes.SUPPORT and (imminent.is_empty() or aim.time<imminent.time): imminent = aim
	txt("%.1f 秒" % (Battle.ROUND_TIME-state.elapsed),1003,52,20,MILK,90,LEFT,true,3)
	var warning := "暂无攻击"
	var tone := MINT
	if not imminent.is_empty():
		var left: float = maxf(0.0,imminent.time-state.elapsed)
		var locked: bool = left <= imminent.lock
		var cue := "已锁定" if locked else ("预判中" if imminent.lead > 0.0 else "追踪中")
		if imminent.id == "shock": cue = "全场"
		warning = "%s    %s    %.1f 秒" % [imminent.name,cue,left]
		tone = LILAC if imminent.id=="hook" else (Color("ff947c") if locked else HONEY)
	var source := b.shock_source()
	if not source.is_empty():
		_shock_warning(source.intent)
		if imminent.id != "shock":
			txt(warning,42,219,21,tone,330,LEFT,true,4)
		elif notice_left > 0:
			txt(toast,40,220,22,HONEY,368,LEFT,true,4)
	else:
		plaque(Rect2(39,113,297,44),Color("081320ec"),Color(tone,0.71),6)
		center(warning,Rect2(39,113,297,44),21,tone,true)
		if notice_left > 0:
			txt(toast,40,168,22,HONEY,400,LEFT,true,4)
	if combo_time > 0 and source.is_empty():
		txt(combo,39,218,30,GOLD,346,LEFT,true,5)
	_controls(live,source)


func _shock_warning(hit: Dictionary) -> void:
	var gap: int = maxi(0,hit.damage-state.armor)
	plaque(Rect2(39,108,331,105),Color("1d1011f5"),GOLD,9)
	txt("震场 %d    ·    全场    %.1f 秒" % [hit.damage,hit.time-state.elapsed],56,116,24,HONEY,297,LEFT,true)
	var guard := "护甲足够" if gap==0 else "还差 %d 甲" % gap
	txt("走位和闪避无效    %s" % guard,56,161,21,MILK,296,LEFT,true)


func _controls(live: bool, source: Dictionary, drill := false) -> void:
	shade(Rect2(0,545,1600,240),Color("060b1600"),Color("060d1bf5"))
	draw_rect(Rect2(0,785,1600,115),Color("060d1bfb"))
	var energy := Vector2(116,740)
	draw_circle(energy,60,Color("081222ec"))
	draw_circle(energy,55,Color("372b2c"))
	draw_circle(energy,57,GOLD,false,2.3,true)
	draw_arc(energy,64,-2.9,0.1,36,Color("a57850"),1.3,true)
	draw_arc(energy,64,0.23,3.13,36,Color("a57850"),1.3,true)
	center(str(state.energy),Rect2(61,688,110,66),49,HONEY,true)
	center("能量",Rect2(61,751,110,32),18,GOLD,true)
	if not drill:
		var limit := b.aid_limit()
		var label := "求援   Q   × %d" % b.aid_left() if limit.is_empty() else limit
		var lethal: bool = not source.is_empty() and source.intent.damage>=state.hp+state.armor
		btn("aid",label,AID_BUTTON,"gold" if lethal else "mint",limit.is_empty() and not breaking,21)
		var cycle_label := "本轮可重洗 1 次" if state.can_shuffle else "本轮重洗已用"
		center(cycle_label,Rect2(22,800,192,38),18,MINT if state.can_shuffle else SILVER)
		btn("draw","抽 %d" % state.deck.size(),Rect2(23,839,82,43),"bare",true,19)
		btn("discard","弃 %d" % state.discard.size(),Rect2(120,839,82,43),"bare",true,19)
	if not source.is_empty():
		var reason := b.break_reason()
		var choice := "取消破招   X" if breaking else "破招   X   ·   %d 能量" % Battle.BREAK_COST
		btn("break",reason if not reason.is_empty() else choice,Rect2(1357,622,222,54),"danger" if breaking else "mint",reason.is_empty(),21)
	elif b.can_end_round() and not drill:
		btn("end_round","结束本轮    F",Rect2(1368,627,205,48),"ink",true,20)
	var control := "暂停出牌" if live else ("继续行动" if state.elapsed > 0.0 else "开始行动")
	if breaking:
		center("弃 1 张攻击牌",Rect2(1358,690,221,54),25,HONEY,true)
		center("右键或 Esc 取消",Rect2(1358,744,221,42),20,MILK)
		return
	btn("playtime",control,Rect2(1368,690,205,68),"mint" if live else "gold",true,26)
	center("右键  /  回车",Rect2(1360,759,216,36),20,MILK)
	var limit := b.dodge_limit()
	var dodge := "空格闪避   −%d 能量" % Battle.DODGE_COST if limit.is_empty() else limit
	var cost := "下轮禁闪，少抽 1 张"
	var color := MINT if limit.is_empty() else SILVER
	if state.fatigued:
		color = BRICK
		cost = "回风叶已补牌 · 下轮恢复" if state.leaf_saved else "少抽 1 张 · 下轮恢复"
	elif state.dashes>0:
		color = BRICK
		if state.leaf_saved: cost = "下轮禁闪 · 回风叶补牌"
	elif not limit.is_empty():
		cost = "震场无法闪避" if not source.is_empty() else ""
	center(dodge,Rect2(1350,795,234,32),21,color,true)
	center(cost,Rect2(1350,826,234,30),18,HONEY if color!=SILVER else SILVER)
	var auto_power := (6 if b.has("jade_eye") else 4) + (4 if b.has("arrow") else 0)
	var auto := "普攻已出手" if state.auto else ("普攻全体 %d" if b.has("jade_eye") else "行动后普攻 %d") % auto_power
	if state.acted == 0: auto = "普攻未激活"
	center(auto,Rect2(1352,858,230,30),18,SILVER)


func _prepare_preview() -> void:
	var hover := -1
	if b.active():
		for i in state.hand.size():
			if hot("card/"+str(i)):
				hover = i
				break
	if hover<0:
		preview = {}
	elif hover!=preview_index:
		preview = {"reason":b.break_reason(hover)} if breaking else b.preview(hover)
	preview_index = hover


func _hand() -> void:
	var count: int = state.hand.size()
	var step := minf(201.0,1120.0/maxi(1,count))
	var width := minf(190.0,step-9.0)
	var offset := 789.0 - step*count*0.5
	var hover := preview_index
	for i in count:
		var key := "card/"+str(i)
		if i==hover: continue
		var r := Rect2(offset+step*i,662,width,218)
		card(state.hand[i],r,key,_card_reason(i).is_empty(),false,i+1)
	if hover >= 0:
		var full := maxf(195.0,width+6)
		var x := clampf(offset+step*hover-(full-width)*0.5,215,1347-full)
		var r := Rect2(x,628,full,253)
		card(state.hand[hover],r,"card/"+str(hover),_card_reason(hover).is_empty(),true,hover+1)
		_preview_line()
	else:
		if count == 0: center("手牌已用完",Rect2(375,722,850,90),26,SILVER)
		if aid_time>0 and state.phase=="plan" and not breaking and tooltip_id.is_empty():
			_aid_banner()
		elif breaking:
			_card_cue("弃牌不生效    ·    消耗 %d 能量" % Battle.BREAK_COST,BRICK)
		elif not b.shock_source().is_empty() and b.break_reason().is_empty():
			_card_cue("破招需弃 1 张攻击牌    ·    每战限 1 次",HONEY)


func _card_reason(index: int) -> String:
	return b.break_reason(index) if breaking else b.blocked_reason(index)


func _damage_text(damage: int, overkill: int) -> String:
	if overkill>0: return "扣血 %d  ·  溢出 %d" % [damage-overkill,overkill]
	return "%d 伤害" % damage


func aid_effects(result: Dictionary) -> String:
	var parts := PackedStringArray()
	if result.damage: parts.append(_damage_text(result.damage,result.overkill))
	if result.blocked: parts.append("破甲 %d" % result.blocked)
	if result.armor: parts.append("护甲 +%d" % result.armor)
	if result.lines: parts.append("目标缠线 +%d" % result.lines)
	if result.lamps: parts.append("灯火 +%d" % result.lamps)
	if result.chime: parts.append("钟鸣 %+d" % result.chime)
	if result.draw: parts.append("抽 %d 张" % result.draw)
	elif result.card=="light": parts.append("未抽到牌")
	if result.card=="echo": parts.append("本轮下张攻击再打一次")
	if result.card=="parry": parts.append("本轮出过牌可反弹")
	return "  ·  ".join(parts)


func aid_box() -> Rect2:
	# 状态图标跟着镜头缩放后的脚点走。先在手牌上方横移，实在放不下再移到上方。
	var box := Rect2(429,537,742,108)
	var marks_box: Rect2 = areas["mark/armor"]
	for key in areas:
		if key.begins_with("mark/"): marks_box = marks_box.merge(areas[key])
	marks_box = marks_box.grow_individual(16,70,16,10)
	if box.intersects(marks_box):
		var x := marks_box.end.x if state.pos.x<800 else marks_box.position.x-box.size.x
		box.position = Vector2(x,537) if x>=222 and x+box.size.x<=1340 else Vector2(429,141)
	return box


func _aid_banner() -> void:
	var result: Dictionary = state.aid_result
	var hero: Dictionary = Book.HEROES[result.hero]
	var data := Book.read(result.card)
	var box := aid_box()
	var x := box.position.x
	var y := box.position.y
	var tint := Color(hero.color).lightened(0.36)
	plaque(box,Color("081321f8"),tint,14,1.8)
	var art := Rect2(x+12,y+10,180,88)
	var shape := clipped(art,8)
	_card_texture("cards_"+result.hero,data.art%10,Vector2i(3,4),shape,art,Color.WHITE,6)
	stroke(shape,tint,1.2)
	txt("%s  ·  %s" % [hero.name,data.name],x+211,y+12,28,tint,277,LEFT,true)
	txt("消耗 %d    余 %d 能量" % [result.cost,state.energy],x+475,y+19,21,HONEY,234,END,true)
	txt(aid_effects(result),x+212,y+57,23,MILK,499,LEFT,true)


func _preview_line() -> void:
	var parts := PackedStringArray()
	var danger: bool = not preview.reason.is_empty()
	if danger:
		parts.append(preview.reason)
	elif breaking:
		parts.append("弃掉「%s」打断震场   ·   不造成伤害   ·   剩 %d 能量" % [Book.read(state.hand[preview_index]).name,state.energy-Battle.BREAK_COST])
	else:
		if preview.absorbed > 0: parts.append("破甲 %d" % preview.absorbed)
		if preview.lost>0:
			parts.append(("合计扣血 %d" if preview.targets.size()>1 else "扣血 %d") % preview.lost)
		if preview.damage>preview.lost: parts.append("溢出 %d" % (preview.damage-preview.lost))
		if preview.kills.size()==1: parts.append("击杀 " + preview.kills[0])
		elif preview.kills.size()>1: parts.append("击杀 %d 名" % preview.kills.size())
		if not preview.dead and preview.lines != b.target().lines: parts.append("缠线 %d" % preview.lines)
		if preview.lamps != state.lamps: parts.append("灯 %d" % preview.lamps)
		if preview.chime != state.chime: parts.append("钟鸣 %d" % preview.chime)
		if preview.armor > 0: parts.append("护甲 +%d" % preview.armor)
		if preview.armor < 0: parts.append("消耗 %d 护甲" % -preview.armor)
		if not preview["return"].is_empty(): parts.append("取回 " + preview["return"])
		var drawn: int = preview.drawn - int(not preview["return"].is_empty())
		if preview.lotus:
			drawn -= 1
			parts.append("并蒂莲抽 1 张")
		if drawn > 0: parts.append("抽 %d 张" % drawn)
		if preview.exhausted: parts.append("重洗已用尽")
		if preview.echoes > 0: parts.append("额外打 %d 次" % preview.echoes)
		var source := b.shock_source()
		if not source.is_empty():
			if preview.stops_shock: parts.append("震场取消")
			else:
				var remaining: int = maxi(0,source.intent.damage-state.armor-preview.armor)
				parts.append("震场还差 %d 甲" % remaining if remaining else "能挡下震场")
		parts.append("剩 %d 能量" % preview.energy)
	_card_cue("   ·   ".join(parts),BRICK if danger else HONEY)


func _card_cue(text: String, tint: Color) -> void:
	var w := clampf(bold.get_string_size(text,LEFT,-1,23).x+60,285,935)
	var y := 514 if state.pos.y >= 544 else 560
	plaque(Rect2(800-w*.5,y,w,52),Color("081321f4"),tint,9)
	center(text,Rect2(812-w*.5,y,w-24,52),23,tint,true)


func _closing(special: bool) -> void:
	var won: bool = state.phase == "win"
	var assisted: bool = state.aid_result.get("finished",false)
	if special and ending_max - ending > 0.32:
		shade(FULL,Color("09132850"),Color("030918e9"))
		var h := 234.0
		var actor: String = state.aid_result.hero if assisted else state.hero
		var sheet: String = "cards_" + actor
		tile(sheet,10,3,4,Rect2(15,274,563,h),Color.WHITE,7)
		shade(Rect2(358,274,255,h),Color("07102100"),INK,true)
		draw_rect(Rect2(596,274,1020,h),INK)
		for y in [273,508]:
			draw_line(Vector2(0,y),Vector2(1600,y),GOLD,3)
		var title := "战斗胜利"
		var summary := "本轮  " + _damage_text(state.round_hit,state.round_overkill)
		if assisted:
			title = "%s来援  ·  %s" % [Book.HEROES[actor].name,Book.read(state.aid_result.card).name]
			summary = "花费 %d 能量    ·    " % state.aid_result.cost + _damage_text(state.aid_result.damage,state.aid_result.overkill)
		txt(title,675,306,53,HONEY,715,LEFT,true)
		txt(summary,680,400,38,MILK,743,LEFT,true)
		emblem(Vector2(1453,387),3.1,GOLD)
	elif not special:
		txt("战斗胜利" if won else "战败",300,527,61,HONEY if won else BRICK,1000,MID,true,7)
		if won and assisted:
			var a: Dictionary = state.aid_result
			txt("%s来援  ·  %s    消耗 %d 能量    %s" % [Book.HEROES[a.hero].name,Book.read(a.card).name,a.cost,_damage_text(a.damage,a.overkill)],300,636,28,MILK,1000,MID,true,4)
	txt("点击跳过",1311,820,21,MILK,235,END,false,3)
