class_name Gen3Pictures
extends RefCounted # Pokémon, trainer and icon pictures as [Image]s, for every screen outside the field.

const SIDE: int = 64
const ICON_SIDE: int = 32
const ICON_TILES: int = 16
const CACHE_LIMIT: int = 64

static var _cache: Dictionary = {}


static func pixels(data: GameData, row: Dictionary, back: bool = false, frame: int = -1) -> PackedByteArray: # `LoadSpecialPokePic`: 64x64 colour indices, Unown by its letter, Spinda spotted, an egg as itself.
	var species: int = int(row["species"])
	var personality: int = int(row.get("personality", 0))
	if bool(row.get("egg", false)):
		return unpacked(data.gen3_assets(&"mon").bytes("egg_pic"))
	if species == Gen3Layout.UNOWN_SPECIES:
		return cell(data, data.unown_pic(Gen3Mon.unown_letter(personality), back, frame))
	if data.gen3_species_id(species) == Gen3Layout.SPINDA and not back:
		return unpacked(Gen3FieldMoveMon.front_pic_tiles(data, species, personality))
	return cell(data, data.species_pic(species, back, frame))


static func palette(data: GameData, row: Dictionary) -> PackedByteArray: # BGR555 halfwords.
	if bool(row.get("egg", false)):
		return data.gen3_assets(&"mon").bytes("egg_palette")
	return halfwords(data.species(int(row["species"])).get("palette", {}).get("shiny" if Gen3Mon.is_shiny(row) else "normal", []))


