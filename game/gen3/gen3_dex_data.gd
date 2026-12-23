class_name Gen3DexData
extends Gen3DexKantoPage # FireRed and LeafGreen's page of one species, and the areas it lives in.

const FULL_CELLS := Rect2i(1, 3, 28, 14)
const FULL_DIVIDER: int = 11
const PICTURE_AT := Vector2i(152, 24)
const STATS_AT := Vector2i(16, 24)
const TEXT_Y: int = 96
const UNKNOWN: String = "???????????"
const FLAVOR_INK: Vector2i = Vector2i(1, 2)
const LEAST: Dictionary = {"line": 14, "least": 5}
const SIZE_CELLS := Rect2i(2, 10, 10, 6)
const SIZE_TILES: int = 29
const MON_CENTER := Vector2i(40, 104)
const TRAINER_CENTER := Vector2i(80, 104)
const TRAINERS: int = 135 # Red's and Leaf's front pictures.
const SEVII_FLAG: int = 0x89B # `FLAG_WORLD_MAP_ONE_ISLAND`, the other six after it.
const LATER_ISLANDS: int = 3
const MAPS: Array[Array] = [["map_Kanto", Vector2i(17, 4), 12], ["map_OneIsland", Vector2i(13, 4), 4], ["map_TwoIsland", Vector2i(13, 7), 4], ["map_ThreeIsland", Vector2i(13, 10), 4], ["map_FourIsland", Vector2i(13, 13), 4], ["map_FiveIsland", Vector2i(17, 13), 4], ["map_SixIsland", Vector2i(21, 13), 4], ["map_SevenIsland", Vector2i(25, 13), 4]]
const SECTIONS: Array[int] = [55, 4, 2, 5, 2, 7, 7, 11] # Rows of `sDexAreas_*`, in the order of [constant MAPS].
const MARKERS: Array[Vector3i] = [Vector3i(1, 1, 0), Vector3i(2, 1, 1), Vector3i(1, 2, 3), Vector3i(4, 2, 5), Vector3i(2, 4, 13), Vector3i(4, 2, 21), Vector3i(2, 4, 29)] # Tiles across, down and the first.
const MARKERS_AT := Vector2i(104, 32)
const MARKER_TILE: int = 15
const WEIGHTS := Vector2i(12, 8)
const GROUPS: Array[int] = [1, 2, 3]

var species: int
var _parent: Gen3DexKantoPage
var _registered: bool
var _area: Image


func _init(owner: Gen3DexScreen, national: int, parent: Gen3DexKantoPage, registered: bool = false) -> void:
	super(owner)
	species = national
	_parent = parent
	_registered = registered


func title() -> String:
	return _parent.title()


func title_right() -> String:
	return _parent.title_right()


func controls() -> String:
	if _registered:
		return "<KEYPAD_ICON 0>NEXT"
	return "<KEYPAD_ICON 0>NEXT DATA <KEYPAD_ICON 1>CANCEL" if _area == null else "<KEYPAD_ICON 0>CANCEL <KEYPAD_ICON 1>PREVIOUS DATA"


func controls_left() -> String:
	return "" if _registered else CRY


func idle() -> void:
	if _registered:
		if screen.pressed_any([PokeButton.A, PokeButton.B]):
			screen.fade_color = BLACK
			screen.close()
	elif screen.pressed_any([PokeButton.START]):
		cry(species)
	elif _area != null:
		if screen.pressed_any([PokeButton.A]):
			_parent.call("leave_data")
		elif screen.pressed_any([PokeButton.B]):
			_area = null
	elif screen.pressed_any([PokeButton.A]):
		_area = _draw_area()
	elif screen.pressed_any([PokeButton.B]):
		_parent.call("leave_data")
	elif _parent is Gen3DexOrder:
		_scroll()


func _scroll() -> void:
	var move: int = int(PokeButton.DOWN in screen._pressed) - int(PokeButton.UP in screen._pressed)
	var next: int = (_parent as Gen3DexOrder).next_seen(move) if move != 0 else species
	if next != species:
		screen.run([screen.fade_out, screen.call_once(set.bind("species", next)), screen.call_once(cry.bind(next)), screen.fade_in])


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(_area if _area != null else art("data/%d" % species, _draw_data), Vector2i.ZERO)
	draw_bars(canvas)
	return canvas.image


func _draw_data() -> Image: # `DexScreen_DrawMonDexPage`.
	var canvas := Gen3Canvas.new()
	canvas.draw(background(PAPER), Vector2i.ZERO)
	canvas.draw(paper(FULL_CELLS, FULL_DIVIDER), Vector2i.ZERO)
	canvas.draw(dex.picture(species), PICTURE_AT)
	write_number(canvas, STATS_AT + Vector2i(0, 8), species)
	write(canvas, STATS_AT + Vector2i(28, 8), dex.species_name(species), PLAIN, Gen3Font.NORMAL)
	var row: Dictionary = _data.species(species)["dex"]
	var known: bool = dex.caught(species)
	write(canvas, STATS_AT + Vector2i(0, 24), (String(row["category"]) if known else UNKNOWN) + " POKéMON")
	write(canvas, STATS_AT + Vector2i(0, 36), "HT")
	write(canvas, STATS_AT + Vector2i(0, 48), "WT")
	var height: String = " ??'??”"
	var weight: String = "????.?"
	if known:
		var size: Vector2i = Gen3Dex.feet_and_inches(int(row["height"]))
		height = " %2d'%02d”" % [size.x, size.y]
		weight = Gen3Dex.pounds(int(row["weight"])).lpad(6)
	write(canvas, STATS_AT + Vector2i(30, 36), height, PLAIN, Gen3Font.SMALL, LEAST)
	write(canvas, Vector2i(write(canvas, STATS_AT + Vector2i(30, 48), weight + " ", PLAIN, Gen3Font.SMALL, LEAST), STATS_AT.y + 48), "lbs.")
	if known:
		canvas.draw(dex.footprint(species, colors[1]), STATS_AT + Vector2i(88, 40))
		var text: String = dex.page(species)
		font.draw(canvas.image, Vector2i(maxi((240 - font.width(text)) / 2, 0), TEXT_Y), text, PackedInt32Array([colors[FLAVOR_INK.x], colors[FLAVOR_INK.y]]), Gen3Font.NORMAL, LINE)
	return canvas.image


