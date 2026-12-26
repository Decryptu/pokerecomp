extends GutTest
## The pictures of the Ruins of Alph: how a board is read, where a stone may go and when the picture is whole.

const FIXED: int = 0x80
const QUARTER: int = 0x20


func _board(moved: Dictionary = {}) -> PackedByteArray: ## Two boards, the second whole but for [param moved]: square to value.
	var out := PackedByteArray()
	out.resize(72)
	for stone: int in 16:
		out[36 + 6 * (stone / 4 + 1) + stone % 4 + 1] = stone + 1 | FIXED
	for square: Vector2i in moved:
		out[36 + 6 * square.y + square.x] = moved[square]
	return out


func test_a_whole_board_is_solved() -> void:
	assert_true(Gen4AlphPuzzle.read(_board(), 1).solved())


func test_stones_are_read_with_their_place_turn_and_whether_they_stay() -> void:
	var puzzle: Gen4AlphPuzzle = Gen4AlphPuzzle.read(_board({Vector2i(1, 1): 0, Vector2i(0, 3): 1 | QUARTER * 3}), 1)
	assert_eq(puzzle.squares[0], Vector2i(0, 3))
	assert_eq(puzzle.turns[0], 3)
	assert_false(puzzle.fixed[0])
	assert_true(puzzle.fixed[1])
	assert_false(puzzle.solved())


func test_only_a_loose_stone_can_be_taken() -> void:
	var puzzle: Gen4AlphPuzzle = Gen4AlphPuzzle.read(_board({Vector2i(1, 1): 0, Vector2i(0, 3): 1}), 1)
	assert_eq(puzzle.loose_at(Vector2i(0, 3)), 0)
	assert_eq(puzzle.loose_at(Vector2i(2, 1)), Gen4AlphPuzzle.NONE, "a stone that stays")
	assert_eq(puzzle.loose_at(Vector2i(1, 1)), Gen4AlphPuzzle.NONE, "an empty square")


func test_a_stone_lands_on_free_squares_but_not_in_corners() -> void:
	var puzzle: Gen4AlphPuzzle = Gen4AlphPuzzle.read(_board({Vector2i(1, 1): 0, Vector2i(0, 3): 1}), 1)
	assert_eq(puzzle.landing(0, Vector2i(1, 1)), Vector2i(1, 1))
	assert_eq(puzzle.landing(0, Vector2i(0, 3)), Vector2i(0, 3), "back where it was")
	assert_eq(puzzle.landing(0, Vector2i(2, 1)), Gen4AlphPuzzle.NOWHERE, "taken")
	for corner: Vector2i in [Vector2i(5, 0), Vector2i(0, 5), Vector2i(5, 5), Vector2i(6, 2)]:
		assert_eq(puzzle.landing(0, corner), Gen4AlphPuzzle.NOWHERE)


func test_turning_and_moving_the_last_stone_solves_it() -> void:
	var puzzle: Gen4AlphPuzzle = Gen4AlphPuzzle.read(_board({Vector2i(1, 1): 0, Vector2i(0, 3): 1 | QUARTER * 3}), 1)
	puzzle.squares[0] = puzzle.landing(0, Vector2i(1, 1))
	assert_false(puzzle.solved(), "in place, but turned")
	puzzle.turn(0)
	assert_true(puzzle.solved())
