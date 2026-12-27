class_name Gen5SaveBook
extends RefCounted

## The balloon with a book over the player while the game is saved (`field_saveanime.c`).

const ARCHIVE: StringName = &"field_saveanime"
const SIZE := Vector2i(4, 4) ## In tiles; three pictures, one under the other.
const LAYER: int = 3
const CORNER := Vector2i(-16, -24)
const TURNS: Array[Vector2i] = [Vector2i(0, 20), Vector2i(1, 40), Vector2i(0, 60), Vector2i(2, 80)] ## Each picture, until so many vertical blanks.

var _window: Gen4Window
var _sheet: Image
var _blanks: int = 0
var _turn: int = 0


func _init(page: Gen4Page, gender: int, head: Vector2) -> void: ## [param head]: of the player, on the upper screen.
	_window = page.top.window(LAYER, Rect2i(Vector2i.ZERO, SIZE))
	_window.palette = Gen4Palette.new(Gen4Palette.ROW)
	_window.palette.load(page.files, ARCHIVE, 1, 0, 1, gender)
	_window.position = Vector2(Vector2i(head) + CORNER)
	_sheet = Nds2d.tiles_to_image(Nds2d.characters(page.files.unpacked(ARCHIVE, 0))["pixels"], SIZE.x)
	_show()


func _show() -> void:
	_window.fill(0)
	_window.put_image(_sheet.get_region(Rect2i(Vector2i(0, TURNS[_turn].x * SIZE.y * Nds2d.TILE), SIZE * Nds2d.TILE)), Vector2i.ZERO)


func step() -> void:
	_blanks += 2
	if _blanks >= TURNS[_turn].y:
		_turn = (_turn + 1) % TURNS.size()
		_blanks = 0 if _turn == 0 else _blanks
		_show()


func close() -> void:
	if _window != null:
		Gen4Talk.drop(_window)
		_window = null
