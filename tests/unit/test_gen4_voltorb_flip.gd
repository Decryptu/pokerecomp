extends GutTest
## Voltorb Flip's rules, with made up boards: what a card is worth, when a round is over and which level comes next.

const BOARDS: int = 80
const EVERY: int = 0xFF ## No limit to what may be found without a risk.


func _table(kinds: Dictionary = {}) -> PackedByteArray: ## Two Voltorb, three twos and a three on every board; [param kinds] is a board's own four bytes. Each level draws from its own ten.
	var out := PackedByteArray()
	out.resize(BOARDS * 4 + 8 * BOARDS)
	for board: int in BOARDS:
		var row: Array = kinds.get(board, [2, 3, 1, EVERY])
		for index: int in 4:
			out[board * 4 + index] = row[index]
		out[BOARDS * 4 + (7 - board / 10) * BOARDS + board] = (board % 10 + 1) * 10
	return out


func _game(cards: String = "", kinds: Dictionary = {}) -> Gen4VoltorbFlip:
	var out := Gen4VoltorbFlip.new(_table(kinds))
	out.deal(_random(5))
	if cards != "":
		for index: int in cards.length():
			out.cards[index] = cards[index].to_int()
		out.sums = out._tally(out.worth)
		out.voltorbs = out._tally(func(card: int) -> int: return int(card == Gen4VoltorbFlip.Card.VOLTORB))
		out.most = 1
		for card: int in out.cards:
			out.most *= maxi(out.worth(card), 1)
	return out


func _random(seed_value: int) -> Gen3Random:
	var out := Gen3Random.new()
	out.value = seed_value
	return out


func _play(game: Gen4VoltorbFlip, flips: int, outcome: Gen4VoltorbFlip.Outcome) -> int: ## The level after such a round.
	game._flips = flips
	game.outcome = outcome
	game.finish()
	game.deal(_random(9))
	return game.level


func test_a_board_has_what_its_kind_says() -> void:
	for seed_value: int in 20:
		var game := Gen4VoltorbFlip.new(_table())
		game.deal(_random(seed_value * 7919))
		var cards: Array = Array(game.cards)
		assert_eq([cards.count(1), cards.count(2), cards.count(3), cards.count(4)], [19, 3, 1, 2])
		assert_eq(game.most, 24)
		assert_eq(game.level, 1)
		for line: int in 2:
			assert_eq(Array(game.sums[line]).reduce(func(a: int, b: int) -> int: return a + b), 19 + 6 + 3)
			assert_eq(Array(game.voltorbs[line]).reduce(func(a: int, b: int) -> int: return a + b), 2)


func test_a_board_that_gives_too_much_away_is_dealt_again() -> void:
	var kinds: Dictionary = {}
	for board: int in 10:
		kinds[board] = [6, 3, 1, 0x33]
	for seed_value: int in 20:
		var game := Gen4VoltorbFlip.new(_table(kinds))
		game.deal(_random(seed_value * 104729))
		var free: int = 0
		for card: int in 25:
			if game.cards[card] in [2, 3] and (game.voltorbs[0][card / 5] == 0 or game.voltorbs[1][card % 5] == 0):
				free += 1
		assert_lt(free, 3)


func test_numbers_multiply_and_a_voltorb_is_worth_nothing() -> void:
	var game: Gen4VoltorbFlip = _game("1231111111111111111111114")
	assert_eq(game.sums[0], PackedInt32Array([8, 5, 5, 5, 4]))
	assert_eq(game.voltorbs[1], PackedInt32Array([0, 0, 0, 0, 1]))
	for row: Array in [[0, 1], [1, 2], [2, 6]]:
		game.flip(row[0])
		assert_eq(game.payout, row[1])
	assert_true(game.cleared())
	game.flip(24)
	assert_eq(game.payout, 6)


func test_marks_go_on_and_off_and_leave_with_the_card() -> void:
	var game: Gen4VoltorbFlip = _game()
	assert_true(game.toggle(3, 0))
	assert_true(game.toggle(3, 2))
	assert_false(game.toggle(3, 0))
	assert_true(game.marked(3, 2))
	assert_false(game.marked(3, 0))
	game.flip(3)
	assert_false(game.marked(3, 2))


func test_a_card_among_voltorb_is_tense() -> void:
	var game: Gen4VoltorbFlip = _game("1444111111111111111111111")
	assert_false(game.tense(0), "no Voltorb in its column")
	assert_false(game.tense(1), "three of five")
	game.flip(0)
	assert_true(game.tense(1), "three of four")


func test_levels_follow_the_rounds() -> void:
	var won: Gen4VoltorbFlip.Outcome = Gen4VoltorbFlip.Outcome.WON
	var lost: Gen4VoltorbFlip.Outcome = Gen4VoltorbFlip.Outcome.LOST
	var game: Gen4VoltorbFlip = _game()
	assert_eq(_play(game, 3, won), 2)
	assert_eq(game.gained(), 1)
	assert_eq(_play(game, 9, won), 3)
	assert_eq(_play(game, 3, lost), 3, "as many cards as its level keep it")
	assert_eq(_play(game, 2, lost), 2)
	assert_eq(_play(game, 1, Gen4VoltorbFlip.Outcome.QUIT), 1)
	assert_eq(game.gained(), -1)


func test_five_long_rounds_from_the_fifth_level_on_lead_to_the_last() -> void:
	var game: Gen4VoltorbFlip = _game()
	for level: int in [2, 3, 4, 5]:
		assert_eq(_play(game, 8, Gen4VoltorbFlip.Outcome.WON), level)
	assert_eq(_play(game, 8, Gen4VoltorbFlip.Outcome.QUIT), 8)
