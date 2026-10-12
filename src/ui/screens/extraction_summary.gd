extends Control
## 模因远征独立结算页。奖励以 run_id 幂等写入，重复打开只重放同一份结果。

const BehaviorLogScript := preload("res://src/logic/extraction/behavior_log.gd")
const SUMMARY_CONTENT_WIDTH := 1180.0
const SUMMARY_MIN_MARGIN := 32

@onready var summary_margin: MarginContainer = $Margin
@onready var outcome_label: Label = $Margin/VBox/Header/Outcome
@onready var run_label: Label = $Margin/VBox/Header/RunInfo
@onready var gain_label: Label = $Margin/VBox/GainPanel/Margin/VBox/Gains
@onready var credits_value: Label = $Margin/VBox/GainPanel/Margin/VBox/Tiles/CreditsTile/Margin/VBox/Value
@onready var credits_balance: Label = $Margin/VBox/GainPanel/Margin/VBox/Tiles/CreditsTile/Margin/VBox/Balance
@onready var samples_value: Label = $Margin/VBox/GainPanel/Margin/VBox/Tiles/SamplesTile/Margin/VBox/Value
@onready var samples_balance: Label = $Margin/VBox/GainPanel/Margin/VBox/Tiles/SamplesTile/Margin/VBox/Balance
@onready var xp_value: Label = $Margin/VBox/GainPanel/Margin/VBox/Tiles/XpTile/Margin/VBox/Value
@onready var xp_balance: Label = $Margin/VBox/GainPanel/Margin/VBox/Tiles/XpTile/Margin/VBox/Balance
@onready var cargo_label: Label = $Margin/VBox/DetailRow/CargoPanel/Margin/VBox/Content
@onready var gear_label: Label = $Margin/VBox/DetailRow/GearPanel/Margin/VBox/Content
@onready var contract_label: Label = $Margin/VBox/Contract
@onready var run_summary_label: Label = $Margin/VBox/RunSummary
@onready var notice_label: Label = $Margin/VBox/Notice
@onready var continue_button: Button = $Margin/VBox/Actions/ContinueButton
@onready var armory_button: Button = $Margin/VBox/Actions/ArmoryButton

var state: Variant = null
var settlement: Dictionary = {}
var run_summary: Dictionary = {}


func _ready() -> void:
	PaperTheme.schedule(self)
	resized.connect(_apply_responsive_layout)
	_apply_responsive_layout()
	state = GameState.extraction_run_state
	continue_button.pressed.connect(_continue_to_prep)
	armory_button.pressed.connect(_open_armory)
	_configure_focus_navigation()
	if state == null:
		outcome_label.text = "◇ 没有可结算的远征"
		run_label.text = "档案 #— · 未建立\n请从行前整备开始新远征"
		gain_label.text = "没有写入任何局外奖励。"
		_render_gain_tiles({})
		cargo_label.text = "◇ 货舱没有记录\n完成一次远征后，这里会列出带出或丢失的货物。"
		gear_label.text = "○ 仓库没有记录\n完成一次远征后，这里会列出装备与元精变化。"
		contract_label.text = "◇ 可选合同｜没有远征档案"
		run_summary_label.text = "路线档案｜尚未生成\n战斗记录｜尚未生成\n构筑留痕｜尚未生成"
		notice_label.text = "尚无可回顾的远征。\n下一步：返回行前整备，选择协议并开始远征。"
		armory_button.disabled = true
		continue_button.grab_focus()
		return
	var success := str(state.extraction.get("status", "")) == "complete"
	settlement = MetaProgression.settle_extraction_run(state, success)
	Achievements.sync_extraction_profile(MetaProgression.get_extraction_profile_snapshot())
	if GameState.SkyCityScript.enabled(state) and settlement.get("settled", false):
		state.dungeon["settled"] = true
	run_summary = BehaviorLogScript.finalize(state, success, settlement)
	GameState.save_extraction_checkpoint()
	_render(success)
	continue_button.grab_focus()


func _apply_responsive_layout() -> void:
	## 超宽屏保持报告宽度，4:3窗口保留最小安全边距。
	var horizontal_margin := maxi(
		SUMMARY_MIN_MARGIN,
		int(round((size.x - SUMMARY_CONTENT_WIDTH) * 0.5))
	)
	summary_margin.add_theme_constant_override("margin_left", horizontal_margin)
	summary_margin.add_theme_constant_override("margin_right", horizontal_margin)


