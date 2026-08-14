class_name ExtractionBoardView
extends Control
## 模因远征路线图：保留 11×11 逻辑坐标，将活跃节点投影为铺满画布的探索网络。

signal target_selected(coord: Array)
signal world_response_started(moved_count: int, deployed_count: int)
signal world_response_finished()
const MAP_TEXTURE := preload("res://assets/sprites/bg/meme_extraction_map.png")
const VISUAL_GRID_SIZE := 9
const LAYOUT_RELAXATION_STEPS := 144
const LAYOUT_OVERLAP_EPSILON := 0.2
const LAYOUT_CLEARANCE_MARGIN := 1.5
const MIN_ZOOM := 1.0
const MAX_ZOOM := 1.72
const POINTER_DRAG_THRESHOLD := 7.0
const MIN_VIEW_PAN_MARGIN := 48.0
const REGION_RAIL_HEIGHT := 56.0
const ROUTE_FEEDBACK_TRAVEL_SECONDS := 0.22
const ROUTE_FEEDBACK_FADE_SECONDS := 0.18
const WORLD_RESPONSE_DELAY_SECONDS := 0.24
const WORLD_RESPONSE_TRAVEL_SECONDS := 0.34
const WORLD_RESPONSE_HOLD_SECONDS := 0.14
const WORLD_RESPONSE_FADE_SECONDS := 0.18
const WORLD_RESPONSE_MOVE_WINDOW_FRACTION := 0.38
const ENTITY_TOKEN_OFFSET := 24.0
const ENTITY_TOKEN_RADIUS := 14.0
const ENTITY_COMPACT_RADIUS := 12.0
const ENTITY_TOKEN_MIN_SPACING := 40.0
const ENTITY_PLAYER_MIN_SPACING := 40.0
const ENTITY_NODE_SELECTION_MARGIN := 2.5
const ENTITY_COUNTER_FONT_SIZE := 12
const ENTITY_COUNTER_HEIGHT := 19.0
const ENTITY_BADGE_FONT_SIZE := 10
const ENTITY_BADGE_RADIUS := 5.8
const FOCUS_CANDIDATE_BADGE_RADIUS := 10.0
const FOCUS_CANDIDATE_BADGE_FONT_SIZE := 12
const FOCUS_CANDIDATE_LABELS := ["A", "B", "C"]
const LAYOUT_EDGE_MIN := 0.02
const LAYOUT_EDGE_MAX := 0.98
const LAYOUT_FOCAL_POINT := Vector2(0.5, 0.54)
const NODE_RADIUS_UNKNOWN := 14.5
const NODE_RADIUS_CONTEXT_UNKNOWN := 11.0
const NODE_RADIUS_REMOTE_ROUTE_UNKNOWN := 11.0
const NODE_RADIUS_REMOTE_UNKNOWN := 8.0
const NODE_RADIUS_REVEALED := 18.0
const NODE_RADIUS_EMPHASIZED := 21.0
const UNKNOWN_CONTEXT_GRID_DISTANCE := 3
const UNKNOWN_ALPHA_PRIMARY := 0.9
const UNKNOWN_ALPHA_CONTEXT := 0.56
const UNKNOWN_ALPHA_REMOTE_ROUTE := 0.4
const UNKNOWN_ALPHA_REMOTE := 0.24
const COLOR_BG := Color(0.006, 0.02, 0.033, 0.98)
const COLOR_LINK_HIDDEN := Color("#7896a2")
const COLOR_LINK_REVEALED := Color("#78aeb8")
const COLOR_LINK_VISITED := Color("#8be5cc")
const COLOR_OUTER := Color("#67d7c2")
const COLOR_DEEP := Color("#a78ad9")
const COLOR_CORE := Color("#e6a95c")
const COLOR_FOG := Color("#314552")
const COLOR_UNRESOLVED := Color("#9187ad")
const COLOR_ROUTE_UNKNOWN := Color("#b4c1cb")
const COLOR_PLAYER := Color("#f4f7fb")
const COLOR_CURSOR := Color("#f1f7f6")
const COLOR_INVALID := Color("#d95365")
var board: Variant = null
var player_coord: Array = []
var cursor_coord: Array = []
var movement_preview: Dictionary = {}
var reachable_coord_keys: Dictionary = {}
var focus_reachable_coord_keys: Dictionary = {}
var focus_reachable_coord_order: Array[Array] = []
var displayed_coord_keys: Dictionary = {}
var world_tick: int = 0
var _hovered_coord: Array = []
var _projection_cache: Dictionary = {}
var _player_icon: Texture2D = null
var zoom_factor := 1.0
var pan_offset := Vector2.ZERO
var _dragging := false
var _active_drag_button := MOUSE_BUTTON_NONE
var _drag_origin := Vector2.ZERO
var _pressed_coord: Array = []
var _layout_anchor_coord: Array = []
var _layout_normalized_cache: Dictionary = {}
var _layout_cache_viewport_size := Vector2.ZERO
var _active_node_screen_position_cache: Dictionary = {}
var _active_node_visual_radius_cache: Dictionary = {}
var _entity_token_position_cache: Dictionary = {}
var _entity_token_slot_memory: Dictionary = {}
var _selection_feedback_coord: Array = []
var _selection_feedback_progress := 0.0
var _selection_feedback_tween: Tween = null
var _route_feedback_from: Array = []
var _route_feedback_to: Array = []
var _route_feedback_progress := 0.0
var _route_feedback_alpha := 0.0
var _route_feedback_color := COLOR_OUTER
var _route_feedback_tween: Tween = null
var _world_response_moves: Array[Dictionary] = []
var _world_response_deployed_ids: Array[String] = []
var _world_response_progress := 0.0
var _world_response_alpha := 0.0
var _world_response_tween: Tween = null

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	tooltip_text = "按住左键拖动地图 · 滚轮缩放 · 单击节点查看档案"
	resized.connect(_invalidate_projection)
	mouse_exited.connect(_clear_hover_focus)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# 地图标记应面向玩家；north 素材是背面，仅用于真实朝北移动动画。
	_player_icon = ArtCatalog.player_map_texture("mimo_extraction", "south")


func set_snapshot(next_board: Variant, next_player_coord: Array, next_world_tick: int = 0) -> void:
	var board_changed: bool = board != next_board
	board = next_board
	player_coord = next_player_coord.duplicate()
	world_tick = next_world_tick
	if board_changed or _layout_anchor_coord.is_empty():
		_layout_anchor_coord = _find_layout_anchor(next_player_coord)
		_layout_normalized_cache.clear()
	if board_changed:
		_entity_token_slot_memory.clear()
	_projection_cache.clear()
	_clear_static_node_geometry_cache()
	_entity_token_position_cache.clear()
	pan_offset = _clamp_pan(pan_offset)
	if cursor_coord.is_empty() or board == null or not board.has_active_coord(cursor_coord):
		cursor_coord = player_coord.duplicate()
	queue_redraw()


func set_preview(preview: Dictionary) -> void:
	movement_preview = preview.duplicate(true)
	queue_redraw()


func set_reachable_coords(coords: Array, focus_coords: Array = []) -> void:
	reachable_coord_keys.clear()
	focus_reachable_coord_keys.clear()
	focus_reachable_coord_order.clear()
	if board != null:
		for coord in coords:
			reachable_coord_keys[board.coord_key(coord)] = true
		var visible_focus_coords := focus_coords if not focus_coords.is_empty() else coords
		for coord in visible_focus_coords:
			var key: String = board.coord_key(coord)
			if reachable_coord_keys.has(key):
				focus_reachable_coord_keys[key] = true
				focus_reachable_coord_order.append((coord as Array).duplicate())
	queue_redraw()


func focus_candidate_label(coord: Array) -> String:
	for index in focus_reachable_coord_order.size():
		if focus_reachable_coord_order[index] == coord:
			return (
				str(FOCUS_CANDIDATE_LABELS[index])
				if index < FOCUS_CANDIDATE_LABELS.size()
				else ""
			)
	return ""


func selected_route_coord() -> Array:
	if not bool(movement_preview.get("valid", false)):
		return []
	var path: Array = movement_preview.get("path", [])
	if path.is_empty():
		return []
	return (path[path.size() - 1] as Array).duplicate()


func selected_focus_candidate_label() -> String:
	return focus_candidate_label(selected_route_coord())


func set_cursor_coord(coord: Array) -> void:
	if board != null and board.has_active_coord(coord):
		cursor_coord = coord.duplicate()
		queue_redraw()


func reset_navigation_focus(coord: Array) -> void:
	if board == null or not board.has_active_coord(coord):
		return
	cursor_coord = coord.duplicate()
	_hovered_coord.clear()
	if _selection_feedback_tween != null and _selection_feedback_tween.is_valid():
		_selection_feedback_tween.kill()
	_selection_feedback_tween = null
	_selection_feedback_coord.clear()
	_selection_feedback_progress = 0.0
	queue_redraw()


func _clear_hover_focus() -> void:
	if _hovered_coord.is_empty():
		return
	_hovered_coord.clear()
	queue_redraw()


