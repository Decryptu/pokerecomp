class_name Gen3BerryTagScreen
extends Gen3MenuScreen # berry_tag_screen.c, which only Hoenn has: what is known of option `item`, a berry. UP and DOWN go through the bag's others and move its cursor along; the result names the last one shown.

const SCROLL: int = 16 # The pixels a frame while another berry comes by.
const TURN: int = 256
const SPAN := Vector2i(30, 32) # The cells of the sheet that scrolls past.
const FLOOR_TILE: int = 0x42
const FLOOR_BANKS: Array[int] = [4, 5] # By the player's gender.
const PICTURE_AT := Vector2i(32, 40)
const CIRCLES_AT: Dictionary = {&"ruby": Vector2i(32, 83), &"emerald": Vector2i(32, 84)}
const CIRCLE_CELLS: Dictionary = {&"ruby": 4, &"emerald": 8}
const CIRCLE_STEP: int = 40
const FLAVORS: int = 5
const NAME_AT := Vector2i(88, 32)
const RUBY_NAME: Array[Vector2i] = [Vector2i(96, 32), Vector2i(112, 32)] # Its number, then the name.
const FACTS_AT := Vector2i(88, 56) # SIZE, then FIRM a line below.
const FACT_COLUMN: int = 40
const LINES_AT := Vector2i(32, 112)
const TITLE := Rect2i(16, 0, 64, 16)
const TITLE_COLORS: Array[int] = [15, 14, 13]
const PARTS: Array[StringName] = [&"name", &"picture", &"facts", &"flavors", &"lines"]
const CHANGES: Dictionary = { # Each part changes while it is out of sight, by the steps scrolled; Ruby changes everything at once.
	&"ruby": {1: {9: [&"name", &"picture", &"facts", &"flavors", &"lines"]}, -1: {9: [&"name", &"picture", &"facts", &"flavors", &"lines"]}},
	&"emerald": {1: {4: [&"name"], 5: [&"picture"], 8: [&"facts"], 9: [&"flavors"], 12: [&"lines"]}, -1: {5: [&"lines"], 6: [&"flavors"], 9: [&"facts"], 10: [&"picture"], 12: [&"name"]}},
}

var berries: Array[int] = [] # The items to go through.
var list: Gen3ListMenu
var parts: Dictionary = {} # The berry each part of the sheet tells of.
var _assets: Gen3Assets
var _offset: int = 0
var _way: int = 0
var _images: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	_assets = data.gen3_assets(&"berry_tag")
	var item: int = int(options.get("item", Gen3Bag.FIRST_BERRY))
	berries.assign(events.bag.contents(&"berries").map(func(row: Vector2i) -> int: return row.x))
	if item not in berries:
		berries.assign([item])
	list = Gen3ListMenu.new(berries.size() + 1, Gen3BagView.LAYOUTS[engine]["rows"], _places().get(&"berries", Vector2i.ZERO), engine != &"ruby")
	while list.at() != berries.find(item):
		list.move(signi(berries.find(item) - list.at()))
	for part: StringName in PARTS:
		parts[part] = item
	fade_in(_run)


func _places() -> Dictionary: # Where the bag was left.
	return events.bag.places.get_or_add(engine, {})


func item() -> int:
	return berries[list.at()]


func _run() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		leave({"item": item()})
	elif PokeButton.UP in repeated:
		_turn(-1)
	elif PokeButton.DOWN in repeated:
		_turn(1)


func _turn(way: int) -> void:
	if not list.at() + way in range(berries.size()):
		return
	sound("select")
	list.move(way)
	if berries.size() > 1:
		_places()[&"berries"] = list.place()
	_way = way
	task(_roll)


func _roll() -> void:
	_offset += SCROLL
	for part: StringName in CHANGES[engine][_way].get(_offset / SCROLL, []):
		parts[part] = item()
	if _offset == TURN:
		_offset = 0
		task(_run)


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_cached(&"floor", _floor), Vector2i.ZERO)
	var top: int = -_offset * _way
	for name: StringName in [&"paper"] + PARTS:
		var picture: Image = _cached([name, parts.get(name, 0)], Callable(self, "_draw_" + name).bind(int(parts.get(name, Gen3Bag.FIRST_BERRY)) - Gen3Bag.FIRST_BERRY))
		canvas.draw(picture, Vector2i(0, top))
		if top != 0:
			canvas.draw(picture, Vector2i(0, top - TURN * signi(top)))
	canvas.draw(_cached(&"cover", _cover), Vector2i.ZERO)


func _cached(key: Variant, make: Callable) -> Image:
	if not _images.has(key):
		_images[key] = make.call()
	return _images[key]


func _palette() -> PackedInt32Array:
	return Gen3Canvas.colors(_assets.bytes("palette"))


