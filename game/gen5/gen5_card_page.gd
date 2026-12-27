class_name Gen5CardPage
extends Gen4SequencePage
## The two sides of the trainer card (`trainer_card.c`). It answers `{"to": &"back" | &"closed" | &"badges"}`.

enum { BAR, BACKDROP, CARD, PRINT }
enum Face { FRONT, BACK }
enum Extra { BADGES = 100, ZOOM, NIB, FLIP } ## After the [enum Gen5TouchBar.Round] ones.
enum Look { NIB = 8, BLINK = 10, BADGES = 16, ENLARGE = 18, REDUCE = 20, FLIP = 22, LINE = 24, LINES = 25, UP = 26, RANK = 28 } ## Sequences.
const ARCHIVE: StringName = &"trainer_case"
const VERSIONS: Dictionary[StringName, Dictionary] = {
	&"black": {"tiles": 28, "front": 41, "backs": [36, 37], "colours": 5}, &"white": {"tiles": 32, "front": 42, "backs": [39, 38], "colours": 15},
	&"black2": {"tiles": 33, "front": 48, "backs": [43, 44], "colours": 8}, &"white2": {"tiles": 37, "front": 49, "backs": [46, 45], "colours": 18},
}
const COMMON: Dictionary[StringName, Dictionary] = {
	Gen5Layout.FIRST: {"colours": 15, "backdrop": [30, 40], "person": [31, 43], "icons": [29, 46, 48], "icon_colours": 12},
	Gen5Layout.SECOND: {"colours": 18, "backdrop": [35, 47], "person": [36, 50], "icons": [34, 53, 55], "icon_colours": 15},
}
const PERSON := Rect2i(21, 2, 10, 11)
const LINES: Array[Rect2i] = [Rect2i(3, 4, 17, 2), Rect2i(3, 6, 17, 2), Rect2i(3, 8, 17, 2), Rect2i(3, 10, 17, 2), Rect2i(3, 13, 27, 2), Rect2i(3, 15, 25, 4)]
const LOOK_LINE: int = 1
const NATURE_LINE: int = 2
const DEX_LINE: int = 3
const MONEY_LINE: int = 4
const GREETING_LINE: int = 5
const EDGE: int = 128
const LIST := Rect2i(2, 2, 28, 8)
const HIGH: int = 16
const SEEN: int = 4
const INKS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(4, 3)] ## Of the list at rest and in motion.
const BAR_ROW: int = 12
const TOUCH_ROW: int = 5
const WORDS_ROW: int = 8
const SPOTS: Dictionary[int, Vector2i] = {
	Gen5TouchBar.Round.RETURN: Vector2i(228, 168), Gen5TouchBar.Round.CLOSE: Vector2i(204, 168), Gen5TouchBar.Round.CHECK: Vector2i(180, 172),
}
const BUTTONS: Dictionary[Extra, int] = {Extra.BADGES: 4, Extra.ZOOM: 36, Extra.NIB: 68, Extra.FLIP: 100}
const NOISES: Dictionary[int, StringName] = {
	Gen5TouchBar.Round.RETURN: &"SEQ_SE_SW_CARD_04", Gen5TouchBar.Round.CLOSE: &"SEQ_SE_SW_CARD_05", Gen5TouchBar.Round.CHECK: &"SEQ_SE_SW_CARD_03",
}
const TAP: StringName = &"SEQ_SE_SW_CARD_02"
const LOOK_AREA := Rect2i(24, 48, 136, 16)
const NATURE_AREA := Rect2i(24, 64, 136, 16)
const LIST_AREA := Rect2i(16, 16, 216, 64)
const UP_AREA := Rect2i(232, 16, 16, 16)
const DOWN_AREA := Rect2i(232, 72, 16, 16)
const LEFT_EDGE := Rect2i(0, 0, 24, 168)
const RIGHT_EDGE := Rect2i(231, 0, 24, 168)
const STRIPS: Array[Rect2i] = [Rect2i(224, 0, 32, 168), Rect2i(0, 0, 32, 168)] ## Darker where the other half of the paper is reached from.
const MARKS: Array[Vector3i] = [Vector3i(16, 48, Look.LINE), Vector3i(16, 64, Look.LINE), Vector3i(16, 120, Look.LINES)]
const ARROWS := Vector3i(236, 16, 72)
const HELD: int = 8 ## Sequences from an arrow to the same one held, and to it with nowhere to go.
const DEAD: int = 10
const HELD_ROW: int = 2
const RANK_AT := Vector2i(224, 80)
const RANK_COLOURS := Vector2i(12, 2)
const RANK_PACE: int = 0x200
const TOP_RANK: int = 4
const CURTAIN := Vector2i(3, 4) ## The [Gen4Wipe] that uncovers and the one that covers.
const CURTAIN_STEPS: int = 3
const FULL: float = 4096.0
const LARGER: float = 0x103D / FULL ## The card as it moves.
const NARROW: float = 0x80 / FULL
const TURN: int = 0x400 ## Of a turn of 0x10000 at each vertical blank.
const TURNED: int = 0x4000 / TURN + 1
const SWAPPED: int = TURNED + 1
const DRAWN: int = SWAPPED + 2
const FLAT: int = DRAWN + 0x4000 / TURN
const GROWTH: float = 0x100 / FULL
const CENTRES: Array[Vector2i] = [Vector2i(32, 152), Vector2i(224, 152)] ## Of each half of the paper from near.
const SLIDE: int = 8
const DABS: int = 5 ## More of them make a noise,
const PEN_WAIT: int = 5 ## not more often than this.
const FLICKER: Array[int] = [3, 4] ## Two colours of the moving list, changed for the two after them every four blanks.

