class_name Gen3World
extends RefCounted

const HEADER_SIZE: int = 28
const WILD_HEADER_SIZE: int = 20
const WILD_METHODS: Array[String] = ["land", "water", "rock_smash", "fishing"]
## pret's ChooseWildMonIndex_*; fishing weights sum to 100 within each rod.
const SLOT_CHANCES: Array = [
	[20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1],
	[60, 30, 5, 4, 1], [60, 30, 5, 4, 1],
	[70, 30, 60, 20, 20, 40, 40, 15, 4, 1],
]
const RODS: Dictionary = {"old_rod": [0, 2], "good_rod": [2, 5], "super_rod": [5, 10]}
const RUBY_STEP_POSITIONS: Array = [1, 3, 0, 2]
const STEP_ANIMS_LIMIT: int = 16
const CUT_GRASS_PALETTE_TAG: int = 0x1000
const GLYPH_BYTES: int = 0x8000 # `gFontNormalLatinGlyphs`' 512 cells; Ruby's cells are the same size.
const WIDTH_BYTES: int = 0x200
const RUBY_WIDTH_BYTES: int = 0x100
const TEXT_COLOR_BYTES: int = 0x4A # FRLG's `sTextColorTable`, a nibble for each of 148 graphics.
## Effect id: `gFieldEffectObjectTemplatePointers` index, image count, anim count, frame height.
const MAP_EFFECT_TEMPLATES: Dictionary = {5: [5, 5, 1, 16], 7: [6, 5, 1, 16], 10: [9, 3, 1, 8], 13: [11, 2, 5, 16], 14: [12, 4, 1, 16],
	15: [13, 2, 2, 8], 16: [14, 3, 1, 8], 24: [23, 2, 5, 16], 35: [27, 4, 9, 16], 39: [29, 3, 1, 8], 42: [31, 1, 1, 16],
	53: [34, 8, 1, 32]}
const SMALL_SPARKLE_PALETTE_TAG: int = 0x100F
const SAND_PILLAR_AT: int = 0x8C # Behind the Secret Power templates.
const GRASS_TEMPLATES: Dictionary = {4: [4, 5, 1, 16], 12: [10, 4, 1, 8], 17: [15, 4, 1, 16], 18: [16, 6, 1, 16],
	41: [30, 2, 1, 16]}


static func verify(rom: RomFile, layout: Dictionary) -> Dictionary:
	if read(rom, layout).is_empty():
		return {"ok": false, "message": "Map layouts, tilesets, events, script bytecode, script data, movement types, berries, object graphics, weather palettes or wild encounters did not decode."}
	return {"ok": true, "message": ""}


static func read(rom: RomFile, layout: Dictionary) -> Dictionary:
	var headers: Dictionary = _headers(rom, layout)
	if headers.is_empty():
		return {}
	var encounters: Dictionary = _encounters(rom, layout, headers)
	if encounters.is_empty():
		return {}
	var graphics: Dictionary = _graphics(rom, layout, headers)
	if graphics.is_empty():
		return {}
	var scripts: Dictionary = Gen3Script.read(rom, layout, headers)
	var movement_types: Array = _movement_types(rom, layout)
	var object_graphics: Dictionary = _object_graphics(rom, layout, graphics)
	var berries: Array = [] if object_graphics.is_empty() else _berries(rom, layout, object_graphics, graphics)
	var palettes: Dictionary = _object_palettes(rom, layout, object_graphics, graphics)
	if scripts.is_empty() or movement_types.is_empty() or berries.is_empty() or palettes.is_empty():
		return {}
	for step: Array in [["shadow_templates", _shadow_templates], ["icon_template", _icon_templates],
			["grass_palette", _ground_templates], ["ash_palette", _ash_template],
			["shadow_templates", _surf_blob_template], ["grass_palette", _sparkle_template],
			["field_move_streaks", _field_move_streaks], ["spinda_spots", _spinda_spots],
			["cut_grass_template", _cut_grass_template], ["secret_power_templates", _secret_power_templates],
			["shadow_templates", _fly_bird_template], ["heal_templates", _heal_templates], ["door_graphics", _door_graphics],
			["text_box", _text_box]]:
		if layout.has(step[0]) and not (step[1] as Callable).call(rom, layout, object_graphics, graphics):
			return {}
	var weather: Dictionary = _weather(rom, layout, graphics)
	if layout.has("weather_palette") and weather.is_empty():
		return {}
	scripts["weather"] = weather
	scripts["movement_types"] = movement_types
	scripts["berries"] = berries
	scripts.merge(object_graphics)
	scripts["object_palettes"] = palettes
	return {"headers": headers, "encounters": encounters, "graphics": graphics, "scripts": scripts}


## Per `MOVEMENT_TYPE_*`: whether `InitObjectEventStateFromTemplate` ranges it at least one, and its first facing.
static func _movement_types(rom: RomFile, layout: Dictionary) -> Array:
	var at: int = int(layout["movement_types"])
	var count: int = int(layout["movement_type_count"])
	if not rom.in_bounds(at, count * 2):
		return []
	var out: Array = []
	for type: int in count:
		var ranged: int = rom.u8(at + type)
		var facing: int = rom.u8(at + count + type)
		if ranged > 1 or facing > 4:
			return []
		out.append({"ranged": ranged == 1, "facing": facing})
	return out


## `gBerries`' 43 padded 28-byte records; Hoenn's graphics also take ID 44, its pointers read past the table.
static func _berries(rom: RomFile, layout: Dictionary, object_graphics: Dictionary, graphics: Dictionary) -> Array:
	var at: int = int(layout["berries"])
	if not rom.in_bounds(at, 43 * 28):
		return []
	var out: Array = []
	for index: int in (44 if layout.has("berry_graphics") else 43):
		var row: Dictionary = {}
		if index < 43:
			row = {"stage_minutes": rom.u8(at + index * 28 + 20) * 60,
				"min_yield": rom.u8(at + index * 28 + 11), "max_yield": rom.u8(at + index * 28 + 10)}
			if int(row["stage_minutes"]) == 0 or int(row["min_yield"]) > int(row["max_yield"]):
				return []
		for table: String in ["berry_graphics", "berry_palettes"]:
			if not layout.has(table):
				continue
			var source: int = Gen3Layout.read_pointer(rom, int(layout[table]) + index * 4, 5, 1)
			if source < 0:
				return []
			row[table] = Array(rom.slice(source, 5))
		if layout.has("berry_pics"):
			var pics: int = Gen3Layout.read_pointer(rom, int(layout["berry_pics"]) + index * 4, 8)
			if pics < 0:
				return []
			var last: int = 0
			for graphics_id: int in row["berry_graphics"]:
				if graphics_id >= object_graphics["object_graphics"].size():
					return []
				var anims: String = str(int(object_graphics["object_graphics"][graphics_id]["anims"]))
				last = maxi(last, _last_image(object_graphics["sprite_anims"][anims]))
			_read_images(rom, pics, last, object_graphics, graphics)
			row["berry_images"] = pics
		out.append(row)
	return out


