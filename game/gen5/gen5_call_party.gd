class_name Gen5CallParty
extends RefCounted

## The party on the lower screen of the sequels' Xtransceiver, to say which Pokémon is meant (`local_tvt_util.c`). It darkens while
## that one is spoken about.

const NOTHING: int = Gen5Buttons.NOTHING
const LEFT: int = Gen4List.CANCEL
enum Layer { WORDS, PANELS, BACK }
enum Row5 { BAR = 6, ICONS = 8, BACK = 11, PLAIN, LIT, EGG }
const COLOURS: int = 123 ## Members of `local_tvt`: colours, tiles and map.
const BACK: int = 126
const PLACES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(16, 3), Vector2i(0, 7), Vector2i(16, 9), Vector2i(0, 13), Vector2i(16, 15)]
const PANEL := Vector2i(16, 6)
const TOUCHED := Vector2i(120, 40)
const ICON := Vector2i(24, 16)
const NAME := Vector2i(32, 8)
const LEVEL := Vector2i(0, 24)
const GENDER := Vector2i(96, 8)
const WHITE := Vector2i(15, 2)
const GENDERS: Array[Array] = [[7, Vector2i(5, 6)], [8, Vector2i(3, 4)]] ## The sign's message and its colours.
const TEXTS: int = 178
const LEVEL_TEXT: int = 2
const SOLIDITY := Vector2i(13, 3)
const COLUMNS: int = 2
const DARK: int = -8
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]

var heard: StringName = &""
var at: int = 0
var by_pen: bool = false
var _page: Gen4Page
var _party: Array
var _bar: Gen5TouchBar
var _skin: PackedByteArray
var _egg: PackedByteArray
var _turn: int = 0
var _blink: int = -1
var _is_shown: bool = false ## The cursor of a pen that touched an egg.
var _icons: Array[Gen4Sprite] = []


func _init(page: Gen4Page, party: Array, with_pen: bool) -> void:
	_page = page
	_party = party
	by_pen = with_pen
	var surface: Gen4Surface = page.bottom
	var row: int = Gen4Palette.ROW * 4
	_skin = Nds2d.palette(page.files.unpacked(Gen5CallFace.ARCHIVE, COLOURS))
	_egg = _skin.slice(row * 2, row * 3) + _skin.slice(row, row * 2)
	surface.colours.put(_skin, Row5.PLAIN * Gen4Palette.ROW)
	surface.colours.load(page.files, Gen5CallFace.ARCHIVE, BACK, Row5.BACK, 1)
	for part: Vector2i in [Vector2i(Layer.PANELS, COLOURS), Vector2i(Layer.BACK, BACK)]:
		surface.layer(part.x).load_tiles(page.files, Gen5CallFace.ARCHIVE, part.y + 1)
		surface.layer(part.x).load_map(page.files, Gen5CallFace.ARCHIVE, part.y + 2)
	surface.layer(Layer.BACK).repaint(Rect2i(0, 0, 32, 24), Row5.BACK)
	surface.layer(Layer.PANELS).add_up(SOLIDITY.x, SOLIDITY.y)
	Gen5Common.load_bar(surface, page.data, Layer.WORDS, Row5.BAR)
	_bar = Gen5TouchBar.new(surface, page.data, Gen5CallPage.TOUCH_ROW, {Gen5TouchBar.Round.RETURN: Gen5TouchBar.RETURN_SPOT})
	surface.sprite_colours.put(Gen5Pics.icon_colours(page.data), Row5.ICONS * Gen4Palette.ROW)
	for index: int in PLACES.size():
		if index < party.size():
			_show(index)
		else:
			surface.layer(Layer.PANELS).fill(Rect2i(PLACES[index], PANEL), 0)
	_light()


