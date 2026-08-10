class_name ExtractionBoardView
extends Control
## 模因远征路线图：保留 11×11 逻辑坐标，将活跃节点投影为铺满画布的探索网络。

signal target_selected(coord: Array)
const MAP_TEXTURE := preload("res://assets/sprites/bg/meme_extraction_map.png")
const VISUAL_GRID_SIZE := 9
const MIN_ZOOM := 0.72
const MAX_ZOOM := 1.72
const REGION_RAIL_HEIGHT := 44.0
const COLOR_BG := Color(0.006, 0.02, 0.033, 0.98)
const COLOR_LINK_HIDDEN := Color(0.34, 0.46, 0.54, 0.15)
const COLOR_LINK_REVEALED := Color("#78aeb8")
const COLOR_LINK_VISITED := Color("#8be5cc")
const COLOR_OUTER := Color("#67d7c2")
const COLOR_DEEP := Color("#a78ad9")
const COLOR_CORE := Color("#e6a95c")
const COLOR_FOG := Color("#314552")
const COLOR_PLAYER := Color("#f4f7fb")
const COLOR_CURSOR := Color("#f1f7f6")
const COLOR_INVALID := Color("#d95365")
const COLOR_REACHABLE := Color("#86f3dd")
var board: Variant = null
var player_coord: Array = []
var cursor_coord: Array = []
var reachable_coords: Array = []
var movement_preview: Dictionary = {}
var world_tick: int = 0
var _hovered_coord: Array = []
var _enemy_icon_cache: Dictionary = {}
var _projection_cache: Dictionary = {}
var _player_icon: Texture2D = null
var zoom_factor := 1.0
var pan_offset := Vector2.ZERO
var _dragging := false
var _drag_button := MOUSE_BUTTON_MIDDLE

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	resized.connect(_invalidate_projection)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# 地图标记应面向玩家；north 素材是背面，仅用于真实朝北移动动画。
	_player_icon = ArtCatalog.player_map_texture("mimo_extraction", "south")


func set_snapshot(next_board: Variant, next_player_coord: Array, next_world_tick: int = 0) -> void:
	board = next_board
	player_coord = next_player_coord.duplicate()
	world_tick = next_world_tick
	_projection_cache.clear()
	pan_offset = _clamp_pan(pan_offset)
	if cursor_coord.is_empty() or board == null or not board.has_active_coord(cursor_coord):
		cursor_coord = player_coord.duplicate()
	queue_redraw()


func set_preview(preview: Dictionary) -> void:
	movement_preview = preview.duplicate(true)
	queue_redraw()


func set_reachable_coords(coords: Array) -> void:
	reachable_coords = coords.duplicate(true)
	queue_redraw()


func set_cursor_coord(coord: Array) -> void:
	if board != null and board.has_active_coord(coord):
		cursor_coord = coord.duplicate()
		queue_redraw()


func visual_point_count() -> int:
	return VISUAL_GRID_SIZE * VISUAL_GRID_SIZE


func get_zoom_factor() -> float:
	return zoom_factor


func zoom_in(pivot: Vector2 = Vector2(-1, -1)) -> void:
	_adjust_zoom(0.12, pivot)


func zoom_out(pivot: Vector2 = Vector2(-1, -1)) -> void:
	_adjust_zoom(-0.12, pivot)


func reset_view() -> void:
	zoom_factor = 1.0
	pan_offset = Vector2.ZERO
	queue_redraw()


func pan_by(delta: Vector2) -> void:
	pan_offset = _clamp_pan(pan_offset + delta)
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
		if _dragging:
			pan_offset = _clamp_pan(pan_offset + motion.relative)
			queue_redraw()
			accept_event()
			return
		var coord := _coord_at_position(motion.position)
		if coord != _hovered_coord:
			_hovered_coord = coord
			queue_redraw()
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_WHEEL_UP and click.pressed:
			_adjust_zoom(0.12, click.position)
			accept_event()
			return
		if click.button_index == MOUSE_BUTTON_WHEEL_DOWN and click.pressed:
			_adjust_zoom(-0.12, click.position)
			accept_event()
			return
		if click.button_index == _drag_button:
			_dragging = click.pressed
			if _dragging:
				grab_focus()
			accept_event()
			return
		if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
			var coord := _coord_at_position(click.position)
			if not coord.is_empty():
				cursor_coord = coord.duplicate()
				target_selected.emit(coord.duplicate())
				accept_event()
				queue_redraw()
				return


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG, true)
	if board == null:
		return
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	if MAP_TEXTURE != null:
		draw_texture_rect(MAP_TEXTURE, map_rect, false, Color(0.5, 0.64, 0.66, 0.88))
		draw_rect(map_rect, Color(0.006, 0.024, 0.04, 0.4), true)
	_draw_map_atmosphere(map_rect)
	draw_rect(map_rect, Color("#8bc7c8", 0.24), false, 1.0)
	_draw_region_field()
	_draw_sector_labels(map_rect)
	_draw_links()
	_draw_fog_pools(map_rect)
	_draw_preview()
	_draw_cells()
	_draw_entities()
	_draw_player()
	_draw_region_legend()
	_draw_scan_status()
	_draw_map_legend()