func _render(success: bool) -> void:
	if not bool(settlement.get("settled", false)):
		outcome_label.text = "× 结算失败"
		run_label.text = "档案写入未完成\n%s" % str(settlement.get("reason", "未知错误"))
		gain_label.text = "局外档案未发生变化。"
		_render_gain_tiles({})
		cargo_label.text = "◇ 货舱等待结算\n重新进入本页后会再次校验该远征。"
		gear_label.text = "○ 仓库没有写入变化\n本次失败不会重复扣除或发放资源。"
		contract_label.text = "◇ 可选合同｜等待结算重试"
		run_summary_label.text = "路线档案｜等待封存\n战斗记录｜等待封存\n构筑留痕｜等待封存"
		notice_label.text = "独立远征存档仍然保留。\n下一步：重新进入结算页完成档案写入。"
		return
	outcome_label.text = "◆ 成功带出" if success else "× 带出失败"
	outcome_label.add_theme_color_override(
		"font_color",
		Color(0.42, 0.9, 0.98) if success else Color(0.96, 0.38, 0.42)
	)
	run_label.text = "档案 #%s · %s\n难度 %d · 行动 %d Tick" % [
		str(state.run_id),
		_method_name(str(settlement.get("method", ""))) if success else "队伍失联",
		int(state.difficulty) + 1,
		int(state.world_tick),
	]
	gain_label.text = (
		"回收信用 +%d　模因样本 +%d　账号经验 +%d\n"
		+ "当前余额：信用 %d　样本 %d　账号 Lv.%d"
	) % [
		int(settlement.get("credits_gain", 0)),
		int(settlement.get("samples_gain", 0)),
		int(settlement.get("account_xp_gain", 0)),
		int(settlement.get("credits_balance", 0)),
		int(settlement.get("samples_balance", 0)),
		int(settlement.get("account_level", 1)),
	]
	_render_gain_tiles(settlement)
	var raw_cargo_lines: Array = (
		settlement.get("extracted_names", []) if success else settlement.get("lost_names", [])
	)
	var cargo_lines: Array = raw_cargo_lines.duplicate()
	var emergency_sacrifice: Dictionary = state.extraction.get("emergency_sacrifice", {})
	if success and not emergency_sacrifice.is_empty():
		cargo_lines.append("应急抛载：%s（估值 %d）" % [
			str(emergency_sacrifice.get("name", "未知货物")),
			int(emergency_sacrifice.get("value", 0)) * int(emergency_sacrifice.get("quantity", 1)),
		])
	cargo_label.text = _format_list(
		cargo_lines,
		(
			"◇ 货舱为空\n下局优先经过补给地点，再前往撤离点。"
			if success
			else "○ 没有新货物丢失\n下局先取得货物，再根据追猎压力选择撤离时机。"
		)
	)
	var gear_lines: Array[String] = []
	for entry in settlement.get("new_instances", []):
		var equipment_id := str(entry.get("equipment_id", ""))
		gear_lines.append("入库：%s" % Config.equipment.get(equipment_id, {}).get("name", equipment_id))
	for damage in settlement.get("damaged_instances", []):
		gear_lines.append("耐久：%d → %d" % [
			int(damage.get("before", 0)),
			int(damage.get("after", 0)),
		])
	for _instance_id in settlement.get("insured_instances", []):
		gear_lines.append("保险生效：免除本次耐久损耗")
	for blueprint_id in settlement.get("new_blueprint_ids", []):
		gear_lines.append("解锁蓝图：%s" % Config.equipment.get(str(blueprint_id), {}).get("name", blueprint_id))
	for pet_id in settlement.get("new_pet_ids", []):
		gear_lines.append("获得元精：%s" % Config.pets.get(str(pet_id), {}).get("name", pet_id))
	gear_label.text = _format_list(
		gear_lines,
		(
			"○ 仓库未更新\n本局没有回收装备或元精；其他局外收益仍已结算。"
			if success
			else "○ 装备状态无新增变化\n带入装备会按失败规则处理耐久。"
		)
	)
	var contract_name := str(Config.contracts.get(str(state.contract.get("id", "")), {}).get(
		"name",
		"未选择合同"
	))
	contract_label.text = "◇ 可选合同｜%s　%s" % [
		contract_name,
		"✓ 已完成并计入奖励" if bool(state.contract.get("completed", false)) else "○ 未完成，不影响撤离判定",
	]
	run_summary_label.text = (
		"路线档案｜%d 步 · %d 节点 · 最深%s\n"
		+ "战斗记录｜%d/%d 胜 · %d 次撤离判断%s\n"
		+ "构筑留痕｜%d 张牌 · %d 次升级 · %d 件遗物"
	) % [
		int(run_summary.get("route_steps", 0)),
		int(run_summary.get("unique_nodes", 0)),
		_zone_name(str(run_summary.get("deepest_zone", "outer"))),
		int(run_summary.get("battles_won", 0)),
		int(run_summary.get("battles_started", 0)),
		int(run_summary.get("extraction_decisions", 0)),
		(
			" · 失联对象 %s" % _enemy_name(str(run_summary.get("death_enemy_id", "")))
			if not success and not str(run_summary.get("death_enemy_id", "")).is_empty()
			else ""
		),
		(run_summary.get("deck_ids", []) as Array).size(),
		(run_summary.get("upgraded_card_ids", []) as Array).size(),
		(run_summary.get("relic_ids", []) as Array).size(),
	]
	if state.gameplay_version == 2:
		var combos := 0
		var choices: Array[String] = []
		for event in run_summary.get("play_events",[]):
			if event.get("kind","") == "combo": combos += 1
			if event.get("kind","") == "reward_choice":
				var card_id := str(event.get("detail",{}).get("choice","skip"))
				choices.append(str(Config.cards[card_id].name) if Config.cards.has(card_id) else "跳过")
		run_summary_label.text = "组合完成%d次 · 选牌：%s\n%s · %s" % [combos,"、".join(choices) if not choices.is_empty() else "尚未选牌","主动深入" if state.journey.deep_entered else "常规探索","成功带出" if success else "生命耗尽：" + _enemy_name(str(run_summary.get("death_enemy_id","")))]
	var settlement_notice := (
		"该档案已经结算；重复打开不会再次发放收益。"
		if bool(settlement.get("already_settled", false))
		else (
			"局外收益已安全写入独立档案。"
			if success
			else _failure_notice()
		)
	)
	notice_label.text = "档案已封存｜%s\n%s" % [
		settlement_notice,
		(
			"下一步：查看仓库处理新装备，或返回整备更换协议、合同后再次远征。"
			if success
			else "下一步：返回行前整备调整协议或装备，然后立即再试一次。"
		),
	]
	if GameState.SkyCityScript.enabled(state):
		outcome_label.text = "流云遗城 · 通关归航" if state.dungeon.completed else "流云遗城 · 提前归航"
		contract_label.text = "初级副本 · 无额外合同；物资已按归航规则结算。"
		run_summary_label.text = "抵达第%d层 · 行动%d次 · 击败%d名守卫\n卡组%d张 · 本次%s" % [int(state.dungeon.floor_index)+1,state.world_tick,state.defeated_entity_ids.size(),state.inventory.deck.size(),"完成四层" if state.dungeon.completed else "保留已获得物资"]
	armory_button.text = "查看新入库装备" if success else "检查装备耐久"
	continue_button.text = "调整配置 · 再次远征" if success else "再试一次 · 返回整备"


