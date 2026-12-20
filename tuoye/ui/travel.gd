extends "res://ui/ink.gd"
## 路径坐标沿着原画栈道布置，路标只指向本次可选的地点。
const FEET := {
	"start":Vector2(347,697),"nest":Vector2(626,534),"shop":Vector2(530,731),
	"theatre":Vector2(495,184),"forge":Vector2(730,603),"cross":Vector2(866,603),
	"shrine":Vector2(960,440),"camp":Vector2(1045,646),"gate":Vector2(1244,468),
	"risk":Vector2(1244,468),"boss":Vector2(1337,378),
}
const SPOTS := {
	"start":Vector2(394,626),"nest":Vector2(482,475),"shop":Vector2(586,691),
	"theatre":Vector2(510,132),"forge":Vector2(797,539),"cross":Vector2(860,598),
	"shrine":Vector2(986,379),"camp":Vector2(1090,595),"gate":Vector2(1241,459),
	"risk":Vector2(1241,459),"boss":Vector2(1378,264),
}
var walking := PackedVector2Array()
var walked := 0.0
var distance := 0.0
var walking_to := -1
var layout: Array = []


func paint() -> void:
	if g.in_menu:
		_title()
	elif s.phase == "passage":
		_passage()
	else:
		_map()


func _title() -> void:
	var id: String = LEADS[g.lead]
	var hero: Dictionary = Book.HEROES[id]
	var accent := Color(hero.color)
	var drift := 12*sin(float(g.clock)*0.14)
	picture("map_" + Journey.WORLDS[g.first],Rect2(-248+drift,-25,1810,1018),Color("7d8599"))
	shade(FULL,Color("07101bed"),Color("09152790"),true)
	shade(Rect2(0,335,1600,565),Color("07102100"),Color("040b15ee"))
	var edge := 27.0 * float(g.arrive)
	var right := PackedVector2Array([Vector2(836+edge,0),Vector2(1600,0),Vector2(1600,900),Vector2(634+edge,900)])
	poly_image(id,Rect2(613+edge,-8,1008,1260),right)
	draw_line(right[0],right[3],accent,16,true)
	draw_line(right[0] - Vector2(15,0),right[3] - Vector2(15,0),HONEY,2,true)
	for i in 7:
		var p := right[0].lerp(right[3],0.47+i*0.025)
		draw_line(p-Vector2(24,2),p+Vector2(9,-9),Color(HONEY,0.85-i*0.085),4,true)
	shade(Rect2(0,734,1600,166),Color("050e1b00"),Color("050e1b7d"))
	fireflies(32)
	picture("title",Rect2(66,35,498,195))
	txt("挑 选 旅 人",78,258,22,GOLD,172,LEFT,true)
	draw_line(Vector2(239,275),Vector2(628,275),Color("917c5f"),1.4)
	diamond(Vector2(630,275),4,GOLD)
	for i in LEADS.size():
		var selected: bool = g.lead == i
		var key := "lead/"+str(i)
		var lifted := 7 if selected or hot(key) else 0
		var r := Rect2(76+i*187,312-lifted,169,117)
		var color := HONEY if selected or hot(key) else Color("838b98")
		face(LEADS[i],r,Color.WHITE if selected or hot(key) else Color("bcc0c4"))
		shade(Rect2(r.position.x,r.end.y-55,169,55),Color("06081600"),Color("030611f4"))
		draw_rect(r,color,false,3 if selected or hot(key) else 1.3)
		txt(Book.HEROES[LEADS[i]].name,r.position.x+10,r.end.y-37,23,MILK,130,LEFT,true,4)
		if selected: diamond(Vector2(r.get_center().x,r.end.y+1),7,HONEY)
		area(key,r)
	var length: float = bold.get_string_size(hero.name,LEFT,-1,64).x
	txt(hero.name,75,458,64,MILK,230,LEFT,true)
	txt(hero.title,89+length,494,25,HONEY,180,LEFT,true)
	var hp_x := 285+length
	heart(Vector2(hp_x,511),13)
	txt(str(hero.hp),hp_x+23,492,27,MILK,80,LEFT,true)
	txt(hero.style,75,554,22,accent.lightened(0.36),230,LEFT,true)
	lines(hero.rule,Rect2(75,599,519,72),24,MILK,10)
	btn("first","首站   " + Journey.PLACES[Journey.WORLDS[g.first]][0] + "    〉",Rect2(75,710,265,56),"ink")
	var starter := "起始牌组"
	if id in g.profile.data.wins: starter = "起始牌组  " + ("二" if g.alt else "一")
	btn("starter",starter,Rect2(355,710,161,56),"ink")
	if id in g.profile.data.wins:
		btn("alt","切换",Rect2(526,710,83,56),"mint" if g.alt else "ink")
	if g.profile.data.run.is_empty():
		btn("new","启    程     〉",Rect2(70,789,314,76),"gold",true,31)
		btn("help","玩法说明",Rect2(399,800,144,55),"bare")
	else:
		btn("resume","继续旅程   〉",Rect2(69,789,242,76),"gold",true,28)
		btn("new","新旅程",Rect2(326,800,125,55))
		btn("help","说明",Rect2(465,800,94,55),"bare")
	btn("pause","设置",Rect2(1471,30,91,50))


