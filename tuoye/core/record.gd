extends RefCounted
## 一条战绩只保留回看需要的数值、牌组、遗物及实际到访的地点，不携带战斗对象。
const Journey := preload("res://core/journey.gd")
const Book := preload("res://core/catalog.gd")
const RESULTS := {"clear":"通关","lost":"战败","retired":"放弃","active":"途中"}
const NUMBERS := ["seed","level","kills","played","best","avoided","turns","stops","gold","hp"]
const BLOCK_SIZE := 64


static func duration(seconds: int) -> String:
	if seconds>=3600: return "%d:%02d:%02d" % [seconds/3600,seconds/60%60,seconds%60]
	return "%02d:%02d" % [seconds/60,seconds%60]


static func capture(run: Journey, result: String) -> Dictionary:
	var s := run.s
	var entry := {"result":result, "date":Time.get_datetime_string_from_system(false,true).left(16),
		"hero":s.hero,"alts":s.alts,"deck":s.deck.duplicate(),"friends":s.friends.duplicate(),"aid":s.aid.duplicate(),
		"relics":s.relics.duplicate(),"merchant":s.merchant,"seconds":int(s.time),"cause":s.get("cause",""),
		"legs":s.legs.duplicate(true)+[run.leg()]}
	for key in NUMBERS: entry[key] = s[key]
	return entry


static func valid(entry: Variant) -> bool:
	if not entry is Dictionary or entry.get("result") not in ["clear","lost","retired"]: return false
	if not entry.get("date") is String or not entry.get("cause") is String: return false
	if not entry.get("alts") is bool or not Book.HEROES.has(entry.get("hero")): return false
	if not entry.get("legs") is Array or entry.legs.size() not in [1,2,3]: return false
	for leg in entry.legs:
		if not Journey.valid_leg(leg): return false
	for key in NUMBERS+["seconds"]:
		if not entry.get(key) is int or entry[key]<0: return false
	if not Journey.Ascent.valid(entry.level) or entry.hp>Book.HEROES[entry.hero].hp: return false
	if not entry.get("deck") is Array or entry.deck.size()<5: return false
	for code in entry.deck:
		if not code is String or not Book.CARDS.has(Book.base(code)): return false
	if not entry.get("relics") is Array or entry.relics.size()>3: return false
	for id in entry.relics:
		if not Book.RELICS.has(id): return false
	if not entry.get("friends") is Array or entry.friends.size()>2: return false
	for hero in entry.friends:
		if not Book.HEROES.has(hero): return false
	if entry.has("aid") and not Journey.valid_aid(entry.aid,entry.hero,entry.friends): return false
	return entry.get("merchant") in ["open","won","lost","duel"]


# 每 64 局一个独立压缩块，旧块不必在每次移动或归档时反复编码。
static func append(entries: Array, blocks: Array, entry: Dictionary) -> void:
	var start := entries.size()/BLOCK_SIZE*BLOCK_SIZE
	if start==entries.size(): blocks.append(PackedByteArray())
	entries.append(entry)
	blocks[-1] = var_to_bytes(entries.slice(start)).compress(FileAccess.COMPRESSION_DEFLATE)


static func unpack(blocks: Variant) -> Variant:
	if not blocks is Array: return null
	var entries := []
	for i in blocks.size():
		var part = blocks[i]
		if not part is PackedByteArray or part.is_empty(): return null
		var decoded: PackedByteArray = part.decompress_dynamic(2097152,FileAccess.COMPRESSION_DEFLATE)
		if decoded.is_empty(): return null
		var batch = bytes_to_var(decoded)
		if not batch is Array or batch.is_empty() or batch.size()>BLOCK_SIZE: return null
		if i<blocks.size()-1 and batch.size()!=BLOCK_SIZE: return null
		for entry in batch:
			if not valid(entry): return null
		entries.append_array(batch)
	return entries
