extends Node

const RunState := preload("res://src/logic/extraction/extraction_run_state.gd")
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CORE_V2: " + message)

func _ready() -> void:
	GameState.extraction_save_enabled = false
	GameState.run_save_enabled = false
	Achievements.save_enabled = false
	MetaProgression.save_enabled = false
	await get_tree().process_frame
	var legacy = RunState.create(9272701)
	check(RunState.from_dict(legacy.to_dict()).gameplay_version == 1, "旧存档保留版本1")
	legacy.gameplay_version = 2
	legacy.journey.deep_entered = true
	check(RunState.from_dict(legacy.to_dict()).journey.deep_entered, "深入状态持久化")
	await run_checks()
	print("CORE_V2_RESULT failures=%d" % failures)
	AudioManager.prepare_shutdown()
	get_tree().quit(1 if failures else 0)

func run_checks() -> void:
	pass
