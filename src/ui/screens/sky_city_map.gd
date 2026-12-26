extends Control
## 流云遗城实机地图；预览与提交共用规则，离开动画时存档已完整写入。
const City := preload("res://src/logic/extraction/sky_city.gd")
const Board := preload("res://src/ui/widgets/sky_city_board.gd")
var state: Variant
var board: Control
var background: TextureRect
var title: Label
var stats: Label
var hint: Label
var details: VBoxContainer
var panel: PanelContainer
var scroll: ScrollContainer
var header_band: ColorRect
var footer_band: ColorRect
var toolbar: HBoxContainer
var wind_button: Button
var confirm_button: Button
var wind := false
var path: Array = []
var receipt: Dictionary = {}
var selected := ""
var busy := false
var notice := ""
var confirm_action := ""
var _background_floor := -1

func _ready() -> void:
	state = GameState.extraction_run_state
	if not City.enabled(state):
		GameState.change_screen(GameState.Screen.EXTRACTION_PREP)
		return
	_build()
	resized.connect(_layout)
	_layout()
	_refresh()
	if not state.encounter.is_empty(): call_deferred("_resume_battle")
	AudioManager.play_bgm_for_phase("explore")

func _build() -> void:
	background = TextureRect.new()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color("e6eef1",0.22)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	header_band = ColorRect.new()
	header_band.color=Color("203b4c",0.94)
	header_band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(header_band)
	footer_band = ColorRect.new()
	footer_band.color=Color("203b4c",0.94)
	footer_band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(footer_band)
	title = _label("",28)
	add_child(title)
	stats = _label("",17)
	add_child(stats)
	title.add_theme_color_override("font_color",Color("f1e9d4"))
	stats.add_theme_color_override("font_color",Color("e0ebec"))
	board = Board.new()
	board.state = state
	board.selected.connect(_select)
	add_child(board)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel",_style(Color("f0eee4",0.96),Color("7b898a")))
	add_child(panel)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	details = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",10)
	scroll.add_child(details)
	toolbar = HBoxContainer.new()
	toolbar.add_theme_constant_override("separation",8)
	add_child(toolbar)
	wind_button = _button("风行券",_toggle_wind)
	toolbar.add_child(wind_button)
	confirm_button = _button("确认移动 · 1点",_move)
	toolbar.add_child(confirm_button)
	toolbar.add_child(_button("取消预览",_cancel))
	toolbar.add_child(_button("归航",func(): _ask("extract")))
	toolbar.add_child(_button("保存并离开",_leave))
	hint = _label("",14)
	add_child(hint)
	hint.add_theme_color_override("font_color",Color("e0ebec"))

func _layout() -> void:
	if board == null: return
	header_band.size=Vector2(size.x,96)
	footer_band.position=Vector2(0,size.y-92)
	footer_band.size=Vector2(size.x,92)
	title.position = Vector2(28,18)
	stats.position = Vector2(30,62)
	board.position = Vector2(12,110)
	board.size = Vector2(maxf(600,size.x-330),maxf(380,size.y-200))
	panel.position = Vector2(size.x-306,112)
	panel.size = Vector2(280,maxf(360,size.y-218))
	toolbar.position = Vector2(28,size.y-80)
	hint.position = Vector2(30,size.y-30)
	hint.size = Vector2(size.x-60,24)

