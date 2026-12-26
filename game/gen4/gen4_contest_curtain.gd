class_name Gen4ContestCurtain
extends RefCounted
## The curtain of the visual round's stage, which rolls up four rows of tiles at a time (`ov17_02248FD0`).

const CLOSED: int = 21 ## Files: the map and the tiles.
const TILES: int = 24
const HEMS: Array[int] = [13, 9, 5, 1, -3] ## The row where the hem is as it goes up.
const ROLLS: Array[int] = [0x20, 0x28, 0x30, 0x38, 0xA0, 0xA8, 0xB0, 0xB8, 0x120, 0x128, 0x130, 0x138] ## The first tile of the hem at each stage of a row.
const TALL: int = 4
const PIECE: int = 8 ## Tiles across, over and over.
const TILES_ACROSS: int = 32
const NUMBER: int = 0x3FF

var up: bool = false
var _art: Gen4ContestArt
var _layer: Gen4Layer
var _hem: int = 0
var _roll: int = 0


func _init(art: Gen4ContestArt, layer: Gen4Layer) -> void:
	_art = art
	_layer = layer
	art.tiles(layer, TILES)
	close()


func close() -> void:
	_art.map(_layer, CLOSED)
	_hem = 0
	_roll = 0
	up = false


func covers() -> int: ## How many lines of the stage are still in its shadow.
	return 0 if up else maxi((HEMS[_hem] + TALL) * Nds2d.TILE - _roll * TALL * Nds2d.TILE / ROLLS.size(), 0)


func roll() -> void:
	for y: int in TALL:
		for x: int in TILES_ACROSS:
			_put(x, HEMS[_hem] + y, ROLLS[_roll] + y * TILES_ACROSS + x % PIECE)
	if _hem > 0 and _roll == 0:
		for x: int in TILES_ACROSS:
			_put(x, HEMS[_hem - 1], 0)
	_roll += 1
	if _roll == ROLLS.size():
		_roll = 0
		_hem += 1
		up = _hem == HEMS.size()


func _put(x: int, y: int, tile: int) -> void:
	if y >= 0:
		_layer.put_entry(x, y, _layer.entries[y * _layer.size.x + x] & ~NUMBER | tile)
