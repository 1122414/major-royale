extends "res://ui/ink.gd"
## 路径坐标沿着原画栈道布置，路标只指向本次可选的地点。
var roads := preload("res://ui/roads.gd").new()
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
	diamond(Vector2(78,275),4,GOLD)
	draw_line(Vector2(78,275),Vector2(628,275),Color("917c5f"),1.4)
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
	var rank: int = g.profile.data.level
	btn("ascent","进阶  %02d    ·    %s    〉" % [rank,Journey.Ascent.RULES[rank][0]],Rect2(358,531,254,53),"mint" if rank>0 else "ink")
	lines(hero.rule,Rect2(75,594,548,72),24,MILK,10)
	btn("first","首站   " + Journey.PLACES[Journey.WORLDS[g.first]][0] + "    〉",Rect2(75,710,265,56),"ink")
	var starter := "起始牌组"
	if id in g.profile.data.wins: starter = "起始牌组  " + ("二" if g.alt else "一")
	btn("starter",starter,Rect2(355,710,161,56),"ink")
	if id in g.profile.data.wins:
		btn("alt","切换",Rect2(526,710,83,56),"mint" if g.alt else "ink")
	if g.profile.data.run.is_empty():
		btn("new","启程    〉",Rect2(70,789,314,76),"gold",true,31)
		btn("help","玩法说明",Rect2(399,800,144,55),"bare")
	else:
		var saved: Dictionary = g.profile.data.run
		var destination: String = Journey.PLACES[Journey.WORLDS[saved.world]][0]
		txt("存档   %s    ·    进阶 %d    ·    %s   %02d / %02d" % [Book.HEROES[saved.hero].name,saved.level,destination,mini(saved.step+1,saved.plan.size()),saved.plan.size()],76,668,20,MINT,537,LEFT,true,3)
		btn("resume","继续旅程   〉",Rect2(69,789,242,76),"gold",true,28)
		btn("new","新旅程",Rect2(326,800,125,55))
		btn("help","说明",Rect2(465,800,94,55),"bare")
	btn("lesson","战斗教学",Rect2(1134,30,153,50),"mint",true,21)
	btn("history","旅程记录",Rect2(1302,30,153,50))
	btn("pause","设置",Rect2(1471,30,91,50))
	txt("v"+str(ProjectSettings.get_setting("application/config/version")),1397,843,18,SILVER,158,END,true,3)


func route_points(key: String) -> PackedVector2Array:
	return roads.route(s,key)


func walk(index: int) -> void:
	s = j.s
	if index<0 or index>=j.choices().size(): return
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


const BADGES := {
	"start":"战","nest":"守","shop":"市","flank":"金","theatre":"影","forge":"锻","cross":"战","cache":"宝",
	"shrine":"伴","camp":"营","gate":"战","risk":"险","local":"奇","boss":"王",
	"patrol":"哨","convoy":"镖","coins":"金","spring":"茶",
}


func badge(id: String) -> String:
	return BADGES.get(id,"遇")


func _pin_color(id: String) -> Color:
	if Journey.Tales.DATA.has(id): return LILAC
	if id in ["spring","coins"]: return MINT
	if id in ["local","cache","theatre"]: return LILAC
	if id in ["risk","boss"]: return Color("ffa077")
	if id in ["forge","shop","camp","shrine"]: return MINT
	return HONEY


func _distant_stops() -> void:
	# 小旗只标路口，当前可达的建筑展开名称，打开行程后再列出每一站的取舍。
	for i in range(s.step+1,j.total_steps()):
		if j.total_steps()==Journey.STOPS and i>s.step+1 and i<j.total_steps()-1: continue
		for id in s.plan[i]:
			if i==s.step+1 and not layout.any(func(c): return Journey.Itinerary.linked(s.plan,i,c.id,id)): continue
			if id=="theatre" and ("shop" in s.route or "flank" in s.route): continue
			var p := roads.position(s,i,id)
			var tint := _pin_color(id)
			var alpha := 0.98 if i == s.step+1 or id=="boss" else 0.77
			draw_line(p,p-Vector2(0,47),Color("2f211b"),4.5,true)
			draw_line(p,p-Vector2(0,47),Color(tint,alpha),1.7,true)
			var shape := PackedVector2Array([p+Vector2(-1,-44),p+Vector2(32,-44),p+Vector2(28,-28),p+Vector2(32,-12),p+Vector2(-1,-16)])
			draw_colored_polygon(shape,Color(INK,alpha))
			stroke(shape,Color(tint,alpha),1.1)
			txt(badge(id),p.x+2,p.y-42,18,Color(tint,alpha),23,MID,true)
			diamond(p,3.4,Color(tint,alpha))


