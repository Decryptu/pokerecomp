class_name Gen4ContestActingAi
extends RefCounted
## What the other contestants choose in the acting round (`ov17_02246ECC`): rows of hints, each with what it asks of the
## round, the moves it speaks for and how much it weighs for each skill.

enum Marks { NONE, THOSE, OTHERS, OTHERS_TOO } ## Which judges a hint speaks for: all alike, those it found, or the rest.
enum Ask {
	NEVER, FIFTH_TURN, SCORE_DOUBLES, HAS_BASIC, HAS_ALL_SAME_JUDGE, HAS_STEAL, HAS_FINAL_ACT, HAS_FIRST, HAS_FINAL, HAS_NO_DOWN, HAS_TWO_IN_A_ROW,
	HAS_LATER, IS_LAST, IS_LAST_AT_THE_END, HAS_SUITED_TWO_HEARTS, HAS_SUITED, SUITED_AND_AT_40, SUITED_AND_AT_30, HAS_VOLTAGE, HAS_SUPPRESS, AT_40, AT_30,
	LOW, ALL_FROM_20, ALL_TO_20, ONE_TO_20, TWO_AT_40, ONE_AT_0, SUITED_AND_ONE_AT_40,
}

const ROW: int = 12
const SUITED_MOVES: int = 240 ## The targets that are no effect.
const STRONG_MOVES: int = 241
const STRONG: int = 20
const HAS: Dictionary[int, int] = { ## `ov17_02247320` and those after it.
	Ask.HAS_BASIC: Gen4ContestActing.Effect.BASIC, Ask.HAS_ALL_SAME_JUDGE: Gen4ContestActing.Effect.ALL_SAME_JUDGE, Ask.HAS_STEAL: Gen4ContestActing.Effect.STEAL_VOLTAGE,
	Ask.HAS_FINAL_ACT: Gen4ContestActing.Effect.DOUBLE_FINAL_ACT, Ask.HAS_FIRST: Gen4ContestActing.Effect.FIRST_PERFORMANCE,
	Ask.HAS_FINAL: Gen4ContestActing.Effect.FINAL_PERFORMANCE, Ask.HAS_NO_DOWN: Gen4ContestActing.Effect.NO_VOLTAGE_DOWN,
	Ask.HAS_TWO_IN_A_ROW: Gen4ContestActing.Effect.TWO_IN_A_ROW, Ask.HAS_LATER: Gen4ContestActing.Effect.LATER_TURN,
	Ask.HAS_VOLTAGE: Gen4ContestActing.Effect.VOLTAGE, Ask.HAS_SUPPRESS: Gen4ContestActing.Effect.SUPPRESS_VOLTAGE,
}
const LEVELS: Dictionary[int, Array] = { ## The voltage a judge must be at, from and to, and how many of them: from and to.
	Ask.AT_40: [40, 40, 1, 3], Ask.AT_30: [30, 30, 1, 3], Ask.LOW: [0, 10, 1, 3], Ask.ALL_FROM_20: [20, 50, 3, 3], Ask.ALL_TO_20: [0, 20, 3, 3],
	Ask.ONE_TO_20: [0, 20, 1, 1], Ask.TWO_AT_40: [40, 40, 2, 2], Ask.ONE_AT_0: [0, 0, 1, 1],
	Ask.SUITED_AND_AT_40: [40, 40, 1, 3], Ask.SUITED_AND_AT_30: [30, 30, 1, 3], Ask.SUITED_AND_ONE_AT_40: [40, 40, 1, 3],
}
const SPITE: Array[int] = [230, 128, 51, 0] ## By rank, of 256: how often a contestant with no judge in mind leaves the player's alone.
const LEFT_ALONE: int = -100

var _round: Gen4ContestActing
var _hints: PackedByteArray
var _random: Gen3Random
var _rank: int


func _init(acting: Gen4ContestActing, hints: PackedByteArray, random: Gen3Random, rank: int) -> void:
	_round = acting
	_hints = hints
	_random = random
	_rank = rank


