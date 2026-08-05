extends Node
## 回收成长档案人工验收入口，可生成稳定截图。

const ExtractionMetaProfileScript := preload("res://src/logic/extraction/meta_profile.gd")


func _ready() -> void:
	var screenshot_path := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--screenshot="):
			screenshot_path = argument.trim_prefix("--screenshot=")

	MetaProgression.save_enabled = false
	MetaProgression.reset_profile()
	var snapshot := MetaProgression.create_profile_snapshot()
	var profile := ExtractionMetaProfileScript.create_profile()
	profile["recovery_credits"] = 680
	profile["meme_samples"] = 12
	profile["account_xp"] = 245
	profile["settlements"] = {
		"visual-success": {
			"success": true, "method": "core", "credits_gain": 180,
			"samples_gain": 8, "account_xp_gain": 45, "settled_at": 2,
		},
		"visual-failed": {
			"success": false, "method": "", "credits_gain": 0,
			"samples_gain": 0, "account_xp_gain": 5, "settled_at": 1,
		},
	}
	snapshot["extraction_profile"] = profile
	assert(MetaProgression.restore_profile_snapshot(snapshot), "视觉验收成长档案必须可恢复")

	var screen := (load("res://src/ui/screens/meta_progression.tscn") as PackedScene).instantiate()
	add_child(screen)
	if screenshot_path.is_empty():
		return
	for _frame in 5:
		await get_tree().process_frame
	var absolute_path := ProjectSettings.globalize_path(screenshot_path)
	var error := get_viewport().get_texture().get_image().save_jpg(absolute_path, 0.94)
	assert(error == OK, "视觉验收截图保存失败: %s" % absolute_path)
	print("VISUAL: 截图已保存到 %s" % absolute_path)
	screen.queue_free()
	MetaProgression.reset_profile()
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()
