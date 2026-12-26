class_name Gen4HeartGoldPalPadCard
extends RefCounted

## What HeartGold's and SoulSilver's Pal Pad knows of a friend who was met (`ov43_0222D15C`): who they are on the top
## screen, and on the bottom one a page for each tab, the last of which only goes back.

enum Act { NONE, LEAVE, LEFT, RIGHT, UP, DOWN }
enum Align { LEFT, MIDDLE, RIGHT }
const TITLE: int = 13
const FRONTIER: int = 27 ## The place to fly to without which nothing is said of the Battle Frontier.
const MAPS: Dictionary = {"back": 13, "plates": 12, "top": 9} ## By background.
const ACTIVE: int = 34 ## The text of a streak that is over; the one after it is for one that goes on.
const GAMES: int = 755
const GAME_TEXT: int = 48
const MOST_DIGITS: int = 4
const SPECIES: int = -1 ## In place of a text.
const SPECIES_STAT: int = 12
const TABS: Array[Array] = [ ## For each its windows in tiles, then what is written: window, text, place, side, and a field of the friend's or a number at the Battle Frontier; for [constant ACTIVE] the facility.
	[[Rect2i(2, 5, 16, 2), Rect2i(2, 12, 16, 2), Rect2i(19, 5, 8, 5), Rect2i(23, 12, 4, 2)],
			[0, 19, 0, 0, Align.LEFT], [2, 20, 0, 0, Align.LEFT], [2, 22, 0, 0, Align.LEFT, "wins"], [2, 21, 0, 24, Align.LEFT], [2, 22, 0, 24, Align.LEFT, "losses"],
			[1, 23, 0, 0, Align.LEFT], [3, 24, 0, 0, Align.LEFT, "trades"]],
	[[Rect2i(2, 5, 22, 11)],
			[0, 47, 0, 0, Align.LEFT], [0, GAME_TEXT, 0, 24, Align.LEFT, 0], [0, 49, 120, 24, Align.LEFT, "plaza_0"], [0, GAME_TEXT, 0, 48, Align.LEFT, 1],
			[0, 49, 120, 48, Align.LEFT, "plaza_1"], [0, GAME_TEXT, 0, 72, Align.LEFT, 2], [0, 49, 120, 72, Align.LEFT, "plaza_2"]],
	[[Rect2i(5, 5, 11, 2), Rect2i(5, 9, 26, 5)],
			[0, 29, 0, 0, Align.LEFT], [1, ACTIVE, 0, 0, Align.LEFT, 0], [1, 37, 112, 0, Align.MIDDLE, 1], [1, 36, 0, 24, Align.LEFT], [1, 37, 112, 24, Align.MIDDLE, 0]],
	[[Rect2i(2, 1, 14, 2), Rect2i(2, 4, 26, 2), Rect2i(2, 7, 26, 4), Rect2i(2, 12, 26, 2), Rect2i(2, 15, 26, 4)],
			[0, 30, 0, 0, Align.LEFT], [1, 38, 0, 0, Align.LEFT], [1, 40, 208, 0, Align.RIGHT], [2, ACTIVE, 0, 0, Align.LEFT, 1], [2, 37, 112, 0, Align.MIDDLE, 3],
			[2, 43, 0, 0, Align.LEFT, 5], [2, 36, 0, 16, Align.LEFT], [2, 37, 112, 16, Align.MIDDLE, 2], [2, 43, 0, 16, Align.LEFT, 4],
			[3, 39, 0, 0, Align.LEFT], [3, 40, 208, 0, Align.RIGHT], [4, ACTIVE, 0, 0, Align.LEFT, 2], [4, 37, 112, 0, Align.MIDDLE, 7],
			[4, 43, 0, 0, Align.LEFT, 9], [4, 36, 0, 16, Align.LEFT], [4, 37, 112, 16, Align.MIDDLE, 6], [4, 43, 0, 16, Align.LEFT, 8]],
	[[Rect2i(2, 5, 26, 11)],
			[0, 31, 0, 0, Align.LEFT], [0, 41, 104, 20, Align.LEFT], [0, ACTIVE, 0, 48, Align.LEFT, 4], [0, 45, 112, 48, Align.MIDDLE, 23], [0, 44, 168, 48, Align.LEFT, 24],
			[0, 36, 0, 72, Align.LEFT], [0, 45, 112, 72, Align.MIDDLE, 22], [0, 44, 168, 72, Align.LEFT, 26]],
	[[Rect2i(2, 5, 26, 11)],
			[0, 32, 0, 0, Align.LEFT], [0, SPECIES, 0, 24, Align.LEFT], [0, ACTIVE, 0, 48, Align.LEFT, 3], [0, 37, 112, 48, Align.MIDDLE, 11],
			[0, 36, 0, 72, Align.LEFT], [0, 37, 112, 72, Align.MIDDLE, 10]],
	[[Rect2i(2, 5, 26, 11)],
			[0, 33, 0, 0, Align.LEFT], [0, ACTIVE, 0, 24, Align.LEFT, 5], [0, 46, 112, 24, Align.MIDDLE, 31], [0, 36, 0, 48, Align.LEFT], [0, 46, 112, 48, Align.MIDDLE, 30]],
	[[Rect2i(1, 5, 27, 2)], [0, 14, 0, 0, Align.LEFT]],
]
const FEW_TABS: Array[int] = [0, 1, 7]
const TABS_BAR := Rect2i(0, 20, 32, 4)
const TABS_FROM: Array[int] = [20, 12] ## The row of the loose parts it is in: three tabs, or eight.
const TABS_LIT: Array[int] = [24, 16]
const TABS_GONE: int = 28
const FEW_SPANS: Array[Vector2i] = [Vector2i(0, 14), Vector2i(14, 14), Vector2i(28, 4)] ## The first column of each of three, and how many.
const TAB_WIDE: int = 4
const CURSOR_Y: int = 176
const TAB_ARROWS: Array[Vector2i] = [Vector2i(244, 24), Vector2i(244, 136)]
const TAB_ARROW_LOOKS: int = 9
const TOUCH_ARROWS: Array[Rect2i] = [Rect2i(236, 8, 32, 32), Rect2i(236, 120, 32, 32)]
const SLIDE_STEPS: int = 4
const SLIDE: int = 256
const HELD_WAIT: int = 4
const PICTURE_ROW: int = 15
const PICTURE := Rect2i(4, 4, 10, 10)
const WHITE := Vector2i(15, 2)
const TOLD: Dictionary = { ## The top screen's windows, by the text of each.
	13: Rect2i(1, 0, 24, 3), 18: Rect2i(25, 1, 6, 2), 17: Rect2i(22, 6, 9, 2), 15: Rect2i(1, 17, 6, 2), 16: Rect2i(9, 17, 8, 2), 27: Rect2i(1, 21, 17, 2), 28: Rect2i(19, 21, 11, 2),
}