func _label_box(at_pos: Vector2, used: Array) -> Rect2:
	var best := Rect2()
	var best_cost := INF
	var candidates := [Vector2(-103,-105),Vector2(69,-49),Vector2(-275,-49),
		Vector2(-103,53),Vector2(55,-140),Vector2(-261,-140),Vector2(-103,-201),Vector2(62,37),Vector2(-268,37)]
	for delta in candidates:
		var base: Vector2 = at_pos+delta
		var r := Rect2(clampf(base.x,17,1377),clampf(base.y,106,695),206,50)
		var cost := r.get_center().distance_to(at_pos)
		for other in used:
			cost += r.grow(6).intersection(other).get_area()
		if cost < best_cost:
			best = r
			best_cost = cost
	if used.any(func(r): return best.grow(5).intersects(r)):
		# 密集栈道上常规的九种摆法有时都会盖住角色。只在冲突时找最近的空地。
		best_cost = INF
		for x in range(-3,4):
			for y in range(-5,6):
				var rect := Rect2(clampf(at_pos.x-103+x*89,17,1377),clampf(at_pos.y-25+y*61,106,695),206,50)
				var d := at_pos.distance_squared_to(rect.get_center())
				if d>=best_cost or used.any(func(r): return rect.grow(5).intersects(r)): continue
				best = rect
				best_cost = d
	return best


func _signs(selected: int, lean: Vector2, zoom: float, feet: Vector2) -> void:
	var used := [Rect2(feet-Vector2(62,146),Vector2(124,153))]
	if not s.last.is_empty(): used.append(Rect2(40,98,474,39))
	for c in layout:
		var foot := roads.position(s,s.step,c.id)*zoom + lean
		used.append(Rect2(foot-Vector2(33,28),Vector2(66,56)))
	for i in layout.size():
		var c: Dictionary = layout[i]
		var pos := roads.position(s,s.step,c.id)*zoom + lean
		var key := "point/"+str(i)
		var bright := selected == i
		var over := bright or hot(key) or hot("pin/"+str(i))
		var accent := MINT if over else _pin_color(c.id)
		var box := _label_box(pos,used)
		used.append(box)
		var end := Vector2(clampf(pos.x,box.position.x+6,box.end.x-6),clampf(pos.y,box.position.y,box.end.y))
		draw_line(end,pos,INK,4.5,true)
		draw_line(end,pos,accent,2,true)
		var pulse: float = 1.5*sin(g.clock*3.1)
		diamond(pos,12+pulse,INK,0.62)
		diamond(pos,9+pulse,accent,0.62)
		diamond(pos,4,INK,0.62)
		plaque(box,Color("0c302fee") if bright else Color("081423f5"),accent,8,2.4 if over else 1.3)
		var stamp := Rect2(box.position+Vector2(8,7),Vector2(36,36))
		draw_colored_polygon(clipped(stamp,4),accent)
		center(badge(c.id),stamp,22,INK,true)
		center(c.title,Rect2(box.position+Vector2(47,0),Vector2(151,50)),23,MILK,true)
		area(key,box)
		area("pin/"+str(i),Rect2(pos-Vector2(33,28),Vector2(66,56)))


