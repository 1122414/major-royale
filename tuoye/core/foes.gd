extends RefCounted
## 意图、警戒区、受击都使用同一块投影后的地面。以角色脚下的点判定。

const Book := preload("res://core/catalog.gd")
const CENTER := Vector2(800, 407)
const BOUNDS := Vector2(682, 207)
const SCALE := Vector2(1, 0.55)
const SLOTS := [Vector2(1102,417), Vector2(842,293), Vector2(1290,492),
	Vector2(741,548), Vector2(1324,320)]
const LIMITS := {"normal":[3,2], "elite":[4,3], "boss":[5,4], "duel":[1,0]}
const SUPPORT := ["call","heal","shell","rally","vault"]
const VISITORS := ["lion","drum","crane","ray","viper","ajiu"]
const MAX_ARMOR := 32
const MAX_RAGE := 6
const MONSTERS := {
	"caller": ["提铃鸦使",28,0,["call","fan","call","hunt"]],
	"guard": ["铁面鸦卫",24,1,["fan","shell","slam","beam"]],
	"chick": ["雏鸦",12,2,["peck","beam"]],
	"spider": ["织网蛛",32,3,["hook","hunt","hook"]],
	"lantern": ["灯火妖",26,4,["beam","heal","hunt","heal"]],
	"ranger": ["断羽猎手",38,5,["hunt","beam","fan"]],
	"lion": ["玉面狮",40,0,["shell","slam","vault","fan"]],
	"drum": ["催阵鬼",33,1,["rally","beam","rally","slam"]],
	"crane": ["折纸鹤",30,2,["pin","fan","hunt"]],
	"ray": ["巡灯鳐",35,3,["tide","shell","heal","hunt"]],
	"viper": ["紫冠蛇",37,4,["pin","hook","pin","rally"]],
	"ajiu": ["阿玖",145,5,["coin","vault","hook","coin","rally"]],
	"crow": ["噬钟鸦",150,0,["feather","call","hook","fan"]],
	"mask": ["千面班主",158,1,["call","hunt","hook","feather"]],
	"king": ["不落铁王",345,2,["slam","vault","hook","call","quake"]],
	"singer": ["沉潮歌者",325,3,["tide","call","feather","hunt"]],
	"snake": ["食契者",510,4,["hook","pin","call","quake","rally"]],
	"queen": ["织梦女王",485,5,["feather","tide","call","hook","shell"]],
}
const BOSSES := ["crow","mask","king","singer","snake","queen"]
const TIPS := {
	"crow":"羽刃连打三次，落钟会追着你。",
	"mask":"开场召唤雏鸦，断招可打断召唤。",
	"king":"重击接大范围烙印，适合叠甲反击。",
	"singer":"连续两道横潮，留出上下移动的空间。",
	"snake":"先用锁链破闪，再追射。留闪避躲追击。",
	"queen":"三段羽刃后接入梦，记得离开落点。",
}
# 追击留到第一招以后，预告包含名称和伤害。锁定时间决定纯走位的余量。
const FOLLOW := {
	"crow":["落钟","hunt",10,185.0,0.63],
	"mask":["变脸","tide",11,148.0,0.56],
	"king":["烙印","quake",16,238.0,0.76],
	"singer":["退潮","tide",15,172.0,0.61],
	"snake":["追牙","hunt",17,163.0,0.54],
	"queen":["入梦","quake",19,195.0,0.70],
	"ajiu":["掷钱","pin",12,118.0,0.52],
}
const MOVES := {
	"call": ["召雏鸦",0], "heal":["群疗",8], "fan":["横扫",10], "slam":["重击",14],
	"beam":["直刺",9], "hunt":["追射",11], "hook":["锁链",12], "peck":["啄击",6],
	"feather":["羽刃",6], "quake":["撼地",17], "tide":["潮涌",14],
	"shell":["列阵",6], "vault":["铁壁",14], "rally":["擂鼓",2],
	"pin":["截击",11], "coin":["金钱镖",7], "shock":["震场",8],
}


static func make(id: String, slot: int, act: int, tier: String) -> Dictionary:
	var data: Array = MONSTERS[id]
	var boss := id in BOSSES or id == "ajiu"
	var hp := int(data[1])
	if id == "ajiu":
		hp = [145,252,370][act]
	elif not boss:
		var scale: float = [1.0, 1.80, 2.65][act]
		if id != "chick" and act == 0 and tier == "normal": scale = 1.15
		if id != "chick" and tier == "elite": scale *= 1.25
		hp = roundi(hp * scale)
	return {"id":id, "slot":slot, "pos":SLOTS[slot], "boss":boss, "name":data[0], "art":data[2],
		"hp":hp, "max_hp":hp, "turn":0, "lines":0, "armor":0, "rage":0, "intent":{}}


static func floor_point(point: Vector2) -> Vector2:
	return CENTER + ((point - CENTER) / BOUNDS).limit_length(1.0) * BOUNDS


# 各自的出手窗在轮首抽取，随机流与抽牌分离。追击和多段都须在本轮内落地。
static func schedule(foes: Array, rng: RandomNumberGenerator) -> Array:
	var order := Book.shuffled(range(foes.size()),rng)
	var result := []
	result.resize(foes.size())
	for i in order.size():
		var idx: int = order[i]
		var span := 2.65 / order.size()
		result[idx] = 0.72 + span * (i + rng.randf_range(0.08,0.92))
		if foes[idx].boss: result[idx] = rng.randf_range(0.93,1.88)
	return result