var page: Gen4HeartGoldPalPadPage
var places: Array[int]
var friend: int = 0
var tab: int = 0
var _tabs: Array[int] = []
var _parts: Dictionary
var _windows: Array[Gen4Window] = [] ## Of the page that is shown.
var _above: Array[Gen4Window] = []


func _init(shown_on: Gen4HeartGoldPalPadPage, all: Array[int]) -> void:
	page = shown_on
	places = all
	_parts = page.pieces(Gen4HeartGoldPalPadRoster.PARTS)
	_tabs.assign(range(TABS.size()) if page.state.flag(Gen4FieldFlags.FLY_POINTS + FRONTIER) else FEW_TABS)


func run(first: int) -> int: ## Until it is left; answers whom it showed last.
	friend = first
	_open()
	var held: bool = false
	while true:
		await page.clock.stepped
		if not page.pad.down(PokeButton.UP) and not page.pad.down(PokeButton.DOWN):
			held = false
		var act: Act = _hear(page.pad)
		match act:
			Act.LEAVE:
				page.sound(page.shape["decide"])
				await page.clock.stepped
				_leave()
				return friend
			Act.LEFT, Act.RIGHT: await _slide(-1 if act == Act.LEFT else 1)
			Act.UP, Act.DOWN:
				page.press_arrow(int(act == Act.DOWN))
				await page.clock.steps(HELD_WAIT if held else 1)
				held = await _go(-1 if act == Act.UP else 1)
	return friend


