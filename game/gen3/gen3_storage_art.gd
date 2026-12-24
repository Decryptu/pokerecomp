class_name Gen3StorageArt
extends RefCounted # The PC boxes' pictures out of the cartridge: panels, wallpapers, cursor and popup, each built once.

const PANEL_BASE: Dictionary = {&"ruby": 0x280, &"firered": 0x100, &"emerald": 0x100} # BG1's tile numbers its sheets start at.
const RUBY_MISC_BASE: int = 0x340
const RUBY_SCROLL_BASE: int = 0x100
const PARTY_CELLS := Vector2i(12, 22)
const CLOSE_CELLS := Vector2i(9, 2)
const SLOT_CELLS := Vector2i(4, 3)
const SLOT_COLUMN: int = 7
const WALLPAPER_CELLS := Vector2i(20, 18)
const RUBY_SOURCES: Dictionary = { # Where Ruby's one 32-wide party map keeps the parts later engines store apart.
	"close": Vector2i(12, 0), "filled": Vector2i(12, 4), "empty": Vector2i(16, 4),
}
const RUBY_TEXT_ENTRIES: Dictionary = {1: 1, 2: 1, 3: 5, 4: 12, 5: 13, 6: 10, 7: 11, 15: 2} # Palette 15's own entries, copied out of the standard window's.
const TITLE_INK: Array[int] = [0x7FFF, 0x1CE7] # `sBoxTitleColors`: one pair for every wallpaper.
const TITLE_SIZE := Vector2i(64, 16)
const FRIENDS_ICON: int = 0x800 # Where the icon lies in a friends' wallpaper's tiles, in bytes.

var engine: StringName
var assets: Gen3Assets
var font: Gen3Font
var panel_colors := PackedInt32Array() # BG palettes 0 to 3 as the panel's map numbers them.
var text_colors := PackedInt32Array() # BG palette 15.
var item_ink := PackedInt32Array()
var info_ink: Dictionary = {} # Text and shadow by gender.
var friends: Dictionary = {} # [method Gen3Walda.of]'s wallpaper.
var _cache: Dictionary = {}


func _init(data: GameData, engine_name: StringName, items: bool = false) -> void:
	engine = engine_name
	assets = data.gen3_assets(&"storage")
	font = Gen3Font.new(data.gen3_assets(&"ui"), engine)
	var scroll: PackedByteArray = assets.bytes("scroll_items_palette" if items else "scroll_palette")
	for bank: String in ["palette_0", "palette_1", "palette_2", "palette_3"]:
		panel_colors.append_array(Gen3Canvas.colors(assets.bytes(bank) if assets.has(bank) else scroll))
	var window: PackedInt32Array = Gen3Canvas.colors(assets.bytes("window_palette"), true)
	text_colors = window
	if engine == &"ruby":
		text_colors = PackedInt32Array()
		text_colors.resize(16)
		for entry: int in RUBY_TEXT_ENTRIES:
			text_colors[entry] = window[RUBY_TEXT_ENTRIES[entry]]
	item_ink = PackedInt32Array([text_colors[2], text_colors[3]])
	var ink: PackedInt32Array = text_colors if engine == &"ruby" else Gen3Canvas.colors(scroll, true)
	info_ink = {
		Gen3Mon.GENDER_MALE: PackedInt32Array([ink[4], ink[5]]), Gen3Mon.GENDER_FEMALE: PackedInt32Array([ink[6], ink[7]]),
		Gen3Mon.GENDERLESS: PackedInt32Array([ink[15], ink[1]] if engine == &"ruby" else [ink[2], ink[3]]),
	}


func _cached(key: Array, make: Callable) -> Image:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


func _sprite(tiles: String, palette: String, size: Vector2i, first: int) -> Image: # One OAM frame of 1D tiles.
	return _cached([tiles, palette, size, first], func() -> Image:
		return Gen3Canvas.tiles(assets.bytes(tiles), Gen3Canvas.colors(assets.bytes(palette)), size.x / 8, first, size.x * size.y / 64))


func scrolling() -> Image: # BG3, a full 256x256 turn.
	return _cached(["scroll"], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(assets.bytes("scroll_palette")) if engine == &"ruby" else panel_colors.slice(48)
		var map: PackedByteArray = assets.bytes("scroll_map")
		return Gen3Canvas.tilemap(assets.bytes("scroll_tiles"), map, colors, Vector2i(32, mini(map.size() / 64, 32)), {"bank": map.decode_u16(0) >> 12, "base": RUBY_SCROLL_BASE if engine == &"ruby" else 0}))


