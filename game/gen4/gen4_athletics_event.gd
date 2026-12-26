class_name Gen4AthleticsEvent
extends Gen4Page

## What the ten events of the Pokéathlon share: the count at the start, the clock's last seconds, FINISH! with the
## team's score, and what the opponents end up with. [member Gen4Page.result] stays empty: `scores` go into the
## [Gen4AthleticsRun]. On the two screens as one field the touch screen begins at [constant UNDER].

const SHARED: StringName = &"a/1/5/3"
enum Shared { COUNT = 1, RING = 4, SHADOW = 7, RECORD = 0x11, SECONDS = 0x17, DIGITS = 0x1A, PEN = 0x1D, MARK = 0x23 } ## Each a file of sequences, then of cells and characters.
const SHARED_COLOURS: Array[int] = [0, 10] ## The second for DIGITS.
const UNDER: int = 192
const TEXTS: int = 309
const TOTALS: int = 156 ## Its line that tells the total of the first event.
const TIME: int = 1800 ## Of the events that last a minute.
const SECOND: int = 30
const COUNT_AT: int = 96
const FINISH_AT: int = 72
const RECORD_AT: int = 130
const COUNTED: Array[int] = [0, 21, 42] ## Steps when 3, 2 and 1 appear,
const COUNTING: int = 63 ## and until they are gone.
const FINISH_FOR: int = 60
const TOTAL_FOR: int = 120
const LAST_SECONDS: int = 3
const NAME_INK := Vector2i(15, 14)
const DIGIT := Vector2i(4, 8) ## Tiles of a digit of the score, five a row in [method keep_digits]'s map.
enum Phase { ARRIVING, PENS, COUNTING, PLAYING, FINISHED, TOLD, OVER }
enum Heard { PENS = 0x89A, COUNT = 0x89D, START = 0x892, SECOND = 0x897, FINISH = 0x899, RECORD = 0x898 }

var run: Gen4AthleticsRun
var event: int
var book: Gen4Athletics
var clock: int = TIME ## Steps left.
var scores: Array[int] = [0, 0, 0, 0]
var athletes: Array[Gen4Athlete] = []
var _phase: Phase = Phase.ARRIVING
var _for: int = 0 ## Steps of this phase.
var _count: Gen4Sprite
var _seconds: Gen4Sprite
var _pens: Array[Gen4Sprite] = []
var _digits: Dictionary = {}


func _init(state: Gen4State, of: Gen4AthleticsRun, number: int) -> void:
	super(of.data)
	run = of
	event = number
	book = Gen4Athletics.new(state)
	_count = shared(Shared.COUNT, Vector2i(128, COUNT_AT))
	_seconds = shared(Shared.SECONDS, Vector2i(128, FINISH_AT))
	dress()
	for at: Vector2i in pens():
		_pens.append(shared(Shared.PEN, at, 0))
	fade(WHITE, 0)


# --- What an event tells ---------------------------------------------------------------------------------------------

func dress() -> void: ## Its field and athletes, as the count begins.
	pass


func pens() -> Array[Vector2i]: ## Where the touch screen shows a pen before the count.
	return []


func play(_pad: Gen4Pad) -> bool: ## A step of it; whether it goes on.
	return false


func refresh() -> void: ## Shows how things stand, on every step.
	pass


func settle() -> void: ## Gives everybody their final [member scores].
	pass


func total() -> String: ## The team's score as its line has it.
	return str(scores[0])


# --- Its course --------------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	_for += 1
	match _phase:
		Phase.ARRIVING:
			if not fading():
				sound(Heard.PENS)
				for pen: Gen4Sprite in _pens:
					pen.visible = true
					pen.play(0, true)
				_enter(Phase.PENS)
		Phase.PENS:
			if _pens.is_empty() or _pens[0].finished():
				for pen: Gen4Sprite in _pens:
					pen.visible = false
				_enter(Phase.COUNTING)
		Phase.COUNTING:
			_step_count()
		Phase.PLAYING:
			if not play(pad):
				settle()
				_finish()
			_tell_seconds()
		Phase.FINISHED:
			if _for > FINISH_FOR:
				_tell()
		Phase.TOLD:
			if _for > TOTAL_FOR:
				_enter(Phase.OVER)
				leave()
	refresh()
	top.step_sprites()
	bottom.step_sprites()


