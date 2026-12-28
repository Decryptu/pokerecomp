class_name Gen5FieldPuzzleTrains
extends Gen5FieldPuzzle
## Trains over the Tubeline Bridge: each follows its path, is heard as a voice of the song, and lets some time pass before the next (`sound_obj.c`).

const SILENT: int = -1

var _rows: Array[Array] = [[3, 5, 1, 8], [4, 6, 2, 9]] ## Files with its path, its waits and how it is heard, and the song's voice.
var _paths: Array[NdsCurve] = []
var _waits: Array[int] = []


func enter() -> void:
	lay(_archive())
	for row: Array in _rows:
		_paths.append(NdsCurve.new(field.files.member(_archive(), row[0])))
		_waits.append(0)


func _archive() -> StringName:
	return &"tubeline_bridge"


func step() -> void:
	super()
	for index: int in _rows.size():
		if _waits[index] > 0:
			_waits[index] -= 1
			if _waits[index] == 0:
				_set_off(index)
		else:
			_paths[index].frame += 1
			if _paths[index].over():
				_paths[index].frame = 0
				var waits: PackedByteArray = field.files.member(_archive(), _rows[index][1])
				_waits[index] = waits.decode_s32(0) + field.below(waits.decode_s32(4) - waits.decode_s32(0) + 1)
			_move(index)


func _set_off(index: int) -> void:
	_paths[index].frame = 0
	_move(index)


func _move(index: int) -> void:
	things[index].at = _paths[index].place()
	things[index].turn = Basis.from_euler(_paths[index].turn() * TAU / 360.0, EULER_ORDER_ZYX)
	var row: Array = _rows[index]
	if row[3] != SILENT:
		var heard: PackedByteArray = field.files.member(_archive(), row[2])
		field.put({"kind": "song_place", "track": row[3], "at": things[index].at, "reach": heard.decode_u32(0), "volume": heard.decode_u32(4)})
