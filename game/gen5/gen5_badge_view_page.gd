class_name Gen5BadgeViewPage
extends Gen5BadgePage
## The sequels' badge case (`badge_view.c`).

enum { WORDS = 1, WINDOW, CASE }
enum Mode { NONE, BADGE, LEADER }
const LEADERS_AT := Rect2i(0, 0, 256, 80)
const CLASSES: Array[int] = [115, 116, 113, 112, 117, 114, 118, 119]
const FIRST_MODEL: int = 56
const HALF_VIEW: float = 20.0
const SEEN_FROM: float = 110.0
const SLIDE: int = 16 ## Vertical blanks.
const WINDOW_FROM: Array[int] = [0, 128, -208] ## Where the window's background is scrolled to, by [enum Mode],
const WINDOW_TO: Array[int] = [0, 0, -80]
const FACE_X := Vector2i(256, 192)
const FACE_Y: int = 96
const MODEL_X := Vector2(-64.0, -20.0)
const AREA := Rect2i(1, 1, 30, 9)
const BETWEEN: int = 40 ## Dots from a text to the next.
const INKS := Vector2i(15, 2)
const CASE_ROW: int = 8
const WINDOW_ROW: int = 13
const WORDS_ROW: int = 15
const SAID_FOR: Array[int] = [300, 480] ## Vertical blanks, of a leader's two texts.
const HALF_TURN: int = 0x8000

var _window: Gen4Window
var _dark: PackedByteArray
var _shine: Gen5Blink
var _shining: bool = false
var _view: Gen5View
var _models: Dictionary[int, Gen4ModelBody] = {}
var _face: Gen4Sprite
var _mode: Mode = Mode.NONE
var _chosen: int = 0
var _said: int = 0 ## Which of a leader's two texts.
var _left: int = 0


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data, game_state)
	_open_top()
	_open_bottom()
	fade(DARK, 0, FADE)


func _open_top() -> void:
	top.colours.load(files, ARCHIVE, 3, 0, 1)
	for back: Vector3i in [Vector3i(3, 29, 40), Vector3i(2, 30, 41)]:
		top.layer(back.x).load_tiles(files, ARCHIVE, back.y)
		top.layer(back.x).load_map(files, ARCHIVE, back.z)
	_view = Gen5View.over(top, 1, HALF_VIEW)
	_view.light(Gen5View.CROSSED)
	_view.still = true
	_view.see_from(Transform3D(Basis.IDENTITY, Vector3(0, 0, SEEN_FROM)))


func _open_bottom() -> void:
	bottom.colours.load(files, ARCHIVE, 1, 0, COUNT)
	bottom.colours.load(files, ARCHIVE, 0, CASE_ROW, 1, CASE_ROW)
	for number: int in COUNT:
		if _owns(number):
			bottom.colours.load(files, ARCHIVE, 0, number, 1, number)
	var shine: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, 7))
	_dark = shine.slice(0, Gen4Palette.ROW * 4)
	_shine = Gen5Blink.new(bottom.colours, WINDOW_ROW * Gen4Palette.ROW, _dark, shine.slice(_dark.size(), _dark.size() * 2))
	bottom.colours.put(shine, WINDOW_ROW * Gen4Palette.ROW)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), WORDS_ROW * Gen4Palette.ROW)
	bottom.layer(CASE).load_tiles(files, ARCHIVE, 28)
	bottom.layer(CASE).load_map(files, ARCHIVE, 38)
	bottom.layer(WINDOW).load_tiles(files, ARCHIVE, 32)
	bottom.layer(WINDOW).load_map(files, ARCHIVE, 42)
	bottom.layer(WINDOW).repaint(Rect2i(0, 0, 32, 12), WINDOW_ROW)
	_window = bottom.window(WORDS, AREA, WORDS_ROW)
	_window.colours(INKS.x, INKS.y, 0)
	_show_window(false)
	bottom.sprite_colours.load(files, ARCHIVE, 4)
	var icons: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 31, 52, 54)
	for number: int in COUNT:
		bottom.sprite(icons, number, BADGE_SPOT + Vector2i(number * WIDE, 0), CASE).visible = _owns(number)
	_open_buttons(icons)


func _show_window(on: bool) -> void:
	bottom.layer(WINDOW).visible = on
	bottom.layer(WORDS).visible = on


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	top.layer(3).scroll = Vector2i.ONE * -(_blanks / 2)
	_view.step()
	if _shining:
		_shine.step()


