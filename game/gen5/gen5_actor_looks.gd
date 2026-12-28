class_name Gen5ActorLooks
extends RefCounted
## What each kind of person or thing looks like and how much room it takes: the records of `mm_list`, by its code.

const ROW: int = 28
const FIRST: int = 4
const NOBODY: int = 10 ## Whose record stands in for codes that have none.
const ANY_SEX: int = 2
const STANDS: int = 1 ## An animation.

enum Shape { WIDE = 11, DEEP = 12 }

var _bytes: PackedByteArray
var _at: Dictionary[int, int] = {}


func _init(files: Gen4Files) -> void:
	_bytes = files.member(&"mm_list", 0)
	for at: int in range(FIRST, _bytes.size() - ROW + 1, ROW):
		_at.get_or_add(_bytes.decode_u16(at), at)


func has(code: int) -> bool:
	return _at.has(code)


func size_of(code: int) -> Vector2i: ## In squares, to the east and to the north of where it stands.
	var at: int = _row(code)
	return Vector2i(maxi(1, _bytes[at + Shape.WIDE]), maxi(1, _bytes[at + Shape.DEEP]))


func of(code: int) -> Dictionary:
	var at: int = _row(code)
	return {
		"code": _bytes.decode_u16(at), "kind": _bytes[at + 2], "motion": _bytes[at + 3], "shadow": _bytes[at + 4] != 0, "feet": _bytes[at + 5],
		"mirrored": _bytes[at + 6] != 0, "size": _bytes[at + 7], "sheet": _bytes[at + 8], "animations": _bytes[at + 9], "sex": _bytes[at + 10],
		"aside": Vector3i(_bytes.decode_s8(at + 13), _bytes.decode_s8(at + 14), _bytes.decode_s8(at + 15)),
		"model": _bytes.decode_u16(at + 16), "second": _bytes.decode_u16(at + 18),
		"moves": [_bytes.decode_u16(at + 20), _bytes.decode_u16(at + 22), _bytes.decode_u16(at + 24)],
	}


func _row(code: int) -> int:
	return _at.get(code, FIRST + NOBODY * ROW)


static func of_mon(files: Gen4Files, species: int, form: int, sex: int) -> int: ## The code of a Pokémon that walks about (`GetPokemonFieldOBJCODE`), the first one's for whoever has none.
	var out: int = walking(files, species, form, sex)
	return out if out >= 0 else files.member(&"walking_mons", 0).decode_u16(6)


static func walking(files: Gen4Files, species: int, form: int, sex: int) -> int: ## -1 for whoever has none.
	var rows: PackedInt32Array = files.member(&"walking_mons", 0).to_int32_array()
	for at: int in range(0, rows.size() - 1, 2):
		var for_sex: int = rows[at] >> 16
		if rows[at] & 0xFFFF == species and (for_sex == ANY_SEX or for_sex == sex) and rows[at + 1] & 0xFFFF == form:
			return rows[at + 1] >> 16 & 0xFFFF
	return -1


static func portrait(data: GameData, code: int) -> ImageTexture: ## As they stand looking at one; null for a model.
	var files: Gen4Files = data.gen4_files()
	var record: Dictionary = Gen5ActorLooks.new(files).of(code)
	if record.kind != Gen5MapViewSheet.Kind.CARD:
		return null
	var pictures: NdsTexture = NdsTexture.open(files.member(&"mmodel", record.model))
	var face: int = Gen5ActorMotions.new(files, data.id).of(record.animations)[STANDS][0] & Gen5ActorMotions.FACE
	return ImageTexture.create_from_image(pictures.image(pictures.by_place()[face], 0))