## `ObjectEventGraphicsInfo` but tile tags, by offset; anim tables keep the pointers after them, images what they index.
static func _object_graphics(rom: RomFile, layout: Dictionary, graphics: Dictionary) -> Dictionary:
	var tables: Dictionary = {}
	var out: Dictionary = {"sprite_anims": tables, "sprite_images": {}, "subsprite_tables": {}, "affine_anims": {}}
	graphics["sprite_images"] = {}
	for key: String in ["object_graphics", "mauville_graphics"]:
		if not layout.has(key):
			continue
		var rows: Array = []
		for index: int in int(layout[key + "_count"]):
			var info: int = Gen3Layout.read_pointer(rom, int(layout[key]) + index * 4, 0x24)
			var anims: int = -1 if info < 0 else Gen3Layout.read_pointer(rom, info + 0x18, 4)
			if anims < 0:
				return {}
			if not tables.has(str(anims)):
				tables[str(anims)] = _anim_table(rom, anims)
			var row: Dictionary = _graphics_info(rom, info, tables[str(anims)], out, graphics)
			if tables[str(anims)].is_empty() or row.is_empty():
				return {}
			row["anims"] = anims
			rows.append(row)
		out[key] = rows
	var steps: Dictionary = {}
	out["step_anims"] = steps
	return out if _step_anims(rom, layout, tables, steps) else {}


## The first four `gFieldEffectObjectTemplatePointers` entries; TAG_NONE leaves palette slot zero.
static func _shadow_templates(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var surfable: int = int(layout["surfable_behaviors"])
	if not rom.in_bounds(surfable, 256):
		return false
	out["surfable_behaviors"] = []
	out["encounter_behaviors"] = [] # `TILE_FLAG_HAS_ENCOUNTERS`; FRLG keeps a metatile attribute instead.
	var frlg: bool = rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	for tile_behavior: int in 256:
		if rom.u8(surfable + tile_behavior) & (1 if frlg else 2):
			out["surfable_behaviors"].append(tile_behavior)
		if not frlg and rom.u8(surfable + tile_behavior) & 1:
			out["encounter_behaviors"].append(tile_behavior)
	var rows: Array = []
	for index: int in 4:
		var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + index * 4, 24)
		var oam: int = -1 if at < 0 else Gen3Layout.read_pointer(rom, at + 4, 8)
		var images: int = -1 if at < 0 else Gen3Layout.read_pointer(rom, at + 12, 8)
		if oam < 0 or images < 0 or rom.u32le(at) != 0xFFFFFFFF:
			return false
		_read_images(rom, images, 0, out, graphics)
		var size: Vector2i = Gen3ObjectSprites.OAM_SIZES[rom.u16le(oam) >> 14][rom.u16le(oam + 2) >> 14]
		if out["sprite_images"][str(images)].size() != 1 or size != Gen3ObjectSprites.SHADOW_SIZES[index]:
			return false
		rows.append({"images": images, "width": size.x, "height": size.y})
	out["shadow_templates"] = rows
	return true


static func _ground_templates(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	for table: String in ["grass_templates", "map_effect_templates"]:
		var grass: bool = table == "grass_templates"
		var rows: Dictionary = {}
		var specs: Dictionary = GRASS_TEMPLATES if grass else MAP_EFFECT_TEMPLATES
		for effect: int in specs:
			var spec: Array = specs[effect]
			var grass_palette: bool = grass or effect in [5, 7, 42]
			var palette: int = int(layout["grass_palette" if grass_palette else "general_palette"])
			if not rom.in_bounds(palette, Gen3Layout.PALETTE_BYTES):
				return false
			graphics["object_palettes"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
			var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + int(spec[0]) * 4, 24)
			var row: Dictionary = _sprite_template(rom, at, int(spec[2]), int(spec[1]), Vector2i(16, int(spec[3])), out, graphics)
			if row.is_empty() or int(row["palette_tag"]) != (0x1005 if grass_palette else 0x1004):
				return false
			row["palette_offset"] = palette
			rows[str(effect)] = row
		out[table] = rows
	return true


static func _ash_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var palette: int = int(layout["ash_palette"])
	var rows: Dictionary = {}
	for index: int in 2:
		var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + (32 + index) * 4, 24)
		var row: Dictionary = _sprite_template(rom, at, 1, 5, Vector2i(16, 16), out, graphics)
		if row.is_empty() or int(row["palette_tag"]) != 0x100D or not rom.in_bounds(palette, Gen3Layout.PALETTE_BYTES):
			return false
		row["palette_offset"] = palette
		rows[str(Gen3ObjectEvents.ASH_PUFF + index)] = row
	graphics["object_palettes"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
	out["ash_template"] = rows
	return true


## `FLDEFFOBJ_SURF_BLOB`: TAG_NONE tiles and palette, drawn with the player's palette slot.
static func _surf_blob_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + 7 * 4, 24)
	var images: int = 6 if rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 3
	var row: Dictionary = _sprite_template(rom, at, 4, images, Vector2i(32, 32), out, graphics)
	if row.is_empty() or int(row["palette_tag"]) != 0xFFFF:
		return false
	out["surf_blob_template"] = {"8": row}
	return true