var state: Gen4State
var side: Face
var card: Gen5TrainerCard
var _sign: Gen5CardSign
var _font: Gen4Font
var _version: Dictionary
var _common: Dictionary
var _bar: Gen5TouchBar
var _icons: Gen4Cells
var _buttons: Dictionary[Extra, Gen4Sprite] = {}
var _front: Array[CanvasItem] = []
var _windows: Array[Gen4Window] = []
var _list: Gen4Window
var _rows: Array[Array]
var _scroll: int = 0 ## Dots, 0 or less.
var _grip := Vector2i.ZERO ## Where the pen took the list, and its place then.
var _holding: bool = false
var _moving: bool = false
var _arrows: Array[Gen4Sprite] = []
var _strip: Polygon2D
var _shine: Gen5Blink
var _plain: PackedByteArray
var _blanks: int = 0
var _pen_wait: int = 0
var _busy: bool = false


func _init(game_data: GameData, game_state: Gen4State, dex: Gen5Dex, shown: Face = Face.FRONT) -> void:
	super(game_data)
	state = game_state
	side = shown
	card = Gen5TrainerCard.new(data, state)
	_sign = Gen5CardSign.new(card.kept)
	_font = Gen5Font.of(data)
	_version = VERSIONS[data.id]
	_common = COMMON[Gen5Layout.family(data.id)]
	_rows = card.rows()
	_open_backdrop(top, 0)
	top.colours.load(files, ARCHIVE, _common.colours, 0, 1)
	_open_card(Gen5TrainerCard.stars(dex, state))
	_open_icons()
	_write_front(dex)
	_sign.blinks = card.kept.get("blinks", false)
	_show_side()
	_show_actors()
	wipe_in_turn(false, top, bottom, Vector2i.ONE * CURTAIN.x, Callable(), CURTAIN_STEPS)


func _open_backdrop(screen: Gen4Surface, number: int) -> void:
	screen.layer(number).load_tiles(files, ARCHIVE, _common.backdrop[0])
	screen.layer(number).load_map(files, ARCHIVE, _common.backdrop[1])


