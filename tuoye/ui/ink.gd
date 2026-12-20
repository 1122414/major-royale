extends Control
## 所有交互与绘制共用 1600 × 900 的画布坐标，由根视口等比适配窗口。
const Book := preload("res://core/catalog.gd")
const Journey := preload("res://core/journey.gd")
const Battle := preload("res://core/battle.gd")
const Foes := preload("res://core/foes.gd")
const FACE := preload("res://fonts/LXGWWenKai-Regular.ttf")
const FULL := Rect2(0,0,1600,900)
const GOLD := Color("f8cc82")
const HONEY := Color("ffe4a7")
const MILK := Color("fff1d9")
const MINT := Color("83efe0")
const BRICK := Color("ff765f")
const LILAC := Color("d7a3ff")
const SILVER := Color("bccbd5")
const INK := Color("091220")
const PANEL := Color("101e30f5")
const HAIR := Color("947953")
const CLEAR := Color(0,0,0,0)
const MID := HORIZONTAL_ALIGNMENT_CENTER
const END := HORIZONTAL_ALIGNMENT_RIGHT
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const LEADS := ["fei","qing","duo"]
const CHAPTERS := ["第一幕","第二幕","第三幕"]
var g
var j: Journey
var s: Dictionary
var areas: Dictionary = {}
var bold := FontVariation.new()


func attach(game: Control) -> void:
	g = game
	j = g.run
	bold.base_font = FACE
	bold.variation_embolden = 0.65
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _draw() -> void:
	areas.clear()
	s = j.s
	paint()
	if g.focus != "" and areas.has(g.focus) and g.interactive() == self:
		var box: Rect2 = areas[g.focus]
		stroke(clipped(box.grow(4),7),MINT,2)


func paint() -> void:
	pass


func area(key: String, rect: Rect2) -> void:
	if not key.is_empty(): areas[key] = rect


func at(point: Vector2) -> String:
	var ids := areas.keys()
	ids.reverse()
	for id in ids:
		if areas[id].has_point(point): return id
	return ""


func hot(key: String) -> bool:
	return not key.is_empty() and g.interactive() == self and (g.hover == key or g.focus == key)


func tex(id: String) -> Texture2D:
	if not g.textures.has(id):
		g.textures[id] = load("res://art/" + id + ".webp")
	return g.textures[id]


func picture(id: String, rect: Rect2, color := Color.WHITE) -> void:
	draw_texture_rect(tex(id),rect,false,color)


func tile(id: String, index: int, columns: int, rows: int, rect: Rect2, tint := Color.WHITE, pad := 2.0) -> void:
	var t := tex(id)
	var cell := t.get_size() / Vector2(columns,rows)
	var source := Rect2(cell * Vector2(index % columns,index / columns),cell).grow(-pad)
	draw_texture_rect_region(t,rect,source,tint)


func poly_image(id: String, dest: Rect2, points: PackedVector2Array, tint := Color.WHITE) -> void:
	var uv := PackedVector2Array()
	for p in points:
		uv.append((p - dest.position)/dest.size)
	draw_polygon(points,PackedColorArray([tint]),uv,tex(id))


func face(hero: String, rect: Rect2, tint := Color.WHITE) -> void:
	var t := tex(hero)
	var anchor: Vector2 = {"fei":Vector2(0.51,0.128),"qing":Vector2(0.55,0.14),"duo":Vector2(0.522,0.125)}[hero]
	var dim := rect.size * (0.34 * t.get_width() / rect.size.y)
	var pos := t.get_size()*anchor - dim*0.5
	draw_texture_rect_region(t,rect,Rect2(pos.max(Vector2.ZERO).min(t.get_size()-dim),dim),tint)


func txt(content: String, x: float, y: float, size_px := 24, color := MILK, width := -1.0,
		align := LEFT, heavy := false, outline := 0) -> void:
	var f: Font = bold if heavy else FACE
	if width > 0:
		var actual := f.get_string_size(content,LEFT,-1,size_px).x
		if actual > width:
			size_px = maxi(13,floori(size_px * width / actual))
	var point := Vector2(roundf(x),roundf(y + f.get_ascent(size_px)))
	if outline > 0:
		draw_string_outline(f,point,content,align,width,size_px,outline,Color(Color("060a14"),0.88*color.a))
	draw_string(f,point,content,align,width,size_px,color)


func center(content: String, box: Rect2, size_px := 24, color := MILK, heavy := false) -> void:
	txt(content,box.position.x,box.get_center().y - FACE.get_height(size_px)*0.5,size_px,color,box.size.x,MID,heavy)