func pulse_selection(coord: Array) -> void:
	if board == null or not board.has_active_coord(coord):
		return
	if _selection_feedback_tween != null and _selection_feedback_tween.is_valid():
		_selection_feedback_tween.kill()
	_selection_feedback_coord = coord.duplicate()
	_selection_feedback_progress = 0.0
	queue_redraw()
	if Settings.reduced_motion:
		_selection_feedback_progress = 0.45
		queue_redraw()
		_selection_feedback_tween = create_tween()
		_selection_feedback_tween.tween_interval(0.24)
		_selection_feedback_tween.tween_callback(_clear_selection_feedback)
		return
	_selection_feedback_tween = create_tween()
	_selection_feedback_tween.tween_method(
		_set_selection_feedback_progress, 0.0, 1.0, 0.24
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_selection_feedback_tween.tween_callback(_clear_selection_feedback)


func play_route_feedback(from_coord: Array, to_coord: Array, path_mode: String = "trace") -> void:
	if (
		board == null
		or not board.has_active_coord(from_coord)
		or not board.has_active_coord(to_coord)
	):
		return
	if _route_feedback_tween != null and _route_feedback_tween.is_valid():
		_route_feedback_tween.kill()
	_route_feedback_from = from_coord.duplicate()
	_route_feedback_to = to_coord.duplicate()
	_route_feedback_progress = 1.0 if Settings.reduced_motion else 0.0
	_route_feedback_alpha = 1.0
	_route_feedback_color = _preview_color(path_mode)
	queue_redraw()
	_route_feedback_tween = create_tween()
	if not Settings.reduced_motion:
		_route_feedback_tween.tween_method(
			_set_route_feedback_progress,
			0.0,
			1.0,
			ROUTE_FEEDBACK_TRAVEL_SECONDS
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_route_feedback_tween.tween_method(
		_set_route_feedback_alpha,
		1.0,
		0.0,
		ROUTE_FEEDBACK_FADE_SECONDS
	)
	_route_feedback_tween.tween_callback(_clear_route_feedback)


func is_selection_feedback_active() -> bool:
	return not _selection_feedback_coord.is_empty()


func is_route_feedback_active() -> bool:
	return not _route_feedback_from.is_empty() and not _route_feedback_to.is_empty()


func player_visual_position() -> Vector2:
	if player_coord.size() != 2:
		return Vector2.ZERO
	if not is_route_feedback_active():
		return _coord_to_position(player_coord)
	return _coord_to_position(_route_feedback_from).lerp(
		_coord_to_position(_route_feedback_to),
		clampf(_route_feedback_progress, 0.0, 1.0)
	)


func play_world_response_feedback(moves: Array, deployed_ids: Array) -> void:
	if _world_response_tween != null and _world_response_tween.is_valid():
		_world_response_tween.kill()
	_world_response_moves.clear()
	_world_response_deployed_ids.clear()
	for raw_move in moves:
		if raw_move is not Dictionary:
			continue
		var move: Dictionary = raw_move
		var from_coord: Array = move.get("from", [])
		var to_coord: Array = move.get("to", [])
		if (
			board != null
			and board.has_active_coord(from_coord)
			and board.has_active_coord(to_coord)
			and from_coord != to_coord
		):
			_world_response_moves.append(move.duplicate(true))
	for raw_entity_id in deployed_ids:
		var entity_id := str(raw_entity_id)
		if not entity_id.is_empty() and entity_id not in _world_response_deployed_ids:
			_world_response_deployed_ids.append(entity_id)
	if _world_response_moves.is_empty() and _world_response_deployed_ids.is_empty():
		_clear_world_response_feedback()
		return
	_world_response_progress = 1.0 if Settings.reduced_motion else 0.0
	_world_response_alpha = 1.0 if Settings.reduced_motion else 0.0
	queue_redraw()
	_world_response_tween = create_tween()
	if Settings.reduced_motion:
		_begin_world_response_feedback()
	else:
		_world_response_tween.tween_interval(WORLD_RESPONSE_DELAY_SECONDS)
		_world_response_tween.tween_callback(_begin_world_response_feedback)
		_world_response_tween.tween_method(
			_set_world_response_progress,
			0.0,
			1.0,
			WORLD_RESPONSE_TRAVEL_SECONDS
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_world_response_tween.tween_interval(WORLD_RESPONSE_HOLD_SECONDS)
	_world_response_tween.tween_method(
		_set_world_response_alpha,
		1.0,
		0.0,
		WORLD_RESPONSE_FADE_SECONDS
	)
	_world_response_tween.tween_callback(_finish_world_response_feedback)


func is_world_response_feedback_active() -> bool:
	return (
		not _world_response_moves.is_empty()
		or not _world_response_deployed_ids.is_empty()
	)


func world_response_feedback_move_count() -> int:
	return _world_response_moves.size()


func finish_action_feedback_immediately() -> void:
	if _route_feedback_tween != null and _route_feedback_tween.is_valid():
		_route_feedback_tween.kill()
	_route_feedback_tween = null
	_clear_route_feedback()
	if _world_response_tween != null and _world_response_tween.is_valid():
		_world_response_tween.kill()
	_world_response_tween = null
	_clear_world_response_feedback()


func world_response_entity_visual_position(entity_id: String) -> Vector2:
	var move := _world_response_move_for_entity(entity_id)
	if move.is_empty():
		var entity := _find_entity_by_id(entity_id)
		return _entity_token_position(entity.get("coord", [])) if not entity.is_empty() else Vector2.ZERO
	var endpoints := _world_response_move_endpoints(move)
	return (endpoints[0] as Vector2).lerp(
		endpoints[1] as Vector2,
		_world_response_move_progress(move)
	)


func _set_selection_feedback_progress(value: float) -> void:
	_selection_feedback_progress = value
	queue_redraw()


func _clear_selection_feedback() -> void:
	_selection_feedback_coord.clear()
	_selection_feedback_progress = 0.0
	queue_redraw()


func _set_route_feedback_progress(value: float) -> void:
	_route_feedback_progress = value
	queue_redraw()


func _set_route_feedback_alpha(value: float) -> void:
	_route_feedback_alpha = value
	queue_redraw()


func _clear_route_feedback() -> void:
	_route_feedback_from.clear()
	_route_feedback_to.clear()
	_route_feedback_progress = 0.0
	_route_feedback_alpha = 0.0
	queue_redraw()


func _set_world_response_progress(value: float) -> void:
	_world_response_progress = value
	queue_redraw()


func _set_world_response_alpha(value: float) -> void:
	_world_response_alpha = value
	queue_redraw()


func _begin_world_response_feedback() -> void:
	_world_response_alpha = 1.0
	queue_redraw()
	world_response_started.emit(
		_world_response_moves.size(),
		_world_response_deployed_ids.size()
	)


func _finish_world_response_feedback() -> void:
	_clear_world_response_feedback()
	world_response_finished.emit()


func _clear_world_response_feedback() -> void:
	_world_response_moves.clear()
	_world_response_deployed_ids.clear()
	_world_response_progress = 0.0
	_world_response_alpha = 0.0
	_world_response_tween = null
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
	_clear_static_node_geometry_cache()
	_entity_token_position_cache.clear()
	queue_redraw()


func pan_by(delta: Vector2) -> void:
	pan_offset = _clamp_pan(pan_offset + delta)
	_clear_static_node_geometry_cache()
	_entity_token_position_cache.clear()
	queue_redraw()


func move_cursor(direction: Vector2i) -> Array:
	if board == null or cursor_coord.size() != 2:
		return cursor_coord
	_refresh_displayed_coord_keys()
	var best_coord: Array = []
	var best_score := INF
	var current := _coord_to_position(cursor_coord)
	var desired := Vector2(direction).normalized()
	for candidate in board.get_active_coords():
		if candidate == cursor_coord:
			continue
		if not displayed_coord_keys.has(board.coord_key(candidate)):
			continue
		var offset := _coord_to_position(candidate) - current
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
		if _active_drag_button != MOUSE_BUTTON_NONE:
			if (
				not _dragging
				and motion.position.distance_to(_drag_origin) >= POINTER_DRAG_THRESHOLD
			):
				_dragging = true
				_hovered_coord.clear()
			if _dragging:
				mouse_default_cursor_shape = Control.CURSOR_DRAG
				pan_offset = _clamp_pan(pan_offset + motion.relative)
				_clear_static_node_geometry_cache()
				_entity_token_position_cache.clear()
				queue_redraw()
				accept_event()
				return
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			accept_event()
			return
		mouse_default_cursor_shape = _cursor_shape_at(motion.position)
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
		if click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			if click.pressed:
				if click.position.y <= REGION_RAIL_HEIGHT + 4.0:
					return
				_active_drag_button = click.button_index
				_drag_origin = click.position
				_pressed_coord = (
					_coord_at_position(click.position)
					if click.button_index == MOUSE_BUTTON_LEFT
					else []
				)
				_dragging = click.button_index == MOUSE_BUTTON_MIDDLE
				mouse_default_cursor_shape = Control.CURSOR_DRAG
				grab_focus()
				accept_event()
				return
			if click.button_index != _active_drag_button:
				return
			var selected_coord := _pressed_coord.duplicate()
			var was_dragging := _dragging
			_active_drag_button = MOUSE_BUTTON_NONE
			_dragging = false
			_drag_origin = Vector2.ZERO
			_pressed_coord.clear()
			mouse_default_cursor_shape = _cursor_shape_at(click.position)
			_clear_static_node_geometry_cache()
			_entity_token_position_cache.clear()
			queue_redraw()
			accept_event()
			if click.button_index == MOUSE_BUTTON_LEFT and not was_dragging and not selected_coord.is_empty():
				cursor_coord = selected_coord.duplicate()
				target_selected.emit(selected_coord)


func _cursor_shape_at(position: Vector2) -> Control.CursorShape:
	if position.y <= REGION_RAIL_HEIGHT + 4.0:
		return Control.CURSOR_ARROW
	if not _coord_at_position(position).is_empty():
		return Control.CURSOR_POINTING_HAND
	return Control.CURSOR_MOVE


func _draw() -> void:
	var world_rect := Rect2(Vector2.ZERO, size)
	draw_rect(world_rect, COLOR_BG, true)
	if board == null:
		return
	_refresh_displayed_coord_keys()
	if MAP_TEXTURE != null:
		# 保留底图的水域与晶体层次，让路线网络落在世界里，而不是浮在黑幕上。
		draw_texture_rect(MAP_TEXTURE, world_rect, false, Color(0.5, 0.66, 0.8, 1.0))
		draw_rect(world_rect, Color(0.003, 0.022, 0.046, 0.38), true)
	_draw_map_atmosphere(world_rect)
	_draw_region_field()
	_draw_links()
	_draw_preview()
	_draw_route_feedback()
	_draw_cells()
	_draw_world_response_feedback()
	_draw_entities()
	_draw_player()
	_draw_region_legend()


func _draw_map_atmosphere(map_rect: Rect2) -> void:
	var top_fade := PackedVector2Array([
		map_rect.position,
		map_rect.position + Vector2(map_rect.size.x, 0),
		map_rect.position + Vector2(map_rect.size.x, map_rect.size.y * 0.22),
		map_rect.position + Vector2(0, map_rect.size.y * 0.34),
	])
	draw_colored_polygon(top_fade, Color(0.015, 0.055, 0.08, 0.24))
	var lower_fade := PackedVector2Array([
		map_rect.position + Vector2(0, map_rect.size.y * 0.72),
		map_rect.position + map_rect.size,
		map_rect.position + Vector2(map_rect.size.x, map_rect.size.y * 0.45),
		map_rect.position + Vector2(0, map_rect.size.y * 0.58),
	])
	draw_colored_polygon(lower_fade, Color(0.002, 0.012, 0.023, 0.22))
	for index in 7:
		var y := map_rect.position.y + map_rect.size.y * (0.12 + float(index) * 0.125)
		draw_line(
			Vector2(map_rect.position.x, y),
			Vector2(map_rect.end.x, y - map_rect.size.y * 0.025),
			Color(0.56, 0.78, 0.79, 0.02),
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
	var center := _coord_to_position([5, 5])
	var x_step := float(metrics.get("x_step", 1.0))
	var y_step := float(metrics.get("y_step", 1.0))
	var deep_radius := Vector2(x_step * 3.2, y_step * 3.2) * zoom_factor
	var core_radius := Vector2(x_step * 1.35, y_step * 1.35) * zoom_factor
	var deep_points := _ellipse_points(center, deep_radius, 48)
	var core_points := _ellipse_points(center, core_radius, 40)
	draw_colored_polygon(deep_points, Color(COLOR_DEEP, 0.014))
	draw_colored_polygon(core_points, Color(COLOR_CORE, 0.022))

	if str(board.template_id) == "mx_central_fault":
		var fault_start := map_rect.position + Vector2(map_rect.size.x * 0.08, map_rect.size.y * 0.72)
		var fault_end := map_rect.position + Vector2(map_rect.size.x * 0.92, map_rect.size.y * 0.28)
		draw_line(fault_start, fault_end, Color(COLOR_DEEP, 0.025), 12.0, true)
		draw_dashed_line(fault_start, fault_end, Color(COLOR_DEEP, 0.13), 1.1, 12.0, true, true)


func _draw_region_legend() -> void:
	draw_line(
		Vector2(0, REGION_RAIL_HEIGHT + 1.0),
		Vector2(size.x, REGION_RAIL_HEIGHT + 1.0),
		Color(COLOR_OUTER, 0.12),
		1.0,
		true
	)
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		Vector2(12, 16),
		"区域深度 / ZONE DEPTH",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color("#8da4ad", 0.86)
	)
	var labels: Array[String] = ["外缘回收带", "深层噪声带", "核心污染区"]
	var colors: Array[Color] = [COLOR_OUTER, COLOR_DEEP, COLOR_CORE]
	var segment_rects := _region_segment_rects()
	for index in segment_rects.size():
		_draw_region_segment(segment_rects[index], index + 1, labels[index], colors[index])
	_draw_mobility_legend()


func _region_segment_rects() -> Array[Rect2]:
	var output: Array[Rect2] = []
	var total_width := minf(maxf(0.0, size.x - 24.0), 480.0)
	var segment_width := total_width / 3.0
	for index in 3:
		output.append(Rect2(
			Vector2(12.0 + segment_width * index, 20.0),
			Vector2(maxf(1.0, segment_width - 8.0), 30.0)
		))
	return output


func _draw_region_segment(rect: Rect2, index: int, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		rect.position + Vector2(0, 19),
		"%02d" % index,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		Color(color, 0.96)
	)
	draw_string(
		font,
		rect.position + Vector2(28, 20),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color("#dbe9ef")
	)
	var baseline_y := rect.end.y - 2.0
	draw_line(
		Vector2(rect.position.x, baseline_y),
		Vector2(rect.end.x, baseline_y),
		Color(color, 0.28),
		1.0,
		true
	)
	draw_line(
		Vector2(rect.position.x, baseline_y),
		Vector2(minf(rect.end.x, rect.position.x + 34.0), baseline_y),
		Color(color, 0.95),
		2.4,
		true
	)


func _draw_mobility_legend() -> void:
	var font := get_theme_default_font()
	var text := _mobility_legend_text()
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var rect_size := text_size + Vector2(42.0, 14.0)
	var rect := Rect2(Vector2(size.x - rect_size.x - 10.0, 22.0), rect_size)
	if rect.position.x < 500.0:
		return
	draw_rect(rect, Color("#07131f", 0.82), true)
	draw_rect(rect, Color("#72888b", 0.34), false, 1.0)
	var node_position := rect.position + Vector2(12.0, rect.size.y * 0.5)
	var enemy_position := rect.position + Vector2(28.0, rect.size.y * 0.5)
	_draw_closed_polyline(
		_regular_polygon(node_position, 5.0, 6, PI / 6.0),
		Color(COLOR_OUTER, 0.92),
		1.2
	)
	draw_colored_polygon(
		_regular_polygon(enemy_position, 5.2, 5, -PI * 0.5),
		Color("#d84a54", 0.9)
	)
	draw_string(
		font,
		rect.position + Vector2(38.0, rect.size.y - 7.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color("#c6d3d8")
	)


func _mobility_legend_text() -> String:
	return "左键拖动 · 滚轮缩放 · A—C优先 · 灰线固定 · 红棋随 Tick 行动"


func _refresh_displayed_coord_keys() -> void:
	displayed_coord_keys.clear()
	if board == null:
		return
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		var key: String = board.coord_key(coord)
		var node_type := str(cell.get("node_type", "empty"))
		var macro_landmark := _is_macro_landmark(cell)
		var entity: Dictionary = board.get_entity_at(coord)
		var entity_visible := (
			not entity.is_empty()
			and (
				not bool(entity.get("hidden", false))
				or bool(cell.get("revealed", false))
			)
		)
		if (
			bool(cell.get("revealed", false))
			or coord == player_coord
			or coord == cursor_coord
			or reachable_coord_keys.has(key)
			or macro_landmark
			or node_type not in ["empty", "core"]
			or entity_visible
		):
			displayed_coord_keys[key] = true


func _is_macro_landmark(cell: Dictionary) -> bool:
	if bool(cell.get("revealed", false)):
		return false
	return _is_layout_macro_landmark(cell)


func _is_layout_macro_landmark(cell: Dictionary) -> bool:
	var coord: Array = cell.get("coord", [])
	if coord.size() != 2:
		return false
	return "macro_route" in cell.get("terrain_tags", [])


func _draw_links() -> void:
	var drawn := {}
	var selected_route: Array = selected_route_coord()
	var has_selected_route := not selected_route.is_empty()
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		if not displayed_coord_keys.has(board.coord_key(coord)):
			continue
		for neighbor in _visual_neighbor_coords(coord):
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
			var actionable_link := (
				(coord == player_coord and reachable_coord_keys.has(board.coord_key(neighbor)))
				or (neighbor == player_coord and reachable_coord_keys.has(board.coord_key(coord)))
			)
			var focus_actionable_link := (
				actionable_link
				and (
					focus_reachable_coord_keys.has(board.coord_key(neighbor))
					or focus_reachable_coord_keys.has(board.coord_key(coord))
				)
			)
			var selected_actionable_link := (
				focus_actionable_link
				and has_selected_route
				and (
					(coord == player_coord and neighbor == selected_route)
					or (neighbor == player_coord and coord == selected_route)
				)
			)
			var alternative_focus_link := (
				focus_actionable_link
				and has_selected_route
				and not selected_actionable_link
			)
			var primary_link := (
				_is_primary_visual_link(coord, neighbor)
				or _is_primary_visual_link(neighbor, coord)
			)
			if (
				not both_revealed
				and not primary_link
				and not macro_route
			):
				continue
			var start := _coord_to_position(coord)
			var finish := _coord_to_position(neighbor)
			var fog_attention := maxf(
				_node_network_attention(coord),
				_node_network_attention(neighbor)
			)
			if both_revealed:
				var both_visited := (
					bool(cell.get("visited", false))
					and bool(neighbor_cell.get("visited", false))
				)
				if not primary_link and not both_visited and not actionable_link:
					continue
				var color := (
					COLOR_OUTER
					if actionable_link
					else (COLOR_LINK_VISITED if both_visited else COLOR_LINK_REVEALED)
				)
				var glow_alpha := 0.16 if focus_actionable_link else (0.035 if actionable_link else 0.07)
				var glow_width := 7.0 if focus_actionable_link else (3.2 if actionable_link else 5.0)
				var line_alpha := 0.96 if focus_actionable_link else (0.34 if actionable_link else 0.78)
				var line_width := 2.6 if focus_actionable_link else (
					1.1 if actionable_link else (1.9 if both_visited else 1.2)
				)
				var midpoint_radius := 2.6 if focus_actionable_link else 2.0
				var midpoint_alpha := 0.94 if focus_actionable_link else (
					0.32 if actionable_link else 0.72
				)
				if selected_actionable_link:
					glow_alpha = 0.24
					glow_width = 9.0
					line_alpha = 1.0
					line_width = 3.8
					midpoint_radius = 3.2
					midpoint_alpha = 1.0
				elif alternative_focus_link:
					glow_alpha = 0.045
					glow_width = 4.2
					line_alpha = 0.34
					line_width = 1.15
					midpoint_radius = 1.7
					midpoint_alpha = 0.3
				draw_line(start, finish, Color(color, glow_alpha), glow_width, true)
				draw_line(start, finish, Color(color, line_alpha), line_width, true)
				var midpoint := start.lerp(finish, 0.5)
				draw_colored_polygon(
					_regular_polygon(midpoint, midpoint_radius, 4, 0.0),
					Color(color, midpoint_alpha)
				)
				if selected_actionable_link or (focus_actionable_link and not has_selected_route):
					var action_start := start if coord == player_coord else finish
					var action_finish := finish if coord == player_coord else start
					_draw_action_arrow(action_start, action_finish, color)
			elif macro_route:
				# 远端宏观路线只保留地图骨架；靠近玩家后才提升为可读迷雾链路。
				draw_line(
					start,
					finish,
					Color(COLOR_ROUTE_UNKNOWN, 0.025 + fog_attention * 0.11),
					2.2 + fog_attention * 2.4,
					true
				)
				draw_dashed_line(
					start,
					finish,
					Color(COLOR_ROUTE_UNKNOWN, 0.08 + fog_attention * 0.5),
					0.8 + fog_attention * 0.65,
					8.5 - fog_attention * 1.5,
					true,
					true
				)
			else:
				draw_dashed_line(
					start,
					finish,
					Color(COLOR_ROUTE_UNKNOWN, 0.06 + fog_attention * 0.4),
					0.75 + fog_attention * 0.45,
					10.0 - fog_attention,
					true,
					true
				)


func _is_primary_visual_link(coord: Array, candidate: Array) -> bool:
	var neighbors := _visual_neighbor_coords(coord)
	return not neighbors.is_empty() and neighbors[0] == candidate


func _node_network_attention(coord: Array) -> float:
	if board == null or coord.size() != 2:
		return UNKNOWN_ALPHA_REMOTE
	var cell: Dictionary = board.get_cell(coord)
	if bool(cell.get("revealed", false)):
		return 0.72
	match _unknown_node_attention_tier(coord):
		"primary": return 1.0
		"context": return 0.46
	return 0.18


func _visual_neighbor_coords(coord: Array) -> Array[Array]:
	var output: Array[Array] = []
	if board == null or coord.size() != 2:
		return output
	var actionable: Array[Array] = []
	var candidates: Array[Dictionary] = []
	var origin_position := _coord_to_position(coord)
	for candidate in board.get_active_coords():
		if candidate == coord or not displayed_coord_keys.has(board.coord_key(candidate)):
			continue
		var delta := Vector2i(
			int(candidate[0]) - int(coord[0]),
			int(candidate[1]) - int(coord[1])
		)
		var logical_distance := maxi(absi(delta.x), absi(delta.y))
		var aligned := delta.x == 0 or delta.y == 0 or absi(delta.x) == absi(delta.y)
		if logical_distance < 1 or logical_distance > 3 or not aligned:
			continue
		var is_actionable: bool = (
			(coord == player_coord and reachable_coord_keys.has(board.coord_key(candidate)))
			or (
				candidate == player_coord
				and reachable_coord_keys.has(board.coord_key(coord))
			)
		)
		if is_actionable:
			actionable.append(candidate.duplicate())
			continue
		candidates.append({
			"coord": candidate.duplicate(),
			"score": origin_position.distance_to(_coord_to_position(candidate))
				+ float(logical_distance - 1) * 10.0,
		})
	actionable.sort_custom(func(first: Array, second: Array) -> bool:
		return board.coord_key(first) < board.coord_key(second)
	)
	output.append_array(actionable)
	candidates.sort_custom(func(first: Dictionary, second: Dictionary) -> bool:
		var first_score := float(first.get("score", INF))
		var second_score := float(second.get("score", INF))
		if not is_equal_approx(first_score, second_score):
			return first_score < second_score
		return board.coord_key(first.get("coord", [])) < board.coord_key(second.get("coord", []))
	)
	if not candidates.is_empty():
		output.append((candidates[0].get("coord", []) as Array).duplicate())
	return output


func _draw_preview() -> void:
	var path: Array = movement_preview.get("path", [])
	if path.is_empty() or player_coord.size() != 2:
		return
	var valid := bool(movement_preview.get("valid", false))
	var color := _preview_color(str(movement_preview.get("path_mode", "trace")))
	if not valid:
		color = COLOR_INVALID
	var previous := _coord_to_position(player_coord)
	var route_start := previous
	for coord in path:
		var next := _coord_to_position(coord)
		match str(movement_preview.get("path_mode", "trace")):
			"jump":
				draw_line(previous, next, Color(color, 0.1), 8.0, true)
				draw_dashed_line(previous, next, color, 3.0, 11.0, true, true)
			"teleport":
				draw_dashed_line(previous, next, color, 3.0, 5.0, true, true)
				var echo := _regular_polygon(next, 29.0, 4, 0.0)
				draw_colored_polygon(echo, Color(color, 0.1))
				_draw_closed_polyline(echo, color, 2.4)
			_:
				draw_line(previous, next, Color(color, 0.12), 8.0, true)
				draw_line(previous, next, color, 3.0, true)
		previous = next
	if path.size() == 1:
		_draw_route_arrow(route_start, previous, color)


func _draw_route_arrow(start: Vector2, finish: Vector2, color: Color) -> void:
	var direction := (finish - start).normalized()
	if direction == Vector2.ZERO:
		return
	var midpoint := start.lerp(finish, 0.62)
	var side := direction.rotated(PI * 0.5)
	var arrow := PackedVector2Array([
		midpoint - direction * 7.0 + side * 5.0,
		midpoint,
		midpoint - direction * 7.0 - side * 5.0,
	])
	draw_polyline(arrow, color.lightened(0.12), 2.2, true)


func _draw_action_arrow(start: Vector2, finish: Vector2, color: Color) -> void:
	var direction := (finish - start).normalized()
	if direction == Vector2.ZERO:
		return
	var center := start.lerp(finish, 0.54)
	var side := direction.rotated(PI * 0.5)
	var arrow := PackedVector2Array([
		center + direction * 6.5,
		center - direction * 4.5 + side * 4.2,
		center - direction * 4.5 - side * 4.2,
	])
	draw_colored_polygon(arrow, Color(color.lightened(0.12), 0.96))


func _draw_route_feedback() -> void:
	if (
		_route_feedback_from.is_empty()
		or _route_feedback_to.is_empty()
		or _route_feedback_alpha <= 0.0
	):
		return
	var start := _coord_to_position(_route_feedback_from)
	var finish := _coord_to_position(_route_feedback_to)
	var current := start.lerp(finish, clampf(_route_feedback_progress, 0.0, 1.0))
	var color := Color(_route_feedback_color, _route_feedback_alpha)
	draw_line(start, current, Color(color, 0.24 * _route_feedback_alpha), 10.0, true)
	draw_line(start, current, color, 3.4, true)
	draw_arc(
		finish,
		22.0 + 4.0 * _route_feedback_progress,
		0.0,
		TAU,
		32,
		Color(_route_feedback_color, 0.72 * _route_feedback_alpha),
		2.0,
		true
	)


func _draw_world_response_feedback() -> void:
	if board == null or _world_response_alpha <= 0.0:
		return
	var enemy_color := Color("#f05a64", _world_response_alpha)
	for move in _world_response_moves:
		var endpoints := _world_response_move_endpoints(move)
		var start: Vector2 = endpoints[0]
		var finish: Vector2 = endpoints[1]
		var progress := _world_response_move_progress(move)
		if progress <= 0.001 or progress >= 0.999:
			continue
		# 回放中的棋子脱离归属短线时，仍保留起终点锚记，明确“棋子在动、节点没动”。
		_draw_world_response_anchor(move.get("from", []), start, enemy_color)
		_draw_world_response_anchor(move.get("to", []), finish, enemy_color)
		var current := start.lerp(finish, progress)
		draw_dashed_line(
			start,
			finish,
			Color(enemy_color, 0.34 * _world_response_alpha),
			1.4,
			7.0,
			true,
			true
		)
		draw_line(
			start,
			current,
			Color(enemy_color, 0.2 * _world_response_alpha),
			8.0,
			true
		)
		draw_line(start, current, enemy_color, 2.6, true)
		_draw_route_arrow(start, finish, enemy_color)
		draw_arc(
			finish,
			11.0 + 7.0 * progress,
			0.0,
			TAU,
			24,
			Color(enemy_color, 0.74 * _world_response_alpha),
			1.8,
			true
		)
	for entity_id in _world_response_deployed_ids:
		var entity: Dictionary = _find_entity_by_id(entity_id)
		if entity.is_empty():
			continue
		var coord: Array = entity.get("coord", [])
		if coord.size() != 2:
			continue
		var position := _coord_to_position(coord)
		var pulse_radius := 9.0 + 18.0 * clampf(_world_response_progress, 0.0, 1.0)
		draw_circle(position, 7.0, Color("#f0a83a", 0.22 * _world_response_alpha))
		draw_arc(
			position,
			pulse_radius,
			0.0,
			TAU,
			28,
			Color("#f0a83a", 0.86 * _world_response_alpha),
			2.2,
			true
		)


func _draw_world_response_anchor(coord: Array, token_position: Vector2, color: Color) -> void:
	if coord.size() != 2 or board == null or not board.has_active_coord(coord):
		return
	var node_position := _coord_to_position(coord)
	draw_line(
		node_position,
		token_position,
		Color("#061019", 0.86 * _world_response_alpha),
		3.0,
		true
	)
	draw_dashed_line(
		node_position,
		token_position,
		Color(color, 0.64 * _world_response_alpha),
		1.25,
		4.0,
		true,
		true
	)
	draw_circle(node_position, 4.2, Color("#061019", 0.94 * _world_response_alpha))
	draw_arc(
		node_position,
		4.2,
		0.0,
		TAU,
		18,
		Color(color, 0.92 * _world_response_alpha),
		1.4,
		true
	)


func _world_response_move_for_entity(entity_id: String) -> Dictionary:
	if entity_id.is_empty():
		return {}
	for move in _world_response_moves:
		if str(move.get("entity_id", "")) == entity_id:
			return move
	return {}


func _world_response_move_endpoints(move: Dictionary) -> Array[Vector2]:
	var from_coord: Array = move.get("from", [])
	var to_coord: Array = move.get("to", [])
	return [
		_entity_token_position(from_coord),
		_entity_token_position(to_coord),
	]


func _world_response_move_progress(move: Dictionary) -> float:
	var move_count := _world_response_moves.size()
	if move_count <= 1:
		return clampf(_world_response_progress, 0.0, 1.0)
	var move_index := _world_response_moves.find(move)
	if move_index < 0:
		return clampf(_world_response_progress, 0.0, 1.0)
	var start_fraction := (
		float(move_index)
		/ float(move_count)
		* (1.0 - WORLD_RESPONSE_MOVE_WINDOW_FRACTION)
	)
	return clampf(
		(_world_response_progress - start_fraction)
		/ WORLD_RESPONSE_MOVE_WINDOW_FRACTION,
		0.0,
		1.0
	)


func _find_entity_by_id(entity_id: String) -> Dictionary:
	if board == null:
		return {}
	for entity in board.entities:
		if str(entity.get("id", "")) == entity_id:
			return entity
	return {}


func _draw_cells() -> void:
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	for cell in board.cells:
		var coord: Array = cell.get("coord", [])
		var key: String = board.coord_key(coord)
		if not displayed_coord_keys.has(key):
			continue
		var position := _coord_to_position(coord)
		if not map_rect.grow(28.0).has_point(position):
			continue
		var revealed := bool(cell.get("revealed", false))
		var node_type := str(cell.get("node_type", "empty"))
		var node_color := COLOR_UNRESOLVED
		if revealed:
			node_color = _node_display_color(node_type, str(cell.get("zone", "outer")))
		var emphasized := revealed and node_type in [
			"start", "exit_candidate", "boss", "elite", "merchant", "safe_house",
		]
		var selected := coord == cursor_coord
		var hovered := coord == _hovered_coord
		var reachable := reachable_coord_keys.has(key)
		var focus_reachable := focus_reachable_coord_keys.has(key)
		var radius := _node_visual_radius(coord)
		var unknown_alpha := _unknown_node_visual_alpha(coord) if not revealed else 1.0
		var glow := _regular_polygon(position, radius + 7.0, 6, PI / 6.0)
		draw_colored_polygon(
			glow,
			Color(node_color, 0.08 if revealed else 0.026 * unknown_alpha)
		)
		if reachable and coord != player_coord:
			draw_colored_polygon(
				_regular_polygon(position, radius + 7.0, 6, PI / 6.0),
				Color(COLOR_OUTER, 0.1 if focus_reachable else 0.025)
			)
			_draw_closed_polyline(
				_regular_polygon(position, radius + 6.0, 6, PI / 6.0),
				Color(COLOR_OUTER, 0.9 if focus_reachable else 0.34),
				2.2 if focus_reachable else 1.1
			)
		if revealed:
			var frame := _regular_polygon(position, radius + 1.0, 6, PI / 6.0)
			draw_colored_polygon(frame, Color("#07141d", 0.88))
			_draw_closed_polyline(
				frame,
				Color(node_color, 0.98),
				2.15 if emphasized else 1.7
			)
			_draw_closed_polyline(
				_regular_polygon(position, radius - 3.0, 6, PI / 6.0),
				Color(node_color, 0.38),
				0.8
			)
		else:
			var unknown_tier := _unknown_node_attention_tier(coord)
			var fill_alpha := 0.82 if unknown_tier == "primary" else (
				0.48 if unknown_tier == "context" else 0.22
			)
			draw_circle(position, radius, Color("#111426", fill_alpha))
			draw_arc(
				position,
				radius,
				0.0,
				TAU,
				24 if unknown_tier == "remote" else 32,
				Color(COLOR_UNRESOLVED, unknown_alpha),
				1.5 if unknown_tier == "primary" else (1.1 if unknown_tier == "context" else 0.8),
				true
			)
			var unknown_glyph := _unknown_node_glyph(coord)
			if unknown_tier == "remote" and unknown_glyph == "·":
				draw_circle(position, 1.45, Color("#c2bdcf", 0.46))
			else:
				var glyph_size := 14 if unknown_tier == "primary" else (
					11 if unknown_tier == "remote" else 12
				)
				var question_size := ThemeDB.fallback_font.get_string_size(
					unknown_glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, glyph_size
				)
				draw_string(
					ThemeDB.fallback_font,
					position + Vector2(-question_size.x * 0.5, question_size.y * 0.32),
					unknown_glyph,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					glyph_size,
					Color("#c2bdcf", minf(0.94, unknown_alpha + 0.08))
				)
		if bool(cell.get("visited", false)):
			_draw_closed_polyline(
				_regular_polygon(position, radius + 4.0, 6, PI / 6.0), COLOR_LINK_VISITED, 1.35
			)
		if revealed:
			_draw_node_pictogram(position, node_type, node_color.lightened(0.34), radius)
		if selected:
			_draw_target_brackets(position, radius + 8.0, COLOR_CURSOR)
		elif hovered:
			_draw_closed_polyline(
				_regular_polygon(position, radius + 5.0, 6, PI / 6.0), COLOR_LINK_VISITED, 1.2
			)
		if coord == _selection_feedback_coord:
			var pulse_alpha := 0.78 * (1.0 - _selection_feedback_progress)
			if Settings.reduced_motion:
				pulse_alpha = 0.58
			draw_arc(
				position,
				radius + 7.0 + _selection_feedback_progress * 10.0,
				0.0,
				TAU,
				32,
				Color(COLOR_CURSOR, pulse_alpha),
				2.2,
				true
			)
	_draw_focus_candidate_badges(map_rect)
	var focus_coord: Array = (
		_hovered_coord.duplicate()
		if not _hovered_coord.is_empty()
		else cursor_coord.duplicate()
	)
	if (
		focus_coord != player_coord
		and focus_coord.size() == 2
		and displayed_coord_keys.has(board.coord_key(focus_coord))
	):
		var focus_cell: Dictionary = board.get_cell(focus_coord)
		var focus_revealed := bool(focus_cell.get("revealed", false))
		var focus_node_type := str(focus_cell.get("node_type", "empty"))
		var focus_text := _focus_label_text(focus_coord)
		var focus_entity: Dictionary = board.get_entity_at(focus_coord)
		var focus_entity_visible := (
			not focus_entity.is_empty()
			and (not bool(focus_entity.get("hidden", false)) or focus_revealed)
		)
		var focus_color := (
			Color("#f0a83a")
			if focus_entity_visible and str(focus_entity.get("enemy_id", "")) in ["mx_nest_master", "mx_red_executor"]
			else (
				Color("#ee5b67")
				if focus_entity_visible
				else (
					_node_display_color(focus_node_type, str(focus_cell.get("zone", "outer")))
					if focus_revealed
					else COLOR_UNRESOLVED
				)
			)
		)
		_draw_node_label(
			_coord_to_position(focus_coord),
			focus_text,
			focus_color
		)


func _draw_focus_candidate_badges(map_rect: Rect2) -> void:
	var font := ThemeDB.fallback_font
	var selected_route: Array = selected_route_coord()
	var has_selected_route := not selected_route.is_empty()
	var selected_focus_label := focus_candidate_label(selected_route)
	for index in focus_reachable_coord_order.size():
		if index >= FOCUS_CANDIDATE_LABELS.size():
			break
		var coord: Array = focus_reachable_coord_order[index]
		if coord == player_coord or not displayed_coord_keys.has(board.coord_key(coord)):
			continue
		var position := _coord_to_position(coord)
		var node_radius := _node_visual_radius(coord)
		var badge_center := position + Vector2(node_radius * 0.78, -node_radius * 0.78)
		badge_center.x = clampf(
			badge_center.x,
			map_rect.position.x + FOCUS_CANDIDATE_BADGE_RADIUS,
			map_rect.end.x - FOCUS_CANDIDATE_BADGE_RADIUS
		)
		badge_center.y = clampf(
			badge_center.y,
			map_rect.position.y + FOCUS_CANDIDATE_BADGE_RADIUS,
			map_rect.end.y - FOCUS_CANDIDATE_BADGE_RADIUS
		)
		var badge := _regular_polygon(
			badge_center,
			FOCUS_CANDIDATE_BADGE_RADIUS,
			6,
			PI / 6.0
		)
		var label := str(FOCUS_CANDIDATE_LABELS[index])
		var selected := not selected_focus_label.is_empty() and label == selected_focus_label
		var alternative := has_selected_route and not selected
		draw_colored_polygon(
			badge,
			Color(COLOR_OUTER, 0.98) if selected else Color("#07151c", 0.94 if alternative else 0.98)
		)
		_draw_closed_polyline(
			badge,
			Color("#effffb", 1.0) if selected else Color("#b8fff4", 0.48 if alternative else 0.98),
			2.4 if selected else (1.2 if alternative else 1.8)
		)
		var label_size := font.get_string_size(
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FOCUS_CANDIDATE_BADGE_FONT_SIZE
		)
		draw_string(
			font,
			badge_center + Vector2(-label_size.x * 0.5, label_size.y * 0.32),
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FOCUS_CANDIDATE_BADGE_FONT_SIZE,
			Color("#061417") if selected else Color("#e8fffb", 0.68 if alternative else 1.0)
		)


func _focus_label_text(coord: Array) -> String:
	if board == null or coord.size() != 2:
		return ""
	var cell: Dictionary = board.get_cell(coord)
	var revealed := bool(cell.get("revealed", false))
	var entity: Dictionary = board.get_entity_at(coord)
	if not entity.is_empty() and (not bool(entity.get("hidden", false)) or revealed):
		var enemy: Resource = Config.enemies.get(str(entity.get("enemy_id", ""))) as Resource
		return "敌方 · %s" % (
			str(enemy.name) if enemy != null else str(entity.get("enemy_id", "未知信号"))
		)
	var node_type := str(cell.get("node_type", "empty"))
	return _node_name(node_type) if revealed else "未知节点"


func _unresolved_node_glyph() -> String:
	return "?"


func _unknown_node_attention_tier(coord: Array) -> String:
	if board == null or coord.size() != 2:
		return "remote"
	var cell: Dictionary = board.get_cell(coord)
	if bool(cell.get("revealed", false)):
		return "primary"
	var key: String = board.coord_key(coord)
	if (
		coord == player_coord
		or coord == cursor_coord
		or coord == _hovered_coord
		or coord == _selection_feedback_coord
		or reachable_coord_keys.has(key)
		or focus_reachable_coord_keys.has(key)
	):
		return "primary"
	if player_coord.size() == 2 and _grid_distance(coord, player_coord) <= UNKNOWN_CONTEXT_GRID_DISTANCE:
		return "context"
	return "remote"


func _unknown_node_visual_alpha(coord: Array) -> float:
	match _unknown_node_attention_tier(coord):
		"primary": return UNKNOWN_ALPHA_PRIMARY
		"context": return UNKNOWN_ALPHA_CONTEXT
		"remote":
			return UNKNOWN_ALPHA_REMOTE_ROUTE if _is_remote_route_landmark(coord) else UNKNOWN_ALPHA_REMOTE
	return UNKNOWN_ALPHA_REMOTE


func _unknown_node_glyph(coord: Array) -> String:
	if _unknown_node_attention_tier(coord) != "remote" or _is_remote_route_landmark(coord):
		return _unresolved_node_glyph()
	return "·"


func _is_remote_route_landmark(coord: Array) -> bool:
	if board == null or coord.size() != 2:
		return false
	var cell: Dictionary = board.get_cell(coord)
	return (
		not bool(cell.get("revealed", false))
		and _unknown_node_attention_tier(coord) == "remote"
		and "macro_route" in cell.get("terrain_tags", [])
	)


func _node_visual_radius(coord: Array) -> float:
	var cell: Dictionary = board.get_cell(coord) if board != null else {}
	if cell.is_empty():
		return NODE_RADIUS_UNKNOWN
	if not bool(cell.get("revealed", false)):
		match _unknown_node_attention_tier(coord):
			"context": return NODE_RADIUS_CONTEXT_UNKNOWN
			"remote":
				return (
					NODE_RADIUS_REMOTE_ROUTE_UNKNOWN
					if _is_remote_route_landmark(coord)
					else NODE_RADIUS_REMOTE_UNKNOWN
				)
	return _cell_visual_radius(cell, coord == cursor_coord)


func _node_hit_radius(coord: Array) -> float:
	if board == null or coord.size() != 2:
		return 0.0
	var cell: Dictionary = board.get_cell(coord)
	if bool(cell.get("revealed", false)):
		return maxf(18.0, _node_visual_radius(coord) + 7.0)
	match _unknown_node_attention_tier(coord):
		"primary": return maxf(18.0, _node_visual_radius(coord) + 7.0)
		"context": return 16.0
	return 14.0


func _cell_visual_radius(cell: Dictionary, selected: bool = false) -> float:
	var revealed := bool(cell.get("revealed", false))
	var node_type := str(cell.get("node_type", "empty"))
	var emphasized := revealed and node_type in [
		"start",
		"exit_candidate",
		"boss",
		"elite",
		"merchant",
		"safe_house",
	]
	var radius := (
		NODE_RADIUS_EMPHASIZED
		if emphasized
		else (NODE_RADIUS_REVEALED if revealed else NODE_RADIUS_UNKNOWN)
	)
	return radius + 2.0 if selected else radius


func _node_display_color(node_type: String, zone: String) -> Color:
	match node_type:
		"battle", "elite", "boss": return Color("#f25550")
		"treasure", "upgrade": return Color("#e4aa47")
		"event", "teleport", "exit_candidate": return Color("#a77ad9")
		"loot", "merchant", "safe_house", "start": return Color("#66d5c6")
	return _zone_color(zone)


func _draw_node_pictogram(
	position: Vector2,
	node_type: String,
	color: Color,
	radius: float
) -> void:
	var scale := clampf(radius / 17.0, 0.9, 1.3)
	var half := 6.8 * scale
	var width := 1.7 * scale
	match node_type:
		"start":
			_draw_closed_polyline(_regular_polygon(position, half + 1.0, 4, 0.0), color, width)
			draw_circle(position, 2.1 * scale, color)
			draw_line(position + Vector2(0, -half), position + Vector2(0, half), color, width, true)
		"exit_candidate":
			draw_arc(position, half, PI * 0.12, PI * 1.88, 18, color, width, true)
			draw_line(position + Vector2(-half, half * 0.7), position, color, width, true)
			draw_line(position, position + Vector2(half, half * 0.7), color, width, true)
			draw_line(position, position + Vector2(0, -half - 2.0), color, width, true)
		"boss":
			_draw_enemy_symbol(position, "boss", color, scale)
		"battle", "elite":
			_draw_enemy_symbol(position, "elite" if node_type == "elite" else "chase", color, scale)
		"loot":
			var box := Rect2(position - Vector2(half, half * 0.42), Vector2(half * 2.0, half * 1.1))
			draw_rect(box, Color("#07141d"), true)
			draw_rect(box, color, false, width)
			draw_arc(position + Vector2(0, -half * 0.42), half * 0.75, PI, TAU, 12, color, width, true)
			draw_rect(Rect2(position - Vector2(1.5, 1.0), Vector2(3.0, 4.0)), color, false, width)
		"treasure":
			_draw_spark(position, half + 1.0, color, width)
			draw_circle(position, 2.1 * scale, color)
		"merchant":
			draw_polyline(PackedVector2Array([
				position + Vector2(-half, -half * 0.25),
				position + Vector2(-half * 0.55, -half),
				position + Vector2(half * 0.55, -half),
				position + Vector2(half, -half * 0.25),
			]), color, width, true)
			draw_rect(Rect2(position + Vector2(-half, -half * 0.18), Vector2(half * 2.0, half * 1.05)), color, false, width)
			draw_line(position + Vector2(0, -half * 0.18), position + Vector2(0, half * 0.87), color, width, true)
		"safe_house":
			draw_polyline(PackedVector2Array([
				position + Vector2(-half, 0),
				position + Vector2(0, -half),
				position + Vector2(half, 0),
			]), color, width, true)
			draw_rect(Rect2(position + Vector2(-half * 0.72, 0), Vector2(half * 1.44, half)), color, false, width)
			draw_line(position + Vector2(0, half), position + Vector2(0, half * 0.32), color, width, true)
		"upgrade":
			for offset_x in [-half * 0.65, 0.0, half * 0.65]:
				draw_line(position + Vector2(offset_x, half), position + Vector2(offset_x, -half * 0.45), color, width, true)
				draw_polyline(PackedVector2Array([
					position + Vector2(offset_x - 2.5, -half * 0.05),
					position + Vector2(offset_x, -half * 0.55),
					position + Vector2(offset_x + 2.5, -half * 0.05),
				]), color, width, true)
		"event":
			_draw_spark(position, half + 1.0, color, width)
			draw_arc(position, half * 0.58, -PI * 0.15, PI * 1.1, 12, color, width, true)
		"teleport":
			draw_arc(position, half, -PI * 0.15, PI * 0.72, 14, color, width, true)
			draw_arc(position, half, PI * 0.85, PI * 1.72, 14, color, width, true)
			draw_colored_polygon(_regular_polygon(position + Vector2(half, -1), 2.2, 3, 0.0), color)
			draw_colored_polygon(_regular_polygon(position + Vector2(-half, 1), 2.2, 3, PI), color)
		_:
			_draw_closed_polyline(_regular_polygon(position, half, 4, 0.0), color, width)
			draw_circle(position, 2.0 * scale, color)


func _draw_spark(position: Vector2, radius: float, color: Color, width: float) -> void:
	for angle in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(position - direction * radius, position + direction * radius, color, width, true)


func _draw_enemy_symbol(position: Vector2, symbol_id: String, color: Color, scale: float) -> void:
	var half := 6.0 * scale
	var width := 1.5 * scale
	if symbol_id.contains("patrol"):
		draw_arc(position, half, 0.15, TAU - 0.6, 18, color, width, true)
		draw_colored_polygon(PackedVector2Array([
			position + Vector2(half * 0.72, -half * 0.72),
			position + Vector2(half * 1.1, -half * 0.12),
			position + Vector2(half * 0.38, -half * 0.05),
		]), color)
		_draw_closed_polyline(_regular_polygon(position, half * 0.48, 4, 0.0), color, width)
		return
	if symbol_id.contains("jump"):
		_draw_chevron(position + Vector2(-half * 0.38, 0), scale, color)
		_draw_chevron(position + Vector2(half * 0.38, 0), scale, color)
		draw_line(position + Vector2(-half, half), position + Vector2(half, -half), color, width, true)
		return
	if symbol_id.contains("cache") or symbol_id.contains("resource"):
		var jaw := Rect2(position - Vector2(half, half * 0.62), Vector2(half * 2.0, half * 1.24))
		draw_rect(jaw, color, false, width)
		for offset_x in [-half * 0.55, 0.0, half * 0.55]:
			draw_line(position + Vector2(offset_x - 2, -1), position + Vector2(offset_x, 3), color, width, true)
			draw_line(position + Vector2(offset_x + 2, -1), position + Vector2(offset_x, 3), color, width, true)
		return
	if symbol_id.contains("zero"):
		draw_arc(position, half, 0.0, TAU, 20, color, width, true)
		draw_arc(position, half * 0.52, 0.0, TAU, 16, color, width, true)
		draw_line(position + Vector2(-half, 0), position + Vector2(half, 0), color, width, true)
		draw_line(position + Vector2(0, -half), position + Vector2(0, half), color, width, true)
		return
	var face := PackedVector2Array([
		position + Vector2(-half, -half * 0.25),
		position + Vector2(-half * 0.55, half * 0.72),
		position + Vector2(0, half),
		position + Vector2(half * 0.55, half * 0.72),
		position + Vector2(half, -half * 0.25),
		position + Vector2(half * 0.45, -half),
		position + Vector2(0, -half * 0.62),
		position + Vector2(-half * 0.45, -half),
	])
	_draw_closed_polyline(face, color, width)
	draw_circle(position + Vector2(-half * 0.32, 0), 1.25 * scale, color)
	draw_circle(position + Vector2(half * 0.32, 0), 1.25 * scale, color)
	if symbol_id in ["elite", "boss"] or symbol_id.contains("nest_master") or symbol_id.contains("red_executor"):
		draw_line(position + Vector2(-half, -half * 0.28), position + Vector2(-half * 1.25, -half), color, width, true)
		draw_line(position + Vector2(half, -half * 0.28), position + Vector2(half * 1.25, -half), color, width, true)
	if symbol_id == "boss" or symbol_id.contains("nest_master") or symbol_id.contains("red_executor"):
		draw_line(position + Vector2(-half * 0.42, half * 0.48), position + Vector2(half * 0.42, half * 0.48), color, width, true)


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
	var position := player_visual_position()
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	if not map_rect.grow(34.0).has_point(position):
		return
	var outer := _regular_polygon(position, 20.0, 4, 0.0)
	var inner := _regular_polygon(position, 14.0, 4, 0.0)
	draw_colored_polygon(outer, Color(COLOR_PLAYER, 0.12))
	_draw_closed_polyline(outer, Color(COLOR_PLAYER, 0.94), 2.2)
	draw_colored_polygon(inner, Color("#17333b", 0.92))
	_draw_closed_polyline(inner, Color(COLOR_OUTER, 0.95), 1.8)
	if _player_icon != null:
		var texture_size := _player_icon.get_size()
		var portrait_region := Rect2(
			Vector2(texture_size.x * 0.29, 0),
			Vector2(texture_size.x * 0.42, texture_size.y * 0.36)
		)
		draw_texture_rect_region(
			_player_icon,
			Rect2(position - Vector2(12, 12), Vector2(24, 24)),
			portrait_region,
			Color.WHITE,
			false,
			true
		)
	else:
		draw_line(position + Vector2(-6, 0), position + Vector2(6, 0), COLOR_PLAYER, 1.6, true)
		draw_line(position + Vector2(0, -6), position + Vector2(0, 6), COLOR_PLAYER, 1.6, true)
	_draw_target_brackets(position, 26.0, Color(COLOR_OUTER, 0.92))


func _draw_entities() -> void:
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2())
	for entity in board.entities:
		var entity_id := str(entity.get("id", ""))
		if entity_id in _world_response_deployed_ids and _world_response_alpha <= 0.0:
			continue
		var coord: Array = entity.get("coord", [])
		var cell: Dictionary = board.get_cell(coord)
		if bool(entity.get("hidden", false)) and not bool(cell.get("revealed", false)):
			continue
		var replay_move := _world_response_move_for_entity(entity_id)
		var replaying := not replay_move.is_empty()
		var replay_progress := _world_response_move_progress(replay_move) if replaying else 1.0
		var detailed := not replaying and _entity_forecast_visual_mode(coord) == "detail"
		var prominent := (
			replaying
			or entity_id in _world_response_deployed_ids
			or detailed
			or bool(cell.get("revealed", false))
			or _grid_distance(coord, player_coord) <= 3
		)
		var node_position := _coord_to_position(coord)
		var position := _entity_token_position(coord)
		if replaying:
			var endpoints := _world_response_move_endpoints(replay_move)
			position = (endpoints[0] as Vector2).lerp(
				endpoints[1] as Vector2,
				replay_progress
			)
			if replay_progress <= 0.001:
				node_position = _coord_to_position(replay_move.get("from", []))
		if not map_rect.grow(32.0).has_point(node_position):
			continue
		var color := Color("#ee5b67")
		var enemy_id := str(entity.get("enemy_id", ""))
		if enemy_id in ["mx_nest_master", "mx_red_executor"]:
			color = Color("#f0a83a")
		var next_coord: Array = entity.get("next_coord", coord)
		if detailed and next_coord.size() == 2 and next_coord != coord:
			var next_position := _entity_token_position(next_coord)
			var travel := next_position - position
			var travel_distance := travel.length()
			if travel_distance > 0.01:
				draw_dashed_line(
					position,
					next_position,
					Color("#061019", 0.72),
					3.0,
					7.0,
					true,
					true
				)
				draw_dashed_line(
					position,
					next_position,
					Color(color, 0.74),
					1.35,
					7.0,
					true,
					true
				)
				var next_marker := _regular_polygon(next_position, 7.0, 5, -PI * 0.5)
				draw_colored_polygon(next_marker, Color(color, 0.1))
				_draw_closed_polyline(next_marker, Color(color, 0.72), 1.2)
				var arrow_direction := travel.normalized()
				var arrow_side := arrow_direction.rotated(PI * 0.5)
				var arrow_center := position.lerp(next_position, 0.62)
				draw_colored_polygon(PackedVector2Array([
					arrow_center + arrow_direction * 4.0,
					arrow_center - arrow_direction * 5.0 + arrow_side * 3.5,
					arrow_center - arrow_direction * 5.0 - arrow_side * 3.5,
				]), Color(color, 0.84))
		# 移动过程中只画棋子与轨迹；抵达前后再恢复归属短线，避免把固定节点看成被拖动。
		if not replaying or replay_progress <= 0.001 or replay_progress >= 0.999:
			draw_line(node_position, position, Color("#061019", 0.86), 3.0, true)
			draw_dashed_line(
				node_position,
				position,
				Color(color, 0.68),
				1.2,
				4.0,
				true,
				true
			)
			draw_circle(node_position, 4.2, Color("#061019", 0.94))
			draw_arc(node_position, 4.2, 0.0, TAU, 18, Color(color, 0.92), 1.4, true)
		var token_radius := ENTITY_TOKEN_RADIUS if prominent else ENTITY_COMPACT_RADIUS
		var enemy_halo := _regular_polygon(position, token_radius + 4.0, 5, -PI * 0.5)
		var enemy_frame := _regular_polygon(position, token_radius, 5, -PI * 0.5)
		var enemy_inner := _regular_polygon(position, token_radius - 4.0, 5, -PI * 0.5)
		draw_colored_polygon(enemy_halo, Color(color, 0.14 if detailed else 0.07))
		draw_colored_polygon(enemy_frame, Color("#05090f", 0.98))
		_draw_closed_polyline(enemy_frame, Color(color, 1.0 if detailed else 0.9), 2.2 if detailed else 1.7)
		draw_colored_polygon(enemy_inner, Color(color, 0.34 if detailed else 0.24))
		_draw_closed_polyline(enemy_inner, Color(color, 0.82), 1.0)
		_draw_enemy_symbol(
			position,
			enemy_id if not enemy_id.is_empty() else str(entity.get("behavior", "chase")),
			color,
			0.86 if prominent else 0.66
		)
		if detailed:
			_draw_target_brackets(position, token_radius + 6.0, color.lightened(0.16))
		var remaining := maxi(0, int(entity.get("next_action_tick", 0)) - world_tick)
		if detailed:
			_draw_intent_icon(
				_entity_intent_position(position, coord, remaining),
				str(entity.get("behavior", "")),
				color
			)
		if remaining <= 9:
			if detailed:
				var counter_text := "T+%d" % remaining
				var counter_rect := _entity_counter_rect(position, coord, counter_text)
				var counter_font := ThemeDB.fallback_font
				var counter_baseline := (
					counter_rect.position.y
					+ (counter_rect.size.y - counter_font.get_height(ENTITY_COUNTER_FONT_SIZE)) * 0.5
					+ counter_font.get_ascent(ENTITY_COUNTER_FONT_SIZE)
				)
				draw_rect(counter_rect, Color("#07111c", 0.96), true)
				draw_rect(counter_rect, Color(color, 0.86), false, 1.0)
				draw_string(
					counter_font,
					Vector2(counter_rect.position.x + 4.0, counter_baseline),
					counter_text,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					ENTITY_COUNTER_FONT_SIZE,
					color
				)
			else:
				var badge_position := position + Vector2(
					token_radius * 0.34,
					-token_radius * 0.3
				)
				var badge_text := str(remaining)
				var badge_font := ThemeDB.fallback_font
				var badge_text_width := badge_font.get_string_size(
					badge_text,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					ENTITY_BADGE_FONT_SIZE
				).x
				var badge_baseline := (
					badge_font.get_ascent(ENTITY_BADGE_FONT_SIZE)
					- badge_font.get_descent(ENTITY_BADGE_FONT_SIZE)
				) * 0.5
				draw_circle(badge_position, ENTITY_BADGE_RADIUS, Color("#07111c", 0.98))
				draw_arc(
					badge_position,
					ENTITY_BADGE_RADIUS,
					0.0,
					TAU,
					16,
					Color(color, 0.82),
					1.0,
					true
				)
				draw_string(
					badge_font,
					badge_position + Vector2(-badge_text_width * 0.5, badge_baseline),
					badge_text,
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					ENTITY_BADGE_FONT_SIZE,
					color
				)


func _is_entity_detail_visible(coord: Array) -> bool:
	return _entity_forecast_visual_mode(coord) == "detail"


func _entity_forecast_visual_mode(coord: Array) -> String:
	return "detail" if coord == _entity_detail_focus_coord() else "summary"


func _entity_detail_focus_coord() -> Array:
	if board == null:
		return []
	if _hovered_coord.size() == 2 and not board.get_entity_at(_hovered_coord).is_empty():
		return _hovered_coord
	if cursor_coord.size() == 2 and not board.get_entity_at(cursor_coord).is_empty():
		return cursor_coord
	return []


func _entity_counter_rect(position: Vector2, coord: Array, counter_text: String) -> Rect2:
	var counter_size := ThemeDB.fallback_font.get_string_size(
		counter_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		ENTITY_COUNTER_FONT_SIZE
	) + Vector2(8.0, 0.0)
	var rect_size := Vector2(counter_size.x, ENTITY_COUNTER_HEIGHT)
	var outside_gap := ENTITY_TOKEN_RADIUS + 12.0
	var offsets: Array[Vector2] = [
		Vector2(7.0, -rect_size.y - 6.0),
		Vector2(-rect_size.x - 7.0, -rect_size.y - 6.0),
		Vector2(7.0, 6.0),
		Vector2(-rect_size.x - 7.0, 6.0),
		Vector2(outside_gap, -rect_size.y * 0.5),
		Vector2(-rect_size.x - outside_gap, -rect_size.y * 0.5),
		Vector2(-rect_size.x * 0.5, -rect_size.y - outside_gap),
		Vector2(-rect_size.x * 0.5, outside_gap),
	]
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2(Vector2.ZERO, size))
	var safe_rect := map_rect.grow(-2.0)
	var node_position := _coord_to_position(coord)
	var outward := (position - node_position).normalized()
	var node_positions := _active_node_screen_positions()
	var node_radii := _active_node_visual_radii()
	var best_rect := Rect2(position + offsets[0], rect_size)
	var best_score := -INF
	for offset_index in offsets.size():
		var candidate := Rect2(position + offsets[offset_index], rect_size)
		var candidate_center := candidate.get_center()
		var score := (candidate_center - position).normalized().dot(outward) * 24.0
		if not safe_rect.encloses(candidate):
			score -= 100000.0
		for other_coord_key in node_positions:
			var other_position: Vector2 = node_positions[other_coord_key]
			var distance := candidate_center.distance_to(other_position)
			score += minf(distance, 72.0) * 0.12
			var node_radius := float(node_radii.get(other_coord_key, NODE_RADIUS_EMPHASIZED + 2.0))
			var node_bounds := Rect2(
				other_position - Vector2.ONE * node_radius,
				Vector2.ONE * node_radius * 2.0
			)
			if candidate.intersects(node_bounds):
				score -= 5000.0
		for token_position_value in _entity_token_position_cache.values():
			var token_position := token_position_value as Vector2
			if token_position.is_equal_approx(position):
				continue
			var distance := candidate_center.distance_to(token_position)
			score += minf(distance, 72.0) * 0.18
			if candidate.grow(15.0).has_point(token_position):
				score -= 8000.0
		# 同分时保持固定角落顺序，避免悬停时标签抖动。
		score -= float(offset_index) * 0.01
		if score > best_score:
			best_score = score
			best_rect = candidate
	return best_rect


func _entity_intent_position(position: Vector2, coord: Array, remaining: int) -> Vector2:
	var blocked_rect := Rect2()
	if remaining <= 9:
		blocked_rect = _entity_counter_rect(position, coord, "T+%d" % remaining)
	return _entity_auxiliary_position(
		position,
		coord,
		[
			Vector2(-10.0, -10.0),
			Vector2(10.0, -10.0),
			Vector2(-10.0, 10.0),
			Vector2(10.0, 10.0),
			Vector2(-18.0, -18.0),
			Vector2(18.0, -18.0),
			Vector2(-18.0, 18.0),
			Vector2(18.0, 18.0),
			Vector2(0.0, -24.0),
			Vector2(24.0, 0.0),
			Vector2(0.0, 24.0),
			Vector2(-24.0, 0.0),
			# 极密簇的最终回退：叠入棋子内部，不允许把意图图标压到固定节点上。
			Vector2.ZERO,
		],
		5.5,
		blocked_rect
	)


func _entity_auxiliary_position(
	position: Vector2,
	coord: Array,
	offsets: Array,
	radius: float,
	blocked_rect: Rect2 = Rect2()
) -> Vector2:
	var candidate_offsets: Array = offsets.duplicate()
	# 附属标签比棋子更容易撞上放大的节点；两圈稀疏回退只在评分时参与，不改变棋子位置。
	for ring_radius in [30.0, 42.0]:
		for direction_index in 12:
			var angle := TAU * float(direction_index) / 12.0
			candidate_offsets.append(Vector2(cos(angle), sin(angle)) * ring_radius)
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2(Vector2.ZERO, size))
	var safe_rect := map_rect.grow(-(radius + 1.0))
	var node_position := _coord_to_position(coord)
	var outward := (position - node_position).normalized()
	var node_positions := _active_node_screen_positions()
	var node_radii := _active_node_visual_radii()
	var best_position := position + (candidate_offsets[0] as Vector2)
	var best_score := -INF
	for offset_index in candidate_offsets.size():
		var candidate := position + (candidate_offsets[offset_index] as Vector2)
		var candidate_bounds := Rect2(
			candidate - Vector2.ONE * radius,
			Vector2.ONE * radius * 2.0
		)
		var score := (candidate - position).normalized().dot(outward) * 24.0
		if not safe_rect.has_point(candidate):
			score -= 100000.0
		if blocked_rect.size != Vector2.ZERO and candidate_bounds.intersects(blocked_rect):
			score -= 20000.0
		for node_key in node_positions:
			var other_position: Vector2 = node_positions[node_key]
			var node_radius := float(node_radii.get(node_key, NODE_RADIUS_EMPHASIZED + 2.0))
			var clearance := candidate.distance_to(other_position) - node_radius - radius
			score += minf(maxf(clearance, 0.0), 48.0) * 0.12
			var node_bounds := Rect2(
				other_position - Vector2.ONE * node_radius,
				Vector2.ONE * node_radius * 2.0
			)
			if candidate_bounds.intersects(node_bounds):
				score -= 50000.0
			if clearance < 0.0:
				score -= (1.0 - clearance) * 8000.0
		for token_position_value in _entity_token_position_cache.values():
			var token_position := token_position_value as Vector2
			if token_position.is_equal_approx(position):
				continue
			var clearance := candidate.distance_to(token_position) - ENTITY_TOKEN_RADIUS - radius
			if clearance < 0.0:
				score -= (1.0 - clearance) * 10000.0
		score -= float(offset_index) * 0.01
		if score > best_score:
			best_score = score
			best_position = candidate
	return best_position


func _entity_visual_parts(entity: Dictionary) -> Array[Rect2]:
	var parts: Array[Rect2] = []
	var coord: Array = entity.get("coord", [])
	if board == null or coord.size() != 2:
		return parts
	var cell: Dictionary = board.get_cell(coord)
	if bool(entity.get("hidden", false)) and not bool(cell.get("revealed", false)):
		return parts
	var detailed := _is_entity_detail_visible(coord)
	var prominent := (
		detailed
		or bool(cell.get("revealed", false))
		or _grid_distance(coord, player_coord) <= 3
	)
	var position := _entity_token_position(coord)
	var token_radius := ENTITY_TOKEN_RADIUS if prominent else ENTITY_COMPACT_RADIUS
	parts.append(Rect2(
		position - Vector2.ONE * token_radius,
		Vector2.ONE * token_radius * 2.0
	))
	var remaining := maxi(0, int(entity.get("next_action_tick", 0)) - world_tick)
	if remaining > 9:
		return parts
	if detailed:
		var intent_position := _entity_intent_position(position, coord, remaining)
		parts.append(Rect2(intent_position - Vector2.ONE * 5.5, Vector2.ONE * 11.0))
		parts.append(_entity_counter_rect(position, coord, "T+%d" % remaining))
	return parts


func _grid_distance(first: Array, second: Array) -> int:
	if first.size() != 2 or second.size() != 2:
		return 999
	return maxi(
		absi(int(first[0]) - int(second[0])),
		absi(int(first[1]) - int(second[1]))
	)


func _entity_token_position(coord: Array) -> Vector2:
	if board == null or coord.size() != 2:
		return Vector2.ZERO
	if _entity_token_position_cache.is_empty():
		_rebuild_entity_token_position_cache()
	var coord_key: String = board.coord_key(coord)
	if _entity_token_position_cache.has(coord_key):
		return _entity_token_position_cache[coord_key]
	var reserved_positions: Array[Vector2] = []
	for cached_position in _entity_token_position_cache.values():
		reserved_positions.append(cached_position as Vector2)
	return _best_entity_token_candidate(coord, reserved_positions, -1).get(
		"position",
		_coord_to_position(coord) + Vector2(ENTITY_TOKEN_OFFSET, -ENTITY_TOKEN_OFFSET)
	)


func _rebuild_entity_token_position_cache() -> void:
	_entity_token_position_cache.clear()
	if board == null or board.entities.is_empty():
		return
	var ordered_entities: Array[Dictionary] = board.entities.duplicate()
	ordered_entities.sort_custom(_sort_entity_tokens)
	var node_positions := _active_node_screen_positions()
	var node_radii := _active_node_visual_radii()
	var entity_choices := {}
	for entity in ordered_entities:
		var entity_id := str(entity.get("id", ""))
		entity_choices[entity_id] = _entity_token_candidates(
			entity.get("coord", []),
			node_positions,
			node_radii,
			int(_entity_token_slot_memory.get(entity_id, -1))
		)
	var best_layout: Dictionary = {}
	var best_slots: Dictionary = {}
	var best_has_legal_node_clearance := false
	var best_minimum_node_clearance := -INF
	var best_minimum_spacing := -INF
	var best_quality := -INF
	for rotation in ordered_entities.size():
		var layout: Dictionary = {}
		var layout_slots: Dictionary = {}
		var assigned_positions: Array[Vector2] = []
		var layout_minimum_node_clearance := INF
		var layout_quality := 0.0
		for offset_index in ordered_entities.size():
			var entity_index := (rotation + offset_index) % ordered_entities.size()
			var coord: Array = ordered_entities[entity_index].get("coord", [])
			if coord.size() != 2:
				continue
			var entity_id := str(ordered_entities[entity_index].get("id", ""))
			var preferred_slot := int(_entity_token_slot_memory.get(entity_id, -1))
			var choice: Dictionary = _best_entity_token_choice(
				entity_choices.get(entity_id, []),
				assigned_positions,
				preferred_slot
			)
			var position: Vector2 = choice.get("position", _coord_to_position(coord))
			layout[board.coord_key(coord)] = position
			layout_slots[entity_id] = int(choice.get("slot", 0))
			assigned_positions.append(position)
			layout_minimum_node_clearance = minf(
				layout_minimum_node_clearance,
				float(choice.get("node_clearance", -INF))
			)
			layout_quality += float(choice.get("score", 0.0))
		var minimum_spacing := _minimum_position_spacing(assigned_positions)
		var has_legal_node_clearance := layout_minimum_node_clearance >= -0.25
		if (
			(has_legal_node_clearance and not best_has_legal_node_clearance)
			or (
				has_legal_node_clearance == best_has_legal_node_clearance
				and (
					(
						has_legal_node_clearance
						and (
							minimum_spacing > best_minimum_spacing + 0.01
							or (
								is_equal_approx(minimum_spacing, best_minimum_spacing)
								and layout_quality > best_quality
							)
						)
					)
					or (
						not has_legal_node_clearance
						and (
							layout_minimum_node_clearance > best_minimum_node_clearance + 0.01
							or (
								is_equal_approx(layout_minimum_node_clearance, best_minimum_node_clearance)
								and minimum_spacing > best_minimum_spacing
							)
						)
					)
				)
			)
		):
			best_layout = layout
			best_slots = layout_slots
			best_has_legal_node_clearance = has_legal_node_clearance
			best_minimum_node_clearance = layout_minimum_node_clearance
			best_minimum_spacing = minimum_spacing
			best_quality = layout_quality
	var repaired_layout := _repair_entity_token_spacing(
		best_layout,
		best_slots,
		ordered_entities,
		entity_choices
	)
	best_layout = repaired_layout.get("layout", best_layout)
	best_slots = repaired_layout.get("slots", best_slots)
	_entity_token_position_cache = best_layout
	_entity_token_slot_memory = best_slots


func _repair_entity_token_spacing(
	layout: Dictionary,
	slots: Dictionary,
	ordered_entities: Array[Dictionary],
	entity_choices: Dictionary
) -> Dictionary:
	var repaired_layout := layout.duplicate()
	var repaired_slots := slots.duplicate()
	var current_spacing := _minimum_layout_spacing(repaired_layout)
	for _repair_pass in ordered_entities.size():
		if current_spacing >= ENTITY_TOKEN_MIN_SPACING - 0.01:
			break
		var best_spacing := current_spacing
		var best_coord_key := ""
		var best_entity_id := ""
		var best_choice: Dictionary = {}
		for entity in ordered_entities:
			var coord: Array = entity.get("coord", [])
			if coord.size() != 2:
				continue
			var coord_key: String = board.coord_key(coord)
			var entity_id := str(entity.get("id", ""))
			for raw_choice in entity_choices.get(entity_id, []):
				var choice: Dictionary = raw_choice
				if float(choice.get("node_clearance", -INF)) < -0.25:
					continue
				var candidate: Vector2 = choice.get("position", Vector2.ZERO)
				var candidate_spacing := _minimum_layout_spacing_with_replacement(
					repaired_layout,
					coord_key,
					candidate
				)
				if candidate_spacing > best_spacing + 0.01:
					best_spacing = candidate_spacing
					best_coord_key = coord_key
					best_entity_id = entity_id
					best_choice = choice
		if best_choice.is_empty():
			break
		repaired_layout[best_coord_key] = best_choice.get("position", Vector2.ZERO)
		repaired_slots[best_entity_id] = int(best_choice.get("slot", 0))
		current_spacing = best_spacing
	return {
		"layout": repaired_layout,
		"slots": repaired_slots,
	}


func _minimum_layout_spacing(layout: Dictionary) -> float:
	var positions: Array[Vector2] = []
	for position_value in layout.values():
		positions.append(position_value as Vector2)
	return _minimum_position_spacing(positions)


func _minimum_layout_spacing_with_replacement(
	layout: Dictionary,
	replaced_key: String,
	replacement: Vector2
) -> float:
	var positions: Array[Vector2] = []
	for coord_key_value in layout:
		var coord_key := str(coord_key_value)
		positions.append(replacement if coord_key == replaced_key else layout[coord_key] as Vector2)
	return _minimum_position_spacing(positions)


func _best_entity_token_candidate(
	coord: Array,
	reserved_positions: Array[Vector2],
	preferred_slot: int
) -> Dictionary:
	var node_positions := _active_node_screen_positions()
	var node_radii := _active_node_visual_radii()
	return _best_entity_token_choice(
		_entity_token_candidates(coord, node_positions, node_radii, preferred_slot),
		reserved_positions,
		preferred_slot
	)


func _active_node_screen_positions() -> Dictionary:
	if not _active_node_screen_position_cache.is_empty():
		return _active_node_screen_position_cache
	if board == null:
		return {}
	for active_coord in board.get_active_coords():
		_active_node_screen_position_cache[board.coord_key(active_coord)] = _coord_to_position(
			active_coord
		)
	return _active_node_screen_position_cache


func _active_node_visual_radii() -> Dictionary:
	if not _active_node_visual_radius_cache.is_empty():
		return _active_node_visual_radius_cache
	if board == null:
		return {}
	for cell in board.cells:
		if not bool(cell.get("active", false)):
			continue
		var coord: Array = cell.get("coord", [])
		# 敌方棋子位置不能随游标重排，因此统一为每个节点预留选中态增量。
		_active_node_visual_radius_cache[board.coord_key(coord)] = (
			_cell_visual_radius(cell, false) + ENTITY_NODE_SELECTION_MARGIN
		)
	return _active_node_visual_radius_cache


func _clear_static_node_geometry_cache() -> void:
	_active_node_screen_position_cache.clear()
	_active_node_visual_radius_cache.clear()


func _entity_token_candidates(
	coord: Array,
	node_positions: Dictionary,
	node_radii: Dictionary = {},
	required_slot: int = -1
) -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	if board == null or coord.size() != 2:
		return choices
	var node_position := _coord_to_position(coord)
	var offsets: Array[Vector2] = [
		Vector2(ENTITY_TOKEN_OFFSET, -ENTITY_TOKEN_OFFSET),
		Vector2(-ENTITY_TOKEN_OFFSET, -ENTITY_TOKEN_OFFSET),
		Vector2(ENTITY_TOKEN_OFFSET, ENTITY_TOKEN_OFFSET),
		Vector2(-ENTITY_TOKEN_OFFSET, ENTITY_TOKEN_OFFSET),
		Vector2(0.0, -ENTITY_TOKEN_OFFSET * 1.42),
		Vector2(ENTITY_TOKEN_OFFSET * 1.42, 0.0),
		Vector2(0.0, ENTITY_TOKEN_OFFSET * 1.42),
		Vector2(-ENTITY_TOKEN_OFFSET * 1.42, 0.0),
	]
	# 每名敌人固定保留近环和远环，拥挤节点再用中环16方位补缝隙。
	var far_radius := ENTITY_TOKEN_OFFSET * 2.6
	for direction_index in 8:
		var angle := -PI * 0.5 + TAU * float(direction_index) / 8.0
		offsets.append(Vector2(cos(angle), sin(angle)) * far_radius)
	var outer_radius := ENTITY_TOKEN_OFFSET * 1.92
	for direction_index in 16:
		var angle := -PI * 0.5 + TAU * float(direction_index) / 16.0
		offsets.append(Vector2(cos(angle), sin(angle)) * outer_radius)
	for direction_index in 8:
		var angle := -PI * 0.375 + TAU * float(direction_index) / 8.0
		offsets.append(Vector2(cos(angle), sin(angle)) * far_radius)
	# 极密簇只在近环与远环都无合法位置时使用逃逸环，宁可拉长归属线也不覆盖节点。
	var escape_radius := ENTITY_TOKEN_OFFSET * 3.35
	for direction_index in 24:
		var angle := -PI * 0.5 + TAU * float(direction_index) / 24.0
		offsets.append(Vector2(cos(angle), sin(angle)) * escape_radius)
	var map_rect: Rect2 = _projection_metrics().get("rect", Rect2(Vector2.ZERO, size))
	var safe_rect := map_rect.grow(-(ENTITY_TOKEN_RADIUS + 3.0))
	var safe_bottom := safe_rect.end.y
	safe_rect.position.y = maxf(
		safe_rect.position.y,
		REGION_RAIL_HEIGHT + ENTITY_TOKEN_RADIUS + 4.0
	)
	safe_rect.size.y = maxf(0.0, safe_bottom - safe_rect.position.y)
	var coord_key: String = board.coord_key(coord)
	var player_position := Vector2(INF, INF)
	if player_coord.size() == 2:
		var player_key: String = board.coord_key(player_coord)
		if node_positions.has(player_key):
			player_position = node_positions[player_key] as Vector2
		else:
			player_position = _coord_to_position(player_coord)
	var legal_candidate_count := 0
	for offset_index in offsets.size():
		# 前40个常规落点已有选择时不扫描逃逸环；记忆中的逃逸槽仍会完整恢复。
		if (
			offset_index == 40
			and required_slot < 40
			and legal_candidate_count >= 2
		):
			break
		var candidate := node_position + offsets[offset_index]
		var nearest_node_distance := INF
		var nearest_node_clearance := INF
		for other_coord_key_value in node_positions:
			var other_coord_key := str(other_coord_key_value)
			if other_coord_key == coord_key:
				continue
			var other_position: Vector2 = node_positions[other_coord_key]
			var other_radius := float(node_radii.get(other_coord_key, NODE_RADIUS_EMPHASIZED + 2.0))
			var node_distance := candidate.distance_to(other_position)
			nearest_node_distance = minf(
				nearest_node_distance,
				node_distance
			)
			nearest_node_clearance = minf(
				nearest_node_clearance,
				node_distance - other_radius - ENTITY_TOKEN_RADIUS
			)
		var player_distance := (
			candidate.distance_to(player_position)
			if player_coord.size() == 2
			else INF
		)
		var base_score := (
			minf(player_distance, 80.0) * 3.0
			+ minf(nearest_node_distance, 64.0)
			- maxf(0.0, candidate.distance_to(node_position) - ENTITY_TOKEN_OFFSET * 1.42) * 1.4
			- float(offset_index) * 0.01
		)
		if player_distance < ENTITY_PLAYER_MIN_SPACING:
			base_score -= (ENTITY_PLAYER_MIN_SPACING - player_distance) * 800.0
		if nearest_node_clearance < 1.0:
			base_score -= (1.0 - nearest_node_clearance) * 1200.0
		if not safe_rect.has_point(candidate):
			base_score -= 100000.0
		if (
			nearest_node_clearance >= -0.25
			and player_distance >= ENTITY_PLAYER_MIN_SPACING
			and safe_rect.has_point(candidate)
		):
			legal_candidate_count += 1
		choices.append({
			"position": candidate,
			"base_score": base_score,
			"node_clearance": nearest_node_clearance,
			"slot": offset_index,
		})
		# 常规节点只需近环；拥挤或贴边节点才逐级启用外环，避免每帧穷举40个落点。
		if (
			offset_index in [15, 31]
			and required_slot <= offset_index
			and legal_candidate_count >= 4
		):
			break
	return choices


func _best_entity_token_choice(
	choices: Array,
	reserved_positions: Array[Vector2],
	preferred_slot: int
) -> Dictionary:
	if choices.is_empty():
		return {}
	var best_choice: Dictionary = choices[0]
	var best_node_clearance := -INF
	var best_has_legal_node_clearance := false
	var best_score := -INF
	for raw_choice in choices:
		var choice: Dictionary = raw_choice
		var candidate: Vector2 = choice.get("position", Vector2.ZERO)
		var node_clearance := float(choice.get("node_clearance", -INF))
		var has_legal_node_clearance := node_clearance >= -0.25
		var nearest_token_distance := INF
		for reserved_position in reserved_positions:
			nearest_token_distance = minf(
				nearest_token_distance,
				candidate.distance_to(reserved_position)
			)
		var score := (
			float(choice.get("base_score", 0.0))
			+ minf(nearest_token_distance, 80.0) * 8.0
		)
		if int(choice.get("slot", -1)) == preferred_slot:
			score += 1000.0
		if nearest_token_distance < ENTITY_TOKEN_MIN_SPACING:
			score -= (ENTITY_TOKEN_MIN_SPACING - nearest_token_distance) * 1000.0
		# 固定节点不可被移动棋子盖住：先满足节点净距，再在合法位置里优化敌人间距。
		if (
			(has_legal_node_clearance and not best_has_legal_node_clearance)
			or (
				has_legal_node_clearance == best_has_legal_node_clearance
				and (
					(
						has_legal_node_clearance
						and score > best_score
					)
					or (
						not has_legal_node_clearance
						and (
							node_clearance > best_node_clearance + 0.01
							or (
								is_equal_approx(node_clearance, best_node_clearance)
								and score > best_score
							)
						)
					)
				)
			)
		):
			best_score = score
			best_choice = choice
			best_node_clearance = node_clearance
			best_has_legal_node_clearance = has_legal_node_clearance
	var result := best_choice.duplicate()
	result["score"] = best_score
	return result


func _minimum_position_spacing(positions: Array[Vector2]) -> float:
	if positions.size() < 2:
		return INF
	var minimum_spacing := INF
	for first_index in positions.size():
		for second_index in range(first_index + 1, positions.size()):
			minimum_spacing = minf(
				minimum_spacing,
				positions[first_index].distance_to(positions[second_index])
			)
	return minimum_spacing


func _sort_entity_tokens(first: Dictionary, second: Dictionary) -> bool:
	var first_order := int(first.get("turn_order", 0))
	var second_order := int(second.get("turn_order", 0))
	if first_order == second_order:
		return str(first.get("id", "")) < str(second.get("id", ""))
	return first_order < second_order


func _draw_intent_icon(position: Vector2, behavior: String, color: Color) -> void:
	var frame := _regular_polygon(position, 5.5, 4, 0.0)
	draw_colored_polygon(frame, Color("#07111c", 0.96))
	_draw_closed_polyline(frame, Color(color, 0.76), 1.2)
	match behavior:
		"guard":
			draw_arc(position, 4.0, PI, TAU, 8, color, 1.5, true)
			draw_line(position + Vector2(-4, 0), position + Vector2(0, 4), color, 1.5, true)
			draw_line(position + Vector2(4, 0), position + Vector2(0, 4), color, 1.5, true)
		"chase":
			draw_polyline(PackedVector2Array([
				position + Vector2(-3.5, -3.5),
				position + Vector2(2.5, 0),
				position + Vector2(-3.5, 3.5),
			]), color, 1.7, true)
		"patrol":
			draw_arc(position, 4.0, 0.25, TAU - 0.55, 10, color, 1.5, true)
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(3.5, -3),
				position + Vector2(5, 1),
				position + Vector2(1, 0),
			]), color)
		"loot":
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(0, -4),
				position + Vector2(4, 0),
				position + Vector2(0, 4),
				position + Vector2(-4, 0),
			]), color)
		_:
			draw_circle(position, 3.0, color)