## fldeff_cut.c's `sSpriteTemplate_CutGrass`, its `SpritePalette` (tag 0x1000) declared just before it.
static func _cut_grass_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var at: int = int(layout["cut_grass_template"])
	var palette: int = Gen3Layout.read_pointer(rom, at - 8, Gen3Layout.PALETTE_BYTES, 2)
	var row: Dictionary = _sprite_template(rom, at, 1, 1, Vector2i(8, 8), out, graphics)
	if row.is_empty() or palette < 0 or int(row["palette_tag"]) != CUT_GRASS_PALETTE_TAG \
			or rom.u16le(at - 4) != CUT_GRASS_PALETTE_TAG:
		return false
	graphics["object_palettes"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
	row["palette_offset"] = palette
	out["cut_grass_template"] = {str(Gen3CutGrass.FLDEFF_CUT_GRASS): row}
	return true


## The cave, tree and shrub `SpriteTemplate`s in a row, then the cave's (0x1003) and plants' (0x1008) palettes.
static func _secret_power_templates(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var at: int = int(layout["secret_power_templates"])
	var rows: Dictionary = {}
	for index: int in 3:
		var effect: int = Gen3SecretPower.FLDEFF_CAVE + index
		var tag: int = 0x1003 if index == 0 else 0x1008
		var sprite_palette: int = at + 72 + int(index > 0) * 8
		var palette: int = Gen3Layout.read_pointer(rom, sprite_palette, Gen3Layout.PALETTE_BYTES, 2)
		var row: Dictionary = _sprite_template(rom, at + index * 24, 4 if index == 1 else 1, 5, Vector2i(16, 16), out,
			graphics)
		if row.is_empty() or palette < 0 or int(row["palette_tag"]) != tag or rom.u16le(sprite_palette + 4) != tag:
			return false
		graphics["object_palettes"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
		row["palette_offset"] = palette
		rows[str(effect)] = row
	out["secret_power_templates"] = rows
	return true


static func _fly_bird_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + Gen3Fly.FLDEFFOBJ_BIRD * 4, 24)
	var frames: int = 5 if rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 1
	var row: Dictionary = _sprite_template(rom, at, frames, frames, Vector2i(32, 32) * (2 if frames == 5 else 1), out,
		graphics)
	if row.is_empty() or int(row["palette_tag"]) != 0xFFFF:
		return false
	out["fly_bird_template"] = {str(Gen3Fly.FLDEFFOBJ_BIRD): row}
	return true


static func _heal_templates(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool: # `sSpriteTemplate_PokeballGlow` and the monitors after it; Hoenn's draw wider than their OAM through subsprites.
	const Art := Gen3HealMachine.Art
	var at: int = int(layout["heal_templates"])
	var sprite_palettes: int = int(layout["heal_palettes"])
	var glow: int = Gen3Layout.read_pointer(rom, sprite_palettes, Gen3Layout.PALETTE_BYTES, 2)
	var hof: int = Gen3Layout.read_pointer(rom, sprite_palettes + 8, Gen3Layout.PALETTE_BYTES, 2)
	if glow < 0 or hof < 0 or rom.u16le(sprite_palettes + 4) != Gen3HealMachine.GLOW_PALETTE_TAG \
			or rom.u16le(sprite_palettes + 12) != Gen3HealMachine.HOF_PALETTE_TAG:
		return false
	var specs: Array = [[Art.GLOW, 2, 1, Vector2i(8, 8), Vector2i(8, 8), Gen3HealMachine.GLOW_PALETTE_TAG, glow]]
	if rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]:
		specs.append([Art.MONITOR, 2, 4, Vector2i(32, 16), Vector2i(32, 16), Gen3HealMachine.GLOW_PALETTE_TAG, glow])
		specs.append([Art.HOF_BIG, 1, 4, Vector2i(16, 16), Vector2i(16, 16), Gen3HealMachine.HOF_PALETTE_TAG, hof])
	else:
		specs.append([Art.MONITOR, 2, 2, Vector2i(16, 16), Vector2i(24, 16), Gen3HealMachine.GENERAL_PALETTE_TAG,
			int(layout["general_palette"])])
		specs.append([Art.HOF_BIG, 1, 1, Vector2i(16, 16), Vector2i(64, 16), Gen3HealMachine.HOF_PALETTE_TAG, hof])
		specs.append([Art.HOF_SMALL, 1, 1, Vector2i(32, 16), Vector2i(32, 16), Gen3HealMachine.HOF_PALETTE_TAG, hof])
	var rows: Dictionary = {}
	for index: int in specs.size():
		var spec: Array = specs[index]
		var row: Dictionary = _sprite_template(rom, at + index * 24, int(spec[1]), int(spec[2]), spec[3], out, graphics)
		if row.is_empty() or int(row["palette_tag"]) != int(spec[5]) \
				or not rom.in_bounds(int(spec[6]), Gen3Layout.PALETTE_BYTES):
			return false
		graphics["object_palettes"][str(spec[6])] = {"bytes": Array(rom.slice(int(spec[6]), Gen3Layout.PALETTE_BYTES))}
		row.merge({"width": spec[4].x, "height": spec[4].y, "palette_offset": spec[6]}, true)
		rows[str(spec[0])] = row
	out["heal_templates"] = rows
	return true


static func _text_box(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool: # Fonts, frames and arrow, keyed by offset under `text_box`.
	var table: Dictionary = layout["text_box"]
	var row: Dictionary = {"fonts": []}
	graphics["text_box"] = {}
	var ruby: bool = rom.id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE]
	for font: Array in table["fonts"]:
		if not _keep(rom, graphics, int(font[0]), GLYPH_BYTES) or not _keep(rom, graphics, int(font[1]), RUBY_WIDTH_BYTES if ruby else WIDTH_BYTES):
			return false
		row["fonts"].append(font)
	for key: String in ["frame", "signpost", "arrow", "std_frame", "help"]:
		if table.has(key):
			if not _keep(rom, graphics, int(table[key][0]), int(table[key][1])):
				return false
			row[key] = table[key]
	for key: String in ["frame_palette", "signpost_palette", "std_frame_palette", "help_palette"]:
		if table.has(key):
			if not _keep(rom, graphics, int(table[key]), Gen3Layout.PALETTE_BYTES):
				return false
			row[key] = table[key]
	if table.has("colors"):
		if not _keep(rom, graphics, int(table["colors"]), TEXT_COLOR_BYTES):
			return false
		row["colors"] = table["colors"]
	out["text_box"] = row
	return true


static func _keep(rom: RomFile, graphics: Dictionary, at: int, bytes: int) -> bool:
	if not rom.in_bounds(at, bytes):
		return false
	graphics["text_box"][str(at)] = {"bytes": Array(rom.slice(at, bytes))}
	return true


static func _door_graphics(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool: # `DoorGraphics` to its null tiles pointer; Ruby's `size` byte is padding.
	var frlg: bool = rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	var ruby: bool = rom.id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE]
	var at: int = int(layout["door_graphics"])
	graphics["doors"] = {}
	out["doors"] = []
	while rom.in_bounds(at, Gen3FieldDoor.ROW_BYTES) and rom.u32le(at + 4) != 0:
		var big: bool = not ruby and rom.u8(at + 3) == (1 if frlg else 2)
		var bytes: int = Gen3FieldDoor.FRAME_COUNT * (2 if big else 1) * Gen3FieldDoor.FRAME_TILES[int(frlg)] * GbaTiles.TILE_BYTES
		var tiles: int = Gen3Layout.read_pointer(rom, at + 4, bytes, 1)
		var palettes: int = Gen3Layout.read_pointer(rom, at + 8, Gen3FieldDoor.PALETTE_BYTES, 1)
		if tiles < 0 or palettes < 0:
			return false
		graphics["doors"][str(tiles)] = {"bytes": Array(rom.slice(tiles, bytes))}
		out["doors"].append({"metatile": rom.u16le(at), "sound": rom.u8(at + 2), "big": big, "tiles": tiles,
			"palettes": Array(rom.slice(palettes, Gen3FieldDoor.PALETTE_BYTES))})
		at += Gen3FieldDoor.ROW_BYTES
	return not out["doors"].is_empty()


## `FLDEFFOBJ_SPARKLE`, which only Hoenn's `FldEff_BerryTreeGrowthSparkle` draws, in palette slot 5.
static func _sparkle_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	if rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]:
		return true
	var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + 22 * 4, 24)
	var row: Dictionary = _sprite_template(rom, at, 1, 6, Vector2i(16, 16), out, graphics)
	if row.is_empty() or int(row["palette_tag"]) != 0xFFFF:
		return false
	row["palette"] = 5
	out["map_effect_templates"]["23"] = row
	return _small_sparkle_template(rom, layout, out, graphics) and _sand_pillar_template(rom, layout, out, graphics)


