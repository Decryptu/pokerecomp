class_name Gen4AthleticsBriefPage
extends Gen4Page

## Before each event of a Pokéathlon: which it is and how it is played, with more about it when asked for
## (`ov96_021EF0FC` to `ov96_021F010C`).

const GRAPHICS: StringName = &"a/2/1/9"
const TILES: int = 5
const COLOURS: int = 4
const BUTTON_ROW: int = 3
enum Map { MAIN = 6, MORE, START, PLAIN, BEST }
const SPRITES: Array[int] = [1, 2, 3] ## Characters, cells and sequences.
const PICTURE_COLOURS: int = 32
const PICTURE_TILES: int = 42
const PICTURE_MAPS: int = 52
enum Says { BEST = 176, RECORDS, RULES = 197, RULE, CONTROLS = 208, CONTROL, EVENT = 239, DETAILS, TO_RULES, TO_CONTROLS, BACK, ABOUT_RULES, ABOUT_CONTROLS }
enum Look { PLAIN, RULES, CONTROLS }
const MARKS: Array = [ ## The sequence of each sprite, where it is, and where with the details, and with which of them.
	[5, Vector2i(32, 24), Vector2i(16, 16), Look.RULES], [4, Vector2i(32, 112), Vector2i(16, 16), Look.CONTROLS],
	[6, Vector2i(208, 112), Vector2i(200, 160), Look.CONTROLS], [16, Vector2i(226, 180), Vector2i.ZERO, Look.PLAIN],
]
const SHOWN_EVENT: int = 2 ## Of the marks, the one that shows how it is played.
const DETAILS := Rect2i(184, 0, 72, 40)
const START := Rect2i(192, 152, 64, 32)
const OTHER := Rect2i(144, 0, 56, 40)
const BACK := Rect2i(200, 0, 56, 40)
const MUSIC: int = 0x470
const WIDEST: int = 14 ## Times its size the banner begins with.
const BEATS: Array[int] = [2, 44, 49] ## Steps the music has got to for each part to come.
const FADE: int = 24
enum Heard { TURN = 0x5DC, START = 0x8E4 }
enum Phase { MUSIC, EVENT, NAME, SHOWN, TURNING }

var run: Gen4AthleticsRun
var event: int
var _number: int ## Of the course's events.
var _best: int = -1 ## The record, where it is told.
var _texts: PackedStringArray
var _banner: Gen4AthleticsBanner
var _marks: Array[Gen4Sprite] = []
var _look: Look = Look.PLAIN
var _phase: Phase = Phase.MUSIC
var _for: int = 0


func _init(state: Gen4State, of: Gen4AthleticsRun, number: int) -> void:
	super(of.data)
	run = of
	event = run.events[number]
	_number = number
	_texts = data.gen4_text(Gen4AthleticsBanner.TEXTS)
	if state.flag(Gen4Athletics.GOALS[0]):
		var rows: Array = Gen4Athletics.new(state).rows(event)
		_best = 0 if rows.is_empty() else int(rows[0]["score"])
	bottom.colours.load(files, GRAPHICS, COLOURS)
	for row: Array in [[bottom, 0, 2], [bottom, 1, 1], [bottom, 2, 0], [top, 0, 3], [top, 1, 2]]:
		(row[0] as Gen4Surface).set_priority(row[1], row[2])
	bottom.layer(1).load_tiles(files, GRAPHICS, TILES)
	bottom.sprite_colours.load(files, GRAPHICS, 0)
	var cells: Gen4Cells = Gen4Cells.open(files, GRAPHICS, SPRITES[0], SPRITES[1], SPRITES[2])
	for index: int in MARKS.size():
		_marks.append(bottom.sprite(cells, int(MARKS[index][0]) + (event if index == SHOWN_EVENT else 0), MARKS[index][1], 0, 1))
		_marks[index].speed = Gen4Sprite.SPEED
	_show(Look.PLAIN)
	_banner.show(false)
	top.brightness = WHITE
	bottom.brightness = WHITE


# --- What it shows ---------------------------------------------------------------------------------------------------------

func _show(look: Look) -> void:
	_look = look
	bottom.drop(2)
	bottom.set_priority(2, 0)
	bottom.layer(1).visible = look == Look.PLAIN
	_lay(bottom.layer(0), Map.MAIN if look == Look.PLAIN else Map.MORE)
	for number: int in [1, 2, 3]:
		top.drop(number)
	for index: int in _marks.size():
		_marks[index].position = MARKS[index][1 if look == Look.PLAIN else 2]
		_marks[index].visible = look == Look.PLAIN or int(MARKS[index][3]) == look
	if look == Look.PLAIN:
		_show_plain()
	else:
		_show_more(look == Look.CONTROLS)