func route_points(key: String) -> PackedVector2Array:
	var origin: String = "start" if s.route.is_empty() else s.route.back()
	var path := PackedVector2Array([FEET[origin]])
	match key:
		"nest": path.append_array([Vector2(370,655),Vector2(469,521),Vector2(560,516)])
		"shop": path.append_array([Vector2(390,664),Vector2(468,709)])
		"theatre": path.append_array([Vector2(675,487),Vector2(610,340)])
		"forge":
			if origin == "shop":
				path.append_array([Vector2(585,756),Vector2(657,712)])
		"cross":
			if origin == "theatre":
				path.append_array([Vector2(610,340),Vector2(675,487),Vector2(649,538),FEET.forge])
			path.append(Vector2(787,634))
		"shrine": path.append_array([Vector2(891,537),Vector2(875,495)])
		"camp": path.append(Vector2(980,643))
		"gate","risk":
			if origin == "camp":
				path.append_array([Vector2(1127,663),Vector2(1190,611)])
			else:
				path.append_array([Vector2(1020,415),Vector2(1160,469)])
	if key != origin: path.append(FEET[key])
	return path


func walk(index: int) -> void:
	s = j.s
	walking_to = index
	walking = route_points(j.choices()[index].id)
	distance = 0.0
	walked = 0.0
	for i in range(1,walking.size()):
		distance += walking[i-1].distance_to(walking[i])


func advance(dt: float) -> void:
	if walking_to == -1: return
	walked += dt * maxf(480,distance/1.15)
	if walked >= distance or not g.profile.data.motion:
		var choice := walking_to
		walking_to = -1
		if j.travel(choice):
			g.changed()


func _position_on(path: PackedVector2Array, path_length: float) -> Vector2:
	for i in range(1,path.size()):
		var length := path[i-1].distance_to(path[i])
		if path_length < length: return path[i-1].lerp(path[i],path_length/length)
		path_length -= length
	return path[path.size()-1]


func _trail(path: PackedVector2Array) -> void:
	for i in range(1,path.size()):
		var direction := path[i] - path[i-1]
		var count := maxi(1,roundi(direction.length()/57.0))
		var d := direction.normalized()
		for k in count:
			var progress: float = (k+0.5+0.1*sin(g.clock*3.5)) / count
			var c := path[i-1]+direction*progress
			var pts := PackedVector2Array([c-d*4+d.orthogonal()*6,c+d*2,c-d*4-d.orthogonal()*6])
			draw_polyline(pts,Color("11262299"),6,true)
			draw_polyline(pts,MINT,3.3,true)


func _walker(p: Vector2, moving: bool) -> void:
	var h := lerpf(88,137,p.y/810.0)
	var actor := Rect2(p.x-h*0.5,p.y-h,h,h)
	draw_set_transform(p,0,Vector2(1,0.28))
	for i in 4: draw_circle(Vector2.ZERO,32-i*5,Color("130f2050"))
	draw_set_transform(Vector2.ZERO)
	if not moving and s.hero == "fei":
		picture("traveler",actor)
	else:
		var frame := 0
		if moving:
			frame = 1 + int(walked/36.0)%2
			var dir := _position_on(walking,walked+1)-p
			if dir.x < 0:
				actor.size.x = -h
		actor.position.y += h*0.09
		tile("pose_"+s.hero,frame,3,2,actor)
	var tip := p-Vector2(0,h+9.0+sin(g.clock*3.0)*4)
	diamond(tip,8,INK,1.4)
	diamond(tip,5,HONEY,1.4)


