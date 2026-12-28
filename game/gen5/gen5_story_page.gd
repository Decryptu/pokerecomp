class_name Gen5StoryPage
extends Gen4Page

## A page told from its first step to its last by [method _tell], which waits on [signal stepped]. Times are the cartridges' own, in sixtieths of a
## second, two to a step.

signal stepped

const LEVELS: int = 16 ## Of the screens' brightness.
const FRAMES: int = 2 ## To a step.

var pad := Gen4Pad.new() ## This step's.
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


func chosen_from(menu: Gen5Buttons) -> int: ## The value of its row, once it is gone.
	var chosen: int = Gen5Buttons.NOTHING
	while chosen == Gen5Buttons.NOTHING:
		await stepped
		chosen = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	menu.close()
	return chosen
