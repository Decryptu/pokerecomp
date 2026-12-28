class_name Gen5OptionsPage
extends Gen4SequencePage
## The options of the field menu (`config_panel`), kept in [member Gen4State.options]. It answers `{"action": &"back" | &"closed"}`.

enum { BAR, NAMES, ROWS, QUESTION } ## The lower backgrounds,
enum { PLATE, ABOUT } ## and the upper ones.
enum Tone { PLAIN = 0, OTHER = 3, CHOSEN = 7, OTHER_CHOSEN = 12 } ## Rows of colours.
enum Look { SET, UNSET, UNSET_CHOSEN, SET_CHOSEN }
const ARCHIVE: StringName = &"config_gra"
const TEXTS: Array[int] = [29, 32]
const TITLE: int = 0
const BUTTONS: Array[int] = [8, 9]
const TAKEN: int = 32
const REALLY: int = 33
const ANSWERS: Array[int] = [34, 35]
const SAVES_FIRST: String = "save_before_wireless" ## Kept as 1 for its first value, unlike the others.
const OPTIONS: Array[Dictionary] = [ ## The name and what is said about it, and the text, the column and the indent of each value.
	{"key": "text_speed", "name": 1, "about": 25, "values": [[10, 14, 7], [11, 20, 4], [12, 26, 2]]},
	{"key": "battle_scene", "name": 2, "about": 26, "values": [[13, 15, 0], [14, 24, 0]]},
	{"key": "battle_style", "name": 3, "about": 27, "values": [[15, 15, 0], [16, 24, 0]]},
	{"key": "sound", "name": 4, "about": 28, "values": [[17, 15, 0], [18, 24, 0]]},
	{"key": SAVES_FIRST, "name": 7, "about": 31, "values": [[23, 15, 0], [24, 24, 0]]},
]
const FRAMES_X: Array[Array] = [[120, 165, 211], [120, 192]] ## Of three values and of two: their sprites,
const AREAS_X: Array[Array] = [[112, 160, 208], [112, 184]] ## and where the pen finds them,
const AREAS_WIDE: Array[int] = [48, 72]
const TONES: Array[int] = [3, 1, 0, 1, 3] ## Of the rows, from the top.
const UNDER_TONE: int = 5
const TOP: int = 24
const HIGH: int = 24
const NAME_COLUMN: int = 1
const CONFIRM: int = 5 ## Places of the cursor after the options.
const QUIT: int = 6
const BUTTON_AT := Vector2i(14, 21)
const BUTTON_WIDE: int = 9
const BUTTONS_TOP: int = 168
const CLOSE_AT := Vector2i(80, 168)
const CHECK_AT := Vector2i(48, 172)
const TOUCH_ROW: int = 8
const FRAME_ROW: int = 6
const TITLE_ROW: int = 8
const TITLE_TILES: int = 512
const BAR_ROW: int = 15
const BOX_ROW: int = 4
const INK := Vector3i(15, 14, 4)
const ANSWERS_CORNER := Vector2i(32, 12)
const LIGHT: int = 8 ## Sixteenths of white over what a question is asked about.
const PULSE: int = 1
const PULSE_FROM: int = 11
const FRAME_BLANKS: int = 12
const FRAME_TURN: int = 97
const REPEAT: int = 11
const FADE: int = 8

var state: Gen4State
var _taken: bool ## Another journey is on the disk, so that nothing can be saved first.
var _chosen: Dictionary
var _by_pen: bool
var _at: int = -1
var _lit: bool = false
var _texts: PackedStringArray
var _font: Gen4Font
var _bar: Gen5TouchBar
var _buttons: Array[Gen5Buttons] = []
var _names: Array[Gen4Window] = []
var _values: Array[Array] = [] ## Of windows,
var _marks: Array[Array] = [] ## and of sprites.
var _about: Gen5Window
var _printer: Gen5Printer
var _pulse: Gen5Blink
var _turn: int = 0
var _plain: Array[PackedByteArray] = [] ## The colours of the lower screen as they are.


