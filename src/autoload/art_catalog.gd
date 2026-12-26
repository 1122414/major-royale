extends Node
## 运行时美术目录：业务 UI 只按数据 ID 请求图片，不直接拼接素材路径。

const MANIFEST_PATH := "res://assets/meme_extraction_art_manifest.json"

const PLAYER_BATTLE_FALLBACKS := {
	"computer": "res://assets/sprites/chars/player_cs.png",
	"law": "res://assets/sprites/chars/player_law.png",
	"medicine": "res://assets/sprites/chars/player_med.png",
	"finance": "res://assets/sprites/chars/player_finance.png",
	"arts": "res://assets/sprites/chars/player_arts.png",
	"qixu": "res://assets/sprites/chars/player_qixu.png",
	"feilan": "res://assets/sprites/chars/player_feilan.png",
	"xunji": "res://assets/sprites/chars/player_xunji.png",
	"mimo": "res://assets/sprites/chars/player_mimo.png",
	"mimo_extraction": "res://assets/sprites/chars/player_mimo_extraction.png",
}

const ENEMY_BATTLE_FALLBACKS := {
	"gpa_anxiety": "res://assets/sprites/chars/enemy_anxiety.png",
	"seat_grabber": "res://assets/sprites/chars/enemy_seat_grabber.png",
	"all_nighter": "res://assets/sprites/chars/enemy_all_nighter.png",
	"sports_student": "res://assets/sprites/chars/enemy_sports_student.png",
	"client_phantom": "res://assets/sprites/chars/enemy_client_phantom.png",
	"all_nighter_king": "res://assets/sprites/chars/enemy_all_nighter_elite.png",
	"sports_ace": "res://assets/sprites/chars/enemy_sports_ace.png",
	"ai_interviewer": "res://assets/sprites/chars/enemy_ai.png",
	"paper_reviewer": "res://assets/sprites/chars/enemy_reviewer.png",
	"employment_pressure": "res://assets/sprites/chars/enemy_boss.png",
	"vl_probability_calibrator": "res://assets/sprites/chars/enemy_probability_calibrator.png",
	"vl_voice_aggregate": "res://assets/sprites/chars/enemy_voice_aggregate.png",
	"vl_zero_maintenance": "res://assets/sprites/chars/enemy_zero_maintenance.png",
}

const MAJOR_CARD_FALLBACKS := {
	"computer": "bug_generate",
	"law": "law_search",
	"medicine": "triage",
	"finance": "compound",
	"arts": "muse",
	"qixu": "qixu_single_draw",
}

var _manifest: Dictionary = {}
var _texture_cache: Dictionary = {}
var _last_error := ""


func _ready() -> void:
	reload_manifest()


