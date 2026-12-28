class_name Gen5StoryPage
extends Gen4Page

## A page told from its first step to its last by [method _tell], which waits on [signal stepped]. Times are the cartridges' own, in sixtieths of a
## second, two to a step.

signal stepped

const LEVELS: int = 16 ## Of the screens' brightness.
const FRAMES: int = 2 ## To a step.

const MENU_SHADE: int = 8 ## Sixteenths of black over what a menu is open on.

var pad := Gen4Pad.new() ## This step's.
var _undimmed: Array[PackedByteArray] = [] ## The palettes of the screen that is half dark.
var _begun: bool = false


func _init(game_data: GameData) -> void:
	super(game_data)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK


func _tell() -> void:
	pass


func advance(now: Gen4Pad) -> void: ## Fades hide no button here.
	step(now)
	_step_fade()


func step(now: Gen4Pad) -> void:
	pad = now
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_tell()
	for surface: Gen4Surface in [top, bottom]:
		surface.step_sprites()


func wait(frames: int) -> void:
	for index: int in maxi(frames / 2, 1):
		await stepped


## `GFL_FadeSet`: a level every [param slowness] frames and one more.
func shade(from: int, to: int, slowness: int, screens: Array[Gen4Surface] = [top, bottom]) -> void:
	fade(from, to, LEVELS * (slowness + 1) / 2, 1, Callable(), screens)


func shaded() -> void: ## Until no fade runs.
	while fading():
		await stepped


func visit(page: Gen4Page) -> Dictionary: ## Another page over this one, and its answer.
	var answers: Array[Dictionary] = []
	open(page, answers.append)
	while answers.is_empty():
		await stepped
	return answers[0]


func ask(menu: Gen5Buttons) -> int: ## The value of the button chosen, with which the menu goes.
	var chosen: int = Gen5Buttons.NOTHING
	while chosen == Gen5Buttons.NOTHING:
		await stepped
		chosen = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	menu.close()
	return chosen


func dim_half(screen: Gen4Surface, on: bool) -> void: ## But not what has colours of its own, as windows and buttons do.
	var both: Array[Gen4Palette] = [screen.colours, screen.sprite_colours]
	if on:
		_undimmed.assign(both.map(func(own: Gen4Palette) -> PackedByteArray: return own.bytes.duplicate()))
	for index: int in _undimmed.size():
		both[index].dim(0, _undimmed[index].size() / 4, MENU_SHADE if on else 0, _undimmed[index])


func paint(screen: Gen4Surface, number: int, archive: StringName, tiles: int, map: int, priority: int = number) -> Gen4Layer: ## A background and its picture.
	var layer: Gen4Layer = screen.layer(number)
	screen.set_priority(number, priority)
	layer.load_tiles(files, archive, tiles)
	layer.load_map(files, archive, map)
	return layer


func read_out(window: Gen5Window, text: String, speed: int) -> void: ## At the player's pace, up to its last press.
	var printer := Gen5Printer.new(window, Gen5Font.of(data), text)
	printer.speed = clampi(speed, 0, Gen5Printer.FAST)
	printer.ticks = 2
	while not printer.done:
		await stepped
		printer.step(pad)
		if printer.pressed:
			sound(&"SEQ_SE_MESSAGE")


func pane(screen: Gen4Surface, number: int, area: Rect2i, inks: Vector2i) -> Gen5Window: ## For text straight on the picture, over background [param number].
	var out: Gen5Window = Gen5Window.open(screen, data, number, area)
	out.colours(inks.x, inks.y, 0)
	out.fill(0)
	return out


func answered(marked: Gen5Window = null, touches: bool = true) -> void: ## Until the player has read it; [param marked] wears the arrow that asks for it.
	var turn: int = 0
	while not (touches and pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		if marked != null:
			marked.cursor(turn * FRAMES / Gen5Printer.CURSOR_PACE % Gen5Printer.ARROW_PLACES)
		turn += 1
		await stepped
	sound(&"SEQ_SE_MESSAGE")


func jingle(id: StringName) -> void: ## Until it is over.
	sounds.append({"kind": "fanfare", "id": id})
	await stepped
	while playing(&"fanfare"):
		await stepped