func _render_gain_tiles(data: Dictionary) -> void:
	credits_value.text = "+%d" % int(data.get("credits_gain", 0))
	credits_balance.text = "当前余额 %d" % int(data.get("credits_balance", 0))
	samples_value.text = "+%d" % int(data.get("samples_gain", 0))
	samples_balance.text = "当前库存 %d" % int(data.get("samples_balance", 0))
	xp_value.text = "+%d XP" % int(data.get("account_xp_gain", 0))
	xp_balance.text = "账号 Lv.%d" % int(data.get("account_level", 1))


func _configure_focus_navigation() -> void:
	armory_button.focus_neighbor_left = armory_button.get_path()
	armory_button.focus_neighbor_right = continue_button.get_path()
	continue_button.focus_neighbor_left = armory_button.get_path()
	continue_button.focus_neighbor_right = continue_button.get_path()


func _continue_to_prep() -> void:
	GameState.clear_extraction_run_save()
	GameState.current_world_id = "meme_extraction"
	GameState.change_screen(GameState.Screen.EXTRACTION_PREP)


func _open_armory() -> void:
	GameState.change_screen(GameState.Screen.EXTRACTION_ARMORY)


func _format_list(value: Variant, empty_text: String) -> String:
	var lines: Array[String] = []
	if value is Array:
		for raw_value in value:
			var text := str(raw_value).strip_edges()
			if not text.is_empty():
				lines.append("• %s" % text)
	return "\n".join(lines) if not lines.is_empty() else empty_text


func _method_name(method: String) -> String:
	match method:
		"sky_clear": return "四层通关"
		"sky_return": return "提前归航"
		"sky_emergency": return "应急归航（无抛载）"
		"fast":
			return "快速撤离"
		"core":
			return "核心撤离"
		"emergency":
			return "应急抛载撤离"
	return "稳定撤离"


func _zone_name(zone: String) -> String:
	match zone:
		"core": return "核心区"
		"deep": return "深层区"
	return "外缘区"


func _failure_notice() -> String:
	var enemy_id := str(run_summary.get("death_enemy_id", ""))
	var cause := (
		"失联原因：在与「%s」交战时生命归零。" % _enemy_name(enemy_id)
		if not enemy_id.is_empty()
		else "失联原因：生命归零，未能完成撤离。"
	)
	return "%s 新货物已丢失；带入装备按规则损失耐久，少量账号经验仍已结算。" % cause


func _enemy_name(enemy_id: String) -> String:
	var enemy: Resource = Config.enemies.get(enemy_id) as Resource
	return str(enemy.name) if enemy != null else enemy_id
