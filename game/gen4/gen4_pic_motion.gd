class_name Gen4PicMotion
extends RefCounted

## What a Pokémon's front picture does as it is shown: the change between its two frames
## (`TickPokemonSpriteAnim`) and the script that shakes, stretches or tints it (`pokemon_anim.c`).

const SPECIES_DATA: Dictionary = {&"diamond": &"pokeanm", &"platinum": &"poke_data", &"heartgold": &"a/1/8/0"}
const SPECIES_ROW: int = 89 ## Two faces of 43 bytes, then where the shadow is.
const DIAMOND_ROW: int = 28 ## Script and delay for each of four uses, then the frames, which neither move nor wait for a cry.
const SCRIPTS: StringName = &"poke_anm"
const FACE_ROW: int = 43
const NATURES: StringName = &"nature_motions" ## Diamond's back pictures move by their nature.
const MOST_FRAMES: int = 10
const MOST_COMMANDS: int = 256
const COMMANDS: Array[StringName] = [
	&"_end", &"_wait_frame", &"_restore", &"_set_if", &"_set_var", &"_copy", &"_add", &"_multiply", &"_subtract", &"_divide", &"_modulo",
	&"_loop", &"_loop_end", &"_set_attribute", &"_add_attribute", &"_update_attribute", &"_sine", &"_cosine", &"_set_translation", &"_add_translation",
	&"_update_now", &"_move", &"_shape", &"_set_offset", &"_wait_change", &"_set_settle", &"_curve", &"_curve_even", &"_linear", &"_linear_even",
	&"_linear_bounded", &"_set_delay", &"_fade", &"_wait_fade",
]
enum Now { X, Y, OFFSET_X, OFFSET_Y, SCALE_X, SCALE_Y, TURN }
const FIRST_NOW: int = 8 ## `ANIM_TRANSLATE_X`.
const FIRST_CHANGED: int = 33 ## `TRANSFORM_TYPE_OFFSET_X` is 35 and stands for [constant Now.OFFSET_X].
const VARIABLES: Array[int] = [19, 21] ## `ANIM_READ_TYPE_VAR` and its twin: an operand names a variable.
const ADD_TO: int = 23 ## `ANIM_ATTRIBUTE_ADD`.
const PIVOT_X: int = 10 ## `MON_SPRITE_X_PIVOT`, the one attribute scripts set by themselves.
const LESS: int = 15
const EQUAL: int = 17
const CHANGE_ADD: int = 25 ## `TRANSFORM_CALC_*`.
const CHANGE_INCREMENT: int = 26
const SETTLE_SHRUNK: int = 27 ## `Y_NORMALIZATION_*`: feet stay on the ground when the picture shrinks, or always.
const SETTLE_OFF: int = 28
const SINE: int = 30
const WHOLE: int = 0x100 ## A scale of one.

var cry_delay: int = 0 ## Steps before the cry, for whoever plays it.
var sprite: Gen4Sprite
var finished: bool: ## Both the script and the change of frames, either of which may last longer.
	get:
		return _ended and _frames.is_empty()
var _ended: bool = false ## The script.
var _home := Vector2.ZERO
var _frames: Array[Vector3i] = [] ## Frame, steps, pixels to the side; a frame below -1 goes back to one before it.
var _frame: int = 0
var _frame_left: int = 0
var _loops: Array[int] = []
var _slips: bool = false ## Past a loop's end Diamond moves its pointer and not the number it points to, and shows the first frame once more.
var _side: int = 0
var _script := PackedInt32Array()
var _delay: int = 0
var _at: int = 0
var _vars: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
var _now: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var _place := Vector2i.ZERO ## From its home.
var _scale := Vector2i(WHOLE, WHOLE)
var _turn: int = 0
var _pivot: int = 0
var _settle: int = SETTLE_OFF
var _changes: Array[Dictionary] = []
var _waiting: bool = false ## For every change to end.
var _yields: bool = false
var _loop_at: int = 0
var _loop_most: int = 0
var _loop_count: int = 0
var _tint: Dictionary = {} ## `now`, `goal`, `every`, `wait`, `colour`.
var _holds_tint: bool = false
var _took_fade: bool = false
var _colours: PackedByteArray