func _hear(pad: Gen4Pad) -> Act:
	if pad.touched:
		var act: Act = _touch(pad.touch)
		if act != Act.NONE:
			return act
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		return Act.LEAVE
	for way: Array in [[PokeButton.LEFT, PokeButton.L, -1], [PokeButton.RIGHT, PokeButton.R, 1]]:
		if pad.again(way[0]) or pad.again(way[1]):
			tab = posmod(tab + int(way[2]), _tabs.size())
			return Act.LEFT if way[2] < 0 else Act.RIGHT
	return Act.UP if pad.down(PokeButton.UP) else Act.DOWN if pad.down(PokeButton.DOWN) else Act.NONE


func _touch(at: Vector2i) -> Act:
	for side: int in TOUCH_ARROWS.size():
		if TOUCH_ARROWS[side].has_point(at):
			return Act.DOWN if side == 1 else Act.UP
	for wanted: int in _tabs.size():
		var span: Vector2i = _span(wanted) * Nds2d.TILE
		if not Rect2i(span.x, TABS_BAR.position.y * Nds2d.TILE, span.y, TABS_BAR.size.y * Nds2d.TILE).has_point(at):
			continue
		var before: int = tab
		tab = wanted
		return Act.LEAVE if wanted == _tabs.size() - 1 else Act.NONE if wanted == before else Act.LEFT if wanted < before else Act.RIGHT
	return Act.NONE


func _span(which: int) -> Vector2i: ## The first column of a tab, and how many.
	return FEW_SPANS[which] if _tabs.size() == FEW_SPANS.size() else Vector2i(which * TAB_WIDE, TAB_WIDE)


func _go(way: int) -> bool: ## To the next one who was met.
	var index: int = places.find(friend)
	for step: int in places.size() - 1:
		index = posmod(index + way, places.size())
		if page.friends.has_met(places[index]):
			friend = places[index]
			page.sound(page.shape["move"])
			_clear()
			await page.clock.steps(page.shape["rest"])
			_open()
			return true
	return false


# --- What is drawn --------------------------------------------------------------------------------------------------

func _open() -> void:
	page.top.layer(Gen4HeartGoldPalPadPage.TOP_PLATES).load_map(page.files, page.archive, MAPS["top"])
	for place: String in ["back", "plates"]:
		page.sheet.layer(page.shape[place]).load_map(page.files, page.archive, MAPS[place])
	page.sheet.set_priority(page.shape["plates"], 0)
	_tell_above()
	_windows = _write(0)
	_draw_tabs(-1)
	_point()
	page.place_arrows(TAB_ARROW_LOOKS, TAB_ARROWS)
	page.show_arrows(true)


func _clear() -> void: ## The words, before those of somebody else.
	_drop(_windows)
	_drop(_above)


func _leave() -> void:
	_clear()
	page.wipe_page()
	page.top.layer(Gen4HeartGoldPalPadPage.TOP_PLATES).clear()
	page.sheet.layer(page.shape["back"]).load_map(page.files, page.archive, page.shape["back_map"])
	page.sheet.set_priority(page.shape["plates"], 2)
	page.show_arrows(false)
	page.place_arrows(Gen4HeartGoldPalPadPage.ARROW_LOOKS, Gen4HeartGoldPalPadPage.ARROW_PLACES)


func _drop(windows: Array[Gen4Window]) -> void:
	for window: Gen4Window in windows:
		page.drop(window)
	windows.clear()


func _point() -> void:
	var span: Vector2i = _span(tab)
	page.point(1 if span.y > TAB_WIDE else 2, Vector2i(span.x * Nds2d.TILE + span.y * Nds2d.TILE / 2, CURSOR_Y), 0)


func _draw_tabs(lit: int) -> void: ## -1 for none.
	var many: int = int(_tabs.size() > FEW_SPANS.size())
	_put(Rect2i(Vector2i(0, TABS_FROM[many]), TABS_BAR.size), TABS_BAR.position)
	if lit >= 0:
		var span: Vector2i = _span(lit)
		_put(Rect2i(span.x, TABS_LIT[many], span.y, TABS_BAR.size.y), Vector2i(span.x, TABS_BAR.position.y))