func _show(index: int) -> void:
	var mon: Dictionary = _party[index]
	var gender: int = Gen4Mon.gender(_page.data, mon)
	var corner: Vector2i = PLACES[index]
	var who: Array = [int(mon["species"]), gender, int(mon["form"]), bool(mon["egg"])]
	var icon: Gen4Sprite = _page.bottom.sprite(Gen5Pics.icon.callv([_page.data] + who), 1, corner * Nds2d.TILE + ICON)
	icon.row = Row5.ICONS + int(Gen5Pics.icon_row.callv([_page.data] + who))
	icon.speed = Gen4Sprite.SPEED
	_icons.append(icon)
	var window: Gen5Window = Gen5Window.open(_page.bottom, _page.data, Layer.WORDS, Rect2i(corner + Vector2i.ONE, PANEL - Vector2i.ONE), Gen5Font.Colours.TALK)
	var texts: PackedStringArray = _page.data.gen4_text(TEXTS)
	window.colours(WHITE.x, WHITE.y, 0)
	window.write(Gen5Font.of(_page.data), Gen5SummaryView.name_of(_page.data, mon), NAME.x, NAME.y)
	if not mon["egg"]:
		window.write(Gen5Font.of(_page.data, Gen5Font.SMALL), Gen4Text.filled(texts[LEVEL_TEXT], {0: mon["level"]}), LEVEL.x, LEVEL.y)
		if gender < GENDERS.size():
			var inks: Vector2i = GENDERS[gender][1]
			window.colours(inks.x, inks.y, 0)
			window.write(Gen5Font.of(_page.data), texts[GENDERS[gender][0]], GENDER.x, GENDER.y)


func _light(on: bool = not by_pen or _is_shown) -> void:
	for index: int in _party.size():
		var row: int = Row5.EGG if _party[index]["egg"] else Row5.PLAIN
		_page.bottom.layer(Layer.PANELS).repaint(Rect2i(PLACES[index], PANEL), Row5.LIT if on and index == at else row)


func attend(on: bool) -> void: ## Whether it is asked, or listens.
	_page.bottom.brightness = 0 if on else DARK
	if on:
		_blink = -1
		_is_shown = false
		_light()


func step(pad: Gen4Pad) -> int: ## The one chosen, [constant LEFT] or [constant NOTHING].
	heard = &""
	_turn = (_turn + Gen5Buttons.PULSE_PACE * 2) & 0xFFFF
	if _blink >= 0:
		_blink += 2
		Gen5CallTopics.shine(_page.bottom.colours, Row5.LIT, _skin, 0)
		_light(_blink / Gen5Buttons.BLINK % 2 == 1 or _blink >= Gen5Buttons.BLINKS)
		return at if _blink >= Gen5Buttons.BLINKS else NOTHING
	Gen5CallTopics.shine(_page.bottom.colours, Row5.LIT, _egg if _party[at]["egg"] else _skin, _turn)
	if _is_shown and _turn >= 0x8000:
		_is_shown = false
		_light()
	var left: bool = _bar.step(pad) != Gen5TouchBar.Round.NONE
	if _bar.pushing() or left:
		heard = _bar.heard
		by_pen = _bar.by_pen
		return LEFT if left else NOTHING
	if not _pen(pad):
		_keys(pad)
	return NOTHING


func _pen(pad: Gen4Pad) -> bool:
	for index: int in _party.size():
		if pad.touched_in(Rect2i(PLACES[index] * Nds2d.TILE, TOUCHED)):
			by_pen = true
			at = index
			_is_shown = true
			_choose()
			return true
	return false


func _keys(pad: Gen4Pad) -> void:
	var is_moved: bool = WAYS.any(pad.again)
	if by_pen:
		if is_moved or pad.hit(PokeButton.A):
			by_pen = false
			heard = Gen5Buttons.MOVED
			_light()
	elif pad.hit(PokeButton.A):
		_choose()
	elif is_moved:
		at = _next(pad)
		_turn = 0
		heard = Gen5Buttons.MOVED
		_light()


func _choose() -> void: ## Not an egg.
	_turn = 0
	if _party[at]["egg"]:
		heard = &"SEQ_SE_BEEP"
		_light()
	else:
		heard = Gen5Buttons.CHOSEN
		_blink = 0


func _next(pad: Gen4Pad) -> int:
	if pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		return posmod(at + (-1 if pad.again(PokeButton.LEFT) else 1), _party.size())
	var rows: int = (_party.size() - at % COLUMNS + 1) / COLUMNS
	return posmod(at / COLUMNS + (-1 if pad.again(PokeButton.UP) else 1), rows) * COLUMNS + at % COLUMNS


func close() -> void:
	for icon: Gen4Sprite in _icons:
		icon.queue_free()
	_bar.close()
	for number: Layer in Layer.values():
		_page.bottom.drop(number)
