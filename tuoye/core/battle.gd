extends RefCounted
## 动态回合。暂停只冻结敌方时钟和位移，手牌、能量和本轮的触发记录保持不变。
const Ascent := preload("res://core/ascent.gd")
const Book := preload("res://core/catalog.gd")
const Foes := preload("res://core/foes.gd")
const HAND_LIMIT := 9
const ROUND_TIME := 4.0
const STEP_TIME := 0.22
const DODGE_COST := 1
const BREAK_COST := 2
const WALK := 338.0

var s: Dictionary
var events: Array = []
var rng := RandomNumberGenerator.new()
var timing := RandomNumberGenerator.new()
var aid_seed: int


func start(player: Dictionary, enemies: Array, tier: String, act: int, battle_seed: int) -> void:
	rng.seed = battle_seed
	timing.seed = battle_seed ^ 0x52714
	aid_seed = battle_seed ^ 0x71AC35
	events.clear()
	s = {
		"hero":player.hero, "hp":player.hp, "relics":player.relics.duplicate(),
		"friends":player.friends.duplicate(), "level":player.get("level",0), "act":act, "tier":tier, "round":0,
		"aid":player.get("aid",{}).duplicate(), "aid_result":{},
		"phase":"plan", "elapsed":0.0, "pos":Vector2(415, 489), "dir":Vector2.UP,
		"deck":Book.shuffled(player.deck, rng), "hand":[], "discard":[], "gone":[],
		"armor":0, "lamps":0, "chime":0, "oil":0, "bank":0, "carry":false,
		"foes":[], "target":0, "spawned":0, "loan_used":false, "total":0,
		"played":0, "broke":false, "absorbed":0, "best":0, "round_hit":0, "avoided":0, "stopped":0,
	}
	for i in enemies.size():
		var foe := Foes.make(enemies[i], i, act, tier)
		Ascent.opening(s.level,foe,tier,false)
		s.foes.append(foe)
	_next_round()
	# 奇遇的补给只作用于这场的首轮。旅程在结算时清空，战斗重载不会吞掉奖励。
	var boon: Dictionary = player.get("boon",{})
	s.energy += boon.get("energy",0)
	_block(boon.get("armor",0))
	_draw(boon.get("draw",0))


func _next_round() -> void:
	s.best = maxi(s.best, s.round_hit)
	s.round_hit = 0
	s.round_overkill = 0
	s.round += 1
	s.discard.append_array(s.hand)
	s.hand.clear()
	s.elapsed = 0.0
	s.phase = "plan"
	if s.round > 1 and s.energy > 0 and has("crane"): s.bank += 1
	s.energy = 3 + int(has("sun") and s.round % 2 == 1) + s.bank
	if s.round == 1 and has("drum"): s.energy += 1
	s.snared = false
	s.bank = 0
	s.acted = 0
	s.last_attack = -1
	s.unwound = false
	s.auto = false
	s.first_attack = true
	s.shuttled = false
	s.converted = 0
	s.parry = 0
	s.replied = false
	# 按发动次数结算休整。空闪、被锁链打断和提前结束都不会退还代价。
	s.fatigued = s.get("dashes",0) > 0
	if not s.fatigued: s.leaf_saved = false
	s.dashes = 0
	s.dash_left = 0.0
	s.slipped = false
	s.stun = 0.0
	s.echo = 0
	s.bonus = 0
	s.bobbin = 0
	s.lamps += s.oil
	if not s.carry:
		s.armor = 0
	s.carry = false
	if has("scarab"):
		_block(4)
	if has("pin") and s.round % 2 == 0: _block(7)
	# 起手补牌不占用主动抽牌的重洗机会。
	s.can_shuffle = true
	var lost_draw := int(s.fatigued and not s.leaf_saved)
	_draw(5 + int(has("ring")) - lost_draw - int(s.level>=Ascent.FOG and s.round==1))
	s.can_shuffle = true
	var spawn := _free_slot()
	var times := Foes.schedule(s.foes,timing)
	var due: bool = s.round % 3 == 2
	for i in s.foes.size():
		var foe: Dictionary = s.foes[i]
		if s.level>=Ascent.STORM and s.tier=="boss" and foe.boss and s.round%2==0:
			_buff(foe,"armor",12)
			_buff(foe,"rage",2)
		foe.intent = Foes.form(foe, s.pos, s.act, times[i], spawn, timing.randf_range(2.82,3.70), due and i == 0)
		if s.level>=Ascent.FANGS:
			if foe.intent.id not in Foes.SUPPORT: foe.intent.damage += 1
			if foe.intent.has("follow"): foe.intent.follow.damage += 1
		if foe.intent.id == "call":
			spawn = -1
	events.append({"kind":"round","value":s.round})


