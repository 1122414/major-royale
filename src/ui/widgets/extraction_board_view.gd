class_name ExtractionBoardView
extends Control
## 模因远征路线图：保留 11×11 逻辑坐标，将活跃节点投影为铺满画布的探索网络。

signal target_hovered(coord: Array)
signal target_selected(coord: Array)

const COLOR_BG := Color(0.012, 0.031, 0.052, 0.96)
const COLOR_GRID := Color(0.16, 0.45, 0.56, 0.08)
const COLOR_LINK_HIDDEN := Color(0.18, 0.29, 0.4, 0.42)
const COLOR_LINK_REVEALED := Color("#3f8fa8")
const COLOR_LINK_VISITED := Color("#71e6ef")
const COLOR_OUTER := Color("#2fc8d8")
const COLOR_DEEP := Color("#b967ef")
const COLOR_CORE := Color("#f2ab3d")
const COLOR_FOG := Color("#17283a")
const COLOR_PLAYER := Color("#f4f7fb")
const COLOR_CURSOR := Color("#f8d15b")
const COLOR_INVALID := Color("#d95365")
const PLAYER_ICON_PATH := "res://assets/sprites/map/mimo/mimo_north.png"

var board: Variant = null
var player_coord: Array = []
var cursor_coord: Array = []
var movement_preview: Dictionary = {}
var world_tick: int = 0
var _hovered_coord: Array = []
var _enemy_icon_cache: Dictionary = {}
var _projection_cache: Dictionary = {}
var _player_icon: Texture2D = null


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	resized.connect(_invalidate_projection)
	if ResourceLoader.exists(PLAYER_ICON_PATH):
		_player_icon = load(PLAYER_ICON_PATH) as Texture2D


func set_snapshot(next_board: Variant, next_player_coord: Array, next_world_tick: int = 0) -> void:
	board = next_board
	player_coord = next_player_coord.duplicate()
	world_tick = next_world_tick
	_projection_cache.clear()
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
	_draw_region_field()
	_draw_region_legend()
	_draw_links()
	_draw_preview()
	_draw_cells()
	_draw_entities()
	_draw_player()
	_draw_map_legend()


func _draw_region_field() -> void:
	var metrics := _projection_metrics()
	var map_rect: Rect2 = metrics.get("rect", Rect2())
	draw_rect(map_rect.grow(22.0), Color(0.018, 0.055, 0.082, 0.42), true)
	for column in range(7):
		var x := map_rect.position.x + map_rect.size.x * float(column) / 6.0
		draw_line(
			Vector2(x, map_rect.position.y),
			Vector2(x, map_rect.end.y),
			COLOR_GRID,
			1.0
		)
	for row in range(5):
		var y := map_rect.position.y + map_rect.size.y * float(row) / 4.0
		draw_line(
			Vector2(map_rect.position.x, y),
			Vector2(map_rect.end.x, y),
			COLOR_GRID,
			1.0
		)

	var center := _coord_to_position([5, 5])
	var x_step := float(metrics.get("x_step", 1.0))
	var y_step := float(metrics.get("y_step", 1.0))
	var deep_radius := Vector2(x_step * 3.2, y_step * 3.2)
	var core_radius := Vector2(x_step * 1.35, y_step * 1.35)
	var deep_points := _ellipse_points(center, deep_radius, 48)
	var core_points := _ellipse_points(center, core_radius, 40)
	draw_colored_polygon(deep_points, Color(COLOR_DEEP, 0.055))
	draw_colored_polygon(core_points, Color(COLOR_CORE, 0.095))
	_draw_closed_polyline(deep_points, Color(COLOR_DEEP, 0.2), 1.5)
	_draw_closed_polyline(core_points, Color(COLOR_CORE, 0.38), 2.0)

	if str(board.template_id) == "mx_central_fault":
		var fault_start := map_rect.position + Vector2(map_rect.size.x * 0.08, map_rect.size.y * 0.72)
		var fault_end := map_rect.position + Vector2(map_rect.size.x * 0.92, map_rect.size.y * 0.28)
		draw_line(fault_start, fault_end, Color(COLOR_DEEP, 0.08), 28.0, true)
		draw_dashed_line(fault_start, fault_end, Color(COLOR_DEEP, 0.3), 2.0, 12.0, true, true)


