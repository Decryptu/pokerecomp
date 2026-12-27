class_name Gen5PropSet
extends RefCounted
## The things that stand on the land of an area (`map_build_model.c`): a bundle of `prop_out` or `prop_in` holds their
## models, what kind of thing each is, how it moves and which door belongs to it.

enum Mover { NONE, ALWAYS, ON_DEMAND, BY_HOUR }

const NO_DOOR: int = 0xFFFF
const NO_OFFSET: int = 0xFFFFFFFF
const UNKNOWN: Array[int] = [0x14, 0x15] ## Stands in for one that the bundle does not have, inside and outside.
const MOST_IDS: int = 0x200
const KINDS: Array[int] = [0, 1, 1, 1, 2, 0, 3, 4, 5, 6, 7, 8, 9, 1, 1, 1] ## What a script calls each type: 1 is a door.
const DOOR: int = 1
const BY_HOUR: Array[int] = [0, 1, 2, 3, 3] ## The movement of each part of the day.
const SOUNDS: Dictionary[int, Array] = { ## By type: opening and closing.
	1: [&"SEQ_SE_FLD_20", &"SEQ_SE_FLD_21"], 2: [&"SEQ_SE_FLD_22", &"SEQ_SE_FLD_22"], 5: [&"SEQ_SE_FLD_22", &"SEQ_SE_FLD_22"],
	13: [&"SEQ_SE_FLD_134", &"SEQ_SE_FLD_134"], 14: [&"SEQ_SE_FLD_138", &"SEQ_SE_FLD_139"], 15: [&"SEQ_SE_FLD_22", &"SEQ_SE_FLD_22"],
}
const INFO: int = 16 ## Bytes before the movements' header.
const HEADER: int = 4

var outside: bool = false
var number: int = 0 ## Of the bundle, and of its textures.
var count: int = 0
var _bytes: PackedByteArray
var _index: Dictionary[int, int] = {}
var _lengths: Dictionary[Vector2i, int] = {}


static func of(files: Gen4Files, area: Gen5Area) -> Gen5PropSet:
	var out := Gen5PropSet.new()
	out.outside = area.outside
	var archive: StringName = &"prop_out" if area.outside else &"prop_in"
	out.number = area.props if area.props < files.count(archive) else 0
	out._bytes = files.member(archive, out.number)
	out.count = out._bytes[2] >> 1 if out._bytes.size() > 4 else 0
	for index: int in out.count:
		out._index[out._bytes.decode_u16(out._info(index))] = index
	return out


func textures() -> StringName:
	return &"prop_tex_out" if outside else &"prop_tex_in"


func index_of(id: int) -> int: ## The place of a thing's model here.
	return _index.get(id if id < MOST_IDS else 0, _index.get(UNKNOWN[int(outside)], 0))


func _info(index: int) -> int:
	return _bytes.decode_u32(4 + index * 4)


func type(index: int) -> int:
	return _bytes.decode_u16(_info(index) + 2)


func kind(index: int) -> int:
	return KINDS[type(index)] if type(index) < KINDS.size() else 0


func door(index: int) -> int: ## The place of its door, or -1.
	var id: int = _bytes.decode_u16(_info(index) + 4)
	return index_of(id) if id != NO_DOOR else -1


func door_at(index: int) -> Vector3: ## From the thing itself, in units.
	var at: int = _info(index)
	return Vector3(_bytes.decode_s16(at + 6), _bytes.decode_s16(at + 8), _bytes.decode_s16(at + 10))


func mover(index: int) -> Mover:
	return mini(_bytes[_info(index) + INFO], Mover.BY_HOUR) as Mover


func together(index: int) -> int: ## How many movements play at once.
	return _bytes[_info(index) + INFO + 2]


func movements(index: int) -> int:
	var out: int = 0
	for which: int in 4:
		out += int(_bytes.decode_u32(_info(index) + INFO + HEADER + which * 4) != NO_OFFSET)
	return out


func model(index: int) -> PackedByteArray:
	return _file(_bytes.decode_u32(4 + (count + index) * 4))


func movement(index: int, which: int) -> PackedByteArray:
	var header: int = _info(index) + INFO
	return _file(header + _bytes.decode_u32(header + HEADER + which * 4)) if which < movements(index) else PackedByteArray()


func _file(at: int) -> PackedByteArray: ## A DS file says its own size.
	return _bytes.slice(at, at + _bytes.decode_u32(at + 8))


func length(index: int, which: int) -> int: ## Pictures of a movement.
	var key := Vector2i(index, which)
	if not _lengths.has(key):
		var bytes: PackedByteArray = movement(index, which)
		_lengths[key] = NdsModelAnimation.length(bytes, 0) if not bytes.is_empty() else 0
	return _lengths[key]


## Everything that a block's list puts there, doors included, as `{index, at, turn}`: [param from] is the block's middle, in units.
func lay(land: Gen5Land, from: Vector3) -> Array[Dictionary]: ## `FieldPropSystem_InstantiateProps`
	var out: Array[Dictionary] = []
	for row: Dictionary in land.props:
		var index: int = index_of(row.model)
		out.append({"index": index, "at": from + row.position, "turn": int(row.rotation.y)})
		if count > 0 and door(index) >= 0:
			out.append({"index": door(index), "at": from + row.position + door_at(index), "turn": int(row.rotation.y)})
	return out