func _hear() -> StringName:
	if await _go_on():
		return &""
	_bar.apart.assign([] if _mode == Mode.NONE else [Gen5TouchBar.Round.RETURN])
	if _mode != Mode.NONE and (pad.hit(PokeButton.B) or _bar.touched(pad, Gen5TouchBar.Round.RETURN)):
		_bar.flash(Gen5TouchBar.Round.RETURN)
		await _put_away()
		return &""
	var to: StringName = _hear_bar()
	if to != &"" or _bar.pushing():
		return to
	if _mode != Mode.LEADER and pad.touched_in(BADGES_AT) and _owns(pad.touch.x / WIDE):
		await _show_badge(pad.touch.x / WIDE)
	elif _mode != Mode.BADGE and pad.touched_in(LEADERS_AT):
		await _show_leader(pad.touch.x / WIDE)
	return &""


func _go_on() -> bool: ## A leader's other text, by itself or with the pen, which also closes what is read.
	var over: Rect2i = LEADERS_AT if _mode == Mode.BADGE else BADGES_AT
	var pushed: bool = _mode != Mode.NONE and pad.touched_in(over)
	if _mode == Mode.LEADER and _owns(_chosen):
		_left -= 2
		if _left <= 0 or pushed and _said == 0:
			if _left > 0:
				sound(&"SEQ_SE_SW_CARD_02")
			_said = 1 - _said
			_left = SAID_FOR[_said]
			_write()
			return pushed
	if pushed:
		await _put_away()
	return pushed


func _show_badge(number: int) -> void:
	var fresh: bool = _mode == Mode.NONE
	_choose(Mode.BADGE, number)
	if fresh:
		await _slide(false)
	else:
		_chime(number)
	_write()


func _show_leader(number: int) -> void:
	var fresh: bool = _mode == Mode.NONE
	_choose(Mode.LEADER, number)
	_said = 0
	_left = SAID_FOR[0]
	if fresh:
		await _slide(false)
	else:
		sound(&"SEQ_SE_SW_CARD_22")
	_write()


func _choose(mode: Mode, number: int) -> void:
	_mode = mode
	_chosen = number
	_drop_face()
	for other: int in _models:
		_models[other].place.visible = other == number
	if not _owns(number):
		_shining = false
		bottom.colours.put(_dark, WINDOW_ROW * Gen4Palette.ROW)
		return
	_shining = _shining and _mode == mode
	if not _models.has(number):
		_models[number] = _view.add(files, ARCHIVE, FIRST_MODEL + number, [])
		_models[number].place.rotation.x = PI / 2.0
	_place_model(MODEL_X.y)
	var still: Array = Gen5Pics.trainer_still(data, CLASSES[number])
	top.sprite_colours.put(still[1])
	_face = top.sprite(still[0], 0, Vector2i(FACE_X.y, FACE_Y), 1)


func _drop_face() -> void:
	if _face != null:
		Gen4Talk.drop(_face)
		_face = null


func _place_model(x: float) -> void:
	if _models.has(_chosen):
		_models[_chosen].at = Vector3(x, 0, 0)


func _put_away() -> void:
	await _slide(true)
	_shining = false
	_mode = Mode.NONE
	_window.fill(0)
	_show_window(false)
	_drop_face()
	for number: int in _models:
		_models[number].place.visible = false
	_bar.show(Gen5TouchBar.Round.CHECK, true)


func _slide(away: bool) -> void:
	sound(&"SEQ_SE_SW_CARD_13" if away else &"SEQ_SE_SW_CARD_12")
	_bar.show(Gen5TouchBar.Round.CHECK, false)
	if not away:
		_shine.turn = HALF_TURN
		bottom.colours.put(_dark, WINDOW_ROW * Gen4Palette.ROW)
	for blank: int in range(0, SLIDE + 1, 2):
		var share: float = (SLIDE - blank if away else blank) / float(SLIDE)
		for number: int in [WINDOW, WORDS]:
			bottom.layer(number).position.y = -roundi(lerpf(WINDOW_FROM[_mode], WINDOW_TO[_mode], share))
		if _face != null:
			_face.position.x = roundi(lerpf(FACE_X.x, FACE_X.y, share))
		_place_model(lerpf(MODEL_X.x, MODEL_X.y, share))
		_show_window(true)
		_bar.step(Gen4Pad.new())
		await clock.steps(1)
	_shining = not away and _owns(_chosen)


func _write() -> void:
	_window.fill(0)
	var texts: Array[String] = _card.badge(_chosen)
	if _mode == Mode.LEADER:
		texts = _card.leader(_chosen)
		texts = [texts[0], texts[1 + _said]]
	for line: int in texts.size():
		_window.write(_font, texts[line], 0, line * BETWEEN)
