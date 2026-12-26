extends GutTest
## The rules of Sinnoh's Super Contests, with made-up moves: a move's number is its effect times ten and its type.

const Effect := Gen4ContestActing.Effect
const Cue := Gen4ContestActing.Cue
const Turn := Gen4ContestActing.Turn
const COOL: int = 0
const TOUGH: int = 4 ## Neither suits nor jars in a cool contest here.
const JARRING: int = 2
const APPEAL: int = 20


func _random(value: int = 1) -> Gen3Random:
	var out := Gen3Random.new()
	out.value = value
	return out


func _move(number: int) -> Dictionary:
	return {"contest_effect": number / 10, "contest_type": number % 10}


func _acting() -> Gen4ContestActing:
	var effects := PackedByteArray()
	effects.resize(Gen4ContestActing.EFFECT_ROW * (Effect.size() + 1))
	for effect: int in range(1, Effect.size() + 1):
		effects.encode_s8(effect * Gen4ContestActing.EFFECT_ROW + Gen4ContestActing.APPEAL_AT, APPEAL)
	var swing := PackedByteArray()
	swing.resize(Gen4ContestActing.KINDS * Gen4ContestActing.KINDS)
	for kind: int in Gen4ContestActing.KINDS:
		swing.encode_s8(kind * Gen4ContestActing.KINDS + kind, Gen4ContestActing.HEART)
	swing.encode_s8(JARRING, -Gen4ContestActing.HEART)
	return Gen4ContestActing.new(COOL, _random(), _move, effects, swing)


func _play(acting: Gen4ContestActing, moves: Array, judges: Array) -> Array:
	acting.moves = PackedInt32Array(moves)
	acting.aims = PackedInt32Array(judges)
	var cues: Array[Dictionary] = acting.play()
	assert_eq(cues.filter(func(cue: Dictionary) -> bool: return cue["cue"] == Cue.MOVE).size(), 4, "everyone performs once")
	return acting.acts.map(func(act: Gen4ContestAct) -> int: return act.score)


func _plain(kind: int = TOUGH) -> int:
	return Effect.BASIC * 10 + kind


# --- Scores ----------------------------------------------------------------------------------------------------

func test_a_judge_gives_more_the_fewer_perform_for_them() -> void:
	assert_eq(_play(_acting(), [_plain(), _plain(), _plain(), _plain()], [0, 1, 1, 2]), [50, 40, 40, 50])
	assert_eq(_play(_acting(), [_plain(), _plain(), _plain(), _plain()], [2, 2, 2, 0]), [30, 30, 30, 50])
	assert_eq(_play(_acting(), [_plain(), _plain(), _plain(), _plain()], [1, 1, 1, 1]), [20, 20, 20, 20])


func test_the_judge_most_looked_at_speaks_first() -> void:
	var acting: Gen4ContestActing = _acting()
	acting.moves = PackedInt32Array([_plain(), _plain(), _plain(), _plain()])
	acting.aims = PackedInt32Array([0, 2, 2, 1])
	var groups: Array = []
	for cue: Dictionary in acting.play():
		if cue["cue"] == Cue.IMPRESSED:
			groups.append([cue["judge"], (cue["group"] as Array).map(func(one: Dictionary) -> int: return one["who"])])
	assert_eq(groups[0], [2, [1, 2]])
	assert_eq(groups.size(), 3)


func test_effects_that_look_at_the_judges() -> void:
	var alone: int = Effect.UNIQUE_JUDGE * 10 + TOUGH
	assert_eq(_play(_acting(), [alone, alone, _plain(), _plain()], [0, 1, 1, 2]), [80, 40, 40, 50])
	var doubled: int = Effect.DOUBLED_JUDGE * 10 + TOUGH
	assert_eq(_play(_acting(), [doubled, _plain(), _plain(), _plain()], [0, 0, 0, 1]), [70, 30, 30, 50])
	var together: int = Effect.ALL_SAME_JUDGE * 10 + TOUGH
	assert_eq(_play(_acting(), [together, _plain(), _plain(), _plain()], [1, 1, 1, 1]), [170, 20, 20, 20])


func test_effects_of_ones_place() -> void:
	var first: int = Effect.FIRST_PERFORMANCE * 10 + TOUGH
	var last: int = Effect.FINAL_PERFORMANCE * 10 + TOUGH
	var later: int = Effect.LATER_TURN * 10 + TOUGH
	assert_eq(_play(_acting(), [first, first, later, last], [0, 1, 1, 2]), [70, 40, 70, 70])
	assert_eq(_play(_acting(), [_plain(), _plain(), _plain(), Effect.DOUBLE_FINAL_ACT * 10 + TOUGH], [1, 1, 1, 0]), [30, 30, 30, 70])


