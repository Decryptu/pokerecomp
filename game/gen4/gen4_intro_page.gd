class_name Gen4IntroPage
extends Gen4Page

## A professor's talk before a new game opens. It fills in the state's name, gender, rival and
## trainer ID. [method _tell] is that talk written from top to bottom: it waits with `await`, and
## each step of the page resumes it. What a helper here waits is what its source's states take.
## [method _dim], [method _mix], [method _speak], [method _read], [method _bring_text] and
## [method _take_text] come back on the step the source's own call answers on, for what it does
## there and then; the others on the one after, its next state's.

signal stepped

enum { NO, YES }
const BOX := Rect2i(2, 19, 27, 4)
const BLEND: int = 16
const LIST_TEXT: int = 12
const LOADED: Dictionary = {&"heartgold": 24} ## Steps the cartridge takes to load, which the mark flashes through.
const LOADED_ELSEWHERE: int = 15

var state: Gen4State
var _texts: PackedStringArray
var _pad: Gen4Pad
var _begun: bool = false
var _box: Gen4Window
var _box_colours := Gen4Palette.new(Gen4Palette.ROW)
var _blink: Gen4IndicatorBlink


static func of(game_data: GameData, game_state: Gen4State) -> Gen4IntroPage:
	if Gen4Layout.family(game_data.id) == &"heartgold":
		return Gen4IntroOak.new(game_data, game_state)
	return Gen4IntroRowan.new(game_data, game_state)


func _init(game_data: GameData, game_state: Gen4State, bank: int) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(bank)
	_box_colours.load(files, &"font", int(Gen4Font.TEXT_COLOURS.get(Gen4Layout.family(data.id), Gen4Font.TEXT_COLOURS_ELSEWHERE)) + 1)
	_blink = Gen4IndicatorBlink.new(_box_colours, 0, LOADED.get(Gen4Layout.family(data.id), LOADED_ELSEWHERE))
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK
		for number: int in Gen4Surface.LAYERS:
			surface.set_priority(number, 1)
			surface.layer(number).visible = false


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_tell()
	_blink.step()


func _tell() -> void:
	pass


func _enrol() -> void: ## `InitializeNewSave`.
	state.trainer_id = randi()
	state.random.value = randi()
	finish()


func _wait(steps: int) -> void: ## And the one that finds them over.
	for index: int in steps + 1:
		await stepped


func _shade(from: int, to: int, screens: Array[Gen4Surface] = [top, bottom], steps: int = 6, every: int = 1) -> void: ## [method fade], until it has been seen to end.
	await _dim(from, to, screens, steps, every)
	await stepped


func _dim(from: int, to: int, screens: Array[Gen4Surface] = [top, bottom], steps: int = 6, every: int = 1) -> void:
	fade(from, to, steps, every, Callable(), screens)
	await stepped
	while fading():
		await stepped
	await stepped


func _blend(layer: CanvasItem, on: bool, from: int = BLEND) -> void: ## A background in, or out from [param from] sixteenths of it.
	await _mix(layer, on, from)
	await stepped


func _mix(layer: CanvasItem, on: bool, from: int = BLEND) -> void:
	if on:
		layer.modulate.a = 0.0
		layer.visible = true
	if from == BLEND:
		await stepped
	for left: int in range(from - 1, -1, -1):
		layer.modulate.a = float(BLEND - left if on else left) / BLEND
		await stepped
	layer.visible = on
	await stepped
	layer.modulate.a = 1.0


func _show_text(number: int, area: Rect2i, ink: int = 15) -> void: ## Straight on the background, until a button.
	await _read(number, area, ink)
	await stepped


func _read(number: int, area: Rect2i, ink: int = 15) -> void:
	await _bring_text(number, area, ink)
	await stepped
	while not _hit_either():
		await stepped
	sound(&"SEQ_SE_DP_SELECT")
	await stepped
	await _take_text()


func _bring_text(number: int, area: Rect2i, ink: int = 15) -> void:
	var layer: Gen4Layer = top.layer(0)
	layer.visible = false
	var window: Gen4Window = text_window(top, 0, area)
	window.colours(ink, Gen4Font.SHADOW, 0)
	window.write(Gen4Font.of(data), _texts[number])
	await stepped
	await stepped
	await _mix(layer, true)


func _take_text() -> void: ## And all else over the top screen.
	await _blend(top.layer(0), false)
	_clear()


func _veil(surface: Gen4Surface, number: int) -> ColorRect: ## The brightness of a screen's backgrounds from [param number] down, and of those alone.
	var out := ColorRect.new()
	out.size = Gen4Surface.SIZE
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.z_index = surface.layer(number).z_index + 5
	surface.add_child(out)
	return out


func _hit_either() -> bool:
	return _pad.hit(PokeButton.A) or _pad.hit(PokeButton.B)


func _say(number: int, last: bool = false) -> void: ## In the message box, which stays unless it is the [param last].
	await _speak(number)
	if last:
		_clear()
	await stepped


func _speak(number: int) -> void:
	if _box == null:
		_box = top.window(0, BOX)
		_box.palette = _box_colours
		_box.frame(data, Gen4Window.Frame.MESSAGE)
	_box.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	_box.arrow(-1)
	_box.fill(Gen4Font.PAPER)
	var printer := Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), Gen4Text.filled(_texts[number], {0: state.player_name, 1: state.rival_name}))
	printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
	printer.by_touch = false
	while not printer.done:
		printer.step(_pad)
		if printer.pressed:
			sound(&"SEQ_SE_DP_SELECT")
		await stepped
	await stepped


func _clear() -> void: ## Every text over the top screen.
	for window: Node in top.layer(0).get_children():
		top.layer(0).remove_child(window)
		window.free()
	_box = null


func _choose(rows: Array, area: Rect2i, last: Array = [], cancel: bool = true) -> int: ## A row's value, or [constant Gen4List.CANCEL] where B is an answer. Every text goes with an answer in [param last].
	var window: Gen4Window = text_window(top, 0, area)
	window.frame(data, Gen4Window.Frame.SYSTEM)
	var list := Gen4List.new(window, Gen4Font.of(data), rows, rows.size())
	list.text_x = LIST_TEXT
	list.draw()
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = list.step(_pad)
		if answer == Gen4List.CANCEL and not cancel:
			answer = Gen4List.NOTHING
		if list.moved or answer != Gen4List.NOTHING:
			sound(&"SEQ_SE_DP_SELECT")
	top.layer(0).remove_child(window)
	window.free()
	if answer in last:
		_clear()
	await stepped
	return answer


func _ask_name(kind: Gen4NamingPage.Kind) -> String: ## Over dark screens, which stay so.
	await _shade(0, DARK)
	_clear()
	var answer: Array[String] = []
	open(Gen4NamingPage.new(data, state, kind), func(given: Dictionary) -> void: answer.append(String(given.get("name", ""))))
	while answer.is_empty():
		await stepped
	return answer[0]


func _slide(layer: Gen4Layer, to: int, pace: int) -> void: ## Sideways, then the step that finds it there.
	while layer.scroll.x != to:
		layer.scroll.x += clampi(to - layer.scroll.x, -pace, pace)
		await stepped
	await stepped