func _draw_map_atmosphere(map_rect: Rect2) -> void:
	var top_fade := PackedVector2Array([
		map_rect.position,
		map_rect.position + Vector2(map_rect.size.x, 0),
		map_rect.position + Vector2(map_rect.size.x, map_rect.size.y * 0.22),
		map_rect.position + Vector2(0, map_rect.size.y * 0.34),
	])
	draw_colored_polygon(top_fade, Color(0.015, 0.055, 0.08, 0.36))
	var lower_fade := PackedVector2Array([
		map_rect.position + Vector2(0, map_rect.size.y * 0.72),
		map_rect.position + map_rect.size,
		map_rect.position + Vector2(map_rect.size.x, map_rect.size.y * 0.45),
		map_rect.position + Vector2(0, map_rect.size.y * 0.58),
	])
	draw_colored_polygon(lower_fade, Color(0.002, 0.012, 0.023, 0.34))
	for index in 7:
		var y := map_rect.position.y + map_rect.size.y * (0.12 + float(index) * 0.125)
		draw_line(
			Vector2(map_rect.position.x, y),
			Vector2(map_rect.end.x, y - map_rect.size.y * 0.025),
			Color(0.56, 0.78, 0.79, 0.035),
			1.0,
			true
		)


func _draw_sector_labels(map_rect: Rect2) -> void:
	var sectors: Array[Dictionary] = [
		{"anchor": Vector2(0.08, 0.17), "code": "01", "name": "回声浅滩"},
		{"anchor": Vector2(0.52, 0.13), "code": "02", "name": "旧档残片"},
		{"anchor": Vector2(0.42, 0.52), "code": "04", "name": "记录水庭"},
		{"anchor": Vector2(0.12, 0.7), "code": "05", "name": "漂移边界"},
		{"anchor": Vector2(0.58, 0.82), "code": "07", "name": "版本聚合"},
		{"anchor": Vector2(0.82, 0.67), "code": "09", "name": "概率庭院"},
	]
	var font := ThemeDB.fallback_font
	for sector in sectors:
		var anchor: Vector2 = sector.get("anchor", Vector2.ZERO)
		var position: Vector2 = map_rect.position + map_rect.size * anchor
		var code := str(sector.get("code", "00"))
		var name := str(sector.get("name", "未命名区"))
		draw_string(
			font,
			position + Vector2(1, 1),
			"%s  %s" % [code, name],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			Color(0.0, 0.0, 0.0, 0.68)
		)
		draw_string(
			font,
			position,
			"%s  %s" % [code, name],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			Color(0.78, 0.86, 0.85, 0.58)
		)


func _draw_region_field() -> void:
	var metrics := _projection_metrics()
	var map_rect: Rect2 = metrics.get("rect", Rect2())
	draw_rect(map_rect.grow(16.0), Color(0.018, 0.055, 0.082, 0.12), true)
	var center := _coord_to_position([5, 5])
	var x_step := float(metrics.get("x_step", 1.0))
	var y_step := float(metrics.get("y_step", 1.0))
	var deep_radius := Vector2(x_step * 3.2, y_step * 3.2) * zoom_factor
	var core_radius := Vector2(x_step * 1.35, y_step * 1.35) * zoom_factor
	var deep_points := _ellipse_points(center, deep_radius, 48)
	var core_points := _ellipse_points(center, core_radius, 40)
	draw_colored_polygon(deep_points, Color(COLOR_DEEP, 0.04))
	draw_colored_polygon(core_points, Color(COLOR_CORE, 0.065))
	_draw_closed_polyline(deep_points, Color(COLOR_DEEP, 0.16), 1.0)
	_draw_closed_polyline(core_points, Color(COLOR_CORE, 0.3), 1.5)

	if str(board.template_id) == "mx_central_fault":
		var fault_start := map_rect.position + Vector2(map_rect.size.x * 0.08, map_rect.size.y * 0.72)
		var fault_end := map_rect.position + Vector2(map_rect.size.x * 0.92, map_rect.size.y * 0.28)
		draw_line(fault_start, fault_end, Color(COLOR_DEEP, 0.08), 28.0, true)
		draw_dashed_line(fault_start, fault_end, Color(COLOR_DEEP, 0.3), 2.0, 12.0, true, true)


