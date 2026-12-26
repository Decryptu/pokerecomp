class_name Gen4ContestDancePanel
extends RefCounted
## The dance round's lower screen (`ov17_022492DC`): the contest's name between the turns, and the four steps to press.

const Way := Gen4ContestDance.Way
const BUTTONS: int = 0 ## Backgrounds.
const BACKDROP: int = 2
const TITLE := Vector4i(9, 31, 7, 8) ## The tiles, the colours, and what the two backgrounds show.
const STEPS := Vector4i(18, 33, 17, 28)
const TITLE_COLOURS := Vector2i(38, 2) ## By the kind of contest, and the row they go to.
const TITLES_AT: Array[Vector2i] = [Vector2i(128, 127), Vector2i(128, 159)]
const TITLE_INKS := Vector3i(1, 2, 0)
const TEXT_ROW: int = 2 ## Of the sprites' colours.
const INKS := Vector3i(1, 1, 0xB)
const LABELS_AT: Array[Vector2i] = [Vector2i(128, 24), Vector2i(128, 120), Vector2i(48, 64), Vector2i(208, 64)] ## By way.
const TEXTS: Array[int] = [0, 2, 3, 4]
const WITHOUT_FEET: int = 1 ## The text for whoever cannot jump.
const AREAS: Array[Rect2i] = [Rect2i(88, 0, 80, 80), Rect2i(88, 96, 80, 80), Rect2i(8, 40, 80, 80), Rect2i(168, 40, 80, 80)]
const KEYS: Array[Array] = [ ## The first that is held counts.
	[Way.RIGHT, PokeButton.A, PokeButton.RIGHT], [Way.FRONT, PokeButton.B, PokeButton.DOWN], [Way.UP, PokeButton.X, PokeButton.UP],
	[Way.LEFT, PokeButton.Y, PokeButton.LEFT],
]
const PRESSED_TILES: int = 16 ## The file with a button all the way down, half way and up again.
const PRESSED_WIDE: int = 18
const BUTTON := Vector2i(6, 12) ## Tiles.
const BUTTONS_AT: Array[int] = [0, 18, 6, 12] ## Column of the background's tiles, by way.
const SHEET: int = 32
const PHASES: Array[Vector2i] = [Vector2i(12, 16), Vector2i(6, -4), Vector2i(0, -12)] ## Column of the file, and how far the label goes.
const PHASE: int = 3 ## Steps.
const DIM: int = 6
const DIMMED_ROWS: int = 4

enum Mood { SHUT, OPEN, SINKING }

var open: bool = false ## The four steps are shown.
var idle: bool = true ## Nothing was pressed nor is moving.
var _page: Gen4ContestPage
var _screen: Gen4Surface
var _labels: Array[Gen4ContestLabel] = []
var _titles: Array[Gen4ContestLabel] = []
var _pressed: PackedByteArray
var _base: PackedByteArray
var _mood: Mood = Mood.SHUT
var _rest: int = 0
var _rest_for: int = 0
var _sinking: Way = Way.NONE
var _sunk: int = 0


func _init(of: Gen4ContestPage, beat: int, texts: PackedStringArray, jumps: bool) -> void:
	_page = of
	_screen = of.bottom
	_rest_for = beat / Gen4ContestDance.FINE - 2
	for priority: Vector2i in [Vector2i(BUTTONS, 2), Vector2i(BACKDROP, 3)]:
		_screen.set_priority(priority.x, priority.y)
	of.art.sprite_colours(_screen.sprite_colours, 9, TEXT_ROW, 1)
	_pressed = Nds2d.characters(of.files.unpacked(Gen4ContestArt.GROUNDS, of.art.member(PRESSED_TILES)))["pixels"]
	for index: int in LABELS_AT.size():
		var text: String = texts[WITHOUT_FEET if index == 0 and not jumps else TEXTS[index]]
		_labels.append(_write(text, LABELS_AT[index], INKS, Gen4Font.SUBSCREEN))
	var titles: Array[String] = [of.contest.rank_title(), of.contest.kind_title()]
	for index: int in titles.size():
		_titles.append(_write(titles[index], TITLES_AT[index], TITLE_INKS, Gen4Font.SYSTEM))
	show_title()