## [param how]: `by_pen` if the pen opened it, `taken` if another journey is on the disk.
func _init(game_data: GameData, game_state: Gen4State, how: Dictionary = {}) -> void:
	super(game_data)
	state = game_state
	_taken = how.get("taken", false)
	_by_pen = how.get("by_pen", false)
	for option: Dictionary in OPTIONS:
		_chosen[option.key] = _shown(option.key)
	_font = Gen5Font.of(data)
	_texts = data.gen4_text(TEXTS[int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)])
	_open_top()
	_open_bottom()
	_open_rows()
	_at = -1 if _by_pen else 0
	_draw(not _by_pen)
	_tell()
	fade(DARK, 0, FADE)


func _open_top() -> void:
	top.colours.load(files, ARCHIVE, 8)
	top.layer(PLATE).load_tiles(files, ARCHIVE, 7)
	top.layer(PLATE).load_map(files, ARCHIVE, 9)
	top.set_priority(PLATE, 1)
	top.set_priority(ABOUT, 0)
	_about = _box(top, ABOUT, Rect2i(1, 19, 30, 4))


func _box(screen: Gen4Surface, number: int, area: Rect2i) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(screen, data, number, area)
	out.palette.load(files, ARCHIVE, 8, 0, 1, BOX_ROW)
	out.surround(Nds2d.characters(files.unpacked(ARCHIVE, 16))["pixels"], out.palette, Gen5Window.box_tile)
	out.colours(INK.x, INK.y, INK.z)
	out.fill(INK.z)
	return out


func _open_bottom() -> void:
	bottom.colours.load(files, ARCHIVE, 1)
	for number: int in [BAR, NAMES, ROWS, QUESTION]:
		bottom.set_priority(number, (number + 1) % 4)
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	bottom.layer(BAR).load_tiles(files, ARCHIVE, 13, TITLE_TILES)
	bottom.layer(BAR).fill(Rect2i(0, 0, 32, 3), TITLE_TILES + 32 | TITLE_ROW << 12, 32)
	bottom.layer(ROWS).load_tiles(files, ARCHIVE, 0)
	bottom.layer(ROWS).load_map(files, ARCHIVE, 2)
	bottom.layer(ROWS).scroll.y = -8
	var title: Gen4Window = bottom.window(BAR, Rect2i(0, 0, 16, 3), TITLE_ROW)
	title.show_pixels(Gen5Window.tiled(Nds2d.characters(files.unpacked(ARCHIVE, 15))["pixels"], PackedInt32Array(range(48)), title.tiles))
	title.colours(INK.x, INK.y, 0)
	title.write_centred(_font, _texts[TITLE], 4)
	bottom.sprite_colours.load(files, ARCHIVE, 6, 0, TOUCH_ROW)
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, {Gen5TouchBar.Round.CLOSE: CLOSE_AT, Gen5TouchBar.Round.CHECK: CHECK_AT})
	_bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.OPTIONS)
	for index: int in BUTTONS.size():
		var row: Array = [_texts[BUTTONS[index]], CONFIRM + index, Gen5Buttons.INK, index > 0]
		_buttons.append(Gen5Buttons.new(bottom, data, BAR, [row], BUTTON_AT + Vector2i(index * BUTTON_WIDE, 0), BUTTON_WIDE, true))
		_buttons[index].lit = false
	var colours: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, 1))
	var from: int = (Tone.CHOSEN * Gen4Palette.ROW + PULSE_FROM) * 4
	_pulse = Gen5Blink.new(bottom.colours, Tone.CHOSEN * Gen4Palette.ROW + PULSE, colours.slice(from, from + 4), colours.slice(from + 4, from + 8))


func _open_rows() -> void:
	var cells := Gen4Cells.open(files, ARCHIVE, 5, 4, 3)
	for index: int in OPTIONS.size():
		_names.append(_label(index, NAME_COLUMN, 0, OPTIONS[index].name))
		var values: Array = OPTIONS[index].values
		_values.append(values.map(func(value: Array) -> Gen4Window: return _label(index, value[1], value[2], value[0])))
		_marks.append((FRAMES_X[_kind(index)] as Array).map(func(x: int) -> Gen4Sprite: return bottom.sprite(cells, 0, Vector2i(x, TOP + index * HIGH), 2, 2)))


func _kind(index: int) -> int:
	return int(OPTIONS[index].values.size() == 2)


func _label(index: int, column: int, indent: int, text: int) -> Gen4Window:
	var wide: int = ceili((indent + _font.text_width(_texts[text])) / float(Nds2d.TILE))
	var out: Gen4Window = bottom.window(NAMES, Rect2i(column, 0, wide, 2), Tone.PLAIN)
	out.position.y = TOP + 4 + index * HIGH
	out.colours(INK.x, INK.y, 0)
	out.write(_font, _texts[text], indent, 0)
	return out


