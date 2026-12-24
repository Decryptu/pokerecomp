class_name Gen3ContestLayer
extends Gen3BattleLayer # A contest's background, drawn a palette bank at a time: the judge's eye can flash in one contestant's box without the others being drawn again.

const KEPT: int = 160

var _cells: Dictionary = {} # `[key, cells]` by bank, a cell being its place over its halfword.
var _pieces: Dictionary = {}


func fill(tile_bytes: PackedByteArray, map_bytes: PackedByteArray, tile_size: Vector2i = Vector2i(32, 32), first_tile: int = 0) -> void:
	super(tile_bytes, map_bytes, tile_size, first_tile)
	windows = []


func changed() -> void:
	version += 1
	var blank: bool = tiles.slice(0, GbaTiles.TILE_BYTES).count(0) == GbaTiles.TILE_BYTES
	var found: Dictionary = {}
	for at: int in mini(map.size() >> 1, size.x * size.y):
		var word: int = map.decode_u16(at * 2)
		if (word & 0x3FF) != base or not blank:
			if not found.has(word >> 12):
				found[word >> 12] = []
			(found[word >> 12] as Array).append(at << 16 | word)
	_cells.clear()
	var drawn: int = hash(tiles)
	for bank: int in found:
		_cells[bank] = [hash([drawn, found[bank], size]), found[bank]]
	banks.assign(found.keys())


func put(tile: int, area: Rect2i, step: int = 0) -> void: # `WriteSequenceToBgTilemapBuffer`, whose owner calls [method changed] once a frame.
	for cell: int in area.get_area():
		var at := area.position + Vector2i(cell % area.size.x, cell / area.size.x)
		map.encode_u16((at.y * size.x + at.x) * 2, tile + cell * step)


func draw(colors: Array) -> Image:
	var out := Image.create_empty(size.x * 8, size.y * 8, false, Image.FORMAT_RGBA8)
	for bank: int in _cells:
		var piece: Array = _piece(bank, colors[bank])
		out.blend_rect(piece[0], Rect2i(Vector2i.ZERO, (piece[0] as Image).get_size()), piece[1])
	return out


func _piece(bank: int, colors: PackedInt32Array) -> Array: # The picture of a bank's cells and where it goes.
	var key: Array = [_cells[bank][0], hash(colors)]
	if not _pieces.has(key):
		if _pieces.size() >= KEPT:
			_pieces.clear()
		_pieces[key] = _render(_cells[bank][1], colors)
	return _pieces[key]


func _render(cells: Array, colors: PackedInt32Array) -> Array:
	var bounds := Rect2i(_place(cells[0]), Vector2i.ONE)
	for cell: int in cells:
		bounds = bounds.merge(Rect2i(_place(cell), Vector2i.ONE))
	var width: int = bounds.size.x * 8
	var pixels := PackedInt32Array()
	pixels.resize(width * bounds.size.y * 8)
	for cell: int in cells:
		Gen3Canvas._tile(pixels, width, (_place(cell) - bounds.position) * 8, tiles, (cell & 0x3FF) - base, colors, 0, cell & 0xFFFF)
	return [Image.create_from_data(width, bounds.size.y * 8, false, Image.FORMAT_RGBA8, pixels.to_byte_array()), bounds.position * 8]


func _place(cell: int) -> Vector2i:
	var at: int = cell >> 16
	if size.x <= 32:
		return Vector2i(at & 31, at >> 5)
	return Vector2i(at & 31 | at >> 5 & 32, at >> 5 & 31) # Two screens side by side.
