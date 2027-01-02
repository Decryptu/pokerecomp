class_name Gen4Layer
extends Node2D

## One background of a screen: tiles, a map of them and a scroll that wraps. The map is what
## changes in play, and it is all that is sent again when it does.

const ATLAS: int = 32 ## Tiles across the texture.
const SPOT: String = "ivec2 spot = ivec2(floor(at)) + scroll;" ## Of [constant SHADER], for what moves its lines.
const SHADER: String = """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D tiles : filter_nearest;
uniform sampler2D map : filter_nearest;
uniform sampler2D colours : filter_nearest;
uniform ivec2 scroll = ivec2(0);
uniform ivec2 area = ivec2(32);
uniform int step = 16;
uniform ivec2 grain = ivec2(1);
uniform float light = 0.0;
#ifdef SUMMED
uniform vec2 parts; // Of its own colours, and of what is under it.
#endif
#ifdef MIXED
""" + Gen4Palette.MIX + """
#endif
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	ivec2 whole = area * 8;
	""" + SPOT + """
	spot -= ivec2(floor(at)) % grain;
	spot = ((spot % whole) + whole) % whole;
	vec4 entry = texelFetch(map, spot / 8, 0);
	int low = int(entry.r * 255.0 + 0.5);
	int high = int(entry.g * 255.0 + 0.5);
	int tile = low + (high & 3) * 256;
	ivec2 inside = spot % 8;
	inside.x = (high & 4) != 0 ? 7 - inside.x : inside.x;
	inside.y = (high & 8) != 0 ? 7 - inside.y : inside.y;
	int index = int(texelFetch(tiles, ivec2(tile % 32, tile / 32) * 8 + inside, 0).r * 255.0 + 0.5);
	int colour = index + (high >> 4) * step;
	COLOR.rgb = texelFetch(colours, ivec2(colour % 256, colour / 256), 0).rgb;
	COLOR.rgb = light < 0.0 ? COLOR.rgb * (1.0 + light) : mix(COLOR.rgb, vec3(1.0), light);
	COLOR.a = index == 0 ? 0.0 : COLOR.a;
#ifdef SUMMED
	COLOR = index == 0 ? vec4(0.0) : vec4(COLOR.rgb * parts.x, 1.0 - parts.y);
#endif
#ifdef MIXED
	COLOR.rgb = mixed(COLOR.rgb, textureLod(under, SCREEN_UV, 0.0).rgb);
#endif
}
"""
const MODE: String = "render_mode unshaded"
const SUMMED: String = "#define SUMMED\nrender_mode unshaded, blend_premul_alpha"
const MIXED: String = "#define MIXED\nrender_mode unshaded"
const WHOLE: int = 16
const OPAQUE := Vector2i(WHOLE, 0)

static var _shader: Shader
static var _summed: Shader
static var _mixed: Shader

var palette: Gen4Palette:
	set(value):
		palette = value
		(material as ShaderMaterial).set_shader_parameter(&"colours", value.texture)
var step: int = Gen4Palette.ROW: ## Colours a palette number counts: 16, 256 with extended palettes, 0 for one of 256.
	set(value):
		step = value
		(material as ShaderMaterial).set_shader_parameter(&"step", value)
var _blend := OPAQUE ## Sixteenths of its own colours and of what is under them.
var scroll := Vector2i.ZERO: ## As the hardware's: what is at the screen's top left.
	set(value):
		if scroll != value:
			scroll = value
			(material as ShaderMaterial).set_shader_parameter(&"scroll", value)
var shown := Rect2i(Vector2i.ZERO, Gen4Surface.SIZE): ## The part of the screen it is let into (`G2_SetWnd0Position`).
	set(value):
		shown = value
		parts = [value]
var parts: Array[Rect2i] = [Rect2i(Vector2i.ZERO, Gen4Surface.SIZE)]: ## The same, where [Gen4Windows] let it into more than a rectangle.
	set(value):
		if parts != value:
			parts = value
			queue_redraw()
var light: int = 0: ## `G2_SetBlendBrightness` on this background alone, as [member Gen4Surface.brightness].
	set(value):
		if light != value:
			light = value
			(material as ShaderMaterial).set_shader_parameter(&"light", value / float(WHOLE))
var grain := Vector2i.ONE: ## The squares of a mosaic (`G2_SetBGMosaicSize`, which has one less).
	set(value):
		if grain != value:
			grain = value
			(material as ShaderMaterial).set_shader_parameter(&"grain", value)
