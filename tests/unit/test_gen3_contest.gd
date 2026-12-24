extends GutTest

const Says = Gen3ContestEffects.Says
const PLAYER: int = Gen3Contest.PLAYER
const PLAIN: int = 1 # Move n has effect n - 1.
const FRONT: int = 9
const ALL: int = 10

var random: Gen3Random


func before_each() -> void:
	random = Gen3Random.new()


func _contest(category: int = 0) -> Gen3Contest: # The seats appeal in their own order.
	var data: Gen3ContestFixture = Gen3ContestFixture.hall()
	var out := Gen3Contest.new(data, random, category, 0)
	out.invite(data, false)
	out.enter(Gen3MenuFixture.mon("A", {"moves": [PLAIN, 2, 3, 4], "contest": [200, 0, 0, 0, 0, 0]}), "ASH", 0)
	out.begin()
	for index: int in Gen3Contest.SEATS:
		out.seats[index].turn = index
	return out


func _appeals(contest: Gen3Contest, moves: Array) -> void:
	for index: int in moves.size():
		contest.seats[index].move = moves[index]
		contest.appeal(contest.seats[index])


func _worth(move: int, before: Array) -> Gen3Contestant: # What a move does after those before it.
	var contest: Gen3Contest = _contest()
	_appeals(contest, before + [move])
	return contest.seats[before.size()]


func test_three_different_foes_of_the_rank_enter_and_the_filter_holds() -> void:
	var data: Gen3ContestFixture = Gen3ContestFixture.hall()
	for cleared: bool in [false, true]:
		for rank: int in 3:
			var contest := Gen3Contest.new(data, random, 2, rank)
			contest.invite(data, cleared)
			var species: Array = contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.species)
			species.sort()
			assert_eq(species, [rank * 4 + 1, rank * 4 + 2, rank * 4 + (4 if cleared else 3)])
	assert_eq(_contest().seats[0].moves, [5, 6, 7, 8] as Array[int])


func test_who_may_enter() -> void:
	var fits: Dictionary = Gen3MenuFixture.mon("A", {"ribbons": {"cute": 1}})
	assert_eq(Gen3Contest.entry(fits, 2, 1), Gen3Contest.Entry.FITS)
	assert_eq(Gen3Contest.entry(fits, 2, 0), Gen3Contest.Entry.OVER)
	assert_eq(Gen3Contest.entry(fits, 2, 2), Gen3Contest.Entry.BARRED)
	assert_eq(Gen3Contest.entry(Gen3MenuFixture.mon("A", {"egg": true}), 2, 0), Gen3Contest.Entry.EGG)
	assert_eq(Gen3Contest.entry(Gen3MenuFixture.mon("A", {"hp": 0}), 2, 0), Gen3Contest.Entry.FAINTED)


func test_the_first_round_counts_the_neighbors_half_and_a_scarf() -> void:
	var data: Gen3ContestFixture = Gen3ContestFixture.hall()
	for row: Array in [[0, 0, 100 + (20 + 50 + 61) / 2], [2, Gen3Contest.SCARVES + 2, 30 + 20 + (20 + 40 + 61) / 2], [0, Gen3Contest.SCARVES + 2, 100 + (20 + 50 + 61) / 2]]:
		var contest := Gen3Contest.new(data, random, row[0], 0)
		contest.enter(Gen3MenuFixture.mon("A", {"contest": [100, 20, 30, 40, 50, 61], "item": row[1]}), "ASH", 0)
		assert_eq(contest.seats[0].first_points, row[2])


func test_the_best_first_round_goes_first() -> void:
	var contest: Gen3Contest = _contest()
	contest.begin()
	assert_eq(contest.seats[PLAYER].turn, 0)
	var turns: Array = contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.turn)
	turns.sort()
	assert_eq(turns, [0, 1, 2, 3])


func test_startling_costs_whoever_went_before() -> void:
	var contest: Gen3Contest = _contest()
	_appeals(contest, [PLAIN, PLAIN, FRONT])
	assert_eq([contest.seats[0].appeal, contest.seats[1].appeal], [20, -10])
	assert_eq(contest.seats[1].says, Says.CRIED)
	contest = _contest()
	_appeals(contest, [PLAIN, PLAIN, ALL])
	assert_eq([contest.seats[0].appeal, contest.seats[1].appeal], [-10, -10])
	contest = _contest()
	_appeals(contest, [ALL])
	assert_eq([contest.seats[0].says, contest.seats[0].adds], [Says.TRIES_STARTLING, Says.MESSED_UP])


func test_guards_against_startling() -> void:
	for row: Array in [[5, 20, Says.AVERTED], [6, 20, Says.AVOIDED], [7, 10, Says.LOOKED_DOWN], [8, 20, Says.DISTRACTED], [2, -40, Says.TRIPPED]]:
		var contest: Gen3Contest = _contest()
		_appeals(contest, [row[0], FRONT])
		assert_eq([contest.seats[0].appeal, contest.seats[0].says], [row[1], row[2]], "move %d" % row[0])


func test_a_combo_is_worth_its_appeal_again() -> void:
	var contest: Gen3Contest = _contest()
	var seat: Gen3Contestant = contest.seats[0]
	seat.move = 1
	contest.appeal(seat)
	assert_true(seat.watched and seat.combo_move)
	seat.rest()
	seat.move = 2
	contest.appeal(seat)
	assert_true(seat.combo_done)
	assert_false(seat.watched)
	assert_eq(seat.combo_bonus, 20)


