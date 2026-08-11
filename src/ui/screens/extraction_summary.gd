extends Control
## 模因远征独立结算页。奖励以 run_id 幂等写入，重复打开只重放同一份结果。

const BehaviorLogScript := preload("res://src/logic/extraction/behavior_log.gd")

@onready var outcome_label: Label = $Margin/VBox/Header/Outcome
@onready var run_label: Label = $Margin/VBox/Header/RunInfo
@onready var gain_label: Label = $Margin/VBox/GainPanel/Margin/VBox/Gains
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
	state = GameState.extraction_run_state
	continue_button.pressed.connect(_continue_to_prep)
	armory_button.pressed.connect(_open_armory)
	if state == null:
		outcome_label.text = "没有可结算的远征"
		run_label.text = "独立远征存档为空"
		gain_label.text = "没有写入任何局外奖励。"
		cargo_label.text = "—"
		gear_label.text = "—"
		contract_label.text = "请返回行前整备开始新远征。"
		run_summary_label.text = "没有可生成的路线或构筑摘要。"
		notice_label.text = ""
		armory_button.disabled = true
		continue_button.grab_focus()
		return
	var success := str(state.extraction.get("status", "")) == "complete"
	settlement = MetaProgression.settle_extraction_run(state, success)
	Achievements.sync_extraction_profile(MetaProgression.get_extraction_profile_snapshot())
	run_summary = BehaviorLogScript.finalize(state, success, settlement)
	GameState.save_extraction_checkpoint()
	_render(success)
	continue_button.grab_focus()


func _render(success: bool) -> void:
	if not bool(settlement.get("settled", false)):
		outcome_label.text = "结算失败"
		run_label.text = str(settlement.get("reason", "未知错误"))
		gain_label.text = "局外档案未发生变化。"
		cargo_label.text = "—"
		gear_label.text = "—"
		contract_label.text = "保留独立存档，可重新进入本页重试。"
		run_summary_label.text = "结算成功后才会封存本局摘要。"
		notice_label.text = ""
		return
	outcome_label.text = "成功带出" if success else "带出失败"
	outcome_label.add_theme_color_override(
		"font_color",
		Color(0.42, 0.9, 0.98) if success else Color(0.96, 0.38, 0.42)
	)
	run_label.text = "Run %s · Tick %d · 难度 %d · %s" % [
		str(state.run_id),
		int(state.world_tick),
		int(state.difficulty) + 1,
		_method_name(str(settlement.get("method", ""))) if success else "队伍失联",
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
		"没有带出货物。" if success else "没有新货物可丢失。"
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
	gear_label.text = _format_list(gear_lines, "装备仓库没有变化。")
	var contract_name := str(Config.contracts.get(str(state.contract.get("id", "")), {}).get(
		"name",
		"未选择合同"
	))
	contract_label.text = "合同：%s · %s" % [
		contract_name,
		"完成并计入奖励" if bool(state.contract.get("completed", false)) else "未完成，不影响撤离判定",
	]
	run_summary_label.text = (
		"路线：%d 步 / %d 节点 / 最深%s　战斗：%d/%d 胜　撤离判断：%d 次\n"
		+ "构筑：%d 张牌 / %d 次显式升级 / %d 遗物%s"
	) % [
		int(run_summary.get("route_steps", 0)),
		int(run_summary.get("unique_nodes", 0)),
		_zone_name(str(run_summary.get("deepest_zone", "outer"))),
		int(run_summary.get("battles_won", 0)),
		int(run_summary.get("battles_started", 0)),
		int(run_summary.get("extraction_decisions", 0)),
		(run_summary.get("deck_ids", []) as Array).size(),
		(run_summary.get("upgraded_card_ids", []) as Array).size(),
		(run_summary.get("relic_ids", []) as Array).size(),
		(
			"　失联对象：%s" % _enemy_name(str(run_summary.get("death_enemy_id", "")))
			if not success and not str(run_summary.get("death_enemy_id", "")).is_empty()
			else ""
		),
	]
	var settlement_notice := (
		"该 run_id 已结算；本页仅重放结果，不会重复发奖。"
		if bool(settlement.get("already_settled", false))
		else (
			"成功结算已写入独立局外档案。"
			if success
			else _failure_notice()
		)
	)
	notice_label.text = "%s\n%s" % [
		settlement_notice,
		(
			"下一步：查看仓库处理新装备，或返回整备更换协议、合同后再次远征。"
			if success
			else "下一步：返回行前整备调整协议或装备，然后立即再试一次。"
		),
	]
	armory_button.text = "查看新入库装备" if success else "检查装备耐久"
	continue_button.text = "调整配置 · 再次远征" if success else "再试一次 · 返回整备"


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
