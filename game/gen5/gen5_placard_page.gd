class_name Gen5PlacardPage
extends Gen5StoryPage

## A picture over the whole top screen, until A, B or the pen, maybe with a jingle first: the Battle Subway's map (`subway_map.c`) and
## the two boards of the Marine Tube, which also say something on the lower screen (`marine_tube_board.c`).

const PLATE: int = 2
const PICTURE: int = 1
const LABELS: int = 2
const MAP: int = -1 ## The Subway's, which is no board.
const MAP_ARCHIVE: StringName = &"subway_map"
const BOARD_ARCHIVE: StringName = &"marine_tube_board"
const BOARD_TILES: int = 2 ## The colours of the two boards come before, their maps after.
const BOARD_MAP: int = 4
const BOARD_TEXTS: int = 75
const BOX := Rect2i(1, 1, 30, 6)
const QUIET: int = 6

var _state: Gen4State
var _board: int
var _jingle: StringName = &""


func _init(game_data: GameData, state: Gen4State, board: int = MAP) -> void:
	super(game_data)
	_state = state
	_board = board


func _tell() -> void:
	Gen5LowerScreen.draw_plate(self, _state.gender, PLATE)
	_draw_picture()
	if _jingle != &"":
		sounds.append({"kind": "fade_out_music", "frames": QUIET})
		await wait(QUIET)
		sounds.append({"kind": "fanfare", "id": _jingle})
	shade(DARK, 0, 0)
	await shaded()
	await _present()
	while not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched_in(Rect2i(Vector2i.ZERO, Gen4Surface.SIZE))):
		await stepped
	leave({}, DARK, LEVELS / 2)


func _draw_picture() -> void:
	if _board == MAP:
		top.colours.load(files, MAP_ARCHIVE, 0)
		paint(top, PICTURE, MAP_ARCHIVE, 1, 2, 1)
		paint(top, LABELS, MAP_ARCHIVE, 1, 3, 0)
	else:
		top.colours.load(files, BOARD_ARCHIVE, mini(_board, 1))
		paint(top, PICTURE, BOARD_ARCHIVE, BOARD_TILES + mini(_board, 1), BOARD_MAP + mini(_board, 1))


func _present() -> void: ## Before it can be left.
	while _jingle != &"" and playing(&"fanfare"):
		await stepped
	if _board != MAP:
		await _explain()


func _explain() -> void:
	var window: Gen5Window = Gen5Window.open(bottom, data, 0, BOX, Gen5Font.Colours.TALK)
	window.fill(Gen4Font.PAPER)
	window.dress_up(data, Gen5Window.Edge.SYSTEM)
	var printer := Gen5Printer.new(window, Gen5Font.of(data), data.gen4_text(BOARD_TEXTS)[_board])
	printer.speed = clampi(int(_state.options.get("text_speed", 1)), 0, 2)
	printer.ticks = 2
	while not printer.done:
		await stepped
		printer.step(pad)
		if printer.pressed:
			sound(&"SEQ_SE_MESSAGE")