func _map() -> void:
	layout = j.choices()
	if layout.is_empty(): return
	var selected: int = clampi(g.choice,0,layout.size()-1)
	var route: Dictionary = layout[selected]
	var point: Vector2 = FEET["start" if s.route.is_empty() else s.route.back()]
	var lean := Vector2.ZERO
	var zoom := 1.0
	if walking_to >= 0: point = _position_on(walking,walked)
	if g.profile.data.motion:
		var t: float = g.clock
		var stride := sin(t*1.48) if s.world in [0,1,2] else sin(t*0.91)
		# 镜头与人物沿同一条路前进，文字和按钮留在屏幕坐标。
		var follow := sin(PI*clampf(walked/maxf(1.0,distance),0,1)) if walking_to>=0 else 0.0
		zoom += 0.017 + 0.16*follow
		var anchor := Vector2(800,450).lerp(point,follow)
		lean = anchor*(1-zoom) + Vector2(sin(t*0.72)*7,stride*4.6)
	draw_set_transform(lean,0,Vector2(zoom,zoom))
	picture("map_"+Journey.WORLDS[s.world],FULL)
	if g.profile.data.motion: _weather()
	if walking_to < 0: _trail(route_points(route.id))
	_walker(point,walking_to >= 0)
	draw_set_transform(Vector2.ZERO)
	shade(Rect2(0,0,1600,154),Color("020c19b8"),Color("02111b00"))
	shade(Rect2(0,738,1600,162),Color("06122400"),Color("060e1afa"))
	band()
	if walking_to >= 0: return
	btn("route","行程",Rect2(1127,24,85,48))
	txt(j.place()[0],45,125,43,MILK,345,LEFT,true,5)
	txt("%s   /   第 %d 站，共 7 站" % [CHAPTERS[s.act],s.step+1],47,193,21,HONEY,352,LEFT,true,4)
	for i in layout.size():
		var c: Dictionary = layout[i]
		if c.id == "risk": continue
		var pos: Vector2 = SPOTS[c.id] * zoom + lean
		var id := "point/"+str(i)
		var box := Rect2(pos.x-92,pos.y-91,184,146)
		area(id,box)
		var bright: bool = selected == i or s.step == 5
		var over := bright or hot(id)
		var accent := MINT if over else HONEY
		var label: String = route.title if s.step == 5 else c.title
		var label_box := Rect2(pos.x-84,pos.y-87,168,42)
		if c.id == "theatre": label_box.position.y = 73
		if c.id == "start": label_box.position.x -= 171
		if c.id == "nest": label_box.position.x += 76
		plaque(label_box,Color("08252bee") if bright else Color("07101cf0"),accent,7,2 if over else 1.2)
		center(label,label_box,22,accent,true)
		var point_x := clampf(pos.x,label_box.position.x+20,label_box.end.x-20)
		var tip := Vector2(point_x,label_box.end.y+9+3*sin(g.clock*3.2))
		draw_colored_polygon(PackedVector2Array([tip-Vector2(10,3),tip+Vector2(10,-3),tip+Vector2(0,9)]),accent)
		areas[id] = box.merge(label_box)
	var panel := Rect2(43,303,414,161)
	if route.type == "battle": panel.size.y = 195
	plaque(panel,Color("06111bef"),GOLD,15.0)
	diamond(panel.position+Vector2(23,33),5,MINT)
	txt(route.title,84,316,29,MILK,252,LEFT,true)
	txt({"copy":"复制","shop":"商店","upgrade":"强化","guest":"旅人","rest":"休息"}.get(route.type,
		{"normal":"遭遇","elite":"精英","boss":"首领"}[route.tier]),337,323,20,MINT,88,END,true)
	draw_line(Vector2(66,365),Vector2(433,365),Color("846d4d"))
	txt(route.gain,65,377,21,MILK,373)
	txt(route.cost,65,413,20,GOLD,373)
	if route.type == "battle":
		var enemies := PackedStringArray()
		for enemy in route.enemies: enemies.append(Foes.MONSTERS[enemy][0])
		txt("  ·  ".join(enemies),65,450,20,Color("ffaf91"),373)
	txt(s.last if not s.last.is_empty() else j.place()[7],45,826,23,MILK,657,LEFT,true,4)
	if s.step == Journey.STOPS-1:
		if s.reserved.is_empty():
			btn("reserve","指定起手牌   %d 金" % Journey.RESERVE_COST,Rect2(802,805,298,61),"ink",s.gold>=Journey.RESERVE_COST)
		else:
			txt("已选   "+Book.read(s.reserved).name,780,819,23,MINT,309,END,true,4)
	var x := 1332-layout.size()*183
	for i in layout.size():
		btn("choose/"+str(i),layout[i].title,Rect2(x+i*183,804,168,62),"mint" if selected == i else "ink")
	btn("travel","前 往    〉" if route.type != "battle" else "迎 战    〉",Rect2(1341,800,212,70),"gold",true,26)


