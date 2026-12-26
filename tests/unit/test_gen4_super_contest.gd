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


# --- The dance -------------------------------------------------------------------------------------------------

func _dance(moves: int = 3, metre: int = 0) -> Gen4ContestDance: ## 120 beats a minute: 15 steps a beat, 240 a measure of sixteen.
	return Gen4ContestDance.new(PackedByteArray([1, 0, 120, 0, 2, moves, 4, 4, 2, 2, 3, 3]), metre)


func test_a_turn_begins_after_the_measures_before_it() -> void:
	var dance: Gen4ContestDance = _dance()
	assert_eq([dance.measure, dance.half_beats(), dance.starts_at()], [240, 32, 60])
	dance.pass_lead()
	assert_eq(dance.starts_at(), 2 * 240 + 180, "two measures, the intro twice and an interlude")
	assert_eq(_dance(3, 1).measure, 180, "twelve beats in the other metre")
	assert_eq(dance.clock_of(96), 31, "a second of the song")


func test_each_leads_once() -> void:
	var dance: Gen4ContestDance = _dance()
	var led: Array[int] = []
	while not dance.over():
		led.append(dance.leader())
		dance.pass_lead()
	assert_eq(led, [3, 2, 1, 0])


func test_a_step_is_worth_how_near_the_beat_it_is() -> void:
	var dance: Gen4ContestDance = _dance()
	var worth: Array = [45, 47, 43, 48, 42, 49].map(func(time: int) -> int: return dance.judge(3, Gen4ContestDance.Way.UP, time, 0, 0).rating)
	assert_eq(worth, [0, 0, 0, 1, 1, 2])
	assert_eq(dance.nearest(0), Vector2i(0, 0))
	assert_eq(dance.nearest(49), Vector2i(4, 6), "of two as near, the earlier")


func test_the_others_repeat_what_was_shown_half_a_measure_later() -> void:
	var dance: Gen4ContestDance = _dance()
	dance.record(dance.judge(3, Gen4ContestDance.Way.LEFT, 45, 0, 0))
	var right: Gen4ContestDance.Step = dance.judge(0, Gen4ContestDance.Way.LEFT, 165, 3, 0)
	assert_eq([right.rating, right.astray], [Gen4ContestDance.Rating.EXCELLENT, false])
	var wrong: Gen4ContestDance.Step = dance.judge(0, Gen4ContestDance.Way.RIGHT, 165, 3, 0)
	assert_eq([wrong.rating, wrong.astray], [Gen4ContestDance.Rating.MISS, true])
	var nowhere: Gen4ContestDance.Step = dance.judge(0, Gen4ContestDance.Way.LEFT, 180, 3, 0)
	assert_eq([nowhere.rating, nowhere.astray], [Gen4ContestDance.Rating.MISS, false])


func test_points_and_what_a_faultless_half_brings() -> void:
	var dance: Gen4ContestDance = _dance()
	var last: Array[Gen4ContestDance.Flourish] = []
	for number: int in 3:
		var step: Gen4ContestDance.Step = dance.judge(3, Gen4ContestDance.Way.UP, 30 + 30 * number, 0, number)
		dance.record(step)
		last.append(dance.flourish(step))
	assert_eq(last, [Gen4ContestDance.Flourish.NONE, Gen4ContestDance.Flourish.NONE, Gen4ContestDance.Flourish.PERFECT])
	assert_eq([dance.scores[3], dance.streaks[3]], [6, 3])
	for number: int in 9:
		var step: Gen4ContestDance.Step = dance.judge(number % 3, Gen4ContestDance.Way.UP, 150 + 30 * (number / 3) + 3 * int(number == 4), 1 + number % 3, number / 3)
		dance.record(step)
		last.append(dance.flourish(step))
	assert_eq(last[-1], Gen4ContestDance.Flourish.CLEAN, "one was only good")
	assert_eq(last.slice(3, -1).max(), Gen4ContestDance.Flourish.NONE, "only once all are done")
	assert_eq(Array(dance.scores), [6, 5, 6, 6])


func _performance(dance: Gen4ContestDance, rank: int, skill: int, of_seed: int) -> Array[Gen4ContestDance.Step]: ## A measure of the three opponents.
	var dancers: Array[Gen4ContestDancer] = []
	for who: int in [1, 2, 3]:
		dancers.append(Gen4ContestDancer.new(dance, who, rank, skill, of_seed + who))
	dance.open_measure()
	for dancer: Gen4ContestDancer in dancers:
		dancer.open_measure()
	var out: Array[Gen4ContestDance.Step] = []
	for time: int in dance.measure:
		for dancer: Gen4ContestDancer in dancers:
			var step: Gen4ContestDance.Step = dancer.act(time)
			if step != null:
				dance.record(step)
				out.append(step)
	return out