func _open_card(stars: int) -> void:
	for number: int in [BAR, PRINT, CARD, BACKDROP]:
		bottom.set_priority(number, [0, 3, 2, 1][number])
	_open_backdrop(bottom, BACKDROP)
	Gen5Common.load_bar(bottom, data, BAR, BAR_ROW)
	bottom.colours.load(files, ARCHIVE, int(_version.colours) + stars) # The bar's are among them.
	_plain = bottom.colours.bytes.duplicate()
	bottom.layer(CARD).load_tiles(files, ARCHIVE, _version.tiles)
	bottom.layer(PRINT).load_tiles(files, ARCHIVE, _common.person[0])
	for area: Rect2i in LINES:
		_windows.append(bottom.window(PRINT, area, 0))
	_list = bottom.window(PRINT, LIST, 0)
	_sign.window = bottom.window(PRINT, Gen5CardSign.PAPER, 0)
	_strip = Polygon2D.new()
	_strip.color = Gen4Surface.HALF_DARK
	_strip.z_index = Gen4Surface.plane(1, Gen4Surface.LAYERS - 1) + Gen4Surface.SPRITES
	bottom.add_child(_strip)


func _open_icons() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, _common.icon_colours, 0, TOUCH_ROW)
	_icons = Gen4Cells.open(files, ARCHIVE, _common.icons[0], _common.icons[1], _common.icons[2])
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, SPOTS)
	for button: Gen5TouchBar.Round in NOISES:
		_bar.sound_of(button, NOISES[button])
	for button: Extra in BUTTONS:
		_buttons[button] = _icon(Look.BADGES, Vector2i(BUTTONS[button], Gen5TouchBar.TOP), 0)
	if Gen5Layout.family(data.id) != Gen5Layout.SECOND:
		return
	for mark: Vector3i in MARKS:
		_front.append(_icon(mark.z, Vector2i(mark.x, mark.y), 1))
	for index: int in 2:
		_arrows.append(_icon(Look.UP + index, Vector2i(ARROWS.x, ARROWS[1 + index]), 1))
	if Gen5Medals.how_many(state, Gen5Medals.Status.OBTAINED) > 0:
		var rank: int = mini(Gen5Medals.rank(state), TOP_RANK)
		_front.append(_icon(Look.RANK + rank + int(rank == TOP_RANK and data.id != &"black2"), RANK_AT, 1))
		var colours: PackedByteArray = Nds2d.palette(files.unpacked(ARCHIVE, _common.icon_colours))
		var part := func(row: int) -> PackedByteArray:
			var from: int = (row * Gen4Palette.ROW + RANK_COLOURS.x) * 4
			return colours.slice(from, from + RANK_COLOURS.y * 4)
		_shine = Gen5Blink.new(bottom.sprite_colours, RANK_COLOURS.x, part.call(0), part.call(1))
		_shine.pace = RANK_PACE