var size := Vector2i(32, 32) ## Of the map, in tiles.
var entries := PackedInt32Array()
var tiles := PackedByteArray() ## One index a pixel, tile after tile.
var _tiles_dirty: bool = false
var _map_dirty: bool = true
var _tile_texture: ImageTexture
var _map_texture: ImageTexture


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = _shader
	entries.resize(size.x * size.y)


func add_up(own: int, under: int) -> void: ## `G2_SetBlendAlpha`, this background the first of the two: so many sixteenths of it and of what it is seen over, which need not make a whole.
	if _summed == null:
		_summed = Shader.new()
		_summed.code = SHADER.replace(MODE, SUMMED)
	(material as ShaderMaterial).shader = _summed
	_blend = Vector2i(mini(own, WHOLE), mini(under, WHOLE))
	(material as ShaderMaterial).set_shader_parameter(&"parts", Vector2(_blend) / WHOLE)


func mix(own: int, under: int) -> void: ## The same to the last of the display's five bits. It reads the screen, so it is for one background a screen, with no 3D scene behind.
	if _mixed == null:
		_mixed = Shader.new()
		_mixed.code = SHADER.replace(MODE, MIXED)
	(material as ShaderMaterial).shader = _mixed
	_blend = Vector2i(mini(own, WHOLE), mini(under, WHOLE))
	(material as ShaderMaterial).set_shader_parameter(&"parts", Vector2(_blend))


func resize(across: int, down: int) -> void: ## Empties the map.
	size = Vector2i(across, down)
	entries = PackedInt32Array()
	entries.resize(across * down)
	(material as ShaderMaterial).set_shader_parameter(&"area", size)
	_map_dirty = true


func put_tiles(pixels: PackedByteArray, first: int = 0) -> void: ## `Bg_LoadTiles`, [param first] in tiles.
	var at: int = first * Nds2d.TILE_PIXELS
	if tiles.size() < at + pixels.size():
		tiles.resize(at + pixels.size())
	if at == 0 and pixels.size() == tiles.size():
		tiles = pixels
	else:
		for index: int in pixels.size():
			tiles[at + index] = pixels[index]
	_tiles_dirty = true


func load_tiles(files: Gen4Files, archive: StringName, member: int, first: int = 0) -> void:
	var source: Dictionary = Nds2d.characters(files.unpacked(archive, member))
	if source["deep"] and step == Gen4Palette.ROW:
		step = 0
	put_tiles(source["pixels"], first)


## `Graphics_LoadTilemapToBgLayer`: the file copied over the map as it stands, for tiles that begin at [param first].
func load_map(files: Gen4Files, archive: StringName, member: int, first: int = 0) -> void:
	var source: Dictionary = Nds2d.screen(files.unpacked(archive, member))
	var tiles: PackedInt32Array = source["entries"]
	for index: int in tiles.size() if first > 0 else 0:
		tiles[index] += first
	put_map(tiles, int(source["width"]))


func put_map(source: PackedInt32Array, across: int) -> void: ## Maps wider than 32 tiles are stored one 32 by 32 block after another.
	if across > 32 or size.x > 32 and across == 32:
		for index: int in mini(source.size(), entries.size()):
			var block: int = index >> 10
			var blocks: int = size.x >> 5
			entries[((block / blocks << 5) + (index >> 5 & 31)) * size.x + (block % blocks << 5) + (index & 31)] = source[index]
	else:
		for index: int in mini(source.size(), entries.size()):
			entries[index / across * size.x + index % across] = source[index]
	_map_dirty = true


func copy_map(source: PackedInt32Array, across: int, from: Rect2i, to: Vector2i) -> void: ## `Bg_CopyToTilemapRect` out of a map stored row by row.
	for y: int in from.size.y:
		for x: int in from.size.x:
			put_entry(to.x + x, to.y + y, source[(from.position.y + y) * across + from.position.x + x])


func put_entry(x: int, y: int, entry: int) -> void:
	if x >= 0 and y >= 0 and x < size.x and y < size.y:
		entries[y * size.x + x] = entry
		_map_dirty = true


func fill(area: Rect2i, entry: int, stride: int = 0) -> void: ## `Bg_FillTilemapRect`; with a [param stride] the tiles count up along and down the area.
	for y: int in area.size.y:
		for x: int in area.size.x:
			put_entry(area.position.x + x, area.position.y + y, entry + (y * stride + x if stride > 0 else 0))