func test_pity_goes_to_the_lowest_score() -> void:
	var pity: int = Effect.PITY_POINTS * 10 + TOUGH
	assert_eq(_play(_acting(), [pity, _plain(), _plain(), _plain()], [0, 0, 0, 1]), [60, 30, 30, 50])
	assert_eq(_play(_acting(), [pity, _plain(), _plain(), _plain()], [0, 1, 1, 1]), [50, 30, 30, 30])


func test_a_turn_can_double_the_next_one() -> void:
	var acting: Gen4ContestActing = _acting()
	_play(acting, [Effect.DOUBLE_NEXT_TURN * 10 + TOUGH, _plain(), _plain(), _plain()], [0, 1, 1, 1])
	acting.close_turn()
	assert_eq(_play(acting, [_plain(), _plain(3), _plain(3), _plain(3)], [0, 1, 1, 1])[0], 70, "the appeal is doubled, not what the judge adds")
	acting.close_turn()
	assert_eq(_play(acting, [_plain(3), _plain(), _plain(), _plain()], [0, 1, 1, 1])[0], 50, "for one turn")


# --- Voltage ---------------------------------------------------------------------------------------------------

func test_the_voltage_follows_the_type_of_the_moves() -> void:
	var acting: Gen4ContestActing = _acting()
	_play(acting, [_plain(COOL), _plain(COOL), _plain(JARRING), _plain(JARRING)], [0, 0, 0, 1])
	assert_eq(Array(acting.voltage), [10, 0, 0], "it never falls below nothing")


func test_a_judge_at_full_voltage_bursts_and_starts_over() -> void:
	for row: Array in [[0, 50], [Gen4SuperContest.HEAD_JUDGE, 80]]:
		var acting: Gen4ContestActing = _acting()
		acting.voltage[row[0]] = 40
		var other: int = 2
		assert_eq(_play(acting, [_plain(COOL), _plain(), _plain(), _plain()], [row[0], other, other, other])[0], 50 + row[1])
		assert_eq(acting.voltage[row[0]], 0)


func test_the_next_one_can_take_a_burst() -> void:
	var acting: Gen4ContestActing = _acting()
	acting.voltage[0] = 40
	assert_eq(_play(acting, [_plain(COOL), Effect.STEAL_VOLTAGE * 10 + TOUGH, _plain(), _plain()], [0, 1, 2, 2]), [100, 100, 40, 40])


func test_effects_on_the_voltage() -> void:
	var acting: Gen4ContestActing = _acting()
	_play(acting, [_plain(COOL), Effect.SUPPRESS_VOLTAGE * 10 + TOUGH, _plain(COOL), _plain()], [0, 1, 2, 2])
	assert_eq(Array(acting.voltage), [10, 0, 0], "it does not rise for those after")
	acting = _acting()
	acting.voltage = PackedInt32Array([20, 20, 0])
	_play(acting, [_plain(JARRING), Effect.NO_VOLTAGE_DOWN * 10 + TOUGH, _plain(JARRING), _plain()], [0, 1, 1, 2])
	assert_eq(Array(acting.voltage), [10, 20, 0], "nor fall")
	acting = _acting()
	acting.voltage = PackedInt32Array([30, 10, 0])
	assert_eq(_play(acting, [Effect.LOWERS_VOLTAGE * 10 + TOUGH, Effect.VOLTAGE * 10 + TOUGH, _plain(), _plain()], [2, 0, 1, 1])[1], 70)
	assert_eq(Array(acting.voltage), [20, 0, 0])


func test_two_suited_moves_in_a_row() -> void:
	assert_eq(_play(_acting(), [_plain(COOL), Effect.TWO_IN_A_ROW * 10 + COOL, _plain(), _plain()], [0, 1, 2, 2]), [50, 80, 40, 40])
	assert_eq(_play(_acting(), [_plain(), Effect.TWO_IN_A_ROW * 10 + COOL, _plain(), _plain()], [0, 1, 2, 2]), [50, 50, 40, 40])


# --- Turns -----------------------------------------------------------------------------------------------------

