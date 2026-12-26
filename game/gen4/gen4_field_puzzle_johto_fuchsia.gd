class_name Gen4FieldPuzzleJohtoFuchsia
extends Gen4FieldPuzzleJohto
## Fuchsia Gym's invisible walls (`fuchsia.c`): one that somebody walks against is seen for a moment.

const MODELS: StringName = &"a/2/4/6" ## Twelve pieces of wall, then their four kinds of animation, twelve each.
const PIECES: int = 12
const KINDS: int = 4
const ROW: int = 20 ## Of `table/invisible_walls`: the square, the piece, where its middle is, and up to six walls it hides.
const MOST: int = 3 ## Seen at a time.

var _seen: Array[Dictionary] = [{}, {}, {}] ## `{wall, until}`: up to which frame.
var _next: int = 0


func bumps(x: int, z: int) -> bool: ## `FuchsiaGymmick_CheckCollision`
	var walls: PackedByteArray = Gen4Tables.of(field.files, &"invisible_walls")
	for wall: int in walls.size() / ROW:
		if walls.decode_s32(wall * ROW) == x and walls.decode_s32(wall * ROW + 4) == z:
			_show(wall, walls.slice(wall * ROW, wall * ROW + ROW))
			return true
	return false


func _stands(slot: int) -> bool:
	return not _seen[slot].is_empty() and field.frame < int(_seen[slot].until)


func _show(wall: int, row: PackedByteArray) -> void:
	for slot: int in MOST:
		if _stands(slot) and _seen[slot].wall == wall:
			return
	if not _stands(_next):
		for index: int in range(12, 18):
			_hide(row.decode_s8(index))
		_begin(wall, row)
	field.sound(&"SEQ_SE_GS_TOUMEINAKABEHIT")


func _hide(wall: int) -> void:
	for slot: int in MOST:
		if wall >= 0 and _stands(slot) and _seen[slot].wall == wall:
			_seen[slot] = {}
			field.put({"kind": "model_remove", "tag": PROP + slot})


func _begin(wall: int, row: PackedByteArray) -> void:
	var piece: int = row.decode_u16(8)
	var animations := PackedInt32Array()
	for kind: int in KINDS:
		animations.append(PIECES * (kind + 1) + piece)
	var square := Vector2i(row.decode_s32(0) + row.decode_s8(10), row.decode_s32(4) + row.decode_s8(11))
	_seen[_next] = {"wall": wall, "until": field.frame + Gen4MapViewModels.length(field.files, MODELS, animations)}
	var at := Vector3(square.x * 16.0 + 8.0, spot(field.player.body.position).y, square.y * 16.0 + 8.0)
	field.put({"kind": "model_add", "tag": PROP + _next, "archive": MODELS, "model": piece, "animations": animations, "at": at})
	_next = (_next + 1) % MOST
