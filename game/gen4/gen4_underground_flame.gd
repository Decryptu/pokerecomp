class_name Gen4UndergroundFlame
extends RefCounted
## A flame in the middle of the screen, to be blown out in one long breath (`Traps_ProcessFlame`): whoever stops has
## all of it before them again.

const ARCHIVE: StringName = &"ug_trap"
const FILES: Dictionary[int, Array] = {Gen4UndergroundTraps.Trap.EMBER: [25, 24, 23], Gen4UndergroundTraps.Trap.FIRE: [22, 21, 20]} ## Tiles, cells, sequences.
const COLOURS: int = 19
const AT := Vector2i(128, 84)
const SIZES: Dictionary[int, Array] = {Gen4UndergroundTraps.Trap.EMBER: [0.0, 1.5, 2.0], Gen4UndergroundTraps.Trap.FIRE: [0.0, 0.5, 1.0, 1.5, 2.0]} ## By how much is left of it.
const REMEMBERED: int = 10 ## Frames of breath, which together must be more than this:
const ENOUGH: int = 500
const SHRINKS: int = 10 ## Frames of breath each time.
const BLEND := Vector2i(14, 7)

var _page: Gen4FieldPage
var _glass: Gen4SpriteGlass
var _flame: Gen4Sprite
var _sizes: Array
var _left: int
var _blown: int = 0 ## Frames.
var _breaths := PackedInt32Array()
var _now: int = 0


func _init(page: Gen4FieldPage, trap: int) -> void:
	_page = page
	_sizes = SIZES[trap]
	_left = _sizes.size() - 1
	_breaths.resize(REMEMBERED)
	page.top.sprite_colours.load(page.files, ARCHIVE, COLOURS)
	_glass = Gen4SpriteGlass.new(page.top, 1, BLEND.x, BLEND.y)
	_flame = _glass.add(Gen4Cells.open(page.files, ARCHIVE, FILES[trap][0], FILES[trap][1], FILES[trap][2]), 0, AT)
	_flame.speed = Gen4Sprite.SPEED
	_flame.scale = Vector2.ONE * float(_sizes[_left])


func step(pad: Gen4Pad) -> bool:
	_now = (_now + 1) % REMEMBERED
	_breaths[_now] = Gen4UndergroundTrapShow.breath(pad)
	if Array(_breaths).reduce(func(sum: int, one: int) -> int: return sum + one, 0) > ENOUGH:
		_blown += 1
		_page.sound(&"SEQ_SE_DP_UG_024")
		if _blown % SHRINKS == SHRINKS - 1:
			_left -= 1
	else:
		_blown = 0
		_left = _sizes.size() - 1
	if _left == 0:
		return true
	_flame.scale = Vector2.ONE * float(_sizes[_left])
	_flame.play(int(_blown > 0))
	_glass.step()
	return false


func clear() -> void:
	_glass.free()