## [param shown] has the two frames of a picture and a palette of its own, and stands where it rests. [param plain] is its colours when they are mixed with another just then.
func _init(data: GameData, species: int, shown: Gen4Sprite, back: bool = false, nature: int = 0, plain: PackedByteArray = PackedByteArray()) -> void:
	sprite = shown
	_home = shown.position
	_colours = plain if not plain.is_empty() else shown.palette.bytes.duplicate()
	var files: Gen4Files = data.gen4_files()
	var family: StringName = Gen4Layout.family(data.id)
	var size: int = DIAMOND_ROW if family == &"diamond" else SPECIES_ROW
	var row: PackedByteArray = files.member(SPECIES_DATA[family], 0).slice(species * size, species * size + size)
	if row.size() < size:
		_ended = true
		return
	_loops.resize(MOST_FRAMES)
	var used: int = 0
	if family == &"diamond":
		used = (Gen4Tables.of(files, NATURES)[nature] + 1) * 2 if back else 0
		_delay = row[used + 1]
		for index: int in MOST_FRAMES:
			_frames.append(Vector3i(-1, 0, 0) if back else Vector3i(row.decode_s8(8 + index * 2), row[9 + index * 2], 0)) # A back has one picture.
	else:
		row = row.slice(FACE_ROW) if back else row
		cry_delay = row[0]
		_delay = row[2]
		for index: int in MOST_FRAMES:
			_frames.append(Vector3i(row.decode_s8(3 + index * 4), row[4 + index * 4], row.decode_s8(5 + index * 4)))
	_script = files.member(SCRIPTS, row[used if family == &"diamond" else 1]).to_int32_array()
	_slips = family == &"diamond"
	_show_frame(0)


func took_fade() -> bool: ## Whether it has begun one of its own since this was last asked.
	var out: bool = _took_fade
	_took_fade = false
	return out


func hold(steps: int) -> void: ## Its script, not the change of frames.
	_delay += steps


func step() -> void:
	_step_frames()
	if not _ended:
		if _delay > 0:
			_delay -= 1
		else:
			_run()
	_step_tint()
	_apply()


func _show_frame(index: int) -> void:
	if index >= MOST_FRAMES or _frames[index].x == -1:
		_frames.clear()
		_side = 0
		sprite.play(0)
		return
	_frame_left = _frames[index].y
	_side = _frames[index].z
	sprite.play(_frames[index].x) # Pictures have no sequences: a number is a cell.


func _step_frames() -> void:
	if _frames.is_empty():
		return
	if _frame_left > 0:
		_frame_left -= 1
		return
	_frame += 1
	while _frame < MOST_FRAMES and _frames[_frame].x < -1:
		_loops[_frame] += 1
		if _frames[_frame].y == _loops[_frame] or _frames[_frame].y == 0:
			_loops[_frame] = 0
			if _slips:
				_show_frame(0)
				return
			_frame += 1
		else:
			_frame = -_frames[_frame].x - 2
	_show_frame(_frame)


func _apply() -> void:
	var angle: float = (_turn & 0xFFFF) * TAU / 65536.0
	var pivot := Vector2(_pivot, 0)
	sprite.position = _home + Vector2(_place) + pivot + (Vector2(_side, 0) - pivot).rotated(angle)
	sprite.rotation = angle
	sprite.scale = Vector2(_scale) / WHOLE


func _run() -> void: ## `RunPokemonAnimScript`.
	var idle: bool = _changes.is_empty() # Asked before they run: the script goes on in the step after the last one's end.
	for change: Dictionary in _changes.duplicate():
		if int(change["wait"]) == 0:
			_change(change)
		else:
			change["wait"] -= 1
	if idle:
		_waiting = false
	if _waiting:
		_move()
		_shape()
		return
	if _holds_tint and not _tint.is_empty():
		return
	_holds_tint = false
	_yields = false
	var count: int = 0
	while not _ended and not _yields:
		count += 1
		if _at >= _script.size() or count > MOST_COMMANDS:
			_ended = true
			return
		var command: int = _script[_at]
		_at += 1
		call(COMMANDS[command])
		if _waiting:
			_move()
			_shape()
			return


func _next() -> int:
	_at += 1
	return _script[_at - 1]


func _operand(kind: int) -> int:
	return _vars[_next()] if kind in VARIABLES else _next()


func _end() -> void:
	_restore()
	_ended = true


