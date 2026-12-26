extends "res://ui/ink.gd"
## 图标在战场投影后绘制。数值、持续时间和提示都从同一份即时状态读取。
const AID_BUTTON := Rect2(25,607,184,53)
var tooltip_id := ""


func marks(fight: Battle) -> Array:
	var p := fight.s
	var items := [["armor","护甲",p.armor,MINT,"抵消等量伤害。换轮时清空，留火除外。"]]
	match p.hero:
		"fei":
			items.append(["lines","缠线",fight.target().get("lines",0),Color("ff887c"),
				"收线引爆全部线，每根打 6，强化打 9。\n满 6 根时，每根额外打 3。"])
		"qing": items.append(["lamps","灯火",p.lamps,GOLD,"每盏灯让流萤多打 1 击，最多追加 %d 击。\n灯火跨轮保留，万灯落耗尽全部灯火。" % Book.SPARK_EXTRA_LIMIT])
		"duo": items.append(["chime","钟鸣",p.chime,GOLD,"每挡 1 点伤害积 1 点钟鸣，跨轮保留。\n地动最多加 %d 伤害，震钟耗尽全部钟鸣。" % Book.QUAKE_BONUS_LIMIT])
	if p.bonus: items.append(["bonus","聚锋",p.bonus,BRICK,"本轮攻击牌每击增加 %d 伤害。" % p.bonus])
	if p.echo: items.append(["echo","回光",p.echo,LILAC,"本轮下张攻击牌免费再打 %d 次。" % p.echo])
	if p.bobbin: items.append(["bobbin","飞梭",p.bobbin,BRICK,"本轮出牌前，给当前目标缠 %d 根线。" % p.bobbin])
	if p.parry: items.append(["parry","还手",p.parry,MINT,"本轮每次格挡，反弹所挡伤害的 %d 倍。" % p.parry])
	if p.carry: items.append(["carry","留火",1,MINT,"剩余护甲保留到下轮。"])
	if p.oil: items.append(["oil","长明",p.oil,GOLD,"本场战斗每轮开始时点 %d 盏灯。" % p.oil])
	if p.bank: items.append(["bank","定神",p.bank,HONEY,"下轮开始时多 %d 能量。" % p.bank])
	if p.stun > 0: items.append(["stun","锁链","%.1f" % p.stun,LILAC,"禁锢期间无法移动或闪避。"])
	elif p.dash_left > 0:
		items.append(["dash","闪避","%.1f" % p.dash_left,MINT,"暂时躲过普通攻击。锁链能打断闪避，震场无法闪避。"])
	if p.dashes>0 or p.fatigued:
		var note := "已花 %d 能量，本轮不能再闪。\n下轮禁闪，少抽 1 张牌。" % Battle.DODGE_COST
		if p.leaf_saved: note = "回风叶补回 1 张牌。\n下轮仍不能闪避。"
		if p.fatigued:
			note = ("回风叶已补回 1 张。" if p.leaf_saved else "本轮少抽 1 张。") + "\n不能闪避，下轮恢复。"
		items.append(["fatigue","闪避休整" if p.fatigued else "下轮休整","1轮",BRICK,note])
	return items


