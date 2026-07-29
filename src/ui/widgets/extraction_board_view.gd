class_name ExtractionBoardView
extends Control
## 稀疏棋盘灰盒表现：迷雾、三区、路径语义、鼠标命中与手柄游标。

signal target_hovered(coord: Array)
signal target_selected(coord: Array)

const COLOR_BG := Color(0.027, 0.067, 0.11, 0.9)
const COLOR_LINK_HIDDEN := Color("#152337")
const COLOR_LINK_REVEALED := Color("#28536a")
const COLOR_OUTER := Color("#2fc3d5")
const COLOR_DEEP := Color("#a85bea")
const COLOR_CORE := Color("#f0a83a")
const COLOR_FOG := Color("#172231")
const COLOR_PLAYER := Color("#f4f7fb")
const COLOR_CURSOR := Color("#f8d15b")
const COLOR_INVALID := Color("#d95365")

var board: Variant = null
var player_coord: Array = []
var cursor_coord: Array = []
var movement_preview: Dictionary = {}
var world_tick: int = 0
var _hovered_coord: Array = []
var _enemy_icon_cache: Dictionary = {}


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	resized.connect(queue_redraw)


func set_snapshot(next_board: Variant, next_player_coord: Array, next_world_tick: int = 0) -> void:
	board = next_board
	player_coord = next_player_coord.duplicate()
	world_tick = next_world_tick
	if cursor_coord.is_empty() or board == null or not board.has_active_coord(cursor_coord):
		cursor_coord = player_coord.duplicate()
	queue_redraw()


func set_preview(preview: Dictionary) -> void:
	movement_preview = preview.duplicate(true)
	queue_redraw()


func set_cursor_coord(coord: Array) -> void:
	if board != null and board.has_active_coord(coord):
		cursor_coord = coord.duplicate()
		queue_redraw()


func move_cursor(direction: Vector2i) -> Array:
	if board == null or cursor_coord.size() != 2:
		return cursor_coord
	var best_coord: Array = []
	var best_score := INF
	var current := Vector2(float(cursor_coord[0]), float(cursor_coord[1]))
	var desired := Vector2(direction).normalized()
	for candidate in board.get_active_coords():
		if candidate == cursor_coord:
			continue
		var offset := Vector2(
			float(int(candidate[0]) - int(cursor_coord[0])),
			float(int(candidate[1]) - int(cursor_coord[1]))
		)
		if offset.dot(desired) <= 0.15:
			continue
		var angle_penalty := 1.0 - offset.normalized().dot(desired)
		var score := offset.length() + angle_penalty * 12.0
		if score < best_score:
			best_score = score
			best_coord = candidate.duplicate()
	if not best_coord.is_empty():
		set_cursor_coord(best_coord)
	return cursor_coord.duplicate()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var coord := _coord_at_position(motion.position)
		if coord != _hovered_coord:
			_hovered_coord = coord
			target_hovered.emit(coord.duplicate())
			queue_redraw()
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
			var coord := _coord_at_position(click.position)
			if not coord.is_empty():
				cursor_coord = coord.duplicate()
				target_selected.emit(coord.duplicate())
				accept_event()
				queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG, true)
	if board == null:
		return
	_draw_links()
	_draw_preview()
	_draw_cells()
	_draw_entities()
	_draw_player()


func _draw_links() -> void:
	var drawn := {}
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		for neighbor in board.get_neighbor_coords(coord, true):
			var keys := [board.coord_key(coord), board.coord_key(neighbor)]
			keys.sort()
			var link_key := "%s>%s" % keys
			if drawn.has(link_key):
				continue
			drawn[link_key] = true
			var neighbor_cell: Dictionary = board.get_cell(neighbor)
			var both_revealed := (
				bool(cell.get("revealed", false))
				and bool(neighbor_cell.get("revealed", false))
			)
			draw_line(
				_coord_to_position(coord),
				_coord_to_position(neighbor),
				COLOR_LINK_REVEALED if both_revealed else COLOR_LINK_HIDDEN,
				2.0 if both_revealed else 1.0,
				true
			)


func _draw_preview() -> void:
	var path: Array = movement_preview.get("path", [])
	if path.is_empty() or player_coord.size() != 2:
		return
	var valid := bool(movement_preview.get("valid", false))
	var color := _preview_color(str(movement_preview.get("path_mode", "trace")))
	if not valid:
		color = COLOR_INVALID
	var previous := _coord_to_position(player_coord)
	for coord in path:
		var next := _coord_to_position(coord)
		match str(movement_preview.get("path_mode", "trace")):
			"jump":
				draw_dashed_line(previous, next, color, 4.0, 10.0, true, true)
			"teleport":
				draw_dashed_line(previous, next, color, 3.0, 4.0, true, true)
				draw_circle(next, 19.0, Color(color, 0.13))
				draw_arc(next, 21.0, 0.0, TAU, 24, color, 3.0, true)
			_:
				draw_line(previous, next, color, 5.0, true)
		previous = next


func _draw_cells() -> void:
	var font := ThemeDB.fallback_font
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		var position := _coord_to_position(coord)
		var revealed := bool(cell.get("revealed", false))
		var node_color := _zone_color(str(cell.get("zone", "outer"))) if revealed else COLOR_FOG
		var radius := 15.0 if revealed else 8.0
		draw_circle(position, radius + 4.0, Color("#05090f"))
		draw_circle(position, radius, node_color)
		if bool(cell.get("visited", false)):
			draw_arc(position, radius + 6.0, 0.0, TAU, 20, COLOR_PLAYER, 2.0, true)
		if revealed:
			var glyph := _node_glyph(str(cell.get("node_type", "empty")))
			if not glyph.is_empty():
				var text_size := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
				draw_string(
					font,
					position - Vector2(text_size.x * 0.5, -text_size.y * 0.3),
					glyph,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					13,
					Color("#09111c")
				)
		if coord == cursor_coord or coord == _hovered_coord:
			draw_arc(position, radius + 10.0, 0.0, TAU, 28, COLOR_CURSOR, 3.0, true)


