class_name Gen3ContestEffects
extends RefCounted # contest_effect.c: what a contest move does to its user and to the other three, with the state both read.

enum Says {
	CONSCIOUS, NO_APPEAL, SETTLED, OBLIVIOUS, LESS_AWARE, UNCARING, STARTLES, DAZZLES, LOOKS_AWAY, UNNERVES, NERVOUS, UNNERVES_ALL, TAUNTS, REGAINED,
	JAMS, HUSTLED, WORKED, AS_BEFORE, NOT_WELL, AS_PRECEDING, NOT_WELL_2, NOT_SHOWN, SLIGHTLY, PRETTY, EXCELLENTLY, DUD, NOT_VERY, SLIGHTLY_2, PRETTY_2,
	VERY, EXCELLENTLY_2, SAME_TYPE, OTHER_TYPE, STOOD_OUT, NOT_AS_WELL, ROSE, HOT, MOVED_UP, MOVED_BACK, SCRAMBLED, EXPECTS, WELL, VERY_WELL, COMBO,
	AVERTED, AVOIDED, UNFAZED, DISTRACTED, TRIES_STARTLING, LOOKED_DOWN, TURNED_BACK, CRIED, LEAPT, TRIPPED, MESSED_UP, NO_TARGET, NOBODY_NERVOUS,
	IGNORED, NO_BETTER, BAD_CONDITION, UNAFFECTED, ATTRACTED,
}
const SEATS: int = 4
const UNBORING: int = 3 # `CONTEST_EFFECT_REPETITION_NOT_BORING`.
const APPEALS: int = 5
const BEST_CONDITION: int = 30
const MOVE_BYTES: int = 8
const EFFECT_BYTES: int = 4
const EFFECTS: Array[Array] = [ # `gContestEffectFuncs`, each with what it is called with.
	[], [&"_turn_wary"], [&"_explode"], [&"_repeat"], [&"_guard", 1, 0, Says.SETTLED], [&"_shut_out"], [&"_guard", 0, 20, Says.LESS_AWARE], [&"_resist"],
	[&"_startle_front"], [&"_startle_all"], [&"_startle_front"], [&"_startle_all"], [&"_startle_front"], [&"_startle_all"], [&"_startle_front_by_luck"], [&"_startle_each_by_luck"],
	[&"_shift_attention"], [&"_startle_watched"], [&"_startle_and_skip"], [&"_startle_own_type"],
	[&"_startle_type", 0], [&"_startle_type", 1], [&"_startle_type", 2], [&"_startle_type", 3], [&"_startle_type", 4],
	[&"_unnerve_next"], [&"_unnerve_all"], [&"_worsen"], [&"_startle_in_form"], [&"_better_at", 0, Says.HUSTLED], [&"_better_at", SEATS - 1, Says.WORKED],
	[&"_as_good_as_all"], [&"_as_good_as_last"], [&"_better_later"], [&"_by_luck"], [&"_better_if_same"], [&"_better_if_other"], [&"_beside_last"],
	[&"_improve"], [&"_use_condition"], [&"_go_earlier"], [&"_go_later"], [], [&"_scramble"], [&"_excite"], [&"_startle_good"], [&"_by_applause"], [&"_freeze"],
]
const ODDS_BY_COUNT: Array[int] = [0, 60, 30, 20] # `ContestEffect_MakeFollowingMonsNervous`, by how many follow.
const LUCK_EACH: Array[int] = [0, 10, 10, 20, 20, 30, 30, 40, 40, 60]
const LUCK_FRONT: Array[int] = [20, 20, 40, 40, 40, 40, 40, 40, 60, 60]
const APPEAL_LUCK: Array[int] = [0, 0, 0, 1, 1, 1, 2, 2, 3, 4]
const APPEAL_BY_LUCK: Array[int] = [10, 20, 40, 60, 80]
const APPEAL_BY_APPLAUSE: Array[int] = [10, 20, 30, 50, 60]
const FIRST_WORDS: Array[Says] = [Says.NOT_VERY, Says.SLIGHTLY_2, Says.PRETTY_2, Says.VERY, Says.EXCELLENTLY_2]
const STARTLED: Array[Array] = [[60, Says.TRIPPED], [40, Says.LEAPT], [30, Says.CRIED], [20, Says.TURNED_BACK], [10, Says.LOOKED_DOWN]] # `SetStartledString`.

