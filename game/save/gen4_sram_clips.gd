class_name Gen4SramClips
extends RefCounted
## The photos and the Fashion Case a cartridge keeps (`ImageClips`, `src/image_clips.c`); in HeartGold a contest's stay empty.

enum Kind { DRESS_UP, CONTEST }

const EMPTY: int = 0x1234 ## `PHOTO_EMPTY_MAGIC`
const FULL: int = 0x2345
const KEYS: Array[String] = ["dress_up_photos", "contest_photos"] ## Of `state.extra`, by kind, as in all that follow.
const COUNTS: Array[int] = [11, 5]
const SIZES: Array[int] = [116, 152]
const MON_AT: Array[int] = [4, 8]
const FLAGS_AT: Array[int] = [60, 64] ## Which of the places for accessories are taken.
const WORN_AT: Array[int] = [72, 68]
const WORN: Array[int] = [10, 20]
const BACKDROP_AT: Array[int] = [112, 148]
const RANK_AT: int = 4 ## Of a contest's,
const TITLE_AT: int = 68 ## and of a dress-up photo's: the sentence's first word.
const TITLE_WORDS: int = 2
const LANGUAGE_AT: int = 113
const ENGLISH: int = 2
const MON: Dictionary = {"personality": [0, 4], "ot_id": [4, 4], "species": [8, 2], "form": [51, 1]} ## `PhotoPokemon`
const NICKNAME: Array[int] = [10, 11]
const TRAINER: Array[int] = [32, 8]
const DEPTH_AT: int = 48
const PLACE: Dictionary = {"x": [49, 1], "y": [50, 1], "gender": [52, 1]}
const PIECE_SIZE: int = 4 ## `PhotoAccessory`: its number, x, y and depth.
const CASE_AT: int = 2036
const COMMON: int = 61 ## Accessories that are counted, four bits each; the others are there or not.
const ACCESSORIES: int = 100
const SINGLE_AT: int = 32
const BACKDROPS_AT: int = 40
const BACKDROPS: int = 18 ## As a backdrop's place, that it is not there.

var _block: Gen4SramBlock
var _at: int = 0


func _init(block: Gen4SramBlock, at: int) -> void:
	_block = block
	_at = at


func run(extra: Dictionary) -> void:
	var at: int = _at
	for kind: Kind in Kind.values() as Array[Kind]:
		if _block.writing:
			_put_photos(extra.get(KEYS[kind], []), kind, at)
		else:
			var kept: Array = range(COUNTS[kind]).map(func(slot: int) -> Dictionary: return _photo(kind, at + slot * SIZES[kind]))
			if kept.any(func(photo: Dictionary) -> bool: return not photo.is_empty()):
				extra[KEYS[kind]] = kept
		at += COUNTS[kind] * SIZES[kind]
	_accessories(extra)
	_backdrops(extra)


# --- Photos, as Gen4ContestPhoto has them -----------------------------------------------------------------------

func _photo(kind: Kind, at: int) -> Dictionary:
	if _peek(at, 4) != FULL:
		return {}
	var mon_at: int = at + MON_AT[kind]
	var mon: Dictionary = {}
	for name: String in MON:
		mon[name] = _peek(mon_at + int(MON[name][0]), MON[name][1])
	mon["nickname"] = _name(mon_at, NICKNAME)
	var out: Dictionary = {"rank": _peek(at + RANK_AT, 4) if kind == Kind.CONTEST else 0, "mon": mon, "depth": _block.bytes.decode_s8(mon_at + DEPTH_AT), "worn": [], "trainer": _name(mon_at, TRAINER), "backdrop": _peek(at + BACKDROP_AT[kind], 1)}
	for name: String in PLACE:
		out[name] = _peek(mon_at + int(PLACE[name][0]), PLACE[name][1])
	for slot: int in WORN[kind]:
		var here: int = at + WORN_AT[kind] + slot * PIECE_SIZE
		if _peek(at + FLAGS_AT[kind], 4) >> slot & 1:
			out["worn"].append({"id": _peek(here, 1), "x": _peek(here + 1, 1), "y": _peek(here + 2, 1), "depth": _block.bytes.decode_s8(here + 3)})
	if kind == Kind.DRESS_UP and _peek(at + TITLE_AT, 2) not in [0, Gen4Words.NONE]:
		out["title"] = _peek(at + TITLE_AT, 2)
	return out