static func form(foe: Dictionary, aim: Vector2, act: int, at: float, spawn: int, follow_at := 3.38, shock := false) -> Dictionary:
	var pattern: Array = MONSTERS[foe.id][3]
	var kind: String = "shock" if shock else pattern[foe.turn % pattern.size()]
	if (kind == "call" and spawn < 0) or (kind == "rally" and foe.rage >= MAX_RAGE):
		kind = "hunt"
	var amount: int = MOVES[kind][1]
	if shock:
		amount += 6 * act + foe.rage + (2 if foe.boss else 0)
	elif kind not in SUPPORT:
		amount += foe.rage + 2 * act
		if foe.boss and kind not in ["feather","quake","coin"]: amount += 4
	elif kind in ["heal","vault","shell"]: amount += 2 * act
	var intent := {"id":kind, "name":MOVES[kind][0], "damage":amount, "origin":foe.pos,
		"aim":aim, "time":at, "hits":3 if kind in ["feather","coin"] else 1, "done":false,
		"tracking":not shock and kind not in SUPPORT, "lock":0.64, "lead":0.0,
		"spawn":spawn if kind == "call" else -1}
	match kind:
		"shock": intent.aim = CENTER
		"call": intent.aim = SLOTS[spawn]
		"hunt","pin","coin":
			intent.lock = 0.51 if kind != "coin" else 0.57
			intent.lead = 0.42 if kind == "pin" else 0.32
			intent.radius = 116.0 if kind == "pin" else 133.0
		"beam": intent.lead = 0.27
		"slam": intent.lead = 0.29
		"quake": intent.lock = 0.71
		"fan","feather": intent.lock = 0.67
	if foe.boss and kind != "call" and not shock:
		var second: Array = FOLLOW[foe.id]
		intent.follow = {"id":second[1],"name":second[0],"damage":second[2]+foe.rage+act*int(foe.id=="ajiu"),"origin":foe.pos,
			"aim":aim,"time":follow_at,"hits":1,"done":false,"tracking":true,"radius":second[3],
			"lock":second[4],"lead":0.36 if second[1] in ["hunt","pin"] else 0.15,"spawn":-1}
	if intent.tracking: intent.lock += 0.04
	if intent.has("follow"): intent.follow.lock += 0.04
	# 震场独占本次行动，下一轮继续原本的招式顺序。
	if not shock: foe.turn += 1
	return intent


static func caption(intent: Dictionary) -> String:
	if intent.is_empty():
		return "下轮行动"
	if intent.done:
		return "已行动" if not intent.get("cancelled", false) else "已打断"
	match intent.id:
		"call": return "召唤雏鸦"
		"heal": return "全体疗伤 %d" % intent.damage
		"shell": return "全体护甲 +%d" % intent.damage
		"vault": return "护甲 +%d" % intent.damage
		"rally": return "全体攻击 +%d" % intent.damage
		"coin": return "钱镖 %d×%d" % [intent.damage,intent.hits]
		"hook": return "破闪 · %d" % intent.damage
		"feather": return "羽刃 %d×%d" % [intent.damage, intent.hits]
	return "%s %d" % [intent.name,intent.damage]


static func zone(intent: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	if intent.is_empty() or intent.done or (intent.id in SUPPORT and intent.id != "call"):
		return points
	var origin: Vector2 = intent.origin
	var aim: Vector2 = intent.aim
	var axis := ((aim - origin) / SCALE).normalized()
	if axis.is_zero_approx():
		axis = Vector2.LEFT
	match intent.id:
		"shock":
			for i in 64:
				points.append(CENTER + Vector2.from_angle(TAU * i / 64.0) * BOUNDS)
		"call","peck","slam","hunt","quake","pin","coin":
			var radius: float = intent.get("radius",{"call":65.0,"peck":121.0,"slam":165.0,"quake":204.0}.get(intent.id,130.0))
			for i in 48:
				points.append(aim + Vector2.from_angle(TAU * i / 48.0) * radius * SCALE)
		"fan","feather":
			var spread := 0.29 if intent.id == "fan" else 0.34
			var reach := maxf(540.0, ((aim - origin) / SCALE).length() + 106.0)
			points.append(origin - axis * 20.0 * SCALE)
			for i in 25:
				points.append(origin + axis.rotated(lerpf(-spread,spread,i / 24.0)) * reach * SCALE)
		_:
			var half_width := 86.0
			if intent.id == "hook":
				half_width = 103.0
			if intent.id == "tide":
				axis = Vector2.LEFT
				origin = Vector2(1540, aim.y)
				half_width = intent.get("radius",155.0)
			var side := axis.orthogonal() * half_width
			for offset in [-axis * 28 + side,axis * 1580 + side,axis * 1580 - side,-axis * 28 - side]:
				points.append(origin + offset * SCALE)
	return points


static func contains(intent: Dictionary, point: Vector2) -> bool:
	if intent.is_empty() or intent.done or intent.id in SUPPORT:
		return false
	if intent.id == "shock": return true
	return Geometry2D.is_point_in_polygon(point, zone(intent))
