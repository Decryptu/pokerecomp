class_name Gen5EntreeGlow
extends RefCounted
## `MonolithTool_UpdatePanel`: the three colours around what the cursor is on come and go, and flash twice once it is chosen.

enum Mode { STILL, PULSE, FLASH }
const COUNT: int = 3
const FULL: int = 0x1000
const PACE: int = 0x80 ## Of [constant FULL], each vertical blank.
const FLASH: int = 4 ## Vertical blanks lit, and as many not.
const FLASHES: int = 2

var mode: Mode = Mode.STILL: set = _set_mode
var _palette: Gen4Palette
var _own: PackedByteArray
var _first: int
var _blank: int = 0
var _level: int = 0
var _falling: bool = false


func _init(palette: Gen4Palette, first: int) -> void: ## They go towards those one row below [param first].
	_palette = palette
	_first = first
	_own = palette.bytes.duplicate()


func _set_mode(value: Mode) -> void:
	mode = value
	_blank = 0
	_level = 0
	_falling = false
	_light(0)


func step() -> void:
	for blank: int in Gen5StoryPage.FRAMES:
		if mode == Mode.PULSE:
			_pulse()
		elif mode == Mode.FLASH:
			_flash()


func _pulse() -> void:
	_level += -PACE if _falling else PACE
	if _level <= 0 or _level >= FULL + 0x100:
		_level = 0x100 if _falling else FULL
		_falling = not _falling
	_light(_level >> 8)


func _flash() -> void:
	if _blank % FLASH == 0:
		_light(0 if _blank / FLASH % 2 == 1 else 16)
	_blank += 1
	if _blank > FLASH * (FLASHES * 2 - 1):
		mode = Mode.STILL


func _light(sixteenths: int) -> void:
	for index: int in COUNT:
		var at: int = (_first + Gen4Palette.ROW + index) * 4
		_palette.blend(_first + index, 1, Color8(_own[at], _own[at + 1], _own[at + 2]), sixteenths, _own)