## The move and the judge [param who] chooses, `Vector2i(move, judge)`, from its four [param known] moves.
func choose(who: int, known: Array[int], skill: int) -> Vector2i: ## `ov17_02246F9C`
	var moves: Array[int] = []
	for move: int in known:
		moves.append(move if _round.allows(who, move) else 0)
	var worth := PackedInt32Array([0, 0, 0, 0])
	var by_judge: Array[PackedInt32Array] = []
	for slot: int in moves.size():
		by_judge.append(PackedInt32Array([0, 0, 0]))
	_weigh(who, moves, skill, worth, by_judge)
	var move_ties: Array[int] = []
	for slot: int in moves.size():
		move_ties.append(_random.next())
	var judge_ties: Array[int] = []
	for judge: int in Gen4ContestActing.JUDGES:
		judge_ties.append(_random.next())
	var chosen: int = _best(worth, move_ties, func(slot: int) -> bool: return moves[slot] != 0)
	if by_judge[chosen] == PackedInt32Array([0, 0, 0]) and (_random.next() & 0xFF) < SPITE[_rank]:
		by_judge[chosen][_round.aims[Gen4SuperContest.PLAYER]] += LEFT_ALONE
	return Vector2i(moves[chosen], _best(by_judge[chosen], judge_ties, func(_judge: int) -> bool: return true))


static func _best(worth: PackedInt32Array, ties: Array[int], usable: Callable) -> int:
	var out: int = -1
	for index: int in worth.size():
		if usable.call(index) and (out < 0 or worth[index] > worth[out] or worth[index] == worth[out] and ties[index] > ties[out]):
			out = index
	return maxi(out, 0)


func _weigh(who: int, moves: Array[int], skill: int, worth: PackedInt32Array, by_judge: Array[PackedInt32Array]) -> void:
	var place: int = _round.order.find(who) + 1
	for at: int in range(0, _hints.size() - ROW + 1, ROW):
		if _hints[at] != place:
			continue
		var judges: Array[int] = []
		if not _holds(_hints[at + 1], who, moves, judges):
			continue
		var weight: int = _hints.decode_s16(at + 4 + skill * 2) + (_hints.decode_s16(at + 4) if skill != 0 else 0)
		var marked: Array[int] = _marked(_hints[at + 3], judges)
		for slot: int in moves.size():
			if _speaks_for(_hints[at + 2], moves[slot]):
				worth[slot] += weight
				for judge: int in marked:
					by_judge[slot][judge] += weight


static func _marked(how: int, found: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for judge: int in Gen4ContestActing.JUDGES:
		if how != Marks.NONE and (judge in found) == (how == Marks.THOSE):
			out.append(judge)
	return out


func _speaks_for(target: int, move: int) -> bool:
	var effect: int = _round.effect_of(move) if move != 0 else 0 ## A move that cannot be used reads as nothing, of the first type.
	match target:
		SUITED_MOVES:
			return _round.kind == (_round.kind_of(move) if move != 0 else 0)
		STRONG_MOVES:
			return _round.appeal(effect) >= STRONG
	return effect == target


func _holds(ask: int, who: int, moves: Array[int], judges: Array[int]) -> bool: ## `Unk_ov17_02253BBC`; fills the judges it is about.
	if ask in HAS:
		return moves.any(func(move: int) -> bool: return move != 0 and _round.effect_of(move) == HAS[ask])
	match ask:
		Ask.SCORE_DOUBLES:
			return _round.doubles[who] != Gen4ContestActing.Effect.NONE
		Ask.FIFTH_TURN:
			return _round.turn == Gen4ContestActing.TURNS
		Ask.IS_LAST, Ask.IS_LAST_AT_THE_END:
			return Array(_round.totals).all(func(total: int) -> bool: return total >= _round.totals[who]) and (ask == Ask.IS_LAST or _round.turn == Gen4ContestActing.TURNS)
		Ask.HAS_SUITED, Ask.SUITED_AND_AT_40, Ask.SUITED_AND_AT_30, Ask.SUITED_AND_ONE_AT_40:
			if not moves.any(func(move: int) -> bool: return _speaks_for(SUITED_MOVES, move)):
				return false
		Ask.HAS_SUITED_TWO_HEARTS:
			return moves.any(func(move: int) -> bool: return _speaks_for(SUITED_MOVES, move) and _speaks_for(Gen4ContestActing.Effect.TWO_HEARTS_WHEN_VOLTAGE_UP, move))
	return ask == Ask.HAS_SUITED or _judges_at(LEVELS[ask], judges)


func _judges_at(wanted: Array, judges: Array[int]) -> bool:
	for judge: int in Gen4ContestActing.JUDGES:
		if _round.voltage[judge] >= wanted[0] and _round.voltage[judge] <= wanted[1]:
			judges.append(judge)
	return judges.size() >= wanted[2] and judges.size() <= wanted[3]
