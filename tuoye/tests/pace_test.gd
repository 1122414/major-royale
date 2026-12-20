extends "res://tests/pilot_test.gd"
## 盲打按输入顺序挑第一张能打的牌，移动只按方向键，不读取怪物意图。
func _initialize() -> void:
	for gap in [-1,-2,-3]:
		period = gap
		_sample()
	print("PACE runs=%d failures=%d" % [routes,failures])
	quit(int(failures > 0))


func _fight(b: Battle) -> void:
	for turn in 40:
		if not b.active(): return
		for card in 70:
			if not b.active(): return
			var index := -1
			if period == -3:
				index = best_card(b)
			else:
				for i in b.s.hand.size():
					if b.blocked_reason(i) == "":
						index = i
						break
			if index < 0: break
			if not b.play(index):
				failures += 1
				return
		if not b.active(): return
		b.toggle()
		for step in 240:
			if b.s.phase != "live": break
			var direction: Vector2 = [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][(step / 44 + turn) % 4]
			if period == -1: direction = Vector2.ZERO
			b.tick(1.0/60,direction)
		for event in b.events:
			if event.kind == "hurt": enemy_hits += 1
		b.events.clear()