func lines(content: String, box: Rect2, size_px := 22, color := MILK, gap := 6) -> void:
	var row := ""
	var y := box.position.y
	for ch in content:
		if ch == "\n" or (ch not in "，。！、？）》」”" and FACE.get_string_size(row+ch,LEFT,-1,size_px).x > box.size.x):
			txt(row,box.position.x,y,size_px,color,box.size.x)
			row = ""
			y += size_px + gap
		if ch != "\n": row += ch
	txt(row,box.position.x,y,size_px,color,box.size.x)


func clipped(r: Rect2, cut := 9.0) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),
		b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut)])


func slant(r: Rect2, cut := 12.0) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(cut,0),Vector2(r.end.x,r.position.y),
		r.end-Vector2(cut,0),Vector2(r.position.x,r.end.y)])


func stroke(p: PackedVector2Array, color: Color, weight := 1.0) -> void:
	var outline := p.duplicate()
	outline.append(outline[0])
	draw_polyline(outline,color,weight,true)


func plaque(r: Rect2, fill := PANEL, border := HAIR, cut := 10.0, weight := 1.3) -> void:
	var p := clipped(r,cut)
	draw_colored_polygon(p,fill)
	if border.a > 0: stroke(p,border,weight)


func shade(r: Rect2, a: Color, b: Color, horizontal := false) -> void:
	var points := PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	var colors := PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b])
	draw_polygon(points,colors)


func diamond(c: Vector2, radius: float, color := GOLD, stretch := 1.0) -> void:
	if radius < 0.5 or color.a < 0.005: return
	var side := Vector2(radius,0)
	var up := Vector2(0,radius * stretch)
	draw_colored_polygon(PackedVector2Array([c-up,c+side,c+up,c-side]),color)


func emblem(at_pos: Vector2, scale_by := 1.0, color := GOLD) -> void:
	for side in [-1,1]:
		var pts := PackedVector2Array()
		for p in [Vector2(0,21),Vector2(5,7),Vector2(16,1),Vector2(8,2),Vector2(20,-5),
				Vector2(11,-5),Vector2(17,-15),Vector2(7,-6),Vector2(8,-16),Vector2(4,-5),Vector2(0,1)]:
			pts.append(at_pos + p * Vector2(side,1) * scale_by)
		draw_colored_polygon(pts,color)
	diamond(at_pos+Vector2(0,-10)*scale_by,3*scale_by,color,1.7)
	diamond(at_pos+Vector2(0,6)*scale_by,2.6*scale_by,INK,1.5)


func coin(pos: Vector2, radius := 12.0) -> void:
	draw_circle(pos,radius,Color("b36623"),true,-1,true)
	draw_circle(pos,radius,GOLD,false,1.8,true)
	draw_circle(pos,radius*.7,HONEY,false,1.0,true)
	diamond(pos,radius*.46,HONEY)
	diamond(pos,radius*.23,Color("9d481a"))


func heart(p: Vector2, radius := 12.0) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU*i/40.0
		var top := 13.0*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)
		pts.append(p+Vector2(16*pow(sin(a),3),-top)*radius/16)
	draw_colored_polygon(pts,Color("f45349"))


func btn(id: String, label: String, r: Rect2, style := "ink", enabled := true, size_px := 23) -> void:
	var glow := hot(id) and enabled
	var accent := style == "gold"
	var marked := style == "mint" or glow
	var base := INK if accent else (MINT if marked else MILK)
	if not enabled: base = Color("84919e")
	if accent and enabled:
		var shape := slant(r)
		draw_colored_polygon(shape,HONEY if glow else GOLD)
		stroke(shape,MILK if glow else Color("ecb45e"),1.6)
		draw_line(r.position+Vector2(16,3),Vector2(r.end.x-5,r.position.y+3),Color("ffefbd"),2)
	elif style == "bare":
		if glow: draw_line(Vector2(r.position.x+6,r.end.y),r.end-Vector2(6,0),GOLD,2)
		base = HONEY if glow else MILK
	else:
		var fill := Color("153738f7") if marked else Color("101b2bf2")
		plaque(r,fill,MINT if marked else (HAIR if enabled else Color("425069")),6.0,1.6)
	center(label,r.grow(-5),size_px,base,accent or glow)
	if enabled: area(id,r)