func _free_slot() -> int:
	var bounds: Array = Foes.LIMITS[s.tier]
	if s.foes.size() >= bounds[0] or s.spawned >= bounds[1]:
		return -1
	for i in bounds[0]:
		if foe_at(i).is_empty():
			return i
	return -1


func has(id: String) -> bool:
	return s.relics.has(id)


func active() -> bool:
	return s.phase == "plan" or s.phase == "live"


func foe_at(slot: int) -> Dictionary:
	for foe in s.foes:
		if foe.slot == slot:
			return foe
	return {}


func target() -> Dictionary:
	return foe_at(s.target)


func select(slot: int) -> void:
	if not foe_at(slot).is_empty():
		s.target = slot


func cycle() -> void:
	if not s.foes.is_empty():
		var i: int = s.foes.find(target())
		select(s.foes[(i + 1) % s.foes.size()].slot)


func toggle() -> void:
	if active():
		s.phase = "live" if s.phase == "plan" else "plan"


func can_end_round() -> bool:
	if not active() or (s.acted>0 and not s.auto) or s.dash_left>0 or s.stun>0: return false
	for foe in s.foes:
		if not foe.intent.is_empty() and not foe.intent.done: return false
	return true


func end_round() -> bool:
	if not can_end_round(): return false
	_next_round()
	return true


func _draw(count: int) -> void:
	for i in count:
		if s.hand.size() >= HAND_LIMIT:
			return
		if s.deck.is_empty():
			if s.discard.is_empty(): return
			if not s.can_shuffle:
				events.append({"kind":"empty"})
				return
			s.can_shuffle = false
			s.deck = Book.shuffled(s.discard, rng)
			s.discard.clear()
			s.last_attack = -1
		s.hand.append(s.deck.pop_back())


func _can_recover() -> bool:
	# 只记实际打进弃牌堆的那一张。换轮、重洗或取回后，同名牌不会顶替它。
	return s.last_attack >= 0 and s.last_attack < s.discard.size() and Book.read(s.discard[s.last_attack]).attack


func blocked_reason(index: int) -> String:
	if not active() or index < 0 or index >= s.hand.size():
		return "没有这张牌"
	return _card_limit(Book.read(s.hand[index]))


func _card_limit(card: Dictionary) -> String:
	if s.energy < card.cost:
		return "还差 %d 能量" % (card.cost - s.energy)
	var foe := target()
	if foe.is_empty():
		return "请选择目标"
	match card.id:
		"cut","ribbon":
			if foe.lines == 0: return "目标未缠线"
		"unwind":
			if s.unwound: return "本轮已拆线"
			if not _can_recover(): return "本轮没有可取回的攻击牌"
			var need := 2 if card.up else 3
			if foe.lines < need: return "需要 %d 根线" % need
		"burst","wick","prism":
			if s.lamps == 0: return "需要灯火"
		"toll","temper":
			if s.armor == 0: return "需要护甲"
	return ""


func aid_left() -> int:
	var count := 0
	for key in s.aid: count += s.aid[key]
	return count


func aid_limit() -> String:
	if not active(): return "战斗已结束"
	if not s.aid_result.is_empty(): return "本场已求援"
	if aid_left()==0: return "求援已用尽"
	if s.energy<1: return "求援需 1 能量"
	if target().is_empty(): return "请选择目标"
	return ""


func aid_pool(hero: String) -> Array:
	var pool := []
	if not Book.HEROES.has(hero) or hero==s.hero: return pool
	for code in Book.HEROES[hero].aid:
		if _card_limit(Book.read(code)).is_empty(): pool.append(code)
	return pool


