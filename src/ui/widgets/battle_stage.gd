class_name BattleStage
extends Control
## 战斗舞台表现层：角色贴图、站位与攻防动画，不读取或修改战斗数值。

const ATTACK_IMPACT_DELAY_SECONDS := 0.14
const FEEDBACK_ANCHOR_Y_RATIO := 0.55
const FEEDBACK_MIN_ANCHOR_Y := 120.0
const FEEDBACK_RISE_DISTANCE := 46.0
const FEEDBACK_STACK_SPACING := 40.0
const FEEDBACK_GRID_COLUMNS := 2
const FEEDBACK_INDIVIDUAL_LIMIT := 5
const FEEDBACK_SUMMARY_SLOT := 5
const FEEDBACK_COLUMN_X_RATIOS := [0.04, 0.68]
const FEEDBACK_SUMMARY_COLOR := Color("#f4d06f")

@onready var player_figure: TextureRect = $PlayerFigure
@onready var enemy_figure: TextureRect = $EnemyFigure
@onready var ai_pressure_zone: Polygon2D = $AIPressureZone
@onready var ai_pressure_core: Polygon2D = $AIPressureCore
@onready var lane_zones: Array[ColorRect] = [$LaneZones/Left, $LaneZones/Center, $LaneZones/Right]

var _pressure_tween: Tween
var _lane_tween: Tween
var _player_base_position := Vector2.ZERO
var _legacy_player_rect := Rect2()
var _legacy_enemy_rect := Rect2()


func _ready() -> void:
	_legacy_player_rect = Rect2(player_figure.position, player_figure.size)
	_legacy_enemy_rect = Rect2(enemy_figure.position, enemy_figure.size)
	_player_base_position = player_figure.position
	if not Settings.reduced_motion:
		_start_idle(player_figure, -0.012)
		_start_idle(enemy_figure, 0.012)


func setup_art(player_texture: Texture2D, enemy_texture: Texture2D) -> void:
	player_figure.texture = player_texture
	enemy_figure.texture = enemy_texture


func apply_extraction_layout(enabled: bool) -> void:
	$PlayerGround.visible = not enabled
	$EnemyGround.visible = not enabled
	if enabled:
		player_figure.position = Vector2(178.0, 34.0)
		player_figure.size = Vector2(284.0, 354.0)
		enemy_figure.position = Vector2(790.0, 76.0)
		enemy_figure.size = Vector2(334.0, 300.0)
		$PlayerGround.position = Vector2(190.0, 378.0)
		$PlayerGround.size = Vector2(260.0, 20.0)
		$EnemyGround.position = Vector2(814.0, 370.0)
		$EnemyGround.size = Vector2(286.0, 20.0)
	else:
		player_figure.position = _legacy_player_rect.position
		player_figure.size = _legacy_player_rect.size
		enemy_figure.position = _legacy_enemy_rect.position
		enemy_figure.size = _legacy_enemy_rect.size
	_player_base_position = player_figure.position