func test_opponents_lead_in_the_first_half_and_follow_in_the_second() -> void:
	for rank: int in 4:
		for of_seed: int in [1, 500, 40000]:
			var dance: Gen4ContestDance = _dance(3 + rank / 2, rank % 2)
			var steps: Array[Gen4ContestDance.Step] = _performance(dance, rank, 1, of_seed)
			var led: Array = steps.filter(func(step: Gen4ContestDance.Step) -> bool: return step.place == 0)
			assert_eq(led.size(), dance.moves)
			assert_true(led.all(func(step: Gen4ContestDance.Step) -> bool: return step.time < dance.measure / 2))
			assert_true(steps.all(func(step: Gen4ContestDance.Step) -> bool: return step.place == 0 or step.time >= dance.measure / 2))


func test_the_better_dance_better() -> void:
	var totals: Array[int] = []
	for skill: int in [0, 3]:
		var total: int = 0
		for of_seed: int in 40:
			var dance: Gen4ContestDance = _dance()
			_performance(dance, 0, skill, of_seed * 977)
			total += dance.scores[1] + dance.scores[2]
		totals.append(total)
	assert_gt(totals[0], totals[1])


# --- Dressing up -----------------------------------------------------------------------------------------------

const PIECE := Vector2i(16, 16)
const MON := Vector2i(80, 80)


func _piece(kind: Gen4DressUpPiece.Kind, number: int, size: Vector2i, drawn: Rect2i) -> Gen4DressUpPiece:
	var pixels := PackedByteArray()
	pixels.resize(size.x * size.y)
	for y: int in range(drawn.position.y, drawn.end.y):
		for x: int in range(drawn.position.x, drawn.end.x):
			pixels[y * size.x + x] = 1
	return Gen4DressUpPiece.new(kind, number, pixels, size)


func _accessory(number: int, at: Vector2i) -> Gen4DressUpPiece:
	var out: Gen4DressUpPiece = _piece(Gen4DressUpPiece.Kind.ACCESSORY, number, PIECE, Rect2i(Vector2i.ZERO, PIECE))
	out.at = at
	return out


func _dressed(most: int, places: Array[Vector2i]) -> Gen4DressUp: ## A Pokemon of 40 by 40 dots in the middle of its picture, at (170, 60).
	var mon: Gen4DressUpPiece = _piece(Gen4DressUpPiece.Kind.MON, 0, MON, Rect2i(20, 20, 40, 40))
	mon.measure(-1)
	mon.at = Vector2i(150, 40)
	var up := Gen4DressUp.new(mon, most)
	for index: int in places.size():
		up.put(_accessory(index, places[index]))
	return up


func _ids(pieces: Array[Gen4DressUpPiece]) -> Array:
	return pieces.map(func(piece: Gen4DressUpPiece) -> int: return piece.id)


func test_only_what_the_pokemon_holds_is_kept() -> void:
	var up: Gen4DressUp = _dressed(5, [Vector2i(205, 70), Vector2i(218, 70), Vector2i(140, 20), Vector2i(231, 70)])
	assert_eq(_ids(up.on_mon.filter(func(piece: Gen4DressUpPiece) -> bool: return piece != up.mon)), [0], "one touches the Pokemon")
	assert_eq(_ids(up.beside), [3, 2, 1], "the last one laid is the nearest")
	var fast: Array = _ids(up.held_fast())
	fast.sort()
	assert_eq(fast, [0, 1, 3], "what touches a worn one holds, and so on")


func test_there_is_an_end_to_dressing_up() -> void:
	var up: Gen4DressUp = _dressed(2, [Vector2i(180, 70), Vector2i(190, 70)])
	assert_false(up.put(_accessory(2, Vector2i(185, 75))))
	up.lift(up.find(Vector2i(203, 75)))
	assert_eq(up.count, 1)
	assert_true(up.put(_accessory(2, Vector2i(185, 75))))
	assert_eq(_ids(up.worn()), [2, 0])


func test_the_nearest_piece_is_found_first() -> void:
	var up: Gen4DressUp = _dressed(5, [Vector2i(180, 70), Vector2i(184, 70)])
	assert_eq(up.find(Vector2i(190, 75)).id, 1)
	assert_eq(up.find(Vector2i(172, 90)), up.mon)
	assert_null(up.find(Vector2i(155, 45)), "nothing is drawn there")


func test_the_pokemon_carries_what_it_wears_and_stays_in_its_room() -> void:
	var up: Gen4DressUp = _dressed(5, [Vector2i(205, 70), Vector2i(140, 20)])
	up.lift(up.mon)
	up.move_mon(Vector2i(300, 40))
	up.put_mon()
	var held: Gen4DressUpPiece = up.worn()[0]
	assert_eq(held.at - up.mon.at, Vector2i(55, 30))
	assert_eq(held.area().end.x, Gen4DressUp.ROOM.end.x)
	assert_eq(up.beside[0].at, Vector2i(140, 20), "what it does not wear stays")