func call_aid(source: String) -> bool:
	if not aid_limit().is_empty() or s.aid.get(source,0)<=0: return false
	# 每场只能兑现一次。只在确认时按战斗种子抽取，不占用洗牌或敌人出招的随机序列。
	var roll := RandomNumberGenerator.new()
	roll.seed = aid_seed
	var hero := source
	if source=="random":
		var others := Book.HEROES.keys()
		others.erase(s.hero)
		hero = others[roll.randi_range(0,others.size()-1)]
	var pool := aid_pool(hero)
	if pool.is_empty(): return false
	var card := Book.read(pool[roll.randi_range(0,pool.size()-1)])
	var before: int = s.total
	var overkill: int = s.round_overkill
	var armor: int = s.armor
	var hand: int = s.hand.size()
	var blocked: int = s.absorbed
	var lamps: int = s.lamps
	var chime: int = s.chime
	var original := target()
	var lines: int = original.lines
	s.aid[source] -= 1
	s.energy -= card.cost
	# 旅人的牌只结算自身效果，不进入手牌或弃牌，也不抢玩家的首击、回光和第三张牌。
	s.aid_result = {"source":source,"hero":hero,"card":card.id,"cost":card.cost}
	events.append({"kind":"aid","hero":hero,"card":card.id})
	_resolve(card)
	s.aid_result.merge({"finished":s.phase=="win","damage":s.total-before,"armor":s.armor-armor,
		"overkill":s.round_overkill-overkill,
		"draw":s.hand.size()-hand,"blocked":s.absorbed-blocked,
		"lamps":s.lamps-lamps,"chime":s.chime-chime,
		"lines":original.lines-lines if original.hp>0 else 0})
	return true


## 在完全独立的状态和同一个随机序列上试出一张牌，不推进实战的随机流。
func preview(index: int) -> Dictionary:
	var reason := blocked_reason(index)
	if not reason.is_empty():
		return {"reason":reason}
	var trial = get_script().new()
	trial.s = s.duplicate(true)
	trial.rng.state = rng.state
	trial.play(index)
	var returns := ""
	var lotus_draw := false
	var repeated := 0
	var exhausted := false
	var targets := {}
	var kills := []
	var lost := 0
	for event in trial.events:
		if event.kind == "hit":
			# 保留各槽位最后一次受击的结果。首领倒下会清空全场，撤退的随从没有被击杀。
			targets[event.slot] = {"hp":event.hp,"armor":event.armor}
			lost += event.lost
			if event.lethal: kills.append(Foes.MONSTERS[event.id][0])
		if event.kind == "return":
			returns = event.value
		if event.kind == "lotus": lotus_draw = not event.value.is_empty()
		if event.kind == "empty": exhausted = true
		if event.kind == "repeat":
			repeated += 1
	var after: Dictionary = trial.s
	var foe: Dictionary = trial.foe_at(s.target)
	var dead: bool = s.target in targets and targets[s.target].hp==0
	return {"reason":"", "damage":after.total - s.total, "absorbed":after.absorbed - s.absorbed, "energy":after.energy,
		"targets":targets, "lost":lost, "kills":kills,
		"armor":after.armor - s.armor, "drawn":after.hand.size() - s.hand.size() + 1,
		"return":returns, "lotus":lotus_draw, "stops_shock":not shock_source().is_empty() and trial.shock_source().is_empty(),
		"lines":foe.get("lines",0 if dead else target().lines), "dead":dead,
		"lamps":after.lamps, "chime":after.chime, "echoes":repeated, "exhausted":exhausted}


func play(index: int) -> bool:
	if not blocked_reason(index).is_empty():
		return false
	var code: String = s.hand.pop_at(index)
	var card := Book.read(code)
	var prev: int = s.total
	var overkill: int = s.round_overkill
	s.energy -= card.cost
	s.acted += 1
	s.played += 1
	target().lines += s.bobbin
	var repeats := 0
	if card.attack:
		repeats = s.echo + int(s.first_attack and s.round % 2 == 1 and has("mirror"))
		s.first_attack = false
		s.echo = 0
		if card.cost == 1 and not s.loan_used and s.friends.has("qing"):
			s.loan_used = true
			repeats += 1
	events.append({"kind":"card","id":card.id,"name":card.name,"attack":card.attack})
	for i in repeats + 1:
		if not active():
			break
		if i > 0:
			events.append({"kind":"repeat","value":card.name})
		_resolve(card)
	if card.id in Book.EXHAUST:
		s.gone.append(code)
	else:
		if card.attack: s.last_attack = s.discard.size()
		s.discard.append(code)
	if s.acted == 3 and has("lotus"):
		s.energy += 1
		var count: int = s.hand.size()
		_draw(1)
		events.append({"kind":"lotus","value":Book.read(s.hand.back()).name if s.hand.size() > count else ""})
	events.append({"kind":"end_card","name":card.name,"value":s.total-prev,"overkill":s.round_overkill-overkill})
	return true