func reload_manifest() -> bool:
	_manifest.clear()
	_texture_cache.clear()
	_last_error = ""
	if not FileAccess.file_exists(MANIFEST_PATH):
		return _fail("美术目录不存在: %s" % MANIFEST_PATH)
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		return _fail("无法打开美术目录: %s" % MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		return _fail("美术目录必须是 JSON 对象: %s" % MANIFEST_PATH)
	_manifest = (parsed as Dictionary).duplicate(true)
	if int(_manifest.get("schema_version", 0)) < 1:
		_manifest.clear()
		return _fail("美术目录 schema_version 无效: %s" % MANIFEST_PATH)
	return true


func schema_version() -> int:
	return int(_manifest.get("schema_version", 0))


func last_error() -> String:
	return _last_error


func declared_path(keys: PackedStringArray, fallback_path: String = "") -> String:
	var cursor: Variant = _manifest
	for key in keys:
		if cursor is not Dictionary or not (cursor as Dictionary).has(key):
			return fallback_path
		cursor = (cursor as Dictionary)[key]
	return str(cursor) if cursor is String else fallback_path


func texture_from_path(
	path: String,
	fallback_paths: PackedStringArray = PackedStringArray()
) -> Texture2D:
	var candidates := PackedStringArray()
	if not path.is_empty():
		candidates.append(path)
	for fallback_path in fallback_paths:
		if not fallback_path.is_empty() and fallback_path not in candidates:
			candidates.append(fallback_path)
	for candidate in candidates:
		if _texture_cache.has(candidate):
			return _texture_cache[candidate] as Texture2D
		if not ResourceLoader.exists(candidate):
			continue
		var texture := load(candidate) as Texture2D
		if texture != null:
			_texture_cache[candidate] = texture
			return texture
	return null


func background_texture(
	background_id: String,
	fallback_ids: PackedStringArray = PackedStringArray()
) -> Texture2D:
	var fallback_paths := PackedStringArray()
	for fallback_id in fallback_ids:
		var fallback_path := declared_path(
			PackedStringArray(["backgrounds", fallback_id])
		)
		if not fallback_path.is_empty():
			fallback_paths.append(fallback_path)
	return texture_from_path(
		declared_path(PackedStringArray(["backgrounds", background_id])),
		fallback_paths
	)


func card_texture(card_id: String, card_type: String = "skill", major_id: String = "") -> Texture2D:
	var fallback_paths := PackedStringArray([
		"res://assets/sprites/cards/%s.png" % card_id,
	])
	var major_fallback_id := str(MAJOR_CARD_FALLBACKS.get(major_id, ""))
	if not major_fallback_id.is_empty():
		fallback_paths.append("res://assets/sprites/cards/%s.png" % major_fallback_id)
	fallback_paths.append("res://assets/sprites/cards/%s.png" % card_type)
	fallback_paths.append("res://assets/sprites/cards/skill.png")
	return texture_from_path(
		declared_path(PackedStringArray(["card_art", card_id])),
		fallback_paths
	)


func player_battle_texture(character_id: String) -> Texture2D:
	var declared := ""
	if character_id == "mimo_extraction":
		declared = declared_path(PackedStringArray(["mimo", "battle"]))
	var fallback := str(PLAYER_BATTLE_FALLBACKS.get(
		character_id,
		PLAYER_BATTLE_FALLBACKS.computer
	))
	return texture_from_path(declared, PackedStringArray([fallback]))


func player_portrait_texture(
	character_id: String,
	expression: String = "neutral",
	fallback_path: String = ""
) -> Texture2D:
	var declared := ""
	if character_id == "mimo_extraction":
		declared = declared_path(PackedStringArray(["mimo", "expressions", expression]))
		if declared.is_empty():
			declared = declared_path(PackedStringArray(["mimo", "portrait"]))
	return texture_from_path(declared, PackedStringArray([fallback_path]))


func player_map_texture(character_id: String, direction: String = "north") -> Texture2D:
	var declared := ""
	var fallback := ""
	if character_id == "mimo_extraction":
		declared = declared_path(PackedStringArray(["mimo", "directions", direction]))
		fallback = "res://assets/sprites/map/mimo/mimo_%s.png" % direction
	return texture_from_path(declared, PackedStringArray([fallback]))


func mimo_protocol_texture(protocol_id: String) -> Texture2D:
	return texture_from_path(
		declared_path(PackedStringArray(["mimo", "protocol_beacons", protocol_id])),
		PackedStringArray([
			"res://assets/sprites/chars/mimo/protocol_%s.png" % protocol_id,
		])
	)


func enemy_battle_texture(enemy_id: String, fallback_path: String = "") -> Texture2D:
	var declared := declared_path(PackedStringArray(["enemies", enemy_id, "battle"]))
	var fallback_paths := PackedStringArray()
	var legacy_path := str(ENEMY_BATTLE_FALLBACKS.get(enemy_id, ""))
	if not legacy_path.is_empty():
		fallback_paths.append(legacy_path)
	elif enemy_id.begins_with("mx_"):
		fallback_paths.append("res://assets/sprites/chars/enemies/%s.png" % enemy_id)
	if not fallback_path.is_empty():
		fallback_paths.append(fallback_path)
	return texture_from_path(declared, fallback_paths)


func enemy_map_texture(enemy_id: String) -> Texture2D:
	return texture_from_path(
		declared_path(PackedStringArray(["enemies", enemy_id, "map"])),
		PackedStringArray(["res://assets/sprites/map/enemies/%s.png" % enemy_id])
	)


func enemy_phase_texture(enemy_id: String, phase_id: String) -> Texture2D:
	return texture_from_path(
		declared_path(
			PackedStringArray(["enemies", enemy_id, "phase_layers", phase_id])
		)
	)


func item_texture(item_id: String) -> Texture2D:
	return _catalog_texture("items", item_id, "res://assets/sprites/items/%s.png" % item_id)


func equipment_texture(equipment_id: String) -> Texture2D:
	return _catalog_texture(
		"equipment",
		equipment_id,
		"res://assets/sprites/equipment/%s.png" % equipment_id
	)


func pet_texture(pet_id: String, variant: String = "main") -> Texture2D:
	return texture_from_path(
		declared_path(PackedStringArray(["pets", pet_id, variant])),
		PackedStringArray(["res://assets/sprites/pets/%s_%s.png" % [pet_id, variant]])
	)


func event_texture(event_id: String) -> Texture2D:
	return _catalog_texture("events", event_id, "res://assets/sprites/events/%s.png" % event_id)


func contract_texture(contract_id: String) -> Texture2D:
	return _catalog_texture(
		"contracts",
		contract_id,
		"res://assets/sprites/contracts/%s.png" % contract_id
	)


func _catalog_texture(category: String, asset_id: String, fallback_path: String) -> Texture2D:
	return texture_from_path(
		declared_path(PackedStringArray([category, asset_id])),
		PackedStringArray([fallback_path])
	)


func _fail(message: String) -> bool:
	_last_error = message
	push_error(message)
	return false
