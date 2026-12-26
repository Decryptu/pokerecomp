class_name Gen4PoketchCalculator
extends Gen4PoketchApp
## `calculator`: ten symbols and four operations. A result that is the number of a Pokémon already seen makes it cry.

enum Stage { FIRST, OPERATOR, SECOND, RESULT, FAILED }
enum { POINT = 10, MINUS, PLUS, TIMES, DIVIDE, EQUALS, CLEAR, NONE }
const KEYS: Array[Rect2i] = [ ## Tiles.
	Rect2i(4, 18, 8, 4), Rect2i(4, 14, 4, 4), Rect2i(8, 14, 4, 4), Rect2i(12, 14, 4, 4), Rect2i(4, 10, 4, 4), Rect2i(8, 10, 4, 4),
	Rect2i(12, 10, 4, 4), Rect2i(4, 6, 4, 4), Rect2i(8, 6, 4, 4), Rect2i(12, 6, 4, 4), Rect2i(12, 18, 4, 4), Rect2i(20, 10, 4, 4),
	Rect2i(16, 10, 4, 4), Rect2i(16, 14, 4, 4), Rect2i(20, 14, 4, 4), Rect2i(16, 18, 8, 4), Rect2i(16, 6, 8, 4),
]
const SHEET: int = 40 ## Tiles in a row of the picture.
const SIDES: Array[Array] = [[251, 252, 253], [291, 292, 293], [291, 292, 293], [331, 332, 333]] ## Of a pressed key: left, middle and right of each row.
const LAST_ROW: Array[int] = [337, 338, 339] ## In place of the fourth, for the keys at the bottom.
const LAST_KEYS: int = 18
const LABELS: int = 85
const DISPLAY := Vector2i(5, 3)
const DIGITS: int = 165
const BLANK_DIGIT: int = 43
const OPERATOR := Vector2i(3, 3)
const OPERATORS: int = 240
const NO_OPERATOR: int = 41
const UNKNOWN: int = 12 ## The symbol a failure fills the display with.

var _stage: Stage = Stage.FIRST
var _first := Gen4PoketchNumber.new()
var _second := Gen4PoketchNumber.new()
var _result := Gen4PoketchNumber.new()
var _operation: int = NONE
var _after_point: bool = false
var _paper: Gen4Layer
var _released: PackedInt32Array


func open() -> void:
	_paper = paper(16, 17)
	_released = _paper.entries.duplicate()
	for key: Rect2i in KEYS:
		buttons.add(key.position.x * 8, key.position.y * 8, key.end.x * 8 - 1, key.end.y * 8 - 1)


func step() -> void:
	if buttons.pen != Gen4PoketchButtons.Pen.SAME:
		_draw_key(buttons.button, buttons.pen == Gen4PoketchButtons.Pen.DOWN)
		buttons.pen = Gen4PoketchButtons.Pen.SAME
	if buttons.took(Gen4PoketchButtons.Event.TAP):
		_press(buttons.button)


# --- The keys ---------------------------------------------------------------------------------------------------

func _press(key: int) -> void:
	if key == CLEAR:
		_begin_again()
		_write(_first)
		_draw_pair(OPERATOR, NO_OPERATOR)
		return
	match _stage:
		Stage.FIRST: _enter_first(key)
		Stage.OPERATOR: _enter_operator(key)
		Stage.SECOND: _enter_second(key)
		Stage.RESULT: _go_on_from_result(key)
		Stage.FAILED:
			if key <= POINT:
				_start_over(key)


func _begin_again() -> void: ## `ResetCalculatorState`
	_first.clear()
	_second.clear()
	_result.clear()
	_operation = NONE
	_after_point = false
	_stage = Stage.FIRST


func _start_over(key: int) -> void: ## With the point or a digit.
	_begin_again()
	_after_point = key == POINT
	if key != POINT:
		_first.append(key, false)
	_write(_first)


func _choose(operation: int) -> void:
	_operation = operation
	_after_point = false
	_draw_pair(OPERATOR, OPERATORS + (operation - MINUS) * 2)
	_stage = Stage.OPERATOR