func _icon(look: int, at: Vector2i, priority: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(_icons, look, at, priority, 0)
	out.speed = Gen4Sprite.SPEED
	return out


# --- What is written ---------------------------------------------------------------------------------------------

func _write_front(dex: Gen5Dex) -> void:
	var has_dex: bool = state.flag(Gen5FieldMenu.Flag.POKEDEX)
	for index: int in _windows.size():
		_windows[index].fill(0)
		_windows[index].colours(INKS[0].x, INKS[0].y, 0)
		if index < GREETING_LINE and (index != DEX_LINE or has_dex):
			_windows[index].write(_font, card.label(index))
	_windows[0].write_right(_font, state.player_name, EDGE)
	if has_dex:
		_windows[DEX_LINE].write_right(_font, str(dex.count(false)), EDGE)
	_windows[MONEY_LINE].write_right(_font, card.money(), Gen5TrainerCard.EDGE)
	_write_choice(LOOK_LINE, "", card.look())
	_write_choice(NATURE_LINE, card.label(NATURE_LINE), card.nature())
	Gen5Sentence.load_colours(data, bottom.sprite_colours, WORDS_ROW)
	_front.append_array(card.greeting().draw(data, bottom, _windows[GREETING_LINE], WORDS_ROW, 1))


func _write_choice(line: int, about: String, chosen: String) -> void:
	_windows[line].fill(0)
	_windows[line].write(_font, about)
	_windows[line].write_right(_font, chosen, EDGE)


func _write_list() -> void:
	var inks: Vector2i = INKS[int(_moving)]
	_list.fill(0)
	_list.colours(inks.x, inks.y, 0)
	for index: int in SEEN + 1:
		var row: int = -_scroll / HIGH + index
		if row < _rows.size():
			var y: int = _scroll % HIGH + index * HIGH
			_list.write(_font, _rows[row][0], 0, y)
			for figure: Array in _rows[row].slice(1):
				_list.write_right(_font, figure[0], figure[1], y)


# --- What is shown -----------------------------------------------------------------------------------------------

func _show_side() -> void:
	var front: bool = side == Face.FRONT
	bottom.layer(CARD).load_map(files, ARCHIVE, _version.front if front else _version.backs[int(_sign.blinks)])
	bottom.layer(PRINT).clear()
	if front:
		var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, int(_common.person[1]) + state.gender))
		bottom.layer(PRINT).copy_map(map.entries, map.width, PERSON, PERSON.position)
	for window: Gen4Window in _windows:
		window.visible = front
	_list.visible = not front
	_sign.window.visible = not front
	_write_list()
	_show_buttons()


func _show_buttons() -> void:
	var front: bool = side == Face.FRONT
	_bar.enable(Gen5TouchBar.Round.RETURN, not _sign.large)
	_bar.enable(Gen5TouchBar.Round.CLOSE, not _sign.large)
	_bar.checked = Gen5Shortcuts.has(state, _shortcut())
	_buttons[Extra.FLIP].play(Look.FLIP)
	_buttons[Extra.FLIP].visible = not _sign.large
	_buttons[Extra.BADGES].play(Look.BADGES if front else Look.BLINK + 2 * int(_sign.blinks))
	_buttons[Extra.BADGES].visible = not _sign.large
	_buttons[Extra.ZOOM].play(Look.REDUCE if _sign.large else Look.ENLARGE)
	_buttons[Extra.NIB].play(Look.NIB - 2 * int(_sign.rubs))
	for button: Extra in [Extra.ZOOM, Extra.NIB]:
		_buttons[button].visible = not front and not _sign.blinks


func _show_actors(moving: bool = false) -> void: ## Nothing but the card itself as it moves.
	for thing: CanvasItem in _front:
		thing.visible = not moving and side == Face.FRONT
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = not moving and side == Face.BACK
	_show_arrows()


func _show_arrows(held: int = -1) -> void:
	for index: int in _arrows.size():
		var over: bool = _scroll >= 0 if index == 0 else _scroll <= _last_scroll()
		_arrows[index].play(Look.UP + index + (DEAD if over else HELD if held == index else 0))
		_arrows[index].row = HELD_ROW if held == index and not over else 0


func _stretch(by: Vector2, about: Vector2i = Gen4Surface.SIZE / 2) -> void:
	for number: int in [CARD, PRINT]:
		bottom.layer(number).scale = by
		bottom.layer(number).position = Vector2(about) * (Vector2.ONE - by)


func _shade(strip: int) -> void:
	_strip.visible = strip >= 0
	if strip >= 0:
		var area := Rect2(STRIPS[strip])
		_strip.polygon = [area.position, Vector2(area.end.x, 0), area.end, Vector2(area.position.x, area.end.y)]


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	bottom.step_sprites()
	for blank: int in 2:
		_blanks += 1
		if _blanks % 9 in [0, 4]:
			var from: int = FLICKER[0] + 2 * int(_blanks % 9 == 4)
			bottom.colours.put(_plain, FLICKER[0], FLICKER.size(), from)
	for layer: Gen4Layer in [top.layer(0), bottom.layer(BACKDROP)]:
		layer.scroll = Vector2i.ONE * -(_blanks % 256 / 2)
	if _shine != null:
		_shine.step()
	if side == Face.BACK and not _busy:
		_sign.step(2)


