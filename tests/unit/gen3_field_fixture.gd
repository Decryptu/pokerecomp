class_name Gen3FieldFixture
extends Gen3MenuFixture # Two bare 8x8 maps, 0:0 and 0:1, for a session on a made-up cartridge.

const SIDE: int = 8
const WARP := Vector2i(2, 3)

var _text_box: Dictionary = {}


static func stand(game: StringName, saved: Gen3EventData = null) -> Gen3FieldScreen: # Standing on the first map's (3, 3).
	return Gen3FieldScreen.open(cartridge_with_maps(game), 0, 0, Vector2i(3, 3), 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT, -1, saved)


static func cartridge_with_maps(game: StringName) -> Gen3FieldFixture:
	var out := Gen3FieldFixture.new()
	out.id = game
	out.generation = RomRegistry.GEN3
	out._sections = {"headers": true, "scripts": true, "gba_graphics": true}
	var empty: Dictionary = {"metatile_tail": {"bytes": PackedByteArray()}, "attribute_tail": {"bytes": PackedByteArray()}, "attribute_size": 2, "tile_offset": 0, "palette_offset": 0,
		"tiles": {"bytes": PackedByteArray()}, "palettes": {"bytes": PackedByteArray()}, "animation": {}}
	var blocks := PackedByteArray()
	for cell: int in SIDE * SIDE:
		blocks.append_array([0, 0x30])
	out._world_tilesets = {"layouts": {"1": {"blocks": {"bytes": blocks}, "border": {"bytes": blocks.slice(0, 8)}}}, "tilesets": {"1": empty, "2": empty}}
	for number: int in 2:
		out._world_headers["0:%d" % number] = {"width": SIDE, "height": SIDE, "border_width": 2, "border_height": 2, "layout_id": 1, "layout_offset": 1,
			"primary_tileset_offset": 1, "secondary_tileset_offset": 2, "map_type": 2, "region_map_section": 1 + number,
			"events": {"objects": [], "warps": [{"x": WARP.x, "y": WARP.y, "elevation": 0, "group": 0, "number": 0x7F, "warp_id": 0}]}}
	var types: Array = []
	for type: int in 12:
		types.append({"ranged": false, "facing": 1})
	out._world_scripts = {"instructions": {}, "texts": {}, "movements": {}, "movement_types": types, "native": {}}
	return out


func with_text() -> Gen3FieldFixture: # A text box of blank letters, for a test that has the field say something.
	_text_box = {"fonts": [{"glyphs": _blank(0x8000), "widths": _blank(0x200)}], "frame": _blank(0x280), "frame_palette": _blank(32), "arrow": _blank(0x280)}
	return self


func world_grass_graphics(_effect: int) -> Dictionary:
	return {"width": 16, "height": 16, "palette_bytes": _blank(32), "anims": [[0xA0000, 0xA0000, 0xA0000, 0xA0000, 0xA0000, 0xA0000, 0xA0000]], "images": [[0, 128]]}


func world_text_box() -> Dictionary:
	return _text_box if not _text_box.is_empty() else super()


func shape(blocks: Dictionary, behaviors: Array) -> void: # Both maps' cells, by cell; metatile N behaves as the Nth of [param behaviors].
	var layout: PackedByteArray = _world_tilesets["layouts"]["1"]["blocks"]["bytes"]
	for cell: Vector2i in blocks:
		layout.encode_u16((cell.x + cell.y * SIDE) * 2, blocks[cell])
	var words := PackedByteArray()
	words.resize(behaviors.size() * 2)
	for number: int in behaviors.size():
		words.encode_u16(number * 2, behaviors[number])
	_world_tilesets["tilesets"]["1"] = _world_tilesets["tilesets"]["1"].merged({"metatile_tail": {"bytes": _blank(behaviors.size() * 16)}, "attribute_tail": {"bytes": words}}, true)
