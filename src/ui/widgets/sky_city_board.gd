extends Control
## 地景与可操作徽记分层；命中区独立，不使用圆形占位节点。
signal selected(id: String)
const City := preload("res://src/logic/extraction/sky_city.gd")
const ROOT := "res://assets/sky_city/"
var state: Variant
var route: Array = []
var focused := ""
var marker := Vector2.ZERO
var moving := false
var bridge_flash := 0.0
var focus_alpha := 0.0
var _focus_tween: Tween
var _sheets: Dictionary = {}
var _buttons: Array[Button] = []
const ICONS := {"event":0, "battle":1, "supply":2, "exit":3, "winch":5, "rest":6, "elite":7, "boss":7, "merchant":2}

func _ready() -> void:
	for file in ["node-item-source.png", "sky-props-source.png", "junction-props-source.png"]:
		_sheets[file] = load(ROOT+file)
	resized.connect(rebuild)

func point(id: String) -> Vector2:
	var n := City.node(state, id)
	return Vector2(float(n.x)/1000.0*size.x, (float(n.y)-75.0)/510.0*size.y)

func rebuild() -> void:
	var focus_id := ""
	for button in _buttons:
		if button.has_focus(): focus_id=str(button.name)
		remove_child(button)
		button.queue_free()
	_buttons.clear()
	if state == null: return
	for n in City.floor_data(state).nodes:
		var button := Button.new()
		button.name = "Node_"+str(n.id)
		button.position = point(n.id)-Vector2(25,45)
		button.size = Vector2(50,65)
		button.flat = true
		for style in ["normal", "hover", "pressed", "focus", "disabled"]: button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		button.tooltip_text = str(n.label) if n.id in City.progress(state).revealed or n.kind in ["boss","elite","exit"] else "未探索地点 · 接近后揭示"
		button.pressed.connect(func(): selected.emit(str(n.id)))
		button.mouse_entered.connect(_focus.bind(str(n.id)))
		button.focus_entered.connect(_focus.bind(str(n.id)))
		button.mouse_exited.connect(_focus.bind(""))
		add_child(button)
		_buttons.append(button)
		if str(button.name)==focus_id: button.grab_focus()
	queue_redraw()

func _focus(id: String) -> void:
	focused = id
	if _focus_tween: _focus_tween.kill()
	_focus_tween = create_tween()
	_focus_tween.tween_method(func(v): focus_alpha=v; queue_redraw(), focus_alpha, 0.0 if id.is_empty() else 1.0, 0.08 if Settings.reduced_motion else 0.1)