func _refresh() -> void:
	state = GameState.extraction_run_state
	board.state = state
	var f := City.floor_data(state)
	var p := City.progress(state)
	if _background_floor != int(state.dungeon.floor_index):
		background.texture = load("res://assets/sky_city/"+str(f.background))
		_background_floor = state.dungeon.floor_index
	title.text = "流云遗城   /   %02d  %s" % [int(f.id),str(f.name)]
	stats.text = "生命 %d / %d     行动点 %d / %d     金币 %d     货舱 %d / %d     已到访 %d / %d" % [state.player.hp,state.player.max_hp,state.player.action_points,state.player.max_action_points,state.inventory.local_gold,City.Cargo.used_slots(state),state.inventory.cargo_capacity,p.visited.size(),f.nodes.size()]
	wind_button.text = "风行券 ×%d%s" % [state.dungeon.tickets," · 选路中" if wind else ""]
	wind_button.disabled = busy or state.dungeon.tickets<1 or not p.pending.is_empty() or state.dungeon.status!="active"
	confirm_button.disabled = busy or not receipt.get("ok",false)
	confirm_button.text = "确认风行 · 1点" if wind else "确认移动 · 1点"
	board.route = path
	board.rebuild()
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	hint.text = notice if not notice.is_empty() else "点选地点预览 · 沿桥行进 · Tab切换地点，Enter选择 · 随时可归航"
	if state.dungeon.status=="defeated":
		_detail("本层探索失利",22)
		_detail("重试会恢复进入本层时的生命、卡组、物资与行动点。本层新获得的奖励也会撤回，种子不变。")
		_add("重试本层 · 免费",_retry)
		return
	if not confirm_action.is_empty():
		_detail("继续上行？" if confirm_action=="ascend" else "现在归航？",22)
		_detail("本层不能返回。剩余行动点不会累计，下一层按配额重置；生命和物资保留。" if confirm_action=="ascend" else "带走已取得的物资。尚未完成的地点与通关奖励不会发放。")
		_add("确认上行" if confirm_action=="ascend" else "确认归航",_confirm_exit)
		_add("继续探索",func(): confirm_action=""; _refresh())
		return
	if not p.pending.is_empty():
		_rewards()
		return
	if not state.encounter.is_empty():
		_detail("遭遇守卫",22)
		_add("进入战斗",_resume_battle)
		return
	var id: String = selected if not selected.is_empty() else p.current
	var n := City.node(state,id)
	var known: bool = id in p.revealed or n.kind in ["boss","elite","exit"]
	_detail(str(n.label) if known else "未探索地点",22)
	_detail(str(f.lesson))
	if known:
		_detail(_description(n))
	if receipt.get("ok",false):
		_detail("路线："+" → ".join(receipt.path.map(func(v): return str(City.node(state,v).label))))
		_detail("消耗 1 行动点%s\n抵达后剩余 %d 点" % [" + 1张风行券" if wind else "",receipt.remaining])
		if receipt.get("truncated",false): _detail("途中地点尚未处理，风行将在此停下。")
	elif wind:
		_detail("依次点选相连的已知地点，选择2—3条边。遇未处理地点必须停下；可拐弯，可取消。")
	if id in p.cleared: _detail("已探索 · 可以回访，不会重复发奖。")
	if n.has("requires_cleared") and n.requires_cleared not in p.cleared:
		_detail("守护物资仍被封存：需先击败可选精英。")
	if p.current=="X":
		if state.dungeon.floor_index<3: _add("乘升降台 · 继续上行",func(): _ask("ascend"))
		_add("归航 · 带走物资",func(): _ask("extract"))
	if City.node(state,p.current).kind=="merchant":
		_add("生命补给 · 20金币",func(): _purchase("heal"))
		_add("风行券 · 25金币",func(): _purchase("sky_wind_ticket"))
	var distance := City.distance_to_exit(state)
	_detail("当前距出口最少 %d 步\n开放连接每条1步，原路返回也耗点。" % distance)
	if state.player.action_points==0:
		_detail("行动点已用尽。当前位置处理完毕后，可免费归航；在出口仍可上行。")
	elif state.player.action_points<distance+2:
		_detail("点数偏紧：再绕路前，先确认到出口的预算。")
	_detail("本层图例",16)
	_detail("书页：记录 / 双剑：战斗\n行囊：补给 / 门拱：出口\n路牌与石台：可通行路口")

