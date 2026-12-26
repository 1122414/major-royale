extends "res://tests/tactics_test.gd"
## 两批独立种子，同一套选路、购买和出牌规则。胜负是观测结果，不能把真人胜率写成断言。
var run: Journey
var patrols := 0
var quick := 0
var rounds := 0
var bosses := 0
var cleared := 0
var loss := 0


func _initialize() -> void:
	var sample := 64 if "--extended" in OS.get_cmdline_user_args() else 2
	if "--aid" in OS.get_cmdline_user_args():
		_compare_aid(sample)
		print("PRESSURE_AID runs=%d failures=%d" % [routes,failures])
		quit(int(failures>0))
		return
	for base in [371,791]:
		for rule in [[0,24,"first"],[0,24,"judge"],[0,24,"judge",true],[0,36,"judge"],
				[0,12,"judge"],[10,24,"judge"],[10,12,"judge"]]:
			for hero in Book.HEROES:
				_measure(base,sample,hero,rule[0],rule[1],rule[2],rule.size()==4)
	print("PRESSURE runs=%d failures=%d" % [routes,failures])
	quit(int(failures>0))


func _compare_aid(sample: int) -> void:
	tactic = "judge"
	period = 24
	for group in [["passive",[],["keep","opening","spare","danger"]],
			["promise",Book.HEROES.keys(),["opening","spare","danger"]],
			["ask_qing",["qing"],["opening"]],["learn_qing",["fei","duo"],["opening","danger"]]]:
		promise_guests = group[1]
		for timing in group[2]:
			aid_timing = timing
			for hero in Book.HEROES:
				var wins := 0
				var previous := routes
				aid_calls = 0
				for base in [371,791]:
					for i in sample:
						run = Journey.new()
						run.begin(hero,base+i,i%2)
						var before := aid_calls
						_play(run,i)
						wins += int(run.s.phase=="clear")
						var spent: int = 1 + (run.s.aid.size()-1)*Journey.PROMISE_USES
						for left in run.s.aid.values(): spent -= left
						if aid_calls-before!=spent or (timing=="keep" and spent!=0): failures+=1
				if routes-previous!=sample*2 or (timing=="opening" and aid_calls<sample*2): failures+=1
				print("CHOICE reward=%s timing=%s hero=%s wins=%d/%d calls=%d" % [
					group[0],timing,hero,wins,sample*2,aid_calls])


func _measure(base: int, sample: int, hero: String, level: int, gap: int, choice: String, alt: bool) -> void:
	period = gap
	tactic = choice
	patrols = 0
	quick = 0
	rounds = 0
	bosses = 0
	cleared = 0
	loss = 0
	var wins := 0
	var previous := routes
	for i in sample:
		run = Journey.new()
		run.begin(hero,base+i,i%2,alt,level)
		_play(run,i)
		wins += int(run.s.phase=="clear")
	if routes-previous!=sample or quick>patrols or rounds<patrols or cleared<wins or bosses>sample:
		failures+=1
	print("SAMPLE base=%d level=%d gap=%d tactic=%s alt=%d hero=%s wins=%d/%d boss=%d/%d lost=%d patrol=%d/%d rounds=%d" % [
		base,level,gap,choice,int(alt),hero,wins,sample,cleared,bosses,loss,quick,patrols,rounds])


func _fight(b: Battle) -> void:
	var hp: int = b.s.hp
	super._fight(b)
	if run.s.act==1 and run.s.choice.id=="patrol":
		patrols+=1
		quick+=int(b.s.round==1 and b.s.phase=="win")
		rounds+=b.s.round
	if run.s.act==0 and run.s.choice.id=="boss":
		bosses+=1
		cleared+=int(b.s.phase=="win")
		loss+=hp-b.s.hp
