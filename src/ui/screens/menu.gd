extends Control
## 模因远征主菜单：快速远征入口、真实局外资源与旧版世界档案。

@onready var start_button: Button = $MenuSidebar/Margin/VBox/StartButton
@onready var resume_button: Button = $MenuSidebar/Margin/VBox/ResumeButton
@onready var major_button: Button = $MenuSidebar/Margin/VBox/MajorButton
@onready var settings_button: Button = $MenuSidebar/Margin/VBox/SettingsButton
@onready var quit_button: Button = $MenuSidebar/Margin/VBox/QuitButton
@onready var bgm_button: Button = $MenuSidebar/Margin/VBox/BgmButton
@onready var achievements_button: Button = $MenuSidebar/Margin/VBox/AchievementsButton
@onready var progression_button: Button = $MenuSidebar/Margin/VBox/ProgressionButton
@onready var settings_shortcut: Button = $SettingsShortcut
@onready var footer_tip: Label = $MenuSidebar/Margin/VBox/FooterTip
@onready var meta_gold_label: Label = $MenuSidebar/Margin/VBox/MetaGoldLabel
@onready var world_title: Label = $MajorCallout/Margin/VBox/Title
@onready var world_status: Label = $MajorCallout/Margin/VBox/Stats
@onready var world_portal: Label = $MajorCallout/Margin/VBox/Survivors
@onready var world_portal_state: Label = $MajorCallout/Margin/VBox/Countdown
@onready var world_hint: Label = $MajorCallout/Margin/VBox/SelectHint


func _ready() -> void:
	PaperTheme.schedule(self)
	start_button.pressed.connect(_on_start_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	major_button.pressed.connect(_on_new_run_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	settings_shortcut.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	bgm_button.pressed.connect(_on_bgm_pressed)
	achievements_button.pressed.connect(_on_achievements_pressed)
	progression_button.pressed.connect(_on_progression_pressed)
	_refresh_run_buttons()
	_refresh_bgm_button()
	_refresh_meta_progress()
	MetaProgression.profile_changed.connect(_refresh_meta_progress)
	AudioManager.play_bgm_for_phase("menu")
	start_button.grab_focus()
	if "--release-smoke-test" in OS.get_cmdline_user_args():
		call_deferred("_run_release_smoke_test")


func _run_release_smoke_test() -> void:
	await get_tree().process_frame
	print("RELEASE_SMOKE_OK worlds=%d cards=%d enemies=%d events=%d" % [
		Config.worlds.size(),
		Config.cards.size(),
		Config.enemies.size(),
		Config.events.size(),
	])
	AudioManager.request_application_quit()


func _on_start_pressed() -> void:
	AudioManager.play_sfx("click")
	GameState.current_world_id = "meme_extraction"
	GameState.change_screen(GameState.Screen.EXTRACTION_PREP)


func _on_resume_pressed() -> void:
	AudioManager.play_sfx("click")
	if GameState.has_extraction_run_save() and GameState.resume_extraction_run():
		GameState.change_screen(GameState.Screen.EXTRACTION_MAP)
		return
	_refresh_run_buttons()


func _on_new_run_pressed() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.WORLD_SELECT)


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.SETTINGS)


func _on_quit_pressed() -> void:
	AudioManager.request_application_quit()


func _on_bgm_pressed() -> void:
	AudioManager.play_sfx("click")
	var name_str: String = AudioManager.cycle_menu_bgm()
	_refresh_bgm_button(name_str)


func _on_achievements_pressed() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.ACHIEVEMENTS)


func _on_progression_pressed() -> void:
	AudioManager.play_sfx("click")
	GameState.change_screen(GameState.Screen.META_PROGRESSION)


func _refresh_bgm_button(name_str: String = "") -> void:
	if name_str == "":
		name_str = AudioManager.get_current_bgm_name()
	bgm_button.text = "♪  音乐"
	bgm_button.tooltip_text = "当前 BGM：%s；点击切换。" % name_str


func _refresh_run_buttons() -> void:
	var has_extraction_save := GameState.has_extraction_run_save()
	var has_legacy_save := GameState.has_run_save()
	start_button.text = "▶  开始模因远征"
	resume_button.visible = has_extraction_save
	resume_button.text = "↻  继续远征"
	resume_button.tooltip_text = "恢复上次地图位置；若接战未结束，会继续该场战斗。"
	major_button.text = "◇  世界档案"
	major_button.tooltip_text = "模因远征为默认入口；校园与版本回环保留在旧版档案。"
	settings_button.text = "⚙  设置"
	achievements_button.text = "✦  成就"
	progression_button.text = "◆  成长"
	quit_button.text = "×  退出"
	footer_tip.text = (
		"Enter 远征　C 继续　M 世界　S 设置"
		if has_extraction_save
		else "Enter 远征　M 世界　S 设置"
	)
	footer_tip.tooltip_text = (
		"检测到旧版档案，可从世界档案进入。"
		if has_legacy_save
		else "校园与版本回环可从世界档案进入。"
	)


func _refresh_meta_gold() -> void:
	meta_gold_label.text = "◈ %d　◆ %d" % [
		MetaProgression.get_extraction_recovery_credits(),
		MetaProgression.get_extraction_meme_samples(),
	]
	meta_gold_label.tooltip_text = "回收信用 %d · 模因样本 %d" % [
		MetaProgression.get_extraction_recovery_credits(),
		MetaProgression.get_extraction_meme_samples(),
	]


func _refresh_meta_progress() -> void:
	_refresh_meta_gold()
	world_title.text = "模因远征"
	world_status.text = "模因远征 · Lv.%d  ◈%d  ◇%d" % [
		MetaProgression.get_extraction_account_level(),
		MetaProgression.get_extraction_recovery_credits(),
		MetaProgression.get_extraction_meme_samples(),
	]
	world_status.tooltip_text = "账号等级 · 回收信用 · 模因样本"
	world_portal.text = "◇ 旧版档案"
	world_portal.tooltip_text = "校园世界 / 版本回环"
	world_portal_state.text = "校园 / 回环 · 独立存档"
	world_hint.text = "进入漂移数据海，规划路线、回收模因，并在追猎升级前完成撤离。旧世界可从「旧版档案」进入。"


func _unhandled_key_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_ENTER, KEY_KP_ENTER, KEY_C, KEY_M, KEY_S]:
		return
	get_viewport().set_input_as_handled()
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_on_start_pressed()
		KEY_C:
			if resume_button.visible:
				_on_resume_pressed()
		KEY_M:
			_on_new_run_pressed()
		KEY_S:
			_on_settings_pressed()
