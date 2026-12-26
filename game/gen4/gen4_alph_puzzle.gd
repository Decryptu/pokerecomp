class_name Gen4AlphPuzzle
extends RefCounted

## The sixteen stones of a picture in the Ruins of Alph (`alph_puzzle.c`), on a board of 6 by 6 squares whose
## corners are shut and whose middle is where the picture belongs.

const TABLE: StringName = &"table/alph_puzzles" ## A byte a square, board after board: the stone from 1 on, its turns and whether it stays.
const SIDE: int = 6
const STONES: int = 16
const ACROSS: int = 4 ## Stones to a row of the picture.
const NOWHERE := Vector2i.ZERO ## A corner, for a square no stone can go to.
const NONE: int = -1

var squares: Array[Vector2i] = []
var turns: Array[int] = [] ## In quarters.
var fixed: Array[bool] = []


static func read(table: PackedByteArray, picture: int) -> Gen4AlphPuzzle:
	var out := Gen4AlphPuzzle.new()
	out.squares.resize(STONES)
	out.turns.resize(STONES)
	out.fixed.resize(STONES)
	for place: int in SIDE * SIDE:
		var value: int = table[picture * SIDE * SIDE + place]
		var stone: int = (value & 0x1F) - 1
		if stone >= 0 and stone < STONES:
			out.squares[stone] = Vector2i(place % SIDE, place / SIDE)
			out.turns[stone] = value >> 5 & 3
			out.fixed[stone] = value & 0x80 != 0
	return out


func loose_at(square: Vector2i) -> int: ## The stone there, or [constant NONE] when there is none or it does not move.
	var stone: int = squares.find(square)
	return stone if stone != NONE and not fixed[stone] else NONE


func landing(stone: int, square: Vector2i) -> Vector2i: ## [param square] if [param stone] may be let go there, its own included, or [constant NOWHERE].
	if square.x < 0 or square.x >= SIDE or square.x % (SIDE - 1) == 0 and square.y % (SIDE - 1) == 0:
		return NOWHERE
	var there: int = squares.find(square)
	return square if there == NONE or there == stone else NOWHERE


func turn(stone: int) -> void:
	turns[stone] = (turns[stone] + 1) % 4


func solved() -> bool:
	for stone: int in STONES:
		if turns[stone] != 0 or squares[stone] != Vector2i(stone % ACROSS + 1, stone / ACROSS + 1):
			return false
	return true
