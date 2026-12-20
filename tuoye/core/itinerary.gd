extends RefCounted
## 每幕 15 站加首领。分段洗牌限制连续硬仗，图与旅程共用同一条连边规则。
const Book := preload("res://core/catalog.gd")
const Tales := preload("res://core/tales.gd")
const STOPS := 16
const CLASSIC := [["start"],["nest","shop"],["theatre","forge"],["cross"],["shrine","camp"],["gate","risk"],["boss"]]
const OLD_IDS := ["start","nest","shop","theatre","forge","cross","shrine","camp","gate","risk","boss","local","flank","cache"]
const NEW_IDS := ["patrol","convoy","coins","spring"]


static func generate(state: Dictionary, rng: RandomNumberGenerator) -> Array:
	# 同一个种子只洗一次奇遇牌堆，换巨兽不重复前幕的事件。
	var bag := RandomNumberGenerator.new()
	bag.seed = state.seed * 673 + 37
	var stories := Book.shuffled(Tales.DATA.keys(),bag).slice(state.act*6,state.act*6+6)
	var extra_count := rng.randi_range(3,6)
	var extras := Book.shuffled(range(1,6),rng).slice(0,extra_count)
	var forks := []
	for i in 6:
		var row := [stories[i],["cross","patrol","convoy","gate","cache","patrol"][i],
			["coins","convoy","spring","cache","coins","spring"][i]]
		if i in extras: row.append(["patrol","spring","gate","coins","risk","convoy"][i])
		forks.append(Book.shuffled(row,rng))
	var market := Book.shuffled(["nest","shop" if state.merchant=="open" else "flank"],rng)
	var trade := ["theatre","forge","convoy"]
	if rng.randi_range(0,1): trade.reverse()
	# 先安排前半段的小路。守卫和戏台相邻，选择市集的人仍能走铁匠铺。
	var early := [forks[0],forks[1],["patrol","cross","convoy","cache"]]
	var aid := ["shrine","camp","cache"]
	if extra_count==6: aid.append("spring")
	var later := [forks[2],forks[3],aid,["gate","patrol","cross","convoy"]]
	var tail := [forks[4],forks[5],["gate","risk","cache"]]
	# 每只巨兽的特色地点在可进入的中间一列。
	var local := ["coins","local","patrol"] if rng.randf()<0.5 else ["convoy","local","spring"]
	if state.world in [0,3,5]: early.append(local)
	else: later.append(local)
	var plan := [["start"]]
	# 第二站仅从三个方向中选择，避免刚落地出现四块叠放的指路牌。
	var before := rng.randi_range(0,early.size())
	early = Book.shuffled(early,rng)
	if before>0 and early.front().size()==4:
		early.erase(forks[0])
		early.push_front(forks[0])
	for i in range(early.size()+1):
		if i == before: plan.append_array([market,trade])
		if i < early.size(): plan.append(early[i])
	plan.append_array(Book.shuffled(later,rng))
	plan.append_array(Book.shuffled(tail,rng))
	plan.append(["camp","forge","cache"])
	plan.append(["boss"])
	for i in range(2,plan.size()-1):
		if "theatre" not in plan[i] and "local" not in plan[i] and "nest" not in plan[i]:
			plan[i] = Book.shuffled(plan[i],rng)
	return plan


static func linked(plan: Array, step: int, origin: String, id: String) -> bool:
	if step == 0: return id=="start"
	var row: Array = plan[step]
	var prev: Array = plan[step-1]
	var a := prev.find(origin)
	var b := row.find(id)
	if a<0 or b<0: return false
	if plan.size()==CLASSIC.size(): return true
	if "theatre" in row: return id!="theatre" or origin=="nest"
	if row.size()<=2 or prev.size()==1: return true
	# 各分支只能连接邻近的车道。两侧能选两站，中间可以交汇。
	var center := roundi(float(a)*(row.size()-1)/(prev.size()-1))
	return absi(b-center)<=1


static func available(state: Dictionary, id: String) -> bool:
	if id=="theatre" and "nest" not in state.route: return false
	if state.step==0: return id=="start"
	return linked(state.plan,state.step,state.route.back(),id)


static func valid(state: Dictionary) -> bool:
	if not state.get("plan") is Array or state.plan.size() not in [CLASSIC.size(),STOPS]: return false
	var count: int = state.plan.size()
	var old := count==CLASSIC.size()
	if state.step>count or (state.step==count)!=(state.phase in ["passage","wanderer"]): return false
	if state.step==count and state.act==2: return false
	if state.plan.front()!=["start"] or state.plan.back()!=["boss"] or state.route.size()!=state.step: return false
	var seen := []
	for i in count:
		var row = state.plan[i]
		if not row is Array or row.is_empty() or row.size()>(3 if old else 4) or row==["theatre"]: return false
		if not old and i==1 and row.size()>3: return false
		for id in row:
			if not id is String or row.count(id)!=1: return false
			if id not in OLD_IDS and (old or (id not in NEW_IDS and not Tales.DATA.has(id))): return false
			if (old or id in ["start","boss","nest","shop","flank","theatre","local"] or Tales.DATA.has(id)) and id in seen: return false
			if id=="theatre" and ("nest" not in seen or (not old and "nest" not in state.plan[i-1])): return false
			seen.append(id)
		if i>=state.step and "shop" in row and state.merchant in ["won","lost"] and state.phase!="spoils": return false
		if i<state.step:
			if state.route[i] not in row or (i>0 and not linked(state.plan,i,state.route[i-1],state.route[i])): return false
		if not old and i>0:
			for prev in state.plan[i-1]:
				if not row.any(func(id): return linked(state.plan,i,prev,id)): return false
	return true