static func halfwords(colors: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(colors.size() * 2)
	for index: int in colors.size():
		out.encode_u16(index * 2, int(colors[index]))
	return out


static func image(indices: PackedByteArray, colors: PackedInt32Array, side: int = SIDE) -> Image:
	var out := PackedInt32Array()
	out.resize(indices.size())
	for at: int in indices.size():
		out[at] = colors[indices[at] & 15]
	return Image.create_from_data(side, indices.size() / side, false, Image.FORMAT_RGBA8, out.to_byte_array())


static func mon(data: GameData, row: Dictionary, back: bool = false, frame: int = -1) -> Image:
	var key: Array = [data.id, row["species"], row.get("egg", false), row.get("personality", 0), Gen3Mon.is_shiny(row), back, frame]
	return _cached(key, func() -> Image: return image(pixels(data, row, back, frame), Gen3Canvas.colors(palette(data, row))))


static func trainer_pixels(data: GameData, picture: int) -> PackedByteArray:
	if picture >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
		var row: Dictionary = data.trainer(picture)
		return Gen4Code.of(&"data/content_art").square(row["pic"], bool(row["four_shades"]), SIDE).get_data()
	return cell(data, {"atlas": "trainers", "slot": picture})


static func trainer(data: GameData, picture: int) -> Image: # `gTrainerFrontPicTable`'s row [param picture].
	return _cached([data.id, "trainer", picture], func() -> Image:
		return image(trainer_pixels(data, picture), Gen3Canvas.colors(halfwords(data.gen3_trainer_palette(picture)))))


static func icon(data: GameData, row: Dictionary, frame: int = 0) -> Image: # `CreateMonIcon`'s two frames.
	var slot: int = icon_slot(data, row)
	var assets: Gen3Assets = data.gen3_assets(&"mon")
	return _cached([data.id, "icon", slot, frame], func() -> Image: return icon_in(data, row, Gen3Canvas.colors(assets.bytes("icon_palettes")), assets.bytes("icon_palette_indices")[slot], frame))


static func icon_in(data: GameData, row: Dictionary, colors: PackedInt32Array, bank: int = 0, frame: int = 0) -> Image: # In other colours than its own.
	return Gen3Canvas.tiles(data.gen3_assets(&"mon").bytes("icons"), colors, ICON_SIDE / 8, (icon_slot(data, row) * 2 + frame) * ICON_TILES, ICON_TILES, bank)


static func icon_tiles(data: GameData, row: Dictionary, frame: int = 0) -> PackedByteArray: # Of an icon a background shows, whose colours are [method icon_palette].
	return icon_slot_tiles(data, icon_slot(data, row), frame)


static func icon_slot_tiles(data: GameData, slot: int, frame: int = 0) -> PackedByteArray:
	var at: int = (slot * 2 + frame) * ICON_TILES * GbaTiles.TILE_BYTES
	return data.gen3_assets(&"mon").bytes("icons").slice(at, at + ICON_TILES * GbaTiles.TILE_BYTES)


static func icon_palette(data: GameData, row: Dictionary) -> PackedByteArray:
	return icon_slot_palette(data, icon_slot(data, row))


static func icon_slot_palette(data: GameData, slot: int) -> PackedByteArray:
	var assets: Gen3Assets = data.gen3_assets(&"mon")
	var at: int = assets.bytes("icon_palette_indices")[slot] * 32
	return assets.bytes("icon_palettes").slice(at, at + 32)


static func icon_colors(data: GameData, species: int, shiny: bool) -> PackedColorArray: # The icon's, which the cartridge has no shiny ones of: each moves as the nearest of the species' own does.
	var own: Array = Array(Gen3Canvas.colors(icon_palette(data, {"species": species}), true)).map(func(word: int) -> Color: return Color8(word & 0xFF, word >> 8 & 0xFF, word >> 16 & 0xFF))
	var pair: Dictionary = data.species(species).get("palette", {})
	if not shiny or not pair.has("shiny"):
		return PackedColorArray(own)
	var normal: Array = (pair["normal"] as Array).map(func(word: int) -> Color: return PokePalette.from_packed(word))
	for index: int in range(1, own.size()):
		var nearest: int = 1
		for other: int in range(2, normal.size()):
			if _apart(own[index], normal[other]) < _apart(own[index], normal[nearest]):
				nearest = other
		own[index] = (own[index] + PokePalette.from_packed(int(pair["shiny"][nearest])) - normal[nearest]).clamp()
	return PackedColorArray(own)


static func _apart(first: Color, second: Color) -> float:
	return Vector3(first.r - second.r, first.g - second.g, first.b - second.b).length_squared()


static func packed(colors: PackedColorArray) -> PackedByteArray: # BGR555 halfwords.
	return halfwords(Array(colors).map(func(color: Color) -> int: return roundi(color.r * 31) | roundi(color.g * 31) << 5 | roundi(color.b * 31) << 10))


static func icon_slot(data: GameData, row: Dictionary) -> int: # An internal species id, the egg's and the other Unown's among them.
	var egg: bool = bool(row.get("egg", false))
	var slot: int = Gen3Layout.SPECIES_EGG if egg else data.gen3_species_id(int(row["species"]))
	if slot == Gen3Layout.UNOWN_SPECIES:
		var letter: int = Gen3Mon.unown_letter(int(row.get("personality", 0)))
		slot = slot if letter == 0 else Gen3Layout.UNOWN_B + letter - 1
	return slot


static func forget() -> void:
	_cache.clear()


static func _cached(key: Array, make: Callable) -> Image:
	if not _cache.has(key):
		if _cache.size() >= CACHE_LIMIT:
			_cache.clear()
		_cache[key] = make.call()
	return _cache[key]


static func cell(data: GameData, pic: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIDE * SIDE)
	if pic.has("indices"): # A mod's.
		return pic["indices"]
	var record: Dictionary = data.atlas(str(pic.get("atlas", "")))
	if pic.is_empty() or record.is_empty():
		return out
	var indices: PackedByteArray = data.atlas_indices(pic["atlas"])
	var cell: int = int(record["cell"])
	var columns: int = int(record["columns"])
	var corner: Vector2i = Vector2i(int(pic["slot"]) % columns, int(pic["slot"]) / columns) * cell
	for y: int in mini(cell, SIDE):
		for x: int in mini(cell, SIDE):
			out[y * SIDE + x] = indices[(corner.y + y) * int(record["width"]) + corner.x + x] & 15
	return out


static func unpacked(tiles: PackedByteArray) -> PackedByteArray: # 4bpp tiles in 1D order, 64 pixels across.
	var out := PackedByteArray()
	out.resize(SIDE * SIDE)
	for y: int in SIDE:
		for x: int in SIDE:
			var at: int = ((y >> 3) * 8 + (x >> 3)) * GbaTiles.TILE_BYTES + (y & 7) * 4 + ((x & 7) >> 1)
			if at < tiles.size():
				out[y * SIDE + x] = tiles[at] >> ((x & 1) * 4) & 15
	return out
