extends SceneTree
const Journey := preload("res://core/journey.gd")
const Roads := preload("res://ui/roads.gd")
const Travel := preload("res://ui/travel.gd")
var failures := 0
var paths := 0
var signs := 0


func verify(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		if failures < 9: printerr("FAIL ",message)


func _initialize() -> void:
	var j := Journey.new()
	var roads := Roads.new()
	var travel := Travel.new()
	for world in Journey.WORLDS.size():
		var locations := {}
		for seed_num in 64:
			j.begin("fei",420+seed_num)
			var s := j.s
			s.world = world
			s.act = world/2
			j._make_plan()
			for i in Journey.STOPS:
				s.step = i
				var prev: Array = s.plan[i-1] if i>0 else ["start"]
				var points := []
				for id in s.plan[i]:
					var target := roads.position(s,i,id)
					verify(Rect2(40,94,1520,687).has_point(target),"落脚越界 %s %s" % [world,target])
					if id=="shop": locations[target] = true
					points.append(target)
					if i==0: continue
					for origin in prev:
						s.route = [origin]
						var route := roads.route(s,id)
						paths += 1
						verify(route.size()>1 and route[0]==roads.position(s,i-1,origin) and route[-1]==target,
							"支路不连通 %d %s → %s" % [world,origin,id])
				for origin in prev:
					var feet := roads.position(s,maxi(i-1,0),origin)
					for lean in [Vector2.ZERO,Vector2(7,5),Vector2(-20,-12)]:
						var used := [Rect2(feet+lean-Vector2(62,146),Vector2(124,153)),Rect2(40,98,474,39)]
						for p in points: used.append(Rect2(p+lean-Vector2(33,28),Vector2(66,56)))
						for p in points:
							var box := travel._label_box(p+lean,used)
							signs += 1
							verify(Rect2(0,96,1600,650).encloses(box),"标签超出地图")
							for other in used: verify(not box.intersects(other),"标签遮挡 %d %d %s %s" % [world,i,box,other])
							used.append(box)
			s.step = 0
		verify(locations.size()>=5,"种子能改变商店所在建筑")
	travel.free()
	print("ROADS paths=%d labels=%d failures=%d" % [paths,signs,failures])
	quit(int(failures>0))
