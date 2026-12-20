extends RefCounted
## 意图、警戒区、受击都使用同一块投影后的地面。以角色脚下的点判定。

const CENTER := Vector2(800, 407)
const BOUNDS := Vector2(682, 207)
const SCALE := Vector2(1, 0.55)
const SLOTS := [Vector2(1102,417), Vector2(842,293), Vector2(1290,492),
	Vector2(741,548), Vector2(1324,320)]
const LIMITS := {"normal":[3,2], "elite":[4,3], "boss":[5,4]}
const MONSTERS := {
	"caller": ["提铃鸦使",28,0,["call","fan","call","hunt"]],
	"guard": ["铁面鸦卫",24,1,["fan","slam","beam"]],
	"chick": ["雏鸦",12,2,["peck","beam"]],
	"spider": ["织网蛛",32,3,["hook","hunt","hook"]],
	"lantern": ["灯火妖",26,4,["beam","heal","hunt","heal"]],
	"ranger": ["断羽猎手",38,5,["hunt","beam","fan"]],
	"crow": ["噬钟鸦",150,0,["feather","call","hook","fan"]],
	"mask": ["千面班主",158,1,["call","hunt","hook","feather"]],
	"king": ["不落铁王",330,2,["slam","hook","call","quake"]],
	"singer": ["沉潮歌者",310,3,["tide","call","feather","hunt"]],
	"snake": ["食契者",495,4,["hook","hunt","call","quake"]],
	"queen": ["织梦女王",465,5,["feather","tide","call","hook"]],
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
	"queen":["入梦","quake",19,216.0,0.70],
}
const MOVES := {
	"call": ["召雏鸦",0], "heal":["群疗",8], "fan":["横扫",10], "slam":["重击",14],
	"beam":["直刺",9], "hunt":["追射",11], "hook":["锁链",12], "peck":["啄击",6],
	"feather":["羽刃",6], "quake":["撼地",17], "tide":["潮涌",14],
}


static func make(id: String, slot: int, act: int, tier: String) -> Dictionary:
	var data: Array = MONSTERS[id]
	var boss := id in BOSSES
	var hp := int(data[1])
	if not boss:
		hp = roundi(hp * [1.0, 1.75, 2.55][act] * (1.32 if tier == "elite" and id != "chick" else 1.0))
	return {"id":id, "slot":slot, "pos":SLOTS[slot], "boss":boss, "name":data[0], "art":data[2],
		"hp":hp, "max_hp":hp, "turn":0, "lines":0, "intent":{}}


static func floor_point(point: Vector2) -> Vector2:
	return CENTER + ((point - CENTER) / BOUNDS).limit_length(1.0) * BOUNDS


static func form(foe: Dictionary, aim: Vector2, act: int, at: float, spawn: int) -> Dictionary:
	var pattern: Array = MONSTERS[foe.id][3]
	var kind: String = pattern[foe.turn % pattern.size()]
	if kind == "call" and spawn < 0:
		kind = "hunt"
	var amount: int = MOVES[kind][1]
	if amount > 0:
		amount += act * (2 if kind == "feather" else 3)
		if foe.boss and kind not in ["feather","quake"]:
			amount += 4
	var intent := {"id":kind, "name":MOVES[kind][0], "damage":amount, "origin":foe.pos,
		"aim":aim, "time":at, "hits":3 if kind == "feather" else 1, "done":false,
		"tracking":kind in ["hunt","quake","tide"], "lock":0.72 if kind != "hunt" else 0.58,
		"spawn":spawn if kind == "call" else -1}
	if kind == "call":
		intent.aim = SLOTS[spawn]
	elif foe.boss:
		var second: Array = FOLLOW[foe.id]
		intent.follow = {"id":second[1],"name":second[0],"damage":second[2],"origin":foe.pos,
			"aim":aim,"time":3.52,"hits":1,"done":false,"tracking":true,"radius":second[3],
			"lock":second[4],"spawn":-1}
	foe.turn += 1
	return intent


static func caption(intent: Dictionary) -> String:
	if intent.is_empty():
		return "下轮行动"
	if intent.done:
		return "已行动" if not intent.get("cancelled", false) else "已打断"
	match intent.id:
		"call": return "召唤雏鸦"
		"heal": return "全体 +%d" % intent.damage
		"hook": return "破闪 · %d" % intent.damage
		"feather": return "羽刃 %d×%d" % [intent.damage, intent.hits]
	return "%s %d" % [intent.name,intent.damage]


static func zone(intent: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	if intent.is_empty() or intent.done or intent.id == "heal":
		return points
	var origin: Vector2 = intent.origin
	var aim: Vector2 = intent.aim
	var axis := ((aim - origin) / SCALE).normalized()
	if axis.is_zero_approx():
		axis = Vector2.LEFT
	match intent.id:
		"call","peck","slam","hunt","quake":
			var radius: float = intent.get("radius",{"call":65.0,"peck":125.0,"slam":200.0,"hunt":158.0,"quake":223.0}[intent.id])
			for i in 48:
				points.append(aim + Vector2.from_angle(TAU * i / 48.0) * radius * SCALE)
		"fan","feather":
			var spread := 0.35 if intent.id == "fan" else 0.47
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
	if intent.is_empty() or intent.done or intent.id in ["call","heal"]:
		return false
	return Geometry2D.is_point_in_polygon(point, zone(intent))
