class_name Gen4PokedexTabs
extends RefCounted

## The row of buttons over the touch screen of a species' pages (`ov21_021E29DC.c`), and the cursor the keys
## move (`pokedex_graphics.c`, `pokedex_panel.c`), which hides as soon as the pen is used.

enum Tab { INFO, AREA, CRY, SIZE, FORMS, BACK }
const X: Array[int] = [28, 68, 108, 148, 188, 228]
const Y: int = 24
const TOUCHED := Vector2i(40, 32)
const OUTLINE := Vector2i(24, 16)
const BEAT: int = 32 ## Steps in which the cursor grows by [constant GROWTH].
const GROWTH: int = 4
enum Colours { SINNOH = 6, BUTTONS = 11, CURSOR = 21, NATIONAL = 24 }
enum Member { TILES = 34, PANEL = 59 }

var tab: int = Tab.INFO
var body: bool = false ## The keys have gone down to the page's own buttons.
var asked: int = -1
var refused: bool = false ## A page that shows nothing yet was asked for.
var by_keys: int = 2 ## `ov21_021D3998`: 0 after the pen, 1 after the first key that follows it, 2 once the keys act.
var at_top: bool = true ## Going up from where the page's own cursor is leads back to the tabs.
var _art: Gen4PokedexArt
var _order: Gen4PokedexOrder
var _state: Gen4State
var _buttons: Array[Gen4PokedexButton] = []
var _corners: Array[Gen4Sprite] = []
var _at: int = 0
var _pointed := Rect2i()
var _beat: int = 0


func _init(art: Gen4PokedexArt, order: Gen4PokedexOrder, state: Gen4State) -> void:
	_art = art
	_order = order
	_state = state


func open(chosen: int, fresh: bool) -> void: ## Clears the screen; the page's own part comes after it. Its colours stay but for the first page.
	var before: PackedByteArray = _art.surface.colours.bytes
	tab = chosen
	_at = chosen
	body = false
	_art.clear()
	_buttons.clear()
	_corners.clear()
	var colours: Gen4Palette = _art.surface.colours
	if fresh:
		colours.load(_art.files, Gen4PokedexArt.ARCHIVE, Colours.SINNOH)
	else:
		colours.put(before)
	if fresh and _order.national:
		colours.load(_art.files, Gen4PokedexArt.ARCHIVE, Colours.NATIONAL, 0, 1)
	_art.background(1, Member.TILES, Member.PANEL)
	for index: int in X.size():
		var shown: Gen4Sprite = _art.sprite(Gen4PokedexArt.TABS, Colours.BUTTONS, index, Vector2i(X[index], Y), 32)
		_buttons.append(Gen4PokedexButton.new(shown, Rect2i(Vector2i(X[index], Y) - TOUCHED / 2, TOUCHED)))
	_buttons[Tab.FORMS].show(Gen4PokedexRecords.shows_forms(_state))
	for corner: int in 4:
		_corners.append(_art.sprite(Gen4PokedexArt.CURSOR, Colours.CURSOR, corner, Vector2i.ZERO, 0))
	point(Vector2i(X[_at], Y), OUTLINE)
	_show_cursor()


func allows(to: int) -> bool: ## Sizes are of what was caught.
	match to:
		Tab.SIZE: return _state.dex_caught.has(_order.current())
		Tab.FORMS: return Gen4PokedexRecords.shows_forms(_state)
	return true


func step(pad: Gen4Pad) -> void:
	asked = -1
	refused = false
	by_keys = keys_after(pad, by_keys, _art.data.id)
	if by_keys == 2:
		_press(pad)
	if pad.hit(PokeButton.B):
		asked = Tab.BACK
	for index: int in _buttons.size():
		if _buttons[index].step(pad, asked == index):
			_ask(index)
		if index == tab and _buttons[index].pen == Gen4PokedexButton.Pen.AWAY:
			_buttons[index].sprite.set_frame(3)
	_show_cursor()


static func keys_after(pad: Gen4Pad, before: int, game: StringName) -> int: ## `ov21_021D3960`, the next [member by_keys]; on Diamond the first key acts.
	if pad.touch != Gen4Pad.NO_TOUCH:
		return 0
	if pad.pressed.is_empty():
		return before
	return 2 if Gen4Layout.family(game) == &"diamond" else mini(before + 1, 2)


func _press(pad: Gen4Pad) -> void:
	if tab != Tab.INFO:
		body = pad.hit(PokeButton.DOWN) if not body else not (pad.hit(PokeButton.UP) and at_top)
	if body:
		return
	var way: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	if way != 0:
		var to: int = _at + way
		if to == Tab.FORMS and not Gen4PokedexRecords.shows_forms(_state):
			to += way
		if to >= 0 and to < X.size():
			_at = to
	point(Vector2i(X[_at], Y), OUTLINE)
	if pad.hit(PokeButton.A):
		_ask(_at)


func _ask(index: int) -> void:
	if index == tab:
		return
	if allows(index):
		asked = index
	else:
		refused = tab != Tab.CRY


# The cursor.


func point(at: Vector2i, size: Vector2i) -> void: ## Around a button of [param size] about [param at].
	_pointed = Rect2i(at, size)


func _show_cursor() -> void:
	_beat = (_beat + 1) % (BEAT * 2)
	lay_corners(_corners, _pointed.position, _pointed.size, _beat, by_keys != 0)


static func lay_corners(corners: Array[Gen4Sprite], at: Vector2i, size: Vector2i, beat: int, on: bool) -> void: ## `PulseCursor`
	var grown: int = GROWTH * (beat if beat < BEAT else BEAT * 2 - 1 - beat) / BEAT
	var half: Vector2i = (size + Vector2i(grown, grown)) / 2
	for corner: int in corners.size():
		corners[corner].visible = on
		corners[corner].position = at + half * Vector2i(corner % 2 * 2 - 1, corner / 2 * 2 - 1)
