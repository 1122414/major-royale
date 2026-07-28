class_name PotionCatalog
extends RefCounted
## 能力药水：一局持有、战斗中一次性使用，不自动完成敌方意图应对。

const POTIONS := {
	"calming_capsule": {
		"name": "镇静胶囊",
		"icon": "静",
		"desc": "移除至多 2 层压力，并恢复 12 点精神。",
		"rarity": "common",
	},
	"energy_drink": {
		"name": "浓缩能量饮",
		"icon": "能",
		"desc": "本回合获得 2 点能量。",
		"rarity": "common",
	},
	"defense_notes": {
		"name": "模拟答辩提纲",
		"icon": "纲",
		"desc": "下一次答辩窗口延长 40%，精准区扩大。",
		"rarity": "uncommon",
	},
	"bug_injector": {
		"name": "故障注入剂",
		"icon": "障",
		"desc": "给予敌人 2 层 Bug 与 1 层易伤。",
		"rarity": "uncommon",
	},
	"emergency_bandage": {
		"name": "紧急绷带",
		"icon": "绷",
		"desc": "恢复 12 点生命。",
		"rarity": "common",
	},
}


static func get_info(potion_id: String) -> Dictionary:
	if potion_id == "defense_notes" and GameState.current_world_id == "meme_extraction":
		return {
			"name": "信号偏转膜",
			"icon": "偏",
			"desc": "立即获得 14 点护盾。",
			"rarity": "uncommon",
		}
	return POTIONS.get(potion_id, {"name": potion_id, "icon": "?", "desc": "未知药水", "rarity": "common"})


static func all_ids() -> Array[String]:
	var result: Array[String] = []
	for potion_id in POTIONS:
		result.append(str(potion_id))
	return result


static func random_potion(rng: RandomNumberGenerator) -> String:
	var pool := all_ids()
	if pool.is_empty():
		return ""
	return pool[rng.randi() % pool.size()]


static func can_use(potion_id: String, battle) -> bool:
	if battle == null:
		return false
	match potion_id:
		"calming_capsule":
			return battle.player.has_status("pressure") or battle.player.spirit < battle.player.max_spirit
		"emergency_bandage":
			return battle.player.hp < battle.player.max_hp
		"energy_drink", "defense_notes", "bug_injector":
			return true
	return false


static func apply(potion_id: String, battle) -> String:
	if not can_use(potion_id, battle):
		return ""
	match potion_id:
		"calming_capsule":
			var pressure_before: int = battle.player.get_status_stacks("pressure")
			battle.player.remove_status("pressure", 2)
			var removed: int = pressure_before - battle.player.get_status_stacks("pressure")
			var spirit_before: int = battle.player.spirit
			battle.player.gain_spirit(12)
			return "镇静胶囊：压力 -%d，精神 +%d" % [removed, battle.player.spirit - spirit_before]
		"energy_drink":
			battle.energy += 2
			return "浓缩能量饮：本回合能量 +2"
		"defense_notes":
			if battle.get_rule_set_id() == "meme_extraction":
				battle.player.gain_shield(14)
				return "信号偏转膜：护盾 +14"
			battle.boost_next_defense_window()
			return "模拟答辩提纲：下一次答辩窗口已强化"
		"bug_injector":
			battle.enemy.add_status("bug", 2)
			battle.enemy.add_status("vulnerable", 1)
			return "故障注入剂：敌人获得 2 层 Bug 与 1 层易伤"
		"emergency_bandage":
			var healed: int = battle.player.heal(12)
			return "紧急绷带：生命 +%d" % healed
	return ""