func _floor() -> Image:
	var out := Gen3Canvas.new()
	var tile: Image = Gen3Canvas.tiles(_assets.bytes("tiles"), _palette(), 1, FLOOR_TILE, 1, FLOOR_BANKS[clampi(events.gender, 0, 1)])
	for at: int in 30 * 20:
		out.draw(tile, Vector2i(at % 30, at / 30) * 8)
	return out.image


func _sheet() -> Gen3Canvas:
	return Gen3Canvas.new(Gen3Canvas.CLEAR, SPAN * 8)


func _map(name: String) -> Image:
	return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes(name), _palette(), SPAN, {"stride": 32})


func _draw_paper(_berry: int) -> Image:
	return _map("paper_map")


func _cover() -> Image: # What stays put over the scrolling sheet, with Emerald's title written in.
	var out := Gen3Canvas.new(Gen3Canvas.CLEAR)
	out.draw(_map("cover_map"), Vector2i.ZERO)
	if engine == &"emerald":
		var ink: PackedInt32Array = _pick(TITLE_COLORS)
		out.fill(TITLE, ink[0])
		font.draw_centered(out.image, Rect2i(TITLE.position + Vector2i(0, 1), TITLE.size), words("tag_title"), PackedInt32Array([ink[1], ink[2]]))
	return out.image


func _pick(entries: Array[int]) -> PackedInt32Array:
	var palette: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("text_palette"), true)
	return PackedInt32Array(entries.map(func(entry: int) -> int: return palette[entry]))


func _write(target: Image, at: Vector2i, text: String) -> void:
	var emerald: bool = engine == &"emerald"
	font.draw(target, at + Vector2i(0, int(emerald)), text, _pick([2, 3]) if emerald else pair(colors(&"text"), metrics["ink"]))


func _row(berry: int) -> PackedByteArray:
	return _assets.bytes("berries").slice(berry * Gen3BerryTagAssets.ROW_BYTES, (berry + 1) * Gen3BerryTagAssets.ROW_BYTES)


func _draw_name(berry: int) -> Image:
	var out: Image = _sheet().image
	var name: String = Gen3Text.decode_fixed(data.id, _row(berry), 0, Gen3BerryTagAssets.NAME_BYTES)
	var number: String = "%02d" % (berry + 1)
	if engine == &"emerald":
		_write(out, NAME_AT, words("tag_number", {1: number, 2: name}))
	else:
		_write(out, RUBY_NAME[0], number)
		_write(out, RUBY_NAME[1], name)
	return out


func _draw_picture(berry: int) -> Image:
	var out: Gen3Canvas = _sheet()
	out.draw(Gen3Canvas.tiles(_assets.bytes("picture_%d" % berry), Gen3Canvas.colors(_assets.bytes("colors_%d" % berry)), 6), PICTURE_AT)
	return out.image


func _draw_facts(berry: int) -> Image:
	var out: Image = _sheet().image
	var row: PackedByteArray = _row(berry)
	var firmness: int = row[Gen3BerryTagAssets.FIRMNESS_AT]
	_write(out, FACTS_AT, words("tag_size"))
	_write(out, FACTS_AT + Vector2i(FACT_COLUMN, 0), measure(row.decode_u16(Gen3BerryTagAssets.SIZE_AT)))
	_write(out, FACTS_AT + Vector2i(0, 16), words("tag_firm"))
	_write(out, FACTS_AT + Vector2i(FACT_COLUMN, 16), words("tag_unknown" if firmness == 0 else "tag_firm_%d" % firmness))
	return out


func measure(millimeters: int) -> String: # In inches, rounded to a tenth.
	if millimeters == 0:
		return words("tag_unknown")
	var inches: int = millimeters * 1000 / 254
	if inches % 10 > 4:
		inches += 10
	return words("tag_measure", {1: inches / 100, 2: inches % 100 / 10})


func _draw_flavors(berry: int) -> Image: # A ring around each flavour the berry has.
	var out: Gen3Canvas = _sheet()
	var row: PackedByteArray = _row(berry)
	var cells: int = CIRCLE_CELLS[engine]
	var circle: Image = Gen3Canvas.tiles(_assets.bytes("circle"), _palette(), cells, 0, cells * cells)
	for flavor: int in FLAVORS:
		if row[Gen3BerryTagAssets.FLAVORS_AT + flavor] != 0:
			out.draw(circle, CIRCLES_AT[engine] + Vector2i(flavor * CIRCLE_STEP, 0))
	return out.image


func _draw_lines(berry: int) -> Image:
	var out: Image = _sheet().image
	var bytes: PackedByteArray = _assets.bytes("lines_%d" % berry)
	var at: int = 0
	for line: int in 2:
		var length: int = Gen3Text.span(data.id, bytes, at, bytes.size())
		_write(out, LINES_AT + Vector2i(0, line * 16), Gen3Text.decode_fixed(data.id, bytes, at, length))
		at += length
	return out
