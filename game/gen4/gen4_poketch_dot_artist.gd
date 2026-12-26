class_name Gen4PoketchDotArtist
extends Gen4PoketchApp
## `dot_artist`: a sheet of 24 by 20 dots, each of which goes on to its next colour when the pen reaches it.

const SIZE := Vector2i(24, 20)
const CORNER := Vector2i(16, 16)
const SHADES: Array[int] = [4, 15, 8, 1] ## The colours of a dot's values.

var _dots := PackedByteArray() ## A value each, from 0.
var _sheet: Gen4Layer
var _at := Vector2i(-1, -1)


func open() -> void:
	_sheet = surface.layer(FRONT)
	for shade: int in SHADES.size():
		_sheet.put_tiles(solid(SHADES[shade]), shade)
	var kept: PackedByteArray = record.dots()
	if kept.is_empty():
		for value: int in Gen4Tables.of(files, &"poketch_dot_art"):
			_dots.append(value - 1)
	else:
		for index: int in SIZE.x * SIZE.y:
			_dots.append(kept[index / 4] >> index % 4 * 2 & 3)
	for index: int in _dots.size():
		_draw(index)


func _draw(index: int) -> void:
	_sheet.put_entry(TILES.position.x + index % SIZE.x, TILES.position.y + index / SIZE.x, _dots[index])


func step() -> void:
	var pen: Vector2i = held()
	if pen == Gen4Pad.NO_TOUCH:
		return
	var dot: Vector2i = (pen - CORNER) / Nds2d.TILE
	if dot == _at and not watch.pad.touched or not Rect2i(Vector2i.ZERO, SIZE).has_point(dot):
		return
	_at = dot
	var index: int = dot.y * SIZE.x + dot.x
	_dots[index] = (_dots[index] + 1) % SHADES.size()
	_draw(index)
	_keep()


func _keep() -> void: ## Two bits for each dot; the cartridge packs them when it saves or leaves the application.
	var packed := PackedByteArray()
	packed.resize(Gen4PoketchRecord.DOTS)
	for index: int in _dots.size():
		packed[index / 4] |= _dots[index] << index % 4 * 2
	record.set_dots(packed)