func _enter(phase: Phase) -> void:
	_phase = phase
	_for = 0


func running() -> bool:
	return _phase == Phase.PLAYING


func _step_count() -> void: ## `ov96_021E637C`
	var shown: int = COUNTED.find(_for - 1)
	if shown >= 0:
		sound(Heard.COUNT)
		_count.visible = true
		_count.play(shown, true)
	if _for > COUNTING:
		sound(Heard.START)
		_count.visible = false
		_enter(Phase.PLAYING)


func _tell_seconds() -> void: ## `ov96_021E6454`
	var left: int = (clock + SECOND - 1) / SECOND
	var on: bool = running() and left > 0 and left <= LAST_SECONDS
	if on and (not _seconds.visible or _seconds.sequence != left + 1):
		sound(Heard.SECOND)
		_seconds.play(left + 1)
	_seconds.visible = on


func _finish() -> void: ## `ov96_021E667C`; everybody stands still.
	sound(Heard.FINISH)
	for part: Node in top.get_children() + bottom.get_children():
		if part is Gen4Sprite and part != _count:
			(part as Gen4Sprite).speed = 0.0
	_count.position = Vector2i(128, FINISH_AT)
	_count.visible = true
	_count.play(3, true)
	_enter(Phase.FINISHED)


func _tell() -> void:
	var rows: Array = book.rows(event)
	if rows.is_empty() or Gen4Athletics.beats(event, scores[0], int(rows[0]["score"])):
		sound(Heard.RECORD)
		shared(Shared.RECORD, Vector2i(128, RECORD_AT)).visible = true
	var window: Gen4Window = text_window(bottom, 3, Rect2i(0, 20, 32, 2))
	bottom.set_priority(3, 0)
	window.colours(NAME_INK.x, NAME_INK.y, 0)
	window.write(Gen4Font.of(data, Gen4Font.BUTTONS), Gen4Text.filled(data.gen4_text(TEXTS)[TOTALS + event], {0: total()}))
	run.finish(event, scores)
	_enter(Phase.TOLD)


# --- What they have in common ------------------------------------------------------------------------------------------

func shared_cells(kind: Shared) -> Gen4Cells:
	return Gen4Cells.open(files, SHARED, kind + 2, kind + 1, kind)


func shared_colours(kind: Shared) -> Gen4Palette:
	var out := Gen4Palette.new()
	out.load(files, SHARED, SHARED_COLOURS[int(kind == Shared.DIGITS)])
	return out


func shared(kind: Shared, at: Vector2i, order: int = 1, screen: Gen4Surface = bottom) -> Gen4Sprite: ## Hidden still.
	var out: Gen4Sprite = screen.sprite(shared_cells(kind), 0, at, 0, order)
	out.palette = shared_colours(kind)
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


func tall(cells: Gen4Cells, sequence: int, at: Vector2i, priority: int, order: int, colours: Gen4Palette) -> Gen4TallSprite: ## Of both screens as one field.
	var out := Gen4TallSprite.new([top, bottom] as Array[Gen4Surface], cells, sequence, at, priority, order)
	out.dress(colours)
	return out


func write_name(screen: Gen4Surface, layer: int, area: Rect2i, team: int) -> void:
	var window: Gen4Window = text_window(screen, layer, area)
	window.colours(NAME_INK.x, NAME_INK.y, 0)
	window.write(Gen4Font.of(data), run.teams[team]["name"])


func keep_digits(archive: StringName, member: int) -> void: ## The map the figures of the score are cut from.
	_digits = Nds2d.screen(files.unpacked(archive, member))


func show_score(layer: Gen4Layer, at: int, value: int) -> void: ## Three figures from tile column [param at].
	var text: String = "%03d" % value
	for place: int in text.length():
		var figure: int = int(text[place])
		layer.copy_map(_digits["entries"], int(_digits["width"]), Rect2i(Vector2i(figure % 5, figure / 5) * DIGIT, DIGIT), Vector2i(at + place * DIGIT.x, 0))


func score(team: int, mon: int, points: int, most: int) -> void:
	scores[team] = mini(scores[team] + points, most)
	run.did(team, mon, Gen4AthleticsRun.Did.SCORED)