func test_the_lowest_score_performs_first_next_time() -> void:
	var acting: Gen4ContestActing = _acting()
	_play(acting, [_plain(), _plain(), _plain(), _plain()], [0, 1, 1, 2])
	acting.close_turn()
	assert_eq(acting.order, [2, 1, 3, 0] as Array[int], "of two alike the one who came later")
	assert_eq(Array(acting.totals), [50, 40, 40, 50])
	assert_eq(acting.turn, 1)


func test_places_won_in_advance() -> void:
	var acting: Gen4ContestActing = _acting()
	var first: int = Effect.FIRST_NEXT_TURN * 10 + TOUGH
	var last: int = Effect.LAST_NEXT_TURN * 10 + TOUGH
	_play(acting, [first, last, _plain(), first], [0, 1, 1, 2])
	acting.close_turn()
	assert_eq(acting.order, [3, 0, 2, 1] as Array[int], "the last to ask goes before the other")
	acting = _acting()
	_play(acting, [_plain(), Effect.RANDOM_ORDER * 10 + TOUGH, _plain(), _plain()], [0, 1, 1, 2])
	assert_true(acting.all_drawn())
	acting.close_turn()
	var everyone: Array = acting.order.duplicate()
	everyone.sort()
	assert_eq(everyone, [0, 1, 2, 3])


func test_no_move_twice_in_a_row_but_for_the_one_that_wants_it() -> void:
	var acting: Gen4ContestActing = _acting()
	var again: int = Effect.CONSECUTIVE_USE * 10 + TOUGH
	_play(acting, [_plain(), again, _plain(), _plain()], [0, 1, 1, 2])
	acting.close_turn()
	assert_eq([acting.allows(0, _plain()), acting.allows(0, again), acting.allows(1, again), acting.allows(1, 0)], [false, true, true, false])
	_play(acting, [again, again, again, again], [0, 1, 1, 2])
	acting.close_turn()
	assert_false(acting.allows(1, again), "not a third time")


func test_four_turns_make_a_round() -> void:
	var acting: Gen4ContestActing = _acting()
	for turn: int in Gen4ContestActing.TURNS:
		assert_false(acting.finished())
		_play(acting, [_plain(turn), _plain(turn), _plain(turn), _plain(turn)], [0, 1, 1, 2])
		acting.close_turn()
	assert_true(acting.finished())


# --- The others' choice ----------------------------------------------------------------------------------------

func _hint(place: int, ask: int, target: int, marks: int, weights: Array[int]) -> PackedByteArray:
	var out := PackedByteArray([place, ask, target, marks])
	out.resize(Gen4ContestActingAi.ROW)
	for skill: int in weights.size():
		out.encode_s16(4 + skill * 2, weights[skill])
	return out


func test_a_contestant_follows_the_hints_of_their_place() -> void:
	var acting: Gen4ContestActing = _acting()
	acting.voltage = PackedInt32Array([0, 0, 40])
	var hints: PackedByteArray = _hint(1, Gen4ContestActingAi.Ask.HAS_BASIC, Effect.BASIC, Gen4ContestActingAi.Marks.NONE, [90, 0, 0, 0])
	hints.append_array(_hint(2, Gen4ContestActingAi.Ask.AT_40, Gen4ContestActingAi.SUITED_MOVES, Gen4ContestActingAi.Marks.THOSE, [50, 10, 0, 0]))
	var ai := Gen4ContestActingAi.new(acting, hints, _random(), Gen4SuperContest.Rank.MASTER)
	var known: Array[int] = [Effect.PITY_POINTS * 10 + TOUGH, _plain(), Effect.LATER_TURN * 10 + COOL, 0]
	assert_eq(ai.choose(1, known, 0), Vector2i(known[2], 2), "the second to perform goes for the judge at forty")
	acting.order = [1, 0, 2, 3]
	assert_eq(ai.choose(1, known, 0).x, _plain(), "the first has other hints")
	acting.last_moves[1] = _plain()
	assert_ne(ai.choose(1, known, 0).x, _plain(), "what cannot be shown again is left out")


func test_a_contestant_without_a_judge_in_mind_avoids_the_players() -> void:
	var acting: Gen4ContestActing = _acting()
	acting.aims[Gen4SuperContest.PLAYER] = 1
	var ai := Gen4ContestActingAi.new(acting, PackedByteArray(), _random(77), Gen4SuperContest.Rank.NORMAL)
	var known: Array[int] = [_plain(), 0, 0, 0]
	var met := PackedInt32Array([0, 0, 0])
	for _time: int in 300:
		met[ai.choose(2, known, 0).y] += 1
	assert_between(met[1], 1, 30, "nearly always at the lowest rank")
	ai = Gen4ContestActingAi.new(acting, PackedByteArray(), _random(77), Gen4SuperContest.Rank.MASTER)
	met.fill(0)
	for _time: int in 300:
		met[ai.choose(2, known, 0).y] += 1
	assert_between(met[1], 60, 140, "never at the highest")


