class_name Gen4HeartGoldHallOfFameRecordsPage
extends Gen4Page

## The teams of the last victories, on Johto's PCs (`HallOfFameShowcase`, overlay 64): they walk below, by pen or by
## cursor one is looked at above, and arrows lead to older and newer teams.

const ARCHIVE: StringName = &"a/0/9/7"
enum Member { LOWER_MAP, LOWER_TILES, LOWER_COLOURS, UPPER_MAP, UPPER_TILES, UPPER_COLOURS, MARKS, MARK_CELLS, MARK_MOVES, MARK_COLOURS, WALKER }
const BANK: int = 181
enum Entry { TITLE, LEVEL, TRAINER, MALE, FEMALE, RETURN = 6 }
const TEXT: int = 0
const WALL: int = 1
const PRIORITY: int = 1
const INK := Vector3i(15, 2, 0)
const RETURN_INK := Vector3i(15, 1, 0)
const TITLE_AREA := Rect2i(1, 0, 30, 2)
const RETURN_AREA := Rect2i(25, 21, 6, 2)
enum Words { NICKNAME, SPECIES, TRAINER, MOVES }
const AREAS: Array[Rect2i] = [
	Rect2i(18, 2, 14, 2), Rect2i(18, 7, 14, 4), Rect2i(18, 14, 14, 2),
	Rect2i(1, 18, 14, 2), Rect2i(17, 18, 14, 2), Rect2i(1, 21, 14, 2), Rect2i(17, 21, 14, 2),
]
const LINE: int = 16
const GENDER_APART: int = 8
const NAMED_BY_GENDER: Array[int] = [29, 32] ## The two Nidorans.
const PICTURE := Vector2i(64, 64)
enum Mark { NEWER, OLDER, RETURN, RING, FRAME }
const NEWER_AT := Vector2i(12, 104)
const OLDER_AT := Vector2i(244, 104)
const NEWER_AREA := Rect2i(0, 88, 23, 31)
const OLDER_AREA := Rect2i(232, 88, 23, 31)
const FRAMES: Array[int] = [2, 3] ## Of its walk, towards us.
const SIDEWAYS_FRAMES: Array[int] = [6, 7]
const FADE: int = 6
const LIT: int = 4 ## Steps a pressed mark is lit.
const PRESSED: int = 7 ## Until it does what it is there for.
const NOBODY: int = -1

var victories: Array ## Rows of `{number, date, team}`, the oldest first.
var at: int = 0 ## Counted from the newest.
var _grid: Gen4HeartGoldHallOfFameRecordsGrid
var _texts: PackedStringArray
var _font: Gen4Font
var _title: Gen4Window
var _words: Array[Gen4Window] = []
var _picture: Gen4Sprite
var _marks: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _walkers: Array[Gen4Sprite] = []
var _pressed: int = NOBODY ## A [enum Mark].
var _since: int = 0


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	victories = state.extra.get("hall_of_fame", [])
	if victories.is_empty():
		finish()
		return
	_texts = data.gen4_text(BANK)
	_font = Gen4Font.of(data)
	_grid = Gen4HeartGoldHallOfFameRecordsGrid.new()
	_lay_wall(top, Member.UPPER_MAP)
	_lay_wall(bottom, Member.LOWER_MAP)
	for area: Rect2i in AREAS:
		_words.append(_window(top, area))
	_title = _window(bottom, TITLE_AREA)
	var button: Gen4Window = _window(bottom, RETURN_AREA)
	button.colours(RETURN_INK.x, RETURN_INK.y, RETURN_INK.z)
	button.write_centred(Gen4Font.of(data, Gen4Font.BUTTONS), _texts[Entry.RETURN])
	_put_marks()
	_show_team()
	fade(DARK, 0, FADE)


func _lay_wall(screen: Gen4Surface, first: int) -> void: ## Its map, tiles and colours follow each other.
	screen.colours.load(files, ARCHIVE, first + 2, 0, 1)
	screen.layer(WALL).load_tiles(files, ARCHIVE, first + 1)
	screen.layer(WALL).load_map(files, ARCHIVE, first)
	screen.set_priority(WALL, PRIORITY)


func _window(screen: Gen4Surface, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = text_window(screen, TEXT, area)
	out.colours(INK.x, INK.y, INK.z)
	out.fill(INK.z)
	return out


func _put_marks() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, Member.MARK_COLOURS, 0, 2)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.MARKS, Member.MARK_CELLS, Member.MARK_MOVES).one_row()
	for mark: Mark in [Mark.NEWER, Mark.OLDER, Mark.RETURN]:
		_marks.append(bottom.sprite(cells, mark, [NEWER_AT, OLDER_AT, _grid.spots[_grid.RETURN]][mark], PRIORITY, mark + 2))
	_cursor = bottom.sprite(cells, Mark.RING, _grid.spots[0], 0, 1)
	_cursor.row = 1


func team() -> Array:
	return victories[victories.size() - 1 - at]["team"]


func step(pad: Gen4Pad) -> void:
	if not finished and not fading():
		if _pressed != NOBODY:
			_go_on()
		else:
			_choose(pad)
	for sprite: Gen4Sprite in _marks + _walkers + ([_cursor] as Array[Gen4Sprite]):
		sprite.step()


