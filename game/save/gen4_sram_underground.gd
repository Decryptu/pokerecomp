class_name Gen4SramUnderground
extends RefCounted
## What a cartridge of Sinnoh keeps of the Underground (`Underground`), as [Gen4Underground] and [Gen4SecretBase]
## name it. What the row has no name for keeps its bytes, and so does the penalty for gifts between consoles.

const PLACE: int = 3 ## Bytes: a square's column and row without their high bits, and those between the two.
const GOOD: int = 3
const BOULDERS_AT: int = 45
const RECORD_AT: int = 80
const RECORD: Array[String] = [ ## `UndergroundRecord`, twenty bits each in a word of its own.
	"score", "people_met", "gifts_given", "flags_stolen", "spheres_dug", "fossils_dug", "others_dug", "traps_hit",
	"traps_triggered", "helped", "gifts_received", "flags_lost", "flags_recovered", "base_moved", "flags_captured",
]
const RECORD_BITS: int = 20
const DOOR: Dictionary = {"x": [140, 2], "z": [142, 2], "way": [144, 1]}
const ACTIVE_AT: int = 145
const COUNTERS: Dictionary = {"seed": [148, 4], "plates": [2060, 4], "steps": [2479, 1]}
const OWNERS: int = 5
const OWNER: Dictionary = {"id": [160, 4], "language": [260, 1], "game": [265, 1]} ## A row for each of these, one after another.
const NAMES_AT: int = 180
const NAME_LENGTH: int = 8
const NEXT_OWNER_AT: int = 270
const SPAWNED := Vector2i(271, 335) ## The things, and where they lie.
const LAID := Vector2i(1292, 1308)
const BURIED := Vector2i(1372, 1672)
const SPOTS_AT: int = 527
const SIZES: Dictionary[int, int] = {3: 1572, 4: 1472} ## Of a buried sphere, by its place in the row: its size and how much it has grown since.
const THINGS: Dictionary = {"goods": [2064, Gen4Underground.PC_SLOTS], "traps": [2264, Gen4Underground.SLOTS], "bag": [2304, Gen4Underground.SLOTS], "treasures": [2344, Gen4Underground.SLOTS]}
const SPHERES := Vector2i(2384, 2424) ## Their types and their sizes.
const SHOWN_AT: int = 2464 ## The place in the PC of each good on display, counted from 1.
const SWITCHES: Dictionary = {"spawn": 0, "mined": 4} ## Half a byte each.
const SWITCHES_AT: int = 2480

var _block: Gen4SramBlock
var _at: int


func _init(block: Gen4SramBlock, at: int) -> void:
	_block = block
	_at = at


func run(extra: Dictionary) -> void:
	var kept: Dictionary = extra.get("underground", {}) if _block.writing else extra.get_or_add("underground", {})
	_block.fields(kept, COUNTERS, _at)
	for name: String in SWITCHES:
		if not _block.writing or kept.has(name):
			_block.switch(kept, name, _at + SWITCHES_AT, SWITCHES[name])
	for name: String in THINGS:
		_each(kept, name, THINGS[name][1], _thing.bind(int(THINGS[name][0])))
	_each(kept, "spheres", Gen4Underground.SLOTS, _sphere)
	_each(kept, "spots", Gen4Underground.MOST_SPOTS, func(index: int, row: Variant) -> Variant: return _place(SPOTS_AT, index, row))
	_each(kept, "spawned", Gen4Underground.MOST_SPAWNED, _placed.bind(SPAWNED))
	_each(kept, "laid", Gen4Underground.MOST_LAID, _placed.bind(LAID))
	_each(kept, "buried", Gen4Underground.MOST_BURIED, _buried)
	_each(kept, "flag_owners", OWNERS, _owner)
	if not _block.writing or kept.has("record"):
		_record(kept.get_or_add("record", {}))
	if not _block.writing or kept.has("base"):
		_base(kept.get_or_add("base", {}))


## A list with a slot of the cartridge for each row. [param move] takes the slot and its row, null for none, and answers
## the row that it reads, null for an empty slot.
func _each(kept: Dictionary, name: String, slots: int, move: Callable) -> void:
	if _block.writing and not kept.has(name):
		return
	var rows: Array = kept.get(name, [])
	for slot: int in slots:
		var row: Variant = move.call(slot, rows[slot] if slot < rows.size() and _block.writing else null)
		if not _block.writing and row != null:
			rows.append(row)
	kept[name] = rows