func _draw(lit: bool) -> void: ## The rows in their colours, the one under the cursor in its own.
	_lit = lit and _at < CONFIRM
	var rows: Gen4Layer = bottom.layer(ROWS)
	rows.repaint(Rect2i(0, 0, 32, 32), UNDER_TONE)
	for index: int in OPTIONS.size():
		var here: bool = _lit and index == _at
		rows.repaint(Rect2i(0, index * 3 + 2, 32, 3), Tone.CHOSEN if here else TONES[index])
		_names[index].row = Tone.CHOSEN if here else Tone.PLAIN
		for value: int in _values[index].size():
			var is_set: bool = _chosen[OPTIONS[index].key] == value
			(_values[index][value] as Gen4Window).row = (Tone.CHOSEN if is_set else Tone.OTHER_CHOSEN) if here else Tone.PLAIN if is_set else Tone.OTHER
			(_marks[index][value] as Gen4Sprite).play((Look.SET_CHOSEN if is_set else Look.UNSET_CHOSEN) if here else Look.SET if is_set else Look.UNSET)


func _tell() -> void: ## What the option under the cursor is, the first at the pace that it stands for.
	_about.visible = _at >= 0 and _at < CONFIRM
	_printer = null
	if not _about.visible:
		return
	_about.fill(INK.z)
	_printer = Gen5Printer.new(_about, _font, _texts[OPTIONS[_at].about])
	_printer.ticks = Gen4StorageClock.TICKS
	_printer.hurry = false
	_printer.speed = _chosen.text_speed
	if _at > 0:
		_printer.finish()


# --- The sequence -------------------------------------------------------------------------------------------

func step(buttons: Gen4Pad) -> void:
	buttons.repeat_every(REPEAT, REPEAT * 2)
	_pulse.step()
	_turn = (_turn + 2) % FRAME_TURN
	for marks: Array in _marks:
		for mark: Gen4Sprite in marks:
			mark.set_frame(_turn / FRAME_BLANKS)
	bottom.step_sprites()
	if _printer != null:
		_printer.step(buttons)
	super(buttons)


func _shown(key: String) -> int:
	return 1 - int(state.options.get(key, 1)) if key == SAVES_FIRST else int(state.options.get(key, 0))


func _live() -> void:
	await clock.until(_still)
	var action: StringName = &""
	while action == &"":
		var place: int = await _choose()
		var changed: bool = OPTIONS.any(func(option: Dictionary) -> bool: return _chosen[option.key] != _shown(option.key))
		if place == CONFIRM or changed and await _ask():
			_chosen[SAVES_FIRST] = 1 - int(_chosen[SAVES_FIRST])
			state.options.merge(_chosen, true)
			sound(&"SEQ_SE_SAVE")
		action = &"closed" if place == Gen5TouchBar.Round.CLOSE else &"back"
	leave({"action": action}, DARK, FADE)


func _choose() -> int: ## Until a button is chosen: [constant CONFIRM], [constant QUIT] or [constant Gen5TouchBar.Round.CLOSE].
	while true:
		await clock.stepped
		var done: Gen5TouchBar.Round = _bar.step(pad)
		if _bar.heard != &"":
			sound(_bar.heard)
		if done == Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.OPTIONS, _bar.checked)
		if _bar.pushing() or done != Gen5TouchBar.Round.NONE:
			if _bar.by_pen:
				_hide_cursor()
			if done == Gen5TouchBar.Round.CLOSE:
				return done
			continue
		var place: int = _pen() if pad.touched else _keys()
		if place >= CONFIRM:
			await _press(place - CONFIRM)
			return place
		if _taken and _chosen[SAVES_FIRST] == 1:
			await _refuse()
	return QUIT


func _hide_cursor() -> void:
	_by_pen = true
	_draw(false)
	_about.visible = false


func _press(button: int) -> void:
	_draw(false)
	_buttons[button].choose(0)
	sound(_buttons[button].heard)
	await clock.until(func() -> bool: return _buttons[button].step(Gen4Pad.new()) != Gen5Buttons.NOTHING)
	_buttons[button].lit = false


