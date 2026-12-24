class_name Gen3DexOrder
extends Gen3DexKantoPage # FireRed and LeafGreen's species in one listing order.

const LIST_AT := Vector2i(16, 18)
const NAME_X: int = 56
const CURSOR_X: int = 4
const NUMBER_X: int = 12
const BALL_X: int = 40
const TYPES_X: int = 120
const UNSEEN: String = "-----"

var entries: Array[int] = []
var menu: Gen3RowList
var _order: Gen3Dex.Order
var _national: bool
var _contents: Gen3DexKantoPage


func _init(owner: Gen3DexScreen, order: Gen3Dex.Order, in_national: bool, contents: Gen3DexKantoPage) -> void:
	super(owner)
	_order = order
	_national = in_national
	_contents = contents
	entries = dex.entries(in_national, order)
	menu = Gen3RowList.new(entries.size(), ROWS, screen.places.get(in_national, Vector2i.ZERO) if order == Gen3Dex.Order.NUMERICAL else Vector2i.ZERO)


func title() -> String:
	return "POKéMON LIST" if _order == Gen3Dex.Order.NUMERICAL else "SEARCH"


func controls() -> String:
	return "<KEYPAD_ICON 10>PICK <KEYPAD_ICON 0>OK <KEYPAD_ICON 1>CANCEL"


func idle() -> void:
	var move: int = int(PokeButton.DOWN in screen._repeated) - int(PokeButton.UP in screen._repeated)
	var leap: int = int(PokeButton.RIGHT in screen._repeated) - int(PokeButton.LEFT in screen._repeated)
	if screen.pressed_any([PokeButton.B]):
		if _order == Gen3Dex.Order.NUMERICAL:
			screen.places[_national] = menu.place()
		screen.turn(_contents)
	elif screen.pressed_any([PokeButton.A]):
		_open()
	elif move != 0 and menu.move(move) or move == 0 and leap != 0 and menu.leap(leap):
		screen.play("select")


func _open() -> void:
	if entries.is_empty() or not dex.seen(entries[menu.at()]):
		return
	var species: int = entries[menu.at()]
	if _order == Gen3Dex.Order.NUMERICAL:
		var next := Gen3DexData.new(screen, species, self)
		screen.turn(next, [screen.call_once(next.cry.bind(species))])
		return
	var habitats := Gen3DexHabitats.holding(screen, species, self)
	if habitats != null:
		screen.turn(habitats)


func leave_data() -> void:
	screen.turn(self)


func next_seen(step: int) -> int: # Moves the cursor on to it; the species it leaves when there is none.
	var index: int = menu.at() + step
	while index >= 0 and index < entries.size():
		if dex.seen(entries[index]):
			menu.seek(index)
			return entries[index]
		index += step
	return entries[menu.at()]


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(background(PAPER), Vector2i.ZERO)
	for index: int in menu.shown:
		_draw_row(canvas, entries[menu.scroll + index], LIST_AT + Vector2i(0, index * ROW_HEIGHT))
	if not entries.is_empty():
		write(canvas, LIST_AT + Vector2i(CURSOR_X, menu.row * ROW_HEIGHT), Gen3DexContents.CURSOR, PLAIN, Gen3Font.NORMAL)
	draw_bars(canvas)
	if menu.above():
		draw_arrow(canvas, "up")
	if menu.below():
		draw_arrow(canvas, "down")
	return canvas.image


func _draw_row(canvas: Gen3Canvas, species: int, at: Vector2i) -> void: # `ItemPrintFunc_OrderedListMenu`.
	write_number(canvas, at + Vector2i(NUMBER_X, 0), species)
	write(canvas, at + Vector2i(NAME_X, 0), dex.species_name(species) if dex.seen(species) else UNSEEN, PLAIN, Gen3Font.NORMAL)
	if dex.caught(species):
		canvas.draw(icon(0, 12, 0), at + Vector2i(BALL_X, 0))
		draw_types(canvas, at + Vector2i(TYPES_X, 0), species)