func _resolve(card: Dictionary) -> int:
	var up: bool = card.up
	var foe := target()
	var lines: int = foe.lines
	match card.id:
		"needle","tangle":
			return _attack(4 if up else 3,3,1,card.id=="tangle",int(up))
		"cut":
			foe.lines = 0
			var per_line := (9 if up else 6) + (3 if lines>=6 else 0)
			if lines > 0: return _attack(lines * per_line)
		"unwind":
			foe.lines -= 2 if up else 3
			s.energy += 1
			var recovered: String = s.discard.pop_at(s.last_attack)
			s.last_attack = -1
			s.unwound = true
			s.hand.append(recovered)
			events.append({"kind":"return","value":Book.read(recovered).name})
		"sweep":
			return _attack(10 if up else 7,1,2 if up else 1,true)
		"sew":
			if lines > 0: _draw(1)
			return _attack(13 if up else 9,1,3 if up else 2)
		"guard","seam","veil","brace","parry":
			_block(8 if up else 5)
			match card.id:
				"seam": foe.lines += 3 if up else 2
				"veil":
					if s.lamps>0: s.lamps += 1
				"brace": s.chime += 5 if up else 3
				"parry": s.parry += 1
		"stitch":
			return _attack(8 if up else 5,1,2 if up else 1)
		"ribbon":
			foe.lines *= 2
		"bobbin":
			s.bobbin += 3 if up else 2
		"light":
			s.lamps += 3 if up else 2
			_draw(1)
		"spark":
			return _attack(5 if up else 4,1 + mini(s.lamps,Book.SPARK_EXTRA_LIMIT))
		"burst":
			var lamps: int = s.lamps
			s.lamps = 0
			if lamps > 0: return _attack(lamps * (12 if up else 7),1,0,true)
		"swarm":
			s.lamps += 2 if up else 1
			return _attack(10 if up else 5,1,0,true)
		"echo":
			s.echo += 1
		"wick":
			s.lamps -= 1
			s.energy += 1
			_draw(2 if up else 1)
		"night":
			s.oil += 2
		"moth":
			s.lamps += 1
			return _attack(10 if up else 6)
		"prism":
			s.lamps += mini(4,s.lamps)
		"slam":
			return _attack(floori(s.armor * 0.5) + (11 if up else 8))
		"chime":
			var power: int = s.chime
			s.chime = 0
			return _attack(14 + power * 3 if up else 12 + power * 2)
		"clang":
			_block(5 if up else 3)
			return _attack(11 if up else 6,1,0,true)
		"toll":
			s.chime += s.armor * (2 if up else 1)
			s.armor = 0
		"forge":
			s.carry = true
		"quake":
			return _attack(mini(s.chime,Book.QUAKE_BONUS_LIMIT) + (18 if up else 12),1,0,true)
		"anvil":
			s.chime += 5 if up else 3
			return _attack(9 if up else 6)
		"temper":
			_block(s.armor)
			if up: _draw(1)
		"step":
			_block(3 if up else 2)
			_draw(1)
		"read":
			_draw(2)
		"speed":
			s.energy += 2 if up else 1
			_draw(1)
		"flurry":
			return _attack(6 if up else 5,4 if up else 3)
		"focus":
			s.bonus += 5 if up else 3
		"wave":
			return _attack(15 if up else 10,1,0,true)
		"still":
			s.bank += 2 if up else 1
		"bracelet":
			if not foe.intent.is_empty() and not foe.intent.done:
				foe.intent.done = true
				foe.intent.cancelled = true
				_interrupt(foe)
			return _attack(24 if up else 14)
	return 0


func shock_source() -> Dictionary:
	for foe in s.foes:
		if foe.intent.get("id","") == "shock" and not foe.intent.done:
			return foe
	return {}


func break_reason(index: int = -1) -> String:
	if not active() or shock_source().is_empty(): return "当前没有震场"
	if s.broke: return "本场已用过破招"
	if s.energy < BREAK_COST: return "破招还差 %d 能量" % (BREAK_COST - s.energy)
	if index == -1:
		for code in s.hand:
			if Book.read(code).attack: return ""
		return "破招需要弃一张攻击牌"
	if index < 0 or index >= s.hand.size(): return "没有这张牌"
	return "" if Book.read(s.hand[index]).attack else "只能弃攻击牌"