func _coord_at_position(position: Vector2) -> Array:
	if board == null:
		return []
	if position.y <= REGION_RAIL_HEIGHT + 4.0:
		return []
	_refresh_displayed_coord_keys()
	var best_coord: Array = []
	var best_distance := INF
	for entity in board.entities:
		var entity_coord: Array = entity.get("coord", [])
		var entity_cell: Dictionary = board.get_cell(entity_coord)
		if bool(entity.get("hidden", false)) and not bool(entity_cell.get("revealed", false)):
			continue
		var entity_distance := position.distance_to(_entity_token_position(entity_coord))
		if entity_distance <= ENTITY_TOKEN_RADIUS + 8.0 and entity_distance < best_distance:
			best_distance = entity_distance
			best_coord = entity_coord.duplicate()
	for coord in board.get_active_coords():
		if not displayed_coord_keys.has(board.coord_key(coord)):
			continue
		var distance := position.distance_to(_coord_to_position(coord))
		if distance <= _node_hit_radius(coord) and distance < best_distance:
			best_distance = distance
			best_coord = coord.duplicate()
	return best_coord


func _coord_to_position(coord: Array) -> Vector2:
	var metrics := _projection_metrics()
	var rect: Rect2 = metrics.get("rect", Rect2(Vector2.ZERO, size))
	var normalized := _stable_normalized_coord(coord, metrics)
	return _transform_point(rect.position + normalized * rect.size, rect.get_center())