func test_a_photo_keeps_places_and_depths() -> void:
	var up: Gen4DressUp = _dressed(5, [Vector2i(205, 70), Vector2i(180, 60)])
	var photo := Gen4ContestPhoto.new()
	up.backdrop = 4
	up.photograph(photo, up.held_fast())
	assert_eq(photo.backdrop, 4)
	assert_eq(photo.at, up.mon.at + MON / 2 + Gen4DressUp.PHOTO_SHIFT)
	assert_eq(photo.worn.map(func(row: Dictionary) -> int: return row["id"]), [1, 0])
	assert_gt(int(photo.worn[0]["depth"]), int(photo.worn[1]["depth"]))
	assert_eq(photo.worn[1]["x"], 205 + Gen4DressUp.PHOTO_SHIFT.x)
	up.photograph(photo, up.held_fast(), Vector2i.ZERO)
	assert_eq([photo.at, photo.worn[1]["x"]], [up.mon.at + MON / 2, 205], "where the room has slid to the photo's place")


func test_the_fashion_case_turns_to_pages_that_hold_something() -> void:
	var tray := Gen4DressUpTray.new([] as Array[int])
	var first: Gen4DressUpPiece = _accessory(Gen4DressUpTray.LAST_ON_PAGE[0], Vector2i.ZERO)
	var last: Gen4DressUpPiece = _accessory(Gen4DressUpTray.LAST_ON_PAGE[2], Vector2i.ZERO)
	tray.add(first)
	tray.add(last)
	assert_eq([tray.page_of(first), tray.page_of(last)], [0, 2])
	assert_true(tray.turn(true))
	assert_false(tray.turn(true), "not while it turns")
	for step: int in 60:
		tray.step()
	assert_false(tray.sliding)
	assert_eq([first.shown, last.shown], [false, true])
	assert_true(Gen4DressUpTray.TRAY.encloses(last.rect()), "it comes to rest on the page")


# --- The board of the results ----------------------------------------------------------------------------------

func test_each_parts_bar_begins_where_the_last_one_ends() -> void:
	var scores: Array[PackedInt32Array] = [PackedInt32Array([10, 5, 0, 10]), PackedInt32Array([4, 8, 8, 2]), PackedInt32Array([1, 1, 2, 2])]
	var results := Gen4ContestResults.new(scores, _random())
	for contestant: int in 4:
		assert_eq(results.before(contestant, 0), 0)
		assert_eq(results.before(contestant, 2) + results.bars[2][contestant], results.lengths[contestant])


func test_a_bar_is_made_of_whole_pieces_and_a_last_one() -> void:
	assert_eq([Gen4ContestBoard.picture_of(0, 1), Gen4ContestBoard.picture_of(0, 16), Gen4ContestBoard.picture_of(1, 1), Gen4ContestBoard.picture_of(2, 16)], [1, 16, 17, 48])


func test_the_player_has_the_last_row() -> void:
	assert_eq(range(4).map(Gen4ContestBoard.row_of), [3, 2, 1, 0])


# --- The cartridge's save --------------------------------------------------------------------------------------

func _clips(bytes: PackedByteArray, writing: bool, extra: Dictionary) -> PackedByteArray:
	var block := Gen4SramBlock.new(null, bytes.duplicate(), writing)
	Gen4SramFinery.new(block, {"clips": 8}).run(extra)
	return block.bytes


func _empty_clips() -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(8 + Gen4SramClips.CASE_AT + 64)
	bytes.fill(0xEE)
	return _clips(bytes, true, {})


func _shot(worn: int) -> Dictionary:
	var out := Gen4ContestPhoto.new()
	out.mon = {"species": 25, "form": 1, "personality": 0x89ABCDEF, "ot_id": 7, "nickname": "AB"}
	out.at = Vector2i(128, 150)
	out.depth = -4
	out.trainer = "XY"
	out.gender = 1
	out.backdrop = 9
	for index: int in worn:
		out.worn.append({"id": index + 3, "x": 100 + index, "y": 90, "depth": -3 - index})
	return out.to_dict()


func test_an_empty_save_has_no_photos_and_nothing_to_wear() -> void:
	var back: Dictionary = {}
	_clips(_empty_clips(), false, back)
	assert_eq(back, {})


func test_photos_and_the_fashion_case_come_back_from_a_save() -> void:
	var contest: Dictionary = _shot(12)
	contest["rank"] = 3
	var titled: Dictionary = _shot(2)
	titled["title"] = 0x123
	var extra: Dictionary = {
		"contest_photos": [{}, contest, {}, {}, {}], "dress_up_photos": [titled], "accessories": {0: 9, 1: 2, 60: 5, 61: 1, 99: 1}, "backdrops": {17: 0, 2: 1},
	}
	var bytes: PackedByteArray = _clips(_empty_clips(), true, extra)
	var back: Dictionary = {}
	_clips(bytes, false, back)
	assert_eq(back["contest_photos"], extra["contest_photos"])
	assert_eq(back["dress_up_photos"][0], titled)
	assert_eq(back["dress_up_photos"].size(), 11)
	assert_eq(back["accessories"], extra["accessories"])
	assert_eq(back["backdrops"], extra["backdrops"])
	assert_eq(_clips(bytes, true, back), bytes, "what has not changed stays as it is")
	back["contest_photos"][1] = {}
	assert_eq(_clips(bytes, true, back).decode_u32(8 + 11 * 116 + 152), Gen4SramClips.EMPTY)
