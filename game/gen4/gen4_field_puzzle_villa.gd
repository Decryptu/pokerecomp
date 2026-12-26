class_name Gen4FieldPuzzleVilla
extends Gen4FieldPuzzle
## The player's villa by the Resort Area (`villa_furniture.c`): each piece they own stands in its place, is in the way
## and says what it is. A plant stands in four places, and what hangs or lies on something else blocks nobody.

const PIECES: int = 23
const PIECE: int = 24 ## Bytes: what it is, whether it blocks, its place, then the squares it takes.
const MODELS: int = 559 ## In `build_model`, by piece.
const SCRIPTS: int = 21
const TV: int = 5
const TV_SCRIPT: int = 10100 ## `SCRIPT_ID_OFFSET_TV_BROADCAST`
const TAG: int = 1

var _table: PackedByteArray


func enter() -> void:
	_table = Gen4Tables.of(field.data.gen4_files(), &"villa_furniture")
	for index: int in PIECES:
		if _owned(index):
			field.props.add(TAG + index, MODELS + _kind(index), _place(index))


func stops(x: int, z: int, _height: int) -> int:
	return SHUT if _at(Vector2i(x, z), false) >= 0 else UNSAID


func look() -> int: ## `FieldSystem_TrySetVillaFurnitureScript`
	var body: Gen4Object = field.player.body
	var to: Vector3i = body.ahead(body.facing)
	var index: int = _at(Vector2i(to.x, to.z), body.facing != Gen4Object.Way.NORTH)
	if index < 0:
		return Gen4FieldFeatures.NO_SCRIPT
	return TV_SCRIPT if _kind(index) == TV else SCRIPTS + _kind(index)


## The first piece that takes that square, or -1; a television has nothing to show those at its sides.
func _at(square: Vector2i, aside: bool) -> int:
	for index: int in PIECES:
		if _table.decode_u16(index * PIECE + 2) != 0 and _owned(index) and _squares(index).has_point(square) and not (aside and _kind(index) == TV):
			return index
	return -1


func _kind(index: int) -> int:
	return _table.decode_u16(index * PIECE)


func _owned(index: int) -> bool:
	return field.state.flag(Gen4FieldFlags.VILLA_FURNITURE + _kind(index))


func _place(index: int) -> Vector3:
	var at: int = index * PIECE + 4
	return Vector3(_table.decode_s32(at), _table.decode_s32(at + 4), _table.decode_s32(at + 8)) / Gen4Object.UNIT


func _squares(index: int) -> Rect2i:
	var at: int = index * PIECE + 16
	var first := Vector2i(_table.decode_s16(at), _table.decode_s16(at + 2))
	return Rect2i(first, Vector2i(_table.decode_s16(at + 4), _table.decode_s16(at + 6)) - first + Vector2i.ONE)
