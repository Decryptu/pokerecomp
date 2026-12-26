class_name Gen4AthleticsEvent
extends Gen4Page

## What the ten events of the Pokéathlon share: the count at the start, the clock's last seconds, FINISH! with the
## team's score, and what the opponents end up with. [member Gen4Page.result] stays empty: `scores` go into the
## [Gen4AthleticsRun]. On the two screens as one field the touch screen begins at [constant UNDER].

const SHARED: StringName = &"a/1/5/3"
enum Shared { COUNT = 1, RING = 4, SHADOW = 7, FIGURES = 0x0E, RECORD = 0x11, SECONDS = 0x17, DIGITS = 0x1A, PEN = 0x1D, MARK = 0x23 } ## Each a file of sequences, then of cells and characters.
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
var graphics: StringName ## Its own archive, for what [method dress] puts up.
var clock: int = TIME ## Steps left.
var digits: int = 1 ## The least there are in the line that tells the team's score.
var scores: Array[int] = [0, 0, 0, 0]
var athletes: Array[Gen4Athlete] = []
var marks: Array[Gen4Sprite] = [] ## Over the player's three.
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
	_count = shared(Shared.COUNT, Vector2i(128, COUNT_AT), 1, told_on())
	_seconds = shared(Shared.SECONDS, Vector2i(128, FINISH_AT), 1, told_on())
	dress()
	for at: Vector2i in pens():
		_pens.append(shared(Shared.PEN, at, 0))
	fade(WHITE, 0)


# --- What an event tells ---------------------------------------------------------------------------------------------

func told_on() -> Gen4Surface: ## The screen with the count, and with FINISH! and the total.
	return bottom


func dress() -> void: ## Its field and athletes, as the count begins.
	pass


func pens() -> Array[Vector2i]: ## Where the touch screen shows a pen before the count.
	return []


func prepare() -> bool: ## A step before the pen is shown; whether nothing is left to be done.
	return true


func begin() -> void: ## As the count ends.
	pass


func play(_pad: Gen4Pad) -> bool: ## A step of it; whether it goes on.
	return false


func refresh() -> void: ## Shows how things stand, on every step.
	pass


func halt() -> void: ## As FINISH! is told: everybody stands still.
	for part: Node in top.get_children() + bottom.get_children():
		if part is Gen4Sprite:
			(part as Gen4Sprite).speed = 0.0


func after(_pad: Gen4Pad) -> bool: ## A step while the end is told; whether nothing is left to be seen.
	return true


func settle() -> void: ## Gives the team its final score in [member scores],
	pass


func settle_rivals() -> void: ## and the opponents theirs, once all is told.
	pass


# --- Its course --------------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void: ## A motion that begins is seen from its first picture: they go on before anything else.
	top.step_sprites()
	bottom.step_sprites()
	_for += 1
	match _phase:
		Phase.ARRIVING:
			if not fading() and prepare():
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
				halt()
				_enter(Phase.FINISHED)
			_tell_seconds()
		Phase.FINISHED:
			after(pad)
			if _for == 1:
				_finish()
			elif _for > FINISH_FOR + 2:
				_tell()
		Phase.TOLD:
			if after(pad) and all_told():
				settle_rivals()
				run.finish(event, scores)
				_enter(Phase.OVER)
				leave()
	_move_marks()
	refresh()


func _enter(phase: Phase) -> void:
	_phase = phase
	_for = 0


func running() -> bool:
	return _phase == Phase.PLAYING


func all_told() -> bool:
	return _phase == Phase.TOLD and _for > TOTAL_FOR


func _step_count() -> void: ## `ov96_021E637C`
	var shown: int = COUNTED.find(_for - 1)
	if shown >= 0:
		sound(Heard.COUNT)
		_count.visible = true
		_count.play(shown, true)
	if _for == COUNTING:
		sound(Heard.START)
		_count.visible = false
		_count.position.y = FINISH_AT
		begin()
		_enter(Phase.PLAYING)


func _tell_seconds() -> void: ## `ov96_021E6454`
	var left: int = (clock + SECOND - 1) / SECOND
	var on: bool = running() and left > 0 and left <= LAST_SECONDS
	if on and (not _seconds.visible or _seconds.sequence != left + 1):
		sound(Heard.SECOND)
		_seconds.play(left + 1)
	_seconds.visible = on


func _finish() -> void: ## `ov96_021E667C`
	sound(Heard.FINISH)
	_count.speed = Gen4Sprite.SPEED
	_count.visible = true
	_count.play(3, true)


func _tell() -> void:
	var rows: Array = book.rows(event)
	if rows.is_empty() or Gen4Athletics.beats(event, scores[0], int(rows[0]["score"])):
		sound(Heard.RECORD)
		shared(Shared.RECORD, Vector2i(128, RECORD_AT), 1, told_on()).visible = true
	var window: Gen4Window = text_window(told_on(), 3, Rect2i(0, 20, 32, 2))
	told_on().set_priority(3, 0)
	window.colours(NAME_INK.x, NAME_INK.y, 0)
	window.write(Gen4Font.of(data, Gen4Font.BUTTONS), Gen4Text.filled(data.gen4_text(TEXTS)[TOTALS + event], Gen4Athletics.figures(event, scores[0], digits)))
	_enter(Phase.TOLD)


# --- What they have in common ------------------------------------------------------------------------------------------