# --- What is done ------------------------------------------------------------------------------------------------

func _live() -> void:
	_shade(Gen5CardSign.Half.NONE)
	await clock.until(_still)
	var to: StringName = &""
	while to == &"":
		to = await _hear()
		if to == &"":
			await clock.steps(1)
	_keep()
	wipe_in_turn(true, bottom, top, Vector2i.ONE * CURTAIN.y, finish.bind({"to": to}), CURTAIN_STEPS)


func _keep() -> void:
	card.kept["signature"] = _sign.packed()
	card.kept["blinks"] = _sign.blinks


func _hear() -> StringName:
	var done: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	match done:
		Gen5TouchBar.Round.RETURN:
			return &"back"
		Gen5TouchBar.Round.CLOSE:
			return &"closed"
		Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, _shortcut(), _bar.checked)
	if _bar.pushing():
		return &""
	if _sign.large:
		await _hear_near()
	elif _pressed(Extra.FLIP) or pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		await _turn_over()
	elif side == Face.FRONT:
		return await _hear_front()
	else:
		await _hear_back()
	return &""


func _pressed(button: Extra) -> bool:
	return _buttons[button].visible and pad.touched_in(Rect2i(BUTTONS[button], Gen5TouchBar.TOP, 64 if button == Extra.FLIP else 24, 24))


func _hear_front() -> StringName:
	if _pressed(Extra.BADGES) or pad.hit(PokeButton.A):
		await _push(Extra.BADGES, &"SEQ_SE_SW_CARD_01")
		return &"badges"
	if pad.touched_in(LOOK_AREA):
		card.next_look()
		_write_choice(LOOK_LINE, "", card.look())
		sound(TAP)
	elif pad.touched_in(NATURE_AREA):
		card.next_nature()
		_write_choice(NATURE_LINE, card.label(NATURE_LINE), card.nature())
		sound(TAP)
	return &""


func _push(button: Extra, noise: StringName) -> void: ## Until its motion ends.
	sound(noise)
	_buttons[button].play(_buttons[button].sequence + 1, true)
	await clock.until(_buttons[button].finished)


func _hear_back() -> void:
	if _pressed(Extra.BADGES):
		_buttons[Extra.BADGES].play(Look.BLINK + 1 + 2 * int(_sign.blinks))
		_sign.blinks = not _sign.blinks
		bottom.layer(CARD).load_map(files, ARCHIVE, _version.backs[int(_sign.blinks)])
		for button: Extra in [Extra.ZOOM, Extra.NIB]:
			_buttons[button].visible = not _sign.blinks
		sound(TAP)
	elif _pressed(Extra.ZOOM):
		await _come_near()
	elif not _change_nib():
		_drag()
		_write()


func _hear_near() -> void:
	var over: Rect2i = LEFT_EDGE if _sign.half == Gen5CardSign.Half.RIGHT else RIGHT_EDGE
	if _pressed(Extra.ZOOM):
		await _go_away()
	elif pad.touched_in(over):
		await _slide(SLIDE)
	elif pad.hit(PokeButton.L) and _sign.half == Gen5CardSign.Half.RIGHT or pad.hit(PokeButton.R) and _sign.half == Gen5CardSign.Half.LEFT:
		await _slide(Gen4Surface.SIZE.x)
	elif not _change_nib():
		_write()


func _change_nib() -> bool:
	if not _pressed(Extra.NIB):
		return false
	sound(TAP)
	_buttons[Extra.NIB].play(Look.NIB + 1 - 2 * int(_sign.rubs))
	_sign.rubs = not _sign.rubs
	return true


func _write() -> void:
	var dabs: int = _sign.write(pad)
	_pen_wait -= 1
	if _pen_wait < 0 and dabs > DABS:
		_pen_wait = PEN_WAIT / 2
		sound(&"SEQ_SE_SW_CARD_09" if _sign.rubs else &"SEQ_SE_SW_CARD_08")