func _presentation_normalized_coord(coord: Array, metrics: Dictionary) -> Vector2:
	var minimum: Vector2 = metrics.get("minimum", Vector2.ZERO)
	var span: Vector2 = metrics.get("span", Vector2.ONE)
	var normalized := Vector2(
		(float(coord[0]) - minimum.x) / span.x,
		(float(coord[1]) - minimum.y) / span.y
	)
	normalized = _warp_normalized_coord(normalized, coord)
	if _layout_anchor_coord.size() == 2:
		var anchor_normalized := Vector2(
			(float(_layout_anchor_coord[0]) - minimum.x) / span.x,
			(float(_layout_anchor_coord[1]) - minimum.y) / span.y
		)
		anchor_normalized = _warp_normalized_coord(anchor_normalized, _layout_anchor_coord)
		normalized = _focus_layout_cluster(normalized, anchor_normalized)
	return normalized


func _stable_normalized_coord(coord: Array, metrics: Dictionary) -> Vector2:
	_ensure_layout_cache(metrics)
	return _layout_normalized_cache.get(
		board.coord_key(coord),
		_presentation_normalized_coord(coord, metrics)
	)


func _ensure_layout_cache(metrics: Dictionary) -> void:
	if (
		board == null
		or (
			not _layout_normalized_cache.is_empty()
			and _layout_cache_viewport_size == size
		)
	):
		return
	_layout_normalized_cache.clear()
	_layout_cache_viewport_size = size
	var rect: Rect2 = metrics.get("rect", Rect2(Vector2.ZERO, size))
	var coords: Array[Array] = board.get_active_coords()
	coords.sort_custom(func(first: Array, second: Array) -> bool:
		return (
			int(first[1]) < int(second[1])
			or (int(first[1]) == int(second[1]) and int(first[0]) < int(second[0]))
		)
	)
	var anchor_key: String = (
		board.coord_key(_layout_anchor_coord)
		if _layout_anchor_coord.size() == 2
		else ""
	)
	var positions: Array[Vector2] = []
	var clearances: Array[float] = []
	var anchor_index := -1
	for coord_index in coords.size():
		var coord: Array = coords[coord_index]
		positions.append(_presentation_normalized_coord(coord, metrics))
		clearances.append(_visual_clearance(coord))
		if board.coord_key(coord) == anchor_key:
			anchor_index = coord_index
	# 顺序松弛直接修正每一对重叠节点。固定顺序和迭代上限保证同一棋盘可复现，
	# 永久锚定投放点，避免玩家移动后整个路线簇产生视觉漂移。
	for _iteration in LAYOUT_RELAXATION_STEPS:
		var maximum_overlap := 0.0
		for first_index in coords.size():
			for second_index in range(first_index + 1, coords.size()):
				var first_position: Vector2 = positions[first_index]
				var second_position: Vector2 = positions[second_index]
				var delta_pixels := (first_position - second_position) * rect.size
				var distance := delta_pixels.length()
				var minimum_distance := clearances[first_index] + clearances[second_index] + LAYOUT_CLEARANCE_MARGIN
				if distance >= minimum_distance:
					continue
				var overlap := minimum_distance - distance
				maximum_overlap = maxf(maximum_overlap, overlap)
				var direction := delta_pixels.normalized()
				if distance < 0.01:
					var angle := float(absi(hash("%d>%d" % [first_index, second_index]))) * 0.001
					direction = Vector2(cos(angle), sin(angle))
				direction = _edge_aware_separation_direction(
					direction,
					first_position,
					second_position
				)
				var correction := direction * (overlap + 0.35)
				if first_index == anchor_index:
					positions[second_index] = _clamp_layout_position(
						second_position, -correction, rect
					)
				elif second_index == anchor_index:
					positions[first_index] = _clamp_layout_position(
						first_position, correction, rect
					)
				else:
					positions[first_index] = _clamp_layout_position(
						first_position, correction * 0.5, rect
					)
					positions[second_index] = _clamp_layout_position(
						second_position, -correction * 0.5, rect
					)
		if maximum_overlap <= LAYOUT_OVERLAP_EPSILON:
			break
	_fit_layout_positions(positions, anchor_index)
	for coord_index in coords.size():
		_layout_normalized_cache[board.coord_key(coords[coord_index])] = positions[coord_index]