func _draw_region_legend() -> void:
	_draw_region_tag(Vector2(18, 14), "外缘回收带", COLOR_OUTER)
	_draw_region_tag(Vector2(160, 14), "深层噪声带", COLOR_DEEP)
	_draw_region_tag(Vector2(302, 14), "核心污染区", COLOR_CORE)


func _draw_region_tag(position: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var rect := Rect2(position, text_size + Vector2(24, 10))
	draw_rect(rect, Color("#07131f"), true)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), color, true)
	draw_rect(rect, Color(color, 0.62), false, 1.0)
	draw_string(
		font,
		rect.position + Vector2(14, rect.size.y - 7),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color("#dbe9ef")
	)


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
			var start := _coord_to_position(coord)
			var finish := _coord_to_position(neighbor)
			if both_revealed:
				var both_visited := (
					bool(cell.get("visited", false))
					and bool(neighbor_cell.get("visited", false))
				)
				var color := COLOR_LINK_VISITED if both_visited else COLOR_LINK_REVEALED
				draw_line(start, finish, Color(color, 0.13), 9.0, true)
				draw_line(start, finish, color, 2.6 if both_visited else 2.2, true)
				var midpoint := start.lerp(finish, 0.5)
				draw_circle(midpoint, 2.4, Color(color, 0.9))
			else:
				draw_dashed_line(start, finish, COLOR_LINK_HIDDEN, 1.5, 8.0, true, true)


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
				draw_line(previous, next, Color(color, 0.14), 12.0, true)
				draw_dashed_line(previous, next, color, 4.0, 12.0, true, true)
			"teleport":
				draw_dashed_line(previous, next, color, 3.0, 5.0, true, true)
				draw_circle(next, 28.0, Color(color, 0.13))
				draw_arc(next, 30.0, 0.0, TAU, 28, color, 3.0, true)
			_:
				draw_line(previous, next, Color(color, 0.16), 13.0, true)
				draw_line(previous, next, color, 5.0, true)
		previous = next


func _draw_cells() -> void:
	var font := ThemeDB.fallback_font
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		var position := _coord_to_position(coord)
		var revealed := bool(cell.get("revealed", false))
		var node_color := _zone_color(str(cell.get("zone", "outer"))) if revealed else COLOR_FOG
		var node_type := str(cell.get("node_type", "empty"))
		var emphasized := node_type in [
			"start",
			"exit_candidate",
			"boss",
			"elite",
			"merchant",
			"safe_house",
		]
		var highlighted := coord == cursor_coord or coord == _hovered_coord
		var radius := 25.0 if highlighted else (22.0 if emphasized else (19.0 if revealed else 15.0))
		draw_circle(position, radius + 10.0, Color(node_color, 0.09 if revealed else 0.035))
		if node_type in ["boss", "elite", "exit_candidate"] and revealed:
			var polygon := _regular_polygon(position, radius + 2.0, 6, PI / 6.0)
			draw_colored_polygon(polygon, Color("#07121d"))
			_draw_closed_polyline(polygon, node_color, 2.4)
		else:
			draw_circle(position, radius + 3.0, Color("#050b12"))
			draw_circle(position, radius, Color("#0b1a27") if revealed else Color("#101b28"))
			draw_arc(position, radius, 0.0, TAU, 28, node_color, 2.2, true)
		if bool(cell.get("visited", false)):
			draw_arc(position, radius + 6.0, 0.0, TAU, 28, COLOR_LINK_VISITED, 2.2, true)
		if revealed:
			var glyph := _node_glyph(node_type)
			if not glyph.is_empty():
				var text_size := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
				draw_string(
					font,
					position - Vector2(text_size.x * 0.5, -text_size.y * 0.3),
					glyph,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					17,
					Color("#f2f7f9")
				)
		else:
			var fog_size := font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
			draw_string(
				font,
				position - Vector2(fog_size.x * 0.5, -fog_size.y * 0.3),
				"?",
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				15,
				Color("#5b7084")
			)
		if coord == cursor_coord or coord == _hovered_coord:
			draw_arc(position, radius + 8.0, 0.0, TAU, 32, COLOR_CURSOR, 3.0, true)
		if revealed and (emphasized or highlighted):
			_draw_node_label(position, _node_name(node_type), node_color)


