extends "res://tests/pilot_test.gd"
## 固定地图、选路、奖励偏好，比较走位速度和破招决策。输掉一局不是脚本错误。
var tactic := ""
var shocks := 0
var breaks := 0
var extended := false
var aid_timing := ""
var aid_calls := 0


func _initialize() -> void:
	extended = "--extended" in OS.get_cmdline_user_args()
	_walk_only()
	var sample := 64 if extended else 2
	for level in [0,5,10]:
		for gap in [36,24,12]:
			period = gap
			var choices := ["judge"]
			if gap==24: choices = ["first","attack","always","judge"]
			# 最快转向时，区分只打一张触发普攻和按顺序打完全部可用牌。
			elif gap==12 and level!=5: choices = ["once","first","judge"]
			for choice in choices:
				tactic = choice
				for hero in Book.HEROES:
					var wins := 0
					var previous := routes
					breaks = 0
					shocks = 0
					for i in sample:
						var run := Journey.new()
						run.begin(hero,371+i,i%2,false,level)
						_play(run,i)
						wins += int(run.s.phase=="clear")
					if routes-previous!=sample or breaks>shocks: failures+=1
					print("DECISION level=%d gap=%d tactic=%s hero=%s wins=%d/%d breaks=%d/%d" % [
						level,gap,choice,hero,wins,sample,breaks,shocks])
	print("TACTICS runs=%d failures=%d" % [routes,failures])
	quit(int(failures>0))


func _walk_only() -> void:
	var total := 0
	var wins := 0
	var stalls := 0
	var damage := 0
	for hero in Book.HEROES:
		for enemies in [["guard"],["caller","guard"],["crow"]]:
			for relics in [[],["trap","scarab","thorn"]]:
				for n in (12 if extended else 1):
					var b := Battle.new()
					var data: Dictionary = Book.HEROES[hero]
					b.start({"hero":hero,"hp":data.hp,"deck":data.starter,"relics":relics,"friends":[]},
						enemies,"boss" if enemies.has("crow") else "normal",0,855+n)
					for turn in 288:
						if not b.active(): break
						_move(b,12,false)
					total+=1
					wins+=int(b.s.phase=="win")
					stalls+=int(b.active())
					damage+=b.s.total
					if b.s.played!=0: failures+=1
	if wins or stalls or damage: failures+=1
	print("WALK fights=%d wins=%d unresolved=%d damage=%d" % [total,wins,stalls,damage])


func _fight(b: Battle) -> void:
	for turn in 40:
		if not b.active(): return
		if not b.shock_source().is_empty(): shocks+=1
		for card in 70:
			if not b.active(): return
			var index := -1
			if tactic in ["once","first"]:
				if tactic=="once" and card>0: break
				for i in b.s.hand.size():
					if b.blocked_reason(i).is_empty():
						index=i
						break
			else:
				index=best_card(b)
			if tactic in ["always","judge"] and _try_break(b,index):
				breaks+=1
				continue
			if aid_timing!="" and _try_aid(b,index): continue
			if index<0: break
			if not b.play(index):
				failures+=1
				return
		if not b.active(): return
		_move(b,period,tactic not in ["once","first"])


func _try_aid(b: Battle, index: int) -> bool:
	if not b.aid_limit().is_empty(): return false
	match aid_timing:
		"opening":
			if b.s.round!=1 or b.s.acted!=0: return false
		"spare":
			if index>=0: return false
		"danger":
			# 优先破招。没有安全的下一张时才赌震场，否则把余能留到强敌、低血或第三幕。
			var shock := b.shock_source()
			var gap: int = shock.intent.damage-b.s.armor if not shock.is_empty() else 0
			if gap>=mini(7,b.s.hp):
				if index>=0:
					var next := b.preview(index)
					if next.stops_shock or next.energy>0 or next.armor>=gap: return false
			elif index>=0 or (b.s.tier=="normal" and b.s.hp>24 and b.s.act<2):
				return false
		_: return false
	# 先用开局的随机求援，再按相逢顺序用承诺。确认前不读取结果。
	for source in b.s.aid:
		if b.s.aid[source]>0 and b.call_aid(source):
			aid_calls+=1
			return true
	failures+=1
	return false


func _try_break(b: Battle, index: int) -> bool:
	var chosen := break_index(b,index,7 if tactic=="judge" else -1)
	if chosen<0: return false
	if b.break_shock(chosen): return true
	failures+=1
	return false


static func break_index(b: Battle, index: int, threshold: int) -> int:
	if not b.break_reason().is_empty(): return -1
	if threshold>=0:
		var source := b.shock_source()
		var gap: int = source.intent.damage - b.s.armor
		if gap<mini(threshold,b.s.hp): return -1
		if index>=0:
			var next := b.preview(index)
			if next.stops_shock or next.energy>=Battle.BREAK_COST or next.armor>=gap: return -1
	# 只看公开预览，弃当前直接伤害最小的攻击牌。不读取未来牌序。
	var cheapest := -1
	var least := INF
	for i in b.s.hand.size():
		if not Book.read(b.s.hand[i]).attack: continue
		var p := b.preview(i)
		var damage: float = p.get("damage",0)+p.get("absorbed",0)
		if damage<least:
			least=damage
			cheapest=i
	return cheapest


func _move(b: Battle, gap: int, react: bool) -> void:
	b.toggle()
	var dir := Vector2.ZERO
	for step in 240:
		if b.s.phase!="live": break
		if step%gap==0: dir=avoid(b)
		if react and step%12==0 and b.dodge_reason().is_empty():
			for foe in b.s.foes:
				var a: Dictionary = foe.intent
				if a.is_empty() or a.done or a.id in ["hook","shock"] or a.id in Foes.SUPPORT: continue
				if a.time-b.s.elapsed<=0.14 and a.damage>b.s.armor and Foes.contains(a,b.s.pos):
					b.dodge(dir)
					break
		b.tick(1.0/60,dir)
	b.events.clear()