func break_shock(index: int) -> bool:
	if index < 0 or not break_reason(index).is_empty(): return false
	# 弃牌不是打牌，不触发第三张、重放或拆线。费用和弃牌在选定后一起扣除。
	var foe := shock_source()
	var code: String = s.hand.pop_at(index)
	s.energy -= BREAK_COST
	s.broke = true
	s.discard.append(code)
	foe.intent.done = true
	foe.intent.cancelled = true
	_interrupt(foe)
	events.append({"kind":"break","value":Book.read(code).name})
	return true


func _interrupt(foe: Dictionary) -> void:
	s.stopped += 1
	if has("horn"): _block(8)
	events.append({"kind":"stop","pos":foe.pos})


func _block(amount: int) -> void:
	s.armor += amount
	if has("clapper"):
		var converted := mini(amount / 2, 10 - s.converted)
		s.chime += converted
		s.converted += converted
	if amount > 0:
		events.append({"kind":"block","value":amount,"pos":s.pos})


func _attack(damage: int, hits: int = 1, lines: int = 0, all: bool = false, full_hit_lines: int = 0) -> int:
	var victims: Array = s.foes.duplicate() if all else [target()]
	var count := 0
	for foe in victims:
		if not active(): break
		var power: int = damage + s.bonus + (2 if has("fire") else 0)
		if all and has("fan"): power += 3
		if foe.armor > 0 and has("fang"): power += 3
		var landed := mini(hits, ceili(float(foe.hp + foe.armor) / power))
		foe.lines += landed * lines
		if landed == hits: foe.lines += full_hit_lines
		if landed >= 3 and has("shuttle") and not s.shuttled:
			s.shuttled = true
			foe.lines += 2
			events.append({"kind":"shuttle","pos":foe.pos})
		_hit(foe,power,landed,"attack")
		count += landed
	return count


func _hit(foe: Dictionary, damage: int, hits: int, source: String) -> void:
	var blocked := mini(damage * hits,foe.armor)
	foe.armor -= blocked
	s.absorbed += blocked
	var amount := damage * hits - blocked
	var lost := mini(foe.hp,amount)
	foe.hp -= amount
	s.total += amount
	s.round_hit += amount
	s.round_overkill += amount-lost
	s.best = maxi(s.best, s.round_hit)
	events.append({"kind":"hit","pos":foe.pos,"slot":foe.slot,"value":damage,"hits":hits,"source":source,"blocked":blocked,
		"hp":maxi(0,foe.hp), "armor":foe.armor, "lost":lost,
		"lethal":foe.hp <= 0, "id":foe.id, "boss":foe.boss})
	if foe.hp > 0:
		return
	if not foe.intent.is_empty() and foe.intent.id == "call" and not foe.intent.done:
		_interrupt(foe)
	s.foes.erase(foe)
	if foe.boss or s.foes.is_empty():
		s.foes.clear()
		s.phase = "win"
	elif s.target == foe.slot:
		select(s.foes[0].slot)


func dash_time() -> float:
	return STEP_TIME + (0.08 if has("glass") else 0.0) - (0.04 if s.level>=Ascent.SAND else 0.0)


func dodge_limit() -> String:
	if s.fatigued: return "休整中，本轮禁闪"
	if s.dashes > 0: return "本轮已闪避"
	if s.stun > 0: return "锁链缠身，不能闪避"
	if s.energy < DODGE_COST: return "闪避还差 %d 能量" % (DODGE_COST - s.energy)
	return ""


func dodge_reason() -> String:
	if s.phase != "live": return "右键或 E 开始行动"
	return dodge_limit()


func dodge(direction: Vector2) -> bool:
	if not dodge_reason().is_empty(): return false
	if not direction.is_zero_approx():
		s.dir = direction.normalized()
	s.dashes += 1
	s.energy -= DODGE_COST
	s.dash_left = dash_time()
	events.append({"kind":"dodge","pos":s.pos})
	return true