func test_a_repeated_move_costs_more_each_time_unless_it_never_bores() -> void:
	var contest: Gen3Contest = _contest()
	var seat: Gen3Contestant = contest.seats[0]
	for cost: int in [0, 20, 30, 40]:
		seat.repeat_jam = 0
		seat.move = 12
		contest.appeal(seat)
		assert_eq(seat.repeat_jam, cost)
		seat.rest()
	for _round: int in 2:
		seat.move = 4
		contest.appeal(seat)
		assert_false(seat.repeated)
		seat.rest()


func test_appeals_that_depend_on_the_others() -> void:
	assert_eq(_worth(30, []).appeal, 60, "first")
	assert_eq(_worth(30, [1]).appeal, 20)
	assert_eq(_worth(31, [1, 1, 1]).appeal, 60, "last")
	assert_eq(_worth(32, [1, 1, 1]).appeal, 50, "half of all")
	assert_eq(_worth(33, [1, 1]).appeal, 40, "as the last")
	for turn: int in 4:
		assert_eq(_worth(34, [1, 1, 1].slice(0, turn)).appeal, [10, 20, 40, 60][turn], "later")
	assert_eq(_worth(36, [6]).appeal, 60, "same type")
	assert_eq(_worth(36, [2]).appeal, 20)
	assert_eq(_worth(37, [1]).appeal, 60, "other type")
	assert_eq(_worth(38, [ALL, 2, ALL]).appeal, 20, "beside an equal")
	assert_eq(_worth(38, [30]).appeal, 0, "beside a better")


func test_condition_rises_and_pays() -> void:
	var contest: Gen3Contest = _contest()
	var seat: Gen3Contestant = contest.seats[0]
	for round: int in 4:
		seat.move = 39
		contest.appeal(seat)
		assert_eq([seat.condition, seat.appeal], [[10, 20], [20, 30], [30, 40], [30, 50]][round])
		seat.rest()
	seat.move = 40
	contest.appeal(seat)
	assert_eq(seat.appeal, 20 + 30 * 3)
	contest.seats[1].move = 28
	contest.appeal(contest.seats[1])
	assert_eq([seat.condition, seat.says], [0, Says.REGAINED])


func test_nerves_take_a_turn_away() -> void:
	var contest: Gen3Contest = _contest()
	for seat: Gen3Contestant in contest.seats:
		seat.move = PLAIN
	_appeals(contest, [26])
	assert_true(contest.seats[1].nervous)
	contest.appeal(contest.seats[1])
	assert_eq(contest.seats[1].appeal, 0)
	contest.end_round()
	assert_eq(contest.seats[1].attention, Gen3Contest.NO_MOVE)


func test_sitting_out() -> void:
	var contest: Gen3Contest = _contest()
	_appeals(contest, [19, 3])
	contest.next_round()
	assert_true(contest.seats[0].out() and contest.seats[1].out())
	contest.choose(0)
	assert_eq(contest.seats[0].move, 0)
	contest.next_round()
	assert_false(contest.seats[0].out(), "one round")
	assert_true(contest.seats[1].out(), "for good")


func test_the_next_order_goes_by_points_but_for_promises() -> void:
	var contest: Gen3Contest = _contest()
	for index: int in 4:
		contest.seats[index].appeal = [10, 40, 20, 30][index]
	contest.end_round()
	assert_eq(contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.turn), [3, 0, 2, 1])
	contest = _contest()
	_appeals(contest, [41, 41, 42])
	for index: int in 4:
		contest.seats[index].appeal = [40, 30, 20, 10][index]
	contest.end_round()
	assert_eq(contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.turn), [1, 0, 3, 2])
	contest = _contest()
	contest.appeal_number = Gen3Contest.APPEALS - 1
	_appeals(contest, [41])
	assert_eq(contest.seats[0].next_turn, Gen3Contestant.NOBODY, "not in the last round")


func test_the_crowd_fills_and_can_be_held() -> void:
	var contest: Gen3Contest = _contest()
	var seat: Gen3Contestant = contest.seats[0]
	for level: int in 5:
		seat.move = 11 if level % 2 == 0 else 1
		contest.appeal(seat)
		assert_eq(contest.crowd_bonus, 60 if level == 4 else 10)
		contest.applaud(seat)
		assert_eq(contest.applause, level + 1)
		seat.rest()
	assert_true(contest.settle_crowd())
	seat.move = 2
	contest.appeal(seat)
	assert_eq([contest.applaud(seat), contest.applause], [-1, 0])
	seat.rest()
	seat.move = 48
	contest.appeal(seat)
	assert_true(contest.ignored(contest.seats[1]))
	assert_false(contest.ignored(seat))


func test_the_others_pick_what_their_scripts_score() -> void:
	var contest: Gen3Contest = _contest()
	for _time: int in 20:
		assert_eq(contest.seats[0].moves[contest.pick(contest.seats[0])], Gen3ContestFixture.FAVORITE)
	contest.seats[0].moves = [0, 1, 0, 0]
	assert_eq(contest.pick(contest.seats[0]), 1)


func test_the_final_places() -> void:
	var contest: Gen3Contest = _contest()
	for index: int in 4:
		contest.seats[index].total = [50, 60, 60, 0][index]
		contest.seats[index].first_points = [0, 20, 30, 140][index]
	contest.finish()
	assert_eq(contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.points), [100, 140, 150, 140])
	assert_eq(contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.place), [3, 2, 0, 1], "a tie goes to the first round")
	assert_eq(contest.winner(), 2)