func _write(text: String, at: Vector2i, inks: Vector3i, font: int) -> Gen4ContestLabel:
	return Gen4ContestLabel.on(_screen, _page.data, text, at, {"inks": inks, "row": TEXT_ROW, "order": 50, "font": font, "centred": true})


func _show(look: Vector4i, steps: bool) -> void: ## `ov17_02249640`
	open = steps
	_page.art.colours(_screen.colours, look.y)
	for part: Vector2i in [Vector2i(BUTTONS, look.z), Vector2i(BACKDROP, look.w)]:
		_page.art.tiles(_screen.layer(part.x), look.x)
		_page.art.map(_screen.layer(part.x), part.y)
	for label: Gen4ContestLabel in _labels:
		label.visible = steps
	for label: Gen4ContestLabel in _titles:
		label.visible = not steps


func show_title() -> void:
	_show(TITLE, false)
	_page.art.colours(_screen.colours, TITLE_COLOURS.x, TITLE_COLOURS.y, 1, _page.contest.kind)
	_base = _screen.colours.bytes.duplicate()


func show_steps() -> void: ## Closed until the player's part of the measure.
	_show(STEPS, true)
	_base = _screen.colours.bytes.duplicate()
	_mood = Mood.SHUT
	_dim(DIM)


func _dim(share: int) -> void: ## `ov17_0224A0E0`
	_screen.colours.blend(0, DIMMED_ROWS * Gen4Palette.ROW, Color.BLACK, share, _base)


## The way pressed in this step (`ov17_0224DC1C`). While [param shut] no press is taken, and with [param away] the buttons go dark
## as soon as they are at rest.
func press(shut: bool, away: bool) -> Way:
	var out: Way = Way.NONE
	idle = false
	if not shut and _rest > 0:
		_rest -= 1
		if _rest == 0:
			_dim(0)
	match _mood:
		Mood.SHUT:
			idle = shut or away
			if not idle:
				_rest = 0
				_dim(0)
				_mood = Mood.OPEN
		Mood.OPEN:
			out = _asked() if not shut and _rest == 0 else Way.NONE
			idle = out == Way.NONE
			if not idle:
				_rest = _rest_for
				_sink(out)
				_mood = Mood.SINKING
		Mood.SINKING:
			if _sinking == Way.NONE:
				if _rest > 0:
					_dim(DIM)
				_mood = Mood.OPEN
	if away and idle and open:
		_dim(DIM)
		_mood = Mood.SHUT
	return out


func _asked() -> Way:
	for index: int in AREAS.size():
		if _page.pad.touched_in(AREAS[index]):
			return (index + 1) as Way
	for key: Array in KEYS:
		if key[1] in _page.pad.pressed or key[2] in _page.pad.pressed:
			return key[0]
	return Way.NONE


func _sink(way: Way) -> void:
	_sinking = way
	_sunk = 0


func step() -> void: ## `ov17_02249DA0`
	if _sinking == Way.NONE:
		return
	if _sunk == PHASE * PHASES.size():
		_sinking = Way.NONE
		return
	if _sunk % PHASE == 0:
		var phase: Vector2i = PHASES[_sunk / PHASE]
		_labels[_sinking - 1].position.y += phase.y
		_put_button(BUTTONS_AT[_sinking - 1], phase.x)
	_sunk += 1


func _put_button(to: int, from: int) -> void:
	for y: int in BUTTON.y:
		var start: int = (y * PRESSED_WIDE + from) * Nds2d.TILE_PIXELS
		_screen.layer(BUTTONS).put_tiles(_pressed.slice(start, start + BUTTON.x * Nds2d.TILE_PIXELS), y * SHEET + to)
