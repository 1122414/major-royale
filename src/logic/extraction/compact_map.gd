extends RefCounted
## 固定地点数的自由拓扑；只作用于版本2，保留底层坐标和八方向移动。
const DIRECTOR := preload("res://src/logic/extraction/deployment_director.gd")
const ECONOMY := preload("res://src/logic/extraction/node_economy.gd")
const EXIT := preload("res://src/logic/extraction/extraction_system.gd")
const NORMAL := [[1,5],[2,5],[3,5],[3,4],[3,3],[4,2],[5,2],[6,3],[6,4],[6,5],[5,6],[4,6],[4,4],[5,4],[4,3],[5,3]]
const DEEP := [[7,5],[8,5],[9,5],[9,4],[9,3],[8,3],[7,3],[8,4]]
const TYPES := ["start","battle","empty","loot","battle","safe_house","event","elite","event","exit_candidate","merchant","battle","loot","battle","loot","empty", "empty","loot","boss","elite","safe_house","event","loot","empty"]

static func generate(state: Variant) -> Dictionary:
	state.board.template_id = "compact_v2"
	state.board.cells.clear()
	state.board.entities.clear()
	var coords: Array = NORMAL + DEEP
	var transform: int = state.make_rng("compact_orientation", 0).randi_range(0, 7)
	for i in coords.size():
		var coord := orient(coords[i], transform)
		var kind: String = TYPES[i]
		var cell := {"coord":coord,"active":true,"zone":"deep" if i >= 16 else "outer","terrain_tags":["normal","macro_route",kind],"node_type":kind,"revealed":i in [0,1,5,7,9,10,18],"visited":i==0,"occupied_entity_id":"","blocked":false,"temporary_effects":[],"payload_id":"","reward_state":"available","extraction_state":"inactive","v2_deep":i>=16}
		if kind == "loot": cell.payload_id = "mx_loot_supply"
		if kind == "event": cell.payload_id = ECONOMY.EVENT_IDS[state.make_rng("event", i).randi_range(0, ECONOMY.EVENT_IDS.size()-1)]
		state.board.cells.append(cell)
	state.player.coord = orient(NORMAL[0], transform)
	state.player.last_safe_coord = state.player.coord.duplicate()
	EXIT.setup_sites(state, [orient(NORMAL[9], transform)])
	var normal_enemies := ["mx_vault_guardian","mx_cache_hound","mx_resource_scavenger","mx_vault_guardian"]
	var normal_index := 0
	for i in state.board.cells.size():
		var cell: Dictionary = state.board.cells[i]
		var enemy_id := ""
		if cell.node_type == "battle":
			enemy_id = normal_enemies[normal_index]
			normal_index += 1
		elif cell.node_type == "elite": enemy_id = "mx_nest_master"
		elif cell.node_type == "boss": enemy_id = "mx_zero_maintainer"
		if enemy_id.is_empty(): continue
		var entity := DIRECTOR._create_entity(state, Config.enemies[enemy_id], cell.coord, i)
		entity.hidden = not cell.revealed
		entity["v2_fixed"] = true
		entity["v2_deep"] = cell.v2_deep
		if i == 1: entity["v2_tutorial"] = true
		if enemy_id == "mx_resource_scavenger":
			entity.carried_loot = {"catalog":"samples","content_id":"mx_meme_sample","name":"回收货物","quantity":1,"slots":1,"stack_limit":1,"value":60,"source":"scavenger"}
		if cell.node_type in ["elite", "boss"]:
			entity.carried_loot = {"catalog":"equipment","content_id":"mx_translation_bus" if cell.node_type == "boss" else "mx_buffer_vest","name":"转译总线" if cell.node_type == "boss" else "缓冲背心","quantity":1,"slots":1,"stack_limit":1,"value":180 if cell.node_type == "boss" else 120,"source":"deep_boss" if cell.node_type == "boss" else "key_loot"}
			cell["v2_reward_preview"] = entity.carried_loot.duplicate(true)
		state.board.entities.append(entity)
		cell.occupied_entity_id = entity.id
	state.hunt.next_entity_serial = 100
	return validate(state.board)

static func orient(coord: Array, transform: int) -> Array:
	var x := int(coord[0]) - 5
	var y := int(coord[1]) - 5
	if transform >= 4: x = -x
	for step in transform % 4:
		var next := -y
		y = x
		x = next
	return [x+5,y+5]

static func validate(board: Variant) -> Dictionary:
	if not board.validate() or board.get_active_coords().size() != 24: return {"valid":false,"reason":"紧凑地图必须包含24个有效地点"}
	var start: Array = board.get_coords_by_node_type("start")
	if start.size()!=1 or board.get_neighbor_coords(start[0]).size()!=1: return {"valid":false,"reason":"教学入口必须唯一"}
	var seen := reachable(board, start[0], false)
	var main := reachable(board, start[0], true)
	if seen.size()!=24 or main.size()!=16: return {"valid":false,"reason":"区域存在断路"}
	var exits: Array = board.get_coords_by_node_type("exit_candidate")
	if exits.size()!=1 or not main.has(board.coord_key(exits[0])): return {"valid":false,"reason":"常规出口不可达"}
	var edges := 0
	for c in board.cells:
		if not c.v2_deep:
			for n in board.get_neighbor_coords(c.coord):
				if not board.get_cell(n).v2_deep: edges += 1
	if edges / 2 < 16: return {"valid":false,"reason":"缺少绕行环路"}
	return {"valid":true,"active_cells":24,"main_cells":16,"deep_cells":8}

static func reachable(board: Variant, start: Array, main_only: bool) -> Dictionary:
	var seen := {board.coord_key(start):true}
	var queue: Array = [start]
	while not queue.is_empty():
		for n in board.get_neighbor_coords(queue.pop_front()):
			if main_only and board.get_cell(n).get("v2_deep",false): continue
			if not seen.has(board.coord_key(n)):
				seen[board.coord_key(n)] = true
				queue.append(n)
	return seen