func _byte(at: int, value: Variant) -> int: ## Written unless it is null while reading.
	if _block.writing:
		_block.put(_at + at, 1, int(value) if value != null else 0)
	return _block.peek(_at + at, 1)


func _thing(slot: int, row: Variant, at: int) -> Variant:
	var thing: int = _byte(at + slot, row)
	return thing if thing != 0 else null


func _sphere(slot: int, row: Variant) -> Variant:
	var type: int = _byte(SPHERES.x + slot, row[0] if row != null else null)
	var size: int = _byte(SPHERES.y + slot, row[1] if row != null else null)
	return [type, size] if type != 0 else null


func _place(at: int, slot: int, row: Variant) -> Variant: ## `CONDENSE_HIGH_BITS`
	var here: int = at + slot * PLACE
	var x: int = int(row[0]) if row != null else 0
	var z: int = int(row[1]) if row != null else 0
	var low: int = _byte(here, x)
	var high: int = _byte(here + 1, x >> 8 | z >> 8 << 4)
	var place: Array = [low | (high & 15) << 8, _byte(here + 2, z) | high >> 4 << 8]
	return place if place != [0, 0] else null


func _placed(slot: int, row: Variant, at: Vector2i) -> Variant:
	var thing: int = _byte(at.x + slot, row[0] if row != null else null)
	var place: Variant = _place(at.y, slot, row.slice(1, 3) if row != null else null)
	return [thing] + (place if place != null else [0, 0]) if thing != 0 else null


func _buried(slot: int, row: Variant) -> Variant:
	var out: Variant = _placed(slot, row, BURIED)
	for part: int in SIZES:
		var size: int = _byte(SIZES[part] + slot, row[part] if row != null else null)
		if out != null:
			out.append(size)
	return out


func _owner(slot: int, row: Variant) -> Variant: ## The last flag taken first. `Underground_GetRegisteredFlagOwnerInfo`
	var index: int = posmod(_block.peek(_at + NEXT_OWNER_AT, 1) - 1 - slot, OWNERS)
	var name_at: int = _at + NAMES_AT + index * NAME_LENGTH * 2
	var owner: Dictionary = row if row != null else {}
	if _block.writing and row == null:
		for letter: int in NAME_LENGTH:
			_block.put(name_at + letter * 2, 2, 0)
	elif _block.peek(name_at, 2) != 0 or _block.writing:
		_block.text(owner, "name", name_at, NAME_LENGTH)
	for part: String in OWNER:
		_block.number(owner, part, _at + int(OWNER[part][0]) + index * int(OWNER[part][1]), OWNER[part][1])
	return owner if owner.has("name") else null


func _record(record: Dictionary) -> void:
	for index: int in RECORD.size():
		_block.bits(record, RECORD[index], _at + RECORD_AT + index * 4, 0, RECORD_BITS, 4)


func _base(base: Dictionary) -> void:
	_block.fields(base, DOOR, _at)
	_block.switch(base, "active", _at + ACTIVE_AT)
	var goods: Array = base.get_or_add("goods", [])
	var boulders: Array = base.get_or_add("boulders", [])
	goods.resize(Gen4SecretBase.MOST_GOODS)
	boulders.resize(Gen4SecretBase.MOST_BOULDERS)
	for index: int in goods.size():
		var good: Variant = goods[index]
		var there: Array = range(GOOD).map(func(part: int) -> int: return _byte(index * GOOD + part, good[(part + 1) % GOOD] if good != null else null))
		var slot: int = _byte(SHOWN_AT + index, int(good[GOOD]) + 1 if good != null else null)
		if not _block.writing and there[2] != 0:
			goods[index] = [there[2], there[0], there[1], slot - 1]
	for index: int in boulders.size():
		var boulder: Variant = boulders[index]
		var there: Array = range(2).map(func(part: int) -> int: return _byte(BOULDERS_AT + index * 2 + part, boulder[part] if boulder != null else null))
		if not _block.writing and there != [0, 0]:
			boulders[index] = there