func _description(n: Dictionary) -> String:
	if n.kind in ["battle","elite","boss"]:
		return {"battle":"守卫：公开攻击与防御意图。胜利后16金币与基础卡三选一。", "elite":"可选精英：44生命，攻击7 / 防御4。胜利获得一次卡牌强化，并解锁守护物资。", "boss":"穹顶守门者：64生命。攻击7 → 护盾6 → 重击11。通关归航额外100金币。"}[n.kind]
	if n.kind=="winch": return "免费修通断桥，K—D回程从6步缩为1步。修复只在本局本层有效。"
	if n.kind=="exit": return "升降与归航不消耗行动点。上行后本层不可返回。" if state.dungeon.floor_index<3 else "击败守门者后，从这里带着物资归航。"
	if n.kind=="merchant": return "仅出售生命补给和风行券，各限购一次。"
	return str(n.get("effect",{}).get("text","桥路交汇处。选择开放连接，可原路返回。"))

func _select(id: String) -> void:
	if busy or not confirm_action.is_empty(): return
	selected = id
	AudioManager.play_sfx("map_select")
	notice = ""
	if wind:
		if path.is_empty(): path=[City.progress(state).current]
		if id==path.back(): return
		if path.size()>=4 or id not in City.neighbors(state,str(path.back())):
			notice="请点选路线末端的相邻地点，或取消后重新选路。"
		else:
			path.append(id)
			receipt=City.preview(state,path,true)
			if receipt.get("ok",false): path=receipt.path.duplicate()
			elif path.size()>2:
				notice=str(receipt.reason)
				path.pop_back()
			else: notice="再选择一条已知连接，可用1点行进2步。"
	else:
		path=[City.progress(state).current,id]
		receipt=City.preview(state,path)
		if not receipt.get("ok",false):
			notice=str(receipt.reason)
			path=[]
	_refresh()

func _toggle_wind() -> void:
	if busy: return
	wind=not wind
	path=[City.progress(state).current] if wind else []
	receipt={}
	notice="选择2—3条相连的已知路线。" if wind else ""
	_refresh()

func _cancel() -> void:
	if busy: return
	wind=false; path=[]; receipt={}; selected=""; notice=""; confirm_action=""
	_refresh()

func _move() -> void:
	if busy: return
	var result := City.move(state,receipt)
	if not result.get("ok",false): notice=str(result.reason); _cancel_preview(); _refresh(); return
	busy=true
	_checkpoint()
	AudioManager.play_sfx("map_move")
	_refresh()
	await board.animate_path(result.path,result.wind)
	busy=false
	_cancel_preview()
	_refresh()
	if not state.encounter.is_empty(): _resume_battle()

func _cancel_preview() -> void:
	path=[]; receipt={}; selected=""; wind=false

func _rewards() -> void:
	var p: Dictionary = City.progress(state).pending
	var n := City.node(state,p.node)
	_detail(str(n.label),22)
	if p.type=="card":
		_detail("战斗胜利 · 16金币已获得\n选择一张基础卡加入卡组。")
		for id in City.CARDS:
			var card = Config.cards[id]
			_detail(str(card.description))
			_add("选择「%s」" % card.name,func(): _resolve(id))
		_add("跳过选牌",func(): _resolve("skip"))
	elif p.type=="upgrade":
		_detail("精英已击败 · 选择一张牌强化，或恢复10%生命。")
		for i in state.inventory.deck.size():
			var card = Config.cards.get(state.inventory.deck[i])
			if card != null and not card.upgrade_data.is_empty() and i not in state.inventory.upgraded_indices:
				_add("强化「%s」" % card.name,func(): _resolve(str(i)))
		_add("放弃强化 · 恢复10%生命",func(): _resolve("heal"))
	else:
		_detail(_description(n))
		_add("修复断桥 · 免费" if p.type=="winch" else "领取 / 继续",func(): _resolve("claim"))
		if n.get("effect",{}).has("cargo") and not City.Cargo.preview_add(state,n.effect.cargo).fits:
			_detail("货舱已满。替换前可核对原物品，取消不会损失它。")
			for cargo in state.inventory.cargo_items:
				_add("替换 %s（%d信用）" % [cargo.name,cargo.value],func(): _resolve("replace",str(cargo.cargo_id)))
			_add("放弃这件新货物",func(): _resolve("discard"))

