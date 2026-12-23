class_name Gen3DexContents
extends Gen3DexKantoPage # FireRed and LeafGreen's table of contents: listing modes, habitats and searches.

const HEADER: String = ""
const HABITATS: Array[String] = ["Grassland POKéMON", "Forest POKéMON", "Water's-edge POKéMON", "Sea POKéMON", "Cave POKéMON", "Mountain POKéMON", "Rough-terrain POKéMON", "Urban POKéMON", "Rare POKéMON"]
const HABITAT_ICONS: Array[String] = ["Grassland", "Forest", "WatersEdge", "Sea", "Cave", "Mountain", "RoughTerrain", "Urban", "Rare"]
const LIST_AT := Vector2i(8, 18)
const ITEM_X: int = 12
const CURSOR_X: int = 4
const CURSOR: String = "▶"
const ICON_AT := Vector2i(168, 88)
const COUNTS_AT := Vector2i(168, 16)

var _rows: Array[Array] = [] # Each row's text, its icon, and what it opens: a habitat, a listing order and whether it is national, or nothing.
var _menu: Gen3RowList
var _unlocked: Array[bool] = []


func _init(owner: Gen3DexScreen) -> void:
	super(owner)
	var national: bool = dex.national_enabled()
	_rows.append_array([["POKéMON LIST", HEADER, null], ["NUMERICAL MODE: KANTO" if national else "NUMERICAL MODE", "Numerical", [Gen3Dex.Order.NUMERICAL, false]]])
	if national:
		_rows.append(["NUMERICAL MODE: NATIONAL", "Numerical", [Gen3Dex.Order.NUMERICAL, true]])
	_rows.append(["POKéMON HABITATS", HEADER, null])
	for habitat: int in HABITATS.size():
		_rows.append([HABITATS[habitat], HABITAT_ICONS[habitat], habitat])
	_rows.append_array([
		["SEARCH", HEADER, null], ["A TO Z MODE", "AtoZ", [Gen3Dex.Order.ALPHABETICAL, national]], ["TYPE MODE", "Type", [Gen3Dex.Order.TYPE, national]],
		["LIGHTEST MODE", "Lightest", [Gen3Dex.Order.LIGHTEST, national]], ["SMALLEST MODE", "Smallest", [Gen3Dex.Order.SMALLEST, national]], ["OTHER", HEADER, null],
		["CLOSE POKéDEX", "Cancel", null],
	])
	var headers: Array[int] = []
	for index: int in _rows.size():
		if _rows[index][1] == HEADER:
			headers.append(index)
	_menu = Gen3RowList.new(_rows.size(), ROWS, Vector2i(0, 1), headers)
	for habitat: int in HABITATS.size():
		_unlocked.append(not Gen3DexHabitats.open_pages(dex, habitat).is_empty())


func title() -> String:
	return "POKéDEX   TABLE OF CONTENTS"


func controls() -> String:
	return "<KEYPAD_ICON 10>PICK <KEYPAD_ICON 0>OK"


func idle() -> void:
	var move: int = int(PokeButton.DOWN in screen._repeated) - int(PokeButton.UP in screen._repeated)
	var row: Array = _rows[_menu.at()]
	if screen.pressed_any([PokeButton.B]) or (row[1] == "Cancel" and screen.pressed_any([PokeButton.A])):
		screen.fade_color = BLACK
		screen.close()
	elif screen.pressed_any([PokeButton.A]):
		_choose(row[2])
	elif move != 0 and _menu.move(move):
		screen.play("select")


func _choose(what: Variant) -> void:
	if what is int:
		if _unlocked[what]:
			screen.turn(Gen3DexHabitats.new(screen, what, self))
		return
	screen.turn(Gen3DexOrder.new(screen, what[0], what[1], self))


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(background(PAPER), Vector2i.ZERO)
	for index: int in mini(ROWS, _rows.size() - _menu.scroll):
		var row: Array = _rows[_menu.scroll + index]
		var header: bool = row[1] == HEADER
		var kind: int = COUNTED if header else LOCKED if row[2] is int and not _unlocked[row[2]] else PLAIN
		write(canvas, LIST_AT + Vector2i(0 if header else ITEM_X, index * ROW_HEIGHT), row[0], kind, Gen3Font.NORMAL)
	write(canvas, LIST_AT + Vector2i(CURSOR_X, _menu.row * ROW_HEIGHT), CURSOR, PLAIN, Gen3Font.NORMAL)
	var name: String = "icon_" + String(_rows[_menu.at()][1])
	canvas.draw(art(name, func() -> Image:
		return Gen3Canvas.tiles(dex.assets.bytes(name), Gen3Canvas.colors(dex.assets.bytes(name + "_palette")), 8)), ICON_AT)
	_draw_counts(canvas)
	draw_bars(canvas)
	if _menu.above():
		draw_arrow(canvas, "up")
	if _menu.below():
		draw_arrow(canvas, "down")
	return canvas.image


func _draw_counts(canvas: Gen3Canvas) -> void: # `DexScreen_InitGfxForTopMenu`.
	var counts: Array[int] = [_events.seen_count(dex.regional_numbers), _events.caught_count(dex.regional_numbers), _events.seen_count(), _events.caught_count()]
	for half: int in 2:
		var word: String = "Owned:" if half == 1 else "Seen:"
		if not dex.national_enabled():
			write(canvas, COUNTS_AT + Vector2i(0, 9 + half * 28), word, PLAIN, Gen3Font.NARROW)
			write(canvas, COUNTS_AT + Vector2i(32, 21 + half * 28), "%3d" % counts[half], COUNTED, Gen3Font.NARROW)
			continue
		var y: int = 2 + half * 35
		write(canvas, COUNTS_AT + Vector2i(0, y), word)
		for line: int in 2:
			write(canvas, COUNTS_AT + Vector2i(8, y + 11 + line * 11), "NATIONAL" if line == 1 else "KANTO")
			write(canvas, COUNTS_AT + Vector2i(52, y + 11 + line * 11), "%3d" % counts[half + line * 2], COUNTED)