func _name(mon_at: int, area: Array[int]) -> String:
	return Gen4Text.decode(_block.bytes.slice(mon_at + area[0], mon_at + area[0] + area[1] * 2))


func _put_photos(kept: Array, kind: Kind, at: int) -> void: ## One that has not changed keeps every byte.
	for slot: int in COUNTS[kind]:
		var photo: Dictionary = kept[slot] if slot < kept.size() else {}
		var here: int = at + slot * SIZES[kind]
		if photo != _photo(kind, here):
			for index: int in SIZES[kind]:
				_block.bytes[here + index] = 0
			_block.put(here, 4, EMPTY if photo.is_empty() else FULL)
			if not photo.is_empty():
				_put_photo(photo, kind, here)


func _put_photo(photo: Dictionary, kind: Kind, at: int) -> void:
	var mon_at: int = at + MON_AT[kind]
	_block.fields(photo["mon"], MON, mon_at)
	_block.text(photo["mon"], "nickname", mon_at + NICKNAME[0], NICKNAME[1])
	_block.text(photo, "trainer", mon_at + TRAINER[0], TRAINER[1])
	_block.fields(photo, PLACE, mon_at)
	_block.put(mon_at + DEPTH_AT, 1, int(photo["depth"]) & 0xFF)
	_block.put(at + BACKDROP_AT[kind], 1, int(photo["backdrop"]))
	var worn: Array = photo["worn"]
	var count: int = mini(worn.size(), WORN[kind])
	_block.put(at + FLAGS_AT[kind], 4, (1 << count) - 1)
	for slot: int in count:
		var piece: Dictionary = worn[slot]
		for part: int in PIECE_SIZE:
			_block.put(at + WORN_AT[kind] + slot * PIECE_SIZE + part, 1, int(piece[["id", "x", "y", "depth"][part]]) & 0xFF)
	if kind == Kind.CONTEST:
		_block.put(at + RANK_AT, 4, int(photo["rank"]))
		return
	_block.put(at + LANGUAGE_AT, 1, ENGLISH)
	if photo.has("title"):
		for word: int in TITLE_WORDS:
			_block.put(at + TITLE_AT + word * 2, 2, int(photo["title"]) if word == 0 else Gen4Words.NONE)


func _peek(at: int, size: int) -> int:
	return _block.peek(at, size)


# --- The Fashion Case ------------------------------------------------------------------------------------------

func _accessories(extra: Dictionary) -> void: ## `{number: count}`
	var held: Dictionary = extra.get("accessories", {})
	for id: int in ACCESSORIES:
		var single: bool = id >= COMMON
		var at: int = _at + CASE_AT + (SINGLE_AT + (id - COMMON) / 8 if single else id / 2)
		var shift: int = (id - COMMON) % 8 if single else id % 2 * 4
		var mask: int = 1 if single else 0xF
		var byte: int = _peek(at, 1)
		if _block.writing:
			_block.put(at, 1, byte & ~(mask << shift) | (int(held.get(id, 0)) & mask) << shift)
		elif byte >> shift & mask:
			held[id] = byte >> shift & mask
	if not _block.writing and not held.is_empty():
		extra["accessories"] = held


func _backdrops(extra: Dictionary) -> void: ## `{number: place among them}`
	var held: Dictionary = extra.get("backdrops", {})
	for id: int in BACKDROPS:
		var at: int = _at + CASE_AT + BACKDROPS_AT + id
		if _block.writing:
			_block.put(at, 1, int(held.get(id, BACKDROPS)))
		elif _peek(at, 1) < BACKDROPS:
			held[id] = _peek(at, 1)
	if not _block.writing and not held.is_empty():
		extra["backdrops"] = held
