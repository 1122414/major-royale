extends Node
## 校园事件面板人工验收入口。


func _ready() -> void:
	MetaProgression.save_enabled = false
	MetaProgression.reset_profile()
	var screenshot_path := ""
	var show_event := true
	var event_id := ""
	var deck_service := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--screenshot="):
			screenshot_path = argument.trim_prefix("--screenshot=")
		elif argument.begins_with("--event="):
			event_id = argument.trim_prefix("--event=")
		elif argument == "--no-event":
			show_event = false
		elif argument.begins_with("--deck-service="):
			deck_service = argument.trim_prefix("--deck-service=")
	GameState.start_run("computer")
	var campus = (load("res://src/ui/screens/campus_explore.tscn") as PackedScene).instantiate()
	add_child(campus)
	await get_tree().process_frame
	if not deck_service.is_empty():
		var location_id := "library" if deck_service == "upgrade" else "cafeteria"
		var hotspot: CampusHotspot = campus.get_node("World/Hotspots/%s" % (
			"Library" if location_id == "library" else "Cafeteria"
		))
		if location_id == "library":
			GameState.run_enemies_defeated = [
				{"id": "seat_grabber", "name": "抢座学霸", "type": "normal"},
				{"id": "paper_reviewer", "name": "论文审稿人", "type": "ai_native"},
			]
		else:
			GameState.run_enemies_defeated = [
				{"id": "client_phantom", "name": "甲方幻影", "type": "normal"},
			]
		campus._pending_battle_after_event = false
		campus._pending_hotspot = hotspot
		campus._open_hotspot_event(hotspot)
	elif show_event:
		var dorm: CampusHotspot = campus.get_node("World/Hotspots/Dorm")
		if not event_id.is_empty() and Config.events.has(event_id):
			campus._current_event = Config.events[event_id]
			campus._pending_hotspot = dorm
			campus.hud.show_event(dorm.display_name, campus._current_event)
		else:
			campus._on_hotspot_activated(dorm)
	if screenshot_path.is_empty():
		return
	for _frame in 3:
		await get_tree().process_frame
	var absolute_path := ProjectSettings.globalize_path(screenshot_path)
	var error := get_viewport().get_texture().get_image().save_jpg(absolute_path, 0.94)
	assert(error == OK, "视觉验收截图保存失败: %s" % absolute_path)
	print("VISUAL: 截图已保存到 %s" % absolute_path)
	campus.queue_free()
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()
