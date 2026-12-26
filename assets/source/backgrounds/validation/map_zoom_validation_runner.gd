extends Node
## 真实地图界面上的资产 QA 运行器，不改动 src/**。

const ExtractionMapScene := preload("res://src/ui/screens/extraction_map.tscn")
const OverlayScript := preload("res://assets/source/backgrounds/validation/map_zoom_validation_overlay.gd")

var zoom_factor := 1.0
var output_path := ""


func _ready() -> void:
	Achievements.save_enabled = false
	MetaProgression.save_enabled = false
	GameState.run_save_enabled = false
	GameState.extraction_save_enabled = false
	_parse_args()
	GameState.start_extraction_run(9272701, 0, "record", "mx_contract_samples", "ASSET_ZOOM_QA")
	var screen := ExtractionMapScene.instantiate()
	add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var tutorial := screen.get_node_or_null("TutorialPanel") as Control
	if tutorial != null:
		tutorial.visible = false
	var board_view := screen.get_node_or_null("Margin/VBox/Content/BoardPanel/BoardView") as Control
	assert(board_view != null, "地图棋盘节点缺失")
	board_view.visible = false
	var template_label := screen.get_node_or_null("Margin/VBox/Content/SidePanel/SideScroll/SideMargin/SideVBox/Template") as Label
	if template_label != null:
		template_label.text = "81 个测试节点 · 三层污染疆域"
	var board_panel := screen.get_node("Margin/VBox/Content/BoardPanel") as Control
	var overlay := OverlayScript.new()
	overlay.zoom_factor = zoom_factor
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board_panel.add_child(overlay)
	await get_tree().process_frame
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	assert(image != null and not image.is_empty(), "无法取得地图 QA 截图")
	if output_path.is_empty():
		output_path = "user://asset-zoom-qa/map_%d.png" % roundi(zoom_factor * 100.0)
	var absolute_path := (
		ProjectSettings.globalize_path(output_path)
		if output_path.begins_with("user://") or output_path.begins_with("res://")
		else output_path
	)
	DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	assert(image.save_png(absolute_path) == OK, "无法保存地图 QA 截图")
	print("ASSET_MAP_ZOOM_QA_OK %d%% %dx%d %s" % [
		roundi(zoom_factor * 100.0),
		image.get_width(),
		image.get_height(),
		absolute_path,
	])
	AudioManager.prepare_shutdown()
	screen.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(0.2, true).timeout
	get_tree().quit(0)


func _parse_args() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--zoom="):
			zoom_factor = clampf(float(argument.trim_prefix("--zoom=")), 0.3, 1.2)
		elif argument.begins_with("--output="):
			output_path = argument.trim_prefix("--output=")
