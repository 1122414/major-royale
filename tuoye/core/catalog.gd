extends RefCounted
## 牌库只存短 ID。强化牌以 + 结尾，同名牌也各自占一个位置。

const HEROES := {
	"fei": {
		"name": "绯", "title": "穿针剑士", "hp": 72, "color": "f45645", "weapon": "赤梭针",
		"voice": "别眨眼。线头在我手上。",
		"rule": "穿针缠线，绣骨叠甲。攒够 6 根再收线，伤害更高。\n每轮可拆线一次，取回本轮打出的上张攻击牌。",
		"style": "连击   /   爆发", "gift": "飞针", "effect": "本轮出过牌后，用闪避挡下攻击，绯会对目标打 8 点。每轮一次。",
		"starter": ["needle","needle","cut","unwind","sweep","sew","seam","guard","step","read"],
		"pool": ["needle","cut","unwind","sweep","sew","seam","stitch","ribbon","tangle","bobbin"],
		"aid": ["needle","sweep","sew","seam","stitch","tangle"],
		"promise": "放出这根红线，我来接下一招。", "specialty": "连击、横扫、补甲",
		"signature": "shuttle",
	},
	"qing": {
		"name": "青檀", "title": "提灯师", "hp": 66, "color": "37d9c8", "weapon": "梦蝶灯",
		"voice": "长夜里，每只飞蛾都认得路。",
		"rule": "每点一盏灯，流萤就能多打一次。\n灯可以留到下一轮，也可以一次引爆。",
		"style": "蓄灯   /   回响", "gift": "借灯", "effect": "每战首张 1 费攻击牌免费再打一次。",
		"starter": ["light","light","spark","spark","burst","swarm","guard","veil","step","read"],
		"pool": ["light","spark","burst","swarm","veil","echo","wick","night","moth","prism"],
		"aid": ["light","spark","swarm","veil","echo","moth"],
		"promise": "点亮这盏灯，隔着夜色我也看得见。", "specialty": "抽牌、回响、攻守",
		"signature": "mirror",
	},
	"duo": {
		"name": "老铎", "title": "铸钟匠", "hp": 84, "color": "ffb23c", "weapon": "破晓锤",
		"voice": "这钟，我来敲个响的。",
		"rule": "每挡住 1 点伤害，就存 1 点钟鸣。\n用护甲强化盾击，或用震钟释放钟鸣。",
		"style": "格挡   /   反震", "gift": "铸甲", "effect": "本轮出过牌后，首次完全挡下攻击时，向攻击者反弹等量伤害。",
		"starter": ["brace","chime","slam","slam","chime","clang","guard","parry","step","read"],
		"pool": ["brace","slam","chime","clang","parry","toll","forge","quake","anvil","temper"],
		"aid": ["brace","slam","chime","clang","parry","quake","anvil"],
		"promise": "敲响这枚铜铃，老夫就来。", "specialty": "护甲、反震、重击",
		"signature": "clapper",
	},
}

