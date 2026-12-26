extends RefCounted
## 仅用于到达指定站的测试。自前向后保存一条合法前缀，避免用不存在的跨线跳转。
const Journey := preload("res://core/journey.gd")


static func reach(j: Journey, id: String, neighbor: String = "") -> bool:
	var s := j.s
	var paths := {"":[]}
	for i in s.plan.size():
		var next := {}
		for prev in paths:
			s.step = i
			s.route = paths[prev]
			if id in s.plan[i] and Journey.Itinerary.available(s,id) and (neighbor=="" or (neighbor in s.plan[i] and Journey.Itinerary.available(s,neighbor))):
				return true
			for name in s.plan[i]:
				if Journey.Itinerary.available(s,name): next[name] = s.route+[name]
		paths = next
	return false