func _pen() -> int:
	if pad.touch.y >= BUTTONS_TOP:
		var on: int = (pad.touch.x - BUTTON_AT.x * Nds2d.TILE) / (BUTTON_WIDE * Nds2d.TILE) if pad.touch.x >= BUTTON_AT.x * Nds2d.TILE else -1
		if on >= 0:
			_hide_cursor()
		return CONFIRM + on if on >= 0 else -1
	if pad.touch.y < TOP:
		return -1
	_by_pen = true
	var row: int = (pad.touch.y - TOP) / HIGH
	if row < OPTIONS.size():
		_at = row
		for value: int in _values[row].size():
			if Rect2i(AREAS_X[_kind(row)][value], pad.touch.y, AREAS_WIDE[_kind(row)], 1).has_point(pad.touch):
				_chosen[OPTIONS[row].key] = value
				sound(&"SEQ_SE_SELECT1")
	_draw(false)
	_tell()
	return -1


func _keys() -> int:
	if pad.hit(PokeButton.B):
		_by_pen = false
		return QUIT
	var way := Vector2i(int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT)), int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP)))
	if way == Vector2i.ZERO and not pad.hit(PokeButton.A):
		return -1
	if _by_pen:
		_by_pen = false
		_at = maxi(_at, 0)
		sound(&"SEQ_SE_SELECT1")
		_move_to(_at)
	elif way.y != 0:
		sound(&"SEQ_SE_SELECT1")
		_move_to(posmod(_at + way.y, QUIT + 1))
	elif way.x != 0:
		_turn_to(way.x)
	else:
		return maxi(_at, CONFIRM)
	return -1


func _move_to(place: int) -> void:
	_at = place
	_pulse.turn = 0
	_draw(true)
	_tell()
	for index: int in _buttons.size():
		_buttons[index].lit = _at == CONFIRM + index


func _turn_to(way: int) -> void: ## The option's value before or after its own.
	if _at >= CONFIRM:
		if clampi(_at + way, CONFIRM, QUIT) != _at:
			sound(&"SEQ_SE_SELECT1")
			_move_to(_at + way)
		return
	sound(&"SEQ_SE_SELECT1")
	var key: String = OPTIONS[_at].key
	var before: int = _chosen[key]
	_chosen[key] = clampi(before + way, 0, OPTIONS[_at].values.size() - 1)
	_pulse.turn = 0
	_draw(true)
	if _at == 0 and _chosen[key] != before:
		_tell()


# --- Questions ----------------------------------------------------------------------------------------------

func _lighten(sixteenths: int) -> void:
	if _plain.is_empty():
		_plain = [bottom.colours.bytes.duplicate(), bottom.sprite_colours.bytes.duplicate()]
	bottom.colours.blend(0, _plain[0].size() / 4, Color.WHITE, sixteenths, _plain[0])
	bottom.sprite_colours.blend(0, _plain[1].size() / 4, Color.WHITE, sixteenths, _plain[1])
	for button: Gen5Buttons in _buttons:
		button.lighten(sixteenths)


func _ask() -> bool: ## Whether to make the changes.
	_about.visible = false
	_lighten(LIGHT)
	var box: Gen5Window = _box(bottom, QUESTION, Rect2i(1, 1, 30, 4))
	box.write(_font, _texts[REALLY])
	await clock.steps(1)
	var rows: Array = ANSWERS.map(func(text: int) -> Array: return [_texts[text], text])
	var menu := Gen5Buttons.new(bottom, data, QUESTION, rows, ANSWERS_CORNER)
	menu.by_pen = _by_pen
	menu.point(0)
	var answer: int = Gen5Buttons.NOTHING
	while answer == Gen5Buttons.NOTHING:
		await clock.stepped
		answer = menu.step(pad)
		if menu.heard != &"":
			sound(menu.heard)
	menu.close()
	return answer == ANSWERS[0]


func _refuse() -> void: ## There is another journey on the disk, which is not saved over.
	_lighten(LIGHT)
	var box: Gen5Window = _box(bottom, QUESTION, Rect2i(1, 1, 30, 4))
	var printer := Gen5Printer.new(box, _font, _texts[TAKEN])
	printer.ticks = Gen4StorageClock.TICKS
	printer.speed = _chosen.text_speed
	_chosen[SAVES_FIRST] = 0
	_draw(_lit)
	while not printer.done:
		await clock.stepped
		printer.step(pad)
	Gen4Talk.drop(box)
	_lighten(0)