func _choose(pad: Gen4Pad) -> void: ## `ov64_021E62C8`
	if pad.touched_in(NEWER_AREA):
		_press_arrow(Mark.NEWER)
		return
	if pad.touched_in(OLDER_AREA):
		_press_arrow(Mark.OLDER)
		return
	var answer: int = _grid.step(pad)
	if pad.touched and answer != _grid.NOTHING or answer == _grid.MOVED:
		_move_cursor()
	match answer:
		_grid.CANCEL, _grid.RETURN:
			_press(Mark.RETURN)
		_grid.MOVED:
			_show_mon()
			sound(&"SEQ_SE_DP_SELECT")
		_grid.NOTHING:
			if pad.hit(PokeButton.RIGHT) and _grid.at in _grid.RIGHTMOST:
				_press_arrow(Mark.OLDER)
			elif pad.hit(PokeButton.LEFT) and _grid.at in _grid.LEFTMOST:
				_press_arrow(Mark.NEWER)
		_:
			_show_mon()
			if pad.touched and answer < team().size():
				sound(&"SEQ_SE_DP_SELECT")


func _press_arrow(mark: Mark) -> void:
	if at == (0 if mark == Mark.NEWER else victories.size() - 1):
		return
	for walker: Gen4Sprite in _walkers:
		walker.queue_free()
	_walkers.clear()
	_press(mark)


func _press(mark: Mark) -> void:
	sound(&"SEQ_SE_DP_SELECT")
	_pressed = mark
	_since = 0


func _go_on() -> void: ## `ov64_021E6B84`, and what the mark does on the step after it.
	_marks[_pressed].row = int(_since < LIT)
	_since += 1
	if _since <= PRESSED:
		return
	match _pressed:
		Mark.NEWER, Mark.OLDER:
			at += -1 if _pressed == Mark.NEWER else 1
			_show_team()
		Mark.RETURN:
			sound(&"SEQ_SE_DP_PC_LOGOFF")
			fade(0, DARK, FADE, 1, finish)
	_pressed = NOBODY


func _move_cursor() -> void: ## `ov64_021E6BD8`
	_cursor.position = _grid.spots[_grid.at]
	_cursor.play(Mark.FRAME if _grid.at == _grid.RETURN else Mark.RING, true)


func _show_team() -> void: ## `ov64_021E652C`
	_marks[Mark.NEWER].visible = at > 0
	_marks[Mark.OLDER].visible = at < victories.size() - 1
	for index: int in team().size():
		var mon: Dictionary = team()[index]
		var look: Array = Gen4HallOfFameWalker.of(data, mon, ARCHIVE, Member.WALKER, SIDEWAYS_FRAMES if Gen4HallOfFameWalker.sideways(mon) else FRAMES)
		var walker: Gen4Sprite = bottom.sprite(look[0], 0, _grid.spots[index], PRIORITY, index + 5)
		walker.palette = Gen4Palette.new(Gen4Palette.ROW)
		walker.palette.put(look[1])
		_walkers.append(walker)
	_show_mon()
	var victory: Dictionary = victories[victories.size() - 1 - at]
	var date: Array = victory["date"]
	_title.fill(INK.z)
	_title.write(_font, Gen4Text.filled(_texts[Entry.TITLE], {
		0: str(int(victory["number"])), 1: str(2000 + int(date[0])), 2: data.gen4_names(&"month_names")[int(date[1]) - 1], 3: str(int(date[2])),
	}))


func _show_mon() -> void: ## `ov64_021E677C`
	for window: Gen4Window in _words:
		window.fill(INK.z)
	var seen: bool = _grid.at < team().size()
	if _picture != null:
		_picture.visible = seen
	if not seen:
		return
	var mon: Dictionary = team()[_grid.at]
	_draw_picture(mon)
	_words[Words.NICKNAME].write(_font, String(mon["nickname"]))
	_write_species(mon)
	_words[Words.TRAINER].write(_font, _texts[Entry.TRAINER])
	_words[Words.TRAINER].write(_font, String(mon["ot_name"]), _font.text_width(_texts[Entry.TRAINER]))
	var moves: Array = mon["moves"]
	for index: int in moves.size():
		if int(moves[index]) != 0:
			var name_of: String = data.move(int(moves[index]))["name"]
			_words[Words.MOVES + index].write(_font, name_of, _words[Words.MOVES + index].tiles.x * Nds2d.TILE / 2 - _font.text_width(name_of) / 2)


func _draw_picture(mon: Dictionary) -> void:
	var look: Array = Gen4Pics.picture(data, mon)
	if _picture == null:
		_picture = top.sprite(look[0], 0, PICTURE, PRIORITY, 1)
		_picture.palette = Gen4Palette.new(Gen4Palette.ROW)
	_picture.show_cells(look[0])
	_picture.palette.put(look[1])
	_picture.position = PICTURE + Vector2i(0, Gen4Pics.height(data, mon) - Gen4Pics.stance(data, int(mon["species"])).x)


func _write_species(mon: Dictionary) -> void:
	var window: Gen4Window = _words[Words.SPECIES]
	var name: String = data.species(int(mon["species"]))["name"]
	window.write(_font, name)
	var mark: int = {Gen4Mon.GENDER_MALE: Entry.MALE, Gen4Mon.GENDER_FEMALE: Entry.FEMALE}.get(Gen4Mon.gender(data, mon), NOBODY)
	if mark != NOBODY and int(mon["species"]) not in NAMED_BY_GENDER:
		window.write(_font, _texts[mark], _font.text_width(name) + GENDER_APART)
	window.colours(INK.x, INK.y, INK.z) # The mark's text leaves its own.
	window.write(_font, Gen4Text.filled(_texts[Entry.LEVEL], {0: str(int(mon["level"]))}), 0, LINE)
