extends "res://tests/pilot_test.gd"
## 只用原始十张牌，区分三张内秒杀、第一轮清场和整场获胜。敌人、牌序、自动普攻均走真实结算。


func _initialize() -> void:
	var sample := 64 if "--extended" in OS.get_cmdline_user_args() else 8
	period = 24
	for hero in Book.HEROES:
		var open := 0
		var cleared := 0
		var wins := 0
		var rounds := 0
		var played := 0
		var burst := 0
		var any_kill := 0
		var count := 0
		var fixed := 0
		for world in 2:
			for i in sample:
				var j := Journey.new()
				j.begin(hero,371+i,world)
				if not j.travel(0) or j.fight == null:
					failures += 1
					continue
				if _kill(j.fight,3): fixed += 1
				for team in Journey.FIGHTS[world]:
					var b := Battle.new()
					b.start(j.s,team,"normal",0,855+i)
					var first: int = b.s.target
					var found := false
					for foe in b.s.foes:
						if foe.id=="chick": continue
						b.select(foe.slot)
						if _kill(b,3):
							if foe.slot==first: burst += 1
							found = true
					if found: any_kill += 1
					b.select(first)
					_fight(b)
					if b.active(): failures += 1
					rounds += b.s.round
					played += b.s.played
					if b.s.phase=="win":
						wins += 1
						if b.s.round==1:
							cleared += 1
							if b.s.played<=3: open += 1
					count += 1
		print("START %s first=%d/%d target=%d/%d sweep=%d quick=%d wins=%d turns=%.2f cards=%.2f" % [
			hero,fixed,2*sample,burst,count,cleared,open,wins,float(rounds)/count,float(played)/count])
		print("FOCUS %s any=%d/%d" % [hero,any_kill,count])
		if wins==0 or fixed>sample or any_kill*2>=count or open>0: failures += 1
	if "--routes" in OS.get_cmdline_user_args(): _routes(sample)
	print("OPENING failures=%d" % failures)
	quit(int(failures>0))


# 先选定一个目标，再枚举合法出牌顺序。最后一张后结算一次普攻，早于敌人最早出手。
func _kill(b: Battle, remaining: int) -> bool:
	var slot: int = b.s.target
	var seen := []
	for i in b.s.hand.size():
		var code: String = b.s.hand[i]
		if code in seen or not b.blocked_reason(i).is_empty(): continue
		seen.append(code)
		var child := Battle.new()
		child.s = b.s.duplicate(true)
		child.rng.state = b.rng.state
		if not child.play(i):
			failures += 1
			continue
		if child.foe_at(slot).is_empty(): return true
		if remaining>1 and _kill(child,remaining-1): return true
		child.toggle()
		child.tick(0.25,Vector2.ZERO)
		if child.foe_at(slot).is_empty(): return true
	return false


# 使用相同的自动选牌和走位，比较原始十张与正常构筑。两组都能休息、结交旅人和获得临时补给。
func _routes(sample: int) -> void:
	for gap in [24,12]:
		period=gap
		for skip in [true,false]:
			starter_only=skip
			for hero in Book.HEROES:
				var result: Array = [0,0,0]
				for i in sample:
					var j := Journey.new()
					j.begin(hero,371+i,i%2)
					_play(j,i)
					result[0]+=int(j.s.act>=1)
					result[1]+=int(j.s.act>=2)
					result[2]+=int(j.s.phase=="clear")
				print("ROUTE gap=%d base=%d hero=%s after=%s/%d" % [gap,int(skip),hero,str(result),sample])
	if routes!=12*sample: failures+=1
