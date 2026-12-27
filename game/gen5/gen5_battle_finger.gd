class_name Gen5BattleFinger
extends Gen4BattleFinger

## The finger of Generation 5's lesson (`btlv_finger_cursor.c`): its own file moves it, over the button and then
## down on it, where it stays a moment.

enum Motion { OVER, DOWN }
const FILES := Vector4i(487, 488, 489, 490) ## Characters, colours, cells and animation, in [constant Gen5Arena.ARCHIVE].
const TIMES: int = 2 ## It goes over the button.
const ON_PANEL := Vector2i(7, 16) ## The frame on which it touches, and the ticks it stays then.
const ON_BAG := Vector2i(6, 20)

var _touch: Vector2i
var _times: int = 0
var _left: int = 0


func _init(page: Gen4Page, row: int, touch: Vector2i) -> void:
	super(page, row)
	_touch = touch


func _open(page: Gen4Page, row: int) -> Gen4Cells:
	var sequel: bool = Gen5Layout.family(page.data.id) == Gen5Layout.SECOND
	var files: Array = range(4).map(func(which: int) -> PackedByteArray: return page.files.unpacked(Gen5Arena.ARCHIVE, Gen5Arena.member(sequel, FILES[which])))
	page.bottom.sprite_colours.put(Nds2d.palette(files[1]), row * Gen4Palette.ROW, Gen4Palette.ROW)
	return Gen4Cells.from_bytes(files[0], files[2], files[3])


func show(place: Vector2i) -> void:
	super(place)
	_times = TIMES
	_left = 0
	_sprite.play(Motion.OVER, true)


func busy() -> bool:
	return _sprite.visible


func step() -> void:
	pressed = false
	if not _sprite.visible:
		return
	if _left > 0:
		_left -= 1
		_sprite.visible = _left > 0
	var before: int = _sprite.frame
	_sprite.step()
	if _sprite.sequence == Motion.OVER and _sprite.frame < before:
		_times -= 1
		if _times == 0:
			_sprite.play(Motion.DOWN)
	elif _sprite.sequence == Motion.DOWN and before < _touch.x and _sprite.frame == _touch.x:
		pressed = true
		_left = _touch.y