func _passage() -> void:
	var first: int = (s.act+1)*2
	picture("map_"+Journey.WORLDS[s.world],FULL,Color("434050"))
	shade(FULL,Color("070c1cc7"),Color("07101bf2"))
	band()
	fireflies(44)
	txt("下一程，搭哪一只巨兽？",300,96,50,MILK,1000,MID,true)
	txt("换乘时已恢复最多 15 生命。牌组、装备和金币一起带走。",260,176,23,HONEY,1080,MID)
	for i in 2:
		var id := "sail/"+str(first+i)
		var world: String = Journey.WORLDS[first+i]
		var p: Array = Journey.PLACES[world]
		var r := Rect2(90+736*i,247-(10 if hot(id) else 0),684,521)
		plaque(r.grow(3),INK,GOLD if hot(id) else HAIR,5,2)
		picture("map_"+world,Rect2(r.position,Vector2(684,385)))
		shade(Rect2(r.position+Vector2(0,228),Vector2(684,158)),Color("09132000"),INK)
		txt(p[0],r.position.x+27,r.position.y+312,38,MILK,355,LEFT,true)
		txt("首领   "+Foes.MONSTERS[Foes.BOSSES[first+i]][0],r.position.x+358,r.position.y+332,23,GOLD,298,END)
		txt(p[7],r.position.x+26,r.position.y+398,21,SILVER,634)
		txt(Foes.TIPS[Foes.BOSSES[first+i]],r.position.x+26,r.position.y+442,23,MINT,634,LEFT,true)
		area(id,r)
		btn("board/"+str(first+i),"登 乘    〉",Rect2(r.get_center().x-103,r.end.y-19,206,65),"gold",true,25)


# 近处的纸叶、雪和气泡掠过栈道，远处的粒子移动得更慢。
func _weather() -> void:
	var t: float = g.clock
	var world: String = Journey.WORLDS[s.world]
	var colors := [Color("e65423"),Color("ffb746"),Color("f9faff"),MINT,Color("b7ed68"),Color("ffc6f8")]
	var col: Color = colors[s.world]
	var n := 42 if world=="tortoise" else 21
	for i in n:
		var z := (i%7+1)/7.0
		var a := i*2.7+t*(1.1+0.8*z)
		var x := fposmod(1798.0-i*457.0-(48.0+68.0*z)*t,1740.0)-70
		var y := fposmod(i*121.0+t*(13.0+42.0*z),972.0)-32
		var p := Vector2(x+cos(a)*17,y+sin(a)*22)
		var ink := Color(col,0.22+0.43*z)
		match world:
			"deer","centipede","butterfly":
				var leaf := Vector2.from_angle(0.83*sin(a)+0.32)*(3.0+z*10)
				var side := leaf.orthogonal()*absf(0.25+0.13*cos(2.4*a))
				draw_colored_polygon(PackedVector2Array([p-leaf,p+side,p+leaf,p-side]),ink)
				draw_line(p-leaf,p+leaf*0.3,Color(HONEY,0.48*z),1,true)
			"tortoise":
				draw_circle(p,1.2+z*2.2,ink,true,-1.0,true)
				draw_line(p,p+Vector2(8,-4)*z,Color(col,0.32*z),1.6,true)
			"whale":
				p = Vector2(800+(1 if i%2==0 else -1)*(501+fposmod(79*i,319))+cos(a)*17,
					926-fposmod(233*i+t*(18+z*49),968))
				draw_circle(p,z*7+2,Color(MINT,0.24),false,1.2,true)
				draw_arc(p,z*6+1,-2.2,-0.7,9,Color(MILK,0.62*z),1.7,true)
			"snake":
				diamond(Vector2(x,900-y),z*3+1,ink,1.76)
	for light in [Vector2(796,562),Vector2(1099,624),Vector2(971,395)]:
		var pulse := 0.8+0.17*sin(7.5*t+light.x)
		for i in 5:
			draw_circle(light,(16.0+i*11)*pulse,Color(MINT if light.y<400 else GOLD,0.035*pulse))
	fireflies(19,MINT if world in ["whale","snake"] else GOLD)
