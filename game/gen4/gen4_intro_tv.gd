class_name Gen4IntroTv
extends Gen4Page

## The programme on the player's television before the game opens (`tv_app.c`, `ov59_TV.c`).

const ARCHIVE: StringName = &"intro_tv"
const BANKS: Dictionary = {&"diamond": 549, &"platinum": 607}
const SCREENS: Dictionary = {&"diamond": [0, 3], &"platinum": [8, 7]} ## The picture's tiles and map.
const COLOURS: int = 6
const PLATINUM_COLOURS: int = 9 ## From row 2 on.
const DARKENED: int = 7 ## Sixteenths, of rows 2 to 15 on Platinum.
const LINES_SEEN: float = 4.0 / 16.0
const LINES_PACE: int = 4 ## Sixteenths of a pixel.
const TEXT_Y: Dictionary = {&"diamond": 48} ## In the middle on Platinum.
const SILENCE: int = 60
const MUSIC_ALONE: int = 90
const READING: int = 240

enum State { SILENT, DARK_SCREEN, OPEN, READ, ANSWERED }

var _family: StringName
var _state: State = State.SILENT
var _left: int = SILENCE
var _scroll: int = 0


func _init(game_data: GameData) -> void:
	super(game_data)
	_family = Gen4Layout.family(data.id)
	top.brightness = DARK
	bottom.brightness = DARK
	for row: Array in [[0, 1, 4], [1, 2, 5], [3, SCREENS[_family][0], SCREENS[_family][1]]]:
		top.layer(row[0]).load_tiles(files, ARCHIVE, row[1])
		top.layer(row[0]).load_map(files, ARCHIVE, row[2])
	top.layer(1).modulate.a = LINES_SEEN
	top.colours.load(files, ARCHIVE, COLOURS)
	if _family == &"platinum":
		top.colours.load(files, ARCHIVE, PLATINUM_COLOURS, 2, 14, 2)
		top.colours.blend(Gen4Palette.ROW * 2, Gen4Palette.ROW * 14, Color.BLACK, DARKENED, top.colours.bytes.duplicate())
	top.colours.set_colour(0, Color.BLACK)
	_write()


func _write() -> void:
	var font: Gen4Font = Gen4Font.of(data)
	var text: String = data.gen4_text(BANKS[_family])[0]
	var window: Gen4Window = text_window(top, 2, Rect2i(0, 0, 32, 24))
	window.colours(15, Gen4Font.SHADOW, 0)
	var middle: int = (Gen4Surface.SIZE.y - (text.count("\n") + 1) * Gen4Font.HEIGHT) / 2
	window.write(font, text, (Gen4Surface.SIZE.x - font.text_width(text)) / 2, int(TEXT_Y.get(_family, middle)))


func step(pad: Gen4Pad) -> void:
	if _state >= State.OPEN:
		_scroll += LINES_PACE
		top.layer(1).scroll.y = _scroll >> 4
	if _left > 0:
		_left -= 1
		return
	match _state:
		State.SILENT:
			sounds.append({"kind": "field_music", "id": &"SEQ_TV_HOUSOU"})
			sounds.append({"kind": "music", "id": &"SEQ_TV_HOUSOU", "scene": Gen4AudioEngine.Scene.FIELD})
			_state = State.DARK_SCREEN
			_left = MUSIC_ALONE
		State.DARK_SCREEN:
			fade(DARK, 0)
			_state = State.OPEN
			_left = 6
		State.OPEN:
			_state = State.READ
			_left = READING
		State.READ:
			if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
				_state = State.ANSWERED
				leave()
