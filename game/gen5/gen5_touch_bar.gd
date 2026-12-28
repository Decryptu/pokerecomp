class_name Gen5TouchBar
extends RefCounted

## The round buttons in the bar under Generation 5's screens (`touchbar`): the pen, or the pad's button
## of the same use, plays one's motion, and then it answers.

enum Round { CLOSE, RETURN, DOWN, UP, LEFT, RIGHT, CHECK, NONE = -1 }
const PRESSED: int = 8 ## Sequences from a button to the same one pushed, and to it when it does nothing.
const DEAD: int = 14
const CHECK_DEAD: int = 15
const KEYS: Array[int] = [PokeButton.X, PokeButton.B, PokeButton.DOWN, PokeButton.UP, PokeButton.LEFT, PokeButton.RIGHT, PokeButton.Y]
const SOUNDS: Array[StringName] = [
	&"SEQ_SE_CLOSE1", &"SEQ_SE_CANCEL1", &"SEQ_SE_SELECT1", &"SEQ_SE_SELECT1", &"SEQ_SE_SELECT1", &"SEQ_SE_SELECT1", &"SEQ_SE_SYS_07",
]
const CLOSE_SPOTS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(196, 168), Gen5Layout.SECOND: Vector2i(204, 168)}
const RETURN_SPOT := Vector2i(224, 168)
const CHECK_SPOT := Vector2i(184, 172)
const AREA := Vector2i(24, 24)
const TOP: int = 168

var heard: StringName = &""
var checked: bool = false: ## Whether the page is on the menu of the Y button.
	set(value):
		checked = value
		_show()
var visible: bool = true:
	set(value):
		visible = value
		_show()
var by_pen: bool = false
var low: int = 0: ## Dots that the whole bar is under its place.
	set(value):
		for button: Round in _sprites:
			_sprites[button].position.y += value - low
		low = value
var apart: Array[Round] = [] ## Those that the page itself hears, with [method touched] and [method flash].
var _sprites: Dictionary[Round, Gen4Sprite] = {}
var _looks: Dictionary[Round, Vector3i] = {} ## Sequences as it is, pushed, and doing nothing.
var _areas: Dictionary[Round, Rect2i] = {}
var _keys: Dictionary[Round, int] = {}
var _sounds: Dictionary[Round, StringName] = {}
var _dead: Dictionary[Round, bool] = {}
var pushed: Round = Round.NONE ## The one in motion
var _flashes: Array[Round] = []


func _init(surface: Gen4Surface, data: GameData, row: int, places: Dictionary, priority: int = 0) -> void: ## [param places] has where each [enum Round] is.
	Gen5Common.load_colours(data, surface.sprite_colours, Gen5Common.Icons.TOUCH, row)
	var cells: Gen4Cells = Gen5Common.cells(data, Gen5Common.Icons.TOUCH)
	for button: Round in places:
		var sprite: Gen4Sprite = surface.sprite(cells, button, places[button], priority, 0)
		sprite.row = row
		add(button, sprite, Vector3i(button, button + PRESSED, button + DEAD), AREA.x, KEYS[button], SOUNDS[button])


static func of_menu(surface: Gen4Surface, data: GameData, row: int, priority: int = 0) -> Gen5TouchBar: ## The three buttons of what the field menu opens.
	var places: Dictionary = {Round.CHECK: CHECK_SPOT, Round.CLOSE: CLOSE_SPOTS[Gen5Layout.family(data.id)], Round.RETURN: RETURN_SPOT}
	return Gen5TouchBar.new(surface, data, row, places, priority)


func add(button: Round, sprite: Gen4Sprite, looks: Vector3i, wide: int, key: int, noise: StringName) -> void: ## One more, which can be a number that [enum Round] does not have.
	sprite.speed = Gen4Sprite.SPEED
	sprite.position.y += low
	_sprites[button] = sprite
	_looks[button] = looks
	_areas[button] = Rect2i(Vector2i(int(sprite.position.x), TOP), Vector2i(wide, AREA.y))
	_keys[button] = key
	_sounds[button] = noise
	_show()


func close() -> void:
	for button: Round in _sprites:
		Gen4Talk.drop(_sprites[button])
	_sprites.clear()


func sprite_of(button: Round) -> Gen4Sprite:
	return _sprites[button]


func is_live(button: Round) -> bool:
	return visible and _sprites.has(button) and _sprites[button].visible and not _dead.get(button, false)


func sound_of(button: Round, noise: StringName) -> void:
	_sounds[button] = noise


func cover(button: Round, area: Rect2i) -> void: ## Where the pen finds it, if not on its picture.
	_areas[button] = area


func show(button: Round, on: bool) -> void:
	_sprites[button].visible = on


func enable(button: Round, on: bool) -> void:
	_dead[button] = not on
	_show()


func enable_all(on: bool) -> void:
	for button: Round in _sprites:
		_dead[button] = not on
	_show()


func _show() -> void:
	for button: Round in _sprites:
		var sprite: Gen4Sprite = _sprites[button]
		sprite.modulate.a = 1.0 if visible else 0.0
		if button == Round.CHECK:
			sprite.play(button + int(checked) + (CHECK_DEAD if _dead.get(button, false) else 0))
		elif button != pushed and button not in _flashes:
			sprite.play(_looks[button].z if _dead.get(button, false) else _looks[button].x)


func step(pad: Gen4Pad, keys: bool = true) -> Round: ## The one whose motion has just ended; [constant Round.CHECK] turns at once.
	heard = &""
	_end_flashes()
	if pushed != Round.NONE:
		if not _sprites[pushed].finished():
			return Round.NONE
		var done: Round = pushed
		pushed = Round.NONE
		_show()
		return done
	for button: Round in _sprites:
		var pen: bool = pad.touched_in(_areas[button])
		if button not in apart and is_live(button) and (pen or keys and pad.hit(_keys[button])):
			by_pen = pen
			return push(button)
	return Round.NONE


func push(button: Round) -> Round:
	heard = _sounds[button]
	if button == Round.CHECK:
		checked = not checked
		return button
	pushed = button
	_sprites[button].play(_looks[button].y, true)
	return Round.NONE


func flash(button: Round) -> void: ## One whose motion nothing waits for.
	_flashes = [button]
	_show()
	_sprites[button].play(_looks[button].y, true)


func flashing() -> bool:
	return not _flashes.is_empty()


func _end_flashes() -> void:
	if not _flashes.is_empty() and _sprites[_flashes[0]].finished():
		_flashes.clear()
		_show()


func touched(pad: Gen4Pad, button: Round) -> bool:
	return is_live(button) and pad.touched_in(_areas[button])


func arrow(pad: Gen4Pad, always: bool = false) -> Round: ## Which of two that are [member apart] turns a page; for the pad even one that is dark, if [param always].
	for button: Round in [Round.LEFT, Round.RIGHT] as Array[Round]:
		var left: bool = button == Round.LEFT
		if touched(pad, button) or (always or is_live(button)) and (pad.again(_keys[button]) or pad.again(PokeButton.L if left else PokeButton.R)):
			return button
	return Round.NONE


func pushing() -> bool:
	return pushed != Round.NONE