func wallpaper(index: int) -> Image:
	if index == Gen3Storage.FRIENDS:
		return _cached(["friends", friends["pattern"], friends["icon"], friends["colors"]], _paint_friends)
	return _cached(["wallpaper", index], func() -> Image:
		return Gen3Canvas.tilemap(assets.bytes("wallpaper_tiles_%d" % index), assets.bytes("wallpaper_map_%d" % index),
			Gen3Canvas.colors(assets.bytes("wallpaper_palette_%d" % index)), WALLPAPER_CELLS, {"bank": 0 if engine == &"ruby" else 1}))


func _paint_friends() -> Image: # The pattern in the phrase's two colours, its icon among the tiles.
	var tiles: PackedByteArray = assets.bytes("friends_tiles_%d" % int(friends["pattern"])).duplicate()
	var icon: PackedByteArray = assets.bytes("friends_icon_%d" % int(friends["icon"]))
	for at: int in mini(icon.size(), tiles.size() - FRIENDS_ICON):
		tiles[FRIENDS_ICON + at] = icon[at]
	var palette: PackedByteArray = assets.bytes("friends_palette_%d" % int(friends["pattern"])).duplicate()
	for index: int in 4:
		palette.encode_u16((1 + index % 2 + index / 2 * 16) * 2, int(friends["colors"][index % 2]))
	return Gen3Canvas.tilemap(tiles, assets.bytes("friends_map_%d" % int(friends["pattern"])), Gen3Canvas.colors(palette), WALLPAPER_CELLS, {"bank": 1})


func _panel_tiles() -> PackedByteArray: # Every BG1 sheet at its own tile number.
	var out := PackedByteArray()
	if engine != &"ruby":
		return assets.bytes("menu_tiles")
	out.append_array(assets.bytes("header_tiles"))
	out.resize((RUBY_MISC_BASE - int(PANEL_BASE[engine])) * GbaTiles.TILE_BYTES)
	out.append_array(assets.bytes("menu_tiles"))
	return out


func _cells(map: PackedByteArray, size: Vector2i, stride: int, from: Vector2i) -> Image:
	return Gen3Canvas.tilemap(_panel_tiles(), map, panel_colors, size, {"base": int(PANEL_BASE[engine]), "stride": stride, "from": from})


func panel(displayed: bool) -> Image: # The left column, its header lit while a Pokémon shows.
	return _cached(["panel", displayed], func() -> Image:
		if engine == &"ruby":
			var out: Image = _cells(assets.bytes("panel_map"), Vector2i(10, 20), 32, Vector2i.ZERO)
			var header: Image = _cells(assets.bytes("panel_map"), Vector2i(8, 2), 32, Vector2i(1 if displayed else 10, 0))
			out.blit_rect(header, Rect2i(0, 0, 64, 16), Vector2i(8, 0))
			return out
		var sheet: PackedByteArray = assets.bytes("panel_map")
		var whole: Image = _cells(sheet, Vector2i(10, 20), 32, Vector2i.ZERO)
		var strip: Image = _cells(assets.bytes("header_map"), Vector2i(8, 2), 8, Vector2i(0, 0 if displayed else 2))
		whole.blit_rect(strip, Rect2i(0, 0, 64, 16), Vector2i(8, 0))
		return whole)


func party_panel(filled: int) -> Image: # The sliding column with [param filled] of its five side slots taken.
	return _cached(["party", filled], func() -> Image:
		var ruby: bool = engine == &"ruby"
		var out: Image = _cells(assets.bytes("party_map"), PARTY_CELLS, 32 if ruby else PARTY_CELLS.x, Vector2i.ZERO)
		for slot: int in Gen3Mon.PARTY_SIZE - 1:
			var part: String = "filled" if slot < filled else "empty"
			var cell: Image = _cells(assets.bytes("party_map" if ruby else "slot_" + part), SLOT_CELLS, 32 if ruby else SLOT_CELLS.x,
				RUBY_SOURCES[part] if ruby else Vector2i.ZERO)
			out.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(SLOT_COLUMN, slot * SLOT_CELLS.y + 1) * 8)
		return out)


