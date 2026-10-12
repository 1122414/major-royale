@static_unload
class_name SkyCity
extends RefCounted
## 路网、奖励与四层事务。界面只提交命令，动画不参与扣费或结算。

const DATA_PATH := "res://data/dungeons/sky_city_01.json"
const Cargo := preload("res://src/logic/extraction/cargo_system.gd")
const Context := preload("res://src/logic/extraction/encounter_context.gd")
const AP := [6, 8, 10, 12]
const COUNTS := [10, 15, 18, 20]
const CARDS := ["mx_barrage", "mx_defense", "mx_memo"]
static var _data: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _data

static func enabled(state: Variant) -> bool:
	return state != null and state.dungeon.get("id", "") == "sky_city_01"

static func floor_data(state: Variant) -> Dictionary:
	return data().floors[int(state.dungeon.floor_index)]

static func progress(state: Variant) -> Dictionary:
	return state.dungeon.floors_state[str(int(state.dungeon.floor_index))]

static func node(state: Variant, id: String) -> Dictionary:
	for entry in floor_data(state).nodes:
		if entry.id == id: return entry
	return {}

static func initialize(state: Variant) -> void:
	state.gameplay_version = 2
	state.difficulty = 0
	state.board = load("res://src/logic/extraction/board_state.gd").create_empty()
	state.inventory.movement_items = []
	state.contract = {}
	state.dungeon = {"id":"sky_city_01", "floor_index":0, "floors_state":{}, "tickets":0,
		"status":"active", "revision":0, "entry_snapshot":{}, "completed":false}
	_enter_floor(state, 0)

static func _enter_floor(state: Variant, index: int) -> void:
	state.dungeon.floor_index = index
	state.dungeon.status = "active"
	state.player.action_points = AP[index]
	state.player.max_action_points = AP[index]
	state.encounter.clear()
	state.inventory.battle_checkpoint = {}
	state.dungeon.floors_state[str(index)] = {"current":"S", "visited":["S"], "cleared":["S"],
		"revealed":["S", "X"], "opened":[], "pending":{}, "purchases":[], "ap_remaining":AP[index]}
	if index == 1: state.dungeon.tickets += 1
	_reveal(state, "S")
	state.dungeon.revision += 1
	# 快照不包含上一份快照，避免跨层指数膨胀。
	state.dungeon.entry_snapshot = {}
	state.dungeon.entry_snapshot = state.to_dict()

static func validate(state: Variant) -> bool:
	var d: Dictionary = state.dungeon
	if not enabled(state) or int(d.get("floor_index", -1)) not in range(4): return false
	if d.get("status", "") not in ["active", "defeated", "complete"]: return false
	if d.get("floors_state") is not Dictionary or d.get("entry_snapshot") is not Dictionary: return false
	if int(d.get("tickets", -1)) < 0 or int(d.get("tickets", 100)) > 99: return false
	if int(d.get("revision", -1)) < 0: return false
	for index in range(int(d.floor_index) + 1):
		var f = d.floors_state.get(str(index))
		if f is not Dictionary: return false
		var ids: Array = data().floors[index].nodes.map(func(n): return str(n.id))
		if str(f.get("current", "")) not in ids: return false
		for key in ["visited", "cleared", "revealed"]:
			if f.get(key) is not Array: return false
			for id in f[key]:
				if id not in ids: return false
		if f.get("pending") is not Dictionary or f.get("opened") is not Array or f.get("purchases") is not Array: return false
		if not f.pending.is_empty():
			if f.pending.get("node", "") != f.current or f.pending.get("type", "") not in ["reward","winch","card","upgrade"]: return false
		for gate in f.opened:
			if index != 2 or gate != "bridge_kd" or "Q" not in f.cleared: return false
		if int(f.get("ap_remaining", -1)) < 0 or int(f.get("ap_remaining", 100)) > AP[index]: return false
	return int(state.player.action_points) == int(progress(state).ap_remaining) and int(state.player.max_action_points) == AP[int(d.floor_index)]

static func neighbors(state: Variant, id: String, include_locked: bool = false) -> Array:
	var result: Array = []
	for edge in floor_data(state).edges:
		if not include_locked and edge.has("gate") and edge.gate not in progress(state).opened: continue
		if edge.a == id: result.append(edge.b)
		elif edge.b == id: result.append(edge.a)
	return result

static func distance_to_exit(state: Variant, start: String = "") -> int:
	if start.is_empty(): start = progress(state).current
	var queue := [start]
	var distances := {start:0}
	while not queue.is_empty():
		var at: String = queue.pop_front()
		if at == "X": return int(distances[at])
		for next in neighbors(state, at):
			if not distances.has(next):
				distances[next] = int(distances[at]) + 1
				queue.append(next)
	return 99

static func _reveal(state: Variant, at: String) -> void:
	var visible := [at] + neighbors(state, at, true)
	# 空路口不隐藏下一段桥的落点，保证玩家能预览拐弯风行。
	for next in neighbors(state, at):
		if node(state, next).kind == "empty": visible.append_array(neighbors(state, next))
	for id in visible:
		if id not in progress(state).revealed: progress(state).revealed.append(id)