func _map() -> void:
	layout = j.choices()
	if layout.is_empty(): return
	var selected: int = clampi(g.choice,0,layout.size()-1)
	var route: Dictionary = layout[selected]
	var point := roads.position(s,0,"start") if s.route.is_empty() else roads.position(s,s.step-1,s.route.back())
	var lean := Vector2.ZERO
	var zoom := 1.0
	if walking_to >= 0: point = _position_on(walking,walked)
	if g.profile.data.motion:
		var t: float = g.clock
		var stride := sin(t*1.48) if s.world in [0,1,2] else sin(t*0.91)
		var follow := sin(PI*clampf(walked/maxf(1.0,distance),0,1)) if walking_to>=0 else 0.0
		zoom += 0.017 + 0.16*follow
		var anchor := Vector2(800,450).lerp(point,follow)
		lean = anchor*(1-zoom) + Vector2(sin(t*0.72)*7,stride*4.6)
	draw_set_transform(lean,0,Vector2(zoom,zoom))
	picture("map_"+Journey.WORLDS[s.world],FULL)
	if g.profile.data.motion: _weather()
	if walking_to < 0:
		_distant_stops()
		for i in layout.size():
			var path := route_points(layout[i].id)
			if i == selected: continue
			for k in range(1,path.size()): draw_dashed_line(path[k-1],path[k],Color("35201c96"),3.3,8)
		_trail(route_points(route.id))
	_walker(point,walking_to >= 0)
	draw_set_transform(Vector2.ZERO)
	shade(Rect2(0,0,1600,154),Color("020c19b8"),Color("02111b00"))
	band(j.place()[0]+"    /    "+CHAPTERS[s.act])
	if walking_to >= 0: return
	var count := j.total_steps()
	var interval := minf(40,350.0/(count-1))
	var x0 := 796-(count-1)*interval*0.5
	draw_line(Vector2(x0,78),Vector2(1592-x0,78),Color("a28e71"),1.5)
	for i in count:
		var x: float = x0+i*interval
		diamond(Vector2(x,78),8 if i==s.step else 5,INK)
		diamond(Vector2(x,78),6 if i==s.step else 3,MINT if i<=s.step else HONEY)
	btn("ascent","进阶 %d" % s.level,Rect2(524,24,106,48))
	btn("route","行程   %02d / %02d" % [s.step+1,count],Rect2(1030,24,182,48))
	if not s.last.is_empty():
		txt(s.last,42,101,21,MILK,468,LEFT,true,4)
	_signs(selected,lean,zoom,point*zoom+lean)
	shade(Rect2(0,707,1600,120),Color("030d1900"),Color("030a15fc"))
	draw_rect(Rect2(0,827,1600,73),Color("030a15fc"))
	var blessing := j.boon_text()
	if not blessing.is_empty():
		txt(blessing,755,756,21,MINT,559,END,true,4)
	var accent := _pin_color(route.id)
	var kind: String = {"copy":"复制","shop":"市集","upgrade":"强化","guest":"旅人","rest":"营地","event":"奇遇","pickup":"补给"}.get(route.type,
		{"normal":"遭遇","elite":"精英","boss":"首领"}[route.tier])
	var label := "%02d   /   %s" % [s.step+1,kind]
	txt(label,44,770,20,accent,104,LEFT,true,4)
	txt(route.title,162,758,31,MILK,202,LEFT,true,5)
	if route.type == "battle":
		var enemies := PackedStringArray()
		for enemy in route.enemies: enemies.append(Foes.MONSTERS[enemy][0])
		txt("  ·  ".join(enemies),353,771,20,HONEY,355,LEFT,true,4)
	txt(route.gain,44,829 if route.cost.is_empty() else 812,22,MILK,658,LEFT,true,4)
	if not route.cost.is_empty(): txt(route.cost,44,849,20,accent,685,LEFT,true,3)
	if s.step == count-1:
		if s.reserved.is_empty():
			btn("reserve","指定起手牌   %d 金" % Journey.RESERVE_COST,Rect2(802,805,298,61),"ink",s.gold>=Journey.RESERVE_COST)
		else:
			txt("已选   "+Book.read(s.reserved).name,780,819,23,MINT,309,END,true,4)
	var x := 1332-layout.size()*183
	for i in layout.size():
		btn("choose/"+str(i),layout[i].title,Rect2(x+i*183,804,168,62),"mint" if selected == i else "ink")
	btn("travel","前往    〉" if route.type != "battle" else "迎战    〉",Rect2(1341,800,212,70),"gold",true,26)


func _passage() -> void:
	var first: int = (s.act+1)*2
	picture("map_"+Journey.WORLDS[s.world],FULL,Color("434050"))
	shade(FULL,Color("070c1cc7"),Color("07101bf2"))
	band()
	fireflies(44)
	txt(CHAPTERS[s.act+1],300,96,50,MILK,1000,MID,true)
	txt("换乘时最多恢复 15 生命",260,176,23,HONEY,1080,MID)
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
		var event: Array = Journey.LOCAL[first+i]
		txt(event[0]+"   ·   "+event[1],r.position.x+26,r.position.y+398,21,SILVER,634)
		txt(Foes.TIPS[Foes.BOSSES[first+i]],r.position.x+26,r.position.y+442,23,MINT,634,LEFT,true)
		area(id,r)
		btn("board/"+str(first+i),"登乘    〉",Rect2(r.get_center().x-103,r.end.y-19,206,65),"gold",true,25)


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
	for step in [2,4,6]:
		var light := roads.position(s,step,s.plan[step][0])
		var pulse := 0.8+0.17*sin(7.5*t+light.x)
		for i in 5:
			draw_circle(light,(16.0+i*11)*pulse,Color(MINT if light.y<400 else GOLD,0.035*pulse))
	fireflies(19,MINT if world in ["whale","snake"] else GOLD)