func _wait_frame() -> void:
	_yields = true


func _restore() -> void:
	_place = Vector2i.ZERO
	_scale = Vector2i(WHOLE, WHOLE)
	_turn = 0
	_pivot = 0


func _set_if() -> void:
	var kind: int = _next()
	var left: int = _vars[_next()]
	var right: int = _operand(kind)
	var wanted: int = _next()
	kind = _next()
	var target: int = _next()
	var value: int = _operand(kind)
	if wanted == (EQUAL if left == right else LESS if left < right else LESS + 1):
		_vars[target] = value


func _set_var() -> void:
	var target: int = _next()
	_vars[target] = _next()


func _copy() -> void:
	var target: int = _next()
	_vars[target] = _vars[_next()]


func _pair() -> Vector3i: ## `ReadScript_VarAndIntOrVar`.
	var target: int = _next()
	var kind: int = _next()
	var first: int = _vars[_next()]
	return Vector3i(target, first, _operand(kind))


func _either() -> Vector3i: ## `ReadScript_TwoIntOrVar`.
	var target: int = _next()
	var kinds := Vector2i(_next(), 0)
	kinds.y = _next()
	var first: int = _operand(kinds.x)
	return Vector3i(target, first, _operand(kinds.y))


func _add() -> void:
	var row: Vector3i = _pair()
	_vars[row.x] = row.y + row.z


func _multiply() -> void:
	var row: Vector3i = _pair()
	_vars[row.x] = row.y * row.z


func _subtract() -> void:
	var row: Vector3i = _either()
	_vars[row.x] = row.y - row.z


func _divide() -> void:
	var row: Vector3i = _either()
	_vars[row.x] = row.y / row.z


func _modulo() -> void:
	var row: Vector3i = _either()
	_vars[row.x] = row.y % row.z


func _loop() -> void:
	_loop_most = _next()
	_loop_at = _at
	_loop_count = 0


func _loop_end() -> void:
	_loop_count += 1
	if _loop_count < _loop_most:
		_at = _loop_at


func _set_attribute() -> void:
	_put(_next(), _vars[_next()], false)


func _add_attribute() -> void:
	_put(_next(), _vars[_next()], true)


func _update_attribute() -> void:
	var attribute: int = _next()
	var value: int = _operand(_next())
	_put(attribute, value, _next() == ADD_TO)


func _put(attribute: int, value: int, more: bool) -> void:
	if attribute == PIVOT_X:
		_pivot = value + (_pivot if more else 0)


func _wave(shift: int) -> void: ## `ReadScript_TrigOperands`.
	var target: int = _next()
	var angle: int = _vars[_next()]
	var height: int = _operand(_next())
	angle += _operand(_next())
	_vars[target] = _sine_of(angle % 0x10000 + shift, height)


static func _sine_of(angle: int, height: int) -> int: ## `FX_Whole(FX_SinIdx(angle) * height)`.
	return roundi(sin((angle >> 4 & 0xFFF) * TAU / 4096.0) * 4096.0) * height >> 12


func _sine() -> void:
	_wave(0)


func _cosine() -> void:
	_wave(0x4000)


func _set_translation() -> void:
	var value: int = _vars[_next()]
	_now[_next() - FIRST_NOW] = value


func _add_translation() -> void:
	var value: int = _vars[_next()]
	_now[_next() - FIRST_NOW] += value


func _update_now() -> void: ## `PokemonAnimCmd_UpdateAttribute`.
	var which: int = _next() - FIRST_NOW
	var value: int = _operand(_next())
	_now[which] = value + (_now[which] if _next() == ADD_TO else 0)


func _move() -> void:
	var side: int = _now[Now.X] + _now[Now.OFFSET_X]
	_place = Vector2i(-side if sprite.flip_x else side, _now[Now.Y] + _now[Now.OFFSET_Y])


func _shape() -> void:
	var tall: int = _now[Now.SCALE_Y]
	_scale = Vector2i(WHOLE + _now[Now.SCALE_X], WHOLE + tall)
	_turn = _now[Now.TURN]
	if _settle != SETTLE_OFF and (tall < 0 or _settle != SETTLE_SHRUNK):
		_place.y += -tall / 8


func _set_offset() -> void:
	var value: int = _vars[_next()]
	_now[Now.OFFSET_X if (_next() - FIRST_NOW) % 2 == 0 else Now.OFFSET_Y] = value


