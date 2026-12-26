class_name Gen4SramExtra
extends RefCounted
## The chunks behind a cartridge's two blocks (`gExtraSaveTable`), each with a footer of its own in both copies: the
## Hall of Fame, written to both at once, and the Battle Hall's longest streaks, written to one of them under a new
## key, which the game's own block keeps to tell the newer. Diamond and Pearl have the Hall of Fame alone.

enum Chunk { HALL_OF_FAME, STREAKS } ## Before the four battles of [Gen4SramRecorder].

const SECTOR: int = 0x1000
const FIRST: Dictionary[StringName, int] = {&"diamond": 32, &"platinum": 32, &"heartgold": 35} ## `SAVE_PAGE_MAX`
const SECTORS: Array[int] = [0, 3, 4, 6, 8, 10]
const SIZES: Array[int] = [0x2AB0, 0xBA0, 0x1D50, 0x1D50, 0x1D50, 0x1D50]
const FOOTER: int = 16
const NO_KEY: int = 0xFFFFFFFF
const KEYS: Dictionary[StringName, Dictionary] = { ## `MiscSaveBlock`: whether there are chunks but the first, the keys, the keys before them, and which copy has the newer.
	&"platinum": {"there": 0x74D, "now": 0x75C, "before": 0x770, "copy": 0x784}, &"heartgold": {"there": 0x29B, "now": 0x2A8, "before": 0x2BC, "copy": 0x2D0},
}
const VICTORIES: int = 30
const VICTORY: int = 364
const VICTOR: int = 60 ## Bytes for each of its team.
const FIELDS: Dictionary = {"species": [0, 2], "level": [2, 1], "form": [3, 1], "personality": [4, 4], "ot_id": [8, 4]}
const NICKNAME: Vector2i = Vector2i(12, 11)
const TRAINER: Vector2i = Vector2i(34, 8)
const MOVES_AT: int = 50
const MOVES: int = 4
const DATE_AT: int = 360
const COUNT_AT: int = 10924 ## Behind the place of the next victory.
const SPECIES: int = 495
const MODES: int = 3
const MOST: int = 9999

var _image: Gen4SramImage
var _misc: Gen4SramBlock
var _at: int
var _family: StringName


func _init(image: Gen4SramImage, block: Gen4SramBlock, misc_at: int, family: StringName) -> void:
	_image = image
	_misc = block
	_at = misc_at
	_family = family


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	if KEYS.has(_family):
		Gen4SramRecorder.new(self, _misc, _at, _family).run(extra)
	if _misc.writing:
		_put_victories(extra.get("hall_of_fame", []))
		_put_streaks((extra.get("frontier", {}) as Dictionary).get("hall_records", {}))
		return
	var victories: Array = _victories() if _cleared(row) else []
	if not victories.is_empty():
		extra["hall_of_fame"] = victories
	var streaks: Dictionary = _streaks()
	if not streaks.is_empty():
		(extra.get_or_add("frontier", {}) as Dictionary)["hall_records"] = streaks


static func _cleared(row: Dictionary) -> bool: ## A new game leaves the Hall of the one before it until its own first victory.
	var flags: PackedByteArray = Marshalls.base64_to_raw(String(row["flags"]))
	return flags[Gen4FieldFlags.CLEARED >> 3] >> (Gen4FieldFlags.CLEARED & 7) & 1 != 0


# --- Chunks ----------------------------------------------------------------------------------------------------

func _place(chunk: int, copy: int) -> int:
	return (FIRST[_family] + SECTORS[chunk]) * SECTOR + copy * Gen4SramImage.COPY


func _load(chunk: int, copy: int) -> PackedByteArray: ## Nothing where its footer does not hold.
	var at: int = _place(chunk, copy)
	var size: int = SIZES[chunk]
	var raw: PackedByteArray = _image.raw.slice(at, at + size + FOOTER)
	var sound: bool = [raw.decode_u32(size), raw.decode_u32(size + 8), raw.decode_u16(size + 12)] == [Gen4SramImage.MAGIC, size, chunk]
	return raw if sound and raw.decode_u16(size + 14) == Gen4SramImage.crc(raw, size + 14) else PackedByteArray()


