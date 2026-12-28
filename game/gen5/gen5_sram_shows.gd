class_name Gen5SramShows
extends RefCounted
## The Pokémon Musical of a Generation 5 save, and the sequels' Pokéstar Studios but for the films themselves.

const SHOT: Dictionary = {"program": [0, 5], "tops": [5, 4], "year": [9, 7], "month": [16, 4], "day": [20, 5], "own": [27, 2]}
const STAGE: int = 4
const ACTOR_AT: int = 4
const ACTOR_SIZE: int = 0x58
const ACTOR_BITS: Dictionary = {"sex": [0, 2], "shiny": [2, 1], "form": [3, 5]}
const ACTOR_NAME: int = 8
const ACTOR_WORN_AT: int = 0x18
const TITLE_AT: int = 0x164
const TITLE: int = 37
const WORN_AT: int = 0x1B0
const GIFTS_AT: int = 0x1E0
const COUNTS: Dictionary = {"shows": [0x252, 2], "wins": [0x254, 2], "total": [0x256, 2], "last": [0x29C, 1], "program": [0x29D, 1]}
const PROPS_AT: int = 0x258
const FRESH_AT: int = 0x278
const KINDS_AT: int = 0x298
const JOINED_AT: int = 0x2A0
const NOT_WORN: int = 10
const IN_THE_ROOM: PackedInt32Array = [0, 2, 4, 6] ## Where a prop's place, number and turn are, and how far the next one is.
const ON_STAGE: PackedInt32Array = [4, 0, 2, 8]
const LISTS_AT: Array[int] = [0, 8, 0x10, 0x18, 0x350, 0x358, 0x360] ## By [enum Gen5Studio.List].
const RECORDS_AT: int = 0x28
const RECORD: int = 0x14
const CAST: int = 6
const CAST_BITS: Dictionary = {"species": [0, 10], "form": [10, 4], "gender": [14, 2]}
const POINTS_AT: int = 0x348
const GREETED_AT: int = 0x34A
const GRADES: int = 5
const POSTERS_AT: int = 0x34C

var _parts: Gen5SramParts
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_writing = parts.writing


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	if not _writing or not (extra.get(Gen5Musical.RECORD, {}) as Dictionary).is_empty():
		_musical(extra.get_or_add(Gen5Musical.RECORD, {}))
	if _parts.later and (not _writing or extra.has(Gen5Studio.RECORD)):
		_studio(extra.get_or_add(Gen5Studio.RECORD, {}))