const COMMON := ["guard","step","read","speed","flurry","focus","wave","still","bracelet"]
# 名称、类型、基础费用、强化费用、基础效果、强化效果、插画编号。
const CARDS := {
	"needle": ["穿针","攻",1,1,"3 伤害 × 3\n共缠 3 根线","4 伤害 × 3\n共缠 4 根线",0],
	"cut": ["收线","攻",2,2,"引爆全部线\n每根 6 伤害\n满 6 根时每根 9","引爆全部线\n每根 9 伤害\n满 6 根时每根 12",1],
	"unwind": ["拆线","技",0,0,"拆 3 线，回 1 能量\n取回本轮上张攻击牌\n每轮限一次","拆 2 线，回 1 能量\n取回本轮上张攻击牌\n每轮限一次",2],
	"sweep": ["横剪","攻",1,1,"全体 7 伤害\n各缠 1 根线","全体 10 伤害\n各缠 2 根线",3],
	"sew": ["缝影","攻",1,1,"9 伤害，缠 2 线\n攻击前有线，抽 1 张","13 伤害，缠 3 线\n攻击前有线，抽 1 张",4],
	"seam": ["绣骨","技",1,1,"得 5 护甲\n缠 2 根线","得 8 护甲\n缠 3 根线",5],
	"stitch": ["回针","攻",0,0,"5 伤害，缠 1 线","8 伤害，缠 2 线",6],
	"ribbon": ["叠红","技",1,0,"目标缠线翻倍\n本场移除","目标缠线翻倍\n本场移除",7],
	"tangle": ["百结","攻",2,2,"全体 3 伤害 × 3\n每击缠 1 线","全体 5 伤害 × 3\n每击缠 2 线",8],
	"bobbin": ["飞梭","技",1,1,"本轮每出一张牌\n先给目标缠 2 线","本轮每出一张牌\n先给目标缠 3 线",9],
	"light": ["点灯","技",1,1,"点 2 盏灯\n抽 1 张","点 3 盏灯\n抽 1 张",10],
	"spark": ["流萤","攻",1,1,"4 伤害\n每盏灯追加 1 击","5 伤害\n每盏灯追加 1 击",11],
	"burst": ["万灯落","攻",2,2,"熄灭全部灯\n每盏 7 全体伤害","熄灭全部灯\n每盏 12 全体伤害",12],
	"swarm": ["蝶群","攻",1,1,"全体 5 伤害\n点 1 盏灯","全体 10 伤害\n点 2 盏灯",13],
	"veil": ["灯罩","技",1,1,"得 5 护甲\n有灯时再点 1 盏","得 8 护甲\n有灯时再点 1 盏",14],
	"echo": ["回光","技",1,0,"本轮下张攻击牌\n免费再打一次","本轮下张攻击牌\n免费再打一次",15],
	"wick": ["借火","技",0,0,"熄 1 盏灯\n回 1 能，抽 1 张","熄 1 盏灯\n回 1 能，抽 2 张",16],
	"night": ["长明","技",2,1,"每轮开始点 2 灯\n本场移除","每轮开始点 2 灯\n本场移除",17],
	"moth": ["逐光","攻",0,0,"6 伤害\n点 1 盏灯","10 伤害\n点 1 盏灯",18],
	"prism": ["琉璃镜","技",1,0,"灯数翻倍\n最多新增 4 盏\n本场移除","灯数翻倍\n最多新增 4 盏\n本场移除",19],
	"brace": ["架锤","技",1,1,"得 5 护甲\n存 3 钟鸣","得 8 护甲\n存 5 钟鸣",20],
	"slam": ["盾击","攻",1,1,"8 伤害\n每 2 甲多打 1 点","11 伤害\n每 2 甲多打 1 点",21],
	"chime": ["震钟","攻",2,1,"12 伤害，耗尽钟鸣\n每点再加 2 伤害","14 伤害，耗尽钟鸣\n每点再加 3 伤害",22],
	"clang": ["撞铃","攻",1,1,"全体 6 伤害\n得 3 护甲","全体 11 伤害\n得 5 护甲",23],
	"parry": ["还手","技",1,1,"得 5 护甲\n本轮反弹所挡伤害","得 8 护甲\n本轮反弹所挡伤害",24],
	"toll": ["共鸣","技",0,0,"耗尽护甲\n每点存 1 钟鸣\n本场移除","耗尽护甲\n每点存 2 钟鸣\n本场移除",25],
	"forge": ["留火","技",1,0,"本轮剩余护甲\n保留到下一轮","本轮剩余护甲\n保留到下一轮",26],
	"quake": ["地动","攻",2,2,"全体 12 伤害\n加上当前钟鸣值","全体 18 伤害\n加上当前钟鸣值",27],
	"anvil": ["砧火","攻",0,0,"6 伤害\n存 3 钟鸣","9 伤害\n存 5 钟鸣",28],
	"temper": ["淬火","技",1,1,"护甲翻倍\n本场移除","护甲翻倍，抽 1 张\n本场移除",29],
	"guard": ["护身","技",1,1,"得 5 护甲","得 8 护甲",30],
	"step": ["侧身","技",0,0,"得 2 护甲\n抽 1 张","得 4 护甲\n抽 1 张",31],
	"read": ["看破","技",1,0,"抽 2 张","抽 2 张",32],
	"speed": ["抢拍","技",0,0,"回 1 能，抽 1 张\n本场移除","回 2 能，抽 1 张\n本场移除",33],
	"flurry": ["追锋","攻",1,1,"5 伤害 × 3","6 伤害 × 4",34],
	"focus": ["聚锋","技",1,1,"本轮每击伤害 +3","本轮每击伤害 +5",35],
	"wave": ["风切","攻",1,1,"全体 10 伤害","全体 15 伤害",36],
	"still": ["定神","技",0,0,"下一轮多 1 能","下一轮多 2 能",37],
	"bracelet": ["断招","攻",2,2,"14 伤害\n取消目标本轮行动","24 伤害\n取消目标本轮行动",38],
}

# 等阶属于牌种，强化是独立维度。每个角色和通用池都有四个等阶。
const GRADES := ["白","蓝","紫","金"]
const BLUE := ["cut","unwind","seam","burst","veil","wick","chime","parry","forge","read","wave","flurry"]
const PURPLE := ["stitch","tangle","echo","moth","quake","anvil","focus","still"]
const GOLD := ["ribbon","bobbin","night","prism","toll","temper","speed","bracelet"]