static func _ready_for_action(state: Variant) -> bool:
	return enabled(state) and state.dungeon.status == "active" and state.extraction.status != "complete" and state.encounter.is_empty() and progress(state).pending.is_empty()

static func preview(state: Variant, requested: Array, wind: bool = false) -> Dictionary:
	if not _ready_for_action(state): return _error("请先处理当前地点")
	if int(state.player.action_points) < 1: return _error("行动点已用尽，可免费归航")
	if requested.size() < 2 or requested[0] != progress(state).current: return _error("路线起点已变化，请重新选择")
	if requested.size() > (4 if wind else 2): return _error("步行1条边；风行券最多3条边")
	if wind and int(state.dungeon.tickets) < 1: return _error("没有风行券")
	var path: Array = [requested[0]]
	for id in requested.slice(1):
		if id is not String or id not in neighbors(state, str(path.back())): return _error("路径不存在或桥梁尚未开启")
		if wind and id not in progress(state).revealed: return _error("风行只能经过已知地点")
		path.append(id)
		var n := node(state, id)
		if n.kind == "exit" or (id not in progress(state).cleared and n.kind not in ["empty", "start"]): break
	if wind and path.size() < 3: return _error("前方地点需要停下；不足2步，请步行抵达")
	return {"ok":true, "path":path, "destination":path.back(), "cost":1, "wind":wind,
		"revision":state.dungeon.revision, "floor":state.dungeon.floor_index,
		"remaining":int(state.player.action_points)-1, "truncated":path.size()!=requested.size()}

static func move(state: Variant, receipt: Dictionary) -> Dictionary:
	if not bool(receipt.get("ok", false)) or receipt.get("revision") != state.dungeon.revision or receipt.get("floor") != state.dungeon.floor_index:
		return _error("预览已过期，请重新选择")
	var checked := preview(state, receipt.get("path", []), bool(receipt.get("wind", false)))
	if not checked.get("ok", false): return checked
	state.player.action_points -= 1
	progress(state).ap_remaining = state.player.action_points
	state.world_tick += 1
	state.dungeon.revision += 1
	if checked.wind: state.dungeon.tickets -= 1
	for id in checked.path.slice(1):
		progress(state).current = id
		if id not in progress(state).visited: progress(state).visited.append(id)
		_reveal(state, id)
		if node(state, id).kind in ["empty", "start"] and id not in progress(state).cleared: progress(state).cleared.append(id)
	_arrive(state)
	checked["world_actions"] = 1
	checked["consumed_items"] = ["sky_wind_ticket"] if checked.wind else []
	return checked

static func _arrive(state: Variant) -> void:
	var id: String = progress(state).current
	var n := node(state, id)
	if id in progress(state).cleared: return
	if n.has("requires_cleared") and n.requires_cleared not in progress(state).cleared: return
	if n.kind in ["battle", "elite", "boss"]:
		var entity := {"id":"sky:%d:%s" % [state.dungeon.floor_index, id], "enemy_id":n.enemy_id, "coord":[0,0]}
		state.encounter = Context.create(state, entity, "core_boss" if n.kind=="boss" else "active_engage", "sky_walk").to_dict()
		state.encounter.modifiers["sky_kind"] = n.kind
		state.encounter.modifiers["sky_name"] = n.label
	elif n.kind not in ["empty", "start", "exit", "merchant"]:
		progress(state).pending = {"node":id, "type":"winch" if n.kind=="winch" else "reward"}

static func resolve_node(state: Variant, choice: String = "claim", replace_id: String = "") -> Dictionary:
	if not enabled(state) or state.dungeon.status != "active" or not state.encounter.is_empty(): return _error("当前不可交互")
	var p: Dictionary = progress(state).pending
	if p.is_empty() or p.get("node") != progress(state).current: return _error("没有待处理奖励")
	var n := node(state, p.node)
	var reward_id := "%s:%d:%s:reward" % [state.run_id, state.dungeon.floor_index, p.node]
	if reward_id in state.processed_event_ids: return _error("该奖励已经领取")
	if n.has("requires_cleared") and n.requires_cleared not in progress(state).cleared: return _error("先击败守卫")
	if p.type == "card":
		if choice not in CARDS + ["skip"]: return _error("请选择展示的基础卡")
		if choice != "skip": state.inventory.deck.append(choice)
	elif p.type == "upgrade":
		if choice=="heal": _heal(state,10)
		else:
			if not choice.is_valid_int(): return _error("请选择可强化的卡牌")
			var index := int(choice)
			if index < 0 or index >= state.inventory.deck.size() or index in state.inventory.upgraded_indices: return _error("这张牌不可强化")
			var card = Config.cards.get(state.inventory.deck[index])
			if card == null or card.upgrade_data.is_empty(): return _error("这张牌没有强化效果")
			state.inventory.upgraded_indices.append(index)
	elif p.type == "winch":
		if choice != "claim": return _error("无效机关操作")
		if n.opens not in progress(state).opened: progress(state).opened.append(n.opens)
	else:
		var effect: Dictionary = n.effect
		if choice not in ["claim", "discard", "replace"]: return _error("无效领取操作")
		if effect.has("cargo"):
			if choice == "claim" and not Cargo.add_reward(state, effect.cargo).get("added", false): return _error("货舱已满：可替换一件或放弃新货物")
			if choice == "replace" and not Cargo.replace_reward(state, replace_id, effect.cargo).get("replaced", false): return _error("替换失败，原物品已保留")
		elif choice != "claim": return _error("这不是货物奖励")
		state.inventory.local_gold += int(effect.get("gold",0))
		state.dungeon.tickets = mini(99, int(state.dungeon.tickets)+int(effect.get("tickets",0)))
		_heal(state, int(effect.get("heal_percent",0)))
	progress(state).cleared.append(p.node)
	progress(state).pending = {}
	state.processed_event_ids.append(reward_id)
	state.dungeon.revision += 1
	return {"ok":true, "reward_id":reward_id, "opened_edges":progress(state).opened.duplicate()}