func _fit_layout_positions(positions: Array[Vector2], anchor_index: int) -> void:
	if positions.is_empty():
		return
	var minimum := positions[0]
	var maximum := positions[0]
	for position in positions:
		minimum.x = minf(minimum.x, position.x)
		minimum.y = minf(minimum.y, position.y)
		maximum.x = maxf(maximum.x, position.x)
		maximum.y = maxf(maximum.y, position.y)
	var anchor := (
		positions[anchor_index]
		if anchor_index >= 0 and anchor_index < positions.size()
		else (minimum + maximum) * 0.5
	)
	# 投放点保持在行动画布中央，同时两侧最远路线触达安全边界。
	# 分段单调映射保留每侧节点顺序，不会像整体平移那样把另一侧挤出画布。
	for index in positions.size():
		positions[index] = Vector2(
			_fit_layout_axis(
				positions[index].x,
				minimum.x,
				anchor.x,
				maximum.x,
				LAYOUT_FOCAL_POINT.x
			),
			_fit_layout_axis(
				positions[index].y,
				minimum.y,
				anchor.y,
				maximum.y,
				LAYOUT_FOCAL_POINT.y
			)
		)


func _fit_layout_axis(
	value: float,
	minimum: float,
	anchor: float,
	maximum: float,
	focal: float
) -> float:
	if value <= anchor:
		var lower_span := anchor - minimum
		if lower_span <= 0.0001:
			return focal
		return lerpf(LAYOUT_EDGE_MIN, focal, (value - minimum) / lower_span)
	var upper_span := maximum - anchor
	if upper_span <= 0.0001:
		return focal
	return lerpf(focal, LAYOUT_EDGE_MAX, (value - anchor) / upper_span)