static func _sand_pillar_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool: # The secret bases' sand ornament as it falls, its palette behind it.
	var at: int = int(layout["secret_power_templates"]) + SAND_PILLAR_AT
	var palette: int = Gen3Layout.read_pointer(rom, at + 24, Gen3Layout.PALETTE_BYTES, 2)
	var row: Dictionary = _sprite_template(rom, at, 1, 3, Vector2i(16, 32), out, graphics)
	if row.is_empty() or palette < 0 or int(row["palette_tag"]) != rom.u16le(at + 28):
		return false
	graphics["object_palettes"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
	row["palette_offset"] = palette
	out["map_effect_templates"][str(Gen3SecretBase.FLDEFF_SAND_PILLAR)] = row
	return true


static func _small_sparkle_template(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool: # `FLDEFFOBJ_SMALL_SPARKLE`, which `FldEff_Sparkle` draws for Hoenn's scripts.
	var sprite_palette: int = int(layout["small_sparkle_palette"])
	var palette: int = Gen3Layout.read_pointer(rom, sprite_palette, Gen3Layout.PALETTE_BYTES, 2)
	var at: int = Gen3Layout.read_pointer(rom, int(layout["shadow_templates"]) + 35 * 4, 24)
	var row: Dictionary = _sprite_template(rom, at, 1, 2, Vector2i(16, 16), out, graphics)
	if row.is_empty() or palette < 0 or int(row["palette_tag"]) != SMALL_SPARKLE_PALETTE_TAG \
			or rom.u16le(sprite_palette + 4) != SMALL_SPARKLE_PALETTE_TAG:
		return false
	graphics["object_palettes"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
	row["palette_offset"] = palette
	out["map_effect_templates"][str(Gen3ObjectEvents.FLDEFF_SPARKLE)] = row
	return true


## `FieldMoveShowMon*Effect_LoadGfx`'s tiles, palette and tilemap: only copied tiles, tile 0 (BG0's fill) blank.
static func _field_move_streaks(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	graphics["field_move_streaks"] = {}
	out["field_move_streaks"] = []
	for outdoors: int in 2:
		var at: int = int(layout["field_move_streaks" if outdoors else "field_move_streaks_indoors"])
		var size: int = Gen3FieldMoveMon.TILE_BYTES[outdoors]
		var length: int = size + Gen3Layout.PALETTE_BYTES + Gen3FieldMoveMon.TILEMAP_WORDS * 2
		if not rom.in_bounds(at, length) or rom.slice(at, GbaTiles.TILE_BYTES).count(0) != GbaTiles.TILE_BYTES:
			return false
		for word: int in Gen3FieldMoveMon.TILEMAP_WORDS:
			var entry: int = rom.u16le(at + size + Gen3Layout.PALETTE_BYTES + word * 2)
			if entry & 0x3FF >= size / GbaTiles.TILE_BYTES or entry >> 12 != 0:
				return false
		graphics["field_move_streaks"][str(at)] = {"bytes": Array(rom.slice(at, length))}
		out["field_move_streaks"].append(at)
	return true


static func _spinda_spots(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var at: int = int(layout["spinda_spots"])
	if not rom.in_bounds(at, Gen3FieldMoveMon.SPINDA_SPOT_BYTES * 4):
		return false
	for spot: int in 4:
		var x: int = rom.u8(at + spot * Gen3FieldMoveMon.SPINDA_SPOT_BYTES)
		if x < 8 or x + 23 > 64:
			return false
	graphics["spinda_spots"] = {str(at): {"bytes": Array(rom.slice(at, Gen3FieldMoveMon.SPINDA_SPOT_BYTES * 4))}}
	out["spinda_spots"] = at
	return true


static func _icon_templates(rom: RomFile, layout: Dictionary, out: Dictionary, graphics: Dictionary) -> bool:
	var frlg: bool = rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	var effects: Array = [0, 33, 46, 66, 64] if frlg else [0, 33, 46]
	var rows: Dictionary = {}
	for index: int in effects.size():
		var heart: bool = not frlg and index == 2
		var at: int = int(layout["icon_template"]) + (24 if heart else 0)
		var image_count: int = 15 if frlg else 2
		if heart:
			image_count = 1
		var row: Dictionary = _sprite_template(rom, at, 5 if frlg else 2, image_count, Vector2i(16, 16), out, graphics)
		if row.is_empty():
			return false
		row["anim"] = [0, 4, 2, 1, 3][index] if frlg else index % 2
		row["palette"] = 2 if rom.id == RomRegistry.EMERALD and heart else 0
		rows[str(effects[index])] = row
	if not frlg and layout.has("general_palette"):
		var at: int = int(layout["general_palette"])
		if not rom.in_bounds(at, Gen3Layout.PALETTE_BYTES):
			return false
		graphics["object_palettes"][str(at)] = {"bytes": Array(rom.slice(at, Gen3Layout.PALETTE_BYTES))}
		rows["46"]["palette_offset"] = at
	out["icon_templates"] = rows
	return true


static func _sprite_template(rom: RomFile, at: int, anim_count: int, image_count: int, expected_size: Vector2i,
		out: Dictionary, graphics: Dictionary) -> Dictionary:
	if not rom.in_bounds(at, 24):
		return {}
	var oam: int = Gen3Layout.read_pointer(rom, at + 4, 8)
	var anims: int = Gen3Layout.read_pointer(rom, at + 8, anim_count * 4)
	var images: int = Gen3Layout.read_pointer(rom, at + 12, image_count * 8)
	if oam < 0 or anims < 0 or images < 0 or rom.u16le(at) != 0xFFFF:
		return {}
	var sequences: Array = _anim_table(rom, anims, anim_count)
	if sequences.size() != anim_count:
		return {}
	_read_images(rom, images, image_count - 1, out, graphics)
	var size: Vector2i = Gen3ObjectSprites.OAM_SIZES[rom.u16le(oam) >> 14][rom.u16le(oam + 2) >> 14]
	if size != expected_size or out["sprite_images"][str(images)].size() != image_count:
		return {}
	return {"images": images, "anims": sequences, "width": size.x, "height": size.y,
		"palette_tag": rom.u16le(at + 2)}


## Weather palettes, sheets and droughts: Emerald's six raw tables, Ruby's six LZ deltas summed per load; FRLG has none.
static func _weather(rom: RomFile, layout: Dictionary, graphics: Dictionary) -> Dictionary:
	if not layout.has("weather_palette") or not rom.in_bounds(int(layout["weather_palette"]), Gen3Layout.PALETTE_BYTES):
		return {}
	graphics["weather"] = {}
	var palette: int = int(layout["weather_palette"])
	graphics["weather"][str(palette)] = {"bytes": Array(rom.slice(palette, Gen3Layout.PALETTE_BYTES))}
	var drought: Array = []
	for index: int in Gen3FieldWeather.DROUGHT_TABLES:
		var at: int = -1
		var bytes := PackedByteArray()
		if layout.has("drought_colors"):
			at = int(layout["drought_colors"]) + index * Gen3FieldWeather.DROUGHT_BYTES
			bytes = rom.slice(at, Gen3FieldWeather.DROUGHT_BYTES) if rom.in_bounds(at, Gen3FieldWeather.DROUGHT_BYTES) \
				else bytes
		elif layout.has("drought_palette_pointers"):
			at = Gen3Layout.read_pointer(rom, int(layout["drought_palette_pointers"]) + index * 4, 4, 1)
			bytes = GbaLz.decompress(rom.bytes(), at).slice(0, Gen3FieldWeather.DROUGHT_BYTES)
		else:
			break
		if bytes.size() != Gen3FieldWeather.DROUGHT_BYTES:
			return {}
		graphics["weather"][str(at)] = {"bytes": Array(bytes)}
		drought.append(at)
	var sheets: Dictionary = {}
	var start: int = int(layout.get("weather_sheets", -1))
	for sheet: Array in Gen3WeatherSprites.SHEETS:
		if not rom.in_bounds(start, int(sheet[1])):
			return {}
		graphics["weather"][str(start)] = {"bytes": Array(rom.slice(start, int(sheet[1])))}
		sheets[sheet[0]] = start
		start += int(sheet[1])
	return {"palette": palette, "drought": drought, "summed": layout.has("drought_colors"), "sheets": sheets}


static func _graphics_info(rom: RomFile, info: int, anims: Array, out: Dictionary, graphics: Dictionary) -> Dictionary:
	var oam: int = Gen3Layout.read_pointer(rom, info + 0x10, 8)
	var images: int = Gen3Layout.read_pointer(rom, info + 0x1C, 8)
	var subsprites: int = 0 if rom.u32le(info + 0x14) == 0 else Gen3Layout.read_pointer(rom, info + 0x14, 48)
	if oam < 0 or images < 0 or subsprites < 0:
		return {}
	var affine: int = Gen3Layout.read_pointer(rom, info + 0x20, 4)
	if affine < 0:
		return {}
	if not out["affine_anims"].has(str(affine)):
		out["affine_anims"][str(affine)] = _affine_table(rom, affine)
	if out["affine_anims"][str(affine)].is_empty():
		return {}
	var bits: int = rom.u8(info + 0x0C)
	var row: Dictionary = {
		"palette_tag": rom.u16le(info + 2), "reflection_palette_tag": rom.u16le(info + 4),
		"size": rom.u16le(info + 6), "width": rom.s16le(info + 8), "height": rom.s16le(info + 10),
		"palette_slot": bits & 0xF, "shadow_size": (bits >> 4) & 3, "inanimate": bool(bits & 0x40),
		"disable_reflection_palette_load": bool(bits & 0x80), "tracks": rom.u8(info + 0x0D),
		"oam": {"affine_mode": (rom.u16le(oam) >> 8) & 3, "obj_mode": (rom.u16le(oam) >> 10) & 3,
			"shape": rom.u16le(oam) >> 14, "size": rom.u16le(oam + 2) >> 14,
			"priority": (rom.u16le(oam + 4) >> 10) & 3},
		"images": images, "subsprite_tables": subsprites, "affine_anims": affine,
	}
	_read_images(rom, images, _last_image(anims), out, graphics)
	if subsprites != 0 and not out["subsprite_tables"].has(str(subsprites)):
		out["subsprite_tables"][str(subsprites)] = _subsprite_tables(rom, subsprites)
	if out["sprite_images"][str(images)].is_empty() \
			or (subsprites != 0 and out["subsprite_tables"][str(subsprites)].is_empty()):
		return {}
	return row


static func _read_images(rom: RomFile, at: int, last: int, out: Dictionary, graphics: Dictionary) -> void:
	var images: Array = out["sprite_images"].get(str(at), [])
	if images.size() <= last:
		out["sprite_images"][str(at)] = _image_table(rom, at, last, graphics["sprite_images"])


static func _last_image(anims: Array) -> int:
	var last: int = 0
	for sequence: Array in anims:
		for word: int in sequence:
			if word & 0xFFFF < 0x8000:
				last = maxi(last, word & 0xFFFF)
	return last


## `SpriteFrameImage` rows 0 to [param last] as [data offset, size], up to the first that points at no data.
static func _image_table(rom: RomFile, at: int, last: int, bytes: Dictionary) -> Array:
	var out: Array = []
	for index: int in last + 1:
		var size: int = rom.u16le(at + index * 8 + 4) if rom.in_bounds(at + index * 8, 8) else 0
		var data: int = Gen3Layout.read_pointer(rom, at + index * 8, maxi(size, 1), 1)
		if data < 0 or size == 0 or size % GbaTiles.TILE_BYTES != 0:
			break
		out.append([data, size])
		if bytes.get(str(data), {}).get("bytes", []).size() < size:
			bytes[str(data)] = {"bytes": Array(rom.slice(data, size))}
	return out


## The six `SubspriteTable`s, a null list empty. Ruby and Sapphire's halfword `x` and `y` pad `Subsprite` to 8 bytes.
static func _subsprite_tables(rom: RomFile, at: int) -> Array:
	var wide: bool = rom.id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE]
	var size: int = 8 if wide else 4
	var out: Array = []
	for index: int in Gen3ObjectSprites.SUBSPRITE_TABLES:
		var count: int = rom.u8(at + index * 8)
		var list: int = 0 if rom.u32le(at + index * 8 + 4) == 0 \
			else Gen3Layout.read_pointer(rom, at + index * 8 + 4, count * size, 2)
		if list < 0 or count > Gen3ObjectSprites.SUBSPRITE_LIMIT or (list == 0) != (count == 0):
			return []
		var table: Array = []
		for part: int in count:
			var p: int = list + part * size
			var bits: int = rom.u16le(p + (4 if wide else 2))
			table.append({"x": rom.s16le(p) if wide else rom.s8(p),
				"y": rom.s16le(p + 2) if wide else rom.s8(p + 1),
				"shape": bits & 3, "size": (bits >> 2) & 3, "tile_offset": (bits >> 4) & 0x3FF,
				"priority": bits >> 14})
		out.append(table)
	return out


## `sObjectEventSpritePalettes`, the four `sObjectPaletteTagSets` and the reflection sets by main tag.
static func _object_palettes(rom: RomFile, layout: Dictionary, object_graphics: Dictionary,
		graphics: Dictionary) -> Dictionary:
	if object_graphics.is_empty():
		return {}
	var rows: Array = []
	graphics["object_palettes"] = {}
	if not layout.has("object_palettes"):
		return {"rows": rows, "tag_sets": [], "player_reflections": {}, "special_reflections": {}}
	var at: int = int(layout["object_palettes"])
	while rom.in_bounds(at, 8) and rom.u32le(at) != 0:
		var colors: int = Gen3Layout.read_pointer(rom, at, Gen3Layout.PALETTE_BYTES, 2)
		if colors < 0:
			return {}
		rows.append([rom.u16le(at + 4), colors])
		graphics["object_palettes"][str(colors)] = {"bytes": Array(rom.slice(colors, Gen3Layout.PALETTE_BYTES))}
		at += 8
	if not rom.in_bounds(at, 4) or rom.u32le(at) != 0:
		return {}
	var out: Dictionary = {"rows": rows, "tag_sets": [],
		"player_reflections": _reflection_sets(rom, int(layout["player_reflection_palettes"])),
		"special_reflections": _reflection_sets(rom, int(layout["special_reflection_palettes"]))}
	if out["player_reflections"].is_empty() or out["special_reflections"].is_empty():
		return {}
	for index: int in Gen3ObjectSprites.REFLECTION_TYPES:
		var tag_set: int = Gen3Layout.read_pointer(rom, int(layout["object_palette_tags"]) + index * 4,
			Gen3ObjectSprites.PALETTE_SLOTS * 2, 2)
		if tag_set < 0:
			return {}
		out["tag_sets"].append(range(Gen3ObjectSprites.PALETTE_SLOTS).map(
			func(slot: int) -> int: return rom.u16le(tag_set + slot * 2)))
	return out if _palette_tags_found(out, object_graphics) else {}


## Every tag the palette code can look up has a row; `FindObjectEventPaletteIndexByTag` would miss and copy
## from past the table. FRLG's reflection sets name Hoenn tags no graphics reach.
static func _palette_tags_found(palettes: Dictionary, object_graphics: Dictionary) -> bool:
	var tags: Array = palettes["rows"].map(func(row: Array) -> int: return int(row[0]))
	var needed: Array = []
	for type: int in Gen3ObjectSprites.USED_REFLECTION_TYPES:
		needed.append_array(palettes["tag_sets"][type])
	var sets: Dictionary = {Gen3ObjectSprites.PALSLOT_PLAYER: "player_reflections",
		Gen3ObjectSprites.PALSLOT_NPC_SPECIAL: "special_reflections"}
	for row: Dictionary in object_graphics.get("object_graphics", []) + object_graphics.get("mauville_graphics", []):
		var slot: int = int(row["palette_slot"])
		var reflection_tag: int = int(row.get("reflection_palette_tag", Gen3ObjectSprites.PALETTE_TAG_NONE))
		if reflection_tag != Gen3ObjectSprites.PALETTE_TAG_NONE and not row.get("disable_reflection_palette_load", false):
			needed.append(reflection_tag)
		if sets.has(slot):
			needed.append(int(row["palette_tag"]))
			var reflections: Array = palettes[sets[slot]].get(str(int(row["palette_tag"])), [])
			for type: int in Gen3ObjectSprites.USED_REFLECTION_TYPES:
				needed.append_array(reflections.slice(type, type + 1))
	for tag: int in needed:
		if not tags.has(tag):
			return false
	return true


static func _reflection_sets(rom: RomFile, at: int) -> Dictionary:
	var out: Dictionary = {}
	while rom.in_bounds(at, 8) and rom.u16le(at) != Gen3ObjectSprites.PALETTE_TAG_NONE:
		var data: int = Gen3Layout.read_pointer(rom, at + 4, Gen3ObjectSprites.REFLECTION_TYPES * 2, 2)
		if data < 0:
			return {}
		if not out.has(str(rom.u16le(at))):
			out[str(rom.u16le(at))] = range(Gen3ObjectSprites.REFLECTION_TYPES).map(
				func(type: int) -> int: return rom.u16le(data + type * 2))
		at += 8
	return out if rom.in_bounds(at, 2) and rom.u16le(at) == Gen3ObjectSprites.PALETTE_TAG_NONE else {}


## `GetStepAnimTable`'s `animPos` by anims table; Ruby's `sub_805FE28` steps every table.
static func _step_anims(rom: RomFile, layout: Dictionary, tables: Dictionary, out: Dictionary) -> bool:
	if not layout.has("step_anims"):
		for anims: String in tables:
			out[anims] = RUBY_STEP_POSITIONS
		return true
	var at: int = int(layout["step_anims"])
	while rom.in_bounds(at, 8) and rom.u32le(at) != 0:
		var anims: int = Gen3Layout.read_pointer(rom, at, 4)
		if anims < 0 or _anim_table(rom, anims).is_empty() or out.size() == STEP_ANIMS_LIMIT:
			return false
		out[str(anims)] = Array(rom.slice(at + 4, 4))
		at += 8
	return rom.in_bounds(at, 8)


## Up to [param count] sequences, or until a word is no sequence pointer; tables can run into the next one.
static func _anim_table(rom: RomFile, at: int, count: int = -1) -> Array:
	var out: Array = []
	while out.size() != count:
		var sequence: int = Gen3Layout.read_pointer(rom, at + out.size() * 4, 4)
		var words: Array = [] if sequence < 0 else _anim_sequence(rom, sequence)
		if words.is_empty():
			return out
		out.append(words)
	return out


## `union AnimCmd` words through `ANIMCMD_END` or `ANIMCMD_JUMP`; a frame's clear top byte keeps other data out.
static func _anim_sequence(rom: RomFile, at: int) -> Array:
	var out: Array = []
	while out.size() < Gen3SpriteAnim.SEQUENCE_LIMIT and rom.in_bounds(at + out.size() * 4, 4):
		var word: int = rom.u32le(at + out.size() * 4)
		if word >> 24 != 0:
			return []
		out.append(word)
		if word & 0xFFFF == Gen3SpriteAnim.JUMP:
			return out if (word >> 16) & 0x3F < out.size() else []
		if word & 0xFFFF == Gen3SpriteAnim.END:
			return out
	return []


static func _affine_table(rom: RomFile, at: int) -> Array:
	var out: Array = []
	while true:
		var sequence: int = Gen3Layout.read_pointer(rom, at + out.size() * 4, 8)
		var rows: Array = [] if sequence < 0 else _affine_sequence(rom, sequence)
		if rows.is_empty():
			return out
		out.append(rows)
	return out


## `union AffineAnimCmd`: eight-byte stride, signed scales/rotation and two zero frame-padding bytes.
static func _affine_sequence(rom: RomFile, at: int) -> Array:
	var out: Array = []
	while out.size() < 256 and rom.in_bounds(at + out.size() * 8, 8):
		var p: int = at + out.size() * 8
		var kind: int = rom.u16le(p)
		if kind in [Gen3AffineAnim.LOOP, Gen3AffineAnim.JUMP, Gen3AffineAnim.END]:
			out.append([kind, rom.u16le(p + 2)])
			if kind == Gen3AffineAnim.END:
				return out
			if kind == Gen3AffineAnim.JUMP:
				return out if rom.u16le(p + 2) < out.size() else []
		else:
			if rom.u16le(p + 6) != 0:
				return []
			out.append([rom.s16le(p), rom.s16le(p + 2), rom.s8(p + 4), rom.u8(p + 5)])
	return []


static func _headers(rom: RomFile, layout: Dictionary) -> Dictionary:
	var sizes: Array = layout["map_group_sizes"]
	var table: int = int(layout["map_groups"])
	if not rom.in_bounds(table, sizes.size() * 4):
		return {}
	var out: Dictionary = {}
	for group: int in sizes.size():
		var pointers: int = Gen3Layout.read_pointer(rom, table + group * 4, int(sizes[group]) * 4)
		if pointers < 0:
			return {}
		for number: int in int(sizes[group]):
			var at: int = Gen3Layout.read_pointer(rom, pointers + number * 4, HEADER_SIZE)
			var row: Dictionary = _header(rom, layout, at)
			if row.is_empty():
				return {}
			row.merge({"group": group, "number": number})
			out["%d:%d" % [group, number]] = row
	return out


static func _header(rom: RomFile, layout: Dictionary, at: int) -> Dictionary:
	if at < 0:
		return {}
	var frlg: bool = rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	var map_layout: int = Gen3Layout.read_pointer(rom, at, 28 if frlg else 24)
	var events: int = Gen3Layout.read_pointer(rom, at + 4, 20)
	var scripts: int = 0 if rom.u32le(at + 8) == 0 else Gen3Layout.read_pointer(rom, at + 8, 1, 1)
	if map_layout < 0 or events < 0 or scripts < 0:
		return {}
	var dimensions: Dictionary = _layout(rom, map_layout, frlg)
	var connections: Array = _connections(rom, layout, at + 12)
	var event_rows: Dictionary = Gen3Events.read(rom, layout, events)
	var script_rows: Array = Gen3Events.map_scripts(rom, scripts)
	if dimensions.is_empty() or connections == [{}] or event_rows.is_empty() or script_rows == [{}]:
		return {}
	var out: Dictionary = {
		"header_offset": at, "layout_offset": map_layout,
		"events_offset": events, "scripts_offset": scripts,
		"music": rom.u16le(at + 16), "layout_id": rom.u16le(at + 18),
		"region_map_section": rom.u8(at + 20), "requires_flash": rom.u8(at + 21) != 0,
		"weather": rom.u8(at + 22), "map_type": rom.u8(at + 23),
		"battle_scene": rom.u8(at + 27), "connections": connections,
		"events": event_rows, "map_scripts": script_rows,
	}
	out.merge(dimensions)
	out.merge(_flags(rom, at, frlg))
	return out


static func _layout(rom: RomFile, at: int, frlg: bool) -> Dictionary:
	var width: int = rom.u32le(at)
	var height: int = rom.u32le(at + 4)
	var border_width: int = rom.u8(at + 24) if frlg else 2
	var border_height: int = rom.u8(at + 25) if frlg else 2
	if width < 1 or height < 1 or width > 0x7FFF or height > 0x7FFF \
		or border_width < 1 or border_height < 1:
		return {}
	var border: int = Gen3Layout.read_pointer(rom, at + 8, border_width * border_height * 2, 2)
	var blocks: int = Gen3Layout.read_pointer(rom, at + 12, width * height * 2, 2)
	var primary: int = Gen3Layout.read_pointer(rom, at + 16, 24)
	var secondary: int = Gen3Layout.read_pointer(rom, at + 20, 24)
	if border < 0 or blocks < 0 or primary < 0 or secondary < 0:
		return {}
	return {"width": width, "height": height, "border_width": border_width,
		"border_height": border_height, "border_offset": border, "blocks_offset": blocks,
		"primary_tileset_offset": primary, "secondary_tileset_offset": secondary}


## Ruby's flags only carry show_map_name; running/cycling are code rules there.
static func _flags(rom: RomFile, at: int, frlg: bool) -> Dictionary:
	if rom.id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE]:
		return {"flags": rom.u8(at + 26), "escape_rope": rom.u8(at + 25),
			"show_map_name": rom.u8(at + 26) != 0}
	var flags: int = rom.u8(at + (25 if frlg else 26))
	var out: Dictionary = {
		"allow_cycling": rom.u8(at + 24) != 0 if frlg else (flags & 1) != 0,
		"allow_escaping": (flags & (1 if frlg else 2)) != 0,
		"allow_running": (flags & (2 if frlg else 4)) != 0,
		"show_map_name": (flags & (4 if frlg else 8)) != 0,
	}
	if frlg:
		out["floor_number"] = rom.s8(at + 26)
	return out


static func _connections(rom: RomFile, layout: Dictionary, pointer_at: int) -> Array:
	if rom.u32le(pointer_at) == 0:
		return []
	var at: int = Gen3Layout.read_pointer(rom, pointer_at, 8)
	if at < 0:
		return [{}]
	var count: int = rom.u32le(at)
	if count < 1 or count > 255:
		return [{}]
	var list: int = Gen3Layout.read_pointer(rom, at + 4, count * 12)
	if list < 0:
		return [{}]
	var out: Array = []
	for slot: int in count:
		var row: int = list + slot * 12
		var direction: int = rom.u8(row)
		var group: int = rom.u8(row + 8)
		var number: int = rom.u8(row + 9)
		if direction < 1 or direction > 6 or not Gen3Layout.valid_map(layout, group, number):
			return [{}]
		var offset: int = rom.u32le(row + 4)
		out.append({"direction": direction, "offset": offset if offset < 0x80000000 else offset - 0x100000000,
			"group": group, "number": number})
	return out


static func _encounters(rom: RomFile, layout: Dictionary, headers: Dictionary) -> Dictionary:
	var at: int = int(layout["wild_headers"])
	var count: int = int(layout["wild_header_count"])
	if not rom.in_bounds(at, (count + 1) * WILD_HEADER_SIZE):
		return {}
	var end: int = at + count * WILD_HEADER_SIZE
	if rom.u8(end) != 0xFF or rom.u8(end + 1) != 0xFF:
		return {}
	var out: Dictionary = {"land": {}, "water": {}, "rock_smash": {},
		"old_rod": {}, "good_rod": {}, "super_rod": {}}
	var seen: Dictionary = {}
	for index: int in count:
		var row: int = at + index * WILD_HEADER_SIZE
		var key: String = "%d:%d" % [rom.u8(row), rom.u8(row + 1)]
		if not headers.has(key):
			return {}
		var variant: int = int(seen.get(key, 0))
		seen[key] = variant + 1
		if not _encounter_methods(rom, layout, row, key, variant, out):
			return {}
	return out


## `GetCurrentMapWildMonHeaderId` adds Altering Cave's set to its first row; each keeps its ordinal, absent methods too.
static func _encounter_methods(rom: RomFile, layout: Dictionary, at: int, key: String, variant: int, out: Dictionary) -> bool:
	var records: Dictionary = {}
	for method: int in WILD_METHODS.size():
		var pointer_at: int = at + 4 + method * 4
		if rom.u32le(pointer_at) == 0:
			continue
		var record: Dictionary = _wild_info(rom, layout, pointer_at, method)
		if record.is_empty():
			return false
		if method < 3:
			records[WILD_METHODS[method]] = record
			continue
		for rod: String in RODS:
			var rod_record: Dictionary = record.duplicate(true)
			rod_record["slots"] = record["slots"].slice(int(RODS[rod][0]), int(RODS[rod][1]))
			records[rod] = rod_record
	for method: String in out:
		var table: Dictionary = out[method]
		if not records.has(method) and not table.has(key):
			continue
		var variants: Array = table.get(key, [])
		while variants.size() < variant:
			variants.append({})
		variants.append(records.get(method, {}))
		table[key] = variants
	return true


static func _wild_info(rom: RomFile, layout: Dictionary, pointer_at: int, method: int) -> Dictionary:
	var at: int = Gen3Layout.read_pointer(rom, pointer_at, 8)
	if at < 0:
		return {}
	var rate: int = rom.u8(at)
	var chances: Array = SLOT_CHANCES[method]
	var mons: int = Gen3Layout.read_pointer(rom, at + 4, chances.size() * 4)
	if rate > 100 or mons < 0:
		return {}
	var slots: Array = []
	for slot: int in chances.size():
		var row: int = mons + slot * 4
		var low: int = rom.u8(row)
		var high: int = rom.u8(row + 1)
		var species: int = Gen3Layout.national_number(rom, layout, rom.u16le(row + 2))
		if low < 1 or low > 100 or high < 1 or high > 100 or species < 1 or species > Gen3Layout.NATIONAL_DEX_COUNT:
			return {}
		slots.append({"slot": slot, "min_level": low, "max_level": high,
			"species": species, "chance": int(chances[slot])})
	return {"rate": rate, "slots": slots}


## Attribute arrays follow their eight-word metatile arrays; FRLG's `Tileset` swaps their pointer and the callback.
static func _graphics(rom: RomFile, layout: Dictionary, headers: Dictionary) -> Dictionary:
	var graphics: Dictionary = {"layouts": {}, "tilesets": {}, "layout_table": []}
	for header: Dictionary in headers.values():
		if not _read_layout(rom, header, graphics):
			return {}
	var table: Array = layout.get("map_layouts", [0, 0])
	var frlg: bool = rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	for index: int in int(table[1]):
		var at: int = Gen3Layout.rom_offset(rom.u32le(int(table[0]) + index * 4))
		var row: Dictionary = _layout(rom, at, frlg) if rom.in_bounds(at, 28) else {}
		if not row.is_empty(): # NULL and unfinished rows stay empty; no script names one, which gen3_tables checks.
			row["layout_offset"] = at
			if not _read_layout(rom, row, graphics):
				return {}
		graphics["layout_table"].append(row)
	return graphics


static func _read_layout(rom: RomFile, shape: Dictionary, graphics: Dictionary) -> bool: # Both tables, by offset, from a header or a `gMapLayouts` row.
	var layouts: Dictionary = graphics["layouts"]
	var tilesets: Dictionary = graphics["tilesets"]
	var key: String = str(shape["layout_offset"])
	if not layouts.has(key):
		layouts[key] = {
			"blocks": {"bytes": Array(rom.slice(shape["blocks_offset"], shape["width"] * shape["height"] * 2))},
			"border": {"bytes": Array(rom.slice(shape["border_offset"], shape["border_width"] * shape["border_height"] * 2))},
		}
	for field: String in ["primary_tileset_offset", "secondary_tileset_offset"]:
		key = str(shape[field])
		if not tilesets.has(key):
			tilesets[key] = _tileset(rom, int(shape[field]))
		var record: Dictionary = tilesets[key]
		if record.is_empty() or bool(record["secondary"]) != (field == "secondary_tileset_offset"):
			return false
	return true


static func _tileset(rom: RomFile, at: int) -> Dictionary:
	var frlg: bool = rom.id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN]
	var attribute_size: int = 4 if frlg else 2
	var secondary: int = rom.u8(at + 1)
	if rom.u8(at) > 1 or secondary > 1:
		return {}
	var split: int = primary_tile_count(rom.id)
	var capacity: int = 1024 - split if secondary == 1 else split
	var tiles: int = Gen3Layout.read_pointer(rom, at + 4, 4)
	var metatiles: int = Gen3Layout.read_pointer(rom, at + 12, 16, 2)
	var attributes: int = Gen3Layout.read_pointer(rom, at + (20 if frlg else 16), attribute_size, attribute_size)
	var count: int = (attributes - metatiles) / 16
	if tiles < 0 or metatiles < 0 or attributes < 0 or count < 1 or count > capacity \
		or (attributes - metatiles) % 16 != 0 \
		or not rom.in_bounds(attributes, count * attribute_size):
		return {}
	var tile_bytes: PackedByteArray = _tile_bytes(rom, tiles, capacity, rom.u8(at) == 1)
	if tile_bytes.is_empty():
		return {}
	var palette: Dictionary = _tileset_palette(rom, at, frlg, secondary)
	var callback: int = int(palette.get("callback_offset", 0))
	var animation: Dictionary = Gen3TilesetAnims.read(rom, callback) if callback != 0 else {}
	if palette.is_empty() or (callback != 0 and animation.is_empty()):
		return {}
	var out: Dictionary = {"compressed": rom.u8(at) == 1, "secondary": secondary == 1,
		"tile_offset": split if secondary == 1 else 0, "tile_count": tile_bytes.size() / 32,
		"metatile_offset": split if secondary == 1 else 0, "metatile_count": count,
		"attribute_size": attribute_size,
		"tiles": {"bytes": Array(tile_bytes)},
		"metatiles": {"bytes": Array(rom.slice(metatiles, count * 16))},
		"attributes": {"bytes": Array(rom.slice(attributes, count * attribute_size))},
		"metatile_tail": {"bytes": Array(_tail(rom, metatiles + count * 16, (capacity - count) * 16))},
		"attribute_tail": {"bytes": Array(_tail(rom, attributes + count * attribute_size,
			(capacity - count) * attribute_size))},
		"animation": animation}
	out.merge(palette)
	return out


## The ROM after a metatile or attribute array, to the bank's id space: `DrawMetatileAt` and `GetMetatileAttributesById`
## read past it for an id the tileset lacks, which a strip from a map on another secondary tileset brings in.
static func _tail(rom: RomFile, at: int, length: int) -> PackedByteArray:
	return rom.slice(at, clampi(rom.size() - at, 0, length))


static func _tile_bytes(rom: RomFile, at: int, capacity: int, compressed: bool) -> PackedByteArray:
	if compressed and (rom.u32le(at) >> 8) % GbaTiles.TILE_BYTES != 0:
		return PackedByteArray()
	var bytes: PackedByteArray = GbaLz.decompress(rom.bytes(), at) if compressed \
		else rom.slice(at, capacity * GbaTiles.TILE_BYTES)
	if bytes.size() < GbaTiles.TILE_BYTES or bytes.size() > capacity * GbaTiles.TILE_BYTES:
		return PackedByteArray()
	return bytes


static func _tileset_palette(rom: RomFile, at: int, frlg: bool, secondary: int) -> Dictionary:
	var primary_pals: int = 7 if frlg else 6
	var total_pals: int = 12 if rom.id in [RomRegistry.RUBY, RomRegistry.SAPPHIRE] else 13
	var first_pal: int = primary_pals if secondary == 1 else 0
	var pal_count: int = total_pals - primary_pals if secondary == 1 else primary_pals
	var palettes: int = Gen3Layout.read_pointer(rom, at + 8, total_pals * 32 if secondary == 1 else primary_pals * 32)
	var callback: int = rom.u32le(at + (16 if frlg else 20))
	var callback_offset: int = Gen3Layout.rom_offset(callback & ~1)
	if palettes < 0 or (callback != 0 and ((callback & 1) == 0 or not rom.in_bounds(callback_offset, 2))):
		return {}
	return {"palette_offset": first_pal, "palette_count": pal_count,
		"callback_offset": callback_offset if callback != 0 else 0,
		"palettes": {"bytes": Array(rom.slice(palettes + first_pal * 32, pal_count * 32))}}


static func primary_tile_count(id: StringName) -> int:
	return 640 if id in [RomRegistry.FIRERED, RomRegistry.LEAFGREEN] else 512


## One metatile id's tiles and attributes; past the rows it reads the ROM after the arrays, and past that nothing.
static func metatile(tileset: Dictionary, number: int) -> Dictionary:
	var row: Array = _metatile_row(tileset, number)
	if row.is_empty():
		return {}
	var tiles: PackedByteArray = row[0]
	var index: int = row[2]
	var raw: int = metatile_attributes(tileset, number)
	var entries: Array = []
	for slot: int in 8:
		var word: int = tiles.decode_u16(index * 16 + slot * 2)
		entries.append({"tile": word & 0x3FF, "flip_x": (word & 0x400) != 0,
			"flip_y": (word & 0x800) != 0, "palette": word >> 12})
	return {"tiles": entries, "attributes": raw, "behavior": behavior(tileset, raw),
		"layer_type": layer_type(tileset, raw)}


## The raw attribute word of the id [method metatile] reads, or -1 where it is empty.
static func metatile_attributes(tileset: Dictionary, number: int) -> int:
	var row: Array = _metatile_row(tileset, number)
	if row.is_empty():
		return -1
	var words: PackedByteArray = row[1]
	return words.decode_u32(row[2] * 4) if _wide(tileset) else words.decode_u16(row[2] * 2)


static func behavior(tileset: Dictionary, raw: int) -> int:
	return raw & (0x1FF if _wide(tileset) else 0xFF)


static func layer_type(tileset: Dictionary, raw: int) -> int:
	return (raw >> 29) & 3 if _wide(tileset) else (raw >> 12) & 15


static func _wide(tileset: Dictionary) -> bool:
	return int(tileset["attribute_size"]) == 4


## The metatile and attribute arrays an id reads and its index in them.
static func _metatile_row(tileset: Dictionary, number: int) -> Array:
	var index: int = number - int(tileset.get("metatile_offset", 0))
	var count: int = int(tileset.get("metatile_count", 0))
	if index < 0:
		return []
	if index < count:
		return [tileset["metatiles"]["bytes"], tileset["attributes"]["bytes"], index]
	index -= count
	var tiles: PackedByteArray = tileset["metatile_tail"]["bytes"]
	var words: PackedByteArray = tileset["attribute_tail"]["bytes"]
	if (index + 1) * 16 > tiles.size() or (index + 1) * int(tileset["attribute_size"]) > words.size():
		return []
	return [tiles, words, index]