func _draw_area() -> Image: # `DexScreen_DrawMonAreaPage`.
	var canvas := Gen3Canvas.new()
	canvas.draw(background(PAPER), Vector2i.ZERO)
	strip(canvas, 1, FULL_CELLS)
	frame(canvas, FULL_CELLS, 4)
	var open: Array[bool] = [true]
	for island: int in 7:
		open.append(_events.flag_get(SEVII_FLAG + island))
	var lower: int = 0 if true in open.slice(LATER_ISLANDS + 1) else 4
	for index: int in MAPS.size():
		if open[index]:
			var row: Array = MAPS[index]
			canvas.draw(Gen3Canvas.tiles(dex.assets.bytes(row[0]), colors, row[2]), ((row[1] as Vector2i) + Vector2i(0, lower)) * 8)
	canvas.draw(Gen3Pictures.icon(_data, {"species": species}), Vector2i(8, 16))
	write_number(canvas, Vector2i(40, 16), species)
	write(canvas, Vector2i(43, 28), dex.species_name(species), PLAIN, Gen3Font.NORMAL)
	write(canvas, Vector2i(16 + (80 - font.width("SIZE", Gen3Font.SMALL)) / 2, 60), "SIZE")
	write(canvas, Vector2i(144 + (80 - font.width("AREA", Gen3Font.SMALL)) / 2, 20 + lower * 8), "AREA")
	if dex.caught(species):
		draw_types(canvas, Vector2i(40, 41), species)
		_draw_sizes(canvas)
	frame(canvas, SIZE_CELLS, SIZE_TILES)
	var marks: Array[int] = _areas(open)
	if marks.is_empty():
		canvas.draw(Gen3Canvas.tiles(dex.assets.bytes("ellipse"), colors, 11), Vector2i(140, 60 + lower * 8))
		write(canvas, Vector2i(136 + (96 - font.width("AREA UNKNOWN", Gen3Font.SMALL)) / 2, 61 + lower * 8), "AREA UNKNOWN")
	else:
		_draw_markers(canvas, marks, MARKERS_AT + Vector2i(0, lower * 8))
	return canvas.image


func _draw_sizes(canvas: Gen3Canvas) -> void:
	var row: Dictionary = _data.species(species)["dex"]
	var shade: int = Gen3Canvas.colors(dex.assets.bytes("silhouette_colors"))[1]
	var trainer: Image = Gen3Pictures.trainer(_data, TRAINERS + clampi(_events.gender, 0, 1))
	canvas.draw(Gen3Trig.shadow(dex.picture(species), int(row["pokemon_scale"]), shade), MON_CENTER + Vector2i(-32, int(row["pokemon_offset"]) - 32))
	canvas.draw(Gen3Trig.shadow(trainer, int(row["trainer_scale"]), shade), TRAINER_CENTER + Vector2i(-32, int(row["trainer_offset"]) - 32))


func _areas(open: Array[bool]) -> Array[int]: # `GetSpeciesPokedexAreaMarkers`: rows of `sAreaMarkers`.
	var out: Array[int] = []
	var table: PackedByteArray = dex.assets.bytes("area_sections")
	for at: Vector2i in Gen3DexArea.homes(_data, _events, species, GROUPS, screen._options.get("roamers", [])):
		var section: int = int(_data.world_map_header(at.x, at.y)["region_map_section"])
		var from: int = 0
		for index: int in SECTIONS.size():
			for row: int in range(from, from + SECTIONS[index]):
				var area: int = table.decode_u16(row * 4 + 2)
				if open[index] and table.decode_u16(row * 4) == section and area != 0 and area not in out:
					out.append(area)
			from += SECTIONS[index]
	return out


func _draw_markers(canvas: Gen3Canvas, marks: Array[int], origin: Vector2i) -> void: # An object window over a layer of one tile, blended 12 to 8 with what lies under it.
	var table: PackedByteArray = dex.assets.bytes("area_markers")
	var window := Gen3Canvas.new(Gen3Canvas.CLEAR)
	for mark: int in marks:
		var shape: Vector3i = MARKERS[table[mark * 4]]
		var picture: Image = Gen3Canvas.tiles(dex.assets.bytes("area_tiles_kanto"), Gen3Canvas.colors(dex.assets.bytes("area_colors")), shape.x, shape.z, shape.x * shape.y)
		window.draw(picture, origin + Vector2i(table.decode_s8(mark * 4 + 1), table.decode_s8(mark * 4 + 2)))
	var mask: PackedInt32Array = window.image.get_data().to_int32_array()
	var ink: PackedByteArray = tile(MARKER_TILE).get_data()
	var pixels: PackedByteArray = canvas.image.get_data()
	for index: int in mask.size():
		if mask[index] != 0:
			var from: int = (index / 240 % 8 * 8 + index % 240 % 8) * 4
			for channel: int in 3:
				pixels[index * 4 + channel] = mini(ink[from + channel] * WEIGHTS.x + pixels[index * 4 + channel] * WEIGHTS.y >> 4, 255)
	canvas.image = Image.create_from_data(240, 160, false, Image.FORMAT_RGBA8, pixels)