func _musical(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("musical")
	block.fields(kept, COUNTS, 0)
	block.marks(kept, "props", PROPS_AT, Gen5Musical.PROPS)
	block.marks(kept, "fresh", FRESH_AT, Gen5Musical.PROPS)
	block.numbers(kept, "kinds", KINDS_AT, Gen5Musical.STYLES)
	_worn(kept, block, WORN_AT)
	if _parts.later:
		block.truth(kept, Gen5MemoryLink.JOINED, JOINED_AT)
	if not _writing:
		kept["gifts"] = range(Gen5Musical.SEATS).map(func(seat: int) -> Array:
			var at: int = GIFTS_AT + seat * 4
			return [block.bytes[at], block.peek(at + 2, 2) if block.bytes[at + 1] != 0 else -1])
		kept["photo"] = _photo(block)
		return
	for seat: int in kept["gifts"].size():
		var gift: Array = kept["gifts"][seat]
		block.put(GIFTS_AT + seat * 4, 1, int(gift[0]))
		block.put(GIFTS_AT + seat * 4 + 1, 1, int(int(gift[1]) >= 0))
		if int(gift[1]) >= 0:
			block.put(GIFTS_AT + seat * 4 + 2, 2, int(gift[1]))
	if not kept["photo"].is_empty():
		_hang(block, kept["photo"])


func _worn(row: Dictionary, block: Gen5SramBlock, at: int, places: PackedInt32Array = IN_THE_ROOM) -> void:
	if not block.writing:
		row["worn"] = range(Gen5Musical.MOST_WORN).map(func(index: int) -> Array:
			var here: int = at + index * places[3]
			return [block.bytes[here + places[0]], block.peek(here + places[1], 2), block.bytes.decode_s16(here + places[2])]
		).filter(func(prop: Array) -> bool: return prop[0] != NOT_WORN)
		return
	for index: int in Gen5Musical.MOST_WORN:
		var here: int = at + index * places[3]
		if index >= row["worn"].size():
			block.put(here + places[0], 1, NOT_WORN)
			continue
		for part: int in 3:
			block.put(here + places[part], 1 if part == 0 else 2, int(row["worn"][index][part]))


func _photo(block: Gen5SramBlock) -> Dictionary:
	var out: Dictionary = {}
	for name: String in SHOT:
		block.bits(out, name, 0, SHOT[name][0], SHOT[name][1])
	if out["month"] == 0:
		return {}
	var tops: int = out["tops"]
	out["tops"] = range(STAGE).filter(func(place: int) -> bool: return tops >> place & 1 == 1)
	out["date"] = [2000 + int(out["year"]), out["month"], out["day"]]
	block.text(out, "title", TITLE_AT, TITLE)
	out["performers"] = []
	for place: int in STAGE:
		var actor: Dictionary = {}
		_actor(actor, block, ACTOR_AT + place * ACTOR_SIZE)
		out["performers"].append(actor)
	for name: String in ["year", "month", "day"]:
		out.erase(name)
	return out


func _hang(block: Gen5SramBlock, photo: Dictionary) -> void:
	if JSON.stringify(_photo(Gen5SramBlock.new(block.data, block.bytes, false))) == JSON.stringify(Gen3Mon.integers(photo)):
		return
	var shot: Dictionary = photo.merged({"year": int(photo["date"][0]) % 100, "month": photo["date"][1], "day": photo["date"][2],
		"tops": (photo["tops"] as Array).reduce(func(sum: int, place: Variant) -> int: return sum | 1 << int(place), 0)}, true)
	for name: String in SHOT:
		block.bits(shot, name, 0, SHOT[name][0], SHOT[name][1])
	block.text(photo, "title", TITLE_AT, TITLE)
	for place: int in STAGE:
		_actor(photo["performers"][place], block, ACTOR_AT + place * ACTOR_SIZE)


func _actor(actor: Dictionary, block: Gen5SramBlock, at: int) -> void:
	block.fields(actor, {"species": [0, 2], "personality": [4, 4]}, at)
	block.packed(actor, ACTOR_BITS, at + 2)
	block.text(actor, "name", at + 8, ACTOR_NAME)
	_worn(actor, block, at + ACTOR_WORN_AT, ON_STAGE)
	if not block.writing:
		actor["shiny"] = actor["shiny"] != 0


func _studio(kept: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("studio")
	var lists: Array = kept.get("lists", [])
	for list: int in LISTS_AT.size():
		var one: Dictionary = {"films": lists[list]} if _writing else {}
		block.marks(one, "films", LISTS_AT[list], Gen5Studio.FILMS)
		if not _writing:
			lists.append(one["films"])
	kept["lists"] = lists
	block.number(kept, "points", POINTS_AT, 2)
	block.marks(kept, "greeted", GREETED_AT, GRADES)
	block.numbers(kept, "posters", POSTERS_AT, Gen5Studio.POSTERS)
	var best: Dictionary = kept.get_or_add("best", {})
	for film: int in Gen5Studio.FILMS:
		_best(best, str(film), block, RECORDS_AT + film * RECORD)


func _best(best: Dictionary, film: String, block: Gen5SramBlock, at: int) -> void:
	if not _writing:
		if block.bytes.slice(at, at + RECORD).count(0) == RECORD:
			return
		best[film] = {"score": block.bytes.decode_s32(at), "known": block.bytes[at + 0x10] != 0, "new": block.bytes[at + 0x11] != 0,
			"cast": range(CAST).map(func(place: int) -> Dictionary:
			var actor: Dictionary = {"famous": block.bytes[at + 0x12] >> place & 1 == 1}
			block.packed(actor, CAST_BITS, at + 4 + place * 2)
			return actor).filter(func(actor: Dictionary) -> bool: return actor["species"] != 0)}
	elif best.has(film):
		var row: Dictionary = best[film]
		block.put(at, 4, int(row["score"]))
		block.put(at + 0x10, 1, int(row.get("known", true)))
		block.put(at + 0x11, 1, int(row["new"]))
		var famous: int = 0
		for place: int in CAST:
			var actor: Dictionary = row["cast"][place] if place < row["cast"].size() else {"species": 0, "form": 0, "gender": 0}
			block.packed(actor, CAST_BITS, at + 4 + place * 2)
			famous |= int(actor.get("famous", false)) << place
		block.put(at + 0x12, 1, famous)