func tick(delta: float, direction: Vector2) -> void:
	if s.phase != "live":
		return
	var previous_pos: Vector2 = s.pos
	s.elapsed += delta
	s.stun = maxf(0.0, s.stun - delta)
	if s.dash_left > 0:
		var speed := 191.0 / dash_time()
		s.pos = Foes.floor_point(s.pos + s.dir * Foes.SCALE * speed * minf(s.dash_left,delta))
		s.dash_left = maxf(s.dash_left - delta, 0.0)
	elif s.stun <= 0.0 and not direction.is_zero_approx():
		s.dir = direction.normalized()
		s.pos = Foes.floor_point(s.pos + s.dir * Foes.SCALE * WALK * delta)
	if s.acted > 0 and not s.auto and s.elapsed >= 0.25:
		s.auto = true
		var victims: Array = s.foes.duplicate() if has("jade_eye") else [target()]
		for foe in victims:
			if not active(): return
			_hit(foe,(6 if has("jade_eye") else 4) + (4 if has("arrow") else 0),1,"auto")
	# 新召唤物下轮行动。飞针也可能在同一帧击杀队列里尚未出手的敌人。
	for foe in s.foes.duplicate():
		if not active(): return
		if foe.hp <= 0: continue
		var move: Dictionary = foe.intent
		if move.is_empty() or move.done:
			continue
		if move.tracking and s.elapsed < move.time - move.lock:
			# 截击预测直行落点。速度受走速限制，闪避不会把预警圈甩出场地。
			var velocity: Vector2 = ((s.pos - previous_pos) / Foes.SCALE / maxf(delta,0.0001)).limit_length(WALK)
			move.aim = Foes.floor_point(s.pos + velocity * Foes.SCALE * move.lead)
		if s.elapsed >= move.time:
			_execute(foe)
			if move.done and move.has("follow") and foe.hp > 0 and active():
				foe.intent = move.follow
				foe.intent.aim = s.pos
				events.append({"kind":"follow","value":foe.intent.name,"pos":foe.pos})
	if s.phase == "live" and s.elapsed >= ROUND_TIME - 0.00001:
		_next_round()


func _buff(foe: Dictionary, key: String, value: int) -> void:
	var limit := Foes.MAX_RAGE if key=="rage" else Foes.MAX_ARMOR
	var added := mini(value,limit-foe[key])
	foe[key] += added
	if added>0: events.append({"kind":key,"pos":foe.pos,"value":added})


func _execute(foe: Dictionary) -> void:
	var move: Dictionary = foe.intent
	var inside := Foes.contains(move, s.pos)
	events.append({"kind":"action","pos":foe.pos,"zone":Foes.zone(move),"id":move.id,"slot":foe.slot})
	move.hits -= 1
	move.done = move.hits <= 0
	if not move.done:
		move.time += 0.21
	match move.id:
		"call":
			if _free_slot() < 0 or not foe_at(move.spawn).is_empty():
				return
			var chick := Foes.make("chick",move.spawn,s.act,s.tier)
			Ascent.opening(s.level,chick,s.tier,true)
			s.foes.append(chick)
			s.spawned += 1
			events.append({"kind":"summon","pos":chick.pos})
			return
		"shell","vault","rally":
			for other in s.foes:
				if move.id == "vault" and other != foe: continue
				var key := "rage" if move.id == "rally" else "armor"
				_buff(other,key,move.damage)
			return
		"heal":
			for other in s.foes:
				var healed := mini(other.max_hp - other.hp, move.damage)
				other.hp += healed
				if healed > 0:
					events.append({"kind":"heal","pos":other.pos,"value":healed})
			return
	var slipped: bool = inside and move.id not in ["hook","shock"] and s.dash_left > 0
	if not inside or slipped:
		s.avoided += 1
		events.append({"kind":"miss","pos":s.pos})
		if slipped and not s.slipped:
			s.slipped = true
			if has("leaf"):
				s.leaf_saved = true
				events.append({"kind":"leaf"})
			if s.acted > 0 and s.friends.has("fei"): _hit(target(),8,1,"friend")
		if s.acted > 0 and has("trap") and not s.snared and foe.hp > 0 and active():
			s.snared = true
			_hit(foe,7,1,"counter")
		return
	if move.id == "hook":
		events.append({"kind":"hook","interrupted":s.dash_left > 0,"pos":s.pos})
		s.dash_left = 0.0
		s.stun = 0.29
	var shielded := mini(s.armor, move.damage)
	var lost: int = move.damage - shielded
	s.armor -= shielded
	s.hp = maxi(0, s.hp - lost)
	if s.hero == "duo":
		s.chime += shielded
	events.append({"kind":"hurt","pos":s.pos,"value":lost,"blocked":shielded})
	if s.hp <= 0:
		s.phase = "lose"
		s.cause = foe.name+" · "+move.name
		return
	if s.acted == 0: return
	var replies: int = s.parry + int(has("thorn"))
	if lost == 0 and s.friends.has("duo") and not s.replied:
		s.replied = true
		replies += 1
	if replies > 0 and shielded > 0:
		_hit(foe,shielded * replies,1,"counter")
