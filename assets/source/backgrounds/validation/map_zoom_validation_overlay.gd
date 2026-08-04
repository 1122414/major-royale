extends Control
## 资产侧地图验收层：不参与游戏逻辑，只在真实地图界面上叠加 81 点测试节点。

const MAP_TEXTURE := preload("res://assets/sprites/bg/meme_extraction_map.png")
const NODE_COLORS := [
	Color("#40e0d0"),
	Color("#eab542"),
	Color("#dc5b6f"),
	Color("#a474e6"),
	Color("#bac4cd"),
]
const MOVING_ENEMY_INDICES := {13: true, 54: true, 70: true}

var zoom_factor: float = 1.0
var selected_index := 40


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var board_rect := Rect2(Vector2.ZERO, size)
	var base_rect := board_rect.grow(-56.0)
	if base_rect.size.x <= 0.0 or base_rect.size.y <= 0.0:
		return
	# 底图来自正式运行时背景，节点与路线不写入源图。
	draw_texture_rect(MAP_TEXTURE, base_rect, false, Color(0.88, 0.94, 0.96, 0.92))
	draw_rect(base_rect, Color("#2fc8d8", 0.68), false, 2.0)
	var center := base_rect.get_center()
	var points := _points(base_rect)
	var radius := maxf(2.0, 6.0 * zoom_factor)
	for index in points.size():
		var point := _zoom_point(points[index], center)
		if not base_rect.grow(8.0).has_point(point):
			continue
		var color: Color = NODE_COLORS[index % NODE_COLORS.size()]
		draw_circle(point, radius + 3.0, Color(color, 0.12))
		draw_circle(point, radius, Color(color, 0.96))
		draw_arc(point, radius + 1.5, 0.0, TAU, 20, Color("#061522", 0.95), 1.5, true)
		if MOVING_ENEMY_INDICES.has(index):
			_draw_diamond(_zoom_point(points[index], center), maxf(4.0, radius + 2.0))
	var selected := _zoom_point(points[selected_index], center)
	if base_rect.grow(20.0).has_point(selected):
		draw_arc(selected, maxf(10.0, radius + 9.0), 0.0, TAU, 32, Color("#f8d15b"), 3.0, true)
	_draw_qa_label(base_rect)


func _points(rect: Rect2) -> Array[Vector2]:
	var output: Array[Vector2] = []
	for row in 9:
		for column in 9:
			output.append(Vector2(
				rect.position.x + rect.size.x * float(column) / 8.0,
				rect.position.y + rect.size.y * float(row) / 8.0
			))
	return output


func _zoom_point(point: Vector2, center: Vector2) -> Vector2:
	return center + (point - center) * zoom_factor


func _draw_diamond(center: Vector2, radius: float) -> void:
	var points := PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(radius, 0.0),
		center + Vector2(0.0, radius),
		center + Vector2(-radius, 0.0),
	])
	draw_colored_polygon(points, Color("#ec4c67", 0.94))
	for index in points.size():
		draw_line(points[index], points[(index + 1) % points.size()], Color("#210c1c", 0.98), 1.5, true)


func _draw_qa_label(rect: Rect2) -> void:
	var label := "STATIC QA  |  %d%%  |  81 POINTS" % roundi(zoom_factor * 100.0)
	var font := ThemeDB.fallback_font
	var font_size := 12
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var label_rect := Rect2(rect.position + Vector2(12.0, 12.0), text_size + Vector2(18.0, 10.0))
	draw_rect(label_rect, Color("#061522", 0.88), true)
	draw_rect(label_rect, Color("#78dce8", 0.65), false, 1.0)
	draw_string(
		font,
		label_rect.position + Vector2(9.0, label_rect.size.y - 7.0),
		label,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color("#e3f4f7")
	)