func _lay(layer: Gen4Layer, map: Map) -> void:
	layer.load_tiles(files, GRAPHICS, TILES)
	layer.load_map(files, GRAPHICS, map)


func _show_plain() -> void:
	var told: bool = _best >= 0
	bottom.layer(1).load_map(files, GRAPHICS, Map.START)
	_lay(top.layer(0), Map.BEST if told else Map.PLAIN)
	top.colours.load(files, GRAPHICS, COLOURS)
	top.layer(0).visible = true
	top.set_priority(1, 2)
	_write(bottom, Rect2i(7, 2, 14, 2), Says.RULES)
	_write(bottom, Rect2i(4, 6, 24, 2), Says.RULE + event)
	_write(bottom, Rect2i(7, 13, 14, 2), Says.CONTROLS)
	_write(bottom, Rect2i(4, 17, 24, 6), Says.CONTROL + 3 * event)
	_label(Rect2i(24, 1, 7, 2), Says.DETAILS)
	_write(top, Rect2i(9, 3 if told else 5, 14, 2), Says.EVENT, {0: str(_number + 1)})
	if told:
		_write(top, Rect2i(5, 18, 22, 2), Says.BEST)
		_write(top, Rect2i(5, 20, 22, 2), Says.RECORDS + event, Gen4Athletics.figures(event, _best, 2 if event == Gen4Athletics.RELAY else 3))
	_banner = Gen4AthleticsBanner.new(self, event, 0 if told else 4)


func _show_more(controls: bool) -> void:
	top.colours.set_colour(0, Color.BLACK)
	top.layer(0).visible = false
	top.set_priority(3, 1)
	var colours := Gen4Palette.new()
	colours.load(files, GRAPHICS, PICTURE_COLOURS + event)
	colours.flush()
	top.layer(3).palette = colours
	top.layer(3).load_tiles(files, GRAPHICS, PICTURE_TILES + event)
	top.layer(3).load_map(files, GRAPHICS, PICTURE_MAPS + event)
	_write(bottom, Rect2i(5, 1, 12, 2), Says.ABOUT_RULES + int(controls))
	_label(Rect2i(19, 1, 5, 2), Says.TO_CONTROLS - int(controls))
	_label(Rect2i(26, 1, 5, 2), Says.BACK)
	_write(bottom, Rect2i(2, 5, 28, 18), Says.CONTROL + 3 * event + 1 + int(controls))


func _write(screen: Gen4Surface, area: Rect2i, entry: int, slots: Dictionary = {}) -> void:
	_print(text_window(screen, 2 if screen == bottom else 1, area), Gen4Text.filled(_texts[entry], slots), Gen4Font.SYSTEM)


func _label(area: Rect2i, entry: int) -> void: ## On a button.
	_print(bottom.window(2, area, BUTTON_ROW), _texts[entry], Gen4Font.BUTTONS)


func _print(window: Gen4Window, text: String, font: int) -> void:
	window.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	Gen4Printer.new(window, Gen4Font.of(data, font), text).finish()


# --- Its course --------------------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	_for += 1
	match _phase:
		Phase.MUSIC:
			if _for == 1:
				music(MUSIC)
			if _for > BEATS[0]:
				fade(WHITE, 0, 1, 1, Callable(), [top])
				_enter(Phase.EVENT)
		Phase.EVENT:
			if _for >= BEATS[1]:
				_banner.show(true)
				_banner.grow(WIDEST)
				_enter(Phase.NAME)
		Phase.NAME:
			_banner.grow(WIDEST / float(mini(maxi(_for, 1), WIDEST)))
			if _for >= BEATS[2]:
				fade(WHITE, 0, 12, 1, Callable(), [bottom])
				_enter(Phase.SHOWN)
		Phase.SHOWN:
			if not fading():
				_hear(pad)
	top.step_sprites()
	bottom.step_sprites()


func _enter(phase: Phase) -> void:
	_phase = phase
	_for = 0


func _hear(pad: Gen4Pad) -> void:
	if _look == Look.PLAIN:
		if pad.touched_in(DETAILS):
			_turn(Look.RULES)
		elif pad.touched_in(START):
			sound(Heard.START)
			sounds.append({"kind": "fade_out_music", "frames": FADE})
			_enter(Phase.TURNING)
			leave({}, WHITE, FADE)
	elif pad.touched_in(OTHER):
		_turn(Look.CONTROLS if _look == Look.RULES else Look.RULES)
	elif pad.touched_in(BACK):
		_turn(Look.PLAIN)


func _turn(to: Look) -> void:
	sound(Heard.TURN)
	_enter(Phase.TURNING)
	fade(0, WHITE, 4, 1, func() -> void:
		_show(to)
		fade(WHITE, 0, 4)
		_enter(Phase.SHOWN))
