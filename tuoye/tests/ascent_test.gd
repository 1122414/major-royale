extends "res://tests/pilot_test.gd"
## 在相同地图、商品和敌人下逐级隔离增量。通关采样不要求每个小样本恰好单调。
const Ascent := Journey.Ascent
const Paths := preload("res://tests/paths.gd")
var checks := 0


func check(ok: bool, name: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures<10: printerr("FAIL ",name)


func _initialize() -> void:
	var j := Journey.new()
	j.begin("fei",73)
	var plan: Array = j.s.plan
	check(Ascent.RULES.size()==11,"0 至 10")
	check(not Ascent.valid(11) and not Ascent.valid(-1) and not Ascent.valid("2"),"拒绝越界和文本")
	for level in Ascent.RULES.size():
		for hero in Book.HEROES:
			j.begin(hero,73,0,false,level)
			var s := j.s
			check(s.plan==plan and s.level==level,"同种子同路网")
			check(s.gold==(26 if level>=2 else 42),"路税")
			check(j.rest_value()==(12 if level>=4 else 18),"余烬")
			s.relics = ["gourd"]
			check(j.rest_value()==(22 if level>=4 else 28),"葫芦")
			s.relics = []
			var bad := s.duplicate(true)
			bad.level = 11
			check(not j.restore(bad),"越界进阶存档")
			check(j.restore(s) and j.s==s and j.travel(0),"各阶存盘重放")
			var b := j.fight
			var deck: Array = b.s.hand+b.s.deck
			deck.sort()
			var given: Array = s.deck.duplicate()
			given.sort()
			check(deck==given and b.s.hand.size()==(4 if level>=9 else 5),"浓雾不破坏固定起手或牌堆")
			check(b.s.foes[1].intent.damage==10+int(level>=1) and b.s.foes[0].intent.damage==0,"利齿只提高攻击")
			check(b.s.foes[1].armor==(4 if level>=5 else 0),"披甲")
			b._execute(b.s.foes[0])
			check(b.s.foes.size()==3 and b.s.foes[2].armor==0,"召唤不送开场护甲")
			b._next_round()
			check(b.s.hand.size()==5 and b.s.foes[2].intent.damage==6+int(level>=1),"召唤物攻击、次轮正常抽牌")
			for relics in [[],["glass"]]:
				b.start(s,["ranger"],"normal",0,2)
				b.s.relics = relics
				b.toggle()
				var duration: float = (0.30 if not relics.is_empty() else 0.22)-(0.04 if level>=8 else 0.0)
				check(b.dodge(Vector2.UP) and is_equal_approx(b.s.dash_left,duration) and b.s.energy==2 and not b.dodge(Vector2.UP),"流沙与闪避时长、成本")
			b.start(s,["guard","caller"],"elite",0,2)
			check(b.s.foes[0].max_hp==(36 if level>=3 else 30),"悍将")
			b._execute(b.s.foes[1])
			check(b.s.foes[2].max_hp==(14 if level>=3 else 12),"精英战召唤对象生命")
			b.start(s,["crow"],"boss",0,2)
			var boss: Dictionary = b.s.foes[0]
			check(boss.hp==(180 if level>=7 else 150) and boss.max_hp==boss.hp,"巨影")
			check(boss.intent.follow.damage==Foes.FOLLOW.crow[2]+int(level>=1),"追击伤害")
			for n in range(2,10):
				b._next_round()
				var expected := n/2 if level==10 else 0
				check(boss.rage==mini(6,expected*2) and boss.armor==mini(32,(4 if level>=5 else 0)+12*expected),"狂澜净增、上限与周期")
			b.start(s,["ajiu"],"duel",0,2)
			b._next_round()
			check(b.target().hp==145 and b.target().rage==0,"阿玖不受首领专属规则影响")
			j.begin(hero,73,0,true,level)
			check(Paths.reach(j,"shop") and j.travel(j.choice_index("shop")),"进入同座市集")
			var shop: Dictionary = j.s.shop
			check(shop.price==(57 if level>=6 else 45) and j.cut_cost()==20 and j.refresh_cost()==5,"涨价只计卡牌和遗物")
			for i in shop.cards.size():
				var normal: int = [14,18,25,34][Book.grade(shop.cards[i])]+(9 if i==2 else 0)
				check(shop.costs[i]==(ceili(normal*1.25) if level>=6 else normal),"涨价含强化费用")
			check(j.restore(j.s) and j.s.shop==shop,"存读不重复涨价")
			j.begin(hero,73,0,true,level)
			j.s.relics = ["ring"]
			j.s.boon = {"draw":1}
			check(Paths.reach(j,"boss") and j.reserve(1) and j.travel(0),"浓雾可指定起手")
			check(j.s.deck[1] in j.fight.s.hand and j.fight.s.hand.size()==(6 if level>=9 else 7),"预留、遗物与传闻抽牌")
	if "--extended" in OS.get_cmdline_user_args():
		for gap in [36,24,12]:
			period = gap
			for level in [0,1,2,3,4,5,6,7,8,9,10]: _compare(level)
	print("ASCENT checks=%d levels=11 runs=%d failures=%d" % [checks,routes,failures])
	quit(int(failures>0))


func _compare(level: int) -> void:
	var counts := []
	var health := 0
	var maps := 0
	for hero in Book.HEROES:
		var wins := 0
		for i in 16:
			var j := Journey.new()
			j.begin(hero,301+i,i%2,false,level)
			_play(j,i)
			if j.s.phase=="clear": wins += 1
			health += j.s.hp
			maps += j.s.act+1
		counts.append(wins)
	print("RANK gap=%d level=%d wins=%s mean_hp=%.1f act=%.2f" % [period,level,counts,health/48.0,maps/48.0])