func _resolve(choice: String, cargo: String = "") -> void:
	if busy: return
	var was_bridge: bool = City.progress(state).pending.get("type")=="winch"
	var result := City.resolve_node(state,choice,cargo)
	notice="已处理，继续探索。" if result.get("ok",false) else str(result.reason)
	if result.get("ok",false):
		_checkpoint()
		AudioManager.play_sfx("brace" if was_bridge else "reward")
		if was_bridge:
			notice="断桥已修复：从断桥平台回东侧桥头少走5步。"
			board.animate_bridge()
	_refresh()
	var tween := create_tween()
	tween.tween_property(stats,"modulate",Color("bf8d35"),0.05)
	tween.tween_property(stats,"modulate",Color.WHITE,0.04 if Settings.reduced_motion else 0.3)

func _purchase(item: String) -> void:
	var result := City.purchase(state,item)
	notice="购买成功。" if result.get("ok",false) else str(result.reason)
	if result.get("ok",false): _checkpoint()
	_refresh()

func _ask(action: String) -> void:
	if busy: return
	if not City._ready_for_action(state): notice="请先处理当前地点，再选择归航。"; _refresh(); return
	_cancel_preview()
	confirm_action=action
	_refresh()

func _confirm_exit() -> void:
	if busy: return
	var ascend := confirm_action=="ascend"
	var result := City.ascend(state) if ascend else City.extract(state,City.progress(state).current!="X")
	confirm_action=""
	if not result.get("ok",false): notice=str(result.reason); _refresh(); return
	_checkpoint()
	if not ascend: GameState.change_screen(GameState.Screen.EXTRACTION_SUMMARY); return
	busy=true
	_cancel_preview()
	_refresh()
	background.modulate.a=0.25
	var tween := create_tween()
	tween.tween_property(background,"modulate:a",1.0,0.08 if Settings.reduced_motion else 0.55)
	await tween.finished
	busy=false
	notice="进入下一层，行动点重置为%d。" % state.player.action_points
	_refresh()

func _retry() -> void:
	var restored = City.retry_floor(state)
	if restored == null: notice="入层快照无效，无法重试。"; _refresh(); return
	GameState.extraction_run_state=restored
	state=restored
	_checkpoint()
	_cancel_preview()
	notice="已恢复入层状态。本层奖励与战斗重新开始。"
	_refresh()

func _resume_battle() -> void:
	if not busy and not state.encounter.is_empty(): GameState.begin_extraction_encounter()

func _checkpoint() -> void:
	if GameState.extraction_save_enabled and not GameState.save_extraction_checkpoint(): notice="存档写入失败，请不要关闭游戏。"

func _leave() -> void:
	if busy: return
	_checkpoint()
	if notice.begins_with("存档写入失败"): _refresh(); return
	GameState.change_screen(GameState.Screen.EXTRACTION_PREP)

func _detail(text: String, font_size: int = 15) -> void:
	var label := _label(text,font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x=242
	details.add_child(label)

func _add(text: String, action: Callable) -> void:
	var button := _button(text,action)
	button.disabled=busy
	details.add_child(button)

func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text=text
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("233f50"))
	return label

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text=text
	button.custom_minimum_size.y=44
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_color_override("font_color",Color("f4efd9"))
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_disabled_color",Color("adc1c5"))
	button.add_theme_stylebox_override("disabled",_style(Color("324753"),Color("51616a")))
	button.add_theme_stylebox_override("normal",_style(Color("294958"),Color("809698")))
	button.add_theme_stylebox_override("hover",_style(Color("3d5b65"),Color("d2b572")))
	button.add_theme_stylebox_override("focus",_style(Color("3d5b65"),Color("d2b572")))
	button.pressed.connect(action)
	return button

func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=border
	style.set_border_width_all(1)
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=10
	style.content_margin_bottom=10
	return style