func _draw_region_legend() -> void:
	draw_rect(Rect2(0, 0, size.x, REGION_RAIL_HEIGHT), Color(0.003, 0.014, 0.024, 0.94), true)
	draw_line(
		Vector2(0, REGION_RAIL_HEIGHT),
		Vector2(size.x, REGION_RAIL_HEIGHT),
		Color(COLOR_OUTER, 0.42),
		1.0,
		true
	)
	_draw_region_tag(Vector2(18, 7), "01  外缘回收带", COLOR_OUTER)
	_draw_region_tag(Vector2(176, 7), "02  深层噪声带", COLOR_DEEP)
	_draw_region_tag(Vector2(334, 7), "03  核心污染区", COLOR_CORE)


func _draw_region_tag(position: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	var rect := Rect2(position, text_size + Vector2(25, 10))
	draw_rect(rect, Color("#07131f", 0.94), true)
	draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)), color, true)
	draw_rect(rect, Color(color, 0.5), false, 1.0)
	draw_string(
		font,
		rect.position + Vector2(14, rect.size.y - 7),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color("#dbe9ef")
	)


func _draw_scan_status() -> void:
	if board == null:
		return
	var revealed_count := 0
	for cell in board.cells:
		if bool(cell.get("revealed", false)):
			revealed_count += 1
	var text := "观测 %02d/%02d　·　可达 %02d" % [
		revealed_count,
		board.get_active_coords().size(),
		reachable_coords.size(),
	]
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var rect := Rect2(
		Vector2(size.x - text_size.x - 38.0, 7.0),
		text_size + Vector2(22.0, 10.0)
	)
	draw_rect(rect, Color("#07131f", 0.94), true)
	draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), COLOR_REACHABLE, true)
	draw_rect(rect, Color(COLOR_REACHABLE, 0.5), false, 1.0)
	draw_string(
		font,
		rect.position + Vector2(12.0, rect.size.y - 7.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color("#c6e6e2")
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
			var macro_route: bool = (
				"macro_route" in cell.get("terrain_tags", [])
				and "macro_route" in neighbor_cell.get("terrain_tags", [])
			)
			var both_revealed := (
				bool(cell.get("revealed", false))
				and bool(neighbor_cell.get("revealed", false))
			)
			var start := _coord_to_position(coord)
			var finish := _coord_to_position(neighbor)
			var curve := _link_curve_points(start, finish, link_key)
			if both_revealed:
				var both_visited := (
					bool(cell.get("visited", false))
					and bool(neighbor_cell.get("visited", false))
				)
				var color := COLOR_LINK_VISITED if both_visited else COLOR_LINK_REVEALED
				draw_polyline(curve, Color(color, 0.1), 7.0, true)
				draw_polyline(curve, color, 2.1 if both_visited else 1.5, true)
				var midpoint := curve[curve.size() / 2]
				draw_colored_polygon(
					_regular_polygon(midpoint, 2.3, 4, 0.0), Color(color, 0.82)
				)
			elif macro_route:
				_draw_dashed_polyline(curve, Color("#76c8d5", 0.28), 1.2, 9.0)
			else:
				draw_dashed_line(start, finish, COLOR_LINK_HIDDEN, 0.8, 10.0, true, true)


func _draw_fog_pools(map_rect: Rect2) -> void:
	for cell in board.cells:
		if bool(cell.get("revealed", false)):
			continue
		var position := _coord_to_position(cell.get("coord", []))
		if not map_rect.grow(32.0).has_point(position):
			continue
		draw_circle(position, 34.0, Color(0.0, 0.015, 0.022, 0.08))
		draw_circle(position, 24.0, Color(0.0, 0.012, 0.018, 0.11))


func _link_curve_points(start: Vector2, finish: Vector2, link_key: String) -> PackedVector2Array:
	var offset := finish - start
	var perpendicular := Vector2(-offset.y, offset.x).normalized()
	var bend_direction := -1.0 if abs(link_key.hash()) % 2 == 0 else 1.0
	var bend := perpendicular * minf(12.0, offset.length() * 0.08) * bend_direction
	var points := PackedVector2Array()
	for index in 7:
		var t := float(index) / 6.0
		var point := start.lerp(finish, t) + bend * sin(t * PI)
		points.append(point)
	return points


func _draw_dashed_polyline(
	points: PackedVector2Array,
	color: Color,
	width: float,
	dash_length: float
) -> void:
	var traveled := 0.0
	for index in points.size() - 1:
		var start := points[index]
		var finish := points[index + 1]
		var length := start.distance_to(finish)
		if length <= 0.01:
			continue
		var direction := (finish - start) / length
		var cursor := 0.0
		while cursor < length:
			var global_cursor := traveled + cursor
			var in_dash := fmod(global_cursor, dash_length * 2.0) < dash_length
			var step := minf(dash_length * 0.5, length - cursor)
			if in_dash:
				draw_line(start + direction * cursor, start + direction * (cursor + step), color, width, true)
			cursor += step
		traveled += length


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
				var echo := _regular_polygon(next, 29.0, 4, 0.0)
				draw_colored_polygon(echo, Color(color, 0.1))
				_draw_closed_polyline(echo, color, 2.4)
			_:
				draw_line(previous, next, Color(color, 0.16), 13.0, true)
				draw_line(previous, next, color, 5.0, true)
		previous = next


func _draw_cells() -> void:
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		var position := _coord_to_position(coord)
		if not map_rect.grow(28.0).has_point(position):
			continue
		var revealed := bool(cell.get("revealed", false))
		var macro_route: bool = "macro_route" in cell.get("terrain_tags", [])
		var node_color := (
			_zone_color(str(cell.get("zone", "outer")))
			if revealed
			else (
				Color(_zone_color(str(cell.get("zone", "outer"))), 0.62)
				if macro_route
				else Color("#8095a3", 0.5)
			)
		)
		var node_type := str(cell.get("node_type", "empty"))
		var emphasized := revealed and node_type in [
			"start",
			"exit_candidate",
			"boss",
			"elite",
			"merchant",
			"safe_house",
		]
		var selected := coord == cursor_coord
		var hovered := coord == _hovered_coord
		var reachable := revealed and coord in reachable_coords
		var radius := 17.0 if emphasized else (13.0 if revealed else 9.0)
		if selected:
			radius += 2.0
		var glow := _regular_polygon(position, radius + 8.0, 4, 0.0)
		draw_colored_polygon(glow, Color(node_color, 0.075 if revealed else 0.026))
		if node_type in ["boss", "elite", "exit_candidate"] and revealed:
			var critical_frame := _regular_polygon(position, radius + 2.0, 6, PI / 6.0)
			draw_colored_polygon(critical_frame, Color("#07121d", 0.94))
			_draw_closed_polyline(critical_frame, Color(node_color, 0.96), 2.2)
			_draw_closed_polyline(
				_regular_polygon(position, radius - 3.0, 6, PI / 6.0),
				Color(node_color, 0.42),
				1.0
			)
		elif revealed:
			var diamond := _regular_polygon(position, radius + 1.0, 4, 0.0)
			draw_colored_polygon(diamond, Color("#07141d", 0.92))
			_draw_closed_polyline(diamond, Color(node_color, 0.96), 1.8)
			_draw_closed_polyline(
				_regular_polygon(position, radius - 3.0, 4, 0.0),
				Color(node_color, 0.38),
				0.9
			)
		else:
			var unknown_frame := _regular_polygon(position, radius, 4, 0.0)
			draw_colored_polygon(unknown_frame, Color("#07131c", 0.74))
			_draw_closed_polyline(unknown_frame, node_color, 1.15)
			draw_colored_polygon(
				_regular_polygon(position, 2.7, 4, 0.0), Color(node_color, 0.78)
			)
		if bool(cell.get("visited", false)):
			_draw_closed_polyline(
				_regular_polygon(position, radius + 5.0, 4, 0.0), COLOR_LINK_VISITED, 1.35
			)
		if revealed:
			_draw_node_pictogram(position, node_type, Color("#eef6f5"), radius)
		if reachable and not selected:
			draw_arc(position, radius + 7.0, -PI * 0.82, PI * 0.82, 24, COLOR_REACHABLE, 1.7, true)
			draw_colored_polygon(
				PackedVector2Array([
					position + Vector2(radius + 4.0, -4.0),
					position + Vector2(radius + 10.0, 0.0),
					position + Vector2(radius + 4.0, 4.0),
				]),
				COLOR_REACHABLE
			)
		if selected:
			_draw_target_brackets(position, radius + 9.0, COLOR_CURSOR)
		elif hovered:
			_draw_closed_polyline(
				_regular_polygon(position, radius + 5.0, 4, 0.0), COLOR_LINK_VISITED, 1.2
			)
		if revealed and (emphasized or selected):
			_draw_node_label(position, _node_name(node_type), node_color)


func _draw_node_pictogram(
	position: Vector2,
	node_type: String,
	color: Color,
	radius: float
) -> void:
	var scale := clampf(radius / 13.0, 0.9, 1.25)
	var half := 5.0 * scale
	match node_type:
		"start":
			_draw_closed_polyline(_regular_polygon(position, half + 1.0, 4, 0.0), color, 1.5)
			draw_colored_polygon(_regular_polygon(position, 2.2 * scale, 4, 0.0), color)
		"exit_candidate":
			_draw_chevron(position + Vector2(-2.5 * scale, 0), scale, color)
			_draw_chevron(position + Vector2(2.5 * scale, 0), scale, color)
		"boss":
			_draw_closed_polyline(_regular_polygon(position, half + 1.0, 4, 0.0), color, 1.6)
			draw_line(position + Vector2(-half, -half), position + Vector2(half, half), color, 1.5, true)
			draw_line(position + Vector2(half, -half), position + Vector2(-half, half), color, 1.5, true)
		"battle", "elite":
			draw_line(position + Vector2(-half, half), position + Vector2(half, -half), color, 1.7, true)
			draw_line(position + Vector2(-half, -half), position + Vector2(half, half), color, 1.7, true)
			draw_colored_polygon(_regular_polygon(position, 2.0 * scale, 4, 0.0), color)
		"loot", "treasure":
			var box := Rect2(position - Vector2(half, half * 0.72), Vector2(half * 2.0, half * 1.45))
			draw_rect(box, Color("#07141d"), true)
			draw_rect(box, color, false, 1.4)
			draw_line(position + Vector2(-half, -half * 0.72), position, color, 1.0, true)
			draw_line(position + Vector2(half, -half * 0.72), position, color, 1.0, true)
		"merchant":
			draw_line(position + Vector2(-half, half), position + Vector2(half, -half), color, 2.0, true)
			draw_rect(Rect2(position + Vector2(half - 2.0, -half - 1.0), Vector2(3, 3)), color, false, 1.0)
		"safe_house":
			var shield := PackedVector2Array([
				position + Vector2(0, -half - 1.0),
				position + Vector2(half, -half * 0.45),
				position + Vector2(half * 0.72, half * 0.65),
				position + Vector2(0, half + 1.0),
				position + Vector2(-half * 0.72, half * 0.65),
				position + Vector2(-half, -half * 0.45),
			])
			_draw_closed_polyline(shield, color, 1.4)
		"upgrade":
			draw_line(position + Vector2(-half, 2), position, color, 1.7, true)
			draw_line(position, position + Vector2(half, 2), color, 1.7, true)
			draw_line(position, position + Vector2(0, half), color, 1.7, true)
		"event":
			draw_line(position + Vector2(0, -half), position + Vector2(0, 1), color, 1.8, true)
			draw_colored_polygon(_regular_polygon(position + Vector2(0, half), 1.6, 4, 0.0), color)
		"teleport":
			var offsets: Array[Vector2] = [
				Vector2(-half, 0), Vector2(half, 0), Vector2(0, -half), Vector2(0, half),
			]
			for offset in offsets:
				draw_colored_polygon(_regular_polygon(position + offset, 1.7, 4, 0.0), color)
		_:
			_draw_closed_polyline(_regular_polygon(position, half, 4, 0.0), color, 1.35)
			draw_colored_polygon(_regular_polygon(position, 1.8, 4, 0.0), color)


func _draw_chevron(position: Vector2, scale: float, color: Color) -> void:
	draw_polyline(
		PackedVector2Array([
			position + Vector2(-2.5, -4.0) * scale,
			position + Vector2(2.0, 0.0) * scale,
			position + Vector2(-2.5, 4.0) * scale,
		]),
		color,
		1.6,
		true
	)


func _draw_target_brackets(position: Vector2, radius: float, color: Color) -> void:
	var arm := 7.0
	var corners: Array[Vector2] = [
		Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1),
	]
	for corner in corners:
		var origin: Vector2 = position + corner * radius
		draw_line(origin, origin - Vector2(corner.x * arm, 0), color, 1.8, true)
		draw_line(origin, origin - Vector2(0, corner.y * arm), color, 1.8, true)


func _draw_player() -> void:
	if player_coord.size() != 2:
		return
	var position := _coord_to_position(player_coord)
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	if not map_rect.grow(34.0).has_point(position):
		return
	var outer := _regular_polygon(position, 22.0, 4, 0.0)
	var inner := _regular_polygon(position, 13.0, 4, 0.0)
	draw_colored_polygon(outer, Color(COLOR_PLAYER, 0.12))
	_draw_closed_polyline(outer, Color(COLOR_PLAYER, 0.94), 2.2)
	draw_colored_polygon(inner, Color("#17333b", 0.92))
	_draw_closed_polyline(inner, Color(COLOR_OUTER, 0.95), 1.8)
	draw_line(position + Vector2(-6, 0), position + Vector2(6, 0), COLOR_PLAYER, 1.6, true)
	draw_line(position + Vector2(0, -6), position + Vector2(0, 6), COLOR_PLAYER, 1.6, true)
	_draw_target_brackets(position, 28.0, Color(COLOR_OUTER, 0.92))


func _draw_entities() -> void:
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	for entity in board.entities:
		var coord: Array = entity.get("coord", [])
		var cell: Dictionary = board.get_cell(coord)
		if bool(entity.get("hidden", false)) and not bool(cell.get("revealed", false)):
			continue
		var position := _coord_to_position(coord)
		if not map_rect.grow(32.0).has_point(position):
			continue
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
			var next_marker := _regular_polygon(next_position, 11.0, 4, 0.0)
			draw_colored_polygon(next_marker, Color(color, 0.1))
			_draw_closed_polyline(next_marker, Color(color, 0.66), 1.5)
		var icon := _get_enemy_icon(enemy_id)
		var enemy_frame := _regular_polygon(position, 21.0, 4, 0.0)
		var enemy_inner := _regular_polygon(position, 16.0, 4, 0.0)
		draw_colored_polygon(enemy_frame, Color("#05090f", 0.96))
		_draw_closed_polyline(enemy_frame, color, 2.2)
		draw_colored_polygon(enemy_inner, Color(color, 0.16))
		_draw_closed_polyline(enemy_inner, Color(color, 0.62), 1.0)
		if icon != null:
			var icon_rect := Rect2(position - Vector2(13, 13), Vector2(26, 26))
			draw_texture_rect(icon, icon_rect, false, Color.WHITE)
		else:
			var rect := Rect2(position - Vector2(11, 11), Vector2(22, 22))
			draw_rect(rect, Color("#080b12"), true)
			draw_rect(rect.grow(-3.0), color, true)
		_draw_intent_icon(position + Vector2(-17, -16), str(entity.get("behavior", "")), color)
		var remaining := maxi(0, int(entity.get("next_action_tick", 0)) - world_tick)
		if remaining <= 9:
			var counter_position := position + Vector2(17, -16)
			draw_colored_polygon(
				_regular_polygon(counter_position, 8.0, 4, 0.0), Color("#07111c", 0.96)
			)
			draw_string(
				ThemeDB.fallback_font,
				counter_position + Vector2(-3, 3),
				str(remaining),
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				10,
				color
			)


func _get_enemy_icon(enemy_id: String) -> Texture2D:
	if _enemy_icon_cache.has(enemy_id):
		return _enemy_icon_cache[enemy_id] as Texture2D
	var texture := ArtCatalog.enemy_map_texture(enemy_id)
	_enemy_icon_cache[enemy_id] = texture
	return texture


func _draw_intent_icon(position: Vector2, behavior: String, color: Color) -> void:
	var frame := _regular_polygon(position, 9.0, 4, 0.0)
	draw_colored_polygon(frame, Color("#07111c", 0.96))
	_draw_closed_polyline(frame, Color(color, 0.76), 1.2)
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
	var best_distance := clampf(38.0 * zoom_factor, 17.0, 68.0)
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
	normalized = _warp_normalized_coord(normalized, coord)
	return _transform_point(rect.position + normalized * rect.size, rect.get_center())


func _warp_normalized_coord(normalized: Vector2, coord: Array) -> Vector2:
	# 固定扰动打破棋盘方格感，同时保持同一坐标在存档之间稳定。
	var x := int(coord[0])
	var y := int(coord[1])
	var edge_fade := 0.35 + 0.65 * sin(clampf(normalized.x, 0.0, 1.0) * PI) * sin(
		clampf(normalized.y, 0.0, 1.0) * PI
	)
	var jitter := Vector2(
		sin(float(x * 17 + y * 31) * 0.71),
		cos(float(x * 29 - y * 13) * 0.63)
	) * 0.046 * edge_fade
	var route_bend := Vector2(
		sin(normalized.y * TAU * 1.35) * 0.036,
		cos(normalized.x * TAU * 1.15) * 0.03
	) * edge_fade
	var warped := normalized + jitter + route_bend
	return Vector2(clampf(warped.x, 0.01, 0.99), clampf(warped.y, 0.01, 0.99))


func _transform_point(point: Vector2, center: Vector2) -> Vector2:
	return center + (point - center) * zoom_factor + pan_offset


func _adjust_zoom(delta: float, pivot: Vector2 = Vector2(-1, -1)) -> void:
	var next_zoom := clampf(zoom_factor + delta, MIN_ZOOM, MAX_ZOOM)
	if is_equal_approx(next_zoom, zoom_factor):
		return
	var rect: Rect2 = _projection_metrics().get("rect", Rect2())
	var center := rect.get_center()
	var focus := pivot if rect.has_point(pivot) else center
	var base_focus := center + (focus - center - pan_offset) / zoom_factor
	zoom_factor = next_zoom
	pan_offset = focus - center - (base_focus - center) * zoom_factor
	pan_offset = _clamp_pan(pan_offset)
	queue_redraw()


func _clamp_pan(value: Vector2) -> Vector2:
	if _projection_cache.is_empty() and size != Vector2.ZERO:
		_projection_metrics()
	var rect: Rect2 = _projection_cache.get("rect", Rect2())
	if rect.size == Vector2.ZERO:
		return value
	var max_x := maxf(0.0, (zoom_factor - 1.0) * rect.size.x * 0.5 + 36.0)
	var max_y := maxf(0.0, (zoom_factor - 1.0) * rect.size.y * 0.5 + 36.0)
	return Vector2(clampf(value.x, -max_x, max_x), clampf(value.y, -max_y, max_y))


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
	var vertical_offset := -34.0 if position.y > size.y - 72.0 else 18.0
	var rect := Rect2(
		position + Vector2(-text_size.x * 0.5 - 9.0, vertical_offset),
		text_size + Vector2(18.0, 8.0)
	)
	draw_rect(rect, Color(0.01, 0.032, 0.047, 0.94), true)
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
	var text := "◇ 已解码　◖ 可达节点　· 未知信号　┄ 迷雾链路　⌖ 玩家位置　滚轮缩放 · 中键拖拽"
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var legend_rect := Rect2(Vector2(14, size.y - 30), text_size + Vector2(20, 12))
	draw_rect(legend_rect, Color(0.008, 0.025, 0.042, 0.88), true)
	draw_rect(legend_rect, Color(COLOR_OUTER, 0.32), false, 1.0)
	draw_string(
		font,
		legend_rect.position + Vector2(10, legend_rect.size.y - 7),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color("#a9bbc6")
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
	var horizontal_padding := clampf(size.x * 0.045, 30.0, 58.0)
	var top_padding := REGION_RAIL_HEIGHT + 28.0
	var bottom_padding := 40.0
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
	pan_offset = _clamp_pan(pan_offset)
	queue_redraw()
