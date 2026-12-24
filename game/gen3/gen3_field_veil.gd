class_name Gen3FieldVeil
extends RefCounted # The fog weathers' sprites, whose one opaque picture tiles the whole screen in half light: drawn as one, where [Gen3FieldVram] draws any other sprite pixel by pixel.

const SIDE: int = 64
const WRAP := Vector2i(512, 256)

static var _drawn: Array = [] # The last picture's tiles and colours, then its [Image].
static var _thinned: Array = [] # The last [method thin] picture's source and weights, then its [Image].

var priority: int = 0
var from: int = 0 # Its first entry in the OAM; the sprites after its last one are all behind it.
var _tile: Image
var _places: Array[Vector2i] = []


static func of(oam: Array, size: Vector2i, colors: Gen3Palette) -> Gen3FieldVeil: # Null when no such sprites cover the screen.
	var veil := Gen3FieldVeil.new()
	while veil.from < oam.size() and not _is_whole(oam[veil.from]):
		veil.from += 1
	if veil.from == oam.size():
		return null
	var first: Dictionary = oam[veil.from]
	veil.priority = first["priority"]
	for before: int in veil.from:
		if int(oam[before]["priority"]) > veil.priority:
			return null
	var room: int = size.x * size.y
	for at: int in range(veil.from, oam.size()):
		var sprite: Dictionary = oam[at]
		if not _is_whole(sprite) or sprite["priority"] != first["priority"] or sprite["palette"] != first["palette"] or sprite["tiles"] != first["tiles"]:
			break
		var place: Vector2i = _on_screen(sprite)
		var area: Rect2i = Rect2i(place, Vector2i(SIDE, SIDE)).intersection(Rect2i(Vector2i.ZERO, size))
		if area.has_area() and place not in veil._places:
			veil._places.append(place)
			room -= area.get_area()
	if room != 0 or veil._places.any(func(place: Vector2i) -> bool: return (place - veil._places[0]) % SIDE != Vector2i.ZERO):
		return null
	veil._tile = _picture(first, colors)
	return veil


static func _is_whole(sprite: Dictionary) -> bool:
	return bool(sprite.get("blend", false)) and sprite["size"] == Vector2i(SIDE, SIDE) and not sprite.has("matrix") and not sprite["flip"].x and not sprite["flip"].y \
		and Gen3FieldVram.opaque_texels(sprite).size() == SIDE * SIDE


static func _on_screen(sprite: Dictionary) -> Vector2i:
	return Vector2i(wrapi(sprite["x"], -SIDE, WRAP.x - SIDE), wrapi(sprite["y"], -SIDE, WRAP.y - SIDE))


static func _picture(sprite: Dictionary, colors: Gen3Palette) -> Image:
	var bank: int = (Gen3Palette.OBJ_OFFSET + int(sprite["palette"]) * 16) * 2
	var palette: PackedByteArray = colors.faded.slice(bank, bank + 32)
	if _drawn.is_empty() or _drawn[0] != sprite["tiles"] or _drawn[1] != palette:
		_drawn = [sprite["tiles"], palette, Gen3Canvas.tiles(sprite["tiles"], Gen3Canvas.colors(palette), SIDE / 8)]
	return _drawn[2]


func whole(size: Vector2i) -> Image: # Its own colours over the screen, for the windows to cut.
	return _tiled(_tile, size)


func thin(size: Vector2i, weights: Vector2i) -> Image: # [method whole] as [method Gen3FieldVram.sprites_picture] holds it.
	if _thinned.is_empty() or _thinned[0] != _tile or _thinned[1] != weights:
		var words: PackedInt32Array = _tile.get_data().to_int32_array()
		for at: int in words.size():
			words[at] = Gen3FieldVram.thinned(words[at], weights)
		_thinned = [_tile, weights, Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, words.to_byte_array())]
	return _tiled(_thinned[2], size)


func _tiled(tile: Image, size: Vector2i) -> Image:
	var out: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for place: Vector2i in _places:
		out.blit_rect(tile, Rect2i(0, 0, SIDE, SIDE), place)
	return out


func cover(screen: Image, under: Image, shown: Image, weights: Vector2i) -> void: # Over [param screen] where [param shown] is left of [method whole]: mixed with [param under], and alone where that is clear.
	var area := Rect2i(Vector2i.ZERO, screen.get_size())
	var mixed: Image = Gen3Light.levels(under)
	var light: Image = Gen3Light.lit(_tile, weights.x, weights.y)
	for place: Vector2i in _places:
		mixed.blend_rect(light, Rect2i(0, 0, SIDE, SIDE), place)
	var alone: Image = shown.duplicate()
	alone.blit_rect_mask(Gen3Light.seen(mixed), under, area, Vector2i.ZERO)
	screen.blit_rect_mask(alone, shown, area, Vector2i.ZERO)