func _store(chunk: int, copy: int, bytes: PackedByteArray, count: int) -> void:
	var size: int = bytes.size()
	var raw: PackedByteArray = bytes.duplicate()
	raw.resize(size + FOOTER)
	raw.encode_u32(size, Gen4SramImage.MAGIC)
	raw.encode_u32(size + 4, count)
	raw.encode_u32(size + 8, size)
	raw.encode_u16(size + 12, chunk)
	raw.encode_u16(size + 14, Gen4SramImage.crc(raw, size + 14))
	var at: int = _place(chunk, copy)
	_image.raw = _image.raw.slice(0, at) + raw + _image.raw.slice(at + raw.size())


func _newest(chunk: int) -> PackedByteArray: ## `SaveDataExtra_Get`
	var both: Array[PackedByteArray] = [_load(chunk, 0), _load(chunk, 1)]
	if both[0].is_empty() or both[1].is_empty():
		return both[int(both[0].is_empty())]
	var counts: Array = both.map(func(raw: PackedByteArray) -> int: return raw.decode_u32(SIZES[chunk] + 4))
	return both[int(Gen4SramImage._follows(counts[1], counts[0]))]


# --- The Hall of Fame ------------------------------------------------------------------------------------------

func _victories() -> Array: ## As `extra.hall_of_fame` has them, the oldest first.
	var raw: PackedByteArray = _newest(Chunk.HALL_OF_FAME)
	if raw.is_empty():
		return []
	var block := Gen4SramBlock.new(_misc.data, raw, false)
	var next: int = block.peek(COUNT_AT - 4, 4)
	var count: int = block.peek(COUNT_AT, 4)
	var out: Array = []
	for back: int in range(mini(count, VICTORIES), 0, -1):
		var at: int = posmod(next - back, VICTORIES) * VICTORY
		out.append({"number": count - back + 1, "date": [block.peek(at + DATE_AT, 2), block.peek(at + DATE_AT + 2, 1), block.peek(at + DATE_AT + 3, 1)], "team": _team(block, at)})
	return out


func _team(block: Gen4SramBlock, at: int) -> Array:
	var out: Array = []
	for slot: int in Gen4State.MOST_PARTY:
		if block.peek(at + slot * VICTOR, 2) == 0:
			break
		var mon: Dictionary = {"egg": false}
		_victor(block, mon, at + slot * VICTOR)
		out.append(mon)
	return out


func _victor(block: Gen4SramBlock, mon: Dictionary, at: int) -> void:
	block.fields(mon, FIELDS, at)
	block.text(mon, "nickname", at + NICKNAME.x, NICKNAME.y)
	block.text(mon, "ot_name", at + TRAINER.x, TRAINER.y)
	block.numbers(mon, "moves", at + MOVES_AT, MOVES, 2)


func _put_victories(victories: Array) -> void: ## A victory's place follows from its number, both having begun together.
	if victories.is_empty():
		return
	var before: PackedByteArray = _newest(Chunk.HALL_OF_FAME)
	var size: int = SIZES[Chunk.HALL_OF_FAME]
	var bytes: PackedByteArray = before.slice(0, size)
	bytes.resize(size)
	var block := Gen4SramBlock.new(_misc.data, bytes, true)
	var last: int = int(victories[-1]["number"])
	for victory: Dictionary in victories.slice(-VICTORIES):
		var at: int = posmod(int(victory["number"]) - 1, VICTORIES) * VICTORY
		for part: int in 3:
			block.put(at + DATE_AT + [0, 2, 3][part], 2 if part == 0 else 1, int(victory["date"][part]))
		for slot: int in Gen4State.MOST_PARTY:
			if slot < victory["team"].size():
				_put_victor(block, victory["team"][slot], at + slot * VICTOR)
			else:
				_clear(block, at + slot * VICTOR)
	block.put(COUNT_AT - 4, 4, last % VICTORIES)
	block.put(COUNT_AT, 4, mini(last, MOST))
	if before.is_empty() or before.slice(0, size) != block.bytes:
		var count: int = before.decode_u32(size + 4) + 1 if not before.is_empty() else 1
		for copy: int in Gen4SramImage.COPIES:
			_store(Chunk.HALL_OF_FAME, copy, block.bytes, count)


