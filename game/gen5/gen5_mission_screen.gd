class_name Gen5MissionScreen
extends Gen5StoryPage
## What the pages of a running and of a finished Funfest Mission share (`fmission_app_gra.c`): backdrops, title, clock and large numbers.

const ARCHIVE: StringName = &"fmission_app"
const TEXTS: int = 39
enum Member {
	SPRITE_COLOURS, SPRITES, CELLS, MOTIONS, UPPER_COLOURS, UPPER_TILES, LOWER_COLOURS, LOWER_TILES, UPPER_PICTURE, UPPER_BACK = 10,
	LOWER_PICTURE, LOWER_BACK = 13, PLACES,
}
enum Layer { TEXT, TALK, PICTURE, BACK }
enum Motion { DIGIT, COLON, LEVEL, CLOCK = 6, PLAYERS, NEW }
enum Line {
	QUIT = 10, TIME = 70, PLAYERS, TOTAL = 73, REWARD, PLAYER_COUNT, SCORE = 77, RANK, RANKED = 82, TIME_LEFT, BONUS, DOUBLE, ITEM, MORE,
	CLEARED = 103, FAILED, OBTAINED, NO_ROOM, DOUBLED, LEVELS = 108, SIDE = 110, GOAL = 112,
}
const UNITS: Array[Line] = [90, 75, 81, 88, 89] ## A number in what a mission counts.
const COLOURS: int = 2 ## Rows.
const TEXT_ROW: int = 8
const BLEND: int = 15 ## Sixteenths of the picture, and of the backdrop under it.
const INKS := Vector2i(15, 2)
const TITLE := Rect2i(1, 0, 24, 3)
const TITLE_Y: int = 4
const ORDER: int = 64
const DIGIT: int = 8 ## Dots.
const DIGITS: int = 4
const UNIT_WIDE: int = 24 ## The large number ends that far from its unit's end.

var state: Gen5State
var texts: PackedStringArray
var mission: Dictionary
var _cells: Gen4Cells
var _places: PackedByteArray


## [param look]: 0 while the mission runs, 1 once it is over.
func _init(game_data: GameData, game_state: Gen5State, of: Dictionary, look: int) -> void:
	super(game_data)
	state = game_state
	mission = of
	texts = data.gen4_text(TEXTS)
	_places = files.member(ARCHIVE, Member.PLACES)
	_cells = Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)
	_paint(top, Member.UPPER_COLOURS, Member.UPPER_TILES, Member.UPPER_BACK, Member.UPPER_PICTURE + look, look)
	_paint(bottom, Member.LOWER_COLOURS, Member.LOWER_TILES, Member.LOWER_BACK, Member.LOWER_PICTURE + look, look)


func _paint(surface: Gen4Surface, colours: Member, tiles: Member, back: Member, picture: int, look: int) -> void:
	surface.colours.load(files, ARCHIVE, colours, 0, COLOURS, look * COLOURS)
	surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	surface.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS)
	paint(surface, Layer.BACK, ARCHIVE, tiles, back)
	paint(surface, Layer.PICTURE, ARCHIVE, tiles, picture).mix(BLEND, BLEND)


func _place(number: int) -> Vector2i:
	return Vector2i(_places.decode_s16(number * 4), _places.decode_s16(number * 4 + 2))


func _object(surface: Gen4Surface, motion: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(_cells, motion, at, 1, ORDER)
	out.speed = Gen4Sprite.SPEED if motion > Motion.COLON else 0
	return out


func _write(surface: Gen4Surface, area: Rect2i, line: Line) -> void:
	pane(surface, Layer.TEXT, area, INKS).write(Gen5Font.of(data), texts[line])


func _write_right(surface: Gen4Surface, area: Rect2i, text: String) -> Gen5Window:
	var out: Gen5Window = pane(surface, Layer.TEXT, area, INKS)
	out.write_right(Gen5Font.of(data), text, area.size.x * Nds2d.TILE)
	return out


func _filled(line: Line, words: Dictionary) -> String:
	return Gen4Text.filled(texts[line], words)


func _counted(amount: int) -> String:
	return _filled(UNITS[mission.unit], {0: str(amount)})


func _show_title(title: String, level_at: int) -> void:
	pane(top, Layer.TEXT, TITLE, INKS).write(Gen5Font.of(data), title, 0, TITLE_Y)
	_object(top, Motion.LEVEL + int(mission.level), _place(level_at))


func _show_time(at: Vector2i, seconds: int) -> Array[Gen4Sprite]:
	var out: Array[Gen4Sprite] = _show_digits(at, "%02d%02d" % [seconds / 60, seconds % 60], 2)
	out.append(_object(top, Motion.COLON, at + Vector2i(DIGIT * 2, 0)))
	return out


func _show_total(place: int, amount: int) -> Array[Gen4Sprite]:
	return _show_digits(_place(place) + Vector2i(UNIT_WIDE + DIGIT * (DIGITS - str(amount).length()), 0), str(amount))


func _show_digits(at: Vector2i, digits: String, gap: int = DIGITS) -> Array[Gen4Sprite]: ## With room for a colon before number [param gap].
	var out: Array[Gen4Sprite] = []
	for index: int in digits.length():
		var digit: Gen4Sprite = _object(top, Motion.DIGIT, at + Vector2i(DIGIT * (index + int(index >= gap)), 0))
		digit.set_frame(int(digits[index]))
		out.append(digit)
	return out