func _mark_glyph(id: String, p: Vector2, color: Color) -> void:
	# 在 24 像素的印面里保留粗轮廓，缩小窗口仍能按形状区分。
	draw_set_transform(p)
	match id:
		"armor","carry":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-12),Vector2(10,-8),Vector2(8,5),Vector2(0,12),Vector2(-8,5),Vector2(-10,-8)]),color)
			if id == "armor":
				draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(6,-6),Vector2(5,3),Vector2(0,8)]),INK)
			else: diamond(Vector2.ZERO,4,INK,1.6)
		"lines","bobbin":
			for i in 3:
				var a := Vector2(-9+i,4*i-7)
				draw_line(a,a+Vector2(16,5),color,2.5,true)
			draw_line(Vector2(-6,11),Vector2(8,-12),color,2.0,true)
			if id=="bobbin": draw_circle(Vector2(7,-8),3.2,color,false,2,true)
		"lamps","oil":
			draw_circle(Vector2.ZERO,8,color,true,-1,true)
			diamond(Vector2.ZERO,3.5,INK,1.8)
			for y in [-10,10]: draw_line(Vector2(-6,y),Vector2(6,y),color,2,true)
			if id=="oil": draw_circle(Vector2.ZERO,12,color,false,1.6,true)
		"chime":
			draw_circle(Vector2(0,-3),7.7,color,true,-1,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-5),Vector2(7,-5),Vector2(11,6),Vector2(-11,6)]),color)
			draw_circle(Vector2(0,9),2.6,color,true,-1,true)
			draw_line(Vector2(-6,3),Vector2(6,3),INK,2,true)
		"echo","dash":
			for x in [-7,2]:
				draw_polyline(PackedVector2Array([Vector2(x,-9),Vector2(x+7,0),Vector2(x,9)]),color,3.2,true)
		"stun":
			for i in [-1,1]: draw_circle(Vector2(4*i,-4*i),6,color,false,3,true)
		"fatigue":
			draw_arc(Vector2.ZERO,10,0,TAU,24,color,2.6,true)
			draw_line(Vector2(-7,7),Vector2(7,-7),color,2.6,true)
		"parry":
			draw_arc(Vector2.ZERO,9,-2.3,2.8,22,color,3,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-3,-11),Vector2(-12,-3),Vector2(0,-2)]),color)
		"bank":
			draw_colored_polygon(PackedVector2Array([Vector2(1,-12),Vector2(-9,2),Vector2(-1,2),Vector2(-3,12),Vector2(9,-3),Vector2(2,-3)]),color)
		"bonus":
			draw_line(Vector2(-8,8),Vector2(9,-9),color,4,true)
			draw_line(Vector2(-9,1),Vector2(0,10),color,2.7,true)
			diamond(Vector2(-6,-7),3.5,color,1.4)
	draw_set_transform(Vector2.ZERO)


func foot_marks(fight: Battle, feet: Vector2) -> void:
	tooltip_id = ""
	var values := marks(fight)
	var width := float(values.size())*67.0
	var start := Vector2(clampf(feet.x-width/2,15,1585-width),minf(620.0,feet.y+21))
	if AID_BUTTON.grow(9).intersects(Rect2(start,Vector2(width,36))):
		start.x = AID_BUTTON.end.x+11
	var tip := []
	var box := Rect2()
	for i in values.size():
		var item: Array = values[i]
		var key: String = "mark/"+item[0]
		var r := Rect2(start+Vector2(67*i,0),Vector2(63,36))
		var over: bool = g.interactive()==self and (g.focus==key or r.has_point(g.pointer))
		var col: Color = item[3]
		plaque(r,Color("091320f2"),col if over else Color(col,0.62),6,2.3 if over else 1.3)
		_mark_glyph(item[0],r.position+Vector2(16,18),col)
		center(str(item[2]),Rect2(r.position+Vector2(29,0),Vector2(30,36)),20,MILK,true)
		area(key,r)
		if over:
			tip = item
			box = r
	if tip.is_empty(): return
	tooltip_id = tip[0]
	var left: float = minf(feet.x-572,box.position.x-462) if feet.x>800 else maxf(feet.x+130,box.end.x+19)
	var r := Rect2(clampf(left,15,1142),clampf(box.position.y-108,107,473),442,148)
	plaque(r,Color("081424fa"),tip[3],10,1.7)
	_mark_glyph(tip[0],r.position+Vector2(34,33),tip[3])
	txt("%s    %s" % [tip[1],tip[2]],r.position.x+60,r.position.y+15,25,tip[3],326,LEFT,true)
	draw_line(r.position+Vector2(20,57),r.position+Vector2(421,57),Color(tip[3],0.35))
	lines(tip[4],Rect2(r.position+Vector2(21,68),Vector2(401,70)),20,MILK,4)