func _wait_change() -> void:
	_waiting = true


func _set_settle() -> void:
	_settle = _next()


func _set_delay() -> void:
	_delay = _next()
	_yields = true


func _curve() -> void:
	_start_change(&"_change_curve", 6, 1)


func _curve_even() -> void:
	_start_change(&"_change_curve_even", 6, 1)


func _linear() -> void:
	_start_change(&"_change_linear", 4, 0)


func _linear_even() -> void:
	_start_change(&"_change_linear_even", 3, 0)


func _linear_bounded() -> void:
	_start_change(&"_change_linear_bounded", 4, 0)


func _start_change(how: StringName, operands: int, target_at: int) -> void: ## `ReadScript_TransformFunc`.
	var change: Dictionary = {"how": how, "mode": _next(), "wait": _next(), "with": [], "count": 0, "value": 0}
	for index: int in operands:
		change["with"].append(_next())
	change["target"] = int(change["with"][target_at]) - FIRST_CHANGED
	change["from"] = _now[change["target"]]
	_changes.append(change)
	if int(change["wait"]) == 0:
		_change(change)
	else:
		change["wait"] -= 1


func _change(change: Dictionary) -> void:
	var over: bool = call(change["how"], change, change["with"])
	var target: int = change["target"]
	match int(change["mode"]):
		CHANGE_ADD:
			_now[target] = int(change["from"]) + int(change["value"])
		CHANGE_INCREMENT:
			_now[target] += int(change["value"])
		_:
			_now[target] = change["value"]
	change["count"] += 1
	if over:
		_changes.erase(change)


func _curved(kind: int, angle: int, height: int) -> int: ## `TRANSFORM_CURVE_*`: sine, cosine, then either upside down.
	var value: int = _sine_of((angle & 0xFFFF) + (kind - SINE & 1) * 0x4000, height)
	return value if kind < SINE + 2 else -value


func _change_curve(change: Dictionary, with: Array) -> bool:
	change["value"] = _curved(with[0], int(with[3]) * (int(change["count"]) + 1) + int(with[4]), with[2])
	return int(change["count"]) + 1 >= int(with[5])


func _change_curve_even(change: Dictionary, with: Array) -> bool:
	change["value"] = _curved(with[0], int(with[3]) * (int(change["count"]) + 1) / int(with[5]) + int(with[4]), with[2])
	return int(change["count"]) + 1 >= int(with[5])


func _change_linear(change: Dictionary, with: Array) -> bool:
	change["value"] += int(with[1]) + int(with[2]) * int(change["count"])
	return int(change["count"]) + 1 >= int(with[3])


func _change_linear_even(change: Dictionary, with: Array) -> bool:
	change["value"] = (int(change["count"]) + 1) * int(with[1]) / int(with[2])
	return int(change["count"]) + 1 >= int(with[2])


func _change_linear_bounded(change: Dictionary, with: Array) -> bool:
	var by: int = int(with[1]) + int(with[2]) * int(change["count"])
	var base: int = int(change["from"]) if int(change["mode"]) == CHANGE_ADD else 0
	var value: int = base + int(change["value"]) + by
	var bound: int = with[3]
	var over: bool = value <= bound if by < 0 else value >= bound
	change["value"] = (bound if over else value) - base
	return over


func _fade() -> void: ## `PokemonSprite_StartFade`.
	_took_fade = true
	_tint = {"now": _next(), "goal": _next(), "every": _next(), "wait": 0, "colour": _next()}


func _wait_fade() -> void:
	if not _tint.is_empty():
		_holds_tint = true
		_yields = true


func _step_tint() -> void:
	if _tint.is_empty():
		return
	if int(_tint["wait"]) > 0:
		_tint["wait"] -= 1
		return
	_tint["wait"] = _tint["every"]
	var towards: int = _tint["colour"]
	sprite.palette.blend(0, Gen4Palette.ROW, Color((towards & 31) / 31.0, (towards >> 5 & 31) / 31.0, (towards >> 10 & 31) / 31.0), _tint["now"], _colours)
	if int(_tint["now"]) == int(_tint["goal"]):
		_tint = {}
	else:
		_tint["now"] += signi(int(_tint["goal"]) - int(_tint["now"]))
