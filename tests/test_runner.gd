extends Node
## Godot 自动化测试运行器。

const MajorResource := preload("res://src/resources/major_resource.gd")
const CardResource := preload("res://src/resources/card_resource.gd")
const BattleHandLayout := preload("res://src/ui/widgets/battle_hand_layout.gd")
const RelicCatalog := preload("res://src/logic/relic.gd")
const PotionCatalog := preload("res://src/logic/potion.gd")
const CampusRouteScript := preload("res://src/logic/campus_route.gd")
const CampusExploreScript := preload("res://src/ui/screens/campus_explore.gd")
const VersionLoopWorldState := preload("res://src/logic/rules/version_loop_world_state.gd")
const ExtractionRunStateScript := preload("res://src/logic/extraction/extraction_run_state.gd")
const ExtractionSaveStoreScript := preload("res://src/logic/extraction/extraction_save_store.gd")
const ExtractionBoardStateScript := preload("res://src/logic/extraction/board_state.gd")
const ExtractionBoardGeneratorScript := preload("res://src/logic/extraction/board_generator.gd")
const ExtractionMovementResolverScript := preload("res://src/logic/extraction/movement_resolver.gd")
const ExtractionWorldTurnResolverScript := preload("res://src/logic/extraction/world_turn_resolver.gd")
const ExtractionDeploymentDirectorScript := preload("res://src/logic/extraction/deployment_director.gd")
const ExtractionMapAIControllerScript := preload("res://src/logic/extraction/map_ai_controller.gd")
const EncounterContextScript := preload("res://src/logic/extraction/encounter_context.gd")
const ExtractionBattleResultScript := preload("res://src/logic/extraction/battle_result.gd")
const ExtractionEncounterBridgeScript := preload("res://src/logic/extraction/encounter_bridge.gd")
const MimoProtocolStateScript := preload("res://src/logic/extraction/mimo_protocol_state.gd")
const ExtractionProtocolMapRulesScript := preload("res://src/logic/extraction/protocol_map_rules.gd")
const ExtractionPressureSystemScript := preload("res://src/logic/extraction/pressure_system.gd")
const ExtractionRunUpgradeSystemScript := preload("res://src/logic/extraction/run_upgrade_system.gd")
const ExtractionCargoSystemScript := preload("res://src/logic/extraction/cargo_system.gd")
const ExtractionContractSystemScript := preload("res://src/logic/extraction/contract_system.gd")
const ExtractionSystemScript := preload("res://src/logic/extraction/extraction_system.gd")
const ExtractionNodeEconomyScript := preload("res://src/logic/extraction/node_economy.gd")
const ExtractionMetaProfileScript := preload("res://src/logic/extraction/meta_profile.gd")
const ExtractionSupportSystemScript := preload("res://src/logic/extraction/support_system.gd")
const ExtractionTutorialSystemScript := preload("res://src/logic/extraction/tutorial_system.gd")
const ExtractionBehaviorLogScript := preload("res://src/logic/extraction/behavior_log.gd")
const CardUpgradeScript := preload("res://src/logic/card_upgrade.gd")

func _ready() -> void:
	Achievements.save_enabled = false
	MetaProgression.save_enabled = false
	MetaProgression.reset_profile()
	print("TEST: 开始 Godot 数据加载测试")

	assert(not Config.majors.is_empty(), "专业数据未加载")
	assert(Config.characters == Config.majors, "角色兼容别名应与专业数据保持一致")
	assert(Config.majors.size() == 10, "角色档案应包含旧版九名角色与模因远征弥默")
	for major_id in ["computer", "law", "medicine", "finance", "arts"]:
		assert(Config.majors.has(major_id), "缺少专业: %s" % major_id)

	var computer: MajorResource = Config.majors["computer"]
	assert(computer != null, "计算机专业未加载")
	assert(computer.name == "计算机", "计算机专业名称错误")
	assert(computer.stats.has("学识"), "计算机专业缺少学识属性")

	assert(not Config.cards.is_empty(), "卡牌数据未加载")
	assert(Config.cards.size() == 387, "旧版342张卡与模因远征45张契约卡应同时加载")
	assert(Config.cards.has("strike"), "缺少通用攻击牌")
	assert(Config.cards.has("bug_generate"), "缺少计算机专属卡")
	_test_card_archetype_coverage()

	assert(not Config.enemies.is_empty(), "敌人数据未加载")
	assert(Config.enemies.has("gpa_anxiety"), "缺少普通敌人")

	assert(not Config.events.is_empty(), "事件数据未加载")
	assert(
		AudioManager._sfx_placeholders.has("world_response")
		and AudioManager._sfx_placeholders.has("extraction_tick"),
		"地图世界响应与撤离计时阶段必须具有独立音效，不能只靠视觉轨迹"
	)
	_test_art_catalog_contract()
	_test_world_package_contract()
	_test_extraction_catalog_contract()
	_test_extraction_run_state_contract()
	_test_extraction_save_store_contract()
	_test_extraction_resume_migration()
	_test_extraction_board_generation()
	_test_extraction_movement_semantics()
	_test_extraction_enemy_contract()
	_test_extraction_map_ai_and_deployment()
	_test_extraction_encounter_roundtrip()
	_test_extraction_protocol_pressure_and_growth()
	_test_extraction_node_economy_and_escape()
	_test_extraction_meta_growth_and_support()
	_test_extraction_delivery_content()
	await _test_main_menu_entry()
	await _test_extraction_map_scene()
	_test_campus_route_coverage()

	print("TEST: 所有 Godot 数据加载测试通过")

	print("TEST: 开始校园探索竖切测试")
	await _test_campus_world()
	await _test_route_deck_services()
	await _test_reward_growth_loop()
	print("TEST: 校园探索竖切测试通过")
	print("TEST: 开始完整交付界面回归")
	await _test_delivery_screen_flow()
	await _test_version_loop_scene_flow()
	await _test_settings_overlay_preserves_run_scene()
	print("TEST: 完整交付界面回归通过")

	print("TEST: 开始战斗逻辑测试")
	_test_battle_core()
	_test_battle_presentation()
	await _test_battle_feedback_timing()
	_test_professional_asset_coverage()
	_test_card_effect_and_cost_feedback()
	_test_specialization_rules()
	_test_world_rule_set_hooks()
	_test_version_loop_act_one_content()
	await _test_version_loop_act_three_content()
	await _test_version_loop_endings_and_mimo()
	_test_event_chains_and_relic_synergies()
	_test_elite_affix_variety()
	_test_ai_decision_whitelist()
	_test_rule_integrity_regressions()
	_test_defense_window_core()
	_test_potion_system()
	_test_deck_shaping_system()
	_test_reward_determinism_and_uniqueness()
	_test_seeded_run_reproducibility()
	_test_difficulty_ladder_rules()
	_test_meta_currency_profile()
	_test_persistent_talent_loadout()
	_test_persistent_equipment_loadout()
	_test_persistent_upgrade_tracks()
	await _test_ai_native_presentation()
	await _test_defense_window_presentation()
	await _test_relic_presentation()
	await _test_potion_presentation()
	print("TEST: 所有战斗逻辑测试通过")

	print("TEST: 开始局内状态回归测试")
	_test_all_preset_majors_startable()
	_test_run_state_persistence()
	_test_run_save_roundtrip()
	await _test_run_config_ui()
	_test_ai_first_turn_request()
	await _test_accessibility_and_controller_inputs()
	await _test_event_defeat_does_not_revive()
	print("TEST: 局内状态回归测试通过")

	print("TEST: 开始自定义专业测试")
	_test_custom_major()
	print("TEST: 自定义专业测试通过")

	Config.majors.erase("custom_test")
	GameState.player_stats.erase("battle_player")
	MetaProgression.reset_profile()
	AudioManager.prepare_shutdown()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)


func _test_art_catalog_contract() -> void:
	assert(ArtCatalog.schema_version() >= 1, "美术目录必须成功加载")
	assert(ArtCatalog.last_error().is_empty(), "美术目录不应带加载错误")
	for card in Config.cards.values():
		if str(card.world_id) != "meme_extraction":
			continue
		assert(
			not ArtCatalog.declared_path(
				PackedStringArray(["card_art", str(card.id)])
			).is_empty(),
			"远征卡牌必须预留美术路径: %s" % card.id
		)
	for item_id in Config.items:
		assert(
			not ArtCatalog.declared_path(
				PackedStringArray(["items", str(item_id)])
			).is_empty(),
			"远征物资必须预留美术路径: %s" % item_id
		)
	for equipment_id in Config.equipment:
		assert(
			not ArtCatalog.declared_path(
				PackedStringArray(["equipment", str(equipment_id)])
			).is_empty(),
			"远征装备必须预留美术路径: %s" % equipment_id
		)
	for pet_id in Config.pets:
		assert(
			not ArtCatalog.declared_path(
				PackedStringArray(["pets", str(pet_id), "main"])
			).is_empty(),
			"元精必须预留主图路径: %s" % pet_id
		)
	for contract_id in Config.contracts:
		assert(
			not ArtCatalog.declared_path(
				PackedStringArray(["contracts", str(contract_id)])
			).is_empty(),
			"契约必须预留徽章路径: %s" % contract_id
		)
	for event in Config.events.values():
		if str(event.area) != "meme_extraction":
			continue
		assert(
			not ArtCatalog.declared_path(
				PackedStringArray(["events", str(event.id)])
			).is_empty(),
			"远征事件必须预留档案图路径: %s" % event.id
		)
	var card_art := ArtCatalog.card_texture("mx_emergency_ration", "heal", "mimo_extraction")
	assert(card_art != null, "已接入的远征卡牌必须可通过美术目录加载")
	assert(
		card_art.resource_path == "res://assets/sprites/paper/mx_emergency_ration.tres",
		"美术目录必须优先返回 ID 对应卡图"
	)
	for item_id in Config.items:
		assert(
			ArtCatalog.item_texture(str(item_id)) != null,
			"远征物资图片必须可加载: %s" % item_id
		)
	for equipment_id in Config.equipment:
		assert(
			ArtCatalog.equipment_texture(str(equipment_id)) != null,
			"远征装备图片必须可加载: %s" % equipment_id
		)
	for pet_id in Config.pets:
		assert(
			ArtCatalog.pet_texture(str(pet_id), "main") != null,
			"元精主图必须可加载: %s" % pet_id
		)
		assert(
			ArtCatalog.pet_texture(str(pet_id), "map") != null,
			"元精地图图必须可加载: %s" % pet_id
		)
	for contract_id in Config.contracts:
		assert(
			ArtCatalog.contract_texture(str(contract_id)) != null,
			"契约徽章必须可加载: %s" % contract_id
		)
	for protocol_id in ["pity", "record", "trending"]:
		assert(
			ArtCatalog.mimo_protocol_texture(protocol_id) != null,
			"行前整备协议徽记必须可加载: %s" % protocol_id
		)
	for event in Config.events.values():
		if str(event.area) == "meme_extraction":
			assert(
				ArtCatalog.event_texture(str(event.id)) != null,
				"远征事件档案图必须可加载: %s" % event.id
			)
	assert(
		ArtCatalog.enemy_phase_texture("mx_nest_master", "summon") != null,
		"巢主召唤阶段层必须可加载"
	)
	for phase_id in ["repair", "inflation", "rollback"]:
		assert(
			ArtCatalog.enemy_phase_texture("mx_zero_maintainer", phase_id) != null,
			"零号维护者阶段层必须可加载: %s" % phase_id
		)
	assert(
		ArtCatalog.enemy_phase_texture("mx_red_executor", "missing") == null,
		"未交付的阶段层必须安全返回空纹理"
	)
	var ui_theme := load("res://src/ui/theme.tres") as Theme
	assert(ui_theme != null, "全局 UI 主题必须可加载")
	for scrollbar_type in [&"HScrollBar", &"VScrollBar"]:
		for style_name in [&"scroll", &"scroll_focus", &"grabber", &"grabber_highlight", &"grabber_pressed"]:
			assert(
				ui_theme.has_stylebox(style_name, scrollbar_type),
				"%s 必须覆盖 %s，不能泄露引擎默认灰色控件" % [scrollbar_type, style_name]
			)
	var prep_scene := load("res://src/ui/screens/extraction_prep.tscn") as PackedScene
	var prep_view := prep_scene.instantiate()
	assert(
		prep_view.get_node_or_null("Center/Margin/VBox/ProtocolStep") != null
		and prep_view.get_node_or_null("Center/Margin/VBox/ConfigStep") != null,
		"行前整备必须把玩法选择与难度合同分成清晰两步"
	)
	assert(
		prep_view.get_node_or_null("Center/Margin/VBox/ContractConfig/ContractArt") != null,
		"行前整备必须保留合同徽章图片槽"
	)
	var prep_armory_button := prep_view.get_node_or_null(
		"Center/Margin/VBox/Actions/ArmoryButton"
	) as Button
	assert(
		prep_armory_button != null
		and "可选" in prep_armory_button.text
		and "直接开始" in prep_armory_button.tooltip_text,
		"行前整备必须明确仓库不是开始远征的前置步骤"
	)
	prep_view.free()
	var map_scene := load("res://src/ui/screens/extraction_map.tscn") as PackedScene
	var map_view := map_scene.instantiate()
	assert(
		map_view.get_node_or_null("InteractionPanel/Margin/VBox/EventArt") != null,
		"地图交互必须保留事件档案图片槽"
	)
	map_view.free()
	var fallback_art := ArtCatalog.texture_from_path(
		"res://assets/sprites/cards/not_yet_connected.png",
		PackedStringArray(["res://assets/sprites/cards/skill.png"])
	)
	assert(fallback_art != null, "尚未接入的图片必须安全回退")
	assert(
		fallback_art.resource_path == "res://assets/sprites/cards/skill.png",
		"缺图回退必须返回明确的类型占位图"
	)
	print("TEST: 美术目录与待接入图片契约通过")


func _test_world_package_contract() -> void:
	assert(Config.worlds.size() == 3 and Config.worlds.has("campus"), "校园、版本回环和模因远征世界包应被加载")
	var campus: Resource = Config.get_world("campus")
	assert(campus != null and campus.name == "校园世界", "校园世界定义缺失")
	assert(campus.character_ids == ["computer", "law", "medicine", "finance", "arts"], "校园角色顺序错误")
	assert(campus.shared_card_ids.size() == 8 and "strike" in campus.shared_card_ids, "校园共享卡池定义错误")
	assert(campus.fragment_id == "selection_permission", "校园规则碎片定义错误")
	assert(campus.create_initial_run_state().is_empty(), "校园首版不应注入额外世界状态")
	assert(Config.get_character_world_id("computer") == "campus", "角色应能反查所属世界")
	var version_loop: Resource = Config.get_world("version_loop")
	assert(version_loop != null and version_loop.name == "版本回环", "版本回环世界定义缺失")
	assert(version_loop.is_playable(), "版本回环的角色与地图入口应可启动")
	assert(version_loop.character_ids == ["qixu", "feilan", "xunji", "mimo"], "版本回环应声明四名角色，界面再按发现状态过滤")
	var version_state: Dictionary = version_loop.sanitize_run_state({
		"patch_notice_id": "invalid_notice",
		"maintenance_clock": 99,
		"compensation_tickets": -1,
	})
	assert(version_state.get("patch_notice_id") == "lightweight_update", "版本公告应拒绝未知状态")
	assert(version_state.get("maintenance_clock") == 4, "维护时钟应按世界状态上限截断")
	assert(version_state.get("compensation_tickets") == 0, "补偿券不得为负数")
	assert(version_loop.get_rule_catalog_entries("patch_notices").size() == 3, "版本回环首轮应配置三条公告")
	assert(Config.get_character_world_id("qixu") == "version_loop" and Config.get_character_world_id("mimo") == "version_loop", "祈序、绯澜、循迹与弥默应归属版本回环世界")
	var extraction: Resource = Config.get_world("meme_extraction")
	assert(extraction != null and extraction.name == "模因远征", "模因远征世界包应被加载")
	assert(extraction.availability == "available" and extraction.is_playable(), "阶段7外测入口必须进入发布构建")
	assert(extraction.character_ids == ["mimo_extraction"], "模因远征必须引用独立的新弥默角色定义")
	var extraction_scene := load("res://src/ui/screens/extraction_map.tscn") as PackedScene
	assert(extraction_scene != null, "模因远征开发场景应可加载")


func _test_extraction_catalog_contract() -> void:
	assert(Config.map_templates.size() == 3, "模因远征应锁定三种地图模板")
	assert(Config.movement_patterns.size() == 6, "移动目录应包含四种核心步法与两种扩展步法")
	assert(Config.items.size() == 6, "垂直切片应锁定六种地图道具")
	assert(Config.equipment.size() == 12, "垂直切片应锁定十二件装备")
	assert(Config.pets.size() == 3, "垂直切片应锁定三只元精")
	assert(Config.loot_tables.size() == 3, "模因远征应具备物资、宝藏与Boss掉落表")
	assert(Config.contracts.size() == 6, "垂直切片应锁定六份合同")
	var movement := Config.get_catalog_entry("movement", "mx_line_dash")
	assert(movement.get("path_mode") == "trace" and int(movement.get("max_distance", 0)) == 3, "直线推进契约错误")
	movement["max_distance"] = 99
	assert(int(Config.movement_patterns["mx_line_dash"].max_distance) == 3, "目录查询不得泄漏可变原型")

	var extraction_cards := []
	for card in Config.cards.values():
		if str(card.world_id) == "meme_extraction":
			extraction_cards.append(card)
	assert(extraction_cards.size() == 45, "模因远征卡池必须严格为45张")
	for card in extraction_cards:
		assert(not card.upgrade_data.is_empty(), "新卡必须具备显式升级：%s" % card.id)
		assert(card.get_rarity_tier() in ["common", "advanced", "epic", "legendary"], "新卡稀有度非法：%s" % card.id)
	var upgraded: Variant = CardUpgradeScript.create_upgraded(Config.cards["mx_barrage"])
	assert(upgraded.description == "造成9点伤害。", "新卡升级必须读取显式配置")
	assert(int(upgraded.effects[0].value) == 9, "显式升级效果未生效")
	var legacy_upgraded: Variant = CardUpgradeScript.create_upgraded(Config.cards["strike"])
	assert(legacy_upgraded != null and legacy_upgraded.name.ends_with("+"), "旧卡必须继续走兼容升级")


func _test_extraction_run_state_contract() -> void:
	var first: Variant = ExtractionRunStateScript.create(20260728, 1, "record", "mx_contract_samples", "test-a")
	var second: Variant = ExtractionRunStateScript.create(20260728, 1, "record", "mx_contract_samples", "test-b")
	assert(first.validate() and second.validate(), "新建搜打撤状态必须有效")
	assert(first.seed == second.seed and first.to_dict().get("player") == second.to_dict().get("player"), "同种子初始状态必须一致")
	var rng_a: RandomNumberGenerator = first.make_rng("map_layout", 0)
	var rng_b: RandomNumberGenerator = second.make_rng("map_layout", 0)
	for _i in 8:
		assert(rng_a.randi() == rng_b.randi(), "同名随机流必须可复现")
	var snapshot: Dictionary = first.to_dict()
	var restored: Variant = ExtractionRunStateScript.from_dict(snapshot)
	assert(restored != null and restored.to_dict() == snapshot, "嵌套状态必须无损往返")
	snapshot["schema_version"] = 999
	assert(ExtractionRunStateScript.from_dict(snapshot) == null, "未知存档版本必须拒绝加载")


func _test_extraction_save_store_contract() -> void:
	var store := ExtractionSaveStoreScript.new(
		"user://test_meme_extraction_run.json",
		"user://test_meme_extraction_run.backup.json",
		"user://test_meme_extraction_run.tmp.json"
	)
	store.clear()
	assert(store.save_path != GameState.RUN_SAVE_PATH, "搜打撤存档不得复用legacy路径")
	var state: Variant = ExtractionRunStateScript.create(778899, 0, "pity", "", "save-contract")
	state.world_tick = 1
	assert(store.save_state(state), "搜打撤状态首次保存失败")
	state.world_tick = 2
	assert(store.save_state(state), "搜打撤状态覆盖保存失败")
	var primary := FileAccess.open(store.save_path, FileAccess.WRITE)
	assert(primary != null, "测试主存档应可写")
	primary.store_string("{broken")
	primary.close()
	var recovered: Variant = store.load_state()
	assert(recovered != null and recovered.world_tick == 1, "主档损坏时必须从备份恢复")
	store.clear()
	assert(not store.has_valid_save(), "清理后不得残留测试存档")


func _test_extraction_resume_migration() -> void:
	var previous_store: Variant = GameState._extraction_save_store
	var previous_state: Variant = GameState.extraction_run_state
	var previous_save_enabled := GameState.extraction_save_enabled
	var store := ExtractionSaveStoreScript.new(
		"user://test_meme_extraction_legacy_resume.json",
		"user://test_meme_extraction_legacy_resume.backup.json",
		"user://test_meme_extraction_legacy_resume.tmp.json"
	)
	store.clear()
	var legacy: Variant = ExtractionRunStateScript.create(778800, 0, "pity", "", "legacy-resume")
	ExtractionBoardGeneratorScript.generate_into_state(legacy, Config.map_templates, "mx_double_ring")
	var legacy_cells: Array[Dictionary] = []
	for index in range(28):
		legacy_cells.append((legacy.board.cells[index] as Dictionary).duplicate(true))
	var legacy_coord: Array = legacy_cells[0].coord.duplicate()
	legacy.board.cells = legacy_cells
	legacy.player["coord"] = legacy_coord.duplicate()
	legacy.player["last_safe_coord"] = legacy_coord.duplicate()
	legacy.board.entities.clear()
	legacy.extraction["sites"] = []
	assert(legacy.validate(), "迁移测试的旧版存档必须先通过基础状态校验")
	assert(store.save_state(legacy), "迁移测试旧版存档写入失败")
	GameState._extraction_save_store = store
	GameState.extraction_save_enabled = true
	GameState.extraction_run_state = null
	assert(GameState.resume_extraction_run(), "主菜单恢复路径必须接受旧版搜打撤存档")
	assert(
		GameState.extraction_run_state.board.cells.size() == 81
		and GameState.extraction_run_state.board.get_active_coords().size() == 81,
		"主菜单恢复后必须得到81点真实地图"
	)
	assert(GameState.extraction_run_state.validate(), "迁移后的恢复状态必须通过完整校验")
	GameState._extraction_save_store = previous_store
	GameState.extraction_run_state = previous_state
	GameState.extraction_save_enabled = previous_save_enabled
	store.clear()


func _test_extraction_board_generation() -> void:
	var template_counts := {}
	var started_at := Time.get_ticks_msec()
	for seed in range(1, 1001):
		var state: Variant = ExtractionRunStateScript.create(seed, 0, "pity", "", "board-%d" % seed)
		var generated: Dictionary = ExtractionBoardGeneratorScript.generate_into_state(
			state,
			Config.map_templates
		)
		assert(bool(generated.get("valid", false)), "种子%d生成了非法棋盘：%s" % [seed, generated.get("reason", "")])
		assert(state.board.width == 11 and state.board.height == 11, "模因远征底层棋盘必须为11×11")
		assert(state.board.cells.size() == 81, "每张正式地图必须稳定生成81个活跃节点")
		assert(state.board.get_active_coords().size() == 81, "81点拓扑必须全部接入真实移动")
		assert(int(generated.get("core_entrances", 0)) >= 2, "种子%d的核心入口不足两条" % seed)
		assert(state.board.get_coords_by_node_type("start").size() == 1, "每张地图必须只有一个起点")
		assert(state.board.get_coords_by_node_type("exit_candidate").size() >= 2, "每张地图至少要有两个撤离候选")
		var start_coord: Array = state.board.get_coords_by_node_type("start")[0]
		assert(
			"macro_route" in state.board.get_cell(start_coord).get("terrain_tags", []),
			"种子%d的起点必须落在宏观航路" % seed
		)
		for site in state.extraction.get("sites", []):
			assert(
				"macro_route" in state.board.get_cell(site.get("coord", [])).get("terrain_tags", []),
				"种子%d的撤离点必须落在宏观航路" % seed
			)
		var opening_types := {}
		for opening_coord in state.board.get_neighbor_coords(start_coord, true):
			var opening_cell: Dictionary = state.board.get_cell(opening_coord)
			if bool(opening_cell.get("revealed", false)):
				opening_types[str(opening_cell.get("node_type", "empty"))] = true
		assert(
			opening_types.has("loot") and opening_types.has("event"),
			"种子%d的首步必须同时提供已知物资与事件路线" % seed
		)
		for required_node_type in ["merchant", "safe_house", "upgrade", "loot", "treasure", "event", "teleport", "elite", "boss"]:
			assert(
				not state.board.get_coords_by_node_type(required_node_type).is_empty(),
				"种子%d缺少必需节点：%s" % [seed, required_node_type]
			)
		var routed_content := 0
		for cell in state.board.cells:
			if (
				str(cell.get("node_type", "")) in [
					"merchant", "safe_house", "upgrade", "event", "teleport",
					"treasure", "loot", "elite", "battle",
				]
				and "macro_route" in cell.get("terrain_tags", [])
			):
				routed_content += 1
		assert(routed_content >= 14, "种子%d的大部分内容必须回到宏观航路" % seed)
		assert(state.extraction.get("sites", []).size() == 3, "每张地图必须预选三个持久化撤离候选")
		assert(state.validate(), "生成后的根状态必须通过完整校验")
		var template_id := str(state.board.template_id)
		template_counts[template_id] = int(template_counts.get(template_id, 0)) + 1
	assert(template_counts.size() == 3, "1000个固定种子必须覆盖三种宏观地图模板")
	var elapsed := Time.get_ticks_msec() - started_at
	print("TEST: 1000种子棋盘验证耗时 %d ms" % elapsed)

	var first: Variant = ExtractionRunStateScript.create(20260728, 0, "pity", "", "same-a")
	var second: Variant = ExtractionRunStateScript.create(20260728, 0, "pity", "", "same-b")
	ExtractionBoardGeneratorScript.generate_into_state(first, Config.map_templates)
	ExtractionBoardGeneratorScript.generate_into_state(second, Config.map_templates)
	var first_snapshot: Dictionary = first.to_dict()
	var second_snapshot: Dictionary = second.to_dict()
	first_snapshot["run_id"] = ""
	second_snapshot["run_id"] = ""
	assert(first_snapshot == second_snapshot, "同一种子必须生成相同棋盘、迷雾、起点与撤离候选")
	var restored: Variant = ExtractionRunStateScript.from_dict(first.to_dict())
	assert(restored != null and restored.to_dict() == first.to_dict(), "生成后的棋盘状态必须无损保存与恢复")

	var legacy: Variant = ExtractionRunStateScript.create(20260729, 0, "pity", "", "legacy-map")
	ExtractionBoardGeneratorScript.generate_into_state(legacy, Config.map_templates, "mx_double_ring")
	var legacy_cells: Array[Dictionary] = []
	for index in range(28):
		legacy_cells.append((legacy.board.cells[index] as Dictionary).duplicate(true))
	var legacy_coord: Array = legacy_cells[0].coord.duplicate()
	legacy_cells[0]["node_type"] = "merchant"
	legacy_cells[0]["reward_state"] = "claimed"
	legacy.board.cells = legacy_cells
	legacy.player["coord"] = legacy_coord.duplicate()
	legacy.player["last_safe_coord"] = legacy_coord.duplicate()
	var legacy_entities: Array[Dictionary] = [{"id": "legacy-entity", "enemy_id": "mx_cache_hound", "coord": legacy_coord.duplicate()}]
	legacy.board.entities = legacy_entities
	var migrated: Dictionary = ExtractionBoardGeneratorScript.ensure_full_topology(legacy)
	assert(bool(migrated.get("valid", false)) and bool(migrated.get("migrated", false)), "旧版稀疏存档必须可迁移")
	assert(legacy.board.cells.size() == 81 and legacy.board.get_active_coords().size() == 81, "迁移后必须补齐81个真实节点")
	assert(legacy.board.get_cell(legacy_coord).get("node_type") == "merchant", "迁移必须保留旧节点类型")
	assert(legacy.board.get_cell(legacy_coord).get("reward_state") == "claimed", "迁移必须保留旧节点状态")
	assert(legacy.board.get_entity_at(legacy_coord).get("id") == "legacy-entity", "迁移必须保留旧敌人位置")
	assert(legacy.player.coord == legacy_coord and legacy.validate(), "迁移后的玩家坐标与根状态必须有效")


func _test_extraction_movement_semantics() -> void:
	var state: Variant = ExtractionRunStateScript.create(424242, 0, "pity", "", "movement")
	state.board = ExtractionBoardStateScript.create_empty(11, 11)
	state.board.template_id = "test_movement"
	var test_coords := [[1, 1], [2, 1], [3, 1], [4, 1], [3, 3], [8, 8]]
	for coord in test_coords:
		state.board.cells.append({
			"coord": coord.duplicate(),
			"active": true,
			"zone": "outer",
			"terrain_tags": ["normal"],
			"node_type": "empty",
			"revealed": coord != [8, 8],
			"visited": coord == [1, 1],
			"blocked": false,
		})
	state.player["coord"] = [1, 1]
	state.player["last_safe_coord"] = [1, 1]
	state.inventory["movement_items"] = [
		"mx_acceleration_ticket",
		"mx_phase_key",
		"mx_teleport_beacon",
	]

	var walk: Dictionary = Config.get_catalog_entry("movement", "mx_walk")
	var walk_preview: Dictionary = ExtractionMovementResolverScript.preview(state.board, [1, 1], [2, 1], walk)
	assert(bool(walk_preview.get("valid", false)) and walk_preview.path == [[2, 1]], "八邻步行路径语义错误")

	var dash: Dictionary = Config.get_catalog_entry("movement", "mx_line_dash")
	var dash_preview: Dictionary = ExtractionMovementResolverScript.preview(state.board, [1, 1], [4, 1], dash)
	assert(bool(dash_preview.get("valid", false)) and dash_preview.path == [[2, 1], [3, 1], [4, 1]], "直线推进必须检查全部中间格")
	var dash_result: Dictionary = ExtractionWorldTurnResolverScript.resolve_action(
		state,
		dash,
		[4, 1],
		"mx_acceleration_ticket"
	)
	assert(bool(dash_result.get("success", false)), "直线推进应可执行")
	assert(state.world_tick == 1 and int(dash_result.get("tick_advanced", 0)) == 1, "多格移动只能推进一次世界Tick")
	assert(bool(state.board.get_cell([2, 1]).get("revealed", false)), "trace必须揭示沿途节点")
	var hp_before_insufficient_ap := int(state.player.hp)
	var tick_before_insufficient_ap := int(state.world_tick)
	state.player["action_points"] = 0
	var rejected_walk: Dictionary = ExtractionWorldTurnResolverScript.resolve_action(
		state,
		walk,
		[3, 1]
	)
	assert(not bool(rejected_walk.get("success", false)), "行动力不足时地图移动必须拒绝执行")
	assert(int(state.player.hp) == hp_before_insufficient_ap, "行动力不足不得再通过移动扣除生命")
	assert(int(state.world_tick) == tick_before_insufficient_ap, "被拒绝的移动不得推进世界Tick")
	state.player["action_points"] = 18

	var jump: Dictionary = Config.get_catalog_entry("movement", "mx_phase_jump")
	var jump_preview: Dictionary = ExtractionMovementResolverScript.preview(state.board, [4, 1], [3, 3], jump)
	assert(bool(jump_preview.get("valid", false)) and jump_preview.path == [[3, 3]], "jump只能处理落点")
	var jump_result: Dictionary = ExtractionWorldTurnResolverScript.resolve_action(
		state,
		jump,
		[3, 3],
		"mx_phase_key"
	)
	assert(bool(jump_result.get("success", false)) and state.world_tick == 2, "跳跃必须且只能推进一次Tick")

	var teleport: Dictionary = Config.get_catalog_entry("movement", "mx_anchor_teleport")
	var hidden_preview: Dictionary = ExtractionMovementResolverScript.preview(state.board, [3, 3], [8, 8], teleport)
	assert(not bool(hidden_preview.get("valid", false)), "传送不得落到未揭示节点")
	state.board.set_cell_flag([8, 8], "revealed", true)
	var teleport_result: Dictionary = ExtractionWorldTurnResolverScript.resolve_action(
		state,
		teleport,
		[8, 8],
		"mx_teleport_beacon"
	)
	assert(bool(teleport_result.get("success", false)) and state.world_tick == 3, "传送必须忽略路径并推进一次Tick")
	assert(teleport_result.movement.path == [[8, 8]], "teleport路径只能包含终点")
	assert(state.inventory.get("movement_items", []).is_empty(), "移动道具必须各消费一次")

	var invalid_trace: Dictionary = ExtractionMovementResolverScript.preview(state.board, [8, 8], [4, 1], dash)
	assert(not bool(invalid_trace.get("valid", false)), "trace不得跨越未激活中间格")

	var action_started := Time.get_ticks_usec()
	for _index in 1000:
		ExtractionMovementResolverScript.preview(state.board, [1, 1], [2, 1], walk)
	var action_elapsed_ms := float(Time.get_ticks_usec() - action_started) / 1000.0
	assert(action_elapsed_ms < 600.0, "常态路径预览1000次应低于0.6秒，实际 %.2fms" % action_elapsed_ms)


func _test_extraction_map_scene() -> void:
	var previous_state: Variant = GameState.extraction_run_state
	var previous_save_enabled := GameState.extraction_save_enabled
	GameState.extraction_save_enabled = false
	GameState.start_extraction_run(9272701, 0, "pity", "", "", 1)
	var packed_scene := load("res://src/ui/screens/extraction_map.tscn") as PackedScene
	var scene: Node = packed_scene.instantiate()
	add_child(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(GameState.extraction_run_state != null, "地图场景应自动建立独立一局状态")
	var state: Variant = GameState.extraction_run_state
	assert(state.board.cells.size() == 81, "地图场景应展示完整81点棋盘")
	var mission_rail := scene.get_node_or_null("Margin/VBox/Content/LeftColumn/MissionRail") as PanelContainer
	assert(mission_rail != null and mission_rail.visible, "地图首帧必须常驻显示三段远征主线")
	assert(
		scene.mission_stage_numbers.size() == 3
		and scene.mission_stage_numbers[0].text.begins_with("●")
		and scene.mission_stage_numbers[1].text.begins_with("○")
		and scene.mission_stage_numbers[2].text.begins_with("○"),
		"三段主线必须用形状同时区分当前、完成与未开始状态"
	)
	assert(
		scene.mission_stage_titles[0].text.contains("探索至出口开放")
		and scene.mission_stage_details[0].text.contains("Tick 0/8")
		and scene.contract_state.text.contains("可选合同")
		and scene.contract_state.text.contains("额外奖励"),
		"地图首帧必须分开公开当前主线、稳定出口时点与可选合同"
	)
	for stage_detail in scene.mission_stage_details:
		assert(
			stage_detail.get_theme_font_size("font_size") >= 12,
			"主线阶段的Tick、距离与倒计时细节不得低于720p HUD最小字号"
		)
	assert(
		scene.contract_state.tooltip_text.contains("不是撤离硬条件"),
		"宏观目标说明不得把可选合同误写成强制胜利条件"
	)
	assert(
		not scene.dossier_known
		and scene.route_shortlist_panel.visible
		and scene.dossier_image.is_visible_in_tree(),
		"地图首帧等待选路时必须用区域扫描影像填充档案，不得留下大块空白纸面"
	)
	assert(
		scene.dossier_image_title.text.contains("当前区域")
		and scene.dossier_image.texture.resource_path == ArtCatalog.declared_path(
			PackedStringArray(["backgrounds", "map"])
		),
		"等待选路档案必须明确显示地图实时扫描，而不是伪装成某个节点影像"
	)
	var world_texture := scene.get_node("WorldTexture") as TextureRect
	assert(world_texture.texture != null, "地图底图必须通过美术目录加载")
	assert(
		world_texture.texture.resource_path == ArtCatalog.declared_path(
			PackedStringArray(["backgrounds", "map"])
		),
		"地图场景不得绕过美术目录绑定底图"
	)
	var board_view: Variant = scene.get_node("Margin/VBox/Content/LeftColumn/BoardPanel/BoardView")
	assert(board_view.board == GameState.extraction_run_state.board, "棋盘表现必须读取纯数据快照")
	assert(board_view.focus_mode == Control.FOCUS_ALL, "棋盘必须支持键盘与手柄焦点")
	assert(
		board_view._coord_at_position(Vector2(32, 32)).is_empty(),
		"区域深度标题必须是被动信息，不得误选顶部地图节点"
	)
	var region_segments: Array[Rect2] = board_view._region_segment_rects()
	assert(region_segments.size() == 3, "地图顶部必须保留三段区域深度信息")
	for region_index in region_segments.size():
		assert(
			region_segments[region_index].position.x >= 0.0
				and region_segments[region_index].end.x <= board_view.size.x,
			"区域深度信息必须保持在棋盘安全宽度内"
		)
		if region_index > 0:
			assert(
				region_segments[region_index - 1].end.x
					<= region_segments[region_index].position.x,
				"区域深度信息不得互相覆盖"
			)
	var initial_objective_detail := scene.get_node(
		"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon/Margin/Row/Copy/Detail"
	) as Label
	assert(scene.objective_step.text == "步骤 1/2", "地图首帧必须从玩家主动选择开始")
	assert(scene.current_preview.is_empty(), "地图首帧不得替玩家自动完成节点预览")
	assert(not scene.dossier_known, "地图首帧档案必须等待玩家选择目标")
	assert(scene.dossier_enter_button.disabled, "玩家选择目标前不得提前开放进入按钮")
	assert(scene.dossier_enter_button.text == "先选择橙色节点", "等待态主按钮必须说明第一步")
	var loot_reward_preview: Dictionary = scene._dossier_reward_preview(
		"loot",
		{"node_type": "loot", "revealed": true, "reward_state": "available"},
		true,
		{},
		false
	)
	var loot_reward_labels: Array[String] = []
	for entry in loot_reward_preview.get("entries", []):
		loot_reward_labels.append(str(entry.get("label", "")))
	assert(
		loot_reward_labels == ["加速券", "路线探针", "咖啡电池", "样本+金币"],
		"普通物资档案必须只展示真实掉落池与固定样本金币"
	)
	assert("相位钥匙" not in loot_reward_labels and "应急撤离信标" not in loot_reward_labels, "物资档案不得继续展示不属于掉落池的占位图标")
	var safe_house_reward_preview: Dictionary = scene._dossier_reward_preview(
		"safe_house",
		{"node_type": "safe_house", "revealed": true, "reward_state": "available"},
		true,
		{},
		false
	)
	var safe_house_reward_labels: Array[String] = []
	for entry in safe_house_reward_preview.get("entries", []):
		safe_house_reward_labels.append(str(entry.get("label", "")))
	assert(
		safe_house_reward_labels == ["修复生命", "恢复AP", "延缓部署", "不推进Tick"],
		"安全屋档案必须在进入前显示真实三项服务和 Tick 规则"
	)
	var event_reward_preview: Dictionary = scene._dossier_reward_preview(
		"event",
		{
			"node_type": "event",
			"revealed": true,
			"reward_state": "available",
			"payload_id": "mx_event_ownerless_vault",
		},
		true,
		{},
		false
	)
	var event_reward_labels: Array[String] = []
	for entry in event_reward_preview.get("entries", []):
		event_reward_labels.append(str(entry.get("label", "")))
	assert(
		"修复生命" in event_reward_labels
		and "金币变化" in event_reward_labels
		and "追猎变化" in event_reward_labels
		and "获得遗物" in event_reward_labels,
		"事件档案必须从真实选项效果生成可能结果"
	)
	scene._refresh_dossier_rewards(
		"loot",
		{"node_type": "loot", "revealed": true, "reward_state": "available"},
		true,
		{},
		false
	)
	assert(scene.dossier_reward_title.text == "随机1件 + 样本 + 金币", "产出栏标题必须说明随机与固定收益的关系")
	for reward_slot_index in scene.dossier_loot_frames.size():
		assert(scene.dossier_loot_frames[reward_slot_index].visible, "普通物资必须显示四个真实产出槽")
		assert(scene.dossier_loot_labels[reward_slot_index].get_theme_font_size("font_size") >= 11, "节点产出标签不得退回微缩字")
	assert(scene.dossier_loot_icons[0].visible and scene.dossier_loot_icons[1].visible and scene.dossier_loot_icons[2].visible, "确定物品必须使用对应实物图而不是抽象占位符")
	scene._refresh_empty_dossier()
	assert(
		"鼠标" in initial_objective_detail.text and "方向键" in initial_objective_detail.text,
		"地图首帧必须同时说明鼠标与键盘选择入口"
	)
	if scene.reachable_route_count > scene.FOCUS_ROUTE_LIMIT:
		assert(scene.focus_route_coords.size() == scene.FOCUS_ROUTE_LIMIT, "复杂选路必须收束为三个重点候选")
		assert(
			scene.objective_title.text.begins_with("选择路线：")
			and "A" in scene.objective_title.text
			and "B" in scene.objective_title.text
			and "C" in scene.objective_title.text,
			"中央步骤必须直接概括三个重点候选的取舍角色"
		)
		assert(
			"候选A—C" in scene.dossier_route_comparison.text,
			"右侧档案必须使用与地图相同的重点候选标签"
		)
		var original_focus_routes: Array[Array] = scene.focus_route_coords.duplicate(true)
		scene.focus_route_coords.assign([original_focus_routes[0]])
		assert(scene._focus_candidate_range_text() == "候选A", "单一路线不得显示不存在的B、C候选")
		scene.focus_route_coords.assign([original_focus_routes[0], original_focus_routes[1]])
		assert(scene._focus_candidate_range_text() == "候选A—B", "双路线只能显示A—B候选")
		scene.focus_route_coords.assign(original_focus_routes)
		assert(scene._focus_candidate_range_text() == "候选A—C", "三条重点路线必须显示A—C候选")
		var decision_role_probe: Array = scene.focus_route_coords[0]
		var decision_role_index: int = state.board.get_cell_index(decision_role_probe)
		var original_role_type := str(state.board.cells[decision_role_index].get("node_type", "empty"))
		var original_role_revealed := bool(state.board.cells[decision_role_index].get("revealed", false))
		state.board.cells[decision_role_index]["revealed"] = true
		state.board.cells[decision_role_index]["node_type"] = "teleport"
		assert(scene._route_candidate_decision_role(decision_role_probe) == "跃迁", "跃迁节点不得被泛化为事件")
		state.board.cells[decision_role_index]["node_type"] = "upgrade"
		assert(scene._route_candidate_decision_role(decision_role_probe) == "强化", "升格节点不得被泛化为补给")
		state.board.cells[decision_role_index]["node_type"] = original_role_type
		state.board.cells[decision_role_index]["revealed"] = original_role_revealed
		assert(scene.route_shortlist_panel.visible, "等待选择时右侧必须直接显示A—C路线比较")
		assert(
			scene.route_shortlist_heading.text.begins_with("候选取舍：")
			and "A" in scene.route_shortlist_heading.text
			and "B" in scene.route_shortlist_heading.text
			and "C" in scene.route_shortlist_heading.text,
			"路线比较标题必须概括A—C各自的决策角色"
		)
		assert(scene.route_shortlist_buttons.size() == scene.FOCUS_ROUTE_LIMIT, "路线比较必须一行对应一个重点候选")
		for shortlist_index in scene.FOCUS_ROUTE_LIMIT:
			assert(
				scene.route_shortlist_badges[shortlist_index].text
					== ["A", "B", "C"][shortlist_index],
				"路线比较行必须沿用地图A—C标签"
			)
			assert(
				"AP" in scene.route_shortlist_details[shortlist_index].text
				and "Tick" in scene.route_shortlist_details[shortlist_index].text,
				"每条重点路线必须同屏公开AP与Tick成本"
			)
			assert(
				scene.route_shortlist_details[shortlist_index].get_theme_font_size("font_size") >= 12
				and scene.route_shortlist_risks[shortlist_index].get_theme_font_size("font_size") >= 12,
				"720p路线比较中的成本与风险不得低于12px"
			)
			assert(
				not scene.route_shortlist_risks[shortlist_index].text.is_empty(),
				"每条重点路线必须同屏公开敌方后果等级"
			)
			assert(
				scene.route_shortlist_risks[shortlist_index].text.left(1)
					in ["○", "△", "◇", "✣", "?"],
				"路线风险必须同时使用形状和文字编码"
			)
			assert(
				"\n" in scene.route_shortlist_risks[shortlist_index].text,
				"每条重点路线必须把风险等级与具体原因拆成两行"
			)
		assert(
			scene._route_shortlist_risk_text({"nearest_distance": 3}, "watch")
				== "△注意\n敌距3步",
			"注意路线必须直接公开最近敌距"
		)
		assert(
			scene._route_shortlist_risk_text({"stolen_count": 2}, "danger")
				== "◇危险\n失去2份",
			"危险路线必须优先公开物资损失"
		)
		assert(
			scene._route_shortlist_risk_text({}, "contact") == "✣接战\n本步",
			"接战路线必须明确本步就会进入战斗"
		)
		assert(
			scene._route_shortlist_risk_text({}, "unknown") == "?未知\n需侦察",
			"未知路线必须说明需要侦察"
		)
		var player_before_shortlist: Array = state.player.get("coord", []).duplicate()
		var shortlist_target: Array = scene.focus_route_coords[1].duplicate()
		scene.route_shortlist_buttons[1].pressed.emit()
		assert(scene.dossier_known and scene.dossier_coord == shortlist_target, "点击候选行必须打开对应节点档案")
		assert(state.player.get("coord", []) == player_before_shortlist, "候选行只能预览，不得跳过二次确认直接移动")
		assert(
			scene.route_reselect_button != null
			and scene.route_reselect_button.visible
			and "重选 A—C" in scene.route_reselect_button.text,
			"选中重点路线后必须保留一键返回A—C比较的入口"
		)
		var ap_before_reselect := int(state.player.get("action_points", 0))
		var tick_before_reselect := int(state.world_tick)
		scene.route_reselect_button.pressed.emit()
		assert(not scene.dossier_known and scene.route_shortlist_panel.visible, "重选路线必须恢复A—C比较表")
		assert(
			int(state.player.get("action_points", 0)) == ap_before_reselect
			and int(state.world_tick) == tick_before_reselect,
			"重选路线只能恢复比较，不得消耗AP或推进Tick"
		)
		scene._preview_target([])
	assert(scene._is_first_move_guided(), "新局首帧必须进入单一基础移动教学阶段")
	assert(scene.movement_buttons[0].visible, "新局首帧必须保留八邻步行")
	for index in range(1, scene.movement_buttons.size()):
		assert(not scene.movement_buttons[index].visible, "新局首帧不得同时展示全部高级移动协议")
	scene._select_movement("mx_line_dash")
	assert(scene.selected_movement_id == "mx_walk", "首次移动完成前不得通过快捷键绕过基础教学")
	assert("行动力" in scene.state_label.text and "追猎" in scene.state_label.text, "地图核心风险资源必须常驻顶栏")
	assert(not scene.support_button.visible, "空支援入口不得占用首帧底栏")
	assert(board_view.visual_point_count() == 81, "档案图谱必须保留81个可视节点")
	assert(
		board_view._player_icon.resource_path.ends_with("mimo_south.png"),
		"地图角色必须使用正面朝向素材"
	)
	var visible_entity: Dictionary = {}
	for entity in state.board.entities:
		var entity_cell: Dictionary = state.board.get_cell(entity.get("coord", []))
		if not bool(entity.get("hidden", false)) or bool(entity_cell.get("revealed", false)):
			visible_entity = entity
			break
	assert(not visible_entity.is_empty(), "默认地图必须提供至少一个可识别的敌方棋子")
	var entity_coord: Array = visible_entity.get("coord", [])
	assert(
		board_view._coord_at_position(board_view._entity_token_position(entity_coord)) == entity_coord,
		"可见敌方棋子本体必须可点击，不得只允许点击脚下固定节点"
	)
	assert(
		board_view._focus_label_text(entity_coord).begins_with("敌方 · "),
		"选中敌方棋子时地图标签必须显示敌方名称，而不是脚下节点名称"
	)
	assert(
		board_view._entity_token_position(entity_coord).distance_to(
			board_view._coord_to_position(entity_coord)
		) >= 30.0,
		"敌方棋子必须悬浮在脚下固定节点之外"
	)
	assert(
		board_view.ENTITY_TOKEN_RADIUS >= board_view.NODE_RADIUS_UNKNOWN - 0.5,
		"邻近敌方棋子主体不得明显小于普通未知节点，否则危险目标会退成图钉"
	)
	assert(
		board_view.ENTITY_COMPACT_RADIUS >= 12.0,
		"远端已知敌方棋子不得低于24px无标签图标下限"
	)
	var original_entity_cursor: Array = board_view.cursor_coord.duplicate()
	var primary_entity_coord: Array = state.board.entities[0].get("coord", []).duplicate()
	var hover_entity_coord: Array = state.board.entities[1].get("coord", []).duplicate()
	board_view.set_cursor_coord(primary_entity_coord)
	board_view._hovered_coord.clear()
	assert(
		board_view._entity_forecast_visual_mode(primary_entity_coord) == "detail",
		"当前敌方必须独占完整移动预告"
	)
	assert(
		board_view._entity_forecast_visual_mode(hover_entity_coord) == "summary",
		"未选中敌方必须只保留主体与倒计时摘要"
	)
	var stable_primary_token: Vector2 = board_view._entity_token_position(primary_entity_coord)
	var stable_hover_token: Vector2 = board_view._entity_token_position(hover_entity_coord)
	board_view._hovered_coord = hover_entity_coord.duplicate()
	assert(
		board_view._entity_forecast_visual_mode(primary_entity_coord) == "summary"
		and board_view._entity_forecast_visual_mode(hover_entity_coord) == "detail",
		"悬停另一敌人时完整预告必须转移，不能同时展开两套"
	)
	assert(
		board_view._entity_token_position(primary_entity_coord).is_equal_approx(stable_primary_token)
		and board_view._entity_token_position(hover_entity_coord).is_equal_approx(stable_hover_token),
		"敌方预告切换不得移动棋子或重排地图"
	)
	board_view._hovered_coord.clear()
	board_view.set_cursor_coord(original_entity_cursor)
	assert(
		board_view.FOCUS_CANDIDATE_BADGE_FONT_SIZE >= 12
		and board_view.FOCUS_CANDIDATE_BADGE_RADIUS >= 10.0,
		"A—C候选标签必须达到PC地图可扫读尺寸"
	)
	board_view._refresh_displayed_coord_keys()
	var remote_unknown_count := 0
	var remote_route_landmark_count := 0
	var remote_unknown_probe: Array = []
	for cell in state.board.cells:
		var remote_coord: Array = cell.get("coord", [])
		if (
			bool(cell.get("revealed", false))
			or not board_view.displayed_coord_keys.has(state.board.coord_key(remote_coord))
			or board_view._unknown_node_attention_tier(remote_coord) != "remote"
		):
			continue
		remote_unknown_count += 1
		if remote_unknown_probe.is_empty():
			remote_unknown_probe = remote_coord.duplicate()
		var remote_route_landmark: bool = "macro_route" in cell.get("terrain_tags", [])
		if remote_route_landmark:
			remote_route_landmark_count += 1
			assert(
				board_view._node_visual_radius(remote_coord) >= 10.0
				and board_view._node_visual_radius(remote_coord) <= 12.0,
				"远端主路线地标必须保留弱于近域节点的小号轮廓"
			)
			assert(
				board_view._unknown_node_visual_alpha(remote_coord) >= 0.34
				and board_view._unknown_node_visual_alpha(remote_coord) <= 0.46,
				"远端主路线地标必须可辨识但不得抢过当前候选"
			)
			assert(board_view._unknown_node_glyph(remote_coord) == "?", "远端主路线必须保持未知节点语义")
		else:
			assert(board_view._node_visual_radius(remote_coord) <= 9.0, "普通远端未知节点不得继续使用主节点尺寸")
			assert(board_view._unknown_node_visual_alpha(remote_coord) <= 0.3, "普通远端未知节点必须退到环境层")
			assert(board_view._unknown_node_glyph(remote_coord) == "·", "普通远端未知节点必须使用点状环境信号")
		assert(board_view._node_hit_radius(remote_coord) <= 15.0, "远端小节点不得保留覆盖大片空白的隐形热区")
	assert(remote_unknown_count >= 6, "默认地图必须存在足够远端未知节点验证层级降噪")
	assert(remote_route_landmark_count >= 3, "默认地图必须存在足够远端主路线问号形成可读骨架")
	var remote_probe_position: Vector2 = board_view._coord_to_position(remote_unknown_probe)
	board_view._hovered_coord = remote_unknown_probe.duplicate()
	assert(board_view._unknown_node_attention_tier(remote_unknown_probe) == "primary", "悬停远端信号必须恢复完整交互层")
	assert(board_view._node_visual_radius(remote_unknown_probe) >= board_view.NODE_RADIUS_UNKNOWN, "悬停远端信号必须原地放大为可读节点")
	assert(board_view._unknown_node_glyph(remote_unknown_probe) == "?", "悬停远端信号必须恢复完整问号语义")
	assert(board_view._coord_to_position(remote_unknown_probe).is_equal_approx(remote_probe_position), "悬停强调不得重新排布或移动地图节点")
	assert(board_view._coord_at_position(remote_probe_position) == remote_unknown_probe, "远端信号中心仍必须可点击")
	board_view._hovered_coord.clear()
	if not scene.focus_route_coords.is_empty():
		var focus_probe: Array = scene.focus_route_coords[0]
		var focus_probe_index: int = state.board.get_cell_index(focus_probe)
		var focus_probe_revealed := bool(state.board.cells[focus_probe_index].get("revealed", false))
		state.board.cells[focus_probe_index]["revealed"] = false
		assert(board_view._unknown_node_attention_tier(focus_probe) == "primary", "可执行未知节点必须保留主操作层")
		assert(board_view._node_visual_radius(focus_probe) >= board_view.NODE_RADIUS_UNKNOWN, "可执行未知节点不得随远端信号一起缩小")
		assert(board_view._unknown_node_glyph(focus_probe) == "?", "可执行未知节点必须保留完整未知语义")
		state.board.cells[focus_probe_index]["revealed"] = focus_probe_revealed
	if scene.focus_route_coords.size() == scene.FOCUS_ROUTE_LIMIT:
		assert(
			board_view.focus_reachable_coord_order == scene.focus_route_coords,
			"棋盘候选标签顺序必须与路线评分顺序一致"
		)
		for focus_index in scene.focus_route_coords.size():
			assert(
				board_view.focus_candidate_label(scene.focus_route_coords[focus_index])
					== ["A", "B", "C"][focus_index],
				"重点候选必须稳定映射为A、B、C"
			)
	var idle_tick_before := int(state.world_tick)
	var idle_dossier_before: Array = scene.dossier_coord.duplicate()
	var idle_focus_before := get_viewport().gui_get_focus_owner()
	scene._on_idle_hint_timeout()
	assert(board_view.is_selection_feedback_active(), "五秒无输入后必须脉冲当前可执行目标")
	assert(scene.objective_step.text == "下一步", "五秒无输入后必须重新说明下一步")
	assert(int(state.world_tick) == idle_tick_before, "空闲提示不得推进世界Tick")
	assert(scene.dossier_coord == idle_dossier_before, "空闲提示不得改变节点选择")
	assert(get_viewport().gui_get_focus_owner() == idle_focus_before, "空闲提示不得抢走键盘或手柄焦点")
	scene._cancel_objective_feedback()
	var first_target: Array = scene._initial_dossier_coord()
	scene._preview_target_from_input(first_target)
	await get_tree().process_frame
	assert(bool(scene.current_preview.get("valid", false)), "首局推荐节点必须可执行")
	assert(scene.objective_step.text == "步骤 2/2", "玩家主动选择节点后才可进入确认步骤")
	assert(
		"→" in scene.objective_title.text
		and scene.dossier_reward_title.text in scene.objective_title.text,
		"选中路线后中央确认标题必须把目标直接对应到预计结果"
	)
	assert(
		scene.dossier_decision_outcome.visible
		and scene.dossier_decision_outcome.text == "预计结果：%s" % scene.dossier_reward_title.text,
		"右侧档案顶部必须在大图之前直接显示预计结果"
	)
	assert(
		scene.dossier_decision_outcome.get_global_rect().end.y
			<= scene.dossier_image.get_global_rect().position.y,
		"预计结果必须位于档案影像之前，避免玩家先扫过大图"
	)
	assert(not scene.dossier_enter_button.disabled, "玩家主动选择合法节点后必须开放进入按钮")
	var dossier_button_rect: Rect2 = scene.dossier_enter_button.get_global_rect()
	var visible_dossier_button: Rect2 = dossier_button_rect.intersection(
		scene.side_panel.get_global_rect()
	)
	assert(
		visible_dossier_button.size.y >= dossier_button_rect.size.y - 1.0,
		"720p节点主按钮必须完整可见：可见 %.1f / 按钮 %.1f" % [
			visible_dossier_button.size.y,
			dossier_button_rect.size.y,
		]
	)
	assert(
		not scene.side_scroll.is_ancestor_of(scene.dossier_enter_button),
		"节点主按钮必须固定在滚动档案之外"
	)
	scene._preview_target(entity_coord)
	assert(scene.dossier_category.text.contains("敌方棋子"), "选中敌人时档案必须明确这是会行动的棋子")
	assert(
		scene.dossier_section.text.contains("脚下六边形路线节点始终固定"),
		"敌方档案必须解释棋子移动与节点固定的区别"
	)
	assert(
		"距你" in scene.dossier_section.text
		and "地图已标记" in scene.dossier_section.text
		and "[" not in scene.dossier_section.text
		and "]" not in scene.dossier_section.text,
		"敌方预告必须使用相对距离和地图标记，不得把数组坐标暴露给玩家"
	)
	if not bool(scene.current_preview.get("valid", false)):
		assert(scene.dossier_meta.text.contains("不可达"), "远处敌方棋子不得伪装成距离0的可达节点")
		assert(not scene.dossier_enter_button.disabled, "存在可达路线时，不可达档案底栏不得留下禁用死按钮")
		assert(
			"可达路线" in scene.dossier_enter_button.text
			and str(scene.reachable_route_count) in scene.dossier_enter_button.text,
			"不可达档案底栏必须直接说明可恢复的路线数量"
		)
		assert(
			scene.dossier_decision_outcome.text.begins_with("可达后结果："),
			"不可达敌方的收益只能标为可达后的预期，不能伪装成本步可得"
		)
		var player_before_recovery: Array = state.player.get("coord", []).duplicate()
		var ap_before_recovery := int(state.player.get("action_points", 0))
		var tick_before_recovery := int(state.world_tick)
		scene.dossier_enter_button.pressed.emit()
		assert(not scene.dossier_known and scene.current_preview.is_empty(), "不可达恢复操作必须返回路线比较")
		assert(scene.route_shortlist_panel.visible, "不可达恢复后必须立即显示A—C路线比较")
		assert(state.player.get("coord", []) == player_before_recovery, "查看可达路线不得移动玩家")
		assert(
			int(state.player.get("action_points", 0)) == ap_before_recovery
			and int(state.world_tick) == tick_before_recovery,
			"查看可达路线不得消耗AP或推进世界"
		)
		assert(
			scene.get_viewport().gui_get_focus_owner() == scene.route_shortlist_buttons[0],
			"键盘确认不可达恢复后必须聚焦第一条路线候选"
		)
	var base_zoom: float = board_view.get_zoom_factor()
	board_view.zoom_in()
	assert(board_view.get_zoom_factor() > base_zoom, "地图应支持滚轮/键盘放大")
	board_view.zoom_out()
	board_view.reset_view()
	assert(is_equal_approx(board_view.get_zoom_factor(), 1.0), "地图应支持一键复位视野")
	var stable_layout_positions := {}
	for coord in state.board.get_active_coords():
		stable_layout_positions[state.board.coord_key(coord)] = board_view._coord_to_position(coord)
	var initial_cursor: Array = board_view.cursor_coord.duplicate()
	var initial_cursor_position: Vector2 = board_view._coord_to_position(initial_cursor)
	var moved_cursor: Array = board_view.move_cursor(Vector2i.RIGHT)
	assert(not moved_cursor.is_empty(), "方向输入必须能移动棋盘游标")
	assert(moved_cursor != initial_cursor or GameState.extraction_run_state.board.cells.size() > 0, "游标移动不得破坏节点选择")
	if moved_cursor != initial_cursor:
		assert(
			board_view._coord_to_position(moved_cursor).x > initial_cursor_position.x,
			"视觉重投影后，向右输入仍必须选择画面右侧节点"
		)
	board_view.set_reachable_coords(state.board.get_neighbor_coords(state.player.get("coord", []), true))
	for coord in state.board.get_active_coords():
		assert(
			board_view._coord_to_position(coord).distance_to(
				stable_layout_positions[state.board.coord_key(coord)]
			) <= 0.01,
			"切换游标或可达高亮不得移动地图节点"
		)
	var simulated_player_coord: Array = moved_cursor if moved_cursor != initial_cursor else [5, 5]
	board_view.set_snapshot(state.board, simulated_player_coord, state.world_tick + 1)
	for coord in state.board.get_active_coords():
		assert(
			board_view._coord_to_position(coord).distance_to(
				stable_layout_positions[state.board.coord_key(coord)]
			) <= 0.01,
			"玩家移动或世界 Tick 推进不得重排地图节点"
		)
	board_view.set_snapshot(state.board, state.player.get("coord", []), state.world_tick)
	var stale_navigation_coord: Array = (
		moved_cursor
		if moved_cursor != initial_cursor
		else state.board.get_active_coords()[0]
	)
	board_view.set_cursor_coord(stale_navigation_coord)
	board_view._hovered_coord = stale_navigation_coord.duplicate()
	board_view.pulse_selection(stale_navigation_coord)
	board_view.reset_navigation_focus(state.player.get("coord", []))
	assert(
		board_view.cursor_coord == state.player.get("coord", [])
		and board_view._hovered_coord.is_empty()
		and not board_view.is_selection_feedback_active(),
		"重选移动协议时必须清除旧节点游标、悬停与选中脉冲"
	)
	var projected_positions: Array[Vector2] = []
	for coord in GameState.extraction_run_state.board.get_active_coords():
		projected_positions.append(board_view._coord_to_position(coord))
	var projected_bounds := Rect2(projected_positions[0], Vector2.ZERO)
	for position in projected_positions:
		projected_bounds = projected_bounds.expand(position)
	var projection_center: Vector2 = board_view._projection_metrics().get("rect", Rect2()).get_center()
	var player_position: Vector2 = board_view._coord_to_position(state.player.get("coord", []))
	assert(
		absf(player_position.x - projection_center.x) <= board_view.size.x * 0.08
		and absf(player_position.y - projection_center.y) <= board_view.size.y * 0.1,
		"地图视觉投影必须把玩家行动簇稳定放在主画布中央"
	)
	assert(
		projected_bounds.size.x >= board_view.size.x * 0.78,
		"活跃路线必须铺满地图主画布宽度：路线%.1f / 画布%.1f" % [
			projected_bounds.size.x,
			board_view.size.x,
		]
	)
	assert(
		projected_bounds.size.y >= board_view.size.y * 0.68,
		"活跃路线必须铺满地图主画布高度：路线%.1f / 画布%.1f" % [
			projected_bounds.size.y,
			board_view.size.y,
		]
	)
	assert(
		projected_bounds.position.y >= board_view.REGION_RAIL_HEIGHT + 20.0,
		"地图顶部必须为分区标签保留独立信息轨，节点不得覆盖文字"
	)
	var route_columns := {}
	var has_organic_offset := false
	for coord in GameState.extraction_run_state.board.get_active_coords():
		var column := int(coord[0])
		var position: Vector2 = board_view._coord_to_position(coord)
		if route_columns.has(column) and absf(float(route_columns[column]) - position.x) > 1.0:
			has_organic_offset = true
			break
		route_columns[column] = position.x
	assert(has_organic_offset, "81点路线投影必须打破僵硬方格排列")
	board_view._refresh_displayed_coord_keys()
	var displayed_positions: Array[Vector2] = []
	for coord in state.board.get_active_coords():
		if board_view.displayed_coord_keys.has(state.board.coord_key(coord)):
			displayed_positions.append(board_view._coord_to_position(coord))
	var minimum_node_spacing := INF
	var displayed_coords: Array[Array] = []
	for coord in state.board.get_active_coords():
		if board_view.displayed_coord_keys.has(state.board.coord_key(coord)):
			displayed_coords.append(coord.duplicate())
	for first_index in displayed_positions.size():
		for second_index in range(first_index + 1, displayed_positions.size()):
			var center_spacing := displayed_positions[first_index].distance_to(
				displayed_positions[second_index]
			)
			minimum_node_spacing = minf(minimum_node_spacing, center_spacing)
			var required_clearance: float = (
				board_view._visual_clearance(displayed_coords[first_index])
				+ board_view._visual_clearance(displayed_coords[second_index])
			)
			assert(
				center_spacing >= required_clearance - 0.25,
				"可见地图节点外框不得相交：%s / %s，间距 %.2f < %.2f" % [
					str(displayed_coords[first_index]),
					str(displayed_coords[second_index]),
					center_spacing,
					required_clearance,
				]
			)
	assert(minimum_node_spacing >= 24.0, "可见地图节点不得堆叠，最小间距 %.2f" % minimum_node_spacing)
	for _zoom_step in 8:
		board_view.zoom_out()
	assert(is_equal_approx(board_view.get_zoom_factor(), 1.0), "完整地图视野不得缩到100%以下")
	var minimum_zoom_clearance := INF
	var nearest_zoom_pair := ""
	for first_index in displayed_coords.size():
		for second_index in range(first_index + 1, displayed_coords.size()):
			var zoom_clearance: float = (
				board_view._coord_to_position(displayed_coords[first_index]).distance_to(
					board_view._coord_to_position(displayed_coords[second_index])
				)
				- board_view._visual_clearance(displayed_coords[first_index])
				- board_view._visual_clearance(displayed_coords[second_index])
			)
			if zoom_clearance < minimum_zoom_clearance:
				minimum_zoom_clearance = zoom_clearance
				nearest_zoom_pair = "%s / %s" % [
					str(displayed_coords[first_index]),
					str(displayed_coords[second_index]),
				]
	assert(
		minimum_zoom_clearance >= -0.25,
		"滚轮缩小后固定节点外框不得堆叠：净距 %.2f，最近 %s" % [
			minimum_zoom_clearance,
			nearest_zoom_pair,
		]
	)
	print("TEST: 地图最小视野固定节点净距 %.2f" % minimum_zoom_clearance)
	board_view.reset_view()
	_test_extraction_layout_seed_coverage(board_view.size)
	var objective_ribbon := scene.get_node(
		"Margin/VBox/Content/LeftColumn/BoardPanel/BoardView/ObjectiveRibbon"
	) as Control
	var objective_title := objective_ribbon.get_node("Margin/Row/Copy/Title") as Label
	assert(objective_ribbon.visible and not objective_title.text.is_empty(), "地图首帧必须显示唯一的下一步行动")
	var tutorial_panel := scene.tutorial_panel as Control
	assert(tutorial_panel.get_parent().name == "SideVBox", "教学卡必须收进右侧滚动栏，不得覆盖地图")
	var board_rect: Rect2 = board_view.get_global_rect()
	var tutorial_overlap: Rect2 = board_rect.intersection(tutorial_panel.get_global_rect())
	assert(tutorial_overlap.size.x <= 4.0, "教学卡不得遮挡主地图路线")
	board_view.grab_focus()
	var cursor_before_pan: Array = board_view.cursor_coord.duplicate()
	var pan_before: Vector2 = board_view.pan_offset
	var shifted_pan := InputEventKey.new()
	shifted_pan.keycode = KEY_D
	shifted_pan.physical_keycode = KEY_D
	shifted_pan.shift_pressed = true
	shifted_pan.pressed = true
	scene._unhandled_input(shifted_pan)
	assert(board_view.pan_offset != pan_before, "100%默认视野必须保留小范围平移响应")
	board_view.zoom_in()
	scene._unhandled_input(shifted_pan)
	assert(board_view.pan_offset != pan_before, "放大后 Shift+WASD 必须平移地图")
	assert(board_view.cursor_coord == cursor_before_pan, "放大后平移地图不得同时移动节点游标")
	board_view.reset_view()
	var dragged_targets: Array[Array] = []
	var record_drag_target := func(coord: Array) -> void:
		dragged_targets.append(coord.duplicate())
	board_view.target_selected.connect(record_drag_target)
	var drag_start: Vector2 = board_view._coord_to_position(state.player.get("coord", []))
	var drag_press := InputEventMouseButton.new()
	drag_press.button_index = MOUSE_BUTTON_LEFT
	drag_press.pressed = true
	drag_press.position = drag_start
	board_view._gui_input(drag_press)
	var drag_motion := InputEventMouseMotion.new()
	drag_motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag_motion.position = drag_start + Vector2(38, 22)
	drag_motion.relative = Vector2(38, 22)
	board_view._gui_input(drag_motion)
	var drag_release := InputEventMouseButton.new()
	drag_release.button_index = MOUSE_BUTTON_LEFT
	drag_release.pressed = false
	drag_release.position = drag_motion.position
	board_view._gui_input(drag_release)
	assert(board_view.pan_offset != Vector2.ZERO, "默认视野必须支持鼠标左键拖动地图")
	assert(dragged_targets.is_empty(), "超过拖拽阈值后不得误选起点或切换节点档案")
	assert(
		board_view.mouse_default_cursor_shape in [
			Control.CURSOR_MOVE,
			Control.CURSOR_POINTING_HAND,
		],
		"拖拽释放后地图必须退出抓取态并恢复平移或节点指向光标"
	)
	board_view.target_selected.disconnect(record_drag_target)
	board_view.reset_view()
	var movement_target: Array = []
	for candidate in state.board.get_neighbor_coords(state.player.get("coord", []), true):
		if state.board.get_entity_at(candidate).is_empty():
			movement_target = candidate.duplicate()
			break
	assert(not movement_target.is_empty(), "81点地图起点必须至少有一个可行动邻接点")
	state.board.entities.clear()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	var event_index: int = state.board.get_cell_index(movement_target)
	state.board.cells[event_index]["node_type"] = "event"
	state.board.cells[event_index]["payload_id"] = "mx_event_broken_index"
	state.board.cells[event_index]["reward_state"] = "available"
	state.board.cells[event_index]["revealed"] = true
	state.board.cells[event_index]["zone"] = "outer"
	var contact_spawn: Array = []
	for candidate in state.board.get_neighbor_coords(movement_target, true):
		if candidate != state.player.get("coord", []) and state.board.get_entity_at(candidate).is_empty():
			contact_spawn = candidate.duplicate()
			break
	assert(not contact_spawn.is_empty(), "地图场景测试必须存在可预演逼近接战的邻接格")
	_add_extraction_test_entity(state, "scene-contact-hound", "mx_cache_hound", contact_spawn, 0)
	state.board.entities[0]["state"] = "chase"
	state.board.entities[0]["last_known_coord"] = movement_target.duplicate()
	state.board.entities[0]["next_action_tick"] = int(state.world_tick) + 1
	scene._preview_target(movement_target)
	assert(
		bool(scene.current_preview.get("world_response", {}).get("will_contact", false))
		and scene.dossier_risk.text.contains("接战预告")
		and scene.objective_detail.text.contains("接战"),
		"已知敌人将在移动后追上玩家时，档案与中央步骤必须同时亮出接战预告"
	)
	assert(
		scene.dossier_route.text.contains("本步取舍")
		and scene.dossier_route.text.contains("可执行"),
		"合法路线档案必须展示本步选择与当前可执行路线总数"
	)
	assert(
		scene.dossier_route_comparison.text.begins_with("替代路线：")
		or scene.dossier_route_comparison.text == "没有其他可执行路线",
		"合法路线档案必须展示真实替代路线风险"
	)
	assert(scene.dossier_route_arrow.text == "━━━━", "合法路线必须使用实线连接当前位置与目标")
	assert(
		scene.dossier_route_from.get_parent().get_child_count() == 3,
		"路线档案不得伪造中间节点"
	)
	var fixed_positions_before_response: Dictionary = (
		board_view._active_node_screen_positions().duplicate()
	)
	board_view.play_world_response_feedback([{
		"entity_id": "scene-contact-hound",
		"from": contact_spawn.duplicate(),
		"to": movement_target.duplicate(),
	}], [])
	assert(
		board_view.is_world_response_feedback_active()
		and board_view.world_response_feedback_move_count() == 1,
		"敌方世界结算必须在固定节点之间播放可见移动回放"
	)
	assert(
		is_zero_approx(float(board_view._world_response_alpha))
		and is_zero_approx(float(board_view._world_response_progress)),
		"敌方世界响应必须等玩家抵达后再开始，不得与橙色路线同帧争抢视线"
	)
	assert(
		board_view.world_response_entity_visual_position("scene-contact-hound").distance_to(
			board_view._entity_token_position(contact_spawn)
		) <= 0.01,
		"敌方回放开始前，真实红棋必须停在旧节点，不能提前出现在终点"
	)
	board_view._set_world_response_progress(0.5)
	var fixed_positions_during_response: Dictionary = board_view._active_node_screen_positions()
	for fixed_coord_key in fixed_positions_before_response:
		assert(
			(fixed_positions_before_response[fixed_coord_key] as Vector2).distance_to(
				fixed_positions_during_response[fixed_coord_key] as Vector2
			) <= 0.01,
			"敌方棋子移动过程中，固定地图节点坐标不得变化"
		)
	var moving_enemy_midpoint: Vector2 = board_view.world_response_entity_visual_position(
		"scene-contact-hound"
	)
	assert(
		moving_enemy_midpoint.distance_to(board_view._entity_token_position(contact_spawn)) > 1.0
		and moving_enemy_midpoint.distance_to(board_view._entity_token_position(movement_target)) > 1.0,
		"敌方响应回放必须只移动红棋标记，不能用节点重排伪造移动"
	)
	var reduced_motion_before := Settings.reduced_motion
	Settings.reduced_motion = true
	board_view.play_world_response_feedback([{
		"entity_id": "scene-contact-hound",
		"from": contact_spawn.duplicate(),
		"to": movement_target.duplicate(),
	}], [])
	assert(
		is_equal_approx(float(board_view._world_response_progress), 1.0),
		"减少动态效果开启后，敌方结算必须改为静态终点提示而非移动补间"
	)
	Settings.reduced_motion = reduced_motion_before
	state.board.entities.clear()
	for cell in state.board.cells:
		cell["occupied_entity_id"] = ""
	var tick_before_click: int = state.world_tick
	var invalid_target: Array = []
	for candidate in state.board.get_active_coords():
		if _extraction_test_distance(candidate, state.player.get("coord", [])) > 1:
			invalid_target = candidate.duplicate()
			break
	assert(not invalid_target.is_empty(), "地图场景测试必须存在基础步行不可达的远端节点")
	scene._select_target(invalid_target)
	assert(
		scene.objective_step.text == "无法行动"
		and scene.objective_title.text.contains("不可执行")
		and not scene.objective_detail.text.is_empty(),
		"确认不可达节点时必须在中央步骤条显示可恢复的失败原因"
	)
	assert(scene.dossier_route.text.contains("当前不可达"), "不可达目标的档案必须明确标记当前不可达")
	assert(scene.dossier_route_arrow.text == "┄┄┄", "不可达目标不得显示实线假连接")
	assert(
		scene.dossier_route_comparison.text.begins_with("替代路线：")
		or scene.dossier_route_comparison.text.contains("恢复 AP"),
		"不可达目标必须提示替代路线或 AP 恢复方式"
	)
	assert(int(state.world_tick) == tick_before_click, "不可达路线的失败回执不得推进世界Tick")
	scene._cancel_objective_feedback()
	var selected_before_hover: Array = scene.dossier_coord.duplicate()
	var hover := InputEventMouseMotion.new()
	hover.position = board_view._coord_to_position(movement_target)
	board_view._gui_input(hover)
	await get_tree().process_frame
	assert(scene.dossier_coord == selected_before_hover, "鼠标悬停不得切换右侧节点档案")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = board_view._coord_to_position(movement_target)
	board_view._gui_input(click)
	var click_release := InputEventMouseButton.new()
	click_release.button_index = MOUSE_BUTTON_LEFT
	click_release.pressed = false
	click_release.position = click.position
	board_view._gui_input(click_release)
	await get_tree().process_frame
	assert(scene.dossier_coord == movement_target, "单击节点必须切换右侧节点档案")
	assert(board_view.is_selection_feedback_active(), "单击节点必须立即显示选中反馈")
	assert(
		scene.dossier_risk.visible
		and scene.dossier_risk.text.contains("已知敌方暂无行动"),
		"无敌方行动的外缘首步必须显示具体安全窗口，不得只显示抽象风险格"
	)
	assert(
		scene.objective_detail.text.contains("已知敌方暂无行动"),
		"地图中央确认步骤必须同步本次移动的敌方世界响应"
	)
	assert(state.player.coord != movement_target, "单击节点只选择档案，不得立即移动玩家")
	assert(state.world_tick == tick_before_click, "单击选择档案不得推进世界Tick")
	board_view.grab_focus()
	var confirm := InputEventAction.new()
	confirm.action = "ui_accept"
	confirm.pressed = true
	var player_visual_origin: Vector2 = board_view._coord_to_position(state.player.coord)
	scene._unhandled_input(confirm)
	assert(
		board_view.is_route_feedback_active()
		and board_view.player_visual_position().distance_to(player_visual_origin) <= 0.01,
		"确认移动的同步瞬间，真实玩家标记必须严格从起点出发"
	)
	await get_tree().process_frame
	assert(state.player.coord == movement_target, "第二次确认必须让键盘完整执行地图移动")
	assert(state.world_tick == tick_before_click + 1, "确认进入节点必须只推进一个世界Tick")
	assert(
		scene.objective_step.text == "行动中"
		and scene.objective_title.text.contains("正在抵达")
		and scene.objective_detail.text.contains("固定节点不动"),
		"地图确认后必须先展示玩家路线阶段，不得在同一帧提前宣告世界已结算"
	)
	assert(
		board_view.reachable_coord_keys.is_empty(),
		"行动反馈期间必须暂隐下一回合候选，避免橙线与红棋响应同时铺满地图"
	)
	await get_tree().create_timer(0.3).timeout
	assert(
		scene.objective_step.text == "刚才结算"
		and scene.objective_title.text.contains("世界已结算")
		and scene.objective_detail.text.contains("已知敌方暂无行动"),
		"没有敌方行动时，玩家抵达后必须再展示真实世界结算回执"
	)
	assert(
		board_view.player_visual_position().distance_to(
			board_view._coord_to_position(movement_target)
		) <= 0.01,
		"玩家抵达反馈结束后，真实玩家标记必须稳定落在新节点"
	)
	assert(not scene._is_first_move_guided(), "首次移动完成后必须结束基础移动教学阶段")
	assert(scene.movement_buttons[0].visible, "首次移动完成后必须保留基础步行")
	assert(scene.movement_buttons[1].visible, "首次移动后只应解锁已携带加速券的直线推进")
	assert(not scene.movement_buttons[2].visible and not scene.movement_buttons[3].visible, "未持有道具的高级协议不得抢占首局界面")
	assert("当前可用" in scene.movement_title_label.text, "移动栏必须说明只显示可用协议")
	assert("2–3格" in scene.movement_buttons[1].text and "噪+1" in scene.movement_buttons[1].text, "直线推进按钮必须常驻展示距离与噪声差异")
	assert("1 AP" in scene.movement_buttons[1].tooltip_text and "+1 Tick" in scene.movement_buttons[1].tooltip_text, "移动协议说明必须展示完整行动成本")
	assert("消耗加速券" in scene.movement_buttons[1].tooltip_text, "高级移动协议说明必须公开消耗道具")
	scene._select_movement("mx_line_dash")
	assert(scene.selected_movement_id == "mx_line_dash", "持有道具时必须能选中直线推进")
	assert(scene.objective_step.text == "移动协议" and "已选：直线推进" in scene.objective_title.text, "切换协议后中央引导必须确认当前选择")
	assert("2–3格" in scene.objective_detail.text and "噪声+1" in scene.objective_detail.text, "协议选择反馈必须重复关键规则")
	scene._select_movement("mx_walk")
	assert(str(scene.action_feedback.text).contains("世界只推进"), "地图点击后必须给出行动结果反馈")
	assert(
		scene._node_name(str(state.board.get_cell(movement_target).get("node_type", "empty")))
			in scene.action_feedback.text
		and "%d,%d" % [int(movement_target[0]), int(movement_target[1])]
			not in scene.action_feedback.text,
		"移动回执必须报告玩家可识别的节点名称，不得退回数字坐标"
	)
	scene._select_movement("mx_phase_jump")
	assert(scene.selected_movement_id == "mx_walk", "数字快捷键不得选中未持有道具的隐藏协议")
	assert(scene.objective_step.text == "协议未就绪", "误按隐藏协议必须说明如何解锁")
	state.inventory.movement_items.append("mx_phase_key")
	scene._refresh_movement_buttons()
	assert(scene.movement_buttons[2].visible, "获得相位钥匙后必须自动显示相位跳跃")
	assert(not scene.movement_buttons[3].visible, "获得相位钥匙不得顺带暴露锚点传送")
	state.inventory.movement_items.erase("mx_phase_key")
	scene._refresh_movement_buttons()
	assert(board_view.is_route_feedback_active(), "地图移动必须显示起点到终点的抵达反馈")
	assert(scene.interaction_panel.visible, "抵达事件节点后必须立即打开事件选择，不得要求无效的二次移动")
	assert(
		"选择方案" in scene.interaction_journey_steps[1].text
		and "返回路线" in scene.interaction_journey_steps[2].text,
		"事件节点必须通过三步轨解释当前决策与返回路线"
	)
	assert(not scene.dossier_enter_button.disabled, "当前事件节点的档案按钮必须保持可操作")
	assert(scene.dossier_enter_button.text.contains("处理当前事件"), "当前事件节点必须显示明确的处理入口")
	scene.interaction_panel.visible = false
	state.board.cells[event_index]["reward_state"] = "claimed"
	scene._refresh_all()
	assert(
		scene.reachable_route_count == board_view.reachable_coord_keys.size(),
		"地图可执行路线总数必须与棋盘可点击节点一致"
	)
	assert(
		scene.focus_route_coords.size() == mini(scene.FOCUS_ROUTE_LIMIT, scene.reachable_route_count),
		"地图必须把可执行路线压缩为最多三个重点候选"
	)
	assert(
		board_view.focus_reachable_coord_keys.size() == scene.focus_route_coords.size(),
		"棋盘重点高亮必须与流程层候选清单一致"
	)
	if scene.reachable_route_count > scene.FOCUS_ROUTE_LIMIT:
		assert(
			scene.objective_title.text.begins_with("选择路线：")
			and "A" in scene.objective_title.text
			and "B" in scene.objective_title.text
			and "C" in scene.objective_title.text,
			"首次移动后必须先说明地图A—C候选的取舍角色"
		)
		assert(
			scene.objective_detail.text.contains("细橙仍可选"),
			"降级显示的合法节点必须明确保持可选，不能伪装成禁用"
		)
		assert(
			scene.dossier_route_comparison.text.contains("其余%d条仍可选" % (
				scene.reachable_route_count - scene.FOCUS_ROUTE_LIMIT
			)),
			"等待态档案必须公开重点候选与完整选择的数量关系"
		)
	scene._preview_target(movement_target)
	assert(scene.dossier_enter_button.text == "查看事件记录", "已处理事件必须切换为记录语义")
	assert("已经处理并归档" in scene.dossier_section.text, "已处理事件档案不得继续声称尚未处理")
	assert(not scene.node_action_button.visible, "已处理事件不得继续占用当前主任务入口")
	assert(scene.objective_step.text == "步骤 1/2", "已处理事件后必须重新引导下一段路线")
	state.board.cells[event_index]["node_type"] = "loot"
	state.board.cells[event_index]["reward_state"] = "claimed"
	scene._refresh_all()
	scene._preview_target(movement_target)
	assert(
		scene.dossier_enter_button.text == "查看回收记录",
		"已结算物资节点必须明确这是可选记录，不得伪装成未完成行动"
	)
	assert(not scene.node_action_button.visible, "已结算物资节点不得继续占用当前主任务入口")
	assert(scene.objective_step.text == "步骤 1/2", "查看回收记录不得阻止下一段路线指引")
	state.board.cells[event_index]["node_type"] = "safe_house"
	state.board.cells[event_index]["reward_state"] = "available"
	state.player["coord"] = movement_target.duplicate()
	state.player["hp"] = 40
	state.player["action_points"] = int(state.player.get("max_action_points", 18))
	state.player["overload_stacks"] = 0
	state.hunt["deployment_progress"] = 0
	state.inventory["cargo_items"] = []
	scene._refresh_all()
	var safe_house_tick_before := int(state.world_tick)
	scene._show_safe_house_actions(state.board.cells[event_index])
	# 容器在下一帧结算主题边框与三列按钮的最小尺寸。
	await get_tree().process_frame
	await get_tree().process_frame
	var safe_house_heal_index := -1
	for interaction_index in scene.interaction_actions.size():
		if str(scene.interaction_actions[interaction_index].get("action", "")) == "heal":
			safe_house_heal_index = interaction_index
			break
	assert(safe_house_heal_index >= 0, "可用安全屋必须提供修复生命选项")
	assert(scene.interaction_context.text == "节点服务 / 安全屋", "安全屋行动档案必须固定显示节点类别")
	assert("不推进 Tick" in scene.interaction_timing.text, "安全屋行动档案首屏必须公开 Tick 规则")
	assert(scene.interaction_actions_grid.columns == 3, "安全屋三项互斥服务必须同屏横向比较")
	assert(scene.interaction_panel.size.y <= 450.0, "安全屋三步轨高度不得超过450px，实际：%s" % scene.interaction_panel.size.y)
	assert(
		"选择服务" in scene.interaction_journey_steps[1].text
		and "返回路线" in scene.interaction_journey_steps[2].text,
		"安全屋必须通过三步轨解释互斥服务与返回路线"
	)
	assert("40 → 58 / 72" in scene.interaction_buttons[safe_house_heal_index].text, "安全屋服务必须预览生命结算前后值")
	assert(scene.interaction_buttons[1].disabled, "满 AP 且无过载时不得允许浪费安全屋充能")
	assert(scene.interaction_buttons[2].disabled, "部署进度为0时不得允许浪费安全屋干扰")
	scene._select_interaction(safe_house_heal_index)
	assert(int(state.player.get("hp", 0)) == 58, "安全屋修复生命必须立即生效")
	assert(int(state.world_tick) == safe_house_tick_before, "安全屋服务回执不得额外推进地图 Tick")
	assert(
		scene.objective_step.text == "节点回执"
		and "修复生命 18" in scene.objective_title.text
		and "地图 Tick 未推进" in scene.objective_detail.text
		and "选择一个橙色发光节点" in scene.objective_detail.text,
		"安全屋服务完成后必须确认收益、Tick 规则与下一步"
	)
	assert(not scene.node_action_button.visible, "无装备可管理的已耗尽安全屋必须退出当前主任务")
	if scene.tutorial_panel.visible:
		scene._close_tutorial()
	scene._cancel_objective_feedback()
	state.board.cells[event_index]["node_type"] = "merchant"
	state.inventory["local_gold"] = 20
	scene._show_shop()
	assert(scene.interaction_context.text == "物资交易 / 游商终端", "商店行动档案必须固定显示交易类别")
	assert(scene.interaction_timing.text == "金币 20 · 不推进 Tick", "商店首屏必须同时显示余额与 Tick 规则")
	assert(scene.interaction_actions_grid.columns == 3, "六项商店库存必须形成三列两行")
	assert(
		"浏览购买" in scene.interaction_journey_steps[1].text
		and "离开终端" in scene.interaction_journey_steps[2].text,
		"商店必须通过三步轨解释连续购买与离开动作"
	)
	var affordable_shop_actions := 0
	var unaffordable_shop_actions := 0
	for shop_button in scene.interaction_buttons:
		if not shop_button.visible:
			continue
		if shop_button.disabled:
			unaffordable_shop_actions += 1
			assert("还差" in shop_button.text, "金币不足商品必须直接显示差额")
		else:
			affordable_shop_actions += 1
	assert(affordable_shop_actions > 0 and unaffordable_shop_actions > 0, "低余额商店必须区分可买与不可买商品")
	scene._close_interaction()
	state.inventory["pending_reward_choices"] = {
		"source_id": "focus-trap-reward",
		"source_kind": "battle",
		"coord": state.player.get("coord", []).duplicate(),
		"choices": [
			{"id": "focus-gold-1", "kind": "gold", "name": "代币一", "value": 4},
			{"id": "focus-gold-2", "kind": "gold", "name": "代币二", "value": 5},
			{"id": "focus-gold-3", "kind": "gold", "name": "代币三", "value": 6},
		],
	}
	scene._show_reward_choices()
	assert(
		"必选" in scene.interaction_journey_steps[1].text
		and "自动回图" in scene.interaction_journey_steps[2].text,
		"强制奖励必须通过三步轨解释必选规则与完成去向"
	)
	for raw_reward_button in scene.interaction_buttons.slice(0, 3):
		var reward_button := raw_reward_button as Button
		assert(
			reward_button.focus_neighbor_bottom != scene.interaction_close_button.get_path(),
			"强制奖励焦点不得落入不可见关闭按钮"
		)
	scene._close_interaction()
	state.inventory["pending_reward_choices"] = {}
	var start_coords: Array[Array] = state.board.get_coords_by_node_type("start")
	assert(start_coords.size() == 1, "地图状态必须保留唯一投放点")
	var start_coord: Array = start_coords[0].duplicate()
	state.player["coord"] = start_coord
	scene._refresh_all()
	scene._preview_target(start_coord)
	assert(scene.dossier_enter_button.disabled, "已完成投放点不得伪装成可重复操作")
	assert(scene.dossier_enter_button.text == "投放完成 · 选择下一步", "当前位置不得错误显示为当前不可达")
	assert(
		scene._current_node_action_text("teleport", {"reward_state": "available"})
		== "使用跃迁（+1 Tick）",
		"跃迁主操作必须直接公开世界推进成本"
	)
	assert(
		"不推进 Tick" in scene._current_node_action_text("merchant", {"reward_state": "available"}),
		"商店主操作必须直接公开浏览不推进世界"
	)
	assert(
		scene._current_node_action_text("safe_house", {"reward_state": "claimed"}) == "管理安全屋",
		"已使用安全屋仍可管理装备，不得伪装成待领取服务"
	)
	state.player["coord"] = movement_target.duplicate()
	state.inventory["pending_node_reward"] = {
		"coord": movement_target.duplicate(),
		"reward": {"name": "溢出样本", "value": 18, "slots": 1},
	}
	scene._refresh_all()
	scene._preview_target(movement_target)
	assert(scene.dossier_enter_button.text == "处理待装货物", "待装货物必须恢复强制动作语义")
	assert(scene.node_action_button.visible, "待装货物必须占用当前主任务入口")
	assert(scene.objective_step.text == "必须处理", "待装货物必须阻止玩家误以为可以继续移动")
	state.inventory["pending_node_reward"] = {}
	state.world_tick = 8
	var revealed_sites: Dictionary = ExtractionSystemScript.refresh_sites(state)
	assert(not revealed_sites.get("revealed", []).is_empty(), "Tick 8必须开放稳定撤离点")
	scene._refresh_all()
	assert(
		scene.mission_stage_numbers[0].text.begins_with("✓")
		and scene.mission_stage_numbers[1].text.begins_with("●")
		and scene.mission_stage_titles[1].text.contains("抵达撤离点")
		and scene.mission_stage_details[1].text.contains("最近")
		and scene._last_macro_goal_stage == 2,
		"出口开放后阶段轨必须把第一段标为完成，并把当前目标推进到撤离点"
	)
	var revealed_site: Dictionary = {}
	for site in state.extraction.get("sites", []):
		if str(site.get("status", "hidden")) == "revealed":
			revealed_site = (site as Dictionary).duplicate(true)
			break
	assert(not revealed_site.is_empty(), "宏观目标测试必须找到已开放撤离点")
	state.player["coord"] = (revealed_site.get("coord", []) as Array).duplicate()
	scene._refresh_all()
	assert(scene.dossier_enter_button.text == "启动稳定撤离", "抵达出口后右侧主按钮必须直接说明启动撤离")
	assert(not scene.node_action_button.visible, "撤离节点不得在底栏复制第二个主按钮")
	assert(
		scene.objective_step.text == "主线 2/3"
		and scene.objective_detail.text.contains("右侧主按钮"),
		"抵达出口后中央目标必须指向唯一的右侧操作"
	)
	var started_extraction: Dictionary = ExtractionSystemScript.begin(
		state,
		str(revealed_site.get("id", ""))
	)
	assert(bool(started_extraction.get("started", false)), "抵达撤离点后必须能启动撤离")
	scene._refresh_all()
	assert(
		scene.mission_stage_numbers[1].text.begins_with("✓")
		and scene.mission_stage_numbers[2].text.begins_with("●")
		and scene.mission_stage_titles[2].text.contains("坚守并确认带出")
		and scene.mission_stage_details[2].text.contains("剩2 Tick"),
		"撤离启动后阶段轨必须进入最后阶段并显示剩余等待Tick"
	)
	assert(scene.dossier_enter_button.text == "继续撤离（剩2 Tick）", "坚守阶段右侧主按钮必须显示当前等待成本")
	assert(not scene.node_action_button.visible, "坚守阶段底栏不得出现重复撤离按钮")
	assert(
		scene.objective_title.text == "继续撤离（剩2 Tick）"
		and scene.objective_detail.text.contains("敌方棋子也会行动"),
		"坚守阶段必须在确认前公开世界推进后果"
	)
	state.extraction["status"] = "awaiting_confirmation"
	state.extraction["remaining_ticks"] = 0
	for site_index in state.extraction.get("sites", []).size():
		if str(state.extraction.sites[site_index].get("id", "")) == str(revealed_site.get("id", "")):
			state.extraction.sites[site_index]["status"] = "awaiting_confirmation"
	scene._refresh_all()
	assert(
		scene.mission_stage_details[2].text.contains("倒计时完成")
		and scene.mission_stage_details[2].text.contains("右侧确认"),
		"撤离倒计时完成后宏观目标必须明确最后一次确认，而不是自动结束"
	)
	assert(scene.dossier_enter_button.text == "确认带出货物", "倒计时结束后右侧主按钮必须切换为最终确认")
	assert(not scene.node_action_button.visible, "最终确认阶段底栏不得重复主操作")
	assert(
		scene.objective_step.text == "最后确认"
		and scene.objective_detail.text.contains("结束本局"),
		"最终确认必须明确退出后果，并保留继续深入选项"
	)
	var upgrade_deck: Array = state.inventory.get("deck", [])
	assert(not upgrade_deck.is_empty(), "局内成长界面测试必须存在可强化卡牌")
	state.player["run_level"] = 2
	state.progression["queued_level_ups"] = 1
	state.progression["pending_choices"] = [
		{
			"id": "card:0:ui_flow",
			"type": "card_upgrade",
			"deck_index": 0,
			"name": "升级测试卡牌",
			"description": "卡牌效果获得显式强化。",
		},
		{
			"id": "growth:max_hp:ui_flow",
			"type": "growth",
			"growth_id": "max_hp",
			"name": "缓存扩容",
			"description": "最大生命+3并回复3点。",
		},
		{
			"id": "growth:reveal:ui_flow",
			"type": "growth",
			"growth_id": "reveal",
			"name": "拓扑扫描",
			"description": "揭示当前位置周围2格。",
		},
	]
	var upgrade_tick_before := int(state.world_tick)
	var max_hp_before_upgrade := int(state.player.get("max_hp", 0))
	scene._show_pending_upgrade()
	assert(scene.upgrade_panel.visible and scene.interaction_scrim.visible, "强制成长必须以遮罩模态显示")
	assert(scene.upgrade_context.text.contains("强制三选一"), "成长面板必须解释当前强制规则")
	assert(scene.upgrade_timing.text.contains("+0 Tick"), "成长面板必须预先公开时间成本")
	assert(
		get_viewport().gui_get_focus_owner() == scene.upgrade_buttons[0]
		and scene.upgrade_buttons[2].focus_neighbor_bottom == scene.upgrade_buttons[2].get_path(),
		"强制成长焦点必须落在选项内且不能逃到背景地图"
	)
	var cancel_upgrade := InputEventAction.new()
	cancel_upgrade.action = "ui_cancel"
	cancel_upgrade.pressed = true
	scene._unhandled_input(cancel_upgrade)
	assert(scene.upgrade_panel.visible, "强制成长不得用取消键跳过")
	scene._select_upgrade(1)
	assert(int(state.player.get("max_hp", 0)) == max_hp_before_upgrade + 3, "选择成长后必须立即应用真实效果")
	assert(int(state.world_tick) == upgrade_tick_before, "选择局内成长不得推进世界Tick")
	assert(not scene.upgrade_panel.visible and not scene.interaction_scrim.visible, "成长结算后必须关闭模态并恢复地图")
	assert(
		scene.objective_step.text == "升级回执"
		and scene.objective_title.text.contains("缓存扩容")
		and scene.objective_detail.text.contains("选择橙色发光节点"),
		"成长结算后必须明确已获得内容和下一步地图行动"
	)
	assert(get_viewport().gui_get_focus_owner() == board_view, "成长结算后键盘焦点必须返回固定地图节点")
	scene.queue_free()
	await get_tree().process_frame
	GameState.extraction_run_state = previous_state
	GameState.extraction_save_enabled = previous_save_enabled


func _test_extraction_layout_seed_coverage(reference_size: Vector2) -> void:
	var probe := ExtractionBoardView.new()
	var layout_sizes: Array[Vector2] = [
		reference_size,
		Vector2(
			clampf(reference_size.x, 720.0, 900.0),
			clampf(reference_size.y, 480.0, 560.0)
		),
	]
	var layout_seeds := [
		11, 29, 47, 83, 131, 197, 257, 389, 521, 677, 811, 977,
		1201, 1597, 2027, 4093, 8191, 12289, 32749, 65521, 92727, 190081, 524287, 9272701,
	]
	var minimum_entity_token_spacing := INF
	var nearest_entity_pair := ""
	for layout_size in layout_sizes:
		probe.size = layout_size
		for layout_seed in layout_seeds:
			var layout_state: Variant = ExtractionRunStateScript.create(
				int(layout_seed),
				0,
				"pity",
				"mx_contract_samples",
				"layout-%d" % int(layout_seed)
			)
			var generation: Dictionary = ExtractionBoardGeneratorScript.generate_into_state(
				layout_state,
				Config.map_templates
			)
			assert(bool(generation.get("valid", false)), "布局覆盖种子生成失败：%d" % int(layout_seed))
			var initial_deployment: Dictionary = ExtractionDeploymentDirectorScript.seed_initial_entities(
				layout_state,
				Config.enemies
			)
			assert(int(initial_deployment.get("spawned", 0)) == 5, "布局种子必须真实部署5只敌方棋子")
			probe.set_snapshot(layout_state.board, layout_state.player.get("coord", []), 0)
			probe._refresh_displayed_coord_keys()
			assert(
				probe.displayed_coord_keys.size() >= 24
				and probe.displayed_coord_keys.size() <= 44,
				"布局种子%d必须保持24—44个首屏决策节点" % int(layout_seed)
			)
			for entity in layout_state.board.entities:
				var entity_coord: Array = entity.get("coord", [])
				var entity_position: Vector2 = probe._entity_token_position(entity_coord)
				assert(
					entity_position.distance_to(probe._coord_to_position(entity_coord)) >= 30.0,
					"布局种子%d的敌方棋子不得压住脚下固定节点" % int(layout_seed)
				)
				assert(
					entity_position.distance_to(
						probe._coord_to_position(layout_state.player.get("coord", []))
					) >= ExtractionBoardView.ENTITY_PLAYER_MIN_SPACING,
					"布局种子%d的敌方棋子不得贴住玩家标记" % int(layout_seed)
				)
				for other_coord in layout_state.board.get_active_coords():
					if other_coord == entity_coord:
						continue
					var node_clearance := (
						entity_position.distance_to(probe._coord_to_position(other_coord))
						- probe._node_visual_radius(other_coord)
						- ExtractionBoardView.ENTITY_TOKEN_RADIUS
					)
					assert(
						node_clearance >= -0.25,
						"布局种子%d的敌方棋子%s外框不得覆盖其他固定节点：%s / %s，净距 %.2f" % [
							int(layout_seed),
							str(entity.get("id", "")),
							str(entity_coord),
							str(other_coord),
							node_clearance,
						]
					)
			for first_entity_index in layout_state.board.entities.size():
				for second_entity_index in range(first_entity_index + 1, layout_state.board.entities.size()):
					var first_entity_coord: Array = layout_state.board.entities[first_entity_index].get("coord", [])
					var second_entity_coord: Array = layout_state.board.entities[second_entity_index].get("coord", [])
					var token_spacing: float = probe._entity_token_position(first_entity_coord).distance_to(
						probe._entity_token_position(second_entity_coord)
					)
					if token_spacing < minimum_entity_token_spacing:
						minimum_entity_token_spacing = token_spacing
						nearest_entity_pair = "seed%d %.0fx%.0f %s / %s" % [
							int(layout_seed),
							layout_size.x,
							layout_size.y,
							str(first_entity_coord),
							str(second_entity_coord),
						]
			var positions: Array[Vector2] = []
			var active_coords: Array[Array] = layout_state.board.get_active_coords()
			for coord in active_coords:
				positions.append(probe._coord_to_position(coord))
			var bounds := Rect2(positions[0], Vector2.ZERO)
			for position in positions:
				bounds = bounds.expand(position)
			assert(
				bounds.size.x >= layout_size.x * 0.78,
				"布局种子%d在%.0fx%.0f下未铺满横向画布：%.1f" % [
					int(layout_seed),
					layout_size.x,
					layout_size.y,
					bounds.size.x,
				]
			)
			assert(
				bounds.size.y >= layout_size.y * 0.68,
				"布局种子%d在%.0fx%.0f下未铺满纵向画布：%.1f" % [
					int(layout_seed),
					layout_size.x,
					layout_size.y,
					bounds.size.y,
				]
			)
			var projection_center: Vector2 = probe._projection_metrics().get(
				"rect", Rect2()
			).get_center()
			var start_position: Vector2 = probe._coord_to_position(
				layout_state.player.get("coord", [])
			)
			assert(
				absf(start_position.x - projection_center.x) <= layout_size.x * 0.08
					and absf(start_position.y - projection_center.y) <= layout_size.y * 0.1,
				"布局种子%d必须把投放点稳定放在行动画布中央" % int(layout_seed)
			)
			var visual_edges: Array[Dictionary] = []
			var visual_edge_keys := {}
			for coord in active_coords:
				var coord_key: String = layout_state.board.coord_key(coord)
				if not probe.displayed_coord_keys.has(coord_key):
					continue
				var visual_neighbors: Array[Array] = probe._visual_neighbor_coords(coord)
				assert(
					not visual_neighbors.is_empty(),
					"布局种子%d的可见节点%s不得成为视觉孤岛" % [
						int(layout_seed),
						str(coord),
					]
				)
				for neighbor in visual_neighbors:
					var pair := [coord_key, layout_state.board.coord_key(neighbor)]
					pair.sort()
					var edge_key := "%s>%s" % pair
					if visual_edge_keys.has(edge_key):
						continue
					visual_edge_keys[edge_key] = true
					var edge_start: Vector2 = probe._coord_to_position(coord)
					var edge_finish: Vector2 = probe._coord_to_position(neighbor)
					assert(
						edge_start.distance_to(edge_finish) <= layout_size.length() * 0.34,
						"布局种子%d出现跨越半张地图的视觉链路：%s" % [
							int(layout_seed),
							edge_key,
						]
					)
					visual_edges.append({
						"keys": pair,
						"start": edge_start,
						"finish": edge_finish,
					})
			var crossing_count := 0
			for first_edge_index in visual_edges.size():
				for second_edge_index in range(first_edge_index + 1, visual_edges.size()):
					var first_edge: Dictionary = visual_edges[first_edge_index]
					var second_edge: Dictionary = visual_edges[second_edge_index]
					var first_keys: Array = first_edge.get("keys", [])
					var second_keys: Array = second_edge.get("keys", [])
					if first_keys.any(func(key): return key in second_keys):
						continue
					if _segments_cross_strict(
						first_edge.get("start", Vector2.ZERO),
						first_edge.get("finish", Vector2.ZERO),
						second_edge.get("start", Vector2.ZERO),
						second_edge.get("finish", Vector2.ZERO)
					):
						crossing_count += 1
			assert(
				crossing_count <= 6,
				"布局种子%d的视觉链路交叉过多：%d" % [int(layout_seed), crossing_count]
			)
			var minimum_spacing := INF
			var nearest_pair := ""
			for first_index in positions.size():
				for second_index in range(first_index + 1, positions.size()):
					var spacing := positions[first_index].distance_to(positions[second_index])
					if spacing < minimum_spacing:
						minimum_spacing = spacing
						nearest_pair = "%s@%s / %s@%s" % [
							str(active_coords[first_index]),
							str(positions[first_index]),
							str(active_coords[second_index]),
							str(positions[second_index]),
						]
			assert(
				minimum_spacing >= 23.8,
				"布局种子%d在%.0fx%.0f下节点堆叠，最小间距%.2f，最近%s" % [
					int(layout_seed),
					layout_size.x,
					layout_size.y,
					minimum_spacing,
					nearest_pair,
				]
			)
	var motion_state: Variant = ExtractionRunStateScript.create(
		524287,
		0,
		"pity",
		"mx_contract_samples",
		"token-motion"
	)
	ExtractionBoardGeneratorScript.generate_into_state(motion_state, Config.map_templates)
	ExtractionDeploymentDirectorScript.seed_initial_entities(motion_state, Config.enemies)
	probe.size = reference_size
	probe.set_snapshot(motion_state.board, motion_state.player.get("coord", []), 0)
	var entity_coords_before := {}
	for entity in motion_state.board.entities:
		var entity_id := str(entity.get("id", ""))
		entity_coords_before[entity_id] = (entity.get("coord", []) as Array).duplicate()
		probe._entity_token_position(entity.get("coord", []))
	var entity_slots_before: Dictionary = probe._entity_token_slot_memory.duplicate()
	motion_state.world_tick = 1
	ExtractionMapAIControllerScript.resolve_world_tick(
		motion_state,
		Config.enemies,
		Config.movement_patterns
	)
	probe.set_snapshot(motion_state.board, motion_state.player.get("coord", []), 1)
	for entity in motion_state.board.entities:
		probe._entity_token_position(entity.get("coord", []))
	var stationary_entities := 0
	for entity in motion_state.board.entities:
		var entity_id := str(entity.get("id", ""))
		if entity_coords_before.get(entity_id, []) != entity.get("coord", []):
			continue
		stationary_entities += 1
		assert(
			int(probe._entity_token_slot_memory.get(entity_id, -1))
				== int(entity_slots_before.get(entity_id, -2)),
			"未行动的敌方棋子不得在世界 Tick 后绕着固定节点跳位：%s" % entity_id
		)
	assert(stationary_entities >= 1, "棋子稳定性测试必须覆盖至少一只未行动敌人")
	var spacing_benchmark_started := Time.get_ticks_usec()
	var benchmark_coord: Array = motion_state.board.entities[0].get("coord", [])
	for _benchmark_index in 200:
		probe._entity_token_position_cache.clear()
		probe._entity_token_position(benchmark_coord)
	var spacing_benchmark_ms := float(
		Time.get_ticks_usec() - spacing_benchmark_started
	) / 1000.0
	assert(
		spacing_benchmark_ms < 500.0,
		"敌方棋子协同排布200次必须低于500ms，实际 %.2fms" % spacing_benchmark_ms
	)
	print("TEST: 地图敌方棋子最小中心间距 %.2f，最近 %s" % [minimum_entity_token_spacing, nearest_entity_pair])
	print("TEST: 敌方棋子协同排布200次 %.2fms" % spacing_benchmark_ms)
	assert(
		minimum_entity_token_spacing >= ExtractionBoardView.ENTITY_TOKEN_MIN_SPACING,
		"多种子敌方棋子标记不得堆叠，最小间距 %.2f，最近 %s" % [
			minimum_entity_token_spacing,
			nearest_entity_pair,
		]
	)
	probe.free()


func _segments_cross_strict(
	first_start: Vector2,
	first_finish: Vector2,
	second_start: Vector2,
	second_finish: Vector2
) -> bool:
	var first_side_a := (first_finish - first_start).cross(second_start - first_start)
	var first_side_b := (first_finish - first_start).cross(second_finish - first_start)
	var second_side_a := (second_finish - second_start).cross(first_start - second_start)
	var second_side_b := (second_finish - second_start).cross(first_finish - second_start)
	return first_side_a * first_side_b < -0.01 and second_side_a * second_side_b < -0.01


func _test_main_menu_entry() -> void:
	var previous_extraction_save_enabled := GameState.extraction_save_enabled
	var previous_run_save_enabled := GameState.run_save_enabled
	GameState.extraction_save_enabled = false
	GameState.run_save_enabled = false
	var packed_scene := load("res://src/ui/screens/menu.tscn") as PackedScene
	var scene := packed_scene.instantiate()
	add_child(scene)
	await get_tree().process_frame
	var start_button := scene.get_node("MenuSidebar/Margin/VBox/StartButton") as Button
	var resume_button := scene.get_node("MenuSidebar/Margin/VBox/ResumeButton") as Button
	var background := scene.get_node("PixelBackground") as SceneBackground
	var mimo_figure := scene.get_node("MimoFigure") as TextureRect
	assert(ProjectSettings.get_setting("application/config/name") == "模因远征", "桌面窗口标题不得继续使用旧校园游戏名")
	assert(
		ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items"
		and ProjectSettings.get_setting("display/window/stretch/aspect") == "expand",
		"PC界面必须扩展到16:10、4:3与超宽视口，不得继续缩成带黑边的16:9画布"
	)
	assert(background.use_linear_filter, "高清首页背景必须使用线性采样")
	assert(mimo_figure.texture.resource_path.ends_with("paper/paper_mimo.png"), "首页必须使用高清完整角色立绘")
	assert(mimo_figure.texture.get_height() >= 1500, "首页角色立绘高度必须达到高清源规格")
	assert(mimo_figure.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR, "首页角色立绘不得使用最近邻放大")
	assert(start_button.text.contains("开始模因远征"), "主入口必须始终开启新远征整备")
	assert(
		str(scene.get_node("MenuSidebar/Margin/VBox/MetaGoldLabel").tooltip_text).contains("回收信用"),
		"主页资源栏必须展示模因远征信用与样本"
	)
	assert(not resume_button.visible, "没有远征存档时不得显示继续入口")
	assert(start_button.pressed.get_connections().size() == 1, "新远征入口必须只绑定一次")
	assert(resume_button.pressed.get_connections().size() == 1, "继续入口必须与新远征入口分离")
	scene.queue_free()
	await get_tree().process_frame
	GameState.extraction_save_enabled = previous_extraction_save_enabled
	GameState.run_save_enabled = previous_run_save_enabled


func _test_extraction_enemy_contract() -> void:
	var extraction_enemies: Array[Resource] = []
	for enemy in Config.enemies.values():
		if str(enemy.id).begins_with("mx_"):
			extraction_enemies.append(enemy)
	assert(extraction_enemies.size() == 9, "模因远征必须加载6普通、2精英和1Boss")
	var type_counts := {"normal": 0, "elite": 0, "boss": 0}
	var behaviors := {}
	for enemy in extraction_enemies:
		type_counts[str(enemy.enemy_type)] = int(type_counts.get(str(enemy.enemy_type), 0)) + 1
		behaviors[str(enemy.map_behavior)] = true
		assert(Config.movement_patterns.has(str(enemy.movement_pattern_id)), "敌人步法引用无效：%s" % enemy.id)
		assert(Config.loot_tables.has(str(enemy.loot_table_id)), "敌人掉落表引用无效：%s" % enemy.id)
		assert(int(enemy.run_xp) > 0 and int(enemy.move_interval) >= 1, "敌人地图参数不完整：%s" % enemy.id)
	assert(type_counts == {"normal": 6, "elite": 2, "boss": 1}, "模因远征敌人类型数量错误")
	assert(behaviors.keys().all(func(behavior): return behavior in ["guard", "chase", "patrol", "loot"]), "地图行为存在未登记类型")
	for required_behavior in ["guard", "chase", "patrol", "loot"]:
		assert(behaviors.has(required_behavior), "缺少地图行为：%s" % required_behavior)


func _test_extraction_map_ai_and_deployment() -> void:
	var generated: Variant = ExtractionRunStateScript.create(31991, 0, "pity", "", "ai-generated")
	ExtractionBoardGeneratorScript.generate_into_state(generated, Config.map_templates, "mx_double_ring")
	var initial: Dictionary = ExtractionDeploymentDirectorScript.seed_initial_entities(generated, Config.enemies)
	assert(int(initial.get("spawned", 0)) == 5, "初始地图应公平部署5只代表怪")
	assert(generated.board.entities.size() == 5, "初始部署实体数量错误")
	var turn_orders := {}
	for entity in generated.board.entities:
		turn_orders[int(entity.get("turn_order", -1))] = true
		assert(
			_extraction_test_distance(entity.get("coord", []), generated.player.get("coord", [])) > 2,
			"初始怪不得贴脸生成"
		)
		var cell: Dictionary = generated.board.get_cell(entity.get("coord", []))
		assert(str(cell.get("node_type", "")) not in ["start", "exit_candidate", "boss"], "初始怪不得封死关键锚点")
		assert("macro_route" in cell.get("terrain_tags", []), "初始敌人必须落在可读宏观航路上")
	assert(turn_orders.size() == 5, "每个地图实体必须拥有唯一持久化turn_order")
	ExtractionMapAIControllerScript.refresh_ghost_previews(generated, Config.enemies, Config.movement_patterns)
	var restored: Variant = ExtractionRunStateScript.from_dict(generated.to_dict())
	assert(restored != null and restored.board.entities == generated.board.entities, "保存恢复后敌人位置、顺序和预告必须一致")

	var forecast_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(forecast_state, "forecast-hound", "mx_cache_hound", [4, 2], 0)
	var forecast_snapshot: Dictionary = forecast_state.to_dict()
	var forecast_walk: Dictionary = Config.get_catalog_entry("movement", "mx_walk")
	var forecast: Dictionary = ExtractionWorldTurnResolverScript.preview_action_consequences(
		forecast_state,
		forecast_walk,
		[2, 2],
		"",
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(forecast.get("valid", false)), "合法移动必须能预演完整世界响应")
	assert(
		int(forecast.get("acted_count", 0)) == 1
		and int(forecast.get("moved_count", 0)) == 1
		and int(forecast.get("approaching_count", 0)) == 1
		and int(forecast.get("nearest_distance", -1)) == 1,
		"移动前必须准确公开已知敌人的行动、逼近与最近距离"
	)
	assert(forecast_state.to_dict() == forecast_snapshot, "世界响应预演不得改动真实一局状态")
	var forecast_actual: Dictionary = ExtractionWorldTurnResolverScript.resolve_action(
		forecast_state,
		forecast_walk,
		[2, 2],
		"",
		Config.enemies,
		Config.movement_patterns
	)
	assert(
		forecast.get("known_moves", []) == forecast_actual.get("ai", {}).get("moved", []),
		"移动预演必须复用真实AI结算并与实际落点完全一致"
	)
	var forecast_benchmark_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(
		forecast_benchmark_state,
		"benchmark-hound",
		"mx_cache_hound",
		[4, 2],
		0
	)
	var forecast_started := Time.get_ticks_usec()
	for _iteration in 100:
		ExtractionWorldTurnResolverScript.preview_action_consequences(
			forecast_benchmark_state,
			forecast_walk,
			[2, 2],
			"",
			Config.enemies,
			Config.movement_patterns
		)
	var forecast_elapsed_msec := (Time.get_ticks_usec() - forecast_started) / 1000.0
	assert(
		forecast_elapsed_msec < 1500.0,
		"100次世界响应预演必须在1500ms内完成，实际 %.2fms" % forecast_elapsed_msec
	)
	print("TEST: 地图世界响应预演100次 %.2fms" % forecast_elapsed_msec)

	var contact_forecast_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(contact_forecast_state, "contact-hound", "mx_cache_hound", [3, 2], 0)
	var contact_snapshot: Dictionary = contact_forecast_state.to_dict()
	var contact_forecast: Dictionary = ExtractionWorldTurnResolverScript.preview_action_consequences(
		contact_forecast_state,
		forecast_walk,
		[2, 2],
		"",
		Config.enemies,
		Config.movement_patterns
	)
	assert(
		bool(contact_forecast.get("will_contact", false))
		and bool(contact_forecast.get("contact_known", false))
		and str(contact_forecast.get("contact_entity_id", "")) == "contact-hound"
		and str(contact_forecast.get("threat_level", "")) == "contact",
		"移动后将被已知敌人接触时，确认前必须给出明确接战预告"
	)
	assert(contact_forecast_state.to_dict() == contact_snapshot, "接战预演同样不得污染真实状态")

	var chase_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(chase_state, "hound", "mx_cache_hound", [3, 1], 4)
	chase_state.world_tick = 1
	var chase_first: Dictionary = ExtractionMapAIControllerScript.resolve_world_tick(
		chase_state,
		Config.enemies,
		Config.movement_patterns
	)
	assert(chase_first.acted == ["hound"], "追击怪必须按稳定turn_order行动")
	assert(chase_state.board.entities[0].coord == [2, 1], "仓检犬应向玩家移动一格")
	var repeated_same_tick: Dictionary = ExtractionMapAIControllerScript.resolve_world_tick(
		chase_state,
		Config.enemies,
		Config.movement_patterns
	)
	assert(repeated_same_tick.acted.is_empty(), "同一世界Tick内每个敌人最多行动一次")
	chase_state.world_tick = 2
	var chase_contact: Dictionary = ExtractionMapAIControllerScript.resolve_world_tick(
		chase_state,
		Config.enemies,
		Config.movement_patterns
	)
	assert(chase_contact.encounter.get("contact_type") == "pursued", "怪物追上玩家必须创建被追上接战上下文")
	assert(chase_state.world_tick == 2, "怪物接战不得额外推进地图Tick")

	var guard_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(guard_state, "guard", "mx_vault_guardian", [2, 1], 1)
	guard_state.world_tick = 2
	var guard_contact: Dictionary = ExtractionMapAIControllerScript.resolve_world_tick(
		guard_state,
		Config.enemies,
		Config.movement_patterns
	)
	assert(guard_contact.encounter.get("contact_type") == "guard_intercept", "守卫进入玩家格必须标记守卫拦截")

	var patrol_state: Variant = _make_extraction_ai_state([1, 2])
	_add_extraction_test_entity(patrol_state, "patrol", "mx_patrol_orbit", [5, 1], 2)
	patrol_state.board.entities[0]["patrol_route"] = [[5, 1], [4, 1], [4, 2]]
	patrol_state.world_tick = 1
	ExtractionMapAIControllerScript.resolve_world_tick(patrol_state, Config.enemies, Config.movement_patterns)
	assert(patrol_state.board.entities[0].coord == [4, 1], "巡游体必须沿持久化巡逻路线行动")

	var loot_state: Variant = _make_extraction_ai_state([1, 2])
	_add_extraction_test_entity(loot_state, "scavenger", "mx_resource_scavenger", [4, 1], 3)
	var loot_index: int = loot_state.board.get_cell_index([3, 1])
	loot_state.board.cells[loot_index]["node_type"] = "loot"
	loot_state.board.cells[loot_index]["reward_state"] = "available"
	loot_state.board.cells[loot_index]["payload_id"] = "test_supply"
	loot_state.world_tick = 1
	var steal_result: Dictionary = ExtractionMapAIControllerScript.resolve_world_tick(
		loot_state,
		Config.enemies,
		Config.movement_patterns
	)
	assert(steal_result.stolen.size() == 1, "资源扫荡机抵达物资节点后必须只偷取一次")
	assert(loot_state.board.cells[loot_index].reward_state == "stolen", "被偷物资必须从节点移除")
	assert(not loot_state.board.entities[0].carried_loot.is_empty(), "偷取内容必须附着在地图实体上")

	var deployment_state: Variant = ExtractionRunStateScript.create(8088, 0, "pity", "", "deploy")
	ExtractionBoardGeneratorScript.generate_into_state(deployment_state, Config.map_templates, "mx_double_ring")
	ExtractionDeploymentDirectorScript.seed_initial_entities(deployment_state, Config.enemies)
	deployment_state.hunt["deployment_progress"] = 4
	deployment_state.world_tick = 5
	var warning: Dictionary = ExtractionDeploymentDirectorScript.resolve_tick(deployment_state, Config.enemies)
	assert(warning.warnings.size() == 1, "部署前一Tick必须给出方向与落点预告")
	deployment_state.world_tick = 6
	var deployed: Dictionary = ExtractionDeploymentDirectorScript.resolve_tick(deployment_state, Config.enemies)
	assert(deployed.deployed.size() == 1 and deployment_state.board.entities.size() == 6, "潜伏阶段预算应补到6只普通怪上限")
	var deployed_entity_id := str(deployed.deployed[0])
	var deployed_entity: Dictionary = _find_extraction_test_entity(deployment_state, deployed_entity_id)
	assert(_extraction_test_distance(deployed_entity.coord, deployment_state.player.coord) > 1, "动态部署不得在玩家一格范围内生成")
	assert(ExtractionDeploymentDirectorScript.get_phase_parameters(85) == {"interval": 2, "budget": 6}, "猎杀阶段部署参数错误")


func _test_extraction_encounter_roundtrip() -> void:
	var active_state: Variant = _make_extraction_ai_state([1, 1])
	var contested_safe_house_index: int = active_state.board.get_cell_index([2, 1])
	assert(contested_safe_house_index >= 0, "追猎接战测试必须存在目标安全屋节点")
	active_state.board.cells[contested_safe_house_index]["node_type"] = "safe_house"
	active_state.board.cells[contested_safe_house_index]["reward_state"] = "available"
	_add_extraction_test_entity(active_state, "active-target", "mx_cache_hound", [2, 1], 0)
	active_state.inventory["movement_items"] = []
	var walk: Dictionary = Config.get_catalog_entry("movement", "mx_walk")
	var active_result: Dictionary = ExtractionWorldTurnResolverScript.resolve_action(
		active_state,
		walk,
		[2, 1],
		"",
		Config.enemies,
		Config.movement_patterns
	)
	assert(active_result.encounter.get("contact_type") == "active_engage", "玩家进入敌人格必须标记主动接战")
	assert(active_state.world_tick == 1, "主动接战移动只推进一次地图Tick")
	var context: Variant = EncounterContextScript.from_dict(active_state.encounter)
	assert(context != null and context.to_dict() == active_state.encounter, "EncounterContext必须无损序列化")
	var battle_result: Variant = ExtractionBattleResultScript.create(
		context,
		Config.enemies["mx_cache_hound"],
		true,
		61
	)
	var restored_result: Variant = ExtractionBattleResultScript.from_dict(battle_result.to_dict())
	assert(restored_result != null and restored_result.to_dict() == battle_result.to_dict(), "BattleResult必须无损序列化")
	var tick_before_result: int = int(active_state.world_tick)
	var first_apply: Dictionary = ExtractionEncounterBridgeScript.apply_battle_result(active_state, battle_result)
	assert(bool(first_apply.get("applied", false)), "胜利结果必须成功写回地图")
	assert(active_state.board.entities.is_empty(), "胜利后必须移除对应地图实体")
	assert(active_state.defeated_entity_ids == ["active-target"], "击败实体只能登记一次")
	assert(int(active_state.player.get("run_xp", 0)) == 12, "胜利应发放敌人的局内经验")
	assert(not active_state.inventory.pending_reward_choices.is_empty(), "击杀敌人必须生成可选择奖励")
	assert(active_state.world_tick == tick_before_result, "战斗返回不得重复推进世界Tick")
	var repeated_apply: Dictionary = ExtractionEncounterBridgeScript.apply_battle_result(active_state, battle_result)
	assert(bool(repeated_apply.get("already_applied", false)), "同一BattleResult必须幂等拒绝重复结算")
	assert(int(active_state.player.get("run_xp", 0)) == 12 and active_state.inventory.pending_loot.size() == 1, "经验与掉落职责不得重复发放")
	var battle_choices: Array = active_state.inventory.pending_reward_choices.get("choices", [])
	assert(battle_choices.size() == 3, "击杀奖励必须提供三选一")
	var battle_claim := ExtractionNodeEconomyScript.claim_reward_choice(
		active_state,
		str(battle_choices[0].get("id", "")),
		Config.cards,
		Config.equipment,
		Config.pets
	)
	assert(bool(battle_claim.get("claimed", false)), "击杀奖励选项必须可领取")
	assert(
		str(active_state.board.cells[contested_safe_house_index].get("reward_state", "")) == "available",
		"追猎敌人在功能节点接战时，战后奖励不得顺带消耗安全屋服务"
	)
	var settled_restore: Variant = ExtractionRunStateScript.from_dict(active_state.to_dict())
	assert(settled_restore != null and settled_restore.to_dict() == active_state.to_dict(), "战斗结算后的幂等键必须随存档恢复")

	var failed_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(failed_state, "failed-target", "mx_vault_guardian", [2, 1], 0)
	var failed_context_data: Dictionary = ExtractionEncounterBridgeScript.begin_encounter(
		failed_state,
		"failed-target",
		"guard_intercept",
		"enemy_tick"
	)
	var failed_context: Variant = EncounterContextScript.from_dict(failed_context_data)
	var failed_result: Variant = ExtractionBattleResultScript.create(
		failed_context,
		Config.enemies["mx_vault_guardian"],
		false,
		0
	)
	var failed_apply: Dictionary = ExtractionEncounterBridgeScript.apply_battle_result(failed_state, failed_result)
	assert(bool(failed_apply.get("applied", false)) and failed_state.extraction.status == "failed", "战败必须进入带出失败状态")
	assert(failed_state.board.entities.size() == 1, "战败不得错误移除地图敌人或结算掉落")
	assert(not GameState.is_extraction_run_resumable(failed_state), "战败存档不得再显示为可继续远征")

	var previous_world_id := GameState.current_world_id
	var previous_major_id := GameState.player_major_id
	var previous_extraction_state: Variant = GameState.extraction_run_state
	var integrated_state: Variant = _make_extraction_ai_state([1, 1])
	_add_extraction_test_entity(integrated_state, "integrated-target", "mx_cache_hound", [2, 1], 0)
	ExtractionEncounterBridgeScript.begin_encounter(
		integrated_state,
		"integrated-target",
		"active_engage",
		"mx_walk"
	)
	GameState.current_world_id = "meme_extraction"
	GameState.player_major_id = "mimo_extraction"
	GameState.extraction_run_state = integrated_state
	var integrated_apply: Dictionary = GameState.complete_extraction_battle(true, 55)
	assert(bool(integrated_apply.get("applied", false)), "GameState必须把战斗结果接回ExtractionRunState")
	assert(integrated_state.board.entities.is_empty() and int(integrated_state.player.hp) == 55, "GameState战斗往返应同步生命并移除实体")
	assert(integrated_state.world_tick == 0, "GameState接回战斗结果不得推进地图Tick")
	GameState.extraction_run_state = failed_state
	GameState.run_max_hp = 72
	GameState.run_hp = 72
	GameState.run_max_spirit = 100
	GameState.run_spirit = 100
	GameState.deck_card_ids.assign(Config.majors["mimo_extraction"].starter_deck)
	GameState.run_upgraded_card_indices.clear()
	GameState.run_relic_ids.clear()
	GameState.run_potion_ids.clear()
	GameState.permanent_stats.clear()
	GameState.run_meta_effects.clear()
	var extraction_battle := Battle.new(GameState.create_battle_player(), Config.enemies["mx_cache_hound"])
	assert(extraction_battle.get_rule_set_id() == "meme_extraction", "搜打撤战斗必须使用独立规则集")
	assert(not bool(extraction_battle.begin_defense_window().get("enabled", true)), "新模式必须完全排除旧答辩窗口")
	extraction_battle.player.hand = [Config.cards["mx_barrage"]]
	extraction_battle.player.shield = 0
	extraction_battle.set_enemy_intent({"id": "attack", "value": 10, "description": "造成10点伤害。"})
	var extraction_attack_preview := extraction_battle.get_enemy_intent_preview()
	assert(
		is_equal_approx(extraction_battle.get_unanswered_attack_multiplier(), 1.0),
		"搜打撤纯回合制不得继承旧世界的未应对五倍伤害"
	)
	assert(int(extraction_attack_preview.get("hp_loss", -1)) == 10, "搜打撤意图应公开真实的基础生命损失")
	assert("×5" not in extraction_battle.get_turn_guide(), "搜打撤回合引导不得泄漏旧世界的五倍惩罚")
	var extraction_hp_before_attack := extraction_battle.player.hp
	extraction_battle.end_player_turn()
	assert(
		extraction_hp_before_attack - extraction_battle.player.hp == 10,
		"搜打撤未抽到防御牌时只能承受公开伤害，不能被不可解的隐藏倍率击杀"
	)
	var extraction_elite := Battle.new(GameState.create_battle_player(), Config.enemies["mx_red_executor"])
	assert(extraction_elite.get_elite_affix_id().is_empty(), "新模式精英不得继承校园时代词缀")
	assert(extraction_elite.get_elite_affix_text().is_empty(), "新模式战斗界面不得显示旧精英词缀文案")
	var extraction_potion_info := PotionCatalog.get_info("defense_notes")
	assert(extraction_potion_info.name == "信号偏转膜", "新模式必须使用独立药水主题文案")
	var shield_before_potion := extraction_elite.player.shield
	var extraction_potion_message := PotionCatalog.apply("defense_notes", extraction_elite)
	assert(extraction_elite.player.shield == shield_before_potion + 14, "新模式信号偏转膜应提供14点护盾")
	assert("答辩" not in extraction_potion_message, "新模式药水反馈不得泄漏旧答辩文案")
	GameState.current_world_id = previous_world_id
	GameState.player_major_id = previous_major_id
	GameState.extraction_run_state = previous_extraction_state


func _test_extraction_protocol_pressure_and_growth() -> void:
	var previous_world_id := GameState.current_world_id
	var previous_major_id := GameState.player_major_id
	var previous_state: Variant = GameState.extraction_run_state
	var previous_save_enabled := GameState.extraction_save_enabled
	GameState.extraction_save_enabled = false

	var module_cards := {
		"pity": "mx_missed",
		"record": "mx_record",
		"trending": "mx_en_ne",
	}
	for protocol_id in module_cards:
		var started: Variant = GameState.start_extraction_run(
			20260728,
			0,
			str(protocol_id), "", "", 1
		)
		assert(started.inventory.deck.size() == 10, "三协议起始牌组必须保持10张")
		assert(started.inventory.deck.count(module_cards[protocol_id]) == 1, "协议模块牌必须且只能替换一张弹幕")
		assert(started.inventory.deck.count("mx_barrage") == 3, "协议选择不得改变基础牌组规模")
		assert(started.protocol.get("protocol_id") == protocol_id, "协议状态与一局选择必须一致")
		assert(
			started.inventory.movement_items == ["mx_acceleration_ticket"],
			"首局必须只携带一张加速券，不得同时塞入三种高级位移"
		)

	GameState.start_extraction_run(81001, 0, "pity", "", "", 1)
	var pity_battle := _make_extraction_protocol_battle()
	assert(not pity_battle.can_use_active_skill(), "1点开局保底不足以执行概率校准")
	assert(pity_battle.get_active_skill_unavailable_reason() == "还差 1 保底", "概率校准必须返回具体资源缺口")
	pity_battle.player.hand = [Config.cards["mx_missed"]]
	pity_battle.energy = 9
	assert(pity_battle.play_card(0), "垫池协议模块牌应可结算")
	assert(int(pity_battle.get_world_resource_snapshot().get("pity", -1)) == 3, "垫池应以1点开局并获得2点保底")
	assert(pity_battle.can_use_active_skill(), "达到2点保底后概率校准应立即变为可用")
	assert(pity_battle.use_active_skill(), "概率校准可用态必须与真实结算一致")
	assert(not pity_battle.can_use_active_skill(), "每场主动技能使用后必须立即变为不可用")
	assert(pity_battle.get_active_skill_unavailable_reason() == "本场战斗已经使用", "使用后必须返回明确的一次性限制原因")
	GameState.extraction_run_state.protocol["pity"] = 6
	pity_battle.player.hand = [Config.cards["mx_single_pull"]]
	pity_battle.energy = 9
	assert(pity_battle.play_card(0), "满保底随机牌应可结算")
	var pity_snapshot := pity_battle.get_world_resource_snapshot()
	assert(pity_snapshot.get("last_fate_outcome") == "hit" and int(pity_snapshot.get("pity", -1)) == 0, "6点保底必须强制高档并显式清零")

	GameState.start_extraction_run(81002, 0, "record", "", "", 1)
	var record_battle := _make_extraction_protocol_battle()
	assert(not record_battle.can_use_active_skill(), "空脚本槽不得执行脚本")
	assert("先打出【录制】" in record_battle.get_active_skill_unavailable_reason(), "空脚本槽必须说明如何完成录制")
	record_battle.player.hand = [Config.cards["mx_record"], Config.cards["mx_barrage"]]
	record_battle.energy = 9
	assert(record_battle.play_card(0) and record_battle.play_card(0), "录制协议应先武装再记录直接伤害")
	var recorded := record_battle.get_world_resource_snapshot()
	assert(recorded.get("script_label") == "弹幕", "脚本槽必须记录下一张白名单动作")
	assert(record_battle.can_use_active_skill(), "脚本槽非空后执行脚本应立即变为可用")
	var hp_before_replay: int = int(record_battle.enemy.hp)
	assert(record_battle.use_active_skill(), "脚本槽非空时应可执行协议主动")
	assert(int(record_battle.enemy.hp) < hp_before_replay, "60%复演必须产生实际效果")
	assert(int(record_battle.get_world_resource_snapshot().get("translation", -1)) <= 2, "自动复演不得形成无限跨流派触发")

	GameState.start_extraction_run(81003, 0, "trending", "", "", 1)
	var trending_battle := _make_extraction_protocol_battle()
	assert(not trending_battle.can_use_active_skill(), "热度不足时不得引爆话题")
	assert(trending_battle.get_active_skill_unavailable_reason() == "还差 5 热度", "话题引爆必须返回具体热度缺口")
	trending_battle.player.hand = [Config.cards["mx_en_ne"]]
	trending_battle.energy = 9
	assert(trending_battle.play_card(0), "嗯呢协议模块牌应可结算")
	assert(int(trending_battle.get_world_resource_snapshot().get("heat", -1)) == 5, "嗯呢应建立5点热度阈值")
	assert(trending_battle.can_use_active_skill(), "达到5热度后话题引爆应立即变为可用")
	assert(trending_battle.use_active_skill(), "达到5热度后必须可引爆话题")
	assert(int(trending_battle.get_world_resource_snapshot().get("heat", -1)) == 0, "话题引爆必须消费5热度")
	assert(not trending_battle.can_use_active_skill(), "话题引爆使用后必须保持本战不可再次使用")

	var translation_battle := _make_extraction_protocol_battle()
	translation_battle.player.hand = [
		Config.cards["mx_single_pull"],
		Config.cards["mx_record"],
		Config.cards["mx_en_ne"],
	]
	translation_battle.energy = 9
	assert(translation_battle.play_card(0), "命运牌应可作为转译起点")
	assert(translation_battle.play_card(0), "脚本牌应触发第一次跨流派转译")
	assert(translation_battle.play_card(0), "热榜牌应触发第二次跨流派转译")
	assert(int(translation_battle.get_world_resource_snapshot().get("translation", -1)) == 2, "跨流派转译每回合最多触发两次")
	assert(int(translation_battle.player.shield) >= 4, "两次转译应提供至少4点格挡")

	var pressure_state: Variant = ExtractionRunStateScript.create(82001, 0, "pity", "", "pressure")
	pressure_state.player["action_points"] = 0
	var overload_damages: Array[int] = []
	for _index in 4:
		var overload: Dictionary = ExtractionPressureSystemScript.apply_action_cost(pressure_state, 1)
		overload_damages.append(int(overload.get("damage", 0)))
	assert(overload_damages == [3, 4, 5, 6], "过载伤害必须按3/4/5/6…递增")
	assert(int(pressure_state.player.get("overload_stacks", 0)) == 4, "连续过载层数必须保留")
	pressure_state.player["hp"] = mini(
		int(pressure_state.player.max_hp),
		int(pressure_state.player.hp) + 5
	)
	assert(int(pressure_state.player.get("overload_stacks", 0)) == 4, "治疗不得清除过载")
	assert(ExtractionPressureSystemScript.restore_action_points(pressure_state, 1) == 1, "行动补给应恢复行动力")
	assert(int(pressure_state.player.get("overload_stacks", -1)) == 0, "恢复行动力后才可清除过载")

	var phase_expectations := {
		0: "latent", 19: "latent", 20: "alert", 39: "alert",
		40: "search", 59: "search", 60: "siege", 79: "siege",
		80: "kill", 99: "kill", 100: "collapse",
	}
	for hunt_value in phase_expectations:
		assert(
			ExtractionPressureSystemScript.get_hunt_phase(int(hunt_value)).get("id")
			== phase_expectations[hunt_value],
			"全局追猎阶段边界错误：%s" % hunt_value
		)
	var map_scene := load("res://src/ui/screens/extraction_map.tscn") as PackedScene
	var map_view = map_scene.instantiate()
	assert(
		map_view._hunt_escalation_summary(19)
			== "追猎 19% · 潜伏 · 1%后新敌 6→5 Tick/次",
		"潜伏末段必须预告下一档真实部署频率"
	)
	assert(
		map_view._hunt_escalation_summary(39)
			== "追猎 39% · 警觉 · 1%后新敌 5→4 Tick/次",
		"警觉末段必须预告搜捕阶段真实部署频率"
	)
	assert(
		map_view._hunt_escalation_summary(79)
			== "追猎 79% · 围猎 · 1%后新敌 3→2 Tick/次",
		"围猎末段必须预告猎杀阶段真实部署频率"
	)
	assert(
		map_view._hunt_escalation_summary(99)
			== "追猎 99% · 猎杀 · 1%后每Tick出现新敌",
		"猎杀末段必须明确坍缩会每Tick部署"
	)
	assert(
		map_view._hunt_escalation_summary(100)
			== "追猎 100% · 坍缩 · 每Tick出现新敌",
		"坍缩阶段必须直接公开当前部署频率"
	)
	map_view.free()

	var combo_state: Variant = ExtractionRunStateScript.create(82002, 0, "pity", "", "combo")
	var kill_result := ExtractionPressureSystemScript.register_effective_kill(
		combo_state,
		Config.enemies["mx_cache_hound"]
	)
	assert(kill_result.get("combo_after") == 1 and kill_result.get("combo_expire_tick") == 3, "基础续杀窗口必须为3 Tick")
	combo_state.hunt["combo"] = 3
	combo_state.hunt["combo_expire_tick"] = 0
	combo_state.world_tick = 1
	assert(ExtractionPressureSystemScript.advance_combo_decay(combo_state).get("after") == 2, "连猎过期时每Tick只能衰减一层")
	assert(not bool(ExtractionPressureSystemScript.advance_combo_decay(combo_state).get("decayed")), "同一Tick不得重复衰减连猎")
	var trending_state: Variant = ExtractionRunStateScript.create(82003, 0, "trending", "", "trending-combo")
	assert(ExtractionProtocolMapRulesScript.get_combo_window(trending_state) == 4, "嗯呢协议续杀窗口必须比基础多1 Tick")

	var record_map_state: Variant = _make_extraction_ai_state([1, 1])
	record_map_state.protocol_id = "record"
	record_map_state.protocol = MimoProtocolStateScript.create("record")
	var first_item_use := ExtractionProtocolMapRulesScript.should_consume_movement_item(
		record_map_state,
		"mx_phase_key",
		[2, 1]
	)
	var second_item_use := ExtractionProtocolMapRulesScript.should_consume_movement_item(
		record_map_state,
		"mx_phase_key",
		[3, 1]
	)
	assert(not bool(first_item_use.get("consume")) and bool(second_item_use.get("consume")), "录制协议每区只能免除第一次移动道具消耗")
	var pity_map_state: Variant = ExtractionRunStateScript.create(82004, 0, "pity", "", "pity-map")
	assert(ExtractionProtocolMapRulesScript.mark_reward_reroll(pity_map_state, "outer"), "垫池每区应允许一次奖励重抽")
	assert(not ExtractionProtocolMapRulesScript.mark_reward_reroll(pity_map_state, "outer"), "同一区域奖励不得重复重抽")

	var standard_route_xp := 0
	for enemy_id in [
		"mx_vault_guardian", "mx_cache_hound", "mx_jump_hunter",
		"mx_patrol_orbit", "mx_ambush_barrage", "mx_resource_scavenger",
		"mx_nest_master", "mx_red_executor", "mx_zero_maintainer",
	]:
		standard_route_xp += int(Config.enemies[enemy_id].run_xp)
	for seed in range(1, 11):
		var growth_state: Variant = ExtractionRunStateScript.create(seed, 0, "pity", "", "growth-%d" % seed)
		growth_state.inventory["deck"] = Config.majors["mimo_extraction"].starter_deck.duplicate()
		var growth_result := ExtractionRunUpgradeSystemScript.grant_xp(
			growth_state,
			standard_route_xp,
			Config.cards
		)
		assert(int(growth_result.get("level_ups", 0)) >= 5 and int(growth_result.get("level_ups", 0)) <= 8, "标准路线应产生5—8次局内升级")
		var expected_choices: Array = growth_state.progression.pending_choices.duplicate(true)
		var duplicate_state: Variant = ExtractionRunStateScript.create(seed, 0, "pity", "", "growth-copy-%d" % seed)
		duplicate_state.inventory["deck"] = Config.majors["mimo_extraction"].starter_deck.duplicate()
		ExtractionRunUpgradeSystemScript.grant_xp(duplicate_state, standard_route_xp, Config.cards)
		assert(duplicate_state.progression.pending_choices == expected_choices, "同种子成长三选一必须可复现")
		var guard := 0
		while int(growth_state.progression.get("queued_level_ups", 0)) > 0:
			var choices: Array = growth_state.progression.get("pending_choices", [])
			assert(choices.size() == 3 and choices[0].get("type") == "card_upgrade", "每次成长必须提供三选一并至少包含一个显式卡牌升级")
			var choice_index := 0 if guard % 2 == 0 else 1
			var applied := ExtractionRunUpgradeSystemScript.apply_choice(
				growth_state,
				str(choices[choice_index].id),
				Config.cards
			)
			assert(bool(applied.get("applied", false)), "固定种子成长选择必须可结算")
			guard += 1
			assert(guard <= 8, "局内升级队列不得失控")
		assert(int(growth_state.progression.get("upgrade_count", 0)) == int(growth_result.level_ups), "每次升级只能结算一次")
	print("TEST: 10个固定种子协议、追猎与成长模拟通过")

	GameState.current_world_id = previous_world_id
	GameState.player_major_id = previous_major_id
	GameState.extraction_run_state = previous_state
	GameState.extraction_save_enabled = previous_save_enabled


func _test_extraction_node_economy_and_escape() -> void:
	var cargo_state: Variant = ExtractionRunStateScript.create(83001, 0, "pity", "", "cargo-test")
	var sample_reward := {
		"catalog": "samples",
		"content_id": "mx_meme_sample",
		"name": "模因样本",
		"quantity": 1,
		"stack_limit": 3,
		"slots": 1,
		"value": 18,
		"source": "test",
	}
	assert(bool(ExtractionCargoSystemScript.add_reward(cargo_state, sample_reward).added), "第一份样本应进入货物栏")
	assert(bool(ExtractionCargoSystemScript.add_reward(cargo_state, sample_reward).stacked), "同类样本应堆叠")
	assert(ExtractionCargoSystemScript.used_slots(cargo_state) == 1, "堆叠样本只能占一格")
	assert(int(cargo_state.inventory.cargo_items[0].quantity) == 2, "样本堆叠数量错误")
	for index in 5:
		var gear_result := ExtractionCargoSystemScript.add_reward(cargo_state, {
			"catalog": "equipment",
			"content_id": "test_gear_%d" % index,
			"name": "测试装备%d" % index,
			"quantity": 1,
			"stack_limit": 1,
			"slots": 1,
			"value": 40 + index,
			"source": "test",
		})
		assert(bool(gear_result.added), "六格货物栏应能装入第%d件独立货物" % (index + 1))
	assert(ExtractionCargoSystemScript.used_slots(cargo_state) == 6, "货物栏应恰好占满六格")
	var overflow := ExtractionCargoSystemScript.add_reward(cargo_state, {
		"catalog": "equipment",
		"content_id": "test_overflow",
		"name": "溢出装备",
		"slots": 1,
		"value": 99,
	})
	assert(not bool(overflow.added), "满货物栏不得静默吞入新货物")
	var replaced_cargo_id := str(cargo_state.inventory.cargo_items[1].cargo_id)
	var replacement := ExtractionCargoSystemScript.replace_reward(cargo_state, replaced_cargo_id, {
		"catalog": "equipment",
		"content_id": "test_replacement",
		"name": "替换装备",
		"slots": 1,
		"value": 88,
	})
	assert(bool(replacement.replaced), "满货物栏必须支持明确替换")
	assert(ExtractionCargoSystemScript.used_slots(cargo_state) == 6, "替换不能改变占格总数")
	var restored_cargo: Variant = ExtractionRunStateScript.from_dict(cargo_state.to_dict())
	assert(restored_cargo != null and restored_cargo.validate(), "货物状态必须可完整序列化")
	assert(ExtractionCargoSystemScript.used_slots(restored_cargo) == 6, "恢复后货物占格必须一致")

	var merchant_state: Variant = ExtractionRunStateScript.create(
		83002,
		0,
		"pity",
		"mx_contract_samples",
		"merchant-test"
	)
	merchant_state.inventory["deck"] = Config.majors["mimo_extraction"].starter_deck.duplicate()
	ExtractionContractSystemScript.initialize(merchant_state, Config.contracts)
	assert(bool(ExtractionBoardGeneratorScript.generate_into_state(merchant_state, Config.map_templates).valid), "商店测试地图生成失败")
	var merchant_coord: Array = merchant_state.board.get_coords_by_node_type("merchant")[0]
	merchant_state.player["coord"] = merchant_coord.duplicate()
	merchant_state.inventory["local_gold"] = 999
	var shop := ExtractionNodeEconomyScript.ensure_shop(
		merchant_state,
		merchant_coord,
		Config.cards,
		Config.items
	)
	var repeated_shop := ExtractionNodeEconomyScript.ensure_shop(
		merchant_state,
		merchant_coord,
		Config.cards,
		Config.items
	)
	assert(shop == repeated_shop, "相同种子与坐标的商店库存必须稳定")
	var offer_counts := {"card": 0, "relic": 0, "item": 0, "service": 0}
	var first_card_offer := ""
	for offer in shop.offers:
		var offer_type := str(offer.get("type", ""))
		offer_counts[offer_type] = int(offer_counts.get(offer_type, 0)) + 1
		if offer_type == "card" and first_card_offer.is_empty():
			first_card_offer = str(offer.get("offer_id", ""))
	assert(
		offer_counts == {"card": 2, "relic": 1, "item": 2, "service": 1},
		"商店必须固定提供2卡、1遗物、2道具、1服务"
	)
	var merchant_tick: int = int(merchant_state.world_tick)
	var deck_size_before: int = merchant_state.inventory.deck.size()
	var purchase := ExtractionNodeEconomyScript.purchase(
		merchant_state,
		merchant_coord,
		first_card_offer,
		Config.cards,
		Config.items
	)
	assert(bool(purchase.purchased), "金币充足时应能购买卡牌")
	assert(merchant_state.world_tick == merchant_tick, "浏览和购买商店不得推进世界Tick")
	assert(merchant_state.inventory.deck.size() == deck_size_before + 1, "购买卡牌应加入局内牌组")
	assert(
		not bool(ExtractionNodeEconomyScript.purchase(
			merchant_state,
			merchant_coord,
			first_card_offer,
			Config.cards,
			Config.items
		).purchased),
		"同一商品只能结算一次"
	)
	assert(
		not merchant_state.board.get_coords_by_node_type("loot").is_empty()
		and not merchant_state.board.get_coords_by_node_type("treasure").is_empty()
		and not merchant_state.board.get_coords_by_node_type("safe_house").is_empty(),
		"地图必须同时提供非商人补给路线"
	)

	var sample_state: Variant = ExtractionRunStateScript.create(
		83003,
		0,
		"pity",
		"mx_contract_samples",
		"sample-contract-test"
	)
	ExtractionContractSystemScript.initialize(sample_state, Config.contracts)
	ExtractionBoardGeneratorScript.generate_into_state(sample_state, Config.map_templates)
	for coord in sample_state.board.get_coords_by_node_type("loot"):
		ExtractionNodeEconomyScript.enter_node(
			sample_state,
			coord,
			Config.cards,
			Config.items,
			Config.equipment,
			Config.pets,
			Config.loot_tables
		)
	assert(bool(sample_state.contract.completed), "三个物资节点应完成样本合同")
	assert(int(sample_state.inventory.cargo_items[0].quantity) == 3, "三份样本应堆叠在同一货物格")
	var contract_refresh := ExtractionSystemScript.refresh_sites(sample_state)
	assert(not contract_refresh.revealed.is_empty(), "完成合同应开放额外撤离点")
	for relic in ExtractionNodeEconomyScript.MEME_RELICS:
		assert(
			not str(relic.get("description", "")).is_empty(),
			"战后遗物三选一必须公开真实规则效果: %s" % str(relic.get("id", ""))
		)

	var treasure_state: Variant = ExtractionRunStateScript.create(
		83004,
		0,
		"record",
		"mx_contract_treasure",
		"treasure-contract-test"
	)
	treasure_state.inventory["deck"] = Config.majors["mimo_extraction"].starter_deck.duplicate()
	ExtractionContractSystemScript.initialize(treasure_state, Config.contracts)
	ExtractionBoardGeneratorScript.generate_into_state(treasure_state, Config.map_templates)
	for coord in treasure_state.board.get_coords_by_node_type("treasure"):
		var treasure_result := ExtractionNodeEconomyScript.enter_node(
			treasure_state,
			coord,
			Config.cards,
			Config.items,
			Config.equipment,
			Config.pets,
			Config.loot_tables
		)
		var treasure_choices: Array = treasure_result.get("reward_choices", [])
		assert(treasure_choices.size() == 3, "宝藏房必须弹出三选一奖励")
		assert(
			bool(ExtractionNodeEconomyScript.claim_reward_choice(
				treasure_state,
				str(treasure_choices[0].get("id", "")),
				Config.cards,
				Config.equipment,
				Config.pets
			).claimed),
			"宝藏房奖励必须在选择后结算"
		)
	assert(bool(treasure_state.contract.completed), "两个宝藏节点应完成宝藏合同")

	var safe_coord: Array = treasure_state.board.get_coords_by_node_type("safe_house")[0]
	treasure_state.player["action_points"] = 1
	treasure_state.player["overload_stacks"] = 3
	var interaction_tick: int = int(treasure_state.world_tick)
	var safe_result := ExtractionNodeEconomyScript.interact_node(
		treasure_state,
		safe_coord,
		"recover_ap",
		Config.cards
	)
	assert(bool(safe_result.applied), "安全屋应能恢复行动力")
	assert(int(treasure_state.player.action_points) == 7, "安全屋行动力恢复值错误")
	assert(int(treasure_state.player.overload_stacks) == 0, "安全屋恢复后应清除过载")
	assert(treasure_state.world_tick == interaction_tick, "节点交互自身不得重复推进Tick")
	var upgrade_coord: Array = treasure_state.board.get_coords_by_node_type("upgrade")[0]
	var upgrade_choices := ExtractionNodeEconomyScript.get_upgrade_choices(
		treasure_state,
		upgrade_coord,
		Config.cards
	)
	assert(not upgrade_choices.is_empty(), "升级节点必须提供显式卡牌升级")
	var upgrade_result := ExtractionNodeEconomyScript.interact_node(
		treasure_state,
		upgrade_coord,
		"upgrade:%d" % int(upgrade_choices[0].deck_index),
		Config.cards
	)
	assert(bool(upgrade_result.applied), "升级节点的固定选项必须可结算")
	var event_coord: Array = treasure_state.board.get_coords_by_node_type("event")[0]
	var hunt_before_event := int(treasure_state.hunt.global)
	var event_result := ExtractionNodeEconomyScript.interact_node(
		treasure_state,
		event_coord,
		"risk",
		Config.cards
	)
	assert(bool(event_result.applied), "事件风险选项必须可结算")
	assert(int(treasure_state.hunt.global) == hunt_before_event + 6, "事件风险选项应增加追猎")
	assert(treasure_state.world_tick == interaction_tick, "安全屋、升级和事件交互均不得额外推进Tick")

	var pending_state: Variant = ExtractionRunStateScript.create(83005, 0, "pity", "", "pending-cargo-test")
	ExtractionBoardGeneratorScript.generate_into_state(pending_state, Config.map_templates)
	for index in 6:
		ExtractionCargoSystemScript.add_reward(pending_state, {
			"catalog": "equipment",
			"content_id": "pending_fill_%d" % index,
			"name": "占位装备%d" % index,
			"slots": 1,
			"value": index,
		})
	var pending_treasures: Array[Array] = pending_state.board.get_coords_by_node_type("treasure")
	var pending_result := ExtractionNodeEconomyScript.enter_node(
		pending_state,
		pending_treasures[0],
		Config.cards,
		Config.items,
		Config.equipment,
		Config.pets,
		Config.loot_tables
	)
	assert(not bool(pending_result.claimed), "宝藏必须等待玩家选择奖励")
	var pending_choices: Array = pending_result.get("reward_choices", [])
	var pending_pet_choice: Dictionary = {}
	for raw_choice in pending_choices:
		if raw_choice is Dictionary and str(raw_choice.get("kind", "")) == "pet":
			pending_pet_choice = raw_choice
			break
	assert(not pending_pet_choice.is_empty(), "宝藏三选一必须包含元精")
	assert(
		bool(ExtractionNodeEconomyScript.claim_reward_choice(
			pending_state,
			str(pending_pet_choice.get("id", "")),
			Config.cards,
			Config.equipment,
			Config.pets
		).claimed),
		"满货舱时仍应先确认宝藏奖励"
	)
	assert(not pending_state.inventory.pending_node_reward.is_empty(), "待替换宝藏不得丢失")
	var replacement_cargo_id := str(pending_state.inventory.cargo_items[0].cargo_id)
	assert(
		bool(ExtractionNodeEconomyScript.claim_pending_reward(
			pending_state,
			"replace",
			replacement_cargo_id
		).claimed),
		"待处理宝藏必须支持替换已有货物"
	)
	var second_pending_result := ExtractionNodeEconomyScript.enter_node(
		pending_state,
		pending_treasures[1],
		Config.cards,
		Config.items,
		Config.equipment,
		Config.pets,
		Config.loot_tables
	)
	var second_pending_pet: Dictionary = {}
	for raw_choice in second_pending_result.get("reward_choices", []):
		if raw_choice is Dictionary and str(raw_choice.get("kind", "")) == "pet":
			second_pending_pet = raw_choice
			break
	ExtractionNodeEconomyScript.claim_reward_choice(
		pending_state,
		str(second_pending_pet.get("id", "")),
		Config.cards,
		Config.equipment,
		Config.pets
	)
	assert(
		bool(ExtractionNodeEconomyScript.claim_pending_reward(pending_state, "abandon").claimed),
		"待处理宝藏必须支持明确放弃"
	)

	var early_state: Variant = _make_extraction_escape_state(83006, "mx_contract_samples", 8)
	var stable_site := _find_extraction_site(early_state, "tick")
	early_state.player["coord"] = (stable_site.coord as Array).duplicate()
	var early_start := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		early_state,
		"start",
		str(stable_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(early_start.success) and int(early_start.tick_advanced) == 1, "稳定撤离启动应推进一次Tick")
	assert(int(early_state.extraction.remaining_ticks) == 1, "稳定撤离首个Tick后应剩余一次等待")
	var early_wait := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		early_state,
		"wait",
		str(stable_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(early_wait.success), "稳定撤离第二个Tick应可继续")
	assert(str(early_state.extraction.status) == "awaiting_confirmation", "倒计时完成后必须等待玩家确认")
	var confirmation_tick: int = int(early_state.world_tick)
	var early_confirm := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		early_state,
		"confirm",
		str(stable_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(early_confirm.success) and str(early_state.extraction.status) == "complete", "稳定撤离确认后应完成")
	assert(early_state.world_tick == confirmation_tick, "最终确认不得推进Tick")
	assert(not bool(early_state.contract.completed), "合同不得成为成功撤离的强制条件")

	var cancel_state: Variant = _make_extraction_escape_state(83007, "mx_contract_samples", 8)
	var cancel_site := _find_extraction_site(cancel_state, "tick")
	cancel_state.player["coord"] = (cancel_site.coord as Array).duplicate()
	ExtractionWorldTurnResolverScript.resolve_extraction_action(
		cancel_state,
		"start",
		str(cancel_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	var cancel_tick: int = int(cancel_state.world_tick)
	var cancel_result := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		cancel_state,
		"cancel",
		str(cancel_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(cancel_result.success) and cancel_state.world_tick == cancel_tick, "取消撤离不得推进Tick")
	assert(str(cancel_state.extraction.status) == "revealed", "取消后撤离点应保持开放")
	ExtractionWorldTurnResolverScript.resolve_extraction_action(
		cancel_state,
		"start",
		str(cancel_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(int(cancel_state.extraction.decision_count) == 2, "重复进入撤离应记录为第二次明确判断")

	var fast_state: Variant = _make_extraction_escape_state(83008, "mx_contract_samples", 0)
	fast_state.hunt["global"] = 60
	ExtractionSystemScript.refresh_sites(fast_state)
	var fast_site := _find_extraction_site(fast_state, "risk_or_contract")
	fast_state.player["coord"] = (fast_site.coord as Array).duplicate()
	var fast_hunt_before := int(fast_state.hunt.global)
	var fast_start := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		fast_state,
		"start",
		str(fast_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(fast_start.success), "高追猎状态应能使用快速撤离")
	assert(int(fast_state.hunt.global) == fast_hunt_before + 8, "快速撤离应附加追猎代价")
	assert(str(fast_state.extraction.status) == "awaiting_confirmation", "快速撤离应在一个Tick后等待确认")

	var emergency_state: Variant = _make_extraction_escape_state(
		83011,
		"mx_contract_samples",
		8
	)
	var emergency_site := _find_extraction_site(emergency_state, "tick")
	emergency_state.player["coord"] = (emergency_site.coord as Array).duplicate()
	var low_cargo := ExtractionCargoSystemScript.add_reward(emergency_state, {
		"catalog": "equipment",
		"content_id": "mx_buffer_vest",
		"name": "缓冲护衣",
		"slots": 1,
		"value": 40,
	})
	emergency_state.hunt["global"] = 80
	assert(
		not bool(ExtractionSystemScript.get_emergency_preview(
			emergency_state,
			str(emergency_site.id)
		).available),
		"低价值货物不得支付应急撤离代价"
	)
	var high_cargo := ExtractionCargoSystemScript.add_reward(emergency_state, {
		"catalog": "equipment",
		"content_id": "mx_translation_bus",
		"name": "协议转译总线",
		"slots": 1,
		"value": 90,
	})
	emergency_state.hunt["global"] = 79
	assert(
		not bool(ExtractionSystemScript.get_emergency_preview(
			emergency_state,
			str(emergency_site.id)
		).available),
		"追猎80以下不得使用应急抛载撤离"
	)
	emergency_state.hunt["global"] = 80
	var emergency_preview := ExtractionSystemScript.get_emergency_preview(
		emergency_state,
		str(emergency_site.id)
	)
	assert(bool(emergency_preview.available), "猎杀阶段且持有货物时应开放应急撤离")
	assert(
		str(emergency_preview.cargo.cargo_id) == str(high_cargo.cargo.cargo_id),
		"应急撤离必须预告并牺牲最高价值货物"
	)
	var emergency_tick := int(emergency_state.world_tick)
	var emergency_result := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		emergency_state,
		"emergency",
		str(emergency_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(emergency_result.success), "应急抛载撤离应立即完成")
	assert(int(emergency_result.tick_advanced) == 0, "应急撤离不得推进世界Tick")
	assert(emergency_state.world_tick == emergency_tick, "应急撤离必须保留当前Tick")
	assert(str(emergency_state.extraction.method) == "emergency", "结算必须记录应急撤离方式")
	assert(str(emergency_state.extraction.status) == "complete", "应急撤离必须直接完成")
	assert(int(emergency_state.extraction.decision_count) == 1, "应急撤离必须计为一次明确判断")
	assert(
		str(emergency_result.extraction.sacrificed.cargo_id) == str(high_cargo.cargo.cargo_id),
		"应急撤离结果必须记录被抛载货物"
	)
	assert(
		str(emergency_state.extraction.emergency_sacrifice.cargo_id)
		== str(high_cargo.cargo.cargo_id),
		"应急撤离状态必须持久记录抛载货物供结算展示"
	)
	var restored_emergency: Variant = ExtractionRunStateScript.from_dict(
		emergency_state.to_dict()
	)
	assert(restored_emergency != null, "应急撤离完成态必须可从存档恢复")
	assert(
		str(restored_emergency.extraction.emergency_sacrifice.cargo_id)
		== str(high_cargo.cargo.cargo_id),
		"应急抛载记录必须跨存档恢复"
	)
	assert(
		str(emergency_state.inventory.cargo_items[0].cargo_id) == str(low_cargo.cargo.cargo_id)
		and emergency_state.inventory.cargo_items.size() == 1,
		"应急撤离后只能保留未被抛载的低价值货物"
	)

	var contract_state: Variant = _make_extraction_escape_state(83009, "mx_contract_samples", 0)
	contract_state.contract["completed"] = true
	ExtractionSystemScript.refresh_sites(contract_state)
	var contract_site := _find_extraction_site(contract_state, "contract")
	assert(not contract_site.is_empty() and str(contract_site.status) == "revealed", "完成合同应揭示合同撤离点")

	var boss_state: Variant = _make_extraction_escape_state(83010, "mx_contract_boss", 0)
	var core_site := ExtractionSystemScript.activate_core_site(boss_state)
	boss_state.player["coord"] = (core_site.coord as Array).duplicate()
	var core_start := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		boss_state,
		"start",
		str(core_site.id),
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(core_start.success), "Boss核心撤离应可启动")
	assert(str(boss_state.extraction.status) == "awaiting_confirmation", "Boss核心撤离应在一个Tick后等待确认")

	var contest_state: Variant = _make_extraction_ai_state([1, 1])
	contest_state.run_id = "contest-extraction-test"
	ExtractionSystemScript.setup_sites(contest_state, [[1, 1], [5, 1], [5, 2]])
	contest_state.world_tick = 8
	ExtractionSystemScript.refresh_sites(contest_state)
	_add_extraction_test_entity(contest_state, "contest-hound", "mx_cache_hound", [2, 1], 0)
	var contest_start := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		contest_state,
		"start",
		"exit:00:stable",
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(contest_start.success), "争夺撤离应能启动")
	assert(not contest_start.encounter.is_empty(), "敌人进入活动撤离点必须触发争夺战")
	assert(str(contest_start.encounter.contact_type) == "extraction_contest", "撤离接战类型必须为extraction_contest")
	assert(str(contest_state.extraction.status) == "contested", "争夺战期间倒计时状态应保留")
	assert(int(contest_state.extraction.remaining_ticks) == 1, "争夺战触发时倒计时仍应继续一次")
	var contest_tick: int = int(contest_state.world_tick)
	var contest_context: Variant = EncounterContextScript.from_dict(contest_state.encounter)
	var contest_battle_result: Variant = ExtractionBattleResultScript.create(
		contest_context,
		Config.enemies["mx_cache_hound"],
		true,
		60
	)
	var contest_applied := ExtractionEncounterBridgeScript.apply_battle_result(
		contest_state,
		contest_battle_result
	)
	assert(bool(contest_applied.applied), "撤离争夺战结果应可回写地图")
	assert(contest_state.world_tick == contest_tick, "争夺战返回不得重复推进世界Tick")
	assert(str(contest_state.extraction.status) == "charging", "争夺胜利后应恢复未完成倒计时")
	var contest_wait := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		contest_state,
		"wait",
		"exit:00:stable",
		Config.enemies,
		Config.movement_patterns
	)
	assert(bool(contest_wait.success), "争夺胜利后应能继续撤离")
	assert(str(contest_state.extraction.status) == "awaiting_confirmation", "争夺胜利后剩余倒计时应正常完成")
	print("TEST: 节点经济、六格货物、合同与争夺撤离闭环通过")


func _test_extraction_meta_growth_and_support() -> void:
	assert(PotionCatalog.POTIONS.size() == 5, "垂直切片必须提供五种战斗药水")
	assert(ExtractionSupportSystemScript.RELIC_EFFECTS.size() == 12, "垂直切片必须注册十二件遗物固定效果")
	assert(Config.equipment.size() == 12 and Config.pets.size() == 3, "装备与元精目录数量必须锁定")
	for equipment in Config.equipment.values():
		var effects: Dictionary = equipment.get("effect", {})
		assert(not effects.has("base_energy") and not effects.has("opening_draw"), "装备不得提高基础能量或基础抽牌")
	for pet in Config.pets.values():
		var passive: Dictionary = pet.get("battle_passive", {})
		assert(str(passive.get("id", "")) not in ["base_energy", "opening_draw"], "元精不得提高基础能量或基础抽牌")

	var previous_meta_snapshot := MetaProgression.create_profile_snapshot()
	var legacy_meta_snapshot := previous_meta_snapshot.duplicate(true)
	legacy_meta_snapshot["version"] = 4
	legacy_meta_snapshot.erase("extraction_profile")
	assert(MetaProgression.restore_profile_snapshot(legacy_meta_snapshot), "V4局外档案应迁移到空的远征档案")
	assert(
		ExtractionMetaProfileScript.validate_profile(
			MetaProgression.get_extraction_profile_snapshot(),
			Config.equipment,
			Config.pets
		),
		"迁移后的远征档案必须通过字段校验"
	)
	assert(MetaProgression.restore_profile_snapshot(previous_meta_snapshot), "测试后应恢复原局外档案")

	var profile := ExtractionMetaProfileScript.create_profile()
	var success_state: Variant = ExtractionRunStateScript.create(
		84001,
		0,
		"pity",
		"mx_contract_samples",
		"meta-success"
	)
	success_state.extraction["status"] = "complete"
	success_state.extraction["method"] = "stable"
	success_state.inventory["local_gold"] = 100
	success_state.inventory["relic_ids"] = ["mx_cargo_seal"]
	success_state.contract = {
		"id": "mx_contract_samples",
		"completed": true,
		"reward": Config.contracts["mx_contract_samples"].get("reward", {}).duplicate(true),
	}
	for reward in [
		{
			"catalog": "samples",
			"content_id": "mx_meme_sample",
			"name": "模因样本",
			"quantity": 3,
			"stack_limit": 3,
			"slots": 1,
			"value": 18,
		},
		{
			"catalog": "equipment",
			"content_id": "mx_buffer_vest",
			"name": "缓冲护衣",
			"slots": 1,
			"value": 60,
		},
		{
			"catalog": "pets",
			"content_id": "mx_pet_path_moth",
			"name": "寻径蛾核心",
			"slots": 2,
			"value": 90,
		},
	]:
		assert(bool(ExtractionCargoSystemScript.add_reward(success_state, reward).added), "成功结算测试货物应能入舱")
	var success_result := ExtractionMetaProfileScript.settle_run(
		profile,
		success_state,
		true,
		Config.equipment,
		Config.pets
	)
	assert(bool(success_result.settled) and not bool(success_result.already_settled), "首次成功带出必须写入局外档案")
	assert(int(success_result.credits_gain) > 50, "成功带出应结算金币、合同与货封增益")
	assert(int(success_result.samples_gain) >= 3 and int(success_result.account_xp_gain) > 0, "成功带出应结算样本与账号经验")
	assert(profile.warehouse.size() == 1 and "mx_buffer_vest" in profile.blueprint_ids, "带出装备应入库并解锁蓝图")
	assert("mx_pet_path_moth" in profile.owned_pet_ids, "带出元精核心应永久解锁元精")
	var balance_before_repeat := [
		int(profile.recovery_credits),
		int(profile.meme_samples),
		int(profile.account_xp),
	]
	var repeated_result := ExtractionMetaProfileScript.settle_run(
		profile,
		success_state,
		true,
		Config.equipment,
		Config.pets
	)
	assert(bool(repeated_result.already_settled), "同一run_id重复打开结算页必须命中幂等记录")
	assert(
		[
			int(profile.recovery_credits),
			int(profile.meme_samples),
			int(profile.account_xp),
		] == balance_before_repeat,
		"重复结算不得再次发放任何奖励"
	)

	var warehouse_instance_id := str(profile.warehouse[0].instance_id)
	assert(
		bool(ExtractionMetaProfileScript.equip_instance(
			profile,
			warehouse_instance_id,
			Config.equipment
		).equipped),
		"仓库装备应能装入对应槽位"
	)
	var failure_state: Variant = ExtractionRunStateScript.create(
		84002,
		0,
		"pity",
		"",
		"meta-failure"
	)
	ExtractionSupportSystemScript.apply_profile_loadout(
		failure_state,
		ExtractionMetaProfileScript.create_run_loadout(profile, Config.equipment, Config.pets)
	)
	ExtractionCargoSystemScript.add_reward(failure_state, {
		"catalog": "samples",
		"content_id": "mx_meme_sample",
		"name": "模因样本",
		"quantity": 2,
		"stack_limit": 3,
		"slots": 1,
		"value": 18,
	})
	var durability_before := int(profile.warehouse[0].durability)
	var failure_result := ExtractionMetaProfileScript.settle_run(
		profile,
		failure_state,
		false,
		Config.equipment,
		Config.pets
	)
	assert(bool(failure_result.settled) and int(failure_result.account_xp_gain) > 0, "带出失败仍应提供少量账号经验")
	assert(int(failure_result.samples_gain) == 0 and not failure_result.lost_names.is_empty(), "失败必须丢失本局新货物")
	assert(int(profile.warehouse[0].durability) == durability_before - 1, "标准难度失败应使带入装备损失1耐久")

	profile["recovery_credits"] = int(profile.recovery_credits) + 500
	assert(bool(ExtractionMetaProfileScript.repair_instance(
		profile,
		warehouse_instance_id,
		Config.equipment
	).repaired), "受损装备应能消耗信用修理")
	assert(bool(ExtractionMetaProfileScript.insure_instance(
		profile,
		warehouse_instance_id
	).insured), "完好装备应能购买一次失败保险")
	var insured_durability := int(profile.warehouse[0].durability)
	var insured_state: Variant = ExtractionRunStateScript.create(
		84003,
		2,
		"pity",
		"",
		"meta-insured-failure"
	)
	ExtractionSupportSystemScript.apply_profile_loadout(
		insured_state,
		ExtractionMetaProfileScript.create_run_loadout(profile, Config.equipment, Config.pets)
	)
	var insured_result := ExtractionMetaProfileScript.settle_run(
		profile,
		insured_state,
		false,
		Config.equipment,
		Config.pets
	)
	assert(warehouse_instance_id in insured_result.insured_instances, "保险应在失败时明确记录生效")
	assert(int(profile.warehouse[0].durability) == insured_durability, "保险生效后不得扣除耐久")
	assert(not bool(profile.warehouse[0].insured), "保险生效后必须消费")

	var safe_state: Variant = _make_extraction_escape_state(84004, "", 0)
	var safe_coord: Array = safe_state.board.get_coords_by_node_type("safe_house")[0]
	safe_state.player["coord"] = safe_coord.duplicate()
	var first_found := ExtractionCargoSystemScript.add_reward(safe_state, {
		"catalog": "equipment",
		"content_id": "mx_emergency_shell",
		"name": "应急隔离壳",
		"slots": 1,
		"value": 60,
	})
	var first_equip := ExtractionSupportSystemScript.temporary_equip_from_cargo(
		safe_state,
		str(first_found.cargo.cargo_id)
	)
	assert(bool(first_equip.equipped), "新装备应能在安全屋临时换装")
	assert(str(safe_state.inventory.equipped_run_gear.protection_module.origin) == "found", "临时装备必须标记为本局找到")
	var second_found := ExtractionCargoSystemScript.add_reward(safe_state, {
		"catalog": "equipment",
		"content_id": "mx_trace_dampener",
		"name": "踪迹衰减层",
		"slots": 1,
		"value": 60,
	})
	assert(
		bool(ExtractionSupportSystemScript.temporary_equip_from_cargo(
			safe_state,
			str(second_found.cargo.cargo_id)
		).equipped),
		"安全屋应支持把旧临时装备放回货物栏后再次换装"
	)
	var returned_previous_gear := false
	for cargo in safe_state.inventory.cargo_items:
		if str(cargo.get("content_id", "")) == "mx_emergency_shell":
			returned_previous_gear = true
			break
	assert(returned_previous_gear, "再次换装后旧临时装备必须回到货物栏")
	var outside_safe_coord: Array = []
	for board_cell in safe_state.board.cells:
		if str(board_cell.get("node_type", "")) != "safe_house":
			outside_safe_coord = (board_cell.get("coord", []) as Array).duplicate()
			break
	safe_state.player["coord"] = outside_safe_coord
	var outside_found := ExtractionCargoSystemScript.add_reward(safe_state, {
		"catalog": "equipment",
		"content_id": "mx_calibration_lens",
		"name": "概率校准镜",
		"slots": 1,
		"value": 60,
	})
	assert(
		not bool(ExtractionSupportSystemScript.temporary_equip_from_cargo(
			safe_state,
			str(outside_found.cargo.cargo_id)
		).equipped),
		"安全屋之外不得临时换装新装备"
	)

	var item_state: Variant = _make_extraction_escape_state(84005, "", 0)
	item_state.inventory["utility_items"] = ["mx_route_scanner", "mx_coffee_cell"]
	var tick_before_support := int(item_state.world_tick)
	assert(bool(ExtractionSupportSystemScript.use_map_item(item_state, "mx_route_scanner").used), "路线探针应可揭示邻近节点")
	item_state.player["action_points"] = 10
	assert(bool(ExtractionSupportSystemScript.use_map_item(item_state, "mx_coffee_cell").used), "咖啡电池应可恢复行动力")
	assert(int(item_state.player.action_points) == 14 and item_state.world_tick == tick_before_support, "地图支援不得推进世界Tick")
	var stable_site := _find_extraction_site(item_state, "tick")
	item_state.extraction["active_site_id"] = str(stable_site.id)
	item_state.extraction["status"] = "charging"
	item_state.extraction["remaining_ticks"] = 1
	for site_index in item_state.extraction.sites.size():
		if str(item_state.extraction.sites[site_index].id) == str(stable_site.id):
			item_state.extraction.sites[site_index]["status"] = "charging"
	item_state.inventory["utility_items"] = ["mx_emergency_beacon"]
	assert(bool(ExtractionSupportSystemScript.use_map_item(item_state, "mx_emergency_beacon").used), "应急信标应缩短撤离倒计时")
	assert(str(item_state.extraction.status) == "awaiting_confirmation", "应急信标把剩余Tick降至0后应等待确认")

	var path_state: Variant = _make_extraction_ai_state([1, 1])
	path_state.inventory["active_pet_id"] = "mx_pet_path_moth"
	assert(bool(ExtractionSupportSystemScript.use_pet_active(path_state).used), "寻径蛾地图主动应可揭示分支")
	var cache_state: Variant = _make_extraction_ai_state([1, 1])
	cache_state.inventory["active_pet_id"] = "mx_pet_cache_fox"
	_add_extraction_test_entity(cache_state, "pet-target", "mx_cache_hound", [2, 1], 0)
	var enemy_tick_before := int(cache_state.board.entities[0].next_action_tick)
	assert(bool(ExtractionSupportSystemScript.use_pet_active(cache_state).used), "缓存狐地图主动应延迟最近敌人")
	assert(int(cache_state.board.entities[0].next_action_tick) > enemy_tick_before, "缓存狐必须实际推迟敌人行动")
	var echo_state: Variant = _make_extraction_ai_state([5, 2])
	echo_state.inventory["active_pet_id"] = "mx_pet_echo_jelly"
	echo_state.player["last_safe_coord"] = [1, 1]
	assert(bool(ExtractionSupportSystemScript.use_pet_active(echo_state).used), "回声水母地图主动应回溯安全坐标")
	assert(echo_state.player.coord == [1, 1], "回声水母必须移动到最近安全坐标")

	var previous_world_id := GameState.current_world_id
	var previous_major_id := GameState.player_major_id
	var previous_extraction_state: Variant = GameState.extraction_run_state
	var previous_meta_effects := GameState.run_meta_effects.duplicate(true)
	GameState.current_world_id = "meme_extraction"
	GameState.player_major_id = "mimo_extraction"
	GameState.run_meta_effects.clear()
	var baseline_state: Variant = ExtractionRunStateScript.create(84006, 0, "pity", "", "battle-base")
	GameState.extraction_run_state = baseline_state
	var baseline_battle := _make_extraction_support_battle()
	var support_state: Variant = ExtractionRunStateScript.create(84007, 0, "pity", "", "battle-support")
	support_state.inventory["equipped_run_gear"] = {
		"combat_protocol": _make_run_gear("mx_calibration_lens"),
		"protection_module": _make_run_gear("mx_buffer_vest"),
		"exploration_tool": _make_run_gear("mx_scanner_array"),
	}
	support_state.inventory["active_pet_id"] = "mx_pet_path_moth"
	GameState.extraction_run_state = support_state
	var support_battle := _make_extraction_support_battle()
	assert(support_battle.max_energy == baseline_battle.max_energy, "装备与元精不得提高战斗基础能量")
	assert(support_battle.player.hand.size() == baseline_battle.player.hand.size(), "装备与元精不得提高基础抽牌")
	assert(int(support_battle.player.shield) >= int(baseline_battle.player.shield) + 3, "寻径蛾战斗被动应提供3点开局格挡")
	GameState.current_world_id = previous_world_id
	GameState.player_major_id = previous_major_id
	GameState.extraction_run_state = previous_extraction_state
	GameState.run_meta_effects = previous_meta_effects

	var armory_scene := load("res://src/ui/screens/extraction_armory.tscn") as PackedScene
	var summary_scene := load("res://src/ui/screens/extraction_summary.tscn") as PackedScene
	assert(armory_scene != null and summary_scene != null, "仓库与独立结算场景必须可加载")
	var summary_view := summary_scene.instantiate()
	var summary_gain_tiles := summary_view.get_node_or_null(
		"Margin/VBox/GainPanel/Margin/VBox/Tiles"
	) as HBoxContainer
	assert(
		summary_gain_tiles != null and summary_gain_tiles.get_child_count() == 3,
		"结算页必须把信用、样本与经验拆成三张收益卡"
	)
	assert(
		summary_view.get_node_or_null("Margin/VBox/Contract") != null
		and summary_view.get_node_or_null("Margin/VBox/RunSummary") != null
		and summary_view.get_node_or_null("Margin/VBox/Notice") != null,
		"结算页必须保留合同、本局纪要与下一步三段回顾"
	)
	summary_view.free()
	assert(early_no_gear_extraction_is_valid(), "标准难度必须允许无装备完成撤离")
	print("TEST: 仓库、装备耐久、元精、支援与幂等局外结算通过")


func _test_extraction_delivery_content() -> void:
	var extraction_events: Array[Resource] = []
	for event in Config.events.values():
		if str(event.area) == "meme_extraction":
			extraction_events.append(event)
	assert(Config.events.size() == 29, "事件池应包含19个旧事件与10个模因远征事件")
	assert(extraction_events.size() == 10, "模因远征必须锁定10个独立事件")
	for event_id in ExtractionNodeEconomyScript.EVENT_IDS:
		var event_view := ExtractionNodeEconomyScript.get_event_view(str(event_id))
		assert(not event_view.is_empty(), "内容清单事件必须可加载: %s" % event_id)
		assert((event_view.choices as Array).size() == 2, "每个远征事件必须提供两个明确选项")

	var event_state: Variant = ExtractionRunStateScript.create(
		85001,
		0,
		"pity",
		"mx_contract_core",
		"delivery-event"
	)
	assert(bool(ExtractionBoardGeneratorScript.generate_into_state(event_state, Config.map_templates).valid), "事件测试地图生成失败")
	event_state.inventory["local_gold"] = 999
	var event_coord: Array = event_state.board.get_coords_by_node_type("event")[0]
	var event_index: int = int(event_state.board.get_cell_index(event_coord))
	for event_id in ExtractionNodeEconomyScript.EVENT_IDS:
		event_state.board.cells[event_index]["payload_id"] = str(event_id)
		event_state.board.cells[event_index]["reward_state"] = "available"
		var hunt_before := int(event_state.hunt.get("global", 0))
		var result := ExtractionNodeEconomyScript.interact_node(
			event_state,
			event_coord,
			"risk",
			Config.cards
		)
		assert(bool(result.applied), "远征事件风险选项必须可结算: %s" % event_id)
		assert(int(event_state.hunt.global) == mini(100, hunt_before + 6), "风险事件必须明确增加6追猎")

	var tutorial_state: Variant = ExtractionRunStateScript.create(
		85002,
		0,
		"record",
		"",
		"delivery-tutorial"
	)
	ExtractionBehaviorLogScript.set_tester_id(tutorial_state, "T01")
	assert(
		str(tutorial_state.inventory.run_metrics.tester_id) == "T01",
		"外测编号必须保留数字字符"
	)
	assert(
		ExtractionBehaviorLogScript._safe_filename("1785000000-123456") == "1785000000-123456",
		"行为日志文件名必须保留数字型run_id"
	)
	assert(not ExtractionTutorialSystemScript.claim_step(tutorial_state, "map_enter").is_empty(), "首次进入地图应显示渐进教学")
	assert(ExtractionTutorialSystemScript.claim_step(tutorial_state, "map_enter").is_empty(), "同一教学步骤不得重复弹出")
	var first_move_tutorial := ExtractionTutorialSystemScript.claim_step(tutorial_state, "first_move")
	assert(str(first_move_tutorial.get("id", "")) == "advanced_movement", "首次移动应解锁并解释高级移动协议")
	var restored_tutorial: Variant = ExtractionRunStateScript.from_dict(tutorial_state.to_dict())
	assert(restored_tutorial != null, "教学与日志状态必须进入独立存档")
	assert(ExtractionTutorialSystemScript.claim_step(restored_tutorial, "first_move").is_empty(), "恢复后教学进度不得倒退")

	ExtractionBehaviorLogScript.start_run(tutorial_state)
	ExtractionBehaviorLogScript.record_movement(tutorial_state, "mx_walk", {
		"success": true,
		"destination": [1, 1],
		"tick_advanced": 1,
	})
	ExtractionBehaviorLogScript.record_battle_started(tutorial_state, {
		"enemy_id": "mx_cache_hound",
		"contact_type": "pursued",
	})
	ExtractionBehaviorLogScript.record_battle_result(tutorial_state, true, {
		"enemy_id": "mx_cache_hound",
	})
	var summary := ExtractionBehaviorLogScript.build_summary(tutorial_state, true)
	assert(int(summary.route_steps) == 1 and int(summary.unique_nodes) >= 1, "路线摘要必须记录移动与唯一节点")
	assert(int(summary.battles_started) == 1 and int(summary.battles_won) == 1, "战斗摘要必须区分开战与胜利")
	assert((summary.deck_ids as Array).is_empty(), "纯状态测试不得发明构筑内容")
	var failed_summary_state: Variant = ExtractionRunStateScript.create(
		85003,
		0,
		"pity",
		"",
		"delivery-failure-summary"
	)
	ExtractionBehaviorLogScript.record_battle_started(failed_summary_state, {
		"enemy_id": "mx_cache_hound",
		"contact_type": "pursued",
	})
	ExtractionBehaviorLogScript.record_battle_result(failed_summary_state, false, {
		"enemy_id": "mx_cache_hound",
	})
	failed_summary_state.encounter.clear()
	var failed_summary := ExtractionBehaviorLogScript.build_summary(failed_summary_state, false)
	assert(
		str(failed_summary.death_enemy_id) == "mx_cache_hound",
		"战败接战上下文清空后，结算仍必须保留具体失败对象"
	)

	var required_art_paths := [
		"res://assets/sprites/bg/meme_extraction_map.png",
		"res://assets/sprites/bg/meme_extraction_battle_corridor.png",
		"res://assets/sprites/bg/meme_extraction_battle_treasure.png",
		"res://assets/sprites/bg/meme_extraction_battle_extraction.png",
		"res://assets/sprites/chars/player_mimo_extraction.png",
		"res://assets/sprites/chars/mimo/portrait_neutral.png",
		"res://assets/sprites/map/mimo/mimo_south.png",
		"res://assets/sprites/map/mimo/mimo_west.png",
		"res://assets/sprites/map/mimo/mimo_north.png",
		"res://assets/sprites/map/mimo/mimo_east.png",
	]
	for path in required_art_paths:
		assert(ResourceLoader.exists(path), "阶段7运行时素材缺失: %s" % path)
	for enemy_id in [
		"mx_vault_guardian", "mx_cache_hound", "mx_jump_hunter",
		"mx_patrol_orbit", "mx_ambush_barrage", "mx_resource_scavenger",
		"mx_nest_master", "mx_red_executor", "mx_zero_maintainer",
	]:
		assert(ResourceLoader.exists("res://assets/sprites/chars/enemies/%s.png" % enemy_id), "敌人战斗图缺失: %s" % enemy_id)
		assert(ResourceLoader.exists("res://assets/sprites/map/enemies/%s.png" % enemy_id), "敌人地图图标缺失: %s" % enemy_id)
	for card_id in [
		"mx_emergency_ration", "mx_version_adaptation", "mx_compensation_mail",
		"mx_ten_pull", "mx_reverse_track", "mx_soul_hit",
		"mx_record", "mx_storm_rollback", "mx_one_click_clear",
		"mx_en_ne", "mx_flame_marketing", "mx_global_comeback",
	]:
		assert(ResourceLoader.exists("res://assets/sprites/cards/%s.png" % card_id), "首批远征卡图缺失: %s" % card_id)
	print("TEST: 10事件、渐进教学、本地摘要与阶段7运行时美术通过")


func _make_extraction_support_battle() -> Battle:
	var player := Character.new("mimo-support-test", "弥默", 72, true)
	player.major_id = "mimo_extraction"
	for card_id in Config.majors["mimo_extraction"].starter_deck:
		player.deck.append(Config.cards[str(card_id)])
	return Battle.new(player, Config.enemies["mx_cache_hound"])


func _make_run_gear(equipment_id: String) -> Dictionary:
	var definition: Dictionary = Config.equipment[equipment_id]
	return {
		"instance_id": "test:%s" % equipment_id,
		"equipment_id": equipment_id,
		"durability": int(definition.get("durability", 1)),
		"max_durability": int(definition.get("durability", 1)),
		"origin": "warehouse",
		"source_cargo_id": "",
	}


func early_no_gear_extraction_is_valid() -> bool:
	var state: Variant = _make_extraction_escape_state(84008, "", 8)
	if not state.inventory.get("equipped_run_gear", {}).is_empty():
		return false
	var site := _find_extraction_site(state, "tick")
	state.player["coord"] = (site.coord as Array).duplicate()
	var started := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		state,
		"start",
		str(site.id),
		Config.enemies,
		Config.movement_patterns
	)
	var waited := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		state,
		"wait",
		str(site.id),
		Config.enemies,
		Config.movement_patterns
	)
	var confirmed := ExtractionWorldTurnResolverScript.resolve_extraction_action(
		state,
		"confirm",
		str(site.id),
		Config.enemies,
		Config.movement_patterns
	)
	return (
		bool(started.get("success", false))
		and bool(waited.get("success", false))
		and bool(confirmed.get("success", false))
		and str(state.extraction.get("status", "")) == "complete"
	)


func _make_extraction_escape_state(run_seed: int, contract_id: String, world_tick: int) -> Variant:
	var state: Variant = ExtractionRunStateScript.create(
		run_seed,
		0,
		"pity",
		contract_id,
		"escape-test-%d" % run_seed
	)
	ExtractionContractSystemScript.initialize(state, Config.contracts)
	assert(bool(ExtractionBoardGeneratorScript.generate_into_state(state, Config.map_templates).valid), "撤离测试地图生成失败")
	state.world_tick = world_tick
	state.board.entities.clear()
	state.hunt["deployment_progress"] = 0
	ExtractionSystemScript.refresh_sites(state)
	return state


func _find_extraction_site(state: Variant, reveal_rule: String) -> Dictionary:
	for site in state.extraction.get("sites", []):
		if str(site.get("reveal_rule", "")) == reveal_rule:
			return (site as Dictionary).duplicate(true)
	return {}


func _make_extraction_protocol_battle() -> Battle:
	var player := Character.new("mimo-extraction-test", "弥默", 72, true)
	player.major_id = "mimo_extraction"
	return Battle.new(player, Config.enemies["mx_zero_maintainer"])


func _make_extraction_ai_state(player_coord: Array) -> Variant:
	var state: Variant = ExtractionRunStateScript.create(9911, 0, "pity", "", "ai-test")
	state.board = ExtractionBoardStateScript.create_empty(11, 11)
	state.board.template_id = "ai_test"
	for y in range(1, 3):
		for x in range(1, 6):
			state.board.cells.append({
				"coord": [x, y],
				"active": true,
				"zone": "outer",
				"terrain_tags": ["normal"],
				"node_type": "empty",
				"revealed": true,
				"visited": [x, y] == player_coord,
				"occupied_entity_id": "",
				"blocked": false,
				"reward_state": "hidden",
				"payload_id": "",
			})
	state.player["coord"] = player_coord.duplicate()
	state.player["last_safe_coord"] = player_coord.duplicate()
	return state


func _add_extraction_test_entity(
	state: Variant,
	entity_id: String,
	enemy_id: String,
	coord: Array,
	turn_order: int
) -> void:
	var enemy: Resource = Config.enemies[enemy_id]
	var entity := {
		"id": entity_id,
		"enemy_id": enemy_id,
		"coord": coord.duplicate(),
		"turn_order": turn_order,
		"behavior": str(enemy.map_behavior),
		"state": "guard" if str(enemy.map_behavior) == "guard" else "patrol" if str(enemy.map_behavior) == "patrol" else "steal" if str(enemy.map_behavior) == "loot" else "idle",
		"move_interval": int(enemy.move_interval),
		"vision_range": int(enemy.vision_range),
		"map_on_contact": str(enemy.map_on_contact),
		"guard_coord": coord.duplicate(),
		"last_known_coord": [],
		"memory_expire_tick": -1,
		"patrol_route": [coord.duplicate()],
		"patrol_index": 0,
		"carried_loot": {},
		"spawned_at_tick": 0,
		"last_acted_tick": -1,
		"next_action_tick": 0,
		"next_coord": coord.duplicate(),
		"hidden": false,
	}
	state.board.entities.append(entity)
	var cell_index: int = state.board.get_cell_index(coord)
	state.board.cells[cell_index]["occupied_entity_id"] = entity_id


func _find_extraction_test_entity(state: Variant, entity_id: String) -> Dictionary:
	for entity in state.board.entities:
		if str(entity.get("id", "")) == entity_id:
			return entity
	return {}


func _extraction_test_distance(first: Array, second: Array) -> int:
	return maxi(absi(int(first[0]) - int(second[0])), absi(int(first[1]) - int(second[1])))


func _test_meta_currency_profile() -> void:
	MetaProgression.reset_profile()
	var legacy_profile := {
		"version": 1,
		"gold": 27,
		"settled_runs": {},
	}
	assert(MetaProgression.restore_profile_snapshot(legacy_profile), "早期金币档案缺少成长字段时应安全迁移")
	assert(MetaProgression.get_gold() == 27, "迁移早期档案时不得丢失永久金币")
	assert(MetaProgression.get_equipped_talent_ids().is_empty(), "早期档案应为新增天赋字段补空值")
	assert(MetaProgression.is_world_unlocked("campus"), "V1档案迁移后校园世界必须默认开放")
	MetaProgression.reset_profile()
	assert(MetaProgression.grant_gold(50) == 50, "永久金币应可安全增加")
	assert(MetaProgression.spend_gold(18), "余额足够时应可消费永久金币")
	assert(MetaProgression.get_gold() == 32, "永久金币消费结果错误")
	assert(not MetaProgression.spend_gold(33), "余额不足时不得消费永久金币")

	var snapshot := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(snapshot), "局外成长快照应可恢复")
	assert(MetaProgression.get_gold() == 32, "恢复后永久金币应保持")

	GameState.start_run("computer", 7717, 2)
	GameState.run_started_at = 10001
	GameState.run_battles_won = 3
	GameState.run_events_resolved = 2
	var first := MetaProgression.settle_current_run(false)
	var expected := 4 + 3 * 3 + 2 + 2 * 4
	assert(int(first.get("earned", -1)) == expected, "一局金币应按战斗、事件与难度结算")
	var balance_after_first := MetaProgression.get_gold()
	var repeated := MetaProgression.settle_current_run(false)
	assert(bool(repeated.get("already_settled", false)), "重复进入总结页应识别已结算局")
	assert(MetaProgression.get_gold() == balance_after_first, "同一局不得重复发放永久金币")
	var first_instance_id := GameState.run_instance_id
	GameState.start_run("computer", 7717, 2)
	assert(GameState.run_instance_id != first_instance_id, "快速重开同专业同种子时也必须生成独立结算标识")

	GameState.start_run("computer", 7718, 0)
	GameState.run_started_at = 10002
	var clearance := MetaProgression.record_world_clear("campus")
	assert(bool(clearance.get("new_fragment", false)), "首次校园通关应获得筛选许可")
	assert(MetaProgression.has_fragment("selection_permission"), "筛选许可应写入局外档案")
	assert(MetaProgression.is_world_unlocked("version_loop"), "首次校园通关应发现版本回环入口")
	assert(MetaProgression.get_world_clear_count("campus") == 1, "校园通关次数应累计")
	var repeated_clearance := MetaProgression.record_world_clear("campus")
	assert(bool(repeated_clearance.get("already_recorded", false)), "同一局重复结算不得重复记录世界通关")
	assert(MetaProgression.get_world_clear_count("campus") == 1, "重复结算不得增加世界通关次数")
	var world_snapshot := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(world_snapshot), "世界碎片和入口状态应随局外档案恢复")
	assert(MetaProgression.has_fragment("selection_permission") and MetaProgression.is_world_unlocked("version_loop"), "恢复后不得丢失世界解锁")
	MetaProgression.reset_profile()


func _test_persistent_talent_loadout() -> void:
	MetaProgression.reset_profile()
	MetaProgression.grant_gold(200)
	assert(MetaProgression.purchase_talent("healthy_routine"), "金币足够时应能永久解锁天赋")
	assert(not MetaProgression.purchase_talent("healthy_routine"), "已解锁天赋不得重复购买")
	assert(MetaProgression.purchase_talent("organized_notes"), "应能解锁第二个天赋")
	assert(MetaProgression.equip_talent("healthy_routine"), "已解锁天赋应可装配")
	assert(MetaProgression.equip_talent("organized_notes"), "第二天赋槽应可装配")
	assert(not MetaProgression.equip_talent("pressure_drill"), "未解锁天赋不得装配")
	assert(MetaProgression.purchase_talent("pressure_drill"), "应能购买第三个备选天赋")
	assert(not MetaProgression.equip_talent("pressure_drill"), "两个天赋槽占满后不得继续装配")

	var snapshot := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(snapshot), "天赋解锁与装配应随档案恢复")
	assert(MetaProgression.is_talent_unlocked("pressure_drill"), "未装配的已购天赋也应永久保留")
	assert(MetaProgression.get_equipped_talent_ids().size() == 2, "恢复后应保持两个天赋槽")

	var base_hp := 60 + int(Config.majors["computer"].stats.get("体能", 5)) * 3
	GameState.start_run("computer", 717, 0)
	assert(GameState.run_max_hp == base_hp + 6, "规律作息应在每局开场增加 6 点最大生命")
	var battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	assert(battle.player.hand.size() >= Battle.BASE_DRAW + 1, "笔记归档应在每场战斗额外抽 1 张牌")

	MetaProgression.reset_profile()
	var frozen_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	assert(frozen_battle.player.hand.size() >= Battle.BASE_DRAW + 1, "本局天赋配置应在开局后锁定")
	MetaProgression.reset_profile()


func _test_persistent_equipment_loadout() -> void:
	MetaProgression.reset_profile()
	MetaProgression.grant_gold(300)
	for equipment_id in ["graphing_calculator", "sports_pin", "family_photo", "debate_medal"]:
		assert(MetaProgression.purchase_equipment(equipment_id), "金币足够时应能永久购买装备：%s" % equipment_id)
	assert(not MetaProgression.purchase_equipment("sports_pin"), "已拥有装备不得重复购买")
	assert(not MetaProgression.equip_equipment("portable_charger"), "未拥有装备不得装配")
	assert(MetaProgression.equip_equipment("graphing_calculator"), "工具槽应能装配图形计算器")
	assert(MetaProgression.equip_equipment("sports_pin"), "徽章槽应能装配校队纪念章")
	assert(MetaProgression.equip_equipment("family_photo"), "纪念品槽应能装配合影相框")

	var snapshot := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(snapshot), "装备收藏与装配应随档案恢复")
	assert(MetaProgression.get_owned_equipment_ids().size() == 4, "购买的装备应永久保留")
	assert(MetaProgression.get_equipped_equipment().size() == 3, "三个不同装备槽应同时生效")

	var computer: MajorResource = Config.majors["computer"]
	var base_hp := 60 + int(computer.stats.get("体能", 5)) * 3
	var base_spirit := 100 + int(computer.stats.get("抗压", 5)) * 5
	GameState.start_run("computer", 718, 0)
	assert(GameState.run_max_hp == base_hp + 5, "校队纪念章应增加 5 点最大生命")
	assert(GameState.run_max_spirit == base_spirit + 8, "合影相框应增加 8 点最大精神")
	assert(GameState.get_effective_stat("学识") == int(computer.stats.get("学识", 5)) + 1, "图形计算器应增加 1 点学识")

	assert(MetaProgression.equip_equipment("debate_medal"), "同槽装备应可自由替换")
	assert(MetaProgression.get_equipped_equipment().get("badge") == "debate_medal", "替换后徽章槽应指向新装备")
	assert(GameState.run_max_hp == base_hp + 5, "中途替换装备不得改变已开始的一局")
	MetaProgression.reset_profile()


func _test_persistent_upgrade_tracks() -> void:
	MetaProgression.reset_profile()
	MetaProgression.grant_gold(1000)
	assert(MetaProgression.get_next_upgrade_cost("survival_training") == 25, "首级生存强化价格错误")
	for expected_level in [1, 2, 3]:
		assert(MetaProgression.purchase_upgrade("survival_training"), "生存强化应可升至 %d 级" % expected_level)
		assert(MetaProgression.get_upgrade_level("survival_training") == expected_level, "生存强化等级未保留")
	assert(not MetaProgression.purchase_upgrade("survival_training"), "永久强化达到 3 级后不得继续叠加")
	assert(MetaProgression.get_next_upgrade_cost("survival_training") == -1, "满级强化不应继续报价")
	assert(MetaProgression.purchase_upgrade("alumni_network"), "校友网络应可购买第一级")
	assert(MetaProgression.purchase_upgrade("alumni_network"), "校友网络应可购买第二级")

	var snapshot := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(snapshot), "永久强化等级应随局外档案恢复")
	assert(MetaProgression.get_upgrade_level("survival_training") == 3, "恢复后应保持满级生存强化")

	var computer: MajorResource = Config.majors["computer"]
	var base_hp := 60 + int(computer.stats.get("体能", 5)) * 3
	GameState.start_run("computer", 719, 1)
	GameState.run_started_at = 20002
	assert(GameState.run_max_hp == base_hp + 9, "三级生存强化应增加 9 点最大生命")
	assert(GameState.get_meta_effect("gold_bonus_percent") == 16, "两级校友网络应提供 16% 金币加成")
	GameState.run_battles_won = 2
	GameState.run_events_resolved = 1
	var settlement := MetaProgression.settle_current_run(false)
	var expected_gold := MetaProgression.calculate_run_gold(2, 1, 1, false, 16)
	assert(int(settlement.get("earned", -1)) == expected_gold, "永久金币增益应按本局锁定强化结算")
	MetaProgression.reset_profile()


func _test_battle_core() -> void:
	GameState.start_run("computer")
	var player := Character.new("player", "玩家", 60, true)
	player.major_id = "computer"

	# 使用通用攻击牌和防御牌测试
	player.deck.append(Config.cards["strike"])
	player.deck.append(Config.cards["defend"])
	player.draw_pile = player.deck.duplicate()
	player.shuffle_draw_pile()

	var enemy_res = Config.enemies["gpa_anxiety"]
	var battle := Battle.new(player, enemy_res)

	assert(battle.state == Battle.BattleState.PLAYER_TURN, "战斗初始应为玩家回合")
	assert(player.hand.size() == 2, "玩家应抽 2 张牌")
	assert(battle.energy == 3, "玩家初始能量应为 3")

	# 找到一张可出的攻击牌并打出
	var played := false
	for i in player.hand.size():
		var card: CardResource = player.hand[i]
		if card.cost <= battle.energy and card.type == "attack":
			played = battle.play_card(i)
			break
	assert(played, "应成功打出一张攻击牌")

	battle.end_player_turn()
	assert(battle.state == Battle.BattleState.PLAYER_TURN, "敌人回合结束后应回到玩家回合")


func _test_campus_route_coverage() -> void:
	var routed_ids := CampusRouteScript.all_route_enemy_ids()
	routed_ids.append(CampusRouteScript.BOSS_ID)
	assert(routed_ids.size() == 10, "校园路线应覆盖全部 10 名校园敌人")
	var unique_ids := {}
	for enemy_id in routed_ids:
		assert(Config.enemies.has(enemy_id), "校园路线引用了不存在的敌人: %s" % enemy_id)
		assert(not unique_ids.has(enemy_id), "同一敌人不应重复占用多个路线节点: %s" % enemy_id)
		unique_ids[enemy_id] = true

	var defeated: Array[Dictionary] = []
	for location_id in CampusRouteScript.LOCATION_ORDER:
		for expected_id in CampusRouteScript.LOCATION_ROUTES[location_id]:
			assert(
				CampusRouteScript.next_enemy_id(location_id, defeated) == expected_id,
				"%s 路线应按顺序解锁 %s" % [location_id, expected_id]
			)
			defeated.append({"id": expected_id})
	assert(CampusRouteScript.is_finale_ready(defeated), "击败五区 9 名竞争者后应解锁终局")
	assert(
		CampusRouteScript.next_enemy_id("sports", defeated) == CampusRouteScript.BOSS_ID,
		"终局应在操场接入就业压力 Boss"
	)


func _test_battle_presentation() -> void:
	for card_count in [3, 5, 7, 10]:
		var layout := BattleHandLayout.calculate(card_count)
		assert(layout.start_x >= BattleHandLayout.AREA_LEFT, "%d 张牌不应越过左侧安全区" % card_count)
		assert(layout.start_x + layout.total_width <= BattleHandLayout.AREA_RIGHT + 0.01, "%d 张牌不应越过右侧安全区" % card_count)
		assert(layout.card_width > 0.0, "%d 张牌应具有有效宽度" % card_count)

	var packed := load("res://src/ui/widgets/battle_stage.tscn") as PackedScene
	assert(packed != null, "战斗舞台场景应可加载")
	var stage := packed.instantiate() as BattleStage
	add_child(stage)
	assert(stage.get_node_or_null("PlayerFigure") is TextureRect, "舞台应包含玩家立绘层")
	stage.apply_extraction_layout(true)
	var extraction_player := stage.get_node("PlayerFigure") as TextureRect
	var extraction_enemy := stage.get_node("EnemyFigure") as TextureRect
	assert(extraction_player.size.y <= 360.0, "模因远征玩家立绘不得挤占卡牌和脚下 HUD")
	assert(extraction_enemy.size.x <= 340.0, "模因远征敌人立绘不得挤占意图与卡牌区")
	assert(stage.get_node_or_null("EnemyFigure") is TextureRect, "舞台应包含敌人立绘层")
	var player_art := ArtCatalog.player_battle_texture("mimo_extraction")
	var enemy_art := ArtCatalog.enemy_battle_texture("mx_cache_hound")
	assert(player_art != null and player_art.get_size().y >= 1500.0, "模因远征战斗必须使用高清弥默立绘")
	stage.setup_art(player_art, enemy_art)
	assert(stage.player_figure.texture == player_art, "战斗舞台必须接收目录返回的玩家纹理")
	assert(stage.enemy_figure.texture == enemy_art, "战斗舞台必须接收目录返回的敌人纹理")
	stage.queue_free()
	var battle_scene := load("res://src/ui/screens/battle.tscn") as PackedScene
	var battle_view := battle_scene.instantiate()
	var decision_ribbon := battle_view.get_node_or_null("DecisionRibbon") as PanelContainer
	assert(decision_ribbon != null, "战斗画面必须具备卡牌决策反馈条")
	var decision_state := decision_ribbon.get_node_or_null("VBox/StateLabel") as Label
	var decision_steps := decision_ribbon.get_node_or_null("VBox/TurnSteps") as HBoxContainer
	assert(decision_state != null, "战斗决策反馈条必须具备状态文本")
	assert(decision_state.autowrap_mode != TextServer.AUTOWRAP_OFF, "三步战斗引导必须支持完整换行显示")
	assert(decision_steps != null and decision_steps.get_child_count() == 5, "战斗决策反馈条必须具备三步动作链")
	var encounter_context := battle_view.get_node_or_null("EncounterContext") as PanelContainer
	var encounter_context_title := battle_view.get_node_or_null(
		"EncounterContext/Margin/VBox/Title"
	) as Label
	var encounter_context_body := battle_view.get_node_or_null(
		"EncounterContext/Margin/VBox/Body"
	) as Label
	assert(encounter_context != null and encounter_context.mouse_filter == Control.MOUSE_FILTER_IGNORE, "首次接战规则条必须非阻塞")
	assert(encounter_context_title != null and "+0 Tick" in encounter_context_title.text, "首次接战必须公开地图时间成本")
	assert(
		encounter_context_body != null
		and "胜利" in encounter_context_body.text
		and "红色棋子" in encounter_context_body.text,
		"首次接战必须公开胜利后的地图结果"
	)
	var extraction_hud := battle_view.get_node_or_null("ExtractionHUD") as Control
	assert(extraction_hud != null, "模因远征战斗必须具备独立追猎 HUD")
	assert(
		int((extraction_hud.get_node("GlobalHuntBar") as ProgressBar).max_value) == 100,
		"世界追猎条必须按0—100显示"
	)
	assert(
		int((extraction_hud.get_node("ComboHuntBar") as ProgressBar).max_value) == 5,
		"连猎条必须按0—5显示"
	)
	battle_view.free()


func _test_battle_feedback_timing() -> void:
	var packed := load("res://src/ui/widgets/battle_stage.tscn") as PackedScene
	var stage := packed.instantiate() as BattleStage
	add_child(stage)
	await get_tree().process_frame
	stage.set_meta("impact_called", false)
	stage.play_attack(true, func() -> void: stage.set_meta("impact_called", true))
	await get_tree().create_timer(0.06).timeout
	assert(not bool(stage.get_meta("impact_called")), "攻击前摇期间不得提前播放命中反馈")
	await get_tree().create_timer(0.12).timeout
	assert(bool(stage.get_meta("impact_called")), "伤害数值、受击视觉与音效必须在约140ms接触帧同步触发")
	stage.queue_free()
	await get_tree().process_frame


func _test_professional_asset_coverage() -> void:
	var player_paths := [
		"res://assets/sprites/chars/player_cs.png",
		"res://assets/sprites/chars/player_law.png",
		"res://assets/sprites/chars/player_med.png",
		"res://assets/sprites/chars/player_finance.png",
		"res://assets/sprites/chars/player_arts.png",
		"res://assets/sprites/chars/player_feilan.png",
		"res://assets/sprites/chars/player_xunji.png",
		"res://assets/sprites/chars/player_mimo.png",
	]
	for path in player_paths:
		assert(ResourceLoader.exists(path), "五专业应具备正式玩家立绘: %s" % path)

	var enemy_paths := [
		"res://assets/sprites/chars/enemy_anxiety.png",
		"res://assets/sprites/chars/enemy_seat_grabber.png",
		"res://assets/sprites/chars/enemy_all_nighter.png",
		"res://assets/sprites/chars/enemy_sports_student.png",
		"res://assets/sprites/chars/enemy_client_phantom.png",
		"res://assets/sprites/chars/enemy_all_nighter_elite.png",
		"res://assets/sprites/chars/enemy_sports_ace.png",
		"res://assets/sprites/chars/enemy_ai.png",
		"res://assets/sprites/chars/enemy_reviewer.png",
		"res://assets/sprites/chars/enemy_boss.png",
		"res://assets/sprites/chars/enemy_voice_aggregate.png",
		"res://assets/sprites/chars/enemy_zero_maintenance.png",
	]
	var unique_enemy_paths := {}
	for path in enemy_paths:
		assert(ResourceLoader.exists(path), "敌人应具备正式立绘: %s" % path)
		assert(not unique_enemy_paths.has(path), "不同敌人不应误用同一素材: %s" % path)
		unique_enemy_paths[path] = true

	for card_id in Config.cards:
		if str(Config.cards[card_id].world_id) == "meme_extraction":
			continue
		var path := "res://assets/sprites/cards/%s.png" % card_id
		assert(ResourceLoader.exists(path), "每张卡牌都应具备独立插画: %s" % path)
	assert(ResourceLoader.exists("res://assets/sprites/bg/battle_finale.png"), "终局战应具备专属背景")
	assert(ResourceLoader.exists("res://assets/sprites/bg/version_loop_tide_plaza.png"), "第二幕应具备舆潮广场背景")
	assert(ResourceLoader.exists("res://assets/sprites/bg/version_loop_graveyard.png"), "第三幕应具备版本坟场背景")

	var card_packed := load("res://src/ui/widgets/card_view.tscn") as PackedScene
	var card_view := card_packed.instantiate() as PanelContainer
	card_view.setup(Config.cards["trial_delay"], 0)
	add_child(card_view)
	assert(card_view.focus_mode == Control.FOCUS_ALL, "卡牌应可通过键盘或手柄焦点选中")
	var icon_texture: TextureRect = card_view.get_node("Margin/VBox/IconTex")
	assert(icon_texture.texture.resource_path == "res://assets/sprites/cards/trial_delay.png", "卡牌应优先加载与自身 ID 对应的独立插画")
	card_view.set_recommended(true)
	var type_label: Label = card_view.get_node("Margin/VBox/TypeLabel")
	assert(type_label.text.begins_with("★ 优先"), "推荐应对牌应给出醒目的优先标识")
	var controller_activations: Array[int] = []
	card_view.card_clicked.connect(func(index: int) -> void: controller_activations.append(index))
	var accept_event := InputEventAction.new()
	accept_event.action = "ui_accept"
	accept_event.pressed = true
	card_view._on_gui_input(accept_event)
	assert(controller_activations == [0], "焦点卡牌应响应手柄确认操作")
	var drag_events: Array[String] = []
	card_view.drag_started.connect(func(_index: int, _pointer: Vector2) -> void: drag_events.append("start"))
	card_view.drag_moved.connect(func(_index: int, _pointer: Vector2) -> void: drag_events.append("move"))
	card_view.drag_ended.connect(func(_index: int, _pointer: Vector2, _committed: bool) -> void: drag_events.append("end"))
	var press_event := InputEventMouseButton.new()
	press_event.button_index = MOUSE_BUTTON_LEFT
	press_event.pressed = true
	press_event.global_position = Vector2(20, 20)
	card_view._on_gui_input(press_event)
	var drag_event := InputEventMouseMotion.new()
	drag_event.global_position = Vector2(60, 60)
	card_view._on_gui_input(drag_event)
	var release_event := InputEventMouseButton.new()
	release_event.button_index = MOUSE_BUTTON_LEFT
	release_event.pressed = false
	release_event.global_position = Vector2(80, 70)
	card_view._on_gui_input(release_event)
	assert(drag_events == ["start", "move", "end"], "卡牌拖动必须发出完整的开始、移动与释放事件")
	card_view.setup(Config.cards["mx_single_pull"], 0)
	var archetype_label := card_view.get_node("Margin/VBox/MetaRow/MajorLabel") as Label
	var rarity_label := card_view.get_node("Margin/VBox/MetaRow/RarityLabel") as Label
	var description_label := card_view.get_node("Margin/VBox/DescLabel") as Label
	assert(archetype_label.text == "弥默 · 概率校准", "模因远征卡牌必须显示正式流派名，不能泄露内部 fate ID")
	assert(archetype_label.get_theme_font_size("font_size") >= 12, "卡牌流派元数据不得低于12px")
	assert(rarity_label.get_theme_font_size("font_size") >= 12, "卡牌稀有度元数据不得低于12px")
	assert(description_label.get_theme_font_size("font_size") >= 14, "720p卡牌效果正文不得低于14px")
	card_view.queue_free()

	var stable_card_view := card_packed.instantiate() as PanelContainer
	stable_card_view.setup(Config.cards["mx_single_pull"], 0, false)
	add_child(stable_card_view)
	assert(
		not stable_card_view.has_started_entrance_animation(),
		"既有手牌重建时不得重复播放抽牌入场动画"
	)
	stable_card_view.queue_free()

	var reduced_motion_before := Settings.reduced_motion
	Settings.reduced_motion = true
	var reduced_motion_card := card_packed.instantiate() as PanelContainer
	reduced_motion_card.setup(Config.cards["mx_single_pull"], 0)
	add_child(reduced_motion_card)
	assert(
		not reduced_motion_card.has_started_entrance_animation(),
		"减少动态效果开启后，抽牌入场动画必须静态降级"
	)
	reduced_motion_card.queue_free()
	Settings.reduced_motion = reduced_motion_before

	var major_packed := load("res://src/ui/widgets/major_card.tscn") as PackedScene
	for major_id in ["computer", "law", "medicine", "finance", "arts"]:
		var major_card := major_packed.instantiate()
		major_card.setup(Config.majors[major_id])
		add_child(major_card)
		var representative := major_card.get_node_or_null("Margin/VBox/RepresentativeFrame/RepresentativeArt") as TextureRect
		assert(representative != null and representative.texture != null, "专业选择卡应展示代表立绘: %s" % major_id)
		major_card.queue_free()


func _test_card_effect_and_cost_feedback() -> void:
	GameState.start_run("computer")
	var player := GameState.create_battle_player()
	var battle := Battle.new(player, Config.enemies["gpa_anxiety"])

	player.hand = [Config.cards["defend"]]
	battle.energy = 1
	assert(battle.can_play_card(0), "能量充足时卡牌应处于可打出状态")
	assert(battle.play_card(0), "通用防御牌应可打出")
	assert(player.shield == 5, "通用防御牌应给玩家 5 点护盾")
	assert(battle.enemy.shield == 0, "通用防御牌不应错误地给敌人护盾")

	player.hand = [Config.cards["null_pointer"]]
	battle.energy = 0
	assert(not battle.can_play_card(0), "能量不足时卡牌应处于不可打出状态")
	assert(not battle.play_card(0), "能量不足时不应扣牌或结算效果")
	assert(player.hand.size() == 1, "拒绝出牌后手牌应保留")

	player.hand = [Config.cards["bug_generate"]]
	battle.energy = 1
	var hp_before := battle.enemy.hp
	assert(battle.play_card(0), "Bug 生成应可正常结算")
	assert(hp_before - battle.enemy.hp == 6, "Bug 生成应结算 4 基础伤害和 2 点学识加成")
	assert(battle.enemy.get_status_stacks("bug") == 1, "Bug 生成应施加 1 层 Bug")

	player.hand = [Config.cards["refactor"]]
	player.add_status("pressure", 1)
	battle.energy = 1
	assert(battle.play_card(0), "重构应可正常结算")
	assert(player.shield >= 6, "重构应获得至少 6 点护盾")
	assert(not player.has_status("pressure"), "重构应移除 1 个负面状态")


func _test_card_archetype_coverage() -> void:
	var expected := {
		"computer": ["Bug 爆破", "防火墙", "高速循环"],
		"law": ["举证审判", "庭审控场", "辩护反击"],
		"medicine": ["急救续航", "外科爆发", "防疫抗压"],
		"finance": ["对冲护盾", "做空压制", "杠杆轮转"],
		"arts": ["锐评控场", "灵感连锁", "舞台爆发"],
	}
	for major_id in expected:
		var archetype_counts := {}
		for card in Config.cards.values():
			if str(card.major_id) != major_id:
				continue
			var archetype := str(card.archetype)
			archetype_counts[archetype] = int(archetype_counts.get(archetype, 0)) + 1
		assert(archetype_counts.keys().size() == 3, "%s 应有且仅有三条构筑流派" % major_id)
		for archetype in expected[major_id]:
			assert(int(archetype_counts.get(archetype, 0)) >= 3, "%s 的 %s 流派至少需要 3 张支持牌" % [major_id, archetype])
		var options := RewardGenerator._spread_card_candidates(RewardGenerator._get_card_pool(major_id), 3)
		var option_archetypes := {}
		for card in options:
			option_archetypes[str(card.archetype)] = true
		assert(option_archetypes.keys().size() == 3, "%s 的卡牌奖励应同时展示三条流派方向" % major_id)


func _test_specialization_rules() -> void:
	GameState.start_run("computer")
	var exhaust_player := GameState.create_battle_player()
	var exhaust_battle := Battle.new(exhaust_player, Config.enemies["employment_pressure"])
	exhaust_player.hand = [Config.cards["quick_script"]]
	exhaust_player.draw_pile = [Config.cards["strike"]]
	exhaust_player.discard_pile.clear()
	exhaust_player.exhaust_pile.clear()
	exhaust_battle.energy = 3
	assert(Config.cards["quick_script"].exhausts, "0 费循环牌应具备消耗关键词")
	assert(exhaust_battle.play_card(0), "0 费循环牌应可打出")
	assert(Config.cards["quick_script"] in exhaust_player.exhaust_pile, "消耗牌不应返回弃牌堆形成无限循环")
	assert(Config.cards["quick_script"] not in exhaust_player.discard_pile, "消耗牌不得进入弃牌堆")

	GameState.start_run("medicine")
	var adrenaline_player := GameState.create_battle_player()
	var adrenaline_battle := Battle.new(adrenaline_player, Config.enemies["employment_pressure"])
	adrenaline_player.hand = [Config.cards["adrenaline"], Config.cards["bug_generate"], Config.cards["scalpel"]]
	adrenaline_battle.energy = 3
	assert(adrenaline_battle.play_card(0), "医学肾上腺素应可打出")
	assert(adrenaline_player.get_status_stacks("adrenaline") == 3, "肾上腺素应施加给玩家")
	assert(not adrenaline_battle.enemy.has_status("adrenaline"), "肾上腺素不得错误施加给敌人")
	var hp_before_skill := adrenaline_battle.enemy.hp
	assert(adrenaline_battle.play_card(0), "带伤害的技能牌应可打出")
	assert(hp_before_skill - adrenaline_battle.enemy.hp == 6, "肾上腺素只应强化攻击牌，不应强化技能伤害")
	# 单独验证肾上腺素固定增益，避免医学 30% 弱点被动让断言随机波动。
	adrenaline_player.major_id = "test_without_random_passive"
	var hp_before_attack := adrenaline_battle.enemy.hp
	assert(adrenaline_battle.play_card(0), "医学攻击牌应可打出")
	assert(hp_before_attack - adrenaline_battle.enemy.hp == 12, "医学攻击牌应获得 3 点肾上腺素伤害")
	adrenaline_battle._enemy_intent = {"id": "shield", "value": 1}
	adrenaline_battle.end_player_turn()
	assert(not adrenaline_player.has_status("adrenaline"), "肾上腺素应在玩家回合结束时清除")

	GameState.start_run("arts")
	var pressure_player := GameState.create_battle_player()
	var pressure_battle := Battle.new(pressure_player, Config.enemies["employment_pressure"])
	pressure_battle.enemy.add_status("pressure", 2)
	pressure_player.add_status("pressure", 2)
	pressure_battle._enemy_intent = {"id": "attack", "value": 10}
	pressure_battle._intent_response_met = true
	var hp_before_pressure := pressure_player.hp
	pressure_battle.end_player_turn()
	assert(hp_before_pressure - pressure_player.hp == 10, "敌方减伤与玩家压力加伤应同时结算")
	assert(pressure_battle.enemy.get_status_stacks("pressure") == 1, "敌人压力应在每个敌方回合后衰减 1 层")

	GameState.start_run("computer")
	var charged_player := GameState.create_battle_player()
	var charged_battle := Battle.new(charged_player, Config.enemies["gpa_anxiety"])
	charged_battle.enemy.add_status("charged", 1)
	charged_battle._enemy_intent = {"id": "heavy_attack", "value": 10}
	charged_battle._intent_response_met = true
	var charged_hp_before := charged_player.hp
	charged_battle.end_player_turn()
	assert(charged_hp_before - charged_player.hp == 20, "蓄力应让下一次重击翻倍并消耗蓄力")
	assert(not charged_battle.enemy.has_status("charged"), "重击结算后必须移除蓄力状态")

	GameState.start_run("computer")
	var spirit_player := GameState.create_battle_player()
	var spirit_battle := Battle.new(spirit_player, Config.enemies["ai_interviewer"])
	spirit_player.spirit = 10
	spirit_battle._enemy_intent = {"id": "resume_challenge"}
	spirit_battle.end_player_turn()
	assert(spirit_player.spirit == 0 and spirit_battle.state == Battle.BattleState.PLAYER_LOST, "精神归零应结束战斗")

	GameState.start_run("computer")
	var response_player := GameState.create_battle_player()
	var response_battle := Battle.new(response_player, Config.enemies["gpa_anxiety"])
	response_battle.set_enemy_intent({"id": "attack", "value": 10})
	response_player.hand = [Config.cards["defend"], Config.cards["strike"]]
	response_battle.energy = 2
	assert(response_battle.get_intent_response_type() == "defense", "攻击意图应明确要求防御应对")
	assert(response_battle.is_card_recommended(response_player.hand[0]), "防御牌应被标为当前推荐")
	assert(not response_battle.is_card_recommended(response_player.hand[1]), "未应对攻击意图时不应推荐攻击牌")
	var response_hp_before := response_player.hp
	var missed_preview: Dictionary = response_battle.get_enemy_intent_preview()
	response_battle.end_player_turn()
	assert(response_hp_before - response_player.hp == 50, "忽略攻击意图应承受五倍伤害")
	assert(int(missed_preview.get("hp_loss", -1)) == 50, "意图预览必须与忽略应对后的实际生命损失一致")

	GameState.start_run("computer")
	response_player = GameState.create_battle_player()
	response_battle = Battle.new(response_player, Config.enemies["gpa_anxiety"])
	response_battle.set_enemy_intent({"id": "attack", "value": 10})
	response_player.hand = [Config.cards["defend"]]
	response_battle.energy = 1
	assert(response_battle.play_card(0), "防御牌应能完成攻击意图应对")
	assert(response_battle.is_intent_response_met(), "打出对应类型后应记录本回合应对")
	response_hp_before = response_player.hp
	var defended_preview: Dictionary = response_battle.get_enemy_intent_preview()
	response_battle.end_player_turn()
	assert(response_hp_before - response_player.hp == 5, "完成应对后只承受原始伤害并由护盾抵消")
	assert(int(defended_preview.get("hp_loss", -1)) == 5, "完成应对后意图预览必须同步护盾后的实际损失")

	GameState.start_run("computer")
	response_player = GameState.create_battle_player()
	response_battle = Battle.new(response_player, Config.enemies["gpa_anxiety"])
	response_battle.set_enemy_intent({"id": "shield", "value": 10})
	response_player.hand = [Config.cards["strike"]]
	response_battle.energy = 1
	assert(response_battle.play_card(0), "攻击牌应能完成敌方回复意图应对")
	response_battle.end_player_turn()
	assert(response_battle.enemy.shield == 5, "攻击应对应将敌方本次护盾减半")

	GameState.start_run("computer")
	var preview_player := GameState.create_battle_player()
	var preview_battle := Battle.new(preview_player, Config.enemies["employment_pressure"])
	preview_player.hand = [Config.cards["strike"]]
	preview_battle.energy = 3
	preview_battle.enemy.shield = 8
	var card_preview := preview_battle.get_card_immediate_preview(0)
	assert(int(card_preview.energy_after) == 2, "卡牌预演必须显示真实费用后的剩余能量")
	assert(int(card_preview.enemy_shield_after) < 8, "攻击牌预演必须显示敌方护盾变化")
	assert(preview_battle.energy == 3 and preview_battle.enemy.shield == 8, "卡牌预演不得提前修改战斗状态")
	assert(preview_battle.play_card(0), "预演后的攻击牌必须仍可正常打出")
	assert(preview_battle.energy == int(card_preview.energy_after), "攻击牌真实结算后的能量必须与预演一致")
	assert(preview_battle.enemy.shield == int(card_preview.enemy_shield_after), "攻击牌真实结算后的护盾必须与预演一致")
	assert(preview_battle.enemy.hp == int(card_preview.enemy_hp_after), "攻击牌真实结算后的生命必须与预演一致")

	preview_player.hand = [Config.cards["mx_memo"]]
	preview_player.shield = 2
	preview_battle.energy = 0
	card_preview = preview_battle.get_card_immediate_preview(0)
	assert(not bool(card_preview.can_play), "费用不足的卡牌预演必须明确不可打出")
	assert(int(card_preview.cost) == 1 and int(card_preview.energy_before) == 0, "不可打出预演必须公开真实费用与当前能量")
	assert(int(card_preview.player_shield_after) == 5, "复合卡牌预演必须计算通用护盾效果")
	assert(int(card_preview.draw_count) == 1, "复合卡牌预演必须计算抽牌数量")
	assert(preview_player.shield == 2, "复合卡牌预演不得提前获得护盾")

	GameState.start_run("computer")
	var bug_battle := Battle.new(GameState.create_battle_player(), Config.enemies["employment_pressure"])
	bug_battle.enemy.add_status("bug", 4)
	assert(is_equal_approx(bug_battle.get_bug_failure_chance(), 0.6), "4 层 Bug 应提供 60% 行动失败率")
	bug_battle.enemy.add_status("bug", 10)
	assert(is_equal_approx(bug_battle.get_bug_failure_chance(), 0.75), "Bug 行动失败率应封顶 75%")

	_test_scaled_finishers()


func _test_world_rule_set_hooks() -> void:
	var active_expectations := {
		"computer": "code_injection",
		"law": "objection",
		"medicine": "emergency_suture",
		"finance": "leverage",
		"arts": "inspiration",
	}
	for major_id in active_expectations:
		GameState.start_run(major_id)
		var player := GameState.create_battle_player()
		var battle := Battle.new(player, Config.enemies["gpa_anxiety"])
		assert(battle.get_rule_set_id() == "campus", "校园战斗应加载校园规则集")
		if major_id == "law":
			battle.set_enemy_intent({"id": "attack", "value": 8})
		if major_id == "medicine":
			player.hp = maxi(1, player.max_hp - 20)
			player.add_status("bleed", 1)
			player.add_status("pressure", 1)
		if major_id == "arts":
			player.add_status("pressure", 2)
		var energy_before := battle.energy
		assert(battle.use_active_skill(), "%s 主动技能应由校园规则集执行" % major_id)
		assert(not battle.use_active_skill(), "每场战斗主动技能仍应只能使用一次")
		match major_id:
			"computer":
				assert(battle.enemy.get_status_stacks("bug") == 2, "代码注入应添加 2 层 Bug")
			"law":
				assert(battle.get_enemy_intent_id() == "stunned" and player.shield == 6, "异议应打断意图并提供护盾")
			"medicine":
				assert(not player.has_status("bleed") and not player.has_status("pressure"), "紧急缝合应清除校园身体负面")
				assert(player.has_status("resistance"), "紧急缝合应提供抗压")
			"finance":
				assert(battle.energy == energy_before + 1 and player.has_status("adrenaline"), "杠杆加仓应提供能量与肾上腺素")
			"arts":
				assert(player.get_status_stacks("pressure") == 1 and player.shield == 4, "灵感爆发应只减一层压力并提供护盾")

	GameState.start_run("law")
	var law_player := GameState.create_battle_player()
	var law_battle := Battle.new(law_player, Config.enemies["gpa_anxiety"])
	law_player.hp = 1
	law_battle._apply_damage_to_player(99)
	assert(law_player.hp == 1 and law_player.shield == 10, "法学濒死保护应由校园规则集执行")
	_test_version_loop_rule_foundation()


func _test_version_loop_rule_foundation() -> void:
	GameState.start_run("computer", 8080)
	var version_loop: Resource = Config.get_world("version_loop")
	GameState.current_world_id = "version_loop"
	GameState.world_run_state = version_loop.create_initial_run_state()
	var player := GameState.create_battle_player()
	var lightweight_battle := Battle.new(player, Config.enemies["gpa_anxiety"])
	assert(lightweight_battle.get_rule_set_id() == "version_loop", "版本回环应加载独立战斗规则集")
	assert(player.hand.size() == Battle.BASE_DRAW - 1, "轻量化更新应减少起手抽牌")
	player.hand = [Config.cards["strike"], Config.cards["defend"]]
	lightweight_battle.energy = 0
	assert(lightweight_battle.can_play_card(0), "轻量化更新应让每回合第一张 1 费牌免费")
	assert(lightweight_battle.play_card(0), "免费首张牌应能正常结算")
	assert(not lightweight_battle.can_play_card(0), "同回合第二张 1 费牌不应继续免费")

	assert(VersionLoopWorldState.select_patch_notice("numeric_inflation"), "版本公告应通过世界状态接口选择")
	var inflated_player := GameState.create_battle_player()
	var inflated_battle := Battle.new(inflated_player, Config.enemies["gpa_anxiety"])
	assert(inflated_battle.enemy.max_hp == 34, "数值膨胀应提高普通敌人最大生命")
	inflated_player.hand = [Config.cards["bsod_warning"]]
	inflated_battle.energy = 2
	var hp_before := inflated_battle.enemy.hp
	assert(inflated_battle.play_card(0), "高费卡应能在数值膨胀公告下正常结算")
	assert(hp_before - inflated_battle.enemy.hp == 14, "数值膨胀应为高费伤害牌提供 4 点额外伤害")

	GameState.set_world_run_state_value("patch_notice_id", "known_issue_fix")
	var fixed_player := GameState.create_battle_player()
	var fixed_battle := Battle.new(fixed_player, Config.enemies["gpa_anxiety"])
	assert(fixed_player.has_status("resistance"), "修复已知问题应抵消第一项自身负面")
	GameState.set_world_run_state_value("maintenance_clock", 3)
	GameState.set_world_run_state_value("maintenance_due", false)
	fixed_battle.enemy.hp = 1
	fixed_player.hand = [Config.cards["strike"]]
	fixed_battle.energy = 1
	assert(fixed_battle.play_card(0), "击败敌人应推进版本回环维护时钟")
	assert(GameState.get_world_run_state_value("maintenance_clock") == 4, "每场胜利应推进维护时钟")
	assert(bool(GameState.get_world_run_state_value("maintenance_due")), "维护时钟满格后应标记强制维护")
	var maintenance_reward: Dictionary = VersionLoopWorldState.resolve_forced_maintenance()
	assert(maintenance_reward.get("compensation_tickets") == 1, "强制维护应发放一张补偿券")
	assert(GameState.get_world_run_state_value("maintenance_clock") == 0, "强制维护应复位维护时钟")
	assert(not VersionLoopWorldState.is_maintenance_due(), "强制维护结算后不应继续占用路线")
	assert(VersionLoopWorldState.spend_compensation_ticket(), "补偿券应能被后续奖励和商店逻辑消费")
	assert(not VersionLoopWorldState.spend_compensation_ticket(), "补偿券不足时不得透支消费")
	GameState.start_run("computer")


func _test_version_loop_act_one_content() -> void:
	var qixu_cards := 0
	var feilan_cards := 0
	var xunji_cards := 0
	var mimo_cards := 0
	var shared_cards := 0
	for card in Config.cards.values():
		if str(card.major_id) == "qixu":
			qixu_cards += 1
		elif str(card.major_id) == "feilan":
			feilan_cards += 1
		elif str(card.major_id) == "xunji":
			xunji_cards += 1
		elif str(card.major_id) == "mimo":
			mimo_cards += 1
		elif str(card.world_id) == "version_loop":
			shared_cards += 1
	assert(qixu_cards == 54, "祈序成熟卡池应接入 54 张专属牌")
	assert(feilan_cards == 54, "绯澜成熟卡池应接入 54 张专属牌")
	assert(xunji_cards == 54, "循迹成熟卡池应接入 54 张专属牌")
	assert(mimo_cards == 54, "弥默成熟卡池应接入 54 张专属牌")
	assert(shared_cards == 18, "版本回环成熟共享池应包含 18 张可见世界共享牌")
	for enemy_id in [
		"vl_newbie_echo", "vl_stamina_leech", "vl_signin_beast", "vl_resource_sweeper",
		"vl_notice_copy", "vl_compat_glitch", "vl_pipeline_overload", "vl_probability_calibrator",
	]:
		assert(Config.enemies.has(enemy_id), "第一幕缺少敌人：%s" % enemy_id)
	for enemy_id in [
		"vl_outdated_guide", "vl_axis_inspector", "vl_pathing_failure", "vl_rhythm_carrier",
		"vl_rank_aggregate_beast", "vl_context_stripper", "vl_black_red_symbiote", "vl_voice_aggregate",
	]:
		assert(Config.enemies.has(enemy_id), "第二幕缺少敌人：%s" % enemy_id)

	GameState.start_run("qixu", 9090, 0, "version_loop")
	assert(GameState.current_world_id == "version_loop" and GameState.player_character_id == "qixu", "祈序应能在版本回环开始一局")
	assert(GameState.current_screen == GameState.Screen.VERSION_LOOP_EXPLORE, "版本回环开局应进入第一幕地图")
	assert(GameState.get_character_run_state_value("pity") == 0, "祈序开局保底应清零")
	assert(GameState.has_relic("blank_lottery_tube"), "祈序应携带空白签筒初始遗物")

	GameState.player_stats["current_enemy_id"] = "vl_newbie_echo"
	var player := GameState.create_battle_player()
	var battle := Battle.new(player, Config.enemies["vl_newbie_echo"])
	GameState.set_character_run_state_value("pity", 6)
	player.hand = [Config.cards["qixu_single_draw"]]
	battle.energy = 1
	var hp_before := battle.enemy.hp
	assert(battle.play_card(0), "祈序单抽应能结算")
	assert(GameState.get_character_run_state_value("last_random_outcome") == "hit", "满保底后的随机判定必须出货")
	assert(GameState.get_character_run_state_value("pity") == 0, "满保底出货后应清零")
	assert(hp_before - battle.enemy.hp >= 14, "单抽出货应造成高额伤害并计入学识修正")

	var active_player := GameState.create_battle_player()
	var active_battle := Battle.new(active_player, Config.enemies["vl_newbie_echo"])
	GameState.set_character_run_state_value("pity", 2)
	assert(active_battle.use_active_skill(), "祈序拥有至少 2 保底时应能主动校准")
	assert(GameState.get_character_run_state_value("forced_random_outcome") == "hit", "主动校准应锁定下一次出货")
	assert(GameState.get_character_run_state_value("pity") == 0, "主动校准应消耗 2 保底")

	GameState.set_character_run_state_value("pity", 4)
	var snapshot := GameState.create_run_save_snapshot(GameState.Screen.VERSION_LOOP_EXPLORE)
	assert(GameState.restore_run_save_snapshot(snapshot), "版本回环的角色资源应可随一局存档恢复")
	assert(GameState.get_character_run_state_value("pity") == 4, "恢复后不得丢失祈序保底")

	MetaProgression.reset_profile()
	GameState.start_run("qixu", 9091, 0, "version_loop")
	GameState.player_stats["current_enemy_id"] = "vl_probability_calibrator"
	var unlock_player := GameState.create_battle_player()
	var unlock_battle := Battle.new(unlock_player, Config.enemies["vl_probability_calibrator"])
	unlock_battle.enemy.hp = 1
	unlock_player.hand = [Config.cards["qixu_single_draw"]]
	unlock_battle.energy = 1
	assert(unlock_battle.play_card(0), "击败第一幕 Boss 应触发绯澜档案发现")
	assert(MetaProgression.is_character_unlocked("feilan"), "概率校准器击败后应永久发现绯澜")
	var discovered_profile := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(discovered_profile), "角色发现状态应随局外档案恢复")
	assert(MetaProgression.is_character_unlocked("feilan"), "恢复档案后不得丢失绯澜发现状态")

	GameState.start_run("feilan", 9092, 0, "version_loop")
	assert(GameState.get_character_run_state_value("heat") == 0, "绯澜开局热度应清零")
	assert(GameState.has_relic("unextinguished_indicator"), "绯澜应携带未熄指示灯初始遗物")
	GameState.player_stats["current_enemy_id"] = "vl_outdated_guide"
	var feilan_player := GameState.create_battle_player()
	var feilan_battle := Battle.new(feilan_player, Config.enemies["vl_outdated_guide"])
	feilan_player.hand = [Config.cards["feilan_forward"], Config.cards["feilan_forward"], Config.cards["feilan_forward"], Config.cards["feilan_break_defense"]]
	feilan_battle.energy = 3
	assert(feilan_battle.play_card(0) and feilan_battle.play_card(0) and feilan_battle.play_card(0), "绯澜应能通过转发累积热度")
	assert(GameState.get_character_run_state_value("heat") >= 5, "三次转发应使绯澜登上热榜")
	var feilan_hp_before := feilan_battle.enemy.hp
	assert(feilan_battle.play_card(0), "热榜状态下破防应能结算")
	assert(feilan_hp_before - feilan_battle.enemy.hp >= 15, "热榜破防应使用高额伤害")
	feilan_player.hand = [Config.cards["feilan_short_comment"]]
	feilan_battle.energy = 1
	assert(feilan_battle.play_card(0) and feilan_battle.has_world_choice_pending(), "短评应要求玩家选择伤害或护盾")
	var shield_before := feilan_player.shield
	assert(feilan_battle.resolve_world_choice("shield"), "短评护航选项应可结算")
	assert(feilan_player.shield >= shield_before + 3, "短评护航应提供护盾")
	assert(feilan_battle.use_active_skill(), "热度足够时绯澜应能引爆话题")
	GameState.start_run("computer")


func _test_version_loop_act_three_content() -> void:
	for enemy_id in [
		"vl_meta_executor", "vl_rollback_wreck", "vl_test_server_leak", "vl_archive_shade",
		"vl_compat_grave", "vl_deprecated_echo", "vl_version_eater", "vl_zero_maintenance",
	]:
		assert(Config.enemies.has(enemy_id), "第三幕缺少敌人：%s" % enemy_id)

	MetaProgression.reset_profile()
	GameState.start_run("qixu", 9093, 0, "version_loop")
	GameState.player_stats["current_enemy_id"] = "vl_zero_maintenance"
	var unlock_player := GameState.create_battle_player()
	var unlock_battle := Battle.new(unlock_player, Config.enemies["vl_zero_maintenance"])
	unlock_battle.enemy.hp = 1
	unlock_player.hand = [Config.cards["qixu_single_draw"]]
	unlock_battle.energy = 1
	assert(unlock_battle.play_card(0), "击败第三幕 Boss 应触发循迹档案发现")
	assert(MetaProgression.is_character_unlocked("xunji"), "零号维护击败后应永久发现循迹")

	GameState.start_run("xunji", 9094, 0, "version_loop")
	assert(GameState.get_character_run_state_value("script_label") == "空脚本", "循迹开局应没有已录制脚本")
	assert(GameState.has_relic("unsaved_macro"), "循迹应携带未保存的宏初始遗物")
	GameState.player_stats["current_enemy_id"] = "vl_meta_executor"
	var xunji_player := GameState.create_battle_player()
	var xunji_battle := Battle.new(xunji_player, Config.enemies["vl_meta_executor"])
	xunji_player.hand = [Config.cards["xunji_record"], Config.cards["xunji_axis_stall"], Config.cards["xunji_copybook"]]
	xunji_battle.energy = 1
	var hp_before := xunji_battle.enemy.hp
	assert(xunji_battle.play_card(0), "循迹应能打出录制")
	assert(xunji_battle.play_card(0), "循迹应能录制可复演的直接伤害")
	assert(GameState.get_character_run_state_value("script_label") == "卡轴", "录制后应显示脚本来源")
	assert(hp_before - xunji_battle.enemy.hp >= 20, "未保存的宏应在首次录制后立刻复演")
	assert(xunji_battle.play_card(0), "抄本应能复演已录制脚本")
	var replay_hp_before := xunji_battle.enemy.hp
	assert(xunji_battle.use_active_skill(), "脚本槽非空时循迹主动技能应可用")
	assert(xunji_battle.enemy.hp < replay_hp_before, "执行脚本应对录制的伤害产生影响")

	GameState.start_run("qixu", 9193, 0, "version_loop")
	GameState.run_enemies_defeated.append({"id": "vl_probability_calibrator", "name": "概率校准器·门神", "type": "boss"})
	GameState.run_enemies_defeated.append({"id": "vl_voice_aggregate", "name": "众声聚合体", "type": "boss"})
	var packed := load("res://src/ui/screens/version_loop_explore.tscn") as PackedScene
	var explore := packed.instantiate() as Control
	add_child(explore)
	await get_tree().process_frame
	assert(int(GameState.get_world_run_state_value("act_index")) == 3, "第二幕 Boss 击败后应推进到第三幕")
	assert(explore._next_encounter_id() == "vl_meta_executor", "第三幕应从退环境执行官开始")
	assert(explore._node_list.get_child_count() == 8, "第三幕应展示 6 普通、1 精英与 1 Boss 节点")
	explore.queue_free()
	await get_tree().process_frame
	GameState.start_run("computer")


func _test_version_loop_endings_and_mimo() -> void:
	var mimo_cards := 0
	for card in Config.cards.values():
		if str(card.major_id) == "mimo":
			mimo_cards += 1
	assert(mimo_cards == 54, "弥默隐藏角色应接入 54 张成熟专属牌")

	MetaProgression.reset_profile()
	for major_id in ["qixu", "feilan", "xunji"]:
		GameState.start_run(major_id, 9300 + ["qixu", "feilan", "xunji"].find(major_id), 0, "version_loop")
		MetaProgression.record_world_clear("version_loop")
	assert(MetaProgression.get_world_character_clear_ids("version_loop") == ["qixu", "feilan", "xunji"], "三名标准角色通关应进入世界名册")
	assert(MetaProgression.is_character_unlocked("mimo"), "三名标准角色各通关一次后应永久解锁弥默")
	var profile_snapshot := MetaProgression.create_profile_snapshot()
	MetaProgression.reset_profile()
	assert(MetaProgression.restore_profile_snapshot(profile_snapshot), "角色通关名册应随局外档案恢复")
	assert(MetaProgression.has_character_cleared_world("version_loop", "xunji"), "恢复后不得丢失角色通关记录")
	assert(MetaProgression.set_world_ending_protocol("version_loop", "permanent_archive"), "版本回环应接受永久归档协议")
	assert(MetaProgression.get_world_ending_protocol("version_loop") == "permanent_archive", "终局协议应永久记录")

	GameState.start_run("mimo", 9310, 0, "version_loop")
	assert(GameState.get_character_run_state_value("meme_shards") == 0, "弥默开局模因片应归零")
	assert(GameState.has_relic("discarded_index"), "弥默应携带废弃索引初始遗物")
	GameState.player_stats["current_enemy_id"] = "vl_meta_executor"
	var mimo_player := GameState.create_battle_player()
	var mimo_battle := Battle.new(mimo_player, Config.enemies["vl_meta_executor"])
	mimo_player.hand = [Config.cards["mimo_clip"], Config.cards["mimo_clip"]]
	mimo_battle.energy = 1
	assert(mimo_battle.play_card(0) and mimo_battle.play_card(0), "弥默应能用回收攻击积累模因片")
	assert(GameState.get_character_run_state_value("meme_shards") >= 3, "废弃索引与两次剪辑应凑齐主动技能资源")
	assert(GameState.get_character_run_state_value("meme_tag") == "攻击", "剪辑片段应将标签更新为攻击")
	var hp_before_active := mimo_battle.enemy.hp
	assert(mimo_battle.use_active_skill(), "攻击标签且模因片足够时应能执行协议拼接")
	assert(mimo_battle.enemy.hp < hp_before_active, "攻击协议拼接应造成伤害")

	GameState.start_run("qixu", 9320, 0, "version_loop")
	GameState.player_stats["last_battle_victory"] = true
	GameState.player_stats["current_enemy_id"] = "vl_zero_maintenance"
	var result_packed := load("res://src/ui/screens/result.tscn") as PackedScene
	var result_screen := result_packed.instantiate() as Control
	add_child(result_screen)
	await get_tree().process_frame
	assert(result_screen._protocol_buttons.size() == 3, "零号维护胜利后应展示三项终局协议")
	result_screen._select_version_loop_protocol("open_protocol")
	assert(MetaProgression.get_world_ending_protocol("version_loop") == "open_protocol", "终局选择应覆盖为当前可读取协议")
	assert(result_screen.continue_button.visible, "选择协议后应允许进入通关总结")
	result_screen.queue_free()
	await get_tree().process_frame
	GameState.start_run("computer")


func _test_version_loop_scene_flow() -> void:
	GameState.start_run("qixu", 9191, 0, "version_loop")
	var packed := load("res://src/ui/screens/version_loop_explore.tscn") as PackedScene
	assert(packed != null, "版本回环第一幕场景应可加载")
	var explore := packed.instantiate() as Control
	add_child(explore)
	await get_tree().process_frame
	assert(explore._next_encounter_id() == "vl_newbie_echo", "第一幕应从新手引导残影开始")
	assert(explore._node_list.get_child_count() == 8, "第一幕应展示 6 普通、1 精英与 1 Boss 节点")
	var events_before := GameState.run_events_resolved
	explore._open_world_event()
	assert(explore._current_event != null and explore._event_shade.visible, "版本路线应能打开本幕异闻选择")
	explore._resolve_world_event(0)
	assert(GameState.run_events_resolved == events_before + 1, "版本异闻结算应计入本局事件次数")
	assert(GameState.has_event_flag("version_loop_event_act_1"), "版本异闻应按幕写入完成标识")
	explore._close_world_event()
	assert(explore._world_event_button.disabled, "同一幕异闻结算后入口应锁定")
	explore.queue_free()
	await get_tree().process_frame
	GameState.run_enemies_defeated.append({"id": "vl_probability_calibrator", "name": "概率校准器·门神", "type": "boss"})
	var act_two_explore := packed.instantiate() as Control
	add_child(act_two_explore)
	await get_tree().process_frame
	assert(int(GameState.get_world_run_state_value("act_index")) == 2, "第一幕 Boss 击败后应推进到第二幕")
	assert(act_two_explore._next_encounter_id() == "vl_outdated_guide", "第二幕应从过期攻略幽灵开始")
	assert(act_two_explore._node_list.get_child_count() == 8, "第二幕应展示 6 普通、1 精英与 1 Boss 节点")
	act_two_explore.queue_free()
	await get_tree().process_frame
	GameState.start_run("computer")


func _test_scaled_finishers() -> void:
	GameState.start_run("computer")
	var computer_player := GameState.create_battle_player()
	var computer_battle := Battle.new(computer_player, Config.enemies["employment_pressure"])
	computer_player.hand = [
		Config.cards["kernel_panic"],
		Config.cards["strike"],
		Config.cards["defend"],
		Config.cards["quick_script"],
		Config.cards["refactor"],
	]
	computer_battle.energy = 3
	var hp_before_kernel := computer_battle.enemy.hp
	assert(computer_battle.play_card(0), "内核恐慌应可打出")
	assert(hp_before_kernel - computer_battle.enemy.hp == 20, "内核恐慌应按其他手牌数量放大")

	GameState.start_run("law")
	var law_player := GameState.create_battle_player()
	var law_battle := Battle.new(law_player, Config.enemies["employment_pressure"])
	law_player.hand = [Config.cards["closing"]]
	law_battle.energy = 3
	law_battle.delay_enemy(2)
	var hp_before_closing := law_battle.enemy.hp
	assert(law_battle.play_card(0), "结案陈词应可打出")
	assert(hp_before_closing - law_battle.enemy.hp == 22, "结案陈词应按拖延回合放大")
	assert(law_battle.get_enemy_delay() == 0, "结案陈词应消耗全部拖延")

	GameState.start_run("medicine")
	var medicine_player := GameState.create_battle_player()
	var medicine_battle := Battle.new(medicine_player, Config.enemies["employment_pressure"])
	medicine_player.hand = [Config.cards["crisis_or"]]
	medicine_battle.energy = 3
	medicine_battle.enemy.add_status("bleed", 2)
	var hp_before_surgery := medicine_battle.enemy.hp
	assert(medicine_battle.play_card(0), "急诊开刀应可打出")
	assert(hp_before_surgery - medicine_battle.enemy.hp == 24, "急诊开刀应按流血层数放大")
	assert(not medicine_battle.enemy.has_status("bleed"), "急诊开刀应消耗全部流血")

	GameState.start_run("finance")
	var finance_player := GameState.create_battle_player()
	var finance_battle := Battle.new(finance_player, Config.enemies["employment_pressure"])
	finance_player.hand = [Config.cards["ipo"]]
	finance_player.gain_shield(10)
	finance_battle.energy = 3
	var hp_before_ipo := finance_battle.enemy.hp
	assert(finance_battle.play_card(0), "上市敲钟应可打出")
	assert(hp_before_ipo - finance_battle.enemy.hp == 20, "上市敲钟应把当前护盾转化为伤害")
	assert(finance_player.shield == 0, "上市敲钟应消耗全部护盾")

	GameState.start_run("arts")
	var arts_player := GameState.create_battle_player()
	var arts_battle := Battle.new(arts_player, Config.enemies["employment_pressure"])
	arts_player.hand = [Config.cards["masterpiece"]]
	arts_battle._turn_card_types = ["skill", "control", "attack"]
	arts_battle.energy = 3
	var hp_before_masterpiece := arts_battle.enemy.hp
	assert(arts_battle.play_card(0), "代表作应可打出")
	assert(hp_before_masterpiece - arts_battle.enemy.hp == 18, "代表作应按本回合出牌数放大")


func _test_event_chains_and_relic_synergies() -> void:
	assert(Config.events.size() == 29, "事件池应包含14个校园事件、5个版本回环异闻与10个模因远征事件")
	GameState.start_run("computer")
	var handler := EventHandler.new(GameState.player_stats)
	handler.apply_event(Config.events["pop_quiz"], 0)
	assert(GameState.has_event_flag("study_group"), "认真整理错题应开启学习小组事件链")
	assert(GameState.has_event_flag("event:pop_quiz"), "已完成事件应写入本局去重标识")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var library_followup := EventHandler.pick_random_event("library", rng)
	assert(library_followup != null and library_followup.id == "group_research", "学习小组线索应优先触发图书馆后续")
	handler.apply_event(library_followup, 0)
	assert(GameState.has_event_flag("published_outline"), "主导联合研究应开启公开展示终章")
	var showcase := EventHandler.pick_random_event("playground", rng)
	assert(showcase != null and showcase.id == "research_showcase", "研究提纲应优先触发操场终章")
	handler.apply_event(showcase)
	assert(GameState.has_relic("mentor_letter"), "公开展示终章应发放导师推荐信")

	GameState.start_run("medicine")
	handler = EventHandler.new(GameState.player_stats)
	handler.apply_event(Config.events["stay_up"], 0)
	assert(GameState.has_event_flag("roommate_helped"), "帮助室友应开启互助事件链")
	var meal_followup := EventHandler.pick_random_event("cafeteria", rng)
	assert(meal_followup != null and meal_followup.id == "meal_return", "室友互助应优先触发食堂回礼")
	handler.apply_event(meal_followup)
	assert(GameState.has_event_flag("mutual_aid"), "食堂回礼应开启互助接力终章")
	var relay := EventHandler.pick_random_event("playground", rng)
	assert(relay != null and relay.id == "relay_support", "互助线索应优先触发操场接力终章")
	handler.apply_event(relay)
	assert(GameState.has_relic("noise_cancelling"), "互助接力终章应发放降噪耳机")

	GameState.start_run("qixu", 9401, 0, "version_loop")
	handler = EventHandler.new(GameState.player_stats)
	handler.apply_event(Config.events["vl_rerun_vote"], 0)
	assert(GameState.has_event_flag("vl_rerun_vote_support"), "复刻投票的公共卡池选择应开启共享蓝图")
	var version_rng := GameState.make_run_rng("version_loop_event_test", 1)
	var blueprint := EventHandler.pick_random_event("version_loop", version_rng)
	assert(blueprint != null and blueprint.id == "vl_shared_blueprint", "共享蓝图应在投票支持后优先出现")
	handler.apply_event(blueprint, 0)
	assert(GameState.has_event_flag("event:vl_shared_blueprint"), "版本异闻应复用统一事件去重标识")
	assert(not GameState.pending_buffs.is_empty(), "共享蓝图应能为下场战斗写入待生效增益")

	_test_major_relic_effects()


func _test_major_relic_effects() -> void:
	assert(RelicCatalog.all_ids().size() == 19, "遗物池应包含校园遗物与版本回环四名角色初始遗物")
	for relic_id in RelicCatalog.all_ids():
		assert(not str(RelicCatalog.get_info(relic_id).get("icon", "")).is_empty(), "每件遗物都应提供战斗栏图标: %s" % relic_id)
	var major_relics := {
		"computer": "rubber_duck",
		"law": "red_pen",
		"medicine": "field_kit",
		"finance": "risk_terminal",
		"arts": "backstage_pass",
	}
	for major_id in major_relics:
		var relic_id := str(major_relics[major_id])
		assert(str(RelicCatalog.get_info(relic_id).get("major_id", "")) == major_id, "专业遗物归属应与专业一致")
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(major_id)
		for _i in 40:
			var candidate := RelicCatalog.random_relic(rng, true, [], major_id)
			var required_major := str(RelicCatalog.get_info(candidate).get("major_id", ""))
			assert(required_major.is_empty() or required_major == major_id, "奖励不得向 %s 发放其他专业遗物" % major_id)

	GameState.start_run("computer")
	GameState.run_relic_ids = ["rubber_duck"]
	var computer_player := GameState.create_battle_player()
	var computer_battle := Battle.new(computer_player, Config.enemies["gpa_anxiety"])
	computer_player.hand = [Config.cards["quick_script"]]
	computer_player.draw_pile = [Config.cards["strike"], Config.cards["defend"]]
	computer_battle.energy = 3
	computer_battle.play_card(0)
	assert(computer_player.hand.size() == 2, "橡皮鸭应让每回合第一张技能牌额外抽 1 张")
	assert(
		computer_battle.get_relic_trigger_history().any(
			func(trigger: Dictionary) -> bool: return str(trigger.get("relic_id", "")) == "rubber_duck"
		),
		"遗物生效时应写入可供界面展示的触发记录"
	)

	GameState.start_run("law")
	GameState.run_relic_ids = ["red_pen"]
	var law_player := GameState.create_battle_player()
	var law_battle := Battle.new(law_player, Config.enemies["gpa_anxiety"])
	law_player.hand = [Config.cards["burden_of_proof"]]
	law_battle.energy = 3
	law_battle.play_card(0)
	assert(law_player.shield == 3, "红笔批注应在控制牌后提供 3 点护盾")

	GameState.start_run("medicine")
	GameState.run_relic_ids = ["field_kit"]
	var medicine_player := GameState.create_battle_player()
	var medicine_battle := Battle.new(medicine_player, Config.enemies["gpa_anxiety"])
	medicine_player.hp = medicine_player.max_hp - 1
	medicine_player.hand = [Config.cards["first_aid"]]
	medicine_battle.energy = 3
	medicine_battle.play_card(0)
	assert(medicine_player.hp == medicine_player.max_hp and medicine_player.shield == 8, "诊疗箱应提高治疗并把 8 点溢出转为护盾")

	GameState.start_run("finance")
	GameState.run_relic_ids = ["risk_terminal"]
	var finance_player := GameState.create_battle_player()
	var finance_battle := Battle.new(finance_player, Config.enemies["gpa_anxiety"])
	finance_player.gain_shield(10)
	finance_player.hand = [Config.cards["bull_run"]]
	finance_battle.energy = 3
	var hp_before_risk := finance_battle.enemy.hp
	finance_battle.play_card(0)
	assert(hp_before_risk - finance_battle.enemy.hp == 12, "风险终端应在 10 护盾时为攻击追加 4 点伤害")

	GameState.start_run("arts")
	GameState.run_relic_ids = ["backstage_pass"]
	var arts_player := GameState.create_battle_player()
	var arts_battle := Battle.new(arts_player, Config.enemies["gpa_anxiety"])
	arts_player.hand = [Config.cards["critique"]]
	arts_battle.energy = 3
	arts_battle.play_card(0)
	assert(arts_battle.energy == 3, "后台通行证应为每回合第一张控制牌返还 1 点能量")


func _test_elite_affix_variety() -> void:
	GameState.start_run("computer")
	var seen_affixes := {}
	for battle_index in 64:
		GameState.run_battles_won = battle_index
		var elite_battle := Battle.new(GameState.create_battle_player(), Config.enemies["all_nighter_king"])
		var affix_id := elite_battle.get_elite_affix_id()
		assert(Battle.ELITE_AFFIXES.has(affix_id), "精英遭遇应从受控词缀表选择")
		assert(not elite_battle.get_elite_affix_text().is_empty(), "精英词缀应提供可读名称与说明")
		seen_affixes[affix_id] = true
		match affix_id:
			"iron_wall":
				assert(elite_battle.enemy.shield == 14, "铁壁开题应提供 14 点开场护盾")
			"rapid_fire":
				assert(elite_battle._elite_damage_bonus == 3, "连环追问应提供 3 点直接伤害加成")
			"high_pressure":
				assert(elite_battle.player.get_status_stacks("pressure") == 2, "高压入场应施加 2 层玩家压力")
			"counter_review":
				assert(elite_battle.enemy.get_status_stacks("counter") == 2, "反制评审应提供 2 层反击")
	assert(seen_affixes.keys().size() == 4, "不同局次应覆盖四种精英词缀")

	GameState.run_battles_won = 5
	var deterministic_a := Battle.new(GameState.create_battle_player(), Config.enemies["sports_ace"])
	var deterministic_b := Battle.new(GameState.create_battle_player(), Config.enemies["sports_ace"])
	assert(deterministic_a.get_elite_affix_id() == deterministic_b.get_elite_affix_id(), "同一局次与敌人的词缀应可确定复现")


func _test_ai_decision_whitelist() -> void:
	GameState.start_run("computer")
	var battle := Battle.new(GameState.create_battle_player(), Config.enemies["ai_interviewer"])
	var allowed_ids: Array[String] = []
	for action in Config.enemies["ai_interviewer"].actions:
		allowed_ids.append(str(action.get("id", "")))
	assert(not battle.set_ai_decision("delete_player_save", "非法行动", ""), "AI 返回白名单外行动时必须拒绝")
	assert(battle.get_enemy_intent_id() in allowed_ids, "非法行动应回落到白名单策略")
	assert(battle.set_ai_decision("ask_algorithm", "准备算法追问。", ""), "白名单行动应被接受")
	assert(battle.get_enemy_intent_id() == "ask_algorithm", "合法行动应成为当前意图")


func _test_rule_integrity_regressions() -> void:
	var status_target := Character.new("target", "测试目标", 30)
	status_target.add_status("resistance", 1)
	status_target.add_status("pressure", 3)
	assert(not status_target.has_status("pressure"), "抗压应抵消下一次完整的负面状态施加")
	assert(not status_target.has_status("resistance"), "抗压生效后应消耗一层")

	GameState.start_run("computer")
	GameState.add_pending_buff("shield", 8)
	GameState.add_pending_buff("resistance", 1)
	var buffed_player := GameState.create_battle_player()
	var buffed_battle := Battle.new(buffed_player, Config.enemies["gpa_anxiety"])
	assert(buffed_player.shield == 8, "临时护盾应作为真实护盾带入下一场战斗")
	assert(buffed_player.get_status_stacks("resistance") == 1, "临时抗压应带入下一场战斗")
	buffed_battle = null

	GameState.start_run("computer")
	var bleeding_player := GameState.create_battle_player()
	var bleeding_battle := Battle.new(bleeding_player, Config.enemies["gpa_anxiety"])
	bleeding_player.add_status("bleed", 2)
	bleeding_battle._enemy_intent = {"id": "shield", "value": 1}
	var hp_before_bleed := bleeding_player.hp
	bleeding_battle.end_player_turn()
	assert(hp_before_bleed - bleeding_player.hp == 6, "玩家流血应在下个玩家回合造成每层 3 点伤害")
	assert(bleeding_player.get_status_stacks("bleed") == 1, "玩家流血结算后应减少一层")

	GameState.start_run("computer")
	var limited_player := GameState.create_battle_player()
	limited_player.deck.clear()
	limited_player.draw_pile.clear()
	limited_player.discard_pile.clear()
	limited_player.hand.clear()
	for _i in 10:
		limited_player.draw_pile.append(Config.cards["strike"])
	var boss_battle := Battle.new(limited_player, Config.enemies["employment_pressure"])
	boss_battle._enemy_intent = {"id": "hand_limit", "value": 3}
	boss_battle.end_player_turn()
	assert(limited_player.hand.size() == 3, "Boss 手牌限制应约束下一玩家回合的实际抽牌")

	GameState.start_run("computer")
	var revision_player := GameState.create_battle_player()
	var reviewer_battle := Battle.new(revision_player, Config.enemies["paper_reviewer"])
	reviewer_battle._enemy_intent = {"id": "demand_revision"}
	reviewer_battle.end_player_turn()
	assert(revision_player.hand.size() == 1, "忽略要求大修时应把下一回合抽牌压至 1 张")

	GameState.start_run("computer")
	GameState.run_damage_dealt = 0
	var damage_player := GameState.create_battle_player()
	var damage_battle := Battle.new(damage_player, Config.enemies["gpa_anxiety"])
	damage_battle.enemy.gain_shield(4)
	damage_player.hand = [Config.cards["strike"]]
	damage_battle.energy = 3
	var enemy_hp_before := damage_battle.enemy.hp
	assert(damage_battle.play_card(0), "伤害统计回归测试应能正常出牌")
	var actual_hp_loss := enemy_hp_before - damage_battle.enemy.hp
	assert(GameState.run_damage_dealt == actual_hp_loss, "伤害统计应只记录护盾结算后的实际生命损失")

	var previous_ai_enabled := Settings.ai_enabled
	Settings.ai_enabled = true
	GameState.start_run("computer")
	var ai_battle := Battle.new(GameState.create_battle_player(), Config.enemies["ai_interviewer"])
	var old_token := ai_battle.get_pending_ai_request_token()
	ai_battle._enemy_intent = {"id": "silent_observe"}
	ai_battle.end_player_turn()
	var current_token := ai_battle.get_pending_ai_request_token()
	var current_intent := ai_battle.get_enemy_intent_id()
	assert(current_token > old_token, "AI 每个回合应生成递增的请求标识")
	assert(not ai_battle.set_ai_decision("ask_algorithm", "过期响应", "", old_token), "过期 AI 响应不得覆盖当前回合")
	assert(ai_battle.get_enemy_intent_id() == current_intent, "拒绝过期 AI 响应后应保留当前安全意图")
	Settings.ai_enabled = previous_ai_enabled


func _test_reward_determinism_and_uniqueness() -> void:
	GameState.start_run("computer")
	var rng_a := RandomNumberGenerator.new()
	var rng_b := RandomNumberGenerator.new()
	rng_a.seed = 20260718
	rng_b.seed = 20260718
	var rewards_a := RewardGenerator.generate_rewards("computer", rng_a, true)
	var rewards_b := RewardGenerator.generate_rewards("computer", rng_b, true)
	assert(rewards_a == rewards_b, "相同种子应生成完全一致的奖励候选")

	var elite_card_pool := RewardGenerator._get_card_pool("computer", true)
	var card_ids := {}
	for card in elite_card_pool:
		assert(not card_ids.has(card.id), "精英卡池不应重复加入稀有卡: %s" % card.id)
		card_ids[card.id] = true

	GameState.run_relic_ids = RelicCatalog.all_ids()
	GameState.run_relic_ids.erase("mentor_letter")
	var relic_rng := RandomNumberGenerator.new()
	relic_rng.seed = 17
	for reward in RewardGenerator.generate_rewards("computer", relic_rng, true):
		if int(reward.get("type", -1)) == RewardGenerator.RewardType.RELIC:
			assert(str(reward.get("relic_id", "")) == "mentor_letter", "遗物奖励不得重复发放已持有遗物")


func _test_seeded_run_reproducibility() -> void:
	var snapshot_a := _seeded_run_snapshot(20260718)
	var snapshot_b := _seeded_run_snapshot(20260718)
	var snapshot_c := _seeded_run_snapshot(20260719)
	assert(snapshot_a == snapshot_b, "相同局种子应复现牌序、事件、奖励、词缀与敌人意图")
	assert(snapshot_a != snapshot_c, "不同局种子应至少改变一项可观察的随机结果")
	assert(GameState.seed_from_text("") == 0, "空种子输入应请求随机开局")
	assert(GameState.seed_from_text("314159") == 314159, "数字种子应可直接分享复现")
	assert(GameState.seed_from_text("seed") == -1, "非数字种子应被输入校验拒绝")


func _seeded_run_snapshot(seed: int) -> Dictionary:
	GameState.start_run("computer", seed, 0)
	GameState.player_stats["current_enemy_id"] = "all_nighter_king"
	var player := GameState.create_battle_player()
	var deck_order: Array[String] = []
	for card in player.draw_pile:
		deck_order.append(str(card.id))
	var battle := Battle.new(player, Config.enemies["all_nighter_king"])
	var event_rng := GameState.make_run_rng("campus_event:dorm", 100)
	var event := EventHandler.pick_random_event("dorm", event_rng)
	var reward_rng := GameState.make_run_rng("reward:computer", 0)
	var rewards := RewardGenerator.generate_rewards("computer", reward_rng, false)
	var reward_signature: Array[String] = []
	for reward in rewards:
		var card_ids: Array[String] = []
		for card in reward.get("options", []):
			card_ids.append(str(card.id))
		reward_signature.append("%s|%s|%s|%s|%s|%s|%s" % [
			reward.get("type", -1),
			",".join(card_ids),
			reward.get("stat", ""),
			reward.get("status_id", ""),
			reward.get("relic_id", ""),
			reward.get("value", 0),
			reward.get("credits", 0),
		])
	return {
		"deck_order": deck_order,
		"intent": battle.get_enemy_intent_id(),
		"elite_affix": battle.get_elite_affix_id(),
		"event": event.id if event != null else "",
		"rewards": reward_signature,
	}


func _test_difficulty_ladder_rules() -> void:
	GameState.start_run("computer", 77, 0)
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var standard_player := GameState.create_battle_player()
	var standard_battle := Battle.new(standard_player, Config.enemies["gpa_anxiety"])
	standard_battle._enemy_intent = {"id": "attack", "value": 5}
	var standard_window := standard_battle.begin_defense_window()
	assert(standard_battle.enemy.max_hp == Config.enemies["gpa_anxiety"].hp, "标准生存不应缩放敌人生命")
	assert(not standard_player.has_status("pressure"), "标准生存不应附加开场压力")

	GameState.start_run("computer", 77, 3)
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var hard_player := GameState.create_battle_player()
	var hard_battle := Battle.new(hard_player, Config.enemies["gpa_anxiety"])
	hard_battle._enemy_intent = {"id": "attack", "value": 5}
	var hard_window := hard_battle.begin_defense_window()
	assert(
		hard_battle.enemy.max_hp == int(round(float(Config.enemies["gpa_anxiety"].hp) * 2.0)),
		"唯一席位应把敌人生命提高 100%"
	)
	assert(hard_player.get_status_stacks("pressure") == 3, "唯一席位应从 3 层压力开战")
	assert(
		float(hard_window.get("duration", 0.0)) < float(standard_window.get("duration", 0.0)),
		"高阶挑战应压缩答辩反应时间"
	)
	assert(
		float(hard_window.get("perfect_width", 0.0)) < float(standard_window.get("perfect_width", 0.0)),
		"高阶挑战应缩小精准反驳区间"
	)

	GameState.start_run("computer", 77, 3)
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var damage_player := GameState.create_battle_player()
	var damage_battle := Battle.new(damage_player, Config.enemies["gpa_anxiety"])
	damage_player.shield = 0
	damage_player.hp = 200
	damage_battle._enemy_intent = {"id": "attack", "value": 5}
	var hp_before := damage_player.hp
	damage_battle.end_player_turn()
	assert(hp_before - damage_player.hp == 85, "唯一席位中忽略攻击意图会叠加压力与五倍惩罚")

	GameState.start_run("computer", 77, 0)
	var standard_credits := GameState.credits
	GameState.record_enemy_defeat("gpa_anxiety", "绩点焦虑者", "normal")
	standard_credits = GameState.credits - standard_credits
	GameState.start_run("computer", 77, 3)
	var challenge_credits := GameState.credits
	GameState.record_enemy_defeat("gpa_anxiety", "绩点焦虑者", "normal")
	challenge_credits = GameState.credits - challenge_credits
	assert(challenge_credits == int(round(float(standard_credits) * 1.5)), "最高挑战的战斗资源收益应提高 50%")
	GameState.run_hp = GameState.run_max_hp - 20
	assert(GameState.heal_run(10) == 5, "最高挑战的校内恢复应降低 50%")

	var previous_highest := Achievements.highest_cleared_difficulty
	Achievements.highest_cleared_difficulty = -1
	assert(Achievements.get_max_unlocked_difficulty() == 0, "新档只应开放标准生存")
	Achievements.highest_cleared_difficulty = 0
	assert(Achievements.get_max_unlocked_difficulty() == 1, "通关标准生存后应开放高压答辩")
	Achievements.highest_cleared_difficulty = 3
	assert(Achievements.get_max_unlocked_difficulty() == 3, "挑战阶梯不得越过最高档")
	Achievements.highest_cleared_difficulty = previous_highest


func _test_defense_window_core() -> void:
	GameState.start_run("computer")
	var base_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	base_battle._enemy_intent = {"id": "attack", "value": 10}
	var base_context := base_battle.begin_defense_window()
	assert(base_context.get("enabled", false), "攻击意图应开启答辩窗口")
	assert(base_battle.is_defense_window_open(), "答辩窗口开启后应锁定出牌")
	assert(not base_battle.can_play_card(0), "答辩窗口中不得继续打出卡牌")

	GameState.start_run("computer")
	var control_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	control_battle._enemy_intent = {"id": "attack", "value": 10}
	control_battle._turn_card_types = ["control", "defense"]
	var control_context := control_battle.begin_defense_window()
	assert(
		float(control_context.get("perfect_width", 0.0)) > float(base_context.get("perfect_width", 0.0)),
		"控制牌应扩大精准反驳窗口"
	)
	assert(int(control_context.get("brace_shield", 0)) > int(base_context.get("brace_shield", 0)), "防御牌应强化正面招架")

	GameState.start_run("computer")
	var dodge_player := GameState.create_battle_player()
	var dodge_battle := Battle.new(dodge_player, Config.enemies["gpa_anxiety"])
	dodge_battle._enemy_intent = {"id": "attack", "value": 10}
	var dodge_context := dodge_battle.begin_defense_window()
	var dodge_hp_before := dodge_player.hp
	assert(dodge_battle.resolve_defense_window("dodge", dodge_context), "安全换位应能完成敌方回合")
	assert(dodge_hp_before - dodge_player.hp == 5, "安全换位应把直接伤害降低 50%")
	assert(GameState.run_successful_dodges == 1, "成功换位应写入本局动作统计")

	GameState.start_run("computer")
	var control_player := GameState.create_battle_player()
	var pressure_battle := Battle.new(control_player, Config.enemies["gpa_anxiety"])
	pressure_battle._enemy_intent = {"id": "stack_pressure", "value": 3}
	var pressure_context := pressure_battle.begin_defense_window()
	pressure_battle.resolve_defense_window("dodge", pressure_context)
	assert(not control_player.has_status("pressure"), "安全换位应避开敌方控制效果")

	GameState.start_run("computer")
	var perfect_player := GameState.create_battle_player()
	var perfect_battle := Battle.new(perfect_player, Config.enemies["gpa_anxiety"])
	perfect_battle._enemy_intent = {"id": "heavy_attack", "value": 12}
	perfect_battle._turn_card_types = ["attack", "control"]
	var perfect_context := perfect_battle.begin_defense_window()
	var perfect_hp_before := perfect_player.hp
	var enemy_hp_before := perfect_battle.enemy.hp
	perfect_battle.resolve_defense_window("perfect", perfect_context)
	assert(perfect_player.hp == perfect_hp_before, "精准反驳应完全打断敌方行动")
	assert(enemy_hp_before - perfect_battle.enemy.hp == int(perfect_context.get("counter_damage", 0)), "精准反驳应按本回合出牌形成反击")
	assert(perfect_battle.energy == perfect_battle.max_energy + 1, "精准反驳应奖励下一回合 1 点能量")
	assert(GameState.run_perfect_rebuttals == 1, "精准反驳应写入本局动作统计")

	GameState.start_run("computer")
	var passive_battle := Battle.new(GameState.create_battle_player(), Config.enemies["seat_grabber"])
	passive_battle._enemy_intent = {"id": "shield", "value": 8}
	assert(not passive_battle.begin_defense_window().get("enabled", false), "纯防御意图不应强制进入动作窗口")


func _test_defense_window_presentation() -> void:
	var previous_ai_enabled := Settings.ai_enabled
	Settings.ai_enabled = false
	GameState.start_run("computer")
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var packed := load("res://src/ui/screens/battle.tscn") as PackedScene
	var screen := packed.instantiate()
	add_child(screen)
	await get_tree().process_frame
	screen._battle._enemy_intent = {"id": "attack", "value": 10, "description": "测试追问"}
	screen._on_end_turn()
	assert(screen.defense_window.visible, "结束回合遇到攻击意图时应展示答辩窗口")
	assert(screen._battle.state == Battle.BattleState.PLAYER_TURN, "答辩窗口确认前不得提前结算敌方行动")
	assert(screen.battle_stage.get_node("LaneZones").visible, "答辩窗口应在舞台显示三条站位区")
	var danger_lane := int(screen._defense_context.get("danger_lane", 1))
	screen._set_defense_lane((danger_lane + 1) % 3)
	screen._resolve_defense_window(true)
	assert(not screen.defense_window.visible, "确认站位后应关闭答辩窗口")
	assert(not screen.battle_stage.get_node("LaneZones").visible, "动作结算后应收起站位区")
	assert(screen._battle.state == Battle.BattleState.PLAYER_TURN, "动作结算后应正常进入下一玩家回合")
	screen.queue_free()
	await get_tree().process_frame
	Settings.ai_enabled = previous_ai_enabled


func _test_potion_system() -> void:
	assert(PotionCatalog.all_ids().size() == 5, "能力药水目录应包含五种基础药水")
	GameState.start_run("computer")
	assert(GameState.add_potion("energy_drink"), "空药水槽应能装入能力药水")
	assert(GameState.add_potion("emergency_bandage"), "第二个药水槽应可用")
	assert(GameState.add_potion("defense_notes"), "第三个药水槽应可用")
	assert(not GameState.add_potion("bug_injector"), "三槽已满时不得继续装入药水")
	assert(not GameState.add_potion("missing_potion"), "未知药水不得写入本局背包")

	var battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	var energy_before := battle.energy
	assert(battle.use_potion(0), "能量饮应能在玩家回合使用")
	assert(battle.energy == energy_before + 2, "能量饮应只增加本回合 2 点能量")
	assert(GameState.run_potion_ids == ["emergency_bandage", "defense_notes"], "使用后应消耗对应槽位并前移剩余药水")

	var potion_count_before := GameState.run_potion_ids.size()
	assert(not battle.use_potion(0), "满生命时紧急绷带应不可使用")
	assert(GameState.run_potion_ids.size() == potion_count_before, "不可使用的药水不得被消耗")
	battle.player.hp -= 15
	assert(battle.use_potion(0), "受伤后紧急绷带应可使用")
	assert(battle.player.max_hp - battle.player.hp == 3, "紧急绷带应恢复 12 点生命且不溢出")

	GameState.start_run("computer")
	var baseline_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	baseline_battle._enemy_intent = {"id": "attack", "value": 10}
	var baseline_context := baseline_battle.begin_defense_window()
	assert(bool(baseline_context.get("enabled", false)), "攻击意图应生成基础答辩窗口")

	GameState.run_potion_ids = ["defense_notes"]
	var boosted_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	boosted_battle._enemy_intent = {"id": "attack", "value": 10}
	assert(not boosted_battle.is_intent_response_met(), "未出防御牌前不应完成攻击意图应对")
	assert(boosted_battle.use_potion(0), "模拟答辩提纲应能强化下一次窗口")
	assert(not boosted_battle.is_intent_response_met(), "药水不得替代防御牌完成敌方意图应对")
	var boosted_context := boosted_battle.begin_defense_window()
	assert(
		float(boosted_context.get("duration", 0.0)) > float(baseline_context.get("duration", 0.0)),
		"模拟答辩提纲应延长下一次答辩窗口"
	)
	assert(
		float(boosted_context.get("perfect_width", 0.0)) > float(baseline_context.get("perfect_width", 0.0)),
		"模拟答辩提纲应扩大精准区"
	)


func _test_deck_shaping_system() -> void:
	GameState.start_run("computer")
	var deck_size_before := GameState.deck_card_ids.size()
	var upgrade_index := -1
	for deck_index in GameState.deck_card_ids.size():
		var card = Config.cards.get(GameState.deck_card_ids[deck_index])
		if card != null and not card.effects.is_empty() and int(card.effects[0].value) > 0:
			upgrade_index = deck_index
			break
	assert(upgrade_index >= 0, "初始牌组应至少包含一张有数值效果的卡")
	var card_id := GameState.deck_card_ids[upgrade_index]
	var base_card = Config.cards[card_id]
	var base_cost := int(base_card.cost)
	var base_name := str(base_card.name)
	var base_effect_value := int(base_card.effects[0].value)
	assert(GameState.upgrade_card_in_deck(upgrade_index), "未升级的牌组卡应可强化")
	assert(not GameState.upgrade_card_in_deck(upgrade_index), "同一张牌不得重复强化")
	var battle_player := GameState.create_battle_player()
	var upgraded_card = battle_player.deck[upgrade_index]
	assert(str(upgraded_card.name) == "%s+" % base_name, "升级牌应显示 + 标记")
	assert(int(upgraded_card.cost) == base_cost, "常规数值升级不应绕过原有能量约束")
	assert(int(upgraded_card.effects[0].value) > base_effect_value, "升级牌的基础数值应获得强化")
	assert(
		int(Config.cards[card_id].cost) == base_cost
			and int(Config.cards[card_id].effects[0].value) == base_effect_value
			and str(Config.cards[card_id].name) == base_name,
		"本局升级不得污染全局卡牌原型"
	)

	var second_upgrade_index := mini(upgrade_index + 2, GameState.deck_card_ids.size() - 1)
	if second_upgrade_index == upgrade_index:
		second_upgrade_index = upgrade_index - 1
	assert(GameState.upgrade_card_in_deck(second_upgrade_index), "另一张牌应可独立升级")
	var removed_index := mini(upgrade_index, second_upgrade_index)
	var shifted_original_index := maxi(upgrade_index, second_upgrade_index)
	assert(not GameState.remove_card_from_deck(removed_index).is_empty(), "牌组大于下限时应可移除指定卡")
	assert(GameState.deck_card_ids.size() == deck_size_before - 1, "删牌应仅移除一张牌")
	assert(GameState.is_card_upgraded(shifted_original_index - 1), "删除较前卡牌后，后方升级索引应同步前移")
	while GameState.deck_card_ids.size() > GameState.MIN_DECK_SIZE:
		GameState.remove_card_from_deck(GameState.deck_card_ids.size() - 1)
	assert(GameState.remove_card_from_deck(0).is_empty(), "牌组达到下限后不得继续删除")


func _test_relic_presentation() -> void:
	var previous_ai_enabled := Settings.ai_enabled
	Settings.ai_enabled = false
	GameState.start_run("computer")
	GameState.run_relic_ids = ["gym_bracelet", "mentor_letter"]
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var packed := load("res://src/ui/screens/battle.tscn") as PackedScene
	var screen := packed.instantiate()
	add_child(screen)
	await get_tree().process_frame
	assert(screen.relic_grid.get_child_count() == 2, "战斗界面应逐件显示当前遗物")
	var first_relic_button := screen.relic_grid.get_child(0) as Button
	assert(first_relic_button != null and not first_relic_button.text.is_empty(), "遗物栏应使用可辨识图标")
	assert("健身房手环" in first_relic_button.tooltip_text, "遗物图标应能查看名称与完整效果")
	screen._battle.notify_relic_triggered("gym_bracelet", "健身房手环：测试触发反馈")
	await get_tree().process_frame
	assert(screen.relic_toast.visible, "遗物触发时应展示独立战斗反馈")
	assert("健身房手环" in screen.relic_toast_label.text, "遗物反馈应说明具体触发来源")
	screen.queue_free()
	await get_tree().process_frame
	Settings.ai_enabled = previous_ai_enabled


func _test_potion_presentation() -> void:
	var previous_ai_enabled := Settings.ai_enabled
	Settings.ai_enabled = false
	GameState.start_run("computer")
	GameState.run_potion_ids = ["energy_drink", "defense_notes", "bug_injector"]
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var packed := load("res://src/ui/screens/battle.tscn") as PackedScene
	var screen := packed.instantiate()
	add_child(screen)
	await get_tree().process_frame
	assert(screen.potion_bar.get_child_count() == GameState.POTION_CAPACITY, "战斗界面应固定展示三个药水槽")
	var first_potion_button := screen.potion_bar.get_child(0) as Button
	assert(first_potion_button != null and first_potion_button.text == "能", "药水槽应显示可辨识图标")
	assert("浓缩能量饮" in first_potion_button.tooltip_text, "药水图标应能查看名称与完整效果")
	screen._on_potion_pressed(0)
	await get_tree().process_frame
	assert(GameState.run_potion_ids == ["defense_notes", "bug_injector"], "战斗界面使用药水后应刷新槽位")
	assert(screen.relic_toast.visible and "能量" in screen.relic_toast_label.text, "使用药水时应展示独立战斗反馈")
	screen.queue_free()
	await get_tree().process_frame
	Settings.ai_enabled = previous_ai_enabled


func _test_ai_native_presentation() -> void:
	var previous_ai_enabled := Settings.ai_enabled
	Settings.ai_enabled = false
	GameState.start_run("computer")
	GameState.player_stats["current_enemy_id"] = "ai_interviewer"
	var packed := load("res://src/ui/screens/battle.tscn") as PackedScene
	var screen := packed.instantiate()
	add_child(screen)
	await get_tree().process_frame
	assert(screen.get_node("AIBanner").visible, "AI 精英战应显示顶部警示横幅")
	assert(screen.get_node("AIProfilePanel").visible, "AI 精英战应显示敌人档案")
	assert(screen.get_node("AIChatBubble").visible, "AI 精英战应显示策略气泡")
	assert(screen.get_node("Arena/AIPressureZone").visible, "AI 精英战应显示舞台压力区")
	assert(screen.get_node("AIActionsPanel/ActionsVBox/ActionsList").get_child_count() == 5, "AI 精英战应显示完整白名单行动")
	var state_text: String = screen.get_node("AIChatBubble/BubbleVBox/AIStateLabel").text
	assert("离线策略已就绪" in state_text, "AI 关闭时应明确展示可继续战斗的离线策略")
	screen._on_ai_decision_received("delete_player_save", "非法行动", "", "remote")
	var allowed_ids: Array[String] = []
	for action in Config.enemies["ai_interviewer"].actions:
		allowed_ids.append(str(action.get("id", "")))
	assert(screen._battle.get_enemy_intent_id() in allowed_ids, "AI 非法行动应在界面层回落到白名单策略")
	assert("安全策略已接管" in screen.get_node("AIChatBubble/BubbleVBox/AIStateLabel").text, "非法行动不应向玩家暴露技术错误")
	screen._on_ai_decision_failed()
	assert("离线策略已就绪" in screen.get_node("AIChatBubble/BubbleVBox/AIStateLabel").text, "AI 超时应切换为可继续战斗的离线策略")
	screen.queue_free()
	await get_tree().process_frame

	GameState.player_stats["current_enemy_id"] = "paper_reviewer"
	var reviewer_screen := packed.instantiate()
	add_child(reviewer_screen)
	await get_tree().process_frame
	assert(reviewer_screen.get_node("AIProfilePanel/ProfileVBox/ProfileTitle").text == "论文审稿人", "第二种 AI Native 应展示独立档案")
	assert("审稿意见遗物" in reviewer_screen.get_node("AIProfilePanel/ProfileVBox/LootPreview").text, "论文审稿人应展示独立掉落")
	assert(reviewer_screen._enemy_res.actions[0].get("id", "") != Config.enemies["ai_interviewer"].actions[0].get("id", ""), "两种 AI Native 应使用不同白名单行动")
	reviewer_screen.queue_free()
	await get_tree().process_frame
	Settings.ai_enabled = previous_ai_enabled


func _test_campus_world() -> void:
	GameState.start_run("computer")
	var packed := load("res://src/ui/screens/campus_explore.tscn") as PackedScene
	assert(packed != null, "校园探索场景应可加载")
	var campus := packed.instantiate()
	add_child(campus)
	await get_tree().process_frame
	await get_tree().physics_frame

	var player := campus.get_node("World/Player") as CampusPlayer
	var hotspots := campus.get_node("World/Hotspots")
	var hud := campus.get_node("HUD") as ExploreHUD
	assert(player != null, "校园场景应包含可移动玩家")
	assert(hotspots.get_child_count() == 5, "校园场景应接通五个建筑热点")
	assert(hud.main_title.text == "前往教学楼", "新局主目标应指向教学楼")
	var bag_button: Button = campus.get_node("HUD/TopBar/Margin/Row/BagButton")
	bag_button.pressed.emit()
	assert(hud.utility_panel.visible, "背包入口应打开基础面板")
	hud._close_utility()

	var start_position := player.global_position
	Input.action_press("move_up")
	for _frame in 6:
		await get_tree().physics_frame
	Input.action_release("move_up")
	assert(player.global_position.y < start_position.y, "玩家应能连续向上移动")

	player.global_position = Vector2(770, 500)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().process_frame
	var prompt: PanelContainer = campus.get_node("HUD/InteractionPrompt")
	assert(prompt.visible, "靠近建筑热点时应显示 E 交互提示")

	player.global_position = Vector2(615, 260)
	Input.action_press("move_up")
	for _frame in 30:
		await get_tree().physics_frame
	Input.action_release("move_up")
	assert(player.global_position.y >= 185.0, "玩家不应穿过教学楼碰撞区")
	var teaching := hotspots.get_node("Teaching") as CampusHotspot
	assert(campus._prepare_hotspot_activation(teaching), "教学楼热点应准备普通战斗")
	assert(GameState.player_stats.get("current_enemy_id", "") == "gpa_anxiety", "教学楼应接入绩点焦虑者战斗")

	var dorm := hotspots.get_node("Dorm") as CampusHotspot
	var events_before := GameState.run_events_resolved
	campus._pending_hotspot = dorm
	campus._pending_battle_after_event = campus._prepare_hotspot_activation(dorm)
	assert(campus._pending_battle_after_event, "首次宿舍路线应接入熬夜卷王")
	assert(GameState.player_stats.get("current_enemy_id", "") == "all_nighter", "宿舍首战敌人应正确")
	campus._open_hotspot_event(dorm)
	assert(hud.event_panel.visible, "宿舍热点应打开校园事件选择面板")
	campus._on_event_choice_selected(-1)
	assert(GameState.run_events_resolved == events_before + 1, "校园事件结算次数应写入局内状态")
	assert(hud.event_title.text == "事件结果", "选择后应显示事件结果反馈")
	campus._pending_battle_after_event = false
	campus._on_event_continue_requested()
	assert(not hud.event_panel.visible and player.controls_enabled, "取消排队战斗后应返回可移动校园")

	var library := hotspots.get_node("Library") as CampusHotspot
	assert(campus._prepare_hotspot_activation(library), "首次图书馆事件后应准备抢座学霸战")
	assert(GameState.player_stats.get("current_enemy_id", "") == "seat_grabber", "图书馆首战敌人应正确")
	var cafeteria := hotspots.get_node("Cafeteria") as CampusHotspot
	assert(campus._prepare_hotspot_activation(cafeteria), "食堂路线应接入甲方幻影")
	assert(GameState.player_stats.get("current_enemy_id", "") == "client_phantom", "食堂首战敌人应正确")
	var sports := hotspots.get_node("Sports") as CampusHotspot
	assert(campus._prepare_hotspot_activation(sports), "操场应先接入体育特长生资格战")
	assert(GameState.player_stats.get("current_enemy_id", "") == "sports_student", "操场首战敌人应正确")
	GameState.run_enemies_defeated.clear()
	for enemy_id in CampusRouteScript.all_route_enemy_ids():
		GameState.run_enemies_defeated.append({"id": enemy_id, "name": enemy_id, "type": "normal"})
	assert(campus._prepare_hotspot_activation(sports), "清空五区资格战后操场应解锁终局 Boss")
	assert(GameState.player_stats.get("current_enemy_id", "") == "employment_pressure", "操场终局应接入就业压力 Boss")
	var pressure_zone: Polygon2D = campus.get_node("World/PressureZone")
	assert(pressure_zone.polygon.size() == 4, "压力增加后世界层应出现危险区")
	assert(hud.vignette.pressure == GameState.run_progress, "屏幕边缘压力反馈应与局内状态同步")

	var saved_position := player.global_position
	campus.queue_free()
	await get_tree().process_frame
	assert(GameState.campus_player_position.distance_to(saved_position) < 0.1, "返回校园时应恢复玩家位置")


func _test_route_deck_services() -> void:
	GameState.start_run("computer")
	var packed := load("res://src/ui/screens/campus_explore.tscn") as PackedScene
	var campus := packed.instantiate()
	add_child(campus)
	await get_tree().process_frame
	var library = campus.hotspots.get_node("Library") as CampusHotspot
	GameState.run_enemies_defeated = [
		{"id": "seat_grabber", "name": "抢座学霸", "type": "normal"},
		{"id": "paper_reviewer", "name": "论文审稿人", "type": "ai_native"},
	]
	GameState.credits = 100
	GameState.run_spirit = GameState.run_max_spirit
	campus.hud.refresh()
	var route_hint_found := false
	for label in campus.hud.optional_list.get_children():
		if "图书馆" in str(label.text) and "可精修" in str(label.text):
			route_hint_found = true
	assert(route_hint_found, "牌组服务解锁后应在路线目标中对玩家可见")
	campus._pending_battle_after_event = false
	campus._pending_hotspot = library
	campus._open_hotspot_event(library)
	assert(campus.hud.deck_service_panel.visible, "清空图书馆路线后应出现一次牌组升级风险节点")
	assert(campus._pending_deck_service_mode == "upgrade", "图书馆路线服务应进入升级模式")
	var credits_before := GameState.credits
	var spirit_before := GameState.run_spirit
	campus._on_deck_service_selected(0)
	assert(GameState.is_card_upgraded(0), "图书馆精修应升级玩家选择的牌")
	assert(GameState.credits == credits_before - CampusExploreScript.UPGRADE_CREDIT_COST, "升级路线应扣除明确学分代价")
	assert(GameState.run_spirit == spirit_before - CampusExploreScript.UPGRADE_SPIRIT_COST, "升级路线应扣除明确精神代价")
	assert(GameState.has_event_flag("route_upgrade_used"), "升级路线一局只能结算一次")
	assert(campus.hud.event_panel.visible, "牌组服务结算后应展示风险收益结果")
	campus._on_event_continue_requested()

	var cafeteria = campus.hotspots.get_node("Cafeteria") as CampusHotspot
	GameState.run_enemies_defeated.append({"id": "client_phantom", "name": "甲方幻影", "type": "normal"})
	campus._pending_battle_after_event = false
	campus._pending_hotspot = cafeteria
	campus._open_hotspot_event(cafeteria)
	assert(campus.hud.deck_service_panel.visible, "清空食堂路线后应出现一次牌组精简风险节点")
	assert(campus._pending_deck_service_mode == "remove", "食堂路线服务应进入删牌模式")
	var deck_size_before := GameState.deck_card_ids.size()
	var hp_before := GameState.run_hp
	credits_before = GameState.credits
	campus._on_deck_service_selected(1)
	assert(GameState.deck_card_ids.size() == deck_size_before - 1, "食堂精简应移除玩家选择的牌")
	assert(GameState.credits == credits_before - CampusExploreScript.REMOVE_CREDIT_COST, "删牌路线应扣除明确学分代价")
	assert(GameState.run_hp == hp_before - CampusExploreScript.REMOVE_HP_COST, "删牌路线应扣除明确生命代价")
	assert(GameState.has_event_flag("route_remove_used"), "删牌路线一局只能结算一次")
	campus.queue_free()
	await get_tree().process_frame


func _test_reward_growth_loop() -> void:
	GameState.start_run("computer")
	GameState.campus_player_position = Vector2(734, 488)
	var saved_position := GameState.campus_player_position
	var packed := load("res://src/ui/screens/reward.tscn") as PackedScene
	var reward_screen := packed.instantiate()
	add_child(reward_screen)
	await get_tree().process_frame
	var max_hp_before := GameState.run_max_hp
	reward_screen._apply_reward({
		"type": RewardGenerator.RewardType.STAT_UP,
		"stat": "体能",
		"value": 1,
	})
	assert(GameState.run_max_hp == max_hp_before + 3, "体能奖励应只增加一次最大生命")
	reward_screen._apply_reward({
		"type": RewardGenerator.RewardType.RELIC,
		"relic_id": "mentor_letter",
	})
	assert(GameState.has_relic("mentor_letter"), "遗物奖励应写入本局背包")
	reward_screen._apply_reward({
		"type": RewardGenerator.RewardType.POTION,
		"potion_id": "bug_injector",
	})
	assert(GameState.run_potion_ids == ["bug_injector"], "药水奖励应写入本局三槽背包")
	var deck_before := GameState.deck_card_ids.size()
	reward_screen._on_card_picked("null_pointer")
	assert(GameState.deck_card_ids.size() == deck_before + 1, "卡牌奖励应加入当前牌组")
	assert(GameState.campus_player_position == saved_position, "奖励选择不应改写返回校园位置")
	assert("牌库 %d" % GameState.deck_card_ids.size() in reward_screen.run_summary.text, "奖励页顶部摘要应同步最新牌组")
	reward_screen.queue_free()
	await get_tree().process_frame


func _test_delivery_screen_flow() -> void:
	assert(
		GameState._screen_to_path(GameState.Screen.CAMPUS_EXPLORE) == "res://src/ui/screens/campus_explore.tscn",
		"局内探索状态应只指向可移动校园场景"
	)
	assert(not ResourceLoader.exists("res://src/ui/screens/map_explore.tscn"), "旧线性地图场景应已移除")

	var menu := (load("res://src/ui/screens/menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await get_tree().process_frame
	assert(menu.get_node("MenuSidebar/Margin/VBox/StartButton") is Button, "主菜单应提供开始游戏入口")
	assert(menu.get_node("MenuSidebar/Margin/VBox/AchievementsButton") is Button, "主菜单应提供成就入口")
	assert(menu.get_node("MenuSidebar/Margin/VBox/ProgressionButton") is Button, "主菜单应提供局外成长入口")
	assert("模因远征" in menu.get_node("MajorCallout/Margin/VBox/Stats").text, "主菜单应展示模因远征默认入口")
	assert("旧版档案" in menu.get_node("MajorCallout/Margin/VBox/Survivors").text, "主菜单应保留校园与版本回环入口")
	menu.queue_free()
	await get_tree().process_frame

	MetaProgression.reset_profile()
	var extraction_growth_snapshot := MetaProgression.create_profile_snapshot()
	var extraction_growth_profile := ExtractionMetaProfileScript.create_profile()
	extraction_growth_profile["recovery_credits"] = 180
	extraction_growth_profile["meme_samples"] = 7
	extraction_growth_profile["account_xp"] = 245
	extraction_growth_profile["settlements"] = {
		"delivery-success": {
			"success": true,
			"method": "fast",
			"credits_gain": 80,
			"samples_gain": 7,
			"account_xp_gain": 35,
			"settled_at": 2,
		},
		"delivery-failed": {
			"success": false,
			"method": "",
			"credits_gain": 0,
			"samples_gain": 0,
			"account_xp_gain": 5,
			"settled_at": 1,
		},
	}
	extraction_growth_snapshot["extraction_profile"] = extraction_growth_profile
	assert(MetaProgression.restore_profile_snapshot(extraction_growth_snapshot), "成长界面测试档案必须可恢复")
	var progression := (load("res://src/ui/screens/meta_progression.tscn") as PackedScene).instantiate()
	add_child(progression)
	await get_tree().process_frame
	assert(progression.talent_list.get_child_count() == 3, "成长界面应展示账号等级、带出率与下级权限")
	assert(progression.equipment_list.get_child_count() == 4, "成长界面应展示远征装备、蓝图、元精与三槽整备")
	assert(progression.upgrade_list.get_child_count() == 2, "成长界面应读取真实的最近远征结算")
	assert("回收信用 180" in progression.gold_label.text, "成长界面应展示模因远征回收信用")
	assert("成功带出 1 局" in progression.status_label.text, "成长界面应展示真实带出统计")
	assert(progression.armory_button is Button, "成长界面应提供远征仓库入口")
	progression.queue_free()
	await get_tree().process_frame

	var major_select := (load("res://src/ui/screens/major_select.tscn") as PackedScene).instantiate()
	add_child(major_select)
	await get_tree().process_frame
	assert(major_select.get_node("SelectorPanel/Margin/VBox/CardsContainer").get_child_count() == 5, "专业选择应完整展示五个预设专业")
	major_select.queue_free()
	await get_tree().process_frame

	GameState.start_run("arts")
	GameState.player_stats["current_enemy_id"] = "employment_pressure"
	var boss_battle := Battle.new(GameState.create_battle_player(), Config.enemies["employment_pressure"])
	boss_battle.enemy.hp = 1
	boss_battle.player.hand = [Config.cards["strike"]]
	boss_battle.energy = 3
	assert(boss_battle.play_card(0), "终局 Boss 应可正常接收卡牌结算")
	assert(boss_battle.state == Battle.BattleState.PLAYER_WON, "终局 Boss 生命归零后应进入胜利状态")
	boss_battle = null

	GameState.player_stats["last_battle_victory"] = true
	GameState.player_stats["last_enemy_was_ai"] = false
	var result_screen := (load("res://src/ui/screens/result.tscn") as PackedScene).instantiate()
	add_child(result_screen)
	await get_tree().process_frame
	assert(result_screen.get_node("VBoxContainer/TitleLabel").text == "唯一上岸者", "终局胜利应进入唯一上岸者结算")
	assert("通关总结" in result_screen.get_node("VBoxContainer/ContinueButton").text, "终局结算应通向本局总结")
	result_screen.queue_free()
	await get_tree().process_frame

	GameState.player_stats["last_battle_victory"] = false
	var summary_screen := (load("res://src/ui/screens/run_summary.tscn") as PackedScene).instantiate()
	add_child(summary_screen)
	await get_tree().process_frame
	assert("战斗数据" in summary_screen.get_node("Scroll/BodyLabel").text, "本局总结应展示战斗统计")
	assert("通过了终极答辩" in summary_screen._build_summary(true), "通关总结应包含终极答辩文案")
	summary_screen.queue_free()
	await get_tree().process_frame

	var achievements_screen := (load("res://src/ui/screens/achievements.tscn") as PackedScene).instantiate()
	add_child(achievements_screen)
	await get_tree().process_frame
	assert(achievements_screen.get_node("Tabs").get_child_count() == 3, "成就页应按远征、档案、协议三个模因分类")
	assert(achievements_screen.get_node("Scroll/List").get_child_count() > 0, "成就页应展示成就项目")
	assert("成就档案" in achievements_screen.get_node("TitleLabel").text, "成就页不得继续显示校园挑战阶梯")
	assert(Achievements.is_unlocked("mx_first_extraction"), "真实成功带出记录必须点亮模因远征成就")
	achievements_screen.queue_free()
	await get_tree().process_frame
	MetaProgression.reset_profile()


func _test_settings_overlay_preserves_run_scene() -> void:
	GameState.start_run("computer")
	GameState.player_stats["current_enemy_id"] = "gpa_anxiety"
	var battle_screen := (load("res://src/ui/screens/battle.tscn") as PackedScene).instantiate()
	add_child(battle_screen)
	await get_tree().process_frame
	var battle_before: Battle = battle_screen._battle
	battle_before.energy = 1
	battle_before.enemy.hp -= 3
	var enemy_hp_before := battle_before.enemy.hp
	var hand_before := battle_before.player.hand.duplicate()

	GameState.current_screen = GameState.Screen.BATTLE
	GameState.change_screen(GameState.Screen.SETTINGS)
	await get_tree().process_frame
	var overlay := get_tree().current_scene.get_node_or_null("SettingsOverlay")
	assert(overlay != null, "局内设置应作为当前场景上的覆盖层打开")
	assert(get_tree().paused, "打开局内设置时应暂停背景场景")
	assert(battle_screen._battle == battle_before, "打开设置不应重建战斗对象")
	assert(battle_screen._battle.energy == 1, "打开设置不应重置当前能量")
	assert(battle_screen._battle.enemy.hp == enemy_hp_before, "打开设置不应重置敌人生命")
	assert(battle_screen._battle.player.hand == hand_before, "打开设置不应重抽当前手牌")

	GameState.return_from_settings()
	await get_tree().process_frame
	assert(not get_tree().paused, "关闭局内设置后应恢复暂停前状态")
	assert(GameState.current_screen == GameState.Screen.BATTLE, "关闭设置应返回来源场景状态")
	assert(is_instance_valid(battle_screen) and battle_screen._battle == battle_before, "关闭设置后应继续同一场战斗")
	battle_screen.queue_free()
	await get_tree().process_frame

func _test_custom_major() -> void:
	var custom := MajorResource.new()
	custom.id = "custom_test"
	custom.name = "测试专业"
	custom.description = "测试"
	custom.stats = {"学识": 10, "体能": 5, "专注": 5, "表达": 5, "创造": 5, "社交": 5, "抗压": 5, "资源": 5}
	custom.active_skill = {"id": "emergency_suture", "name": "紧急缝合", "description": "治疗"}
	custom.passive_skill = {"id": "anatomy_familiarity", "name": "人体结构熟悉", "description": "弱点"}
	custom.starter_deck = ["strike", "defend"]

	Config.majors[custom.id] = custom
	assert(Config.majors.has("custom_test"), "自定义专业应被加入配置")
	assert(Config.majors["custom_test"].name == "测试专业", "自定义专业名称错误")
	GameState.start_run(custom.id)
	var snapshot := GameState.create_run_save_snapshot(GameState.Screen.CAMPUS_EXPLORE)
	assert(snapshot.has("custom_major"), "自定义专业的一局存档应包含专业定义")
	Config.majors.erase(custom.id)
	assert(GameState.restore_run_save_snapshot(snapshot), "自定义专业应能从版本化存档恢复")
	assert(Config.majors.has(custom.id) and Config.majors[custom.id].name == custom.name, "恢复存档时应重建自定义专业")


func _test_run_state_persistence() -> void:
	GameState.start_run("computer")
	GameState.permanent_stats["体能"] = 1
	GameState.permanent_stats["抗压"] = 1
	GameState.run_max_hp += 3
	GameState.run_hp = GameState.run_max_hp
	GameState.run_max_spirit += 5
	GameState.run_spirit = GameState.run_max_spirit
	var expected_max_hp := GameState.run_max_hp
	var expected_max_spirit := GameState.run_max_spirit

	var first_player := GameState.create_battle_player()
	assert(first_player.max_hp == expected_max_hp, "战斗角色不应重复叠加体能生命")
	assert(first_player.max_spirit == expected_max_spirit, "战斗角色不应重复叠加抗压精神")
	GameState.sync_from_battle_character(first_player)

	var second_player := GameState.create_battle_player()
	assert(second_player.max_hp == expected_max_hp, "跨战斗最大生命不应继续增长")
	assert(second_player.max_spirit == expected_max_spirit, "跨战斗最大精神不应继续增长")


func _test_run_save_roundtrip() -> void:
	GameState.start_run("finance", 424242, 2)
	assert(GameState.current_world_id == "campus", "未显式指定时应进入校园世界")
	assert(GameState.player_character_id == "finance", "通用角色身份应兼容现有专业身份")
	GameState.run_hp -= 11
	GameState.run_progress = 4
	GameState.day_count = 3
	GameState.permanent_stats["资源"] = 2
	GameState.pending_buffs.clear()
	GameState.pending_buffs.append({"status_id": "shield", "stacks": 6})
	GameState.run_relic_ids.clear()
	GameState.run_relic_ids.append("mentor_letter")
	GameState.run_potion_ids = ["calming_capsule", "bug_injector"]
	assert(GameState.upgrade_card_in_deck(1), "存档测试应准备一张升级牌")
	GameState.run_event_flags.clear()
	GameState.run_event_flags.append_array(["study_group", "event:pop_quiz"])
	GameState.campus_player_position = Vector2(734, 488)
	GameState.campus_visited_locations.clear()
	GameState.campus_visited_locations.append_array(["teaching", "library"])
	GameState.player_stats["current_enemy_id"] = "ai_interviewer"
	GameState.player_stats["battle_player"] = Character.new("temporary", "不可序列化对象", 10)
	var expected_hp := GameState.run_hp
	var expected_deck := GameState.deck_card_ids.duplicate()
	var snapshot := GameState.create_run_save_snapshot(GameState.Screen.BATTLE)
	assert(GameState.is_run_save_snapshot_valid(snapshot), "完整的一局快照应通过版本与内容校验")
	assert(snapshot.world_id == "campus" and snapshot.player_character_id == "finance", "存档应记录世界与通用角色身份")
	assert(snapshot.world_run_state == {}, "存档应为当前世界预留受约束的局内状态")
	assert(not snapshot.player_stats.has("battle_player"), "存档不得写入运行时战斗对象")

	var future_snapshot := snapshot.duplicate(true)
	future_snapshot["version"] = GameState.RUN_SAVE_VERSION + 1
	assert(not GameState.is_run_save_snapshot_valid(future_snapshot), "未知未来版本存档应安全拒绝")
	var broken_deck_snapshot := snapshot.duplicate(true)
	broken_deck_snapshot["deck_card_ids"] = ["missing_card"]
	assert(not GameState.is_run_save_snapshot_valid(broken_deck_snapshot), "引用未知卡牌的损坏存档应安全拒绝")
	var broken_enemy_snapshot := snapshot.duplicate(true)
	broken_enemy_snapshot["player_stats"]["current_enemy_id"] = "missing_enemy"
	assert(not GameState.is_run_save_snapshot_valid(broken_enemy_snapshot), "战斗检查点引用未知敌人时应安全拒绝")
	var broken_world_snapshot := snapshot.duplicate(true)
	broken_world_snapshot["world_id"] = "missing_world"
	assert(not GameState.is_run_save_snapshot_valid(broken_world_snapshot), "存档引用未知世界时应安全拒绝")
	var broken_potion_snapshot := snapshot.duplicate(true)
	broken_potion_snapshot["run_potion_ids"] = ["missing_potion"]
	assert(not GameState.is_run_save_snapshot_valid(broken_potion_snapshot), "存档引用未知药水时应安全拒绝")
	var overflowing_potion_snapshot := snapshot.duplicate(true)
	overflowing_potion_snapshot["run_potion_ids"] = ["energy_drink", "defense_notes", "bug_injector", "emergency_bandage"]
	assert(not GameState.is_run_save_snapshot_valid(overflowing_potion_snapshot), "存档药水数量超过三槽时应安全拒绝")
	var broken_upgrade_snapshot := snapshot.duplicate(true)
	broken_upgrade_snapshot["run_upgraded_card_indices"] = [GameState.deck_card_ids.size()]
	assert(not GameState.is_run_save_snapshot_valid(broken_upgrade_snapshot), "存档升级索引越界时应安全拒绝")
	var duplicate_upgrade_snapshot := snapshot.duplicate(true)
	duplicate_upgrade_snapshot["run_upgraded_card_indices"] = [1, 1]
	assert(not GameState.is_run_save_snapshot_valid(duplicate_upgrade_snapshot), "存档不得重复记录同一卡牌升级索引")

	GameState.start_run("computer")
	assert(GameState.restore_run_save_snapshot(snapshot), "版本化一局快照应可恢复")
	assert(GameState.current_world_id == "campus" and GameState.player_character_id == "finance", "恢复后世界与角色身份应保持")
	assert(GameState.player_major_id == "finance", "恢复后专业应与存档一致")
	assert(GameState.current_screen == GameState.Screen.BATTLE, "战斗前检查点应恢复为一场全新战斗")
	assert(GameState.run_hp == expected_hp and GameState.deck_card_ids == expected_deck, "恢复后生命与牌组应保持一致")
	assert(GameState.permanent_stats.get("资源", 0) == 2, "永久属性应进入存档")
	assert(GameState.pending_buffs == [{"status_id": "shield", "stacks": 6}], "待生效状态应进入存档")
	assert(GameState.run_potion_ids == ["calming_capsule", "bug_injector"], "能力药水应进入版本化存档并保持槽位顺序")
	assert(GameState.run_upgraded_card_indices == [1], "单张卡牌升级状态应进入版本化存档")
	assert(GameState.campus_player_position == Vector2(734, 488), "校园位置应进入存档")
	assert(GameState.run_event_flags == ["study_group", "event:pop_quiz"], "事件链线索与完成标识应进入存档")
	assert(GameState.run_seed == 424242 and GameState.run_difficulty == 2, "固定种子与挑战难度应进入安全存档")
	assert(not GameState.run_instance_id.is_empty(), "一局唯一标识应进入安全存档")

	var legacy_snapshot := snapshot.duplicate(true)
	legacy_snapshot.erase("run_meta_effects")
	legacy_snapshot.erase("run_meta_talent_ids")
	legacy_snapshot.erase("run_meta_equipment")
	legacy_snapshot.erase("run_instance_id")
	legacy_snapshot.erase("run_upgraded_card_indices")
	GameState.start_run("computer")
	assert(GameState.restore_run_save_snapshot(legacy_snapshot), "旧一局存档缺少局外成长字段时应安全恢复")
	assert(GameState.run_meta_effects.is_empty(), "旧一局存档应回落为空的局外加成")
	assert(GameState.run_meta_talent_ids.is_empty() and GameState.run_meta_equipment.is_empty(), "旧一局存档应回落为空配置")
	assert(GameState.run_upgraded_card_indices.is_empty(), "旧一局存档缺少卡牌升级字段时应回落为空")
	assert(GameState.run_instance_id.begins_with("legacy-"), "旧一局存档应生成稳定的兼容结算标识")

	var version_one_snapshot := snapshot.duplicate(true)
	version_one_snapshot["version"] = 1
	version_one_snapshot.erase("world_id")
	version_one_snapshot.erase("player_character_id")
	version_one_snapshot.erase("world_run_state")
	GameState.start_run("computer")
	assert(GameState.restore_run_save_snapshot(version_one_snapshot), "V1校园存档应迁移到首个世界包")
	assert(GameState.current_world_id == "campus" and GameState.player_character_id == "finance", "V1存档迁移不得丢失专业身份")


func _test_run_config_ui() -> void:
	var previous_highest := Achievements.highest_cleared_difficulty
	Achievements.highest_cleared_difficulty = -1
	var packed := load("res://src/ui/screens/major_select.tscn") as PackedScene
	var screen := packed.instantiate()
	add_child(screen)
	await get_tree().process_frame
	var difficulty: OptionButton = screen.get_node(
		"SelectorPanel/Margin/VBox/SelectedInfoPanel/Margin/HBox/RunConfigCol/DifficultyOption"
	)
	var seed: LineEdit = screen.get_node(
		"SelectorPanel/Margin/VBox/SelectedInfoPanel/Margin/HBox/RunConfigCol/SeedEdit"
	)
	assert(difficulty.item_count == GameState.DIFFICULTY_CATALOG.size(), "开局页应展示四档挑战规则")
	assert(not difficulty.is_item_disabled(0), "标准生存应默认开放")
	assert(difficulty.is_item_disabled(1), "未通关标准生存前不得选择下一阶挑战")
	seed.text = "8080"
	assert(screen._get_run_seed() == 8080, "开局页应接受可分享的数字种子")
	seed.text = "错误种子"
	assert(screen._get_run_seed() == -1, "开局页应拒绝非数字种子")
	screen.queue_free()
	await get_tree().process_frame
	Achievements.highest_cleared_difficulty = previous_highest


func _test_event_defeat_does_not_revive() -> void:
	GameState.start_run("computer")
	GameState.run_hp = 1
	var packed := load("res://src/ui/screens/campus_explore.tscn") as PackedScene
	var campus := packed.instantiate()
	add_child(campus)
	await get_tree().process_frame
	var lethal_event := EventResource.new()
	lethal_event.id = "test_lethal_event"
	lethal_event.name = "致死事件"
	lethal_event.description = "用于验证事件失败闭环。"
	lethal_event.effects = [{"type": "damage", "value": 2}]
	campus._current_event = lethal_event
	campus._pending_battle_after_event = true
	campus._on_event_choice_selected(-1)
	assert(GameState.run_hp == 0, "事件伤害应允许生命降至 0")
	assert(campus._pending_run_end_after_event, "事件致死后应进入本局结束流程")
	assert(not campus._pending_battle_after_event, "事件致死后不得继续进入已排队战斗")
	assert(GameState.create_battle_player().hp == 0, "创建战斗角色不得把 0 生命复活为 1")
	var continue_button := campus.hud.event_choices.get_child(0) as Button
	assert(continue_button != null and "查看本局总结" in continue_button.text, "事件致死结果应明确通向本局总结")
	campus.queue_free()
	await get_tree().process_frame


func _test_all_preset_majors_startable() -> void:
	for major_id in ["computer", "law", "medicine", "finance", "arts"]:
		GameState.start_run(major_id)
		assert(GameState.player_major_id == major_id, "专业应能进入局内: %s" % major_id)
		assert(not GameState.deck_card_ids.is_empty(), "专业初始牌组不能为空: %s" % major_id)
		var player := GameState.create_battle_player()
		assert(player != null, "专业应能创建战斗角色: %s" % major_id)
		assert(player.deck.size() == GameState.deck_card_ids.size(), "专业卡组应完整加载: %s" % major_id)


func _test_ai_first_turn_request() -> void:
	var previous_ai_enabled := Settings.ai_enabled
	Settings.ai_enabled = true
	GameState.start_run("computer")
	var player := GameState.create_battle_player()
	var battle := Battle.new(player, Config.enemies["ai_interviewer"])
	var requests: Array[Dictionary] = []
	battle.ai_decision_requested.connect(func(context: Dictionary) -> void: requests.append(context))
	battle.request_current_ai_decision()
	assert(requests.size() == 1, "AI Native 首回合应在连接后补发决策请求")
	assert(not requests[0].get("allowed_actions", []).is_empty(), "AI 请求必须包含允许行动")
	Settings.ai_enabled = previous_ai_enabled


func _test_accessibility_and_controller_inputs() -> void:
	for action_name in ["move_left", "move_right", "move_up", "move_down", "interact", "pause_game"]:
		assert(InputMap.has_action(action_name), "缺少输入动作: %s" % action_name)
		var has_controller_event := false
		for input_event in InputMap.action_get_events(action_name):
			if input_event is InputEventJoypadButton or input_event is InputEventJoypadMotion:
				has_controller_event = true
				break
		assert(has_controller_event, "输入动作应包含手柄映射: %s" % action_name)

	var previous_scale := Settings.action_window_scale
	GameState.start_run("computer")
	Settings.action_window_scale = 0.75
	var fast_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	fast_battle._enemy_intent = {"id": "attack", "value": 5}
	var fast_duration := float(fast_battle.begin_defense_window().get("duration", 0.0))
	GameState.start_run("computer")
	Settings.action_window_scale = 2.0
	var assisted_battle := Battle.new(GameState.create_battle_player(), Config.enemies["gpa_anxiety"])
	assisted_battle._enemy_intent = {"id": "attack", "value": 5}
	var assisted_duration := float(assisted_battle.begin_defense_window().get("duration", 0.0))
	assert(assisted_duration > fast_duration * 2.0, "辅助模式应显著延长答辩窗口反应时间")
	Settings.action_window_scale = previous_scale

	var settings_scene := (load("res://src/ui/screens/settings.tscn") as PackedScene).instantiate()
	add_child(settings_scene)
	await get_tree().process_frame
	assert(settings_scene.action_window_option.item_count == 4, "设置应提供四档答辩窗口时长")
	assert(
		"答辩" not in settings_scene.get_node("VBoxContainer/ActionWindowLabel").text,
		"通用设置不得继续显示校园答辩术语"
	)
	assert(settings_scene.reduced_motion_check is CheckBox, "设置应提供减少动态效果开关")
	assert(settings_scene.vibration_check is CheckBox, "设置应提供手柄震动开关")
	assert(Settings.normalize_ai_server_url(" https://example.com/ ") == "https://example.com", "在线 AI 地址应去除空格与末尾斜杠")
	assert(Settings.normalize_ai_server_url("file:///tmp/server").is_empty(), "在线 AI 地址应拒绝非 HTTP 协议")
	assert(AIClient._http_request.body_size_limit == 64 * 1024, "在线 AI 响应体应设置大小上限")
	settings_scene.queue_free()
	await get_tree().process_frame