func close_button(lit: bool) -> Image:
	return _cached(["close", lit], func() -> Image:
		var from := Vector2i(0, 2 if lit else 0)
		if engine == &"ruby":
			return _cells(assets.bytes("party_map"), CLOSE_CELLS, 32, from + RUBY_SOURCES["close"])
		return _cells(assets.bytes("close_map"), CLOSE_CELLS, CLOSE_CELLS.x, from))


func title(text: String) -> Image: # The box name's two 32x16 sprites.
	return _cached(["title", text], func() -> Image:
		var out: Image = Image.create_empty(TITLE_SIZE.x, TITLE_SIZE.y, false, Image.FORMAT_RGBA8)
		font.draw(out, Vector2i(0, {&"ruby": 0, &"firered": 2, &"emerald": 1}[engine]), text, PackedInt32Array(TITLE_INK.map(Gen3FieldVram.rgba)))
		return out)


func arrow(right: bool) -> Image:
	return _sprite("arrow_tiles", "arrow_palette" if engine == &"ruby" else "misc_palette", Vector2i(8, 16), 2 if right else 0)


func hand(frame: int, auto: bool, flipped: bool) -> Image: # Frames of 32x32: 0 and 1 bounce, 2 open, 3 a fist. The yellow hand acts without a menu.
	var palette: String = ("misc_palette" if auto else "hand_palette") if engine == &"ruby" else ("hand_palette" if auto else "misc_palette")
	var image: Image = _sprite("hand_tiles", palette, Vector2i(32, 32), frame * 16)
	if not flipped:
		return image
	return _cached(["flipped", palette, frame], func() -> Image:
		var out: Image = image.duplicate()
		out.flip_y()
		return out)


func shadow() -> Image:
	return _sprite("hand_shadow", "hand_palette" if engine == &"ruby" else "misc_palette", Vector2i(16, 16), 0)


func waveform(frame: int) -> Image: # Two tiles a frame.
	return _sprite("waveform_tiles", "waveform_palette" if engine == &"ruby" else "misc_palette", Vector2i(16, 8), frame * 2)


func marks(combination: int) -> Image:
	return _sprite("marks_tiles", "marks_palette", Vector2i(32, 8), combination * 4)


func words(label: String, name: PackedByteArray = PackedByteArray()) -> PackedByteArray: # One of the section's texts with its buffer filled; Ruby joins the name on by hand (`sub_80986E8`'s kinds).
	var text: PackedByteArray = assets.bytes(label)
	var letters: PackedByteArray = name.slice(0, name.find(Gen3Text.EOS)) if name.has(Gen3Text.EOS) else name
	if letters.is_empty():
		return text
	if engine == &"ruby":
		return text.slice(0, text.size() - 2) + letters + text.slice(text.size() - 2) if label == "text_bye_bye" else letters + text
	var at: int = text.find(0xF7)
	return text.slice(0, at) + letters + text.slice(at + 2) if at >= 0 else text


func item_window(canvas: Gen3Canvas, cells: Vector2i) -> void: # `DrawItemInfoWindow`: an edge above, one on the right and the corner between; the lower edge falls below the screen.
	canvas.fill(Rect2i(0, 8, cells.x * 8, cells.y * 8), text_colors[1])
	var edge: Image = Gen3Canvas.tiles(assets.bytes("item_frame"), text_colors, 4)
	for column: int in cells.x:
		canvas.draw(edge, Vector2i(column * 8, 0), Rect2i(0, 0, 8, 8))
	canvas.draw(edge, Vector2i(cells.x * 8, 0), Rect2i(16, 0, 8, 8))
	for row: int in cells.y:
		canvas.draw(edge, Vector2i(cells.x, row + 1) * 8, Rect2i(8, 0, 8, 8))


func popup() -> Image: # `ChooseBoxMenu_CreateSprites` without its arrows and text, at (120, 64).
	var palette: String = "choose_palette" if engine == &"ruby" else "hand_palette"
	return _cached(["popup"], func() -> Image:
		var out := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(80, 64))
		out.draw(_sprite("choose_center", palette, Vector2i(64, 64), 0), Vector2i(8, 0))
		for side: int in 2:
			out.draw(_sprite("choose_sides", palette, Vector2i(8, 32), side * 6), Vector2i(side * 72, 0))
			out.draw(_sprite("choose_sides", palette, Vector2i(8, 16), side * 6 + 4), Vector2i(side * 72, 32))
		return out.image)