func _put_victor(block: Gen4SramBlock, mon: Dictionary, at: int) -> void:
	if block.peek(at, 2) != int(mon["species"]) or block.peek(at + 4, 4) != int(mon["personality"]):
		_clear(block, at)
	var known: Array = mon["moves"].map(func(move: Variant) -> int: return int(move) if int(move) < Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER else 0)
	_victor(block, mon.merged({"moves": known + [0, 0, 0, 0].slice(known.size())}, true), at)


func _clear(block: Gen4SramBlock, at: int) -> void:
	for index: int in VICTOR:
		block.bytes[at + index] = 0


# --- The Battle Hall's streaks ---------------------------------------------------------------------------------

func _key(name: String, chunk: int = Chunk.STREAKS) -> int:
	return _at + int(KEYS[_family][name]) + (chunk - 1) * (4 if name in ["now", "before"] else 1)


func _begun() -> bool: ## `MiscSaveBlock_InitFlag`
	return KEYS.has(_family) and _misc.peek(_key("there"), 1) & 1 != 0


func current(chunk: int) -> PackedByteArray: ## `SaveDataExtra_Mirror`: the copy with the key of this save, else the one with the key before it.
	if not _begun():
		return PackedByteArray()
	var newer: int = _misc.peek(_key("copy", chunk), 1) & 1
	for row: Array in [[newer, "now"], [1 - newer, "before"]]:
		var raw: PackedByteArray = _load(chunk, row[0])
		if not raw.is_empty() and raw.decode_u32(0) == _misc.peek(_key(row[1], chunk), 4):
			return raw
	return PackedByteArray()


func forget(chunk: int) -> void:
	for name: String in ["now", "before"]:
		_misc.put(_key(name, chunk), 4, NO_KEY)


func _streaks() -> Dictionary: ## `{mode: {species: longest streak}}`
	var out: Dictionary = {}
	var raw: PackedByteArray = current(Chunk.STREAKS)
	if raw.is_empty():
		return out
	for mode: int in MODES:
		for species: int in range(1, SPECIES):
			var streak: int = raw.decode_u16(_streak_at(mode, species))
			if streak > 0:
				(out.get_or_add(mode, {}) as Dictionary)[species] = streak
	return out


static func _streak_at(mode: int, species: int) -> int:
	return 4 + (mode * SPECIES + species) * 2


func _put_streaks(streaks: Dictionary) -> void: ## `SaveDataExtra_SaveMirror`
	var none: bool = streaks.values().all(func(of: Dictionary) -> bool: return of.is_empty())
	if not KEYS.has(_family) or (none and not _begun()):
		return
	if not _begun():
		_begin()
	var before: PackedByteArray = current(Chunk.STREAKS)
	var bytes: PackedByteArray = before.slice(0, SIZES[Chunk.STREAKS])
	bytes.resize(SIZES[Chunk.STREAKS])
	for mode: int in MODES:
		for species: int in range(1, SPECIES):
			bytes.encode_u16(_streak_at(mode, species), clampi(int((streaks.get(mode, {}) as Dictionary).get(species, 0)), 0, MOST))
	if not before.is_empty() and before.slice(4, SIZES[Chunk.STREAKS]) == bytes.slice(4):
		return
	var old: int = _misc.peek(_key("now"), 4)
	var key: int = _next_key(old)
	var copy: int = 1 - (_misc.peek(_key("copy"), 1) & 1)
	bytes.encode_u32(0, key)
	_store(Chunk.STREAKS, copy, bytes, 1)
	_misc.put(_key("now"), 4, key)
	_misc.put(_key("before"), 4, old)
	_misc.put(_key("copy"), 1, copy)


static func _next_key(key: int) -> int: ## `ARNG_Next`
	key = (key * 1812433253 + 1) & 0xFFFFFFFF
	return key if key != NO_KEY else _next_key(key)


func _begin() -> void: ## `SaveDataExtra_Init`, as the first save in a lobby of the Frontier: blank streaks and battle recordings.
	for chunk: int in range(Chunk.STREAKS, SECTORS.size()):
		var bytes := PackedByteArray()
		bytes.resize(SIZES[chunk])
		bytes.encode_u32(0, NO_KEY)
		for copy: int in Gen4SramImage.COPIES:
			_store(chunk, copy, bytes, 1)
	_misc.put(_key("there"), 1, _misc.peek(_key("there"), 1) | 1)
