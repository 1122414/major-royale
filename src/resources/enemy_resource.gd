class_name EnemyResource
extends Resource

## 敌人资源定义。

@export var id: String = ""
@export var name: String = ""
@export var enemy_type: String = "normal"  ## normal, elite, boss, ai_native
@export var hp: int = 30
@export var actions: Array[Dictionary] = []
@export var is_ai_native: bool = false
@export var ai_prompt_key: String = ""     ## AI Native 敌人使用的提示词键
@export var phases: Array[Dictionary] = []  ## Boss 阶段配置
@export var specialty: String = ""          ## 特长一句话
@export var traits: Array[String] = []      ## 标签
@export var weakness: String = ""           ## 弱点说明
@export var spirit_weak: bool = false       ## 受到伤害 +30%
@export var map_behavior: String = ""
@export var movement_pattern_id: String = ""
@export var move_interval: int = 1
@export var vision_range: int = 2
@export var guard_node_tags: Array[String] = []
@export var spawn_cost: int = 1
@export var hunt_minimum: int = 0
@export var map_on_contact: String = "battle"
@export var loot_table_id: String = ""
@export var run_xp: int = 0


static func from_dict(data: Dictionary) -> Resource:
	var enemy := EnemyResource.new()
	enemy.id = data.get("id", "")
	enemy.name = data.get("name", "")
	enemy.enemy_type = data.get("type", "normal")
	enemy.hp = data.get("hp", 30)
	enemy.actions = _to_dict_array(data.get("actions", []))
	enemy.is_ai_native = enemy.enemy_type == "ai_native"
	enemy.ai_prompt_key = data.get("ai_prompt_key", "")
	enemy.phases = _to_dict_array(data.get("phases", []))
	enemy.specialty = data.get("specialty", "")
	enemy.weakness = data.get("weakness", "")
	enemy.spirit_weak = bool(data.get("spirit_weak", false))
	enemy.traits.clear()
	for t in data.get("traits", []):
		enemy.traits.append(str(t))
	enemy.map_behavior = str(data.get("map_behavior", "")).strip_edges()
	enemy.movement_pattern_id = str(data.get("movement_pattern_id", "")).strip_edges()
	enemy.move_interval = clampi(int(data.get("move_interval", 1)), 1, 99)
	enemy.vision_range = clampi(int(data.get("vision_range", 2)), 0, 12)
	for tag in data.get("guard_node_tags", []):
		var normalized := str(tag).strip_edges()
		if not normalized.is_empty() and normalized not in enemy.guard_node_tags:
			enemy.guard_node_tags.append(normalized)
	enemy.spawn_cost = clampi(int(data.get("spawn_cost", 1)), 0, 99)
	enemy.hunt_minimum = clampi(int(data.get("hunt_minimum", 0)), 0, 100)
	enemy.map_on_contact = str(data.get("map_on_contact", "battle")).strip_edges()
	enemy.loot_table_id = str(data.get("loot_table_id", "")).strip_edges()
	enemy.run_xp = clampi(int(data.get("run_xp", 0)), 0, 9999)
	return enemy


static func _to_dict_array(arr: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in arr:
		if item is Dictionary:
			result.append(item)
	return result