func _clamp_layout_position(
	position: Vector2,
	delta_pixels: Vector2,
	rect: Rect2
) -> Vector2:
	position += Vector2(
		delta_pixels.x / maxf(1.0, rect.size.x),
		delta_pixels.y / maxf(1.0, rect.size.y)
	)
	return Vector2(_contain_layout_axis(position.x), _contain_layout_axis(position.y))


func _edge_aware_separation_direction(
	direction: Vector2,
	first_position: Vector2,
	second_position: Vector2
) -> Vector2:
	# 两点同时压到边缘时，纯切向推力会把整排节点挤在同一像素线上。
	# 注入朝画布内的分量，让它们形成稳定错层而不是继续沿边互相推挤。
	if first_position.y <= 0.025 and second_position.y <= 0.025 and absf(direction.y) < 0.32:
		direction.y = 0.46
	elif first_position.y >= 0.975 and second_position.y >= 0.975 and absf(direction.y) < 0.32:
		direction.y = -0.46
	if first_position.x <= 0.025 and second_position.x <= 0.025 and absf(direction.x) < 0.32:
		direction.x = 0.46
	elif first_position.x >= 0.975 and second_position.x >= 0.975 and absf(direction.x) < 0.32:
		direction.x = -0.46
	return direction.normalized()


