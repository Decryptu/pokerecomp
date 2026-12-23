class_name Gen3MartAssets
extends RefCounted # `shop.c`'s frame, and the decorations' texts and Emerald's pictures of them, by [Gen3Assets]' `mart_ui` section.

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"frame_tiles": [LZ, 0xE77804, 0xE77804, 0xE85DC8, 0xE85E48, 0xD9AFBC],
	"frame_palette": [LZ, 0xE77900, 0xE77900, 0xE86170, 0xE861F0, 0xD9B0C8],
	"frame_map": [LZ, 0xE77928, 0xE77928, 0xE85EFC, 0xE85F7C, 0xD9B0F0],
	"machine_map": [LZ, 0, 0, 0xE86038, 0xE860B8, 0],
	"price_10000": [0x200, 0xEA2A44, 0xEA2BF0, 0, 0, 0],
}
const DECORATIONS: Array[int] = [0x3EB6E0, 0x3EB73C, 0, 0, 0x5A5C08] # `gDecorations`; FRLG keeps the table but sells none.
const TEXT_LIMIT: int = 0x100
const EMERALD: int = 4
const ICONS: int = 0x5A6BE8 # `gDecorIconTable`.
const SHAPES: int = 0x5A71B0 # `sDecorTilemaps`.
const TILESET: int = 0x3DFC5C # `gTileset_SecretBase`.
const CAVE_TILESET: int = 0x3DFA7C # `gTileset_SecretBaseRedCave`, whose metatiles name the other's tiles.
const TILESET_TILES: int = 0x200
const SHIELDS: Array[int] = [0x2A, 0x2B] # Which `AddDecorationIconObject` lifts by four pixels.
const SPRITE: int = 4 # `DECORPERM_SPRITE`.
const CELLS: Array[Vector2i] = [Vector2i(2, 2), Vector2i(4, 2), Vector2i(8, 4), Vector2i(8, 4), Vector2i(4, 4), Vector2i(2, 4), Vector2i(4, 8), Vector2i(4, 8), Vector2i(8, 8), Vector2i(8, 4)] # `sDecorationMovementInfo`'s sprite by `DECORSHAPE_*`, in tiles.


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var table: int = DECORATIONS[game]
	if table == 0:
		return ""
	var texts := PackedByteArray()
	for id: int in Gen3FieldAssets.DECOR_COUNT:
		var from: int = Gen3Layout.rom_offset(rom.u32le(table + id * Gen3FieldAssets.DECOR_BYTES + 24))
		var length: int = Gen3Text.span(rom.id, rom.bytes(), from, TEXT_LIMIT) if from >= 0 else -1
		if length <= 0:
			return "decoration %d has no text." % id
		texts.append_array(rom.slice(from, length))
	put.call("decor_text", texts, table)
	return _pictures(rom, table, put) if game == EMERALD else ""


static func _pictures(rom: RomFile, table: int, put: Callable) -> String: # `AddDecorationIconObject`: an icon, a piece of the secret bases' tileset, or an object's sprite.
	put.call("base_tiles", rom.slice(_pointer(rom, TILESET + 4), TILESET_TILES * GbaTiles.TILE_BYTES), 0)
	put.call("base_palettes", rom.slice(_pointer(rom, TILESET + 8), 16 * Gen3Layout.PALETTE_BYTES), 0)
	for id: int in Gen3FieldAssets.DECOR_COUNT:
		var row: int = table + id * Gen3FieldAssets.DECOR_BYTES
		var cells: int = _pointer(rom, row + 28)
		if rom.u32le(ICONS + id * 8) != 0:
			put.call("decor_icon_%d" % id, Gen3Assets.pointed(rom, ICONS, id * 2, LZ), 0)
			put.call("decor_palette_%d" % id, Gen3Assets.pointed(rom, ICONS, id * 2 + 1, LZ), 0)
		elif rom.bytes()[row + 17] == SPRITE:
			put.call("decor_object_%d" % id, rom.slice(cells, 2), 0)
		else:
			put.call("decor_map_%d" % id, _map(rom, rom.bytes()[row + 18], cells), 0)
	return ""


static func _pointer(rom: RomFile, at: int) -> int:
	return Gen3Layout.rom_offset(rom.u32le(at))


static func _map(rom: RomFile, shape: int, cells: int) -> PackedByteArray: # `SetDecorSelectionMetatiles`, whose shape's size and rows tell [Gen3MartView] its width.
	var words: int = _pointer(rom, CAVE_TILESET + 12)
	var rows: int = SHAPES + shape * 16
	var bank: int = rom.u16le(words + (rom.u16le(cells) * 8 + 7) * 2) & 0xF000
	var out := PackedByteArray([CELLS[shape].x, CELLS[shape].y])
	out.resize(2 + CELLS[shape].x * CELLS[shape].y * 2)
	for index: int in rom.bytes()[rows + 12]:
		var to: int = rom.bytes()[_pointer(rom, rows) + index]
		var cell: int = rom.u16le(cells + rom.bytes()[_pointer(rom, rows + 4) + index] * 2)
		var corner: int = rom.bytes()[_pointer(rom, rows + 8) + index]
		out.encode_u16(2 + to * 2, rom.u16le(words + (cell * 8 + corner) * 2) & 0x0FFF | bank)
	return out


static func picture(data: GameData, id: int) -> Image: # An icon, a piece of the secret bases' tileset or an object's own sprite.
	var assets: Gen3Assets = data.gen3_assets(&"mart_ui")
	if assets.has("decor_icon_%d" % id):
		return Gen3Canvas.tiles(assets.bytes("decor_icon_%d" % id), Gen3Canvas.colors(assets.bytes("decor_palette_%d" % id)), 3)
	if assets.has("decor_map_%d" % id):
		var map: PackedByteArray = assets.bytes("decor_map_%d" % id)
		return Gen3Canvas.tilemap(assets.bytes("base_tiles"), map.slice(2), Gen3Canvas.colors(assets.bytes("base_palettes")), Vector2i(map[0], map[1]))
	var graphics: Dictionary = data.world_object_graphics(assets.bytes("decor_object_%d" % id).decode_u16(0))
	var frame: Array = graphics["images"][0]
	return Gen3Canvas.tiles(data.world_sprite_image(int(frame[0]), int(frame[1])), Gen3Canvas.colors(data.world_object_palette(int(graphics["palette_tag"]))), int(graphics["width"]) / 8)


static func draw_decoration(canvas: Gen3Canvas, data: GameData, id: int, center: Vector2i, made: Image = null) -> void: # `AddDecorationIconObject`; [param made] is a [method picture] kept from before.
	var image: Image = made if made != null else picture(data, id)
	if data.gen3_assets(&"mart_ui").has("decor_icon_%d" % id):
		canvas.draw(image, center - Vector2i(12, 12))
	else:
		canvas.draw(image, center - image.get_size() / 2 - Vector2i(0, 4 if id in SHIELDS else 0))


static func text(data: GameData, id: int) -> String: # A decoration's description.
	var bytes: PackedByteArray = data.gen3_assets(&"mart_ui").bytes("decor_text")
	var from: int = 0
	for index: int in id:
		from = bytes.find(Gen3Text.EOS, from) + 1
	return Gen3Text.decode_fixed(data.id, bytes, from, bytes.size() - from)