func lay(rows: Array[Array]) -> void: ## Backgrounds, each a screen, its layer and priority, and the members of its tiles and map.
	for row: Array in rows:
		var layer: Gen4Layer = row[0].layer(row[1])
		row[0].set_priority(row[1], row[2])
		var map: Dictionary = Nds2d.screen(files.unpacked(graphics, row[4]))
		var size := Vector2i(int(map["width"]), map["entries"].size() / int(map["width"]))
		if maxi(size.x, size.y) > 32:
			layer.resize(size.x, size.y)
		layer.load_tiles(files, graphics, row[3])
		layer.put_map(map["entries"], size.x)


func colours(member: int) -> Gen4Palette:
	var out := Gen4Palette.new()
	out.load(files, graphics, member)
	return out


func cells(sheet: Array[int]) -> Gen4Cells: ## Characters, cells, sequences; then the colours [method part] takes.
	return Gen4Cells.open(files, graphics, sheet[0], sheet[1], sheet[2])


func part(screen: Gen4Surface, sheet: Array[int], sequence: int, order: int, at: Vector2i = Vector2i.ZERO, priority: int = 1, shown: bool = false) -> Gen4Sprite:
	var out: Gen4Sprite = screen.sprite(cells(sheet), sequence, at, priority, order)
	out.palette = colours(sheet[3])
	out.speed = Gen4Sprite.SPEED
	out.visible = shown
	return out


func add_athlete(index: int, screens: Array[Gen4Surface], priority: int, order: int, girths: int = -1, ringed: bool = true) -> Gen4Athlete: ## One of the twelve.
	var out := Gen4Athlete.new(data, screens, run, index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, priority, order)
	if ringed:
		out.add_ring(screens, priority, order)
	if girths >= 0:
		out.take_girth(run, girths)
	athletes.append(out)
	return out


func add_marks(order: int = 2) -> void: ## `ov96_021E64F8`; the first of them is the nearest.
	for index: int in Gen4Athletics.TEAM:
		marks.push_front(shared(Shared.MARK, Vector2i.ZERO))
		marks[0].z_index = Gen4Surface.depth(1, order)


func _move_marks() -> void: ## Before the athletes go on: the marks are where they were a step ago.
	for index: int in marks.size():
		var one: Gen4Athlete = athletes[index]
		marks[index].visible = one.picture.visible
		marks[index].position = one.ground + Vector2i(0, one.sunk - one.half - one.high)


func icon(mon: Dictionary, at: Vector2i, order: int, priority: int = 0) -> Gen4Sprite: ## On the top screen.
	var out: Gen4Sprite = top.sprite(Gen4Pics.icon(data, mon["species"], mon["form"]), 0, at, priority, order)
	out.palette = Gen4Palette.new()
	out.palette.put(Gen4Pics.icon_colours(data))
	out.row = Gen4Pics.icon_row(data, mon["species"], mon["form"])
	return out


func portray(sprite: Gen4Sprite, index: int) -> void: ## As one of the twelve looks from the front, without moving.
	var mon: Dictionary = run.teams[index / Gen4Athletics.TEAM]["mons"][index % Gen4Athletics.TEAM]
	var made: Array = Gen4Pics.picture(data, mon)
	sprite.show_cells(made[0])
	sprite.playing = false
	sprite.palette = Gen4Palette.new(Gen4Palette.ROW)
	sprite.palette.put(made[1])


func star(index: int, stat: Gen4Performance.Stat) -> int:
	return run.stars(index / Gen4Athletics.TEAM, index % Gen4Athletics.TEAM, stat)


func in_order(priority: int, rows: Array[Array]) -> void: ## In each a sprite, or a list of those that never overlap, and its order on the cartridge, which knows more of them than [method Gen4Surface.depth].
	for place: int in rows.size():
		rows[place].append(place)
	rows.sort_custom(func(one: Array, other: Array) -> bool: return one[1] < other[1] or one[1] == other[1] and one[2] < other[2])
	for place: int in rows.size():
		for sprite: Gen4Sprite in rows[place][0] if rows[place][0] is Array else [rows[place][0]]:
			sprite.z_index = Gen4Surface.depth(priority, place)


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


func tall(sheet: Array[int], sequence: int, at: Vector2i, priority: int, order: int) -> Gen4TallSprite: ## Of both screens as one field.
	var out := Gen4TallSprite.new([top, bottom] as Array[Gen4Surface], cells(sheet), sequence, at, priority, order)
	out.dress(colours(sheet[3]))
	return out


func write_name(screen: Gen4Surface, layer: int, area: Rect2i, team: int) -> Gen4Window:
	var window: Gen4Window = text_window(screen, layer, area)
	window.colours(NAME_INK.x, NAME_INK.y, 0)
	window.write(Gen4Font.of(data), run.teams[team]["name"])
	return window


func keep_digits(archive: StringName, member: int) -> void: ## The map the figures of the score are cut from.
	_digits = Nds2d.screen(files.unpacked(archive, member))


func show_figure(layer: Gen4Layer, at: Vector2i, figure: int) -> void:
	layer.copy_map(_digits["entries"], int(_digits["width"]), Rect2i(Vector2i(figure % 5, figure / 5) * DIGIT, DIGIT), at)


func show_score(layer: Gen4Layer, at: Vector2i, value: int) -> void: ## Three figures from tile [param at].
	var text: String = "%03d" % value
	for place: int in text.length():
		show_figure(layer, at + Vector2i(place * DIGIT.x, 0), int(text[place]))


func score(team: int, mon: int, points: int, most: int) -> void:
	scores[team] = mini(scores[team] + points, most)
	run.did(team, mon, Gen4AthleticsRun.Did.SCORED)
