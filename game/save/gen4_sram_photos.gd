class_name Gen4SramPhotos
extends RefCounted
## Cameron's photos on a cartridge of HeartGold or SoulSilver (`PhotoAlbum`, `src/photo_album.c`), as [Gen4Photos] has them.

const FIRST_AT: int = 4
const SIZE: int = 0x84
const FACE_AT: int = 4 ## The player's gender in the lowest bit, and the picture in the album.
const MANY_AT: int = 7 ## Nobody at all in an empty place.
const TRAINER: Array[int] = [8, 8] ## Where it is and how many letters.
const LEAD: Array[int] = [0x18, 12]
const FIELDS: Dictionary = {"ride": [0x30, 1], "map": [0x32, 2], "x": [0x34, 2], "z": [0x36, 2], "weekday": [0x38, 1], "hour": [0x3C, 2], "minute": [0x3E, 2], "someone": [0x44, 2]}
const DATE_AT: Array[int] = [0x3B, 0x3A, 0x39] ## Year, month and day.
const UNSEEN_AT: int = 0x40
const SPARE_AT: int = 0x46
const SPARE: int = 0xFF ## In the cartridge's every spot.
const CAMERA: Dictionary = {0x48: 2731713, 0x4C: 0xEE00, 0x54: 0x230 << 16, 0x58: 150, 0x5C: 900, 0x60: 66816, 0x68: -192512} ## `sCameraParam`, always the same.
const PARTY_AT: int = 0x6C
const PARTY: int = 6
const MON: Dictionary = {"species": [0, 2], "form": [2, 1]} ## `PhotoMon`
const MON_SIZE: int = 4
const LOOKS_AT: int = 3 ## Shiny, and female.

var _block: Gen4SramBlock
var _at: int = 0


func _init(block: Gen4SramBlock, at: int) -> void:
	_block = block
	_at = at + FIRST_AT


func run(extra: Dictionary) -> void:
	if not _block.writing:
		var kept: Array = range(Gen4Photos.MOST).map(func(slot: int) -> Dictionary: return _photo(_at + slot * SIZE))
		extra[Gen4Photos.KEY] = kept.filter(func(photo: Dictionary) -> bool: return not photo.is_empty())
		return
	var photos: Array = extra.get(Gen4Photos.KEY, [])
	for slot: int in Gen4Photos.MOST:
		var here: int = _at + slot * SIZE
		var photo: Dictionary = photos[slot] if slot < photos.size() else {}
		if photo != _photo(here): # One that has not changed keeps every byte.
			_clear(here)
			if not photo.is_empty():
				_put(photo, here)


func _photo(at: int) -> Dictionary:
	var many: int = _block.peek(at + MANY_AT, 1)
	if many == 0:
		return {}
	var face: int = _block.peek(at + FACE_AT, 1)
	var out: Dictionary = {"gender": face & 1, "icon": face >> 1, "trainer": _name(at, TRAINER), "lead": _name(at, LEAD), "date": [], "unseen": [], "party": []}
	for name: String in FIELDS:
		out[name] = _block.peek(at + int(FIELDS[name][0]), FIELDS[name][1])
	for place: int in DATE_AT:
		out["date"].append(_block.peek(at + place, 1))
	for index: int in Gen4Photos.UNSEEN:
		out["unseen"].append(_block.peek(at + UNSEEN_AT + index * 2, 2))
	for slot: int in mini(many, PARTY):
		var here: int = at + PARTY_AT + slot * MON_SIZE
		var looks: int = _block.peek(here + LOOKS_AT, 1)
		out["party"].append({"species": _block.peek(here, 2), "form": _block.peek(here + 2, 1), "shiny": looks & 1 != 0, "gender": looks >> 1 & 1})
	return out


func _name(at: int, area: Array[int]) -> String:
	return Gen4Text.decode(_block.bytes.slice(at + area[0], at + area[0] + area[1] * 2))


func _clear(at: int) -> void: ## `Photo_Init`
	for index: int in SIZE:
		_block.bytes[at + index] = 0
	for area: Array[int] in [TRAINER, LEAD]:
		for letter: int in area[1]:
			_block.put(at + area[0] + letter * 2, 2, Gen4Text.EOS)


func _put(photo: Dictionary, at: int) -> void:
	var party: Array = photo["party"]
	_block.put(at + FACE_AT, 1, int(photo["gender"]) & 1 | int(photo["icon"]) << 1)
	_block.put(at + MANY_AT, 1, party.size())
	_block.text(photo, "trainer", at + TRAINER[0], TRAINER[1])
	_block.text(photo, "lead", at + LEAD[0], LEAD[1])
	_block.fields(photo, FIELDS, at)
	for index: int in DATE_AT.size():
		_block.put(at + DATE_AT[index], 1, int(photo["date"][index]))
	for index: int in Gen4Photos.UNSEEN:
		_block.put(at + UNSEEN_AT + index * 2, 2, int(photo["unseen"][index]))
	_block.put(at + SPARE_AT, 2, SPARE)
	for place: int in CAMERA:
		_block.put(at + place, 4, CAMERA[place])
	for slot: int in mini(party.size(), PARTY):
		var here: int = at + PARTY_AT + slot * MON_SIZE
		_block.fields(party[slot], MON, here)
		_block.put(here + LOOKS_AT, 1, int(party[slot]["shiny"]) | int(party[slot]["gender"]) << 1)