func _draw() -> void:
	if state == null: return
	var f := City.progress(state)
	for edge in City.floor_data(state).edges:
		var a := point(edge.a)
		var b := point(edge.b)
		var open: bool = not edge.has("gate") or edge.gate in f.opened
		var known: bool = edge.a in f.revealed and edge.b in f.revealed
		var dark := Color("344f60") if known else Color("607681",0.35)
		if not open:
			draw_dashed_line(a,b,Color("506575",0.7),2,7,true)
			_text("断桥 · 绞盘开启", (a+b)*0.5+Vector2(0,-12), 13, Color("263e50"))
			continue
		if edge.has("gate") and bridge_flash > 0:
			draw_dashed_line(a,b,Color("506575",0.7),2,7,true)
			var progress := (1.0-bridge_flash)*0.5
			draw_line(a,a.lerp(b,progress),Color("e2b961"),5,true)
			draw_line(b,b.lerp(a,progress),Color("e2b961"),5,true)
			continue
		draw_line(a,b,dark,5,true)
		draw_line(a,b,Color("eee6ce",0.95 if known else 0.32),2,true)
		var normal := (b-a).normalized().orthogonal()*3
		for i in range(1, int(a.distance_to(b)/16)):
			var tie := a.lerp(b, float(i)/float(int(a.distance_to(b)/16)))
			draw_line(tie-normal,tie+normal,Color("567082",0.5 if known else 0.15),1,true)
		if edge.has("gate") and bridge_flash>0: draw_line(a,b,Color("e2b961",bridge_flash),6,true)
	for i in range(1, route.size()):
		var a := point(route[i-1]); var b := point(route[i])
		draw_line(a,b,Color("daa44c"),4,true)
		var direction := (b-a).normalized(); var mid := a.lerp(b,0.58)
		draw_colored_polygon(PackedVector2Array([mid+direction*7,mid-direction*4+direction.orthogonal()*5,mid-direction*4-direction.orthogonal()*5]),Color("fff2c6"))
	for n in City.floor_data(state).nodes:
		var p := point(n.id)
		var known: bool = n.id in f.revealed or n.kind in ["boss","elite","exit"]
		var alpha := 1.0 if known else 0.35
		var key: bool = n.kind in ["exit","boss","rest","winch"]
		var sheet := "sky-props-source.png"
		var cell := 0
		if n.kind in ["empty","start"]:
			sheet = "junction-props-source.png"
			cell = 3 if n.kind=="start" else int(n.id.unicode_at(0))%3
		elif n.kind in ["rest","winch","exit"]: cell={"rest":1,"winch":2,"exit":3}[n.kind]
		_sprite(sheet,cell,2,Rect2(p-Vector2(48,32),Vector2(96,64)),alpha)
		if ICONS.has(n.kind):
			var w := 66.0 if key else 48.0
			_sprite("node-item-source.png",ICONS[n.kind],4,Rect2(p-Vector2(w/2,w*1.08),Vector2(w,w*1.33)),alpha)
		if n.id in f.cleared and n.kind not in ["empty","start"]:
			_text("✓",p+Vector2(22,-14),17,Color("1f5453"))
		if n.kind in ["elite","boss"]:
			draw_line(p+Vector2(-18,18),p+Vector2(18,18),Color("a34437"),3,true)
		if n.id==focused or n.id in route:
			var col := Color("cc943e",focus_alpha if n.id==focused and n.id not in route else 1.0)
			for sign_x in [-1,1]:
				for sign_y in [-1,1]:
					var corner := p+Vector2(sign_x*30,sign_y*34-15)
					draw_line(corner,corner-Vector2(sign_x*9,0),col,2,true)
					draw_line(corner,corner-Vector2(0,sign_y*9),col,2,true)
		if n.id in [focused,f.current,"X"] or n.kind=="boss":
			_text(str(n.label) if known else "未探索",p+Vector2(0,40),14,Color("173243"))
	var current := marker if moving else point(f.current)
	draw_colored_polygon(PackedVector2Array([current+Vector2(0,-79),current+Vector2(-6,-89),current+Vector2(6,-89)]),Color("b87b23"))
	_text("当前位置", current+Vector2(0,-94),12,Color("213e50"))

func _sprite(file: String, cell: int, columns: int, rect: Rect2, alpha: float) -> void:
	if not _sheets.has(file): return
	var width := 1536.0/columns
	var region := Rect2(Vector2((cell%columns)*width,(cell/columns)*512),Vector2(width,512))
	draw_texture_rect_region(_sheets[file],rect,region,Color(1,1,1,alpha))

func _text(value: String, p: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string_outline(font,p-Vector2(width/2,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,3,Color("e9f0ee",0.85))
	draw_string(font,p-Vector2(width/2,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func animate_path(path: Array, wind: bool) -> void:
	moving = true
	marker = point(path[0])
	var tween := create_tween()
	var duration := (0.08 if Settings.reduced_motion else (0.54 if wind else 0.26))/float(path.size()-1)
	for id in path.slice(1):
		tween.tween_method(func(v): marker=v; queue_redraw(),marker,point(id),duration)
		marker = point(id)
	marker = point(path[0])
	await tween.finished
	moving = false
	queue_redraw()

func animate_bridge() -> void:
	bridge_flash = 1.0
	var tween := create_tween()
	tween.tween_method(func(v): bridge_flash=v; queue_redraw(),1.0,0.0,0.08 if Settings.reduced_motion else 0.6)