# --- The contest -----------------------------------------------------------------------------------------------

func test_the_condition_counts_its_neighbours_the_sheen_and_a_scarf() -> void:
	var own: int = Gen4SuperContest.FIRST_SCARF
	var near: int = own + int(Gen4SuperContest.RELATED[0][0])
	var far: int = range(own, own + 5).filter(func(item: int) -> bool: return item != own and item - own not in Gen4SuperContest.RELATED[0])[0]
	for row: Array in [[[100, 0, 0, 0, 0, 0], 0, 100], [[100, 0, 0, 0, 0, 51], 0, 125], [[100, 0, 0, 0, 0, 0], own, 110], [[100, 0, 0, 0, 0, 0], near, 105],
		[[100, 0, 0, 0, 0, 0], far, 100], [[100, 0, 0, 0, 40, 0], 0, 120], [[100, 0, 40, 0, 0, 0], 0, 100]]:
		assert_eq(Gen4SuperContest.condition_score(row[0], COOL, row[1]), row[2])


func _results(looks: Array, dance: Array, acting: Array, seed: int = 1) -> Gen4ContestResults:
	return Gen4ContestResults.new([PackedInt32Array(looks), PackedInt32Array(dance), PackedInt32Array(acting)], _random(seed))


func test_each_round_is_worth_a_third() -> void:
	var results: Gen4ContestResults = _results([10, 5, 0, 10], [8, 8, 4, 0], [200, 100, 100, 100])
	assert_eq(results.points.map(func(part: PackedInt32Array) -> int: return part[0]), [33, 33, 32], "a part is rounded down before it is multiplied")
	assert_eq(results.bars.map(func(part: PackedInt32Array) -> int: return part[0]), [64, 64, 64], "yet its best always fills the bar")
	assert_eq(results.order[0], 0)
	assert_eq(results.order[3], 2)


func test_a_round_nobody_scored_in_counts_for_nobody() -> void:
	var results: Gen4ContestResults = _results([4, 3, 2, 1], [0, 0, 0, 0], [10, 10, 10, 10])
	assert_eq(Array(results.bars[Gen4ContestResults.Part.DANCE]), [0, 0, 0, 0])
	assert_eq(results.order, [0, 1, 2, 3] as Array[int])


func test_a_tie_is_drawn() -> void:
	var firsts: Dictionary[int, bool] = {}
	for seed: int in range(1, 40):
		var order: Array[int] = _results([5, 5, 5, 5], [5, 5, 5, 5], [5, 5, 5, 5], seed * 7919).order
		firsts[order[0]] = true
		var everyone: Array = order.duplicate()
		everyone.sort()
		assert_eq(everyone, [0, 1, 2, 3])
	assert_eq(firsts.size(), 4, "anyone can come first")


func test_a_dress_without_points_has_no_hearts() -> void:
	assert_eq(Gen4SuperContest.dress_hearts(0, 0), 0)
	assert_eq(Gen4SuperContest.dress_hearts(1, 0), 1)
	for rank: int in Gen4SuperContest.DRESS_HEARTS.size():
		var most: Array = Gen4SuperContest.DRESS_HEARTS[rank]
		assert_eq([Gen4SuperContest.dress_hearts(most[0], rank), Gen4SuperContest.dress_hearts(most[0] + 1, rank)], [1, 2])
		assert_eq(Gen4SuperContest.dress_hearts(200, rank), 4, "four at the most")


func test_a_rank_asks_for_the_ribbons_below_it() -> void:
	var mon: Dictionary = {"egg": false, "hp": 10, "moves": [1, 2], "ribbons": {}}
	assert_true(Gen4SuperContest.may_enter(mon, 0, 0))
	assert_false(Gen4SuperContest.may_enter(mon, 1, 0))
	mon["ribbons"]["contest"] = 1
	assert_true(Gen4SuperContest.may_enter(mon, 1, 0))
	assert_false(Gen4SuperContest.may_enter(mon, 1, 1), "each type has its own")
	for wrong: Dictionary in [{"egg": true}, {"hp": 0}, {"moves": [1]}]:
		assert_false(Gen4SuperContest.may_enter(mon.merged(wrong, true), 0, 0))
