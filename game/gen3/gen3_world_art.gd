class_name Gen3WorldArt
extends RefCounted # The pictures one map's metatiles are drawn with, for a mod that builds the map itself. Their colours are the tilesets' own, with no fade and no weather in them; [method tone] is what those do.

const CELL := Rect2i(0, 0, 16, 16)
const WORDS: int = 8 # Of a metatile's two layers.
const BG_COLORS: int = 13 * 16 # Past them the palettes are the text's.
const PLAIN: Array[Vector3] = [Vector3.ONE, Vector3.ZERO]

var grid: Gen3MapGrid
var _pictures := Gen3FieldVram.new()
var _live: Gen3FieldVram = null
var _users: Dictionary = {} # The metatiles each tile is part of.


static func of(map: Gen3MapGrid) -> Gen3WorldArt: # A map nobody is on, whose tiles stand still.
	var art := Gen3WorldArt.new()
	art.grid = map
	art._pictures = Gen3FieldVram.load(map.primary, map.secondary)
	return art


static func live(field: Gen3FieldScreen) -> Gen3WorldArt:
	var art := Gen3WorldArt.new()
	art.grid = field.host.objects.camera.grid
	art._live = field.vram
	art._pictures.palette = Gen3Palette.new()
	art._take()
	return art


func stale(field: Gen3FieldScreen) -> bool: # Whether [param field] has loaded others since.
	return _live != field.vram or grid.primary != field.host.objects.camera.grid.primary or grid.secondary != field.host.objects.camera.grid.secondary


func _take() -> void:
	_pictures.tiles = _live.tiles.duplicate()
	_pictures.palette.load(_live.palette.loaded().slice(0, Gen3Palette.OBJ_OFFSET * 2), 0)


func layers(id: int) -> Array: # The pictures of metatile [param id] from the ground up: the last is over whoever stands there, and one that is clear is null.
	return _pictures.metatile_layers(grid, id)


func picture(id: int) -> Image: # The three together, on the backdrop.
	var out: Image = Image.create_empty(CELL.size.x, CELL.size.y, false, Image.FORMAT_RGBA8)
	out.fill(backdrop())
	for layer: Variant in layers(id):
		if layer != null:
			out.blend_rect(layer, CELL, Vector2i.ZERO)
	return out


func backdrop() -> Color:
	return PokePalette.from_packed(_pictures.palette.faded_color(0))


func door(cell: Vector2i) -> Image: # The door on [param cell] while it moves, null once it is at rest.
	var words: Variant = _live.door_cells.get(cell + Gen3WorldAPI.OFFSET) if _live != null else null
	return _pictures.door_picture(words) if words != null else null


func doors() -> Array: # The cells [method door] answers for.
	return [] if _live == null else _live.door_cells.keys().map(func(at: Vector2i) -> Vector2i: return at - Gen3WorldAPI.OFFSET)


func take_changed() -> PackedInt32Array: # The metatiles whose pictures are others since the last call: the water's, the flowers'.
	var out := PackedInt32Array()
	if _live == null:
		return out
	var recoloured: bool = _live.palette.loaded().slice(0, BG_COLORS * 2) != _pictures.palette.unfaded.slice(0, BG_COLORS * 2)
	if _live.rewritten.is_empty() and not recoloured:
		return out
	_index()
	var found: Dictionary = {}
	for first: int in range(0, Gen3FieldVram.TILE_COUNT) if recoloured else _live.rewritten:
		for tile: int in range(first, first + int(_live.rewritten.get(first, 1))):
			found.merge(_users.get(tile, {}))
	_live.rewritten.clear()
	_take()
	return PackedInt32Array(found.keys())


func _index() -> void:
	if not _users.is_empty():
		return
	for id: int in Gen3MapGrid.NUM_METATILES_TOTAL:
		for tile: Dictionary in grid.metatile(id).get("tiles", []):
			var number: int = int(tile["tile"])
			if not _users.has(number):
				_users[number] = {}
			_users[number][id] = true


static func tone(palette: Gen3Palette) -> Array[Vector3]: # What a fade and the weather do to the map's colours now, as nearly as one gain and one lift a channel tell it: `shown = colour * gain + lift`.
	var loaded: PackedByteArray = palette.loaded()
	if loaded.slice(0, BG_COLORS * 2) == palette.faded.slice(0, BG_COLORS * 2):
		return PLAIN
	var sums: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for at: int in range(2, BG_COLORS * 2, 2):
		var from: Vector3 = _channels(loaded.decode_u16(at))
		var to: Vector3 = _channels(palette.faded.decode_u16(at))
		sums[0] += from
		sums[1] += to
		sums[2] += from * from
		sums[3] += from * to
	var count: float = float(BG_COLORS - 1)
	var spread: Vector3 = sums[2] * count - sums[0] * sums[0]
	var gain: Vector3 = (sums[3] * count - sums[0] * sums[1]) / spread.max(Vector3.ONE * 0.001)
	return [gain, (sums[1] - gain * sums[0]) / count]


static func _channels(color: int) -> Vector3:
	return Vector3(color & 31, color >> 5 & 31, color >> 10 & 31) / 31.0
