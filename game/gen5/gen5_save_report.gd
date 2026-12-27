class_name Gen5SaveReport
extends RefCounted

## The report on the lower screen (`report.c`): what would be saved, and the row of lamps that light up
## while it is written.

const ARCHIVE: StringName = &"report"
const PICTURES: Dictionary[StringName, Array] = {Gen5Layout.FIRST: [0, 1, 2, 3, 4, 5, 6], Gen5Layout.SECOND: [0, 1, 2, 4, 5, 6, 7]} ## In the order of [enum Picture].
enum Picture { MAP, TILES, COLOURS, LAMP, LAMP_COLOURS, LAMP_CELLS, LAMP_MOTION }
const BLACK_2_COLOURS: int = 3
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 168, Gen5Layout.SECOND: 359}
enum Line { NAME, DATE, TIME, PLACE, BADGES, POKEDEX, PLAYED, LAST, YES, NO }
enum Layer { PAPER, LINES, WORDS }
const LINES_ROW: int = 2
const AREAS: Array[Rect2i] = [ ## In tiles, of each [enum Line].
	Rect2i(1, 0, 15, 3), Rect2i(3, 7, 10, 2), Rect2i(14, 7, 5, 2), Rect2i(3, 9, 15, 2), Rect2i(3, 16, 12, 2), Rect2i(16, 16, 12, 2),
	Rect2i(3, 18, 16, 2), Rect2i(1, 21, 30, 3),
]
const DARK := Vector2i(15, 14) ## Inks with their shadows.
const LIGHT := Vector2i(13, 12)
const LIGHT_DOWN: int = 4
const ICONS_AT := Vector2i(40, 104)
const ICONS_APART: int = 32
const LAMPS: int = 10
const LAMPS_AT := Vector2i(74, 180)
const LAMPS_APART: int = 12
const LAMPS_ROW: int = 3
const LAMP_STEPS: int = 4
const LAST_SAVED: String = "last_saved" ## In [member Gen4State.extra]: the year, month, day, hour and minute.

var _page: Gen4Page
var _state: Gen4State
var _texts: PackedStringArray
var _last: Gen4Window
var _lamps: Array[Gen4Sprite] = []
var _waited: int = -1


func _init(page: Gen4Page, field: Gen5Field) -> void:
	_page = page
	_state = field.state
	var family: StringName = Gen5Layout.family(page.data.id)
	_texts = page.data.gen4_text(TEXTS[family])
	_draw_paper(PICTURES[family])
	_draw_party()
	_write_lines(field)


func _draw_paper(members: Array) -> void:
	var screen: Gen4Surface = _page.bottom
	screen.colours.load(_page.files, ARCHIVE, BLACK_2_COLOURS if _page.data.id == &"black2" else int(members[Picture.COLOURS]), 0, LAMPS_ROW)
	screen.layer(Layer.PAPER).load_tiles(_page.files, ARCHIVE, members[Picture.TILES])
	screen.layer(Layer.PAPER).load_map(_page.files, ARCHIVE, members[Picture.MAP])
	screen.set_priority(Layer.PAPER, 2)
	screen.set_priority(Layer.LINES, 1)
	screen.set_priority(Layer.WORDS, 0)
	screen.sprite_colours.load(_page.files, ARCHIVE, members[Picture.LAMP_COLOURS], LAMPS_ROW, 1)
	var cells: Gen4Cells = Gen4Cells.open(_page.files, ARCHIVE, members[Picture.LAMP], members[Picture.LAMP_CELLS], members[Picture.LAMP_MOTION])
	for index: int in LAMPS:
		var lamp: Gen4Sprite = screen.sprite(cells, 0, LAMPS_AT + Vector2i(index * LAMPS_APART, 0))
		lamp.row = LAMPS_ROW
		lamp.speed = Gen4Sprite.SPEED
		lamp.visible = false
		_lamps.append(lamp)


func _draw_party() -> void:
	_page.bottom.sprite_colours.put(Gen5Pics.icon_colours(_page.data))
	for index: int in _state.party.size():
		var mon: Dictionary = _state.party[index]
		var about: Array = [_page.data, int(mon["species"]), Gen5Mon.gender(_page.data, mon), int(mon["form"]), bool(mon["egg"])]
		var icon: Gen4Sprite = _page.bottom.sprite(Gen5Pics.icon.callv(about), 0, ICONS_AT + Vector2i(index * ICONS_APART, 0))
		icon.row = Gen5Pics.icon_row.callv(about)
		icon.speed = 0


func _write_lines(field: Gen5Field) -> void:
	var now: Dictionary = field.clock.now.call()
	_write(Line.NAME, {0: _state.player_name}, LIGHT)
	_write(Line.DATE, _date([now.year, now.month, now.day]))
	_write(Line.TIME, _time([now.hour, now.minute]))
	_write(Line.PLACE, {0: _page.data.gen4_names(&"locations")[int(field.header.get("label", 0))]})
	_write(Line.BADGES, {0: str(_state.badge_count())})
	if _state.flag(Gen5FieldMenu.Flag.POKEDEX):
		_write(Line.POKEDEX, {0: str(field.dex.count(false))})
	_write(Line.PLAYED, _time([_state.play_seconds / 3600, _state.play_seconds / 60 % 60]))
	var saved: Array = _state.extra.get(LAST_SAVED, [])
	if not saved.is_empty():
		_last = _write(Line.LAST, _date(saved).merged({3: str(int(saved[3])), 4: "%02d" % int(saved[4])}), LIGHT)


static func _date(of: Array) -> Dictionary:
	return {0: "%02d" % (int(of[0]) % 100), 1: str(int(of[1])), 2: str(int(of[2]))}


static func _time(of: Array) -> Dictionary:
	return {0: str(int(of[0])), 1: "%02d" % int(of[1])}


func _write(line: Line, values: Dictionary, inks: Vector2i = DARK) -> Gen4Window:
	var window: Gen4Window = _page.bottom.window(Layer.LINES, AREAS[line], LINES_ROW)
	window.fill(0)
	window.colours(inks.x, inks.y, 0)
	Gen5Printer.new(window, Gen5Font.of(_page.data), Gen4Text.filled(_texts[line], values), Vector2i(0, LIGHT_DOWN if inks == LIGHT else 0)).finish()
	return window


func answers() -> Array: ## YES and NO, as [Gen5Buttons] take them.
	return [[_texts[Line.YES], 1], [_texts[Line.NO], 0]]


func begin() -> void: ## The lamps take the place of the last date.
	if _last != null:
		Gen4Talk.drop(_last)
		_last = null
	for lamp: Gen4Sprite in _lamps:
		lamp.visible = true
	_waited = 0


func full() -> bool:
	return _waited >= LAMPS * LAMP_STEPS


func step() -> void:
	if _waited < 0 or full():
		return
	if _waited % LAMP_STEPS == 0:
		_lamps[_waited / LAMP_STEPS].play(1, true)
	_waited += 1


static func stamp(state: Gen4State, now: Dictionary) -> void: ## To be called before the journey is written.
	state.extra[LAST_SAVED] = [now.year, now.month, now.day, now.hour, now.minute]