func _contain_layout_axis(value: float) -> float:
	const REFLECTION := 0.58
	if value < LAYOUT_EDGE_MIN:
		return clampf(
			LAYOUT_EDGE_MIN + (LAYOUT_EDGE_MIN - value) * REFLECTION,
			LAYOUT_EDGE_MIN,
			LAYOUT_EDGE_MAX
		)
	if value > LAYOUT_EDGE_MAX:
		return clampf(
			LAYOUT_EDGE_MAX - (value - LAYOUT_EDGE_MAX) * REFLECTION,
			LAYOUT_EDGE_MIN,
			LAYOUT_EDGE_MAX
		)
	return value


func _visual_clearance(coord: Array) -> float:
	var cell: Dictionary = board.get_cell(coord)
	var node_type := str(cell.get("node_type", "empty"))
	if node_type in ["battle", "elite", "boss", "exit_candidate"]:
		return 24.0
	if node_type not in ["empty", "core"]:
		return 21.0
	if _is_layout_macro_landmark(cell):
		return 18.0
	return 14.0


func _focus_layout_cluster(normalized: Vector2, anchor_normalized: Vector2) -> Vector2:
	# 以开局投放点为永久布局锚点。玩家移动、游标选择和敌人行动都不得重排地图。
	var local := normalized - anchor_normalized
	var distance := local.length()
	var centered := LAYOUT_FOCAL_POINT + Vector2(-local.x, local.y) * 1.65
	var influence := 1.0 - smoothstep(0.28, 0.72, distance)
	var focused := normalized.lerp(centered, influence)
	# 轻抬远端右侧分支，避免档案面板一侧的路线全部沉到画布底部。
	var right_fold := smoothstep(0.58, 0.9, focused.x)
	focused.y -= right_fold * 0.14
	focused.y = 0.5 + (focused.y - 0.5) * 1.18
	return Vector2(clampf(focused.x, 0.015, 0.985), clampf(focused.y, 0.015, 0.985))