func _last_scroll() -> int:
	return -(_rows.size() - SEEN) * HIGH


func _drag() -> void:
	var at: Vector2i = pad.touch
	var held: int = 0 if UP_AREA.has_point(at) else 1 if DOWN_AREA.has_point(at) else -1
	if at == Gen4Pad.NO_TOUCH or held < 0 and not LIST_AREA.has_point(at):
		_holding = _holding and at != Gen4Pad.NO_TOUCH
		if _moving:
			_moving = false
			_write_list()
			_show_arrows()
		return
	if pad.touched_in(LIST_AREA) or held >= 0:
		_holding = _holding or pad.touched_in(UP_AREA) or pad.touched_in(DOWN_AREA) or held < 0
		_grip = Vector2i(at.y, _scroll)
	if not _holding:
		return
	var to: int = _grip.y + at.y - _grip.x if held < 0 else _scroll + HIGH * (1 - 2 * held)
	to = clampi(to, _last_scroll(), 0)
	if to == _scroll:
		_show_arrows()
		return
	_show_arrows(int(to < _scroll))
	_scroll = to
	_moving = true
	_write_list()
	sound(&"SEQ_SE_SW_CARD_07")


func _shortcut() -> Gen5Shortcuts.Kind:
	return Gen5Shortcuts.Kind.TRAINER_CARD if side == Face.FRONT else Gen5Shortcuts.Kind.CARD_BACK


# --- How the card moves ------------------------------------------------------------------------------------------

func _turn_over() -> void:
	_busy = true
	sound(&"SEQ_SE_SW_CARD_06")
	_buttons[Extra.FLIP].play(Look.FLIP + 1, true)
	_show_actors(true)
	for blank: int in range(-1, FLAT + 1, 2):
		if blank >= SWAPPED and blank < SWAPPED + 2:
			side = 1 - side as Face
			_show_side()
		_stretch(Vector2(maxf(cos(_turned(blank) * TAU / 0x10000) * LARGER, NARROW), LARGER))
		await clock.steps(1)
	_stretch(Vector2.ONE)
	_show_actors()
	_busy = false


static func _turned(blank: int) -> int:
	return clampi((blank - 1) * TURN if blank < SWAPPED else 0x4000 - (blank - DRAWN) * TURN, 0, 0x4000)


func _come_near() -> void:
	_busy = true
	sound(&"SEQ_SE_SW_CARD_10")
	_buttons[Extra.ZOOM].play(Look.ENLARGE + 1, true)
	_show_actors(true)
	var by: float = LARGER
	while by < 2.0:
		_stretch(Vector2.ONE * by, CENTRES[_sign.half])
		await clock.steps(1)
		by += GROWTH * 2
	_sign.large = true
	_stretch(Vector2.ONE * 2.0, CENTRES[_sign.half])
	_show_buttons()
	_shade(_sign.half)
	_busy = false


func _go_away() -> void:
	sound(&"SEQ_SE_SW_CARD_11")
	_buttons[Extra.ZOOM].play(Look.REDUCE + 1, true)
	var by: float = 2.0
	while by > 1.0:
		_stretch(Vector2.ONE * by, CENTRES[_sign.half])
		await clock.steps(1)
		by -= GROWTH * 2
	_sign.large = false
	_shade(Gen5CardSign.Half.NONE)
	_stretch(Vector2.ONE)
	_show_buttons()
	_show_actors()


func _slide(pace: int) -> void:
	sound(TAP)
	var from: Vector2i = CENTRES[_sign.half]
	_sign.half = 1 - _sign.half as Gen5CardSign.Half
	var to: Vector2i = CENTRES[_sign.half]
	while from != to:
		from.x = move_toward(from.x, to.x, pace * 2)
		_stretch(Vector2.ONE * 2.0, from)
		await clock.steps(1)
	_shade(_sign.half)