func repaint(area: Rect2i, number: int) -> void: ## `Bg_ChangeTilemapRectPalette`.
	var clipped: Rect2i = area.intersection(Rect2i(Vector2i.ZERO, size))
	for y: int in range(clipped.position.y, clipped.end.y):
		for x: int in range(clipped.position.x, clipped.end.x):
			put_entry(x, y, entries[y * size.x + x] & 0xFFF | number << 12)


func clear() -> void:
	entries.fill(0)
	_map_dirty = true


func flush() -> void:
	if _tiles_dirty:
		_tiles_dirty = false
		var image: Image = Nds2d.tiles_to_image(tiles, ATLAS)
		if _tile_texture == null or Vector2i(_tile_texture.get_size()) != image.get_size():
			_tile_texture = ImageTexture.create_from_image(image)
			(material as ShaderMaterial).set_shader_parameter(&"tiles", _tile_texture)
			queue_redraw()
		else:
			_tile_texture.update(image)
	if _map_dirty:
		_map_dirty = false
		var bytes := PackedByteArray()
		bytes.resize(entries.size() * 2)
		for index: int in entries.size():
			bytes.encode_u16(index * 2, entries[index])
		var image: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, bytes)
		if _map_texture == null or Vector2i(_map_texture.get_size()) != size:
			_map_texture = ImageTexture.create_from_image(image)
			(material as ShaderMaterial).set_shader_parameter(&"map", _map_texture)
		else:
			_map_texture.update(image)


func _draw() -> void:
	if _tile_texture != null:
		for part: Rect2i in parts:
			draw_rect(Rect2(part), Color.WHITE)


func pixel(spot: Vector2i) -> int: ## The index drawn at [param spot] of the screen, 0 for a clear one.
	var at: int = _place(spot)
	return tiles[at] if at < tiles.size() else 0


func _place(spot: Vector2i) -> int: ## In [member tiles].
	var x: int = posmod(spot.x + scroll.x, size.x * Nds2d.TILE)
	var y: int = posmod(spot.y + scroll.y, size.y * Nds2d.TILE)
	var entry: int = entries[(y >> 3) * size.x + (x >> 3)]
	return (entry & 0x3FF) * 64 + (7 - (y & 7) if entry & Nds2d.FLIP_Y else y & 7) * 8 + (7 - (x & 7) if entry & Nds2d.FLIP_X else x & 7)


func stamp(sprite: Gen4Sprite, first: int) -> void: ## The sprite's picture drawn into the tiles seen under it, its colours from [param first] on; each of them must be shown once only.
	var image: Image = sprite.cells.image(0)
	var corner: Vector2i = Vector2i(sprite.position) + sprite.cells.offset(0)
	var source: PackedByteArray = image.get_data()
	var area: Rect2i = Rect2i(corner, image.get_size()).intersection(shown)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var index: int = source[(y - corner.y) * image.get_width() + x - corner.x]
			if index != 0:
				tiles[_place(Vector2i(x, y))] = index + first
	_tiles_dirty = true


func paint(canvas: PackedByteArray, extent: Vector2i, offset: Vector2i) -> void:
	for part: Rect2i in parts:
		_paint_part(canvas, extent, offset + Vector2i(position), part)


func _paint_part(canvas: PackedByteArray, extent: Vector2i, at: Vector2i, part: Rect2i) -> void:
	for y: int in range(part.position.y, mini(extent.y, part.end.y)):
		var spot_y: int = posmod(y - y % grain.y - at.y + scroll.y, size.y * 8)
		for x: int in range(part.position.x, mini(extent.x, part.end.x)):
			var spot_x: int = posmod(x - x % grain.x - at.x + scroll.x, size.x * 8)
			var entry: int = entries[(spot_y >> 3) * size.x + (spot_x >> 3)]
			var inside: int = (7 - (spot_y & 7) if entry & Nds2d.FLIP_Y else spot_y & 7) * 8 + (7 - (spot_x & 7) if entry & Nds2d.FLIP_X else spot_x & 7)
			var pixel: int = (entry & 0x3FF) * 64 + inside
			var index: int = tiles[pixel] if pixel < tiles.size() else 0
			if index != 0:
				_put(canvas, (y * extent.x + x) * 4, (index + (entry >> 12) * step) * 4)


func _put(canvas: PackedByteArray, to: int, from: int) -> void:
	if _blend == OPAQUE:
		canvas.encode_u32(to, palette.bytes.decode_u32(from))
		return
	for part: int in 3:
		canvas[to + part] = mini((palette.bytes[from + part] * _blend.x + canvas[to + part] * _blend.y) / WHOLE, 0xFF)