var category: int = 0
var seats: Array[Gen3Contestant] = []
var appeal_number: int = 0
var applause: int = 0
var frozen: bool = false
var freezer: int = 0
var random: Gen3Random

var _data: GameData
var _moves: PackedByteArray
var _effects: PackedByteArray
var _starters: PackedByteArray
var _excitement: PackedByteArray
var _jam: int = 0
var _me: Gen3Contestant


func effect_of(move: int) -> int:
	return _moves[_row_of(move)]


func category_of(move: int) -> int:
	return _moves[_row_of(move) + 1]


func starter_of(move: int) -> int:
	return _moves[_row_of(move) + 2]


func _row_of(move: int) -> int:
	return Gen3BattleAnimAssets.shown_as(_data, move) * MOVE_BYTES


func kind_of(move: int) -> int: # `effectType`.
	return _effects[effect_of(move) * EFFECT_BYTES]


func appeal_of(move: int) -> int:
	return _effects[effect_of(move) * EFFECT_BYTES + 1]


func jam_of(move: int) -> int:
	return _effects[effect_of(move) * EFFECT_BYTES + 2]


func combo(before: int, after: int) -> bool: # `AreMovesContestCombo`.
	var starter: int = starter_of(before)
	var at: int = _row_of(after) + 3
	return starter != 0 and _moves.slice(at, at + 4).has(starter) and _starters[starter] != 0


func excitement_of(move: int) -> int: # `Contest_GetMoveExcitement`.
	return _excitement.decode_s8(category * 5 + category_of(move))


func _act(who: Gen3Contestant) -> void: # `gContestEffectFuncs`.
	_me = who
	_jam = jam_of(who.move)
	var row: Array = EFFECTS[effect_of(who.move)]
	if not row.is_empty():
		callv(row[0], row.slice(1))


func _before() -> Array[Gen3Contestant]: # Who has appealed this round, by seat.
	return seats.filter(func(seat: Gen3Contestant) -> bool: return seat.turn < _me.turn)


func _at(turn: int) -> Gen3Contestant:
	for seat: Gen3Contestant in seats:
		if seat.turn == turn:
			return seat
	return null


func _turn_wary() -> void:
	_me.wary = true
	_me.says = Says.CONSCIOUS


func _explode() -> void:
	_me.exploded = true
	_me.says = Says.NO_APPEAL


func _repeat() -> void:
	_me.repeated = false
	_me.repeats = 0


func _guard(safety: int, reduction: int, says: int) -> void:
	_me.jam_safety = maxi(_me.jam_safety, safety)
	_me.jam_reduction = maxi(_me.jam_reduction, reduction)
	_me.says = says


func _shut_out() -> void:
	_me.immune = true
	_me.says = Says.OBLIVIOUS


func _resist() -> void:
	_me.resistant = true
	_me.says = Says.UNCARING


func _startle_front() -> void:
	_startled(_jams([_at(_me.turn - 1)]) if _me.turn != 0 else false)


func _startle_all() -> void:
	_startled(_jams(_before()))


func _startle_front_by_luck() -> void:
	_jam = LUCK_FRONT[random.next() % 10]
	_startle_front()


func _startle_each_by_luck() -> void:
	_startle_each(func(_seat: Gen3Contestant) -> int: return LUCK_EACH[random.next() % 10])


func _startle_each(jam: Callable) -> void: # Each its own amount, so each is looked at on its own.
	_startled(_jam_each(jam))


func _jam_each(jam: Callable) -> bool:
	var any: bool = false
	for seat: Gen3Contestant in _before():
		_jam = jam.call(seat)
		any = _jams([seat]) or any
	return any


func _startled(any: bool) -> void:
	_me.says = Says.TRIES_STARTLING
	if not any:
		_me.adds = Says.MESSED_UP