func _draw_player() -> void:
	if player_coord.size() != 2:
		return
	var position := _coord_to_position(player_coord)
	var points := PackedVector2Array([
		position + Vector2(0, -12),
		position + Vector2(10, 0),
		position + Vector2(0, 12),
		position + Vector2(-10, 0),
	])
	draw_colored_polygon(points, COLOR_PLAYER)
	draw_polyline(PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]), Color("#0b1826"), 2.0, true)


func _draw_entities() -> void:
	for entity in board.entities:
		var coord: Array = entity.get("coord", [])
		var cell: Dictionary = board.get_cell(coord)
		if bool(entity.get("hidden", false)) and not bool(cell.get("revealed", false)):
			continue
		var position := _coord_to_position(coord)
		var enemy_id := str(entity.get("enemy_id", ""))
		var color := Color("#ee5b67")
		if enemy_id in ["mx_nest_master", "mx_red_executor"]:
			color = Color("#f0a83a")
		elif enemy_id == "mx_zero_maintainer":
			color = Color("#d96bff")
		var icon := _get_enemy_icon(enemy_id)
		if icon != null:
			var icon_rect := Rect2(position - Vector2(15, 15), Vector2(30, 30))
			draw_texture_rect(icon, icon_rect, false, Color.WHITE)
		else:
			var rect := Rect2(position - Vector2(9, 9), Vector2(18, 18))
			draw_rect(rect, Color("#080b12"), true)
			draw_rect(rect.grow(-3.0), color, true)
		_draw_intent_icon(position + Vector2(-15, -15), str(entity.get("behavior", "")), color)
		var next_coord: Array = entity.get("next_coord", coord)
		if next_coord.size() == 2 and next_coord != coord:
			var next_position := _coord_to_position(next_coord)
			draw_dashed_line(position, next_position, Color(color, 0.78), 2.0, 6.0, true, true)
			draw_circle(next_position, 7.0, Color(color, 0.24))
		var remaining := maxi(0, int(entity.get("next_action_tick", 0)) - world_tick)
		if remaining <= 9:
			draw_string(
				ThemeDB.fallback_font,
				position + Vector2(10, -9),
				str(remaining),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				11,
				color
			)


func _get_enemy_icon(enemy_id: String) -> Texture2D:
	if _enemy_icon_cache.has(enemy_id):
		return _enemy_icon_cache[enemy_id] as Texture2D
	var path := "res://assets/sprites/map/enemies/%s.png" % enemy_id
	var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_enemy_icon_cache[enemy_id] = texture
	return texture


func _draw_intent_icon(position: Vector2, behavior: String, color: Color) -> void:
	draw_circle(position, 7.0, Color("#07111c"))
	match behavior:
		"guard":
			draw_arc(position, 4.5, PI, TAU, 8, color, 2.0, true)
			draw_line(position + Vector2(-4, 0), position + Vector2(0, 5), color, 2.0, true)
			draw_line(position + Vector2(4, 0), position + Vector2(0, 5), color, 2.0, true)
		"chase":
			draw_polyline(PackedVector2Array([
				position + Vector2(-4, -4),
				position + Vector2(2, 0),
				position + Vector2(-4, 4),
			]), color, 2.2, true)
		"patrol":
			draw_arc(position, 4.5, 0.25, TAU - 0.55, 10, color, 2.0, true)
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(4, -3),
				position + Vector2(6, 1),
				position + Vector2(1, 0),
			]), color)
		"loot":
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(0, -5),
				position + Vector2(5, 0),
				position + Vector2(0, 5),
				position + Vector2(-5, 0),
			]), color)
		_:
			draw_circle(position, 2.5, color)


func _coord_at_position(position: Vector2) -> Array:
	if board == null:
		return []
	var best_coord: Array = []
	var best_distance := 24.0
	for coord in board.get_active_coords():
		var distance := position.distance_to(_coord_to_position(coord))
		if distance < best_distance:
			best_distance = distance
			best_coord = coord.duplicate()
	return best_coord


func _coord_to_position(coord: Array) -> Vector2:
	var usable_size := Vector2(maxf(1.0, size.x - 72.0), maxf(1.0, size.y - 72.0))
	var spacing := minf(usable_size.x / 10.0, usable_size.y / 10.0)
	var board_size := Vector2(spacing * 10.0, spacing * 10.0)
	var origin := (size - board_size) * 0.5
	return origin + Vector2(float(coord[0]) * spacing, float(coord[1]) * spacing)


func _zone_color(zone: String) -> Color:
	match zone:
		"core": return COLOR_CORE
		"deep": return COLOR_DEEP
	return COLOR_OUTER


func _preview_color(path_mode: String) -> Color:
	match path_mode:
		"jump": return Color("#ee5ecf")
		"teleport": return Color("#8d7dff")
	return Color("#59dcea")


func _node_glyph(node_type: String) -> String:
	match node_type:
		"start": return "始"
		"exit_candidate": return "撤"
		"boss": return "核"
		"battle": return "战"
		"elite": return "精"
		"loot": return "资"
		"treasure": return "宝"
		"merchant": return "商"
		"safe_house": return "安"
		"upgrade": return "升"
		"event": return "?"
		"teleport": return "跃"
	return ""
