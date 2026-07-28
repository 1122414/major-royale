class_name ExtractionContractSystem
extends RefCounted
## 合同只影响额外奖励与第二撤离点，不作为强制胜利条件。


static func initialize(state: Variant, contract_catalog: Dictionary) -> Dictionary:
	if state == null:
		return {}
	var contract_id := str(state.contract.get("id", ""))
	if contract_id.is_empty() or not contract_catalog.has(contract_id):
		contract_id = "mx_contract_samples" if contract_catalog.has("mx_contract_samples") else ""
	var definition: Dictionary = contract_catalog.get(contract_id, {})
	state.contract = {
		"id": contract_id,
		"type": str(definition.get("type", "")),
		"progress": 0,
		"target": maxi(0, int(definition.get("target", 0))),
		"completed": false,
		"failed": false,
		"reward": (
			(definition.get("reward", {}) as Dictionary).duplicate(true)
			if definition.get("reward", {}) is Dictionary
			else {}
		),
	}
	return state.contract.duplicate(true)


static func add_progress(
	state: Variant,
	progress_type: String,
	amount: int = 1
) -> Dictionary:
	if state == null or amount <= 0 or bool(state.contract.get("failed", false)):
		return {"changed": false}
	if str(state.contract.get("type", "")) != progress_type:
		return {"changed": false}
	var target := maxi(0, int(state.contract.get("target", 0)))
	var before := int(state.contract.get("progress", 0))
	state.contract["progress"] = mini(target, before + amount) if target > 0 else before + amount
	if target > 0 and int(state.contract.progress) >= target:
		state.contract["completed"] = true
	return {
		"changed": int(state.contract.get("progress", 0)) != before,
		"before": before,
		"after": int(state.contract.get("progress", 0)),
		"target": target,
		"completed": bool(state.contract.get("completed", false)),
	}


static func update_reveal_progress(state: Variant) -> Dictionary:
	if state == null or str(state.contract.get("type", "")) != "reveal_percent":
		return {"changed": false}
	var total := maxi(1, state.board.cells.size())
	var revealed := 0
	for cell in state.board.cells:
		if bool(cell.get("revealed", false)):
			revealed += 1
	var percent := int(floor(float(revealed) * 100.0 / float(total)))
	var before := int(state.contract.get("progress", 0))
	state.contract["progress"] = mini(int(state.contract.get("target", 100)), percent)
	if int(state.contract.progress) >= int(state.contract.get("target", 100)):
		state.contract["completed"] = true
	return {
		"changed": before != int(state.contract.get("progress", 0)),
		"before": before,
		"after": int(state.contract.get("progress", 0)),
		"target": int(state.contract.get("target", 100)),
		"completed": bool(state.contract.get("completed", false)),
	}


static func progress_from_enemy(state: Variant, enemy: Resource) -> Dictionary:
	if state == null or enemy == null:
		return {"changed": false}
	if str(enemy.enemy_type) == "boss":
		return add_progress(state, "defeat_boss", 1)
	if str(enemy.enemy_type) == "elite":
		return add_progress(state, "defeat_elite", 1)
	return {"changed": false}


static func summary(state: Variant, contract_catalog: Dictionary) -> String:
	if state == null:
		return "无合同"
	var contract_id := str(state.contract.get("id", ""))
	var definition: Dictionary = contract_catalog.get(contract_id, {})
	var name := str(definition.get("name", contract_id if not contract_id.is_empty() else "无合同"))
	if contract_id.is_empty():
		return name
	return "%s %d/%d%s" % [
		name,
		int(state.contract.get("progress", 0)),
		int(state.contract.get("target", 0)),
		" · 已完成" if bool(state.contract.get("completed", false)) else "",
	]