func _shift_attention() -> void:
	var any: bool = false
	for seat: Gen3Contestant in _before():
		if seat.watched and _reaches(seat):
			seat.watched = false
			seat.unwatched = true
			seat.says = Says.LOOKS_AWAY
			any = true
	_me.says = Says.DAZZLES
	if not any:
		_me.adds = Says.MESSED_UP


func _startle_watched() -> void:
	_startle_each(func(seat: Gen3Contestant) -> int: return 50 if seat.watched else 10)


func _startle_and_skip() -> void:
	_me.skipping = true
	_startle_all()


func _startle_own_type() -> void:
	_startle_type(category_of(_me.move))


func _startle_type(type: int) -> void: # `JamByMoveCategory`.
	_startle_each(func(seat: Gen3Contestant) -> int: return 40 if category_of(seat.move) == type else 10)


func _unnerve_next() -> void:
	_me.says = Says.UNNERVES
	var next: Gen3Contestant = _at(_me.turn + 1)
	if next == null:
		_me.adds = Says.MESSED_UP
		return
	if _reaches(next):
		next.unnerve()
		next.says = Says.NERVOUS
	else:
		next.says = Says.UNAFFECTED


func _unnerve_all() -> void:
	var after: Array[Gen3Contestant] = seats.filter(func(seat: Gen3Contestant) -> bool: return seat.turn > _me.turn and not seat.nervous and not seat.out())
	var chances: Array[int] = []
	for seat: Gen3Contestant in after:
		var favor: int = _starters[starter_of(seat.last_move)] * 10 if seat.watched and seat.combines() else 0
		chances.append(ODDS_BY_COUNT[after.size()] + favor - seat.condition / 10 * 10)
	for index: int in after.size():
		var seat: Gen3Contestant = after[index]
		if random.next() % 100 < chances[index] and _reaches(seat):
			seat.unnerve()
			seat.says = Says.NERVOUS
		else:
			seat.says = Says.UNAFFECTED
		seat.unnerved = true
	_me.says = Says.UNNERVES_ALL
	if after.is_empty():
		_me.adds = Says.MESSED_UP


func _worsen() -> void:
	var any: bool = false
	for seat: Gen3Contestant in _before():
		if seat.condition > 0 and _reaches(seat):
			seat.condition = 0
			seat.mood = Gen3Contestant.Mood.LOST
			seat.says = Says.REGAINED
			any = true
	_me.says = Says.TAUNTS
	if not any:
		_me.adds = Says.IGNORED


func _startle_in_form() -> void:
	var any: bool = _jam_each(func(seat: Gen3Contestant) -> int: return 40 if seat.condition > 0 else 10)
	_me.says = Says.JAMS
	if not any:
		_me.adds = Says.IGNORED


func _better_at(turn: int, says: int) -> void:
	if _me.turn == turn:
		_me.appeal += 2 * appeal_of(_me.move)
		_me.says = says


func _as_good_as_all() -> void:
	var sum: int = 0
	for seat: Gen3Contestant in _before():
		sum += seat.appeal
	if sum <= 0:
		_me.says = Says.NOT_WELL
	else:
		_me.appeal += sum / 2
		_me.says = Says.AS_BEFORE
	_me.appeal -= _me.appeal % 10


func _as_good_as_last() -> void:
	var last: Gen3Contestant = _at(_me.turn - 1)
	if last == null or last.appeal <= 0:
		_me.says = Says.NOT_WELL_2
	else:
		_me.appeal += last.appeal
		_me.says = Says.AS_PRECEDING


func _better_later() -> void:
	_me.appeal = maxi(20 * _me.turn, 10)
	_me.says = Says.NOT_SHOWN + _me.turn


func _by_luck() -> void:
	var luck: int = APPEAL_LUCK[random.next() % 10]
	_me.appeal = APPEAL_BY_LUCK[luck]
	_me.says = FIRST_WORDS[luck]


func _by_applause() -> void:
	var level: int = clampi(applause, 0, 4)
	_me.appeal = APPEAL_BY_APPLAUSE[level]
	_me.says = FIRST_WORDS[level]


func _better_if_same() -> void:
	for turn: int in range(_me.turn - 1, -1, -1):
		var seat: Gen3Contestant = _at(turn)
		if seat.nervous or seat.out():
			continue
		if category_of(seat.move) == category_of(_me.move):
			_me.appeal += 2 * appeal_of(_me.move)
			_me.says = Says.SAME_TYPE
		return