func _enter_first(key: int) -> void:
	match key:
		POINT:
			_after_point = true
		EQUALS: # What was typed is gone, though it is still shown.
			_cry_for(_first)
			_first.clear()
		MINUS, PLUS, TIMES, DIVIDE:
			_choose(key)
		_:
			if _first.append(key, _after_point):
				_write(_first)


func _enter_operator(key: int) -> void:
	match key:
		EQUALS:
			_second.copy(_first)
			_finish()
		MINUS, PLUS, TIMES, DIVIDE:
			_choose(key)
		_:
			_second.clear()
			_after_point = key == POINT
			if key != POINT:
				_second.append(key, false)
			_write(_second)
			_stage = Stage.SECOND


func _enter_second(key: int) -> void:
	match key:
		POINT:
			_after_point = true
		EQUALS:
			_finish()
		MINUS, PLUS, TIMES, DIVIDE:
			if not _work_out():
				_fail()
				return
			_first.copy(_result)
			_write(_result)
			_choose(key)
		_:
			if _second.append(key, _after_point):
				_write(_second)


func _go_on_from_result(key: int) -> void:
	match key:
		EQUALS:
			_first.copy(_result)
			_finish()
		MINUS, PLUS, TIMES, DIVIDE:
			_first.copy(_result)
			_choose(key)
		POINT:
			_start_over(key)
		_:
			_first.clear()
			_first.append(key, false)
			_write(_first)
			_stage = Stage.FIRST


func _work_out() -> bool: ## `EvaluateResult`
	match _operation:
		PLUS: _result.add(_first, _second)
		MINUS: _result.subtract(_first, _second)
		TIMES: _result.multiply(_first, _second)
		DIVIDE: _result.divide(_first, _second)
	return _result.fits()


func _finish() -> void:
	if not _work_out():
		_fail()
		return
	_cry_for(_result)
	_write(_result)
	_draw_pair(OPERATOR, NO_OPERATOR)
	_after_point = false
	_stage = Stage.RESULT


func _fail() -> void:
	for place: int in Gen4PoketchNumber.ROOM:
		_draw_pair(DISPLAY + Vector2i(place * 2, 0), DIGITS + UNKNOWN * 2)
	_draw_pair(OPERATOR, NO_OPERATOR)
	_stage = Stage.FAILED


func _cry_for(number: Gen4PoketchNumber) -> void: ## `PlayResultSpeciesCry`: a regional number, or once there is one the national.
	var species: int = number.signed_part()
	if species > 0 and not Gen4PokedexRecords.is_national(state):
		species = _nearby(species)
	if species > 0 and state.dex_seen.has(species):
		cry(species)


func _nearby(number: int) -> int: ## `Pokemon_NationalDexNumber`, 0 for a number of the regional Pokédex nothing has.
	var numbers: PackedByteArray = files.member(&"pokezukan", 0)
	for species: int in range(1, numbers.size() / 2):
		if numbers.decode_u16(species * 2) == number:
			return species
	return 0


# --- The picture ------------------------------------------------------------------------------------------------

func _write(number: Gen4PoketchNumber) -> void: ## One that is too long leaves the display as it was.
	var symbols: PackedInt32Array = number.symbols()
	if symbols.is_empty():
		return
	var blank: int = Gen4PoketchNumber.ROOM - symbols.size()
	for place: int in Gen4PoketchNumber.ROOM:
		_draw_pair(DISPLAY + Vector2i(place * 2, 0), BLANK_DIGIT if place < blank else DIGITS + symbols[place - blank] * 2)


func _draw_pair(at: Vector2i, tile: int) -> void: ## `PoketchTask_UpdateTilemap2x2`
	for y: int in 2:
		for x: int in 2:
			_paper.put_entry(at.x + x, at.y + y, tile + y * SHEET + x)


func _draw_key(key: int, down: bool) -> void:
	var area: Rect2i = KEYS[key]
	if not down:
		_paper.copy_map(_released, _paper.size.x, area, area.position)
		return
	sound(PRESSED)
	for y: int in area.size.y:
		var side: Array = LAST_ROW if y == 3 and area.position.y == LAST_KEYS else SIDES[y]
		for x: int in area.size.x:
			_paper.put_entry(area.position.x + x, area.position.y + y, side[0 if x == 0 else 2 if x == area.size.x - 1 else 1])
	_draw_pair(area.position + Vector2i.ONE, LABELS + key * 2)