func _draw_player() -> void:
	if player_coord.size() != 2:
		return
	var position := _coord_to_position(player_coord)
	draw_circle(position, 32.0, Color(COLOR_PLAYER, 0.13))
	draw_arc(position, 30.0, 0.0, TAU, 32, COLOR_PLAYER, 2.2, true)
	if _player_icon != null:
		draw_texture_rect(
			_player_icon,
			Rect2(position - Vector2(25, 27), Vector2(50, 50)),
			false,
			Color.WHITE
		)
		return
	var points := PackedVector2Array([
		position + Vector2(0, -14),
		position + Vector2(12, 0),
		position + Vector2(0, 14),
		position + Vector2(-12, 0),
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
		var next_coord: Array = entity.get("next_coord", coord)
		if next_coord.size() == 2 and next_coord != coord:
			var next_position := _coord_to_position(next_coord)
			draw_dashed_line(position, next_position, Color(color, 0.82), 2.2, 7.0, true, true)
			draw_circle(next_position, 11.0, Color(color, 0.13))
			draw_arc(next_position, 11.0, 0.0, TAU, 20, Color(color, 0.58), 1.5, true)
		var icon := _get_enemy_icon(enemy_id)
		draw_circle(position, 24.0, Color("#05090f"))
		draw_circle(position, 22.0, Color(color, 0.18))
		draw_arc(position, 23.0, 0.0, TAU, 28, color, 2.0, true)
		if icon != null:
			var icon_rect := Rect2(position - Vector2(20, 20), Vector2(40, 40))
			draw_texture_rect(icon, icon_rect, false, Color.WHITE)
		else:
			var rect := Rect2(position - Vector2(11, 11), Vector2(22, 22))
			draw_rect(rect, Color("#080b12"), true)
			draw_rect(rect.grow(-3.0), color, true)
		_draw_intent_icon(position + Vector2(-22, -21), str(entity.get("behavior", "")), color)
		var remaining := maxi(0, int(entity.get("next_action_tick", 0)) - world_tick)
		if remaining <= 9:
			draw_circle(position + Vector2(20, -19), 9.0, Color("#07111c"))
			draw_string(
				ThemeDB.fallback_font,
				position + Vector2(16, -15),
				str(remaining),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				12,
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
	draw_circle(position, 9.0, Color("#07111c"))
	draw_arc(position, 9.0, 0.0, TAU, 18, Color(color, 0.72), 1.2, true)
	match behavior:
		"guard":
			draw_arc(position, 5.5, PI, TAU, 8, color, 2.0, true)
			draw_line(position + Vector2(-5, 0), position + Vector2(0, 6), color, 2.0, true)
			draw_line(position + Vector2(5, 0), position + Vector2(0, 6), color, 2.0, true)
		"chase":
			draw_polyline(PackedVector2Array([
				position + Vector2(-5, -5),
				position + Vector2(3, 0),
				position + Vector2(-5, 5),
			]), color, 2.2, true)
		"patrol":
			draw_arc(position, 5.5, 0.25, TAU - 0.55, 10, color, 2.0, true)
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(5, -4),
				position + Vector2(7, 1),
				position + Vector2(1, 0),
			]), color)
		"loot":
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(0, -6),
				position + Vector2(6, 0),
				position + Vector2(0, 6),
				position + Vector2(-6, 0),
			]), color)
		_:
			draw_circle(position, 3.0, color)


func _coord_at_position(position: Vector2) -> Array:
	if board == null:
		return []
	var best_coord: Array = []
	var best_distance := 38.0
	for coord in board.get_active_coords():
		var distance := position.distance_to(_coord_to_position(coord))
		if distance < best_distance:
			best_distance = distance
			best_coord = coord.duplicate()
	return best_coord


