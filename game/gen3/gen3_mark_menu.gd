class_name Gen3MarkMenu
extends RefCounted # `mon_markings.c`: a Pokémon's four marks, OK and CANCEL, in the PC and the PokéNav.

const OK: int = 4
const ROWS: int = 6
const WORDS: Dictionary = {&"ruby": Vector2i(64, 32), &"firered": Vector2i(32, 32), &"emerald": Vector2i(32, 32)}

var marks: int = 0 # A bit for each mark.
var cursor: int = 0
var _box: Gen3MenuBox
var _assets: Gen3Assets
var _tiles: Dictionary = {}


func _init(data: GameData, box: Gen3MenuBox, markings: int) -> void:
	_box = box
	_assets = data.gen3_assets(&"storage")
	marks = markings


func step(pressed: Array[int]) -> StringName: # `HandleMonMarkingsMenuInput`: `moved`, `taken` or `left` once a button did something.
	var way: int = int(PokeButton.DOWN in pressed) - int(PokeButton.UP in pressed)
	if way != 0:
		cursor = posmod(cursor + way, ROWS)
		return &"moved"
	if PokeButton.A in pressed and cursor < OK:
		marks ^= 1 << cursor
		return &"moved"
	if PokeButton.A in pressed and cursor == OK:
		return &"taken"
	return &"left" if PokeButton.A in pressed or PokeButton.B in pressed else &""


func draw(canvas: Gen3Canvas, at: Vector2i) -> void: # `CreateMonMarkingsMenuSprites`.
	_box.window(canvas, Rect2i(at / 8 + Vector2i.ONE, Vector2i(6, 12)))
	for mark: int in OK:
		canvas.draw(_tile(mark * 2 + (marks >> mark & 1)), at + Vector2i(28, 12 + mark * 16))
	canvas.draw(_tile(9, WORDS[_box.engine]), at + Vector2i(16, 72))
	if _box.engine == &"ruby":
		_box.cursor(canvas, at + Vector2i(8, 8 + cursor * 16), 48)
	else:
		canvas.draw(_tile(8), at + Vector2i(8, 12 + cursor * 16))


func _tile(tile: int, size: Vector2i = Vector2i(8, 8)) -> Image:
	if not _tiles.has(tile):
		_tiles[tile] = Gen3Canvas.tiles(_assets.bytes("marks_menu_tiles"), Gen3Canvas.colors(_assets.bytes("marks_menu_palette")), size.x / 8, tile, size.x * size.y / 64)
	return _tiles[tile]
