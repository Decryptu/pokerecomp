class_name Gen4SramMons
extends RefCounted
## The party and the PC boxes of a cartridge save. A Pokémon the row has not changed keeps its bytes.

const COUNT_AT: int = 4
const PARTY_AT: int = 8
const APRIJUICE_AT: int = 0x590 ## HeartGold's five bytes for each of the party.
const APRIJUICE: int = 5
const BOXES: int = 18
const SLOTS: int = 30
const STORES: Dictionary = { ## `PCBoxes`: the first box, from one to the next, and what is beside them.
	&"diamond": {"boxes": 4, "stride": 0xFF0, "current": 0, "names": 0x11EE4, "wallpapers": 0x121B4, "unlocked": 0x121C6},
	&"platinum": {"boxes": 4, "stride": 0xFF0, "current": 0, "names": 0x11EE4, "wallpapers": 0x121B4, "unlocked": 0x121C6},
	&"heartgold": {"boxes": 0, "stride": 0x1000, "current": 0x12000, "names": 0x12008, "wallpapers": 0x122D8, "unlocked": 0x122EA},
}
const MODIFIED_AT: int = 0x12004 ## HeartGold's `boxModifiedFlag`: its next save writes only these boxes over the older copy.
const NAME_BYTES: int = 40
const NAME_LENGTH: int = 9
const DAMAGED: String = "a Pokémon in the cartridge save is damaged"

var _data: GameData
var _family: StringName
var _writing: bool
var _nothing := PackedByteArray()


func _init(data: GameData, family: StringName, writing: bool) -> void:
	_data = data
	_family = family
	_writing = writing
	_nothing.resize(_party_size())
	Gen4MonCodec.crypt(_nothing, Gen4MonCodec.BLOCKS_AT, Gen4MonCodec.BOX_SIZE, 0)
	Gen4MonCodec.crypt(_nothing, Gen4MonCodec.BOX_SIZE, _nothing.size(), 0)


func _party_size() -> int:
	return Gen4MonCodec.PARTY_SIZE


func _decoded(bytes: PackedByteArray) -> Dictionary:
	return Gen4MonCodec.decode(_data, bytes)


func _encoded(mon: Dictionary, boxed_up: bool) -> PackedByteArray:
	return Gen4MonCodec.encode(_data, mon, boxed_up)


func party(block: Gen4SramBlock, at: int, row: Dictionary) -> String: ## What stands in the way, or nothing.
	var mons: Array = row.get_or_add("party", [])
	var count: int = mons.size() if _writing else block.peek(at + COUNT_AT, 4)
	var size: int = _party_size()
	if count > Gen4State.MOST_PARTY:
		return "the cartridge's party holds more than six Pokémon"
	for slot: int in Gen4State.MOST_PARTY if _writing else count:
		var here: int = at + PARTY_AT + slot * size
		if not _writing:
			mons.append(_read(block, here, size))
			if mons[slot] == null or (mons[slot] as Dictionary).is_empty():
				return DAMAGED
		else:
			_put(block, here, size, mons[slot] if slot < count else {})
		if _family == &"heartgold":
			_aprijuice(block, at + APRIJUICE_AT + slot * APRIJUICE, mons[slot] if slot < count else {})
	if _writing:
		block.put(at + COUNT_AT, 4, count)
	return ""


func _aprijuice(block: Gen4SramBlock, at: int, mon: Dictionary) -> void: ## What a juice does to each flavour's strength, signed.
	var changed: Array = mon.get("aprijuice", [])
	for flavour: int in APRIJUICE:
		if _writing:
			block.put(at + flavour, 1, int(changed[flavour]) if flavour < changed.size() else 0)
		else:
			changed.append(block.bytes.decode_s8(at + flavour))
	if not _writing and changed != [0, 0, 0, 0, 0]:
		mon["aprijuice"] = changed


func boxes(block: Gen4SramBlock, row: Dictionary, extra: Dictionary) -> String:
	var store: Dictionary = STORES[_family]
	for number: int in BOXES:
		var refusal: String = box(block, int(store["boxes"]) + number * int(store["stride"]), row, number)
		if refusal != "":
			return refusal
	_beside(block, extra.get_or_add("storage", {}), store)
	if _writing and _family == &"heartgold":
		block.put(MODIFIED_AT, 4, (1 << BOXES) - 1)
	return ""


func box(block: Gen4SramBlock, at: int, row: Dictionary, number: int) -> String:
	var all: Array = row.get_or_add("boxes", [])
	var mons: Array = all[number] if number < all.size() else []
	for slot: int in SLOTS:
		var here: int = at + slot * Gen4MonCodec.BOX_SIZE
		if _writing:
			_put(block, here, Gen4MonCodec.BOX_SIZE, mons[slot] if slot < mons.size() else {})
			continue
		var mon: Variant = _read(block, here, Gen4MonCodec.BOX_SIZE)
		if mon == null:
			return DAMAGED
		mons.append(mon)
	if not _writing:
		all.append(mons)
	return ""


func boxed(block: Gen4SramBlock, at: int, size: int = Gen4MonCodec.BOX_SIZE) -> Variant: ## As [method _read], for one that is neither in the party nor in a box.
	return _read(block, at, size)


func put_boxed(block: Gen4SramBlock, at: int, mon: Dictionary, size: int = Gen4MonCodec.BOX_SIZE) -> void:
	_put(block, at, size, mon)


func _beside(block: Gen4SramBlock, storage: Dictionary, store: Dictionary) -> void: ## `{current, names, wallpapers, unlocked}`
	block.fields(storage, {"current": [store["current"], 4], "unlocked": [store["unlocked"], 1]}, 0)
	block.numbers(storage, "wallpapers", store["wallpapers"], BOXES)
	var names: Array = storage.get_or_add("names", [])
	for box: int in BOXES:
		var row: Dictionary = {"name": names[box]} if box < names.size() else {}
		block.text(row, "name", int(store["names"]) + box * NAME_BYTES, NAME_LENGTH)
		if not _writing:
			names.append(row["name"])


func _read(block: Gen4SramBlock, at: int, size: int) -> Variant: ## A record, `{}` where nobody is, null for a broken one.
	var bytes: PackedByteArray = block.bytes.slice(at, at + size)
	if bytes == _nothing.slice(0, size) or bytes.count(0) == size:
		return {}
	var mon: Dictionary = _decoded(bytes)
	if not mon.is_empty():
		return mon
	Gen4MonCodec.crypt(bytes, Gen4MonCodec.BLOCKS_AT, Gen4MonCodec.BOX_SIZE, bytes.decode_u16(6))
	return {} if Gen4MonCodec.checksum(bytes) == bytes.decode_u16(6) else null


func _put(block: Gen4SramBlock, at: int, size: int, mon: Dictionary) -> void:
	var kept: Dictionary = mon.duplicate()
	kept.erase("aprijuice")
	if _read(block, at, size) == kept:
		return
	var bytes: PackedByteArray = _nothing.slice(0, size) if mon.is_empty() else _encoded(mon, size == Gen4MonCodec.BOX_SIZE)
	for index: int in size:
		block.bytes[at + index] = bytes[index]