func _coord_to_position(coord: Array) -> Vector2:
	var metrics := _projection_metrics()
	var rect: Rect2 = metrics.get("rect", Rect2(Vector2.ZERO, size))
	var minimum: Vector2 = metrics.get("minimum", Vector2.ZERO)
	var span: Vector2 = metrics.get("span", Vector2.ONE)
	var normalized := Vector2(
		(float(coord[0]) - minimum.x) / span.x,
		(float(coord[1]) - minimum.y) / span.y
	)
	return rect.position + normalized * rect.size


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
		"start": return "◇"
		"exit_candidate": return "撤"
		"boss": return "核"
		"battle": return "战"
		"elite": return "危"
		"loot": return "资"
		"treasure": return "宝"
		"merchant": return "商"
		"safe_house": return "安"
		"upgrade": return "升"
		"event": return "?"
		"teleport": return "跃"
	return "·"


func _node_name(node_type: String) -> String:
	match node_type:
		"start": return "投放信标"
		"exit_candidate": return "撤离锚点"
		"boss": return "污染核心"
		"battle": return "冲突信号"
		"elite": return "高危目标"
		"loot": return "物资缓存"
		"treasure": return "失落秘藏"
		"merchant": return "灰域商人"
		"safe_house": return "安全屋"
		"upgrade": return "协议升格"
		"event": return "未知事件"
		"teleport": return "跃迁锚点"
	return "漂移信号"


func _draw_node_label(position: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var vertical_offset := -45.0 if position.y > size.y - 88.0 else 29.0
	var rect := Rect2(
		position + Vector2(-text_size.x * 0.5 - 9.0, vertical_offset),
		text_size + Vector2(18.0, 8.0)
	)
	draw_rect(rect, Color(0.018, 0.047, 0.071, 0.96), true)
	draw_rect(rect, Color(color, 0.8), false, 1.0)
	draw_string(
		font,
		rect.position + Vector2(9.0, rect.size.y - 6.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color("#e7f0f4")
	)


func _draw_map_legend() -> void:
	var text := "实线 已揭示航路　┄ 迷雾链路　◇ 弥默　红框 敌方行动"
	draw_string(
		ThemeDB.fallback_font,
		Vector2(20, size.y - 14),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color("#73899a")
	)


func _projection_metrics() -> Dictionary:
	if (
		not _projection_cache.is_empty()
		and _projection_cache.get("viewport_size", Vector2.ZERO) == size
	):
		return _projection_cache
	var minimum := Vector2.ZERO
	var maximum := Vector2(10, 10)
	if board != null:
		var coords: Array[Array] = board.get_active_coords()
		if not coords.is_empty():
			minimum = Vector2(INF, INF)
			maximum = Vector2(-INF, -INF)
			for coord in coords:
				minimum.x = minf(minimum.x, float(coord[0]))
				minimum.y = minf(minimum.y, float(coord[1]))
				maximum.x = maxf(maximum.x, float(coord[0]))
				maximum.y = maxf(maximum.y, float(coord[1]))
	var span := Vector2(
		maxf(1.0, maximum.x - minimum.x),
		maxf(1.0, maximum.y - minimum.y)
	)
	var horizontal_padding := clampf(size.x * 0.075, 56.0, 88.0)
	var top_padding := 70.0
	var bottom_padding := 52.0
	var rect := Rect2(
		Vector2(horizontal_padding, top_padding),
		Vector2(
			maxf(1.0, size.x - horizontal_padding * 2.0),
			maxf(1.0, size.y - top_padding - bottom_padding)
		)
	)
	_projection_cache = {
		"viewport_size": size,
		"minimum": minimum,
		"span": span,
		"rect": rect,
		"x_step": rect.size.x / span.x,
		"y_step": rect.size.y / span.y,
	}
	return _projection_cache


func _ellipse_points(center: Vector2, radius: Vector2, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in maxi(12, segments):
		var angle := TAU * float(index) / float(maxi(12, segments))
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points


func _regular_polygon(
	center: Vector2,
	radius: float,
	sides: int,
	rotation: float = 0.0
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in maxi(3, sides):
		var angle := rotation + TAU * float(index) / float(maxi(3, sides))
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


func _draw_closed_polyline(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 2:
		return
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _invalidate_projection() -> void:
	_projection_cache.clear()
	queue_redraw()
