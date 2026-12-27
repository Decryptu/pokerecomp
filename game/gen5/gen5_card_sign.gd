class_name Gen5CardSign
extends RefCounted
## The signature on the back of the trainer card: the pen, the rubber, and its two halves shown in turn.

enum Half { LEFT, RIGHT, NONE = -1 }
const PAPER := Rect2i(4, 11, 24, 8)
const SIZE := Vector2i(192, 64)
const HALF: int = 96
const INK: int = 7
const TURN: int = 20 ## Vertical blanks that a half stays.
const NIB: Array[Rect2i] = [Rect2i(1, 0, 2, 4), Rect2i(0, 1, 4, 2)]
const FINE_NIB: Array[Rect2i] = [Rect2i(1, 1, 2, 2)]
const PEN_AT := Vector2i(35, 89)
const FINE_AT := Vector2i(34, 90)
const PLACE := Rect2i(32, 88, 193, 64)
const AROUND := Rect2i(16, 72, 224, 96)
const LARGE_PLACE := Rect2i(32, 24, 192, 128)
const LARGE_AROUND := Rect2i(16, 8, 224, 160)
const NOWHERE := Vector2i(-1, -1)

var half: Half = Half.LEFT ## What the pen wrote on last, which is what is looked at closer.
var rubs: bool = false
var large: bool = false
var blinks: bool = false:
	set(value):
		blinks = value
		_since = 0
		_turn = Half.LEFT
		show()
var window: Gen4Window
var _image: Image
var _turn: Half = Half.LEFT
var _since: int = 0
var _down: bool = false
var _last := NOWHERE


func _init(kept: Dictionary) -> void:
	var bits: PackedByteArray = Marshalls.base64_to_raw(kept.get("signature", ""))
	_image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_R8)
	for at: int in mini(bits.size(), SIZE.x * SIZE.y / 8):
		var corner := Vector2i(at / 8 % (SIZE.x / 8), at / 8 / (SIZE.x / 8)) * Nds2d.TILE
		for x: int in Nds2d.TILE:
			if bits[at] >> x & 1:
				_image.set_pixel(corner.x + x, corner.y + at % 8, Color8(INK, 0, 0))


func packed() -> String:
	return Marshalls.raw_to_base64(Gen4SignaturePage.packed(_image, INK))


func show() -> void:
	if window == null:
		return
	window.fill(0)
	var part := Rect2i(Vector2i.ZERO, SIZE)
	if blinks:
		part = Rect2i(_turn * HALF, 0, HALF, SIZE.y)
	window.pixels.blit_rect(_image, part, Vector2i((SIZE.x - part.size.x) / 2, 0))
	window.touch()


func step(blanks: int) -> void:
	_since += blanks if blinks else 0
	if _since > TURN:
		_since -= TURN + 1
		_turn = 1 - _turn as Half
		show()


func write(pad: Gen4Pad) -> int: ## How many dabs the pen made.
	var at: Vector2i = pad.touch
	if at == Gen4Pad.NO_TOUCH or not (LARGE_AROUND if large else AROUND).has_point(at):
		_down = false
	var place: Rect2i = LARGE_PLACE if large else PLACE
	_down = _down or pad.touched_in(place)
	if blinks or not _down or not place.has_point(at):
		_last = NOWHERE
		return 0
	if large:
		at = Vector2i((at.x - 32 + half * SIZE.x) / 2 + 32, (at.y - 24) / 2 + 88)
	else:
		half = Half.LEFT if at.x < Gen4Surface.SIZE.x / 2 else Half.RIGHT
	at -= FINE_AT if large else PEN_AT
	var path: Array[Vector2i] = Gen4SignaturePage.line(at if _last == NOWHERE else _last, at)
	_last = at
	for spot: Vector2i in path:
		_dab(spot)
	show()
	return path.size()


func _dab(at: Vector2i) -> void:
	var within := Rect2i(half * HALF, 0, HALF, SIZE.y) if large else Rect2i(Vector2i.ZERO, SIZE)
	for part: Rect2i in FINE_NIB if large else NIB:
		_image.fill_rect(Rect2i(part.position + at, part.size).intersection(within), Color8(0 if rubs else INK, 0, 0))