func _find_layout_anchor(fallback: Array) -> Array:
	if board != null:
		for cell in board.cells:
			if (
				bool(cell.get("active", false))
				and str(cell.get("node_type", "")) == "start"
			):
				return (cell.get("coord", []) as Array).duplicate()
	return fallback.duplicate()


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
	) * 0.062 * edge_fade
	var route_bend := Vector2(
		sin(normalized.y * TAU * 1.35) * 0.048,
		cos(normalized.x * TAU * 1.15) * 0.04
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
	_clear_static_node_geometry_cache()
	_entity_token_position_cache.clear()
	queue_redraw()


func _clamp_pan(value: Vector2) -> Vector2:
	if _projection_cache.is_empty() and size != Vector2.ZERO:
		_projection_metrics()
	var rect: Rect2 = _projection_cache.get("rect", Rect2())
	if rect.size == Vector2.ZERO:
		return value
	# 100% 仍保留小范围镜头平移，让左键拖动始终有可见响应；放大后再按溢出画幅
	# 扩大范围。拓扑和逻辑坐标不会改变，复位仍能一键回到完整路线网。
	var max_x := maxf(
		MIN_VIEW_PAN_MARGIN,
		(zoom_factor - 1.0) * rect.size.x * 0.5 + MIN_VIEW_PAN_MARGIN
	)
	var max_y := maxf(
		MIN_VIEW_PAN_MARGIN,
		(zoom_factor - 1.0) * rect.size.y * 0.5 + MIN_VIEW_PAN_MARGIN
	)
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
	# 只为当前悬停/焦点节点显示一枚临时标签，避免常驻名称重新淹没路线。
	var font := ThemeDB.fallback_font
	var rect := _node_label_rect(position, text)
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


func _node_label_rect(position: Vector2, text: String) -> Rect2:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var rect_size := text_size + Vector2(18.0, 8.0)
	var below := Vector2(-rect_size.x * 0.5, 31.0)
	var above := Vector2(-rect_size.x * 0.5, -rect_size.y - 34.0)
	var right := Vector2(35.0, -rect_size.y * 0.5)
	var left := Vector2(-rect_size.x - 35.0, -rect_size.y * 0.5)
	var offsets: Array[Vector2] = [
		above, right, left, below,
		Vector2(-rect_size.x * 0.5, -rect_size.y - 54.0),
		Vector2(55.0, -rect_size.y * 0.5),
		Vector2(-rect_size.x - 55.0, -rect_size.y * 0.5),
		Vector2(-rect_size.x * 0.5, 52.0),
		Vector2(38.0, -rect_size.y - 38.0),
		Vector2(-rect_size.x - 38.0, -rect_size.y - 38.0),
		Vector2(38.0, 38.0),
		Vector2(-rect_size.x - 38.0, 38.0),
	]
	if position.y >= size.y * 0.35:
		var reordered: Array[Vector2] = [below, above, right, left]
		for offset in offsets.slice(4):
			reordered.append(offset as Vector2)
		offsets = reordered
	var rect := Rect2(position + offsets[0], rect_size)
	var best_score := INF
	var node_positions := _active_node_screen_positions()
	var node_radii := _active_node_visual_radii()
	var minimum_y := REGION_RAIL_HEIGHT + 4.0
	var maximum_y := size.y - rect_size.y - 76.0
	for index in offsets.size():
		var candidate := Rect2(position + offsets[index], rect_size)
		var score := float(index) * 0.15
		if (
			candidate.position.x < 6.0
			or candidate.end.x > size.x - 6.0
			or candidate.position.y < minimum_y
			or candidate.position.y > maximum_y
		):
			score += 100000.0
		for node_key in node_positions:
			var node_position: Vector2 = node_positions[node_key]
			var node_radius := float(node_radii.get(node_key, NODE_RADIUS_EMPHASIZED + 2.0))
			var node_bounds := Rect2(
				node_position - Vector2.ONE * node_radius,
				Vector2.ONE * node_radius * 2.0
			)
			if candidate.grow(2.0).intersects(node_bounds):
				score += 10000.0
		for token_position_value in _entity_token_position_cache.values():
			if candidate.grow(4.0).has_point(token_position_value as Vector2):
				score += 5000.0
		if score < best_score:
			best_score = score
			rect = candidate
	rect.position.x = clampf(rect.position.x, 6.0, size.x - rect.size.x - 6.0)
	rect.position.y = clampf(rect.position.y, minimum_y, maximum_y)
	return rect


func _draw_map_legend() -> void:
	var text := "⬡ 已解码　○ 近域未知　· 远端信号　┄ 迷雾链路　⌖ 玩家位置　左键拖动 · 滚轮缩放"
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var legend_rect := Rect2(Vector2(14, size.y - 30), text_size + Vector2(20, 12))
	draw_rect(legend_rect, Color(0.008, 0.025, 0.042, 0.7), true)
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
	var horizontal_padding := clampf(size.x * 0.07, 44.0, 78.0)
	var top_padding := REGION_RAIL_HEIGHT + 20.0
	# 底部为“下一步”行动条留出安全区，任何节点都不得被引导信息盖住。
	var bottom_padding := 78.0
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
	_layout_normalized_cache.clear()
	_clear_static_node_geometry_cache()
	_entity_token_position_cache.clear()
	pan_offset = _clamp_pan(pan_offset)
	queue_redraw()