const RELICS := {
	"shuttle": ["燕尾梭","每轮首次用一张牌连击同一敌人 3 次，给它多缠 2 根线。"],
	"mirror": ["引魂镜","第 1、3、5 等奇数轮，第一张攻击牌免费再打一次。"],
	"clapper": ["金钟舌","获得护甲时，将一半数值向下取整存为钟鸣，每轮最多存 10 点。"],
	"jade": ["长生扣","每次战斗胜利，恢复 5 点生命。"],
	"fire": ["燎原芯","每次出牌的每一击伤害 +2。"],
	"ring": ["小满环","每轮多抽 1 张牌。"],
	"sun": ["旭日珀","第 1、3、5 等奇数轮多 1 点能量。"],
	"leaf": ["回风叶","闪避挡下本会命中的攻击，下轮补回少抽的 1 张牌，仍不能闪避。"],
	"scarab": ["甲虫扣","每轮开始获得 4 护甲。"],
	"thorn": ["荆棘铠","本轮出过牌后，每次格挡都向攻击者反弹所挡伤害。"],
	"jade_eye": ["鸦眼","普攻改为同时命中所有敌人，各造成 6 伤害。"],
	"lotus": ["并蒂莲","每轮第 3 张牌打出后，回 1 能并抽 1 张。"],
	"fan": ["赤羽扇","群体攻击牌每击额外造成 3 伤害。"],
	"dice": ["海蓝骰","每间市集第一次刷新免费。"],
	"gourd": ["春露葫芦","在篝火休息时多恢复 10 点生命。"],
	"fang": ["碎甲牙","出招时目标有护甲，这段攻击每击伤害 +3。"],
	"glass": ["流沙盏","闪避时间延长 0.08 秒，距离不变。"],
	"crane": ["折纸鹤","本轮结束时还有能量，下一轮多 1 能量。"],
	"arrow": ["焰尾矢","自动普攻额外造成 4 伤害。"],
	"pin": ["月白簪","第 2、4、6 等偶数轮开始时获得 7 护甲。"],
	"horn": ["镇潮螺","打断敌方行动或击杀正在召唤的敌人，获得 8 护甲。"],
	"seed": ["长青种","战斗胜利时生命低于一半，恢复 8 点生命。"],
	"drum": ["催阵鼓","每场战斗第一轮多 1 能量。"],
	"trap": ["捕风夹","本轮出过牌后，首次避开攻击，对出手的敌人造成 7 伤害。"],
}
const UNIVERSAL := ["jade","fire","ring","sun","leaf","scarab","thorn","jade_eye","lotus",
	"fan","dice","gourd","fang","glass","crane","arrow","pin","horn","seed","drum","trap"]
const EXHAUST := ["ribbon","night","prism","toll","temper","speed"]


static func base(code: String) -> String:
	return code.trim_suffix("+")


static func grade(code: String) -> int:
	var key := base(code)
	if key in GOLD: return 3
	if key in PURPLE: return 2
	if key in BLUE: return 1
	return 0


# 按等阶权重抽取，再在同阶中等概率选牌。去掉已经抽走的牌种，不让空档吞掉概率。
static func offer(pool_cards: Array, weights: Array, rng: RandomNumberGenerator) -> String:
	var tiers := [[],[],[],[]]
	for code in pool_cards: tiers[grade(code)].append(code)
	var total := 0
	for i in tiers.size():
		if not tiers[i].is_empty(): total += weights[i]
	if total == 0: return pool_cards[rng.randi_range(0,pool_cards.size()-1)]
	var roll := rng.randi_range(0,total-1)
	for i in tiers.size():
		if tiers[i].is_empty(): continue
		roll -= weights[i]
		if roll < 0: return tiers[i][rng.randi_range(0,tiers[i].size()-1)]
	return pool_cards.front()


static func read(code: String) -> Dictionary:
	var key := base(code)
	var card: Array = CARDS[key]
	var up := code.ends_with("+")
	return {"id":key, "up":up, "name":card[0] + ("+" if up else ""), "attack":card[1]=="攻",
		"grade":grade(key), "cost":card[3 if up else 2], "text":card[5 if up else 4], "art":card[6]}


static func pool(hero: String) -> Array:
	return HEROES[hero].pool + COMMON


static func shuffled(items: Array, rng: RandomNumberGenerator) -> Array:
	var out := items.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var other := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[other]
		out[other] = tmp
	return out
