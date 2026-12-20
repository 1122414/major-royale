extends RefCounted
## 进阶可以任意选择，开局后锁定。序号即生效的最低层数。
enum { BASE, FANGS, TOLL, ELITES, ASHES, SHELL, PRICES, GIANTS, SAND, FOG, STORM }
const RULES := [
	["标准","默认规则。每轮基础抽 5 张，起始 42 金。"],
	["利齿","所有敌人的攻击每击多 1 点伤害，含追击。"],
	["路税","起始金币从 42 减至 26。"],
	["悍将","精英战中的敌人生命提高 20%。"],
	["余烬","营地少恢复 6 点生命，春露葫芦仍然生效。"],
	["披甲","战斗开始时，场上每个敌人额外获得 4 护甲。"],
	["涨潮","阿玖的卡牌、遗物涨价 25%，向上取整。"],
	["巨影","三幕首领的生命提高 20%。"],
	["流沙","闪避冷却延长 0.26 秒，流沙盏仍然生效。"],
	["浓雾","每场战斗的首轮少抽 1 张牌。"],
	["狂澜","首领偶数轮获得 12 甲、加攻 2，上限 32 甲、加攻 6。"],
]


static func valid(level: Variant) -> bool:
	return level is int and level>=BASE and level<=STORM


static func price(gold: int, level: int) -> int:
	return ceili(gold*1.25) if level>=PRICES else gold


static func opening(level: int, foe: Dictionary, tier: String, summoned: bool) -> void:
	if (level>=ELITES and tier=="elite") or (level>=GIANTS and tier=="boss" and foe.boss):
		foe.hp = roundi(foe.hp*1.2)
		foe.max_hp = foe.hp
	if level>=SHELL and not summoned: foe.armor += 4
