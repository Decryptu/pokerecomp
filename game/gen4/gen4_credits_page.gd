class_name Gen4CreditsPage
extends Gen4Page

## The credits of the games of Sinnoh (`end_credits/main.c`): names go up both screens while scenes follow one another
## behind them, each told by its number. The scenes go dark on their own, the names staying lit.

const BANKS: Dictionary = {&"diamond": 493, &"platinum": 548}
const COLOURS: Dictionary = {&"diamond": 66, &"platinum": 85} ## The names', in `ending`.
const ARCHIVE: StringName = &"ending"
const STARTS := Vector2i(-448, -240) ## The first line of dots of the top screen and of the bottom one.
const SEAM: int = 24 ## The top screen's first rows, which let no name in.
const DEPTHS: Dictionary = {&"diamond": 94, &"platinum": 168} ## How far down the bottom screen names are let in.
const FIN_Y: int = 80
const FIN_APART: int = 3 ## Between its letters, though it is centred as if there were nothing.
const PAPER: int = 15
const NORMAL: int = 0
const BLACK: int = 16


class Shade extends Node2D: ## `BrightnessController`, over all but the names.
	var dark: int = BLACK
	var nearer: Array[CanvasItem] = [] ## What is over the names, and goes dark with the rest.
	var _from: int = 0
	var _to: int = 0
	var _steps: int = 0
	var _step: int = 0


	func _init() -> void:
		z_index = Gen4Surface.plane(0, 1)


	func start(from: int, to: int, steps: int) -> void:
		_from = from
		_to = to
		_steps = steps
		_step = 0
		put(from)


	func put(value: int) -> void:
		dark = value
		for item: CanvasItem in nearer:
			item.modulate = Color(Color.WHITE * (1.0 - dark / float(BLACK)), 1.0)
		queue_redraw()


	func done() -> bool:
		return _step >= _steps


	func step() -> void:
		if not done():
			_step += 1
			put(_from + signi(_to - _from) * (absi(_to - _from) * _step / _steps))


	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Gen4Surface.SIZE), Color(Color.BLACK, dark / float(BLACK)))


var state: Gen4State
var pad := Gen4Pad.new() ## This step's.
var frames: int = 0 ## Steps since the credits began, by which the scenes know their end.
var skip_steps: int = 6 ## Of the fade once START is pressed.
var _again: bool ## Whether the games were won before, so that START ends the credits.
var _scene: int = 0
var _begun: bool = false
var _skipped: bool = false
var _lines: Gen4CreditsRoll.Lines
var _rolls: Array[Gen4CreditsRoll] = []
var _shades: Array[Shade] = [Shade.new(), Shade.new()]


func _init(game_data: GameData, game_state: Gen4State, again: bool) -> void:
	super(game_data)
	state = game_state
	_again = again
	var family: StringName = Gen4Layout.family(data.id)
	_lines = Gen4CreditsRoll.Lines.new(files.member(&"table/ending_strings"), data.gen4_text(BANKS[family]), Gen4Font.of(data), Nds2d.palette(files.unpacked(ARCHIVE, COLOURS[family])))
	var size: Vector2i = Gen4Surface.SIZE
	_rolls = [
		Gen4CreditsRoll.new(_lines, STARTS.x, Rect2i(0, SEAM, size.x, size.y - SEAM)),
		Gen4CreditsRoll.new(_lines, STARTS.y, Rect2i(0, 0, size.x, DEPTHS[family])),
	]
	for index: int in 2:
		var screen: Gen4Surface = [top, bottom][index]
		screen.add_child(_rolls[index])
		screen.add_child(_shades[index])
	sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.ENDING, "id": &"SEQ_BLD_ENDING"})


func _last_scene() -> int:
	return 0


func _begin_scene(_number: int) -> void:
	pass


func _run_scene(_number: int) -> bool: ## Whether it is over.
	return true


func _end_scene(_number: int) -> void:
	pass


func step(now: Gen4Pad) -> void:
	pad = now
	for roll: Gen4CreditsRoll in _rolls:
		roll.step()
	if _again and not _skipped and _scene < _last_scene() and pad.hit(PokeButton.START):
		_skipped = true
		fade(0, DARK, skip_steps, 1, _skip)
	if not _begun:
		_begin_scene(_scene)
		_begun = true
	elif _run_scene(_scene):
		_leave_scene(_scene + 1)
	frames += 1
	for shade: Shade in _shades:
		shade.step()


func _leave_scene(next: int) -> void:
	if _begun:
		_end_scene(_scene)
	_begun = false
	_scene = next
	if _scene > _last_scene():
		finish()


func _skip() -> void:
	_leave_scene(_last_scene())


func darken(from: int, to: int, steps: int) -> void: ## `BrightnessController_StartTransition`, on both screens.
	for shade: Shade in _shades:
		shade.start(from, to, steps)


func darkened() -> bool:
	return _shades[0].done()


func under_names(item: CanvasItem) -> void: ## [param item], on the bottom screen and over the names, follows the scenes into the dark; null for none.
	_shades[1].nearer.clear()
	if item != null:
		_shades[1].nearer.append(item)


func names_gone() -> bool: ## From the top screen, the later of the two.
	return _rolls[0].gone()


func _drop_names() -> void:
	for roll: Gen4CreditsRoll in _rolls:
		roll.get_parent().remove_child(roll)
		roll.queue_free()
	_rolls.clear()


func write_fin(surface: Gen4Surface, number: int, paper: int) -> void: ## On the whole of background [param number], in the names' colours.
	surface.drop(number)
	var window: Gen4Window = surface.window(number, Rect2i(0, 0, 32, 32))
	var font: Gen4Font = Gen4Font.of(data)
	window.palette = _lines.palette
	window.colours(Gen4CreditsRoll.COLOURS.x, Gen4CreditsRoll.COLOURS.y, paper)
	window.fill(paper)
	window.write(font, _lines.last, (Gen4Surface.SIZE.x - font.text_width(_lines.last)) / 2, FIN_Y, FIN_APART)