func set_ai_mode(enabled: bool) -> void:
	ai_pressure_zone.visible = enabled
	ai_pressure_core.visible = enabled
	if _pressure_tween and _pressure_tween.is_valid():
		_pressure_tween.kill()
	if not enabled:
		return
	ai_pressure_zone.scale = Vector2.ONE
	ai_pressure_core.scale = Vector2.ONE
	_pressure_tween = create_tween().set_loops()
	_pressure_tween.set_parallel(true)
	_pressure_tween.tween_property(ai_pressure_zone, "scale", Vector2(1.08, 1.18), 0.9).set_trans(Tween.TRANS_SINE)
	_pressure_tween.tween_property(ai_pressure_zone, "modulate:a", 0.45, 0.9)
	_pressure_tween.chain().set_parallel(true)
	_pressure_tween.tween_property(ai_pressure_zone, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	_pressure_tween.tween_property(ai_pressure_zone, "modulate:a", 1.0, 0.9)


func show_defense_lanes(danger_lane: int, player_lane: int) -> void:
	$LaneZones.visible = true
	for i in lane_zones.size():
		var zone := lane_zones[i]
		if i == danger_lane and i == player_lane:
			zone.color = Color(1.0, 0.45, 0.12, 0.62)
		elif i == danger_lane:
			zone.color = Color(0.92, 0.12, 0.15, 0.48)
		elif i == player_lane:
			zone.color = Color(0.0, 0.82, 0.88, 0.52)
		else:
			zone.color = Color(0.02, 0.15, 0.18, 0.34)
	_move_player_to_lane(player_lane)


func hide_defense_lanes(outcome: String = "") -> void:
	$LaneZones.visible = false
	if _lane_tween and _lane_tween.is_valid():
		_lane_tween.kill()
	if Settings.reduced_motion:
		player_figure.position = _player_base_position
	else:
		_lane_tween = create_tween()
		_lane_tween.tween_property(player_figure, "position", _player_base_position, 0.12).set_trans(Tween.TRANS_SINE)
	if outcome == "perfect":
		pulse_figure(false, Color(1.35, 1.18, 0.5))
	elif outcome == "dodge":
		pulse_figure(false, Color(0.55, 1.25, 1.35))


func _move_player_to_lane(player_lane: int) -> void:
	if _lane_tween and _lane_tween.is_valid():
		_lane_tween.kill()
	var target := _player_base_position + Vector2(float(clampi(player_lane, 0, 2) - 1) * 72.0, 0)
	if Settings.reduced_motion:
		player_figure.position = target
		return
	_lane_tween = create_tween()
	_lane_tween.tween_property(player_figure, "position", target, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_attack(from_player: bool, impact_callback: Callable = Callable()) -> void:
	var attacker: Control = player_figure if from_player else enemy_figure
	var defender: Control = enemy_figure if from_player else player_figure
	if not is_instance_valid(attacker) or not is_instance_valid(defender):
		return
	if Settings.reduced_motion:
		pulse_figure(not from_player, Color(1.35, 0.65, 0.65))
		if impact_callback.is_valid():
			impact_callback.call()
		return
	attacker.pivot_offset = attacker.size * 0.5
	defender.pivot_offset = defender.size * 0.5
	var base := attacker.position
	var defender_base := defender.position
	var direction := (defender.position - attacker.position).normalized()
	if direction.length_squared() < 0.5:
		direction = Vector2.RIGHT if from_player else Vector2.LEFT

	var attack_tween := create_tween()
	attack_tween.tween_property(attacker, "position", base + direction * 54.0, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	attack_tween.tween_property(attacker, "scale", Vector2(1.08, 0.92), 0.05)
	attack_tween.tween_callback(_spawn_slash.bind(attacker, defender, from_player))
	if impact_callback.is_valid():
		attack_tween.tween_callback(impact_callback)
	attack_tween.tween_property(attacker, "scale", Vector2.ONE, 0.08)
	attack_tween.tween_property(attacker, "position", base, 0.14).set_trans(Tween.TRANS_SINE)

	var hit_tween := create_tween()
	hit_tween.tween_interval(ATTACK_IMPACT_DELAY_SECONDS)
	hit_tween.tween_property(defender, "modulate", Color(1.5, 0.45, 0.45), 0.05)
	hit_tween.tween_property(defender, "position", defender_base + Vector2(10 if from_player else -10, -4), 0.05)
	hit_tween.tween_property(defender, "position", defender_base + Vector2(-6 if from_player else 6, 2), 0.05)
	hit_tween.tween_property(defender, "position", defender_base, 0.08)
	hit_tween.tween_property(defender, "modulate", Color.WHITE, 0.12)


func _next_feedback_slot(on_enemy: bool) -> int:
	var occupied_slots := {}
	for child in get_children():
		if (
			child is Label
			and child.has_meta("battle_feedback_enemy")
			and bool(child.get_meta("battle_feedback_enemy")) == on_enemy
		):
			occupied_slots[int(child.get_meta("battle_feedback_slot", 0))] = true
	var slot := 0
	while occupied_slots.has(slot):
		slot += 1
	return slot


func _active_feedback_labels(on_enemy: bool) -> Array[Label]:
	var labels: Array[Label] = []
	for child in get_children():
		if (
			child is Label
			and child.has_meta("battle_feedback_enemy")
			and bool(child.get_meta("battle_feedback_enemy")) == on_enemy
		):
			labels.append(child as Label)
	return labels


func _feedback_summary_label(on_enemy: bool) -> Label:
	for label in _active_feedback_labels(on_enemy):
		if bool(label.get_meta("battle_feedback_summary", false)):
			return label
	return null


func _feedback_global_origin(target: Control, slot: int) -> Vector2:
	var column := slot % FEEDBACK_GRID_COLUMNS
	var row := slot / FEEDBACK_GRID_COLUMNS
	var feedback_anchor_y := maxf(
		FEEDBACK_MIN_ANCHOR_Y,
		target.size.y * FEEDBACK_ANCHOR_Y_RATIO
	)
	return target.global_position + Vector2(
		target.size.x * float(FEEDBACK_COLUMN_X_RATIOS[column]),
		feedback_anchor_y + float(row) * FEEDBACK_STACK_SPACING
	)


func _restart_feedback_motion(label: Label) -> void:
	var previous_tween: Tween = null
	if label.has_meta("battle_feedback_tween"):
		previous_tween = label.get_meta("battle_feedback_tween") as Tween
	if previous_tween != null and previous_tween.is_valid():
		previous_tween.kill()
	var origin: Vector2 = label.get_meta("battle_feedback_origin", label.position)
	label.position = origin
	label.modulate.a = 1.0
	var end_position := origin + Vector2(0, -FEEDBACK_RISE_DISTANCE)
	var tween := create_tween().set_parallel(true)
	label.set_meta("battle_feedback_tween", tween)
	tween.tween_property(label, "position", end_position, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.75).set_delay(0.45)
	tween.chain().tween_callback(label.queue_free)


func _create_feedback_label(
	text: String,
	on_enemy: bool,
	color: Color,
	slot: int,
	target: Control
) -> Label:
	var label := Label.new()
	label.text = text
	label.set_meta("battle_feedback_enemy", on_enemy)
	label.set_meta("battle_feedback_slot", slot)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 30
	add_child(label)
	label.global_position = _feedback_global_origin(target, slot)
	label.set_meta("battle_feedback_origin", label.position)
	_restart_feedback_motion(label)
	return label


func show_feedback(text: String, on_enemy: bool, color: Color) -> void:
	var target: Control = enemy_figure if on_enemy else player_figure
	if not is_instance_valid(target):
		return
	var summary := _feedback_summary_label(on_enemy)
	var individual_count := 0
	for label in _active_feedback_labels(on_enemy):
		if not bool(label.get_meta("battle_feedback_summary", false)):
			individual_count += 1
	if summary != null or individual_count >= FEEDBACK_INDIVIDUAL_LIMIT:
		if summary == null:
			summary = _create_feedback_label(
				"更多结算 ×1",
				on_enemy,
				FEEDBACK_SUMMARY_COLOR,
				FEEDBACK_SUMMARY_SLOT,
				target
			)
			summary.set_meta("battle_feedback_summary", true)
			summary.set_meta("battle_feedback_summary_count", 1)
		else:
			var summary_count := int(summary.get_meta("battle_feedback_summary_count", 1)) + 1
			summary.set_meta("battle_feedback_summary_count", summary_count)
			summary.text = "更多结算 ×%d" % summary_count
			_restart_feedback_motion(summary)
		return
	_create_feedback_label(text, on_enemy, color, _next_feedback_slot(on_enemy), target)


func pulse_figure(on_enemy: bool, color: Color) -> void:
	var target: Control = enemy_figure if on_enemy else player_figure
	if not is_instance_valid(target):
		return
	var tween := create_tween()
	tween.tween_property(target, "modulate", color, 0.07)
	tween.tween_property(target, "modulate", Color.WHITE, 0.2)


func play_outcome(player_won: bool) -> void:
	var winner: Control = player_figure if player_won else enemy_figure
	var loser: Control = enemy_figure if player_won else player_figure
	if Settings.reduced_motion:
		winner.modulate = Color(1.25, 1.2, 0.72)
		loser.modulate = Color(0.35, 0.35, 0.42, 0.25)
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(winner, "scale", Vector2(1.1, 1.1), 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(winner, "modulate", Color(1.25, 1.2, 0.72), 0.38)
	tween.tween_property(loser, "position:y", loser.position.y + 24.0, 0.38).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(loser, "modulate", Color(0.35, 0.35, 0.42, 0.25), 0.38)
	await tween.finished


func _start_idle(target: Control, angle: float) -> void:
	target.pivot_offset = target.size * 0.5
	var tween := create_tween().set_loops()
	tween.tween_property(target, "rotation", angle, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(target, "rotation", -angle, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _spawn_slash(attacker: Control, defender: Control, from_player: bool) -> void:
	var slash := ColorRect.new()
	slash.color = Color(1.0, 0.92, 0.55, 0.9) if from_player else Color(1.0, 0.4, 0.4, 0.9)
	slash.size = Vector2(68, 9)
	slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slash.z_index = 20
	add_child(slash)
	slash.global_position = (attacker.global_position + defender.global_position) * 0.5 + Vector2(54, 88)
	slash.rotation = 0.6 if from_player else -0.6
	var tween := create_tween()
	tween.tween_property(slash, "modulate:a", 0.0, 0.18)
	tween.tween_callback(slash.queue_free)
