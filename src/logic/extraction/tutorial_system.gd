class_name ExtractionTutorialSystem
extends RefCounted
## 模因远征渐进教学。进度保存在独立一局状态中，不污染旧世界档案。

const STEPS := {
	"map_enter": {
		"id": "map_basics",
		"title": "先看路线，再支付代价",
		"body": "悬停节点可预览路径、AP、Tick、噪声与风险。一次移动无论跨几格，都只结算一次世界 Tick。",
	},
	"first_move": {
		"id": "advanced_movement",
		"title": "直线推进已解锁",
		"body": "你携带的加速券现在可用。直线推进可沿直线跨越最多 3 格，消耗 1 张加速券，但仍只推进 1 Tick。下一步仍可继续八邻步行；相位和传送只在获得对应道具后出现。",
	},
	"battle_enter": {
		"id": "battle",
		"title": "接战不会再推进地图 Tick",
		"body": "地图已先完成结算。战斗胜利会移除对应地图实体并结算一次掉落；战斗只处理卡牌、协议资源与敌方意图。",
	},
	"node_resolved": {
		"id": "node_economy",
		"title": "节点交互不等于移动",
		"body": "商店浏览、购买、地图道具和元精主动不推进 Tick。货物只有成功撤离后才进入仓库。",
	},
	"extraction_revealed": {
		"id": "extraction",
		"title": "抵达出口不会自动结束",
		"body": "稳定撤离等待 2 Tick；快速撤离等待 1 Tick但提高追猎与部署。追猎达到80后可丢弃估值60以上的最高价值货物立即带出。倒计时结束后仍需确认，可选择继续深入。",
	},
}


static func create_state() -> Dictionary:
	return {
		"seen_steps": [],
		"dismissed": false,
	}


static func sanitize(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var seen_steps: Array[String] = []
	for raw_step in source.get("seen_steps", []):
		var step_id := str(raw_step).strip_edges().left(64)
		if not step_id.is_empty() and step_id not in seen_steps:
			seen_steps.append(step_id)
	return {
		"seen_steps": seen_steps,
		"dismissed": bool(source.get("dismissed", false)),
	}


static func claim_step(state: Variant, trigger: String) -> Dictionary:
	if state == null or not STEPS.has(trigger):
		return {}
	var tutorial := sanitize(state.inventory.get("tutorial", {}))
	if bool(tutorial.dismissed):
		state.inventory["tutorial"] = tutorial
		return {}
	var step: Dictionary = STEPS[trigger].duplicate(true)
	if state.gameplay_version == 2:
		var copy: Dictionary = {
			"map_enter":["先完成入口战斗","选中相邻地点再确认前往，每步消耗1行动力。出口第8步开放，可回头或绕路找补给。"],
			"first_move":["现在可以选择路线","橙色节点可以前往；加速券可沿直线跨越，追兵按地图步数行动。"],
			"battle_enter":["试一次组合","录制 → 攻击 → 复演；存档能把脚本保留到下一回合。" if state.protocol_id == "record" else "启动增加蓄势 → 释放消耗蓄势造成伤害。防御牌能抵挡敌人的下一次攻击。"],
			"node_resolved":["奖励会改变打法","战后选一张牌或跳过拿8金币。携带货物需成功撤离才能带出。"],
			"extraction_revealed":["现在可以撤离","出口准备两步后再确认，期间追兵会行动。也可主动深入，已有货物继续承担风险。"]}
		step.title = copy[trigger][0]
		step.body = copy[trigger][1]
	var step_id := str(step.id)
	if step_id in tutorial.seen_steps:
		state.inventory["tutorial"] = tutorial
		return {}
	tutorial.seen_steps.append(step_id)
	state.inventory["tutorial"] = tutorial
	return step.duplicate(true)


static func dismiss(state: Variant) -> void:
	if state == null:
		return
	var tutorial := sanitize(state.inventory.get("tutorial", {}))
	tutorial["dismissed"] = true
	state.inventory["tutorial"] = tutorial


static func progress(state: Variant) -> Dictionary:
	var tutorial := sanitize(state.inventory.get("tutorial", {}) if state != null else {})
	return {
		"seen": (tutorial.seen_steps as Array).size(),
		"total": STEPS.size(),
		"dismissed": bool(tutorial.dismissed),
	}