static func _heal(state: Variant, percent: int) -> void:
	state.player.hp = mini(int(state.player.max_hp), int(state.player.hp)+int(ceil(float(state.player.max_hp)*percent/100.0)))

static func apply_battle(state: Variant, result: Variant) -> Dictionary:
	if result == null or not result.validate() or not enabled(state): return {"applied":false}
	if result.result_id in state.processed_battle_result_ids: return {"applied":false, "already_applied":true}
	if result.encounter_id != state.encounter.get("encounter_id", ""): return {"applied":false}
	state.player.hp = clampi(result.player_hp, 0, int(state.player.max_hp))
	state.processed_battle_result_ids.append(result.result_id)
	state.inventory.battle_checkpoint = {}
	state.encounter.clear()
	if result.victory and state.player.hp > 0:
		var n := node(state, progress(state).current)
		if n.kind == "boss":
			progress(state).cleared.append(n.id)
		else:
			progress(state).pending = {"node":n.id, "type":"upgrade" if n.kind=="elite" else "card"}
		state.defeated_entity_ids.append(result.entity_id)
		state.journey.tutorial_battle_done = true
		state.inventory.local_gold += 16
	else:
		state.dungeon.status = "defeated"
	state.dungeon.revision += 1
	return {"applied":true, "victory":result.victory}

static func purchase(state: Variant, item: String) -> Dictionary:
	if not _ready_for_action(state) or node(state, progress(state).current).kind != "merchant": return _error("请先抵达商人")
	if item not in ["heal", "sky_wind_ticket"] or item in progress(state).purchases: return _error("商品已售出或不存在")
	var price := 20 if item=="heal" else 25
	if int(state.inventory.local_gold) < price: return _error("金币不足")
	if item=="heal" and state.player.hp==state.player.max_hp: return _error("生命已满，无需购买")
	if item=="sky_wind_ticket" and int(state.dungeon.tickets)>=99: return _error("风行券已达上限")
	state.inventory.local_gold -= price
	if item=="heal": _heal(state, 25)
	else: state.dungeon.tickets += 1
	progress(state).purchases.append(item)
	if progress(state).current not in progress(state).cleared: progress(state).cleared.append(progress(state).current)
	state.dungeon.revision += 1
	return {"ok":true}

static func ascend(state: Variant) -> Dictionary:
	if not _ready_for_action(state) or progress(state).current != "X" or state.dungeon.floor_index >= 3: return _error("请先抵达本层升降台")
	_enter_floor(state, int(state.dungeon.floor_index)+1)
	return {"ok":true}

static func extract(state: Variant, emergency: bool = false) -> Dictionary:
	if not _ready_for_action(state): return _error("请先处理当前地点")
	if not emergency and progress(state).current != "X": return _error("请先抵达出口")
	var complete: bool = state.dungeon.floor_index==3 and progress(state).current=="X" and "K" in progress(state).cleared
	state.dungeon.completed = complete
	state.dungeon.status = "complete"
	state.extraction.status = "complete"
	state.extraction.method = "sky_clear" if complete else ("sky_emergency" if emergency else "sky_return")
	state.extraction.completed_tick = state.world_tick
	if complete: state.inventory.local_gold += 100
	state.dungeon.revision += 1
	return {"ok":true, "completed":complete}

static func retry_floor(state: Variant) -> Variant:
	if not enabled(state) or state.dungeon.status != "defeated": return null
	var snapshot: Dictionary = state.dungeon.entry_snapshot.duplicate(true)
	if snapshot.is_empty(): return null
	var restored = load("res://src/logic/extraction/extraction_run_state.gd").from_dict(snapshot)
	if restored == null: return null
	restored.dungeon.entry_snapshot = snapshot
	return restored

static func _error(reason: String) -> Dictionary:
	return {"ok":false, "reason":reason}
