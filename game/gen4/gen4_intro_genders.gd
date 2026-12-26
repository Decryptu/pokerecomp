class_name Gen4IntroGenders
extends RefCounted

## The boy and the girl of Oak's speech, each in a frame that glows under the cursor
## (`OakSpeech_GenderSelectHandleInput`, `OakSpeech_BlinkHighlightedGenderFrame`).

const BOTH: int = 2
const NEITHER: int = -1
const ARCHIVE: StringName = &"intro"
const CHARACTERS: Array[int] = [12, 17]
const COLOURS: Array[int] = [16, 21]
const CELLS: Array[int] = [55, 56]
const AT: Array[Vector2i] = [Vector2i(64, 104), Vector2i(192, 104)]
const TOUCH: Array[Rect2i] = [Rect2i(18, 25, 93, 148), Rect2i(144, 25, 95, 148)]
const FRAMES: Array[int] = [12, 14] ## Two colours of the screen each: the frame, and the line around it.
const LINE: int = 7 << 10 | 7 << 5 | 31
const LINE_AWAY: int = 28 << 10 | 28 << 5 | 27
const TURN: float = 10.0 ## Degrees a step.
const GLOW: int = 8

var pressed: bool = false ## Something was done on this step, which is heard.
var _colours: Gen4Palette
var _frame: Color
var _sprites: Array[Gen4Sprite] = []
var _cursor: int = 0
var _by_button: bool = false
var _time: int = 0


func _init(surface: Gen4Surface, data: GameData) -> void: ## The screen's own colours have to be in.
	_colours = surface.colours
	_frame = _colours.colour(FRAMES[0])
	for index: int in 2:
		surface.sprite_colours.load(data.gen4_files(), ARCHIVE, COLOURS[index], index, 1)
		var sprite: Gen4Sprite = surface.sprite(Gen4Cells.open(data.gen4_files(), ARCHIVE, CHARACTERS[index], CELLS[0], CELLS[1]), 0, AT[index], 0, index)
		sprite.row = index
		sprite.visible = false
		_sprites.append(sprite)


func show(which: int) -> void: ## A gender, [constant BOTH] or [constant NEITHER].
	for index: int in 2:
		_sprites[index].visible = which == index or which == BOTH


func begin(at: int) -> void:
	_cursor = at


func step(pad: Gen4Pad) -> int: ## The gender chosen, or [constant Gen4List.NOTHING].
	pressed = false
	if pad.touched:
		for index: int in 2:
			if TOUCH[index].has_point(pad.touch):
				_cursor = index
				return _choose()
	elif not _by_button:
		if [PokeButton.A, PokeButton.LEFT, PokeButton.RIGHT].any(pad.hit):
			_by_button = true
			pressed = true
			_restart()
	else:
		_glow(floori(roundf(sin(deg_to_rad(TURN * _time)) * 4096.0) * GLOW / 4096.0))
		_time += 1
		if pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
			var to: int = 0 if pad.hit(PokeButton.LEFT) else 1
			pressed = to != _cursor
			_cursor = to
		elif pad.hit(PokeButton.A):
			return _choose()
	return Gen4List.NOTHING


func settle() -> void: ## Neither frame glows.
	for index: int in 2:
		_paint(index, 0, LINE_AWAY)


func _choose() -> int:
	pressed = true
	_by_button = false
	_restart()
	return _cursor


func _restart() -> void:
	_time = 0
	_glow(0)


func _glow(by: int) -> void:
	_paint(_cursor, by, LINE)
	_paint(1 - _cursor, 0, LINE_AWAY)


func _paint(index: int, by: int, line: int) -> void:
	var parts: Array = [_frame.r8, _frame.g8, _frame.b8].map(func(part: int) -> int: return clampi((part >> 3) + by, 0, 31))
	for number: int in 2:
		var rgba: int = Nds2d.rgba(line if number == 1 else parts[0] | parts[1] << 5 | parts[2] << 10)
		_colours.set_colour(FRAMES[index] + number, Color8(rgba & 0xFF, rgba >> 8 & 0xFF, rgba >> 16 & 0xFF))