func band(title: String = "", in_battle := false) -> void:
	shade(Rect2(0,0,1600,115),Color("030a14f7"),Color("06132200"))
	var hero: String = s.hero
	var hp: int = j.fight.s.hp if in_battle else s.hp
	face(hero,Rect2(38,22,68,68))
	draw_rect(Rect2(38,22,68,68),GOLD,false,1.8)
	txt(Book.HEROES[hero].name,122,14,25,MILK,72,LEFT,true,3)
	heart(Vector2(207,32),11)
	txt("%d / %d" % [hp,s.max_hp],228,18,21,MILK,115,LEFT,true,3)
	draw_rect(Rect2(122,55,197,10),Color("210f19"))
	draw_rect(Rect2(122,55,197.0 * hp / s.max_hp,10),Color("ec5842"))
	draw_rect(Rect2(122,55,197,10),Color("edaa76"),false,1)
	coin(Vector2(134,84))
	txt(str(s.gold),156,68,22,HONEY,96,LEFT,true,3)
	for i in s.relics.size():
		var pos := Rect2(342 + i*57,23,51,51)
		relic(s.relics[i],pos)
		area("gear/" + str(i),pos)
	if not title.is_empty():
		txt(title,525,20,31,MILK,550,MID,true,4)
	btn("deck","牌组  %d" % s.deck.size(),Rect2(1226,24,133,48))
	btn("help","说明",Rect2(1373,24,86,48))
	btn("pause","菜单",Rect2(1473,24,88,48))


func relic(id: String, r: Rect2) -> void:
	tile("relics",Book.RELICS.keys().find(id),4,3,r)
	draw_rect(r,HAIR,false,1.3)


func card_art(index: int, r: Rect2, tint := Color.WHITE) -> void:
	var sheet: String = ["fei","qing","duo","common"][index/10]
	tile("cards_"+sheet,index%10,3,4,r,tint,6)


func card(code: String, r: Rect2, id := "", ready := true, selected := false, shortcut := 0) -> void:
	var data := Book.read(code)
	var active := selected or hot(id)
	var edge := GOLD if data.attack else MINT
	if data.up: edge = Color("bcf494")
	var fg := MILK if ready else Color("a8afba")
	var rim := HONEY if active else (edge if ready else Color("647080"))
	var title := int(clampf(r.size.x*0.133,20,33))
	var body := int(clampf(r.size.x*.107,16,24))
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var image_box := Rect2(x+6,y+6,w-12,h*0.43)
	if active:
		plaque(r.grow(5),Color("fad48b42"),GOLD,11,1.5)
	plaque(r,Color("192337") if ready else Color("161c29"),rim,9,2.5 if active else 1.7)
	card_art(data.art,image_box,Color.WHITE if ready else Color("8d8a93"))
	draw_line(Vector2(x+8,image_box.end.y),image_box.end,Color(rim,0.6),1.6)
	diamond(Vector2(x+w/2,image_box.end.y),4,rim)
	var cost := Vector2(x+21,y+19)
	draw_circle(cost,21,INK)
	draw_circle(cost,20,Color("9e382a") if data.attack else Color("0a504d"))
	draw_circle(cost,20,rim,false,2,true)
	center(str(data.cost),Rect2(cost-Vector2(18,19),Vector2(36,37)),26,MILK,true)
	var seal := Rect2(image_box.end.x-32,image_box.end.y-27,32,27)
	draw_rect(seal,Color("671f19f5") if data.attack else Color("07433ff5"))
	center("攻" if data.attack else "技",seal,17,(HONEY if data.attack else MINT) if ready else SILVER,true)
	if shortcut > 0:
		plaque(Rect2(r.end.x-35,y+8,27,28),Color("08101ce6"),HAIR,3)
		center(str(shortcut),Rect2(r.end.x-35,y+7,27,28),18,MILK,true)
	center(data.name,Rect2(x+6,y+h*0.47,w-12,h*0.19),title,rim if data.up else fg,true)
	var parts: PackedStringArray = data.text.split("\n")
	var start := y + h*0.65 + (h*0.065 if parts.size() == 1 else 0.0)
	for k in parts.size():
		center(parts[k],Rect2(x+6,start+k*h*0.14,w-12,h*0.145),body,fg)
	draw_line(Vector2(x+15,r.end.y-5),Vector2(r.end.x-15,r.end.y-5),Color(rim,0.4))
	area(id,r)


func fireflies(amount := 24, color := GOLD) -> void:
	var now: float = g.clock
	for i in amount:
		var p := Vector2(fposmod(i*433.57+now*(i%4+2),1600.0),fposmod(952.0+i*221.3-now*(12+i%7),960)-30)
		var k := 0.42+0.28*sin(i*0.71+now*1.5)
		draw_circle(p,5,Color(color,0.12*k))
		diamond(p,1.8+(i%3)*0.6,Color(color,k),1.35)