func _better_if_other() -> void:
	var last: Gen3Contestant = _at(_me.turn - 1)
	if last != null and category_of(last.move) != category_of(_me.move):
		_me.appeal += 2 * appeal_of(_me.move)
		_me.says = Says.OTHER_TYPE


func _beside_last() -> void: # `ContestEffect_AffectedByPrevAppeal`.
	var last: Gen3Contestant = _at(_me.turn - 1)
	if last == null or last.appeal == _me.appeal:
		return
	var better: bool = _me.appeal > last.appeal
	_me.appeal = _me.appeal * 2 if better else 0
	_me.says = Says.STOOD_OUT if better else Says.NOT_AS_WELL


func _improve() -> void:
	if _me.condition >= BEST_CONDITION:
		_me.says = Says.NO_BETTER
		return
	_me.condition += 10
	_me.mood = Gen3Contestant.Mood.GAINED
	_me.says = Says.ROSE


func _use_condition() -> void:
	_me.tripled = true
	_me.says = Says.HOT if _me.condition != 0 else Says.BAD_CONDITION


func _go_earlier() -> void:
	_jump_to(0, 1, 1, Says.MOVED_UP)


func _go_later() -> void:
	_jump_to(SEATS - 1, -1, 2, Says.MOVED_BACK)


func _jump_to(turn: int, push: int, judged: int, says: int) -> void: # Whoever held the place moves over, and pushes who held the next.
	if appeal_number == APPEALS - 1:
		return
	var others: Array[Gen3Contestant] = seats.filter(func(seat: Gen3Contestant) -> bool: return seat != _me)
	var pushed: Array[Gen3Contestant] = []
	var place: int = turn
	while place >= 0 and place < SEATS:
		var holder: int = others.find_custom(func(seat: Gen3Contestant) -> bool: return seat.next_turn == place and not pushed.has(seat))
		if holder < 0:
			break
		pushed.append(others[holder])
		place += push
	for seat: Gen3Contestant in pushed:
		seat.next_turn = (seat.next_turn + push) & 0xFF
	_me.next_turn = turn
	_me.turn_sign = 1
	_me.turn_judged = judged
	_me.says = says


func _scramble() -> void:
	if appeal_number == APPEALS - 1:
		return
	var left: Array[Gen3Contestant] = seats.duplicate()
	for turn: int in SEATS:
		var seat: Gen3Contestant = left.pop_at(random.next() % left.size())
		seat.next_turn = turn
		seat.turn_sign = 2
	_me.turn_judged = 3
	_me.says = Says.SCRAMBLED


func _excite() -> void:
	_me.excites = category_of(_me.move) != category


func _startle_good() -> void:
	_startle_each(func(seat: Gen3Contestant) -> int: return ceili(seat.appeal / 2 / 10.0) * 10 if seat.appeal > 0 else 10)


func _freeze() -> void:
	if not frozen:
		frozen = true
		freezer = seats.find(_me)
		_me.says = Says.ATTRACTED


func _reaches(seat: Gen3Contestant) -> bool: # `CanUnnerveContestant`.
	seat.unnerved = true
	if seat.immune:
		seat.says = Says.AVOIDED
		return false
	if seat.jam_safety != 0:
		seat.jam_safety -= 1
		seat.says = Says.AVERTED
		return false
	return not seat.out()


func _jams(queue: Array) -> bool: # `WasAtLeastOneOpponentJammed`; one that no longer cares is distracted and loses nothing.
	var any: bool = false
	for seat: Gen3Contestant in queue:
		if not _reaches(seat):
			continue
		if seat.resistant:
			seat.says = Says.DISTRACTED
			continue
		var jam: int = _jam * (2 if seat.wary else 1) - seat.jam_reduction
		if jam <= 0:
			seat.says = Says.UNFAZED
			continue
		seat.appeal -= jam
		seat.jam += jam
		any = true
		for row: Array in STARTLED:
			if jam >= int(row[0]):
				seat.says = row[1]
				break
	return any
