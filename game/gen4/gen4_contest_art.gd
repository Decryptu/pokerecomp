class_name Gen4ContestArt
extends RefCounted
## The contest hall's pictures by the numbers Platinum has them under (`contest_bg.narc`, `contest_obj.narc`).

const GROUNDS: StringName = &"contest_bg"
const SPRITES: StringName = &"contest_obj"
const ADDED: int = 16 ## The first background file that Diamond and Pearl have one place earlier.

var data: GameData
var files: Gen4Files
var _later: int = 0
var _cells: Dictionary[Vector3i, Gen4Cells] = {}


func _init(game_data: GameData) -> void:
	data = game_data
	files = data.gen4_files()
	_later = int(Gen4Layout.family(data.id) == &"diamond")


func member(number: int) -> int: ## Where this game has a background's file.
	return number - _later if number >= ADDED else number


func tiles(layer: Gen4Layer, number: int, first: int = 0) -> void:
	layer.load_tiles(files, GROUNDS, member(number), first)


func map(layer: Gen4Layer, number: int) -> void:
	layer.load_map(files, GROUNDS, member(number))


func map_entries(number: int) -> PackedInt32Array: ## Of a screen's 32 by 32 tiles, row by row.
	var layer := Gen4Layer.new()
	map(layer, number)
	var out: PackedInt32Array = layer.entries
	layer.free()
	return out


func colours(palette: Gen4Palette, number: int, row: int = 0, rows: int = -1, from_row: int = 0) -> void:
	palette.load(files, GROUNDS, member(number), row, rows, from_row)


func sprite_colours(palette: Gen4Palette, number: int, row: int, rows: int) -> void:
	palette.load(files, SPRITES, number, row, rows)


func cells(members: Vector3i) -> Gen4Cells: ## The tiles, the cells and the animation.
	if not _cells.has(members):
		_cells[members] = Gen4Cells.open(files, SPRITES, members.x, members.y, members.z).one_row()
	return _cells[members]


## Stands still; [param rank] is its priority and its order.
func sprite(surface: Gen4Surface, members: Vector3i, at: Vector2i, row: int, rank: Vector2i, sequence: int = 0) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells(members), sequence, at, rank.x, rank.y)
	out.row = row
	return out
