class_name Gen4PoketchDowsingMachine
extends Gen4PoketchApp
## `dowsing_machine`: a ring spreads from where the screen is touched. Hidden items near that place show
## themselves, and the ring comes again and again while there is one not far off, until the player moves.

enum Mode { STILL, SPREADING, SHOWING, AGAIN }

const ZONE := Rect2i(24, 24, 176, 144)
const PLAYER := Vector2i(112, 101)
const TILE: int = 11 ## Pixels for a tile of the field.
const VIEW := Rect2i(-7, -7, 15, 14) ## Tiles around the player.
const REACH: Array[int] = [8, 24, 48] ## Pixels from which an item of each kind is found.
const MOST: int = 8
const RING: int = 0 ## Its sequence; those of an item, for each kind, follow.
const TINTS: Dictionary[int, int] = {13: 8, 14: 15} ## Rows of the screen's colours, and the colour of theirs that takes the ink's place there.
const PING: StringName = &"SEQ_SE_DP_POKETCH_009"

var _mode: Mode = Mode.STILL
var _ring: Gen4Sprite
var _signs: Array[Gen4Sprite] = []
var _found: Array[Vector3i] = [] ## Where on the screen, and the kind.
var _near: bool = false ## One is not far off, found or not.


func open() -> void:
	paper(39, 38)
	for row: int in TINTS:
		var own: PackedByteArray = watch.palette()
		own.encode_u32(INK * 4, own.decode_u32(TINTS[row] * 4))
		surface.sprite_colours.put(own, row * Gen4Palette.ROW)
	var look: Gen4Cells = cells(42, 40, 41)
	_ring = add(look, RING, Vector2i.ZERO)
	for index: int in MOST:
		_signs.append(add(look, RING + 1, Vector2i.ZERO, 1))
	_hide()


func _hide() -> void:
	_mode = Mode.STILL
	_ring.visible = false
	for one: Gen4Sprite in _signs:
		one.visible = false


func step() -> void:
	if _mode == Mode.AGAIN:
		_spread()
		return
	if _mode != Mode.STILL and (watch.moved or not watch.calm()):
		_hide()
		return
	var pen: Vector2i = tapped()
	if ZONE.has_point(pen):
		var before: Mode = _mode
		_search(pen)
		if before == Mode.STILL:
			_spread()
		else:
			_hide()
			_mode = Mode.AGAIN
	elif _mode == Mode.SPREADING and _ring.finished():
		_after_ring()
	elif _mode == Mode.SHOWING and _signs[0].finished():
		_ring.play(RING, true)
		_mode = Mode.SPREADING


func _spread() -> void:
	sound(PING)
	_mode = Mode.SPREADING
	_ring.visible = true
	_ring.play(RING, true)


func _after_ring() -> void:
	if _found.is_empty():
		if _near:
			_ring.play(RING, true)
		else:
			_hide()
		return
	_mode = Mode.SHOWING
	for index: int in _found.size():
		_signs[index].visible = true
		_signs[index].position = Vector2(_found[index].x, _found[index].y)
		_signs[index].play(RING + 1 + _found[index].z, true)


func _search(pen: Vector2i) -> void: ## `FindNearbyHiddenItems`
	_ring.position = Vector2(pen)
	_found.clear()
	_near = false
	for item: Vector3i in _hidden():
		var spot: Vector2i = PLAYER + Vector2i(item.x, item.y) * TILE
		var away: float = Vector2(spot - pen).length()
		if away <= REACH[item.z] and _found.size() < MOST:
			_found.append(Vector3i(spot.x, spot.y, item.z))
		_near = _near or away <= REACH[-1]


func _hidden() -> Array[Vector3i]: ## `FieldSystem_GetNearbyHiddenItems`: tiles from the player, and the kind.
	var out: Array[Vector3i] = []
	var field: Gen4Field = watch.field()
	var here: Vector3i = field.player.body.tile
	for row: Dictionary in field.events.signs:
		var away := Vector2i(int(row.x) - here.x, int(row.z) - here.z)
		if row.kind == Gen4Events.SignKind.HIDDEN_ITEM and VIEW.has_point(away) and not state.flag(field.scripts.hidden_item_flag(row.script)):
			out.append(Vector3i(away.x, away.y, clampi(field.scripts.hidden_item(row.script).z, 0, REACH.size() - 1)))
	return out