func _put(from: Rect2i, to: Vector2i) -> void:
	page.sheet.layer(page.shape["plates"]).copy_map(_parts["entries"], _parts["width"], from, to)


func _slide(way: int) -> void: ## The next page comes in beside this one, under the same frame.
	_point()
	_draw_tabs(tab)
	await page.clock.stepped
	page.hold_arrows(true)
	page.sound(&"SEQ_SE_DP_SELECT5")
	var coming: Array[Gen4Window] = _write(SLIDE * way)
	for step: int in range(1, SLIDE_STEPS + 1):
		await page.clock.stepped
		for window: Gen4Window in _windows + coming:
			window.position.x -= SLIDE / SLIDE_STEPS * way
	await page.clock.stepped
	_drop(_windows)
	_windows = coming
	page.hold_arrows(false)
	_draw_tabs(-1)


func _write(column: int) -> Array[Gen4Window]:
	var out: Array[Gen4Window] = []
	var rows: Array = TABS[_tabs[tab]]
	for area: Rect2i in rows[0]:
		var window: Gen4Window = page.sheet.window(page.shape["text"], area, page.shape["text_row"])
		window.fill(0)
		window.colours(Gen4PalPadPage.INK.x, Gen4PalPadPage.INK.y, 0)
		window.position.x += column
		out.append(window)
	for row: Array in rows.slice(1):
		_tell(out[row[0]], row)
	return out


func _tell(window: Gen4Window, row: Array) -> void:
	var entry: int = row[1]
	var what: Variant = row[5] if row.size() > 5 else null
	var font: Gen4Font = Gen4Font.of(page.data, Gen4Font.MESSAGE)
	var words: String
	match entry:
		SPECIES:
			font = Gen4Font.of(page.data)
			words = page.data.gen4_names(&"species_names")[page.friends.stat(friend, SPECIES_STAT)]
		ACTIVE: words = page.text(entry + int(page.friends.is_active(friend, what)))
		GAME_TEXT: words = page.text(entry, {0: page.data.gen4_text(GAMES)[what]})
		_: words = page.text(entry, {} if what == null else {0: _figures(what)})
	var wide: int = font.text_width(words)
	window.write(font, words, int(row[2]) - [0, (wide + 1) / 2, wide][row[4]], row[3])


func _figures(what: Variant) -> String:
	var value: int = page.friends.value(friend, what) if what is String else page.friends.stat(friend, what)
	return Gen4SummaryText.padded(value, MOST_DIGITS)


func _tell_above() -> void:
	var met: Array[int] = places.filter(page.friends.has_met)
	var given: Dictionary = {0: page.friends.given(friend)}
	_put_above(TITLE, given, WHITE, 4)
	_put_above(18, {0: str(met.find(friend) + 1), 1: str(met.size())}, WHITE)
	_put_above(17, given, Gen4PalPadPage.GENDER_INKS[mini(page.friends.value(friend, "gender"), Gen4Friends.UNMET)])
	_put_above(15, {}, WHITE)
	_put_above(16, {0: page.friends.own_name(friend)}, Gen4PalPadPage.INK)
	_put_above(27, {}, WHITE)
	if page.friends.value(friend, "day") != 0:
		_put_above(28, page.dated(friend), Gen4PalPadPage.INK)
	var portrait: Array = page.portrait(friend)
	page.top.colours.put(portrait[1], PICTURE_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	var picture: Gen4Window = page.top.window(0, PICTURE, PICTURE_ROW)
	picture.fill(0)
	picture.put_image((portrait[0] as Gen4Cells).image(0), Vector2i.ZERO)
	_above.append(picture)


func _put_above(entry: int, slots: Dictionary, inks: Vector2i, y: int = 0) -> void:
	var window: Gen4Window = page.top.window(0, TOLD[entry], Gen4HeartGoldPalPadPage.TOP_TEXT_ROW)
	window.fill(0)
	window.colours(inks.x, inks.y, 0)
	window.write(Gen4Font.of(page.data, Gen4Font.MESSAGE), page.text(entry, slots), 0, y)
	_above.append(window)
