class_name Gen4ContestActing
extends RefCounted
## The rules of the acting round (`ov17_0223B140`'s states, `ov17_02245F14`, `ov17_02243AC4`): four turns in which each
## Pokemon shows a move to one of three judges. A turn is worked out in one go into cues for the screen to play.

enum Cue { ENTER, LEAVE, TO_JUDGE, MOVE, APPEAL, EFFECT, DOUBLED, VOLTAGE, IMPRESSED, SHARED, PITY }
enum Turn { FREE, FIRST, LAST, DRAWN }
enum Effect {
	NONE, FIRST_NEXT_TURN, LAST_NEXT_TURN, DOUBLED_JUDGE, TWO_HEARTS_WHEN_VOLTAGE_UP, BASIC, UNIQUE_JUDGE, CONSECUTIVE_USE, VOLTAGE, ALL_SAME_JUDGE,
	LOWERS_VOLTAGE, DOUBLE_NEXT_TURN, STEAL_VOLTAGE, SUPPRESS_VOLTAGE, RANDOM_ORDER, DOUBLE_FINAL_ACT, LOW_VOLTAGE, FIRST_PERFORMANCE, FINAL_PERFORMANCE,
	NO_VOLTAGE_DOWN, TWO_IN_A_ROW, LATER_TURN, MAX_VOLTAGE, PITY_POINTS,
}

const TURNS: int = 4
const JUDGES: int = 3
const HEART: int = 10
const FULL: int = 50
const KINDS: int = 5
const EFFECT_ROW: int = 26
const APPEAL_AT: int = 4
const BURSTS: Array[int] = [5 * HEART, 8 * HEART] ## At full voltage, the head judge's being the second.
const ALONE: Array[int] = [3 * HEART, 2 * HEART, HEART, 0] ## By how many others chose the judge.
const LOW: Array[int] = [4 * HEART, 3 * HEART, 2 * HEART, HEART, 0, 0]
const PLACE_KEYS: Dictionary[int, Array] = { ## `ov17_02243B0C`: next to the scores, what a place won in advance is worth.
	Turn.FIRST: [-30000, -29990, -29980, -29970], Turn.LAST: [29970, 29980, 29990, 30000], Turn.DRAWN: [-10000, -500, 500, 10000],
}
const AFTER_ALL: Array[int] = [Effect.DOUBLED_JUDGE, Effect.UNIQUE_JUDGE, Effect.ALL_SAME_JUDGE]
const PREVIEWED: Array[int] = [Effect.UNIQUE_JUDGE, Effect.ALL_SAME_JUDGE]
const PREVIEW: int = 4

var kind: int = 0
var turn: int = 0
var order: Array[int] = [0, 1, 2, 3]
var moves := PackedInt32Array([0, 0, 0, 0])
var aims := PackedInt32Array([0, 0, 0, 0]) ## The judge each one chose.
var last_moves := PackedInt32Array([0, 0, 0, 0])
var totals := PackedInt32Array([0, 0, 0, 0])
var last_scores := PackedInt32Array([0, 0, 0, 0])
var voltage := PackedInt32Array([0, 0, 0])
var acts: Array[Gen4ContestAct] = []
var repeats := PackedInt32Array([0, 0, 0, 0]) ## The move each may show again next turn.
var doubles := PackedInt32Array([0, 0, 0, 0]) ## The effect of last turn that doubles this turn's score.

var _random: Gen3Random
var _look_up: Callable
var _appeals: PackedInt32Array
var _swing: PackedByteArray
var _was := PackedInt32Array([0, 0, 0]) ## The voltage before the step.
var _cues: Array[Dictionary] = []


## [param look_up] gives a move's `contest_effect` and `contest_type`; [param swing] is how far each type of move moves the
## voltage of each kind of contest, signed bytes.
func _init(of_kind: int, random: Gen3Random, look_up: Callable, effects: PackedByteArray, swing: PackedByteArray) -> void:
	kind = of_kind
	_random = random
	_look_up = look_up
	_swing = swing
	for at: int in range(APPEAL_AT, effects.size(), EFFECT_ROW):
		_appeals.append(effects.decode_s8(at))
	for contestant: int in Gen4SuperContest.ENTRANTS:
		acts.append(Gen4ContestAct.new())


func effect_of(move: int) -> int:
	return int((_look_up.call(move) as Dictionary)["contest_effect"])


func kind_of(move: int) -> int:
	return int((_look_up.call(move) as Dictionary)["contest_type"])


func appeal_of(move: int) -> int: ## `Contest_GetMoveEffectAppeal`
	return appeal(effect_of(move))


func appeal(effect: int) -> int:
	return _appeals[effect]


func swing(move: int) -> int: ## `ov17_02243AF0`
	return _swing.decode_s8(kind * KINDS + kind_of(move))


func allows(contestant: int, move: int) -> bool: ## `ov17_02243A98`: no move twice in a row, but for the one that asks for it.
	return move != 0 and (move != last_moves[contestant] or repeats[contestant] == move)


func finished() -> bool:
	return turn >= TURNS


# --- A turn ----------------------------------------------------------------------------------------------------

## Plays the turn from [member moves] and [member aims]. The cues, in order, each being `{cue, who, place, judge, crowded,
## act, from, to, voltage, voltage_was, marks, lines, group}`.
func play() -> Array[Dictionary]:
	_cues = []
	_begin()
	for place: int in order.size():
		_perform(order[place], place)
	for contestant: int in order.size():
		_step(contestant)
		acts[contestant].score += ALONE[acts[contestant].others]
	_impress()
	_close(AFTER_ALL, Cue.SHARED)
	for act: Gen4ContestAct in acts:
		act.settled = act.score
	_close([Effect.PITY_POINTS], Cue.PITY)
	return _cues


func _begin() -> void: ## `ov17_02245F44`
	for contestant: int in order.size():
		repeats[contestant] = 0
		doubles[contestant] = acts[contestant].carried
		var act := Gen4ContestAct.new()
		act.move = moves[contestant]
		act.judge = aims[contestant]
		act.effect = effect_of(act.move)
		act.words = {&"who": contestant, &"move": act.move, &"judge": act.judge}
		for other: int in aims.size():
			act.others += int(other != contestant and aims[other] == act.judge)
		acts[contestant] = act


func _perform(who: int, place: int) -> void:
	var act: Gen4ContestAct = acts[who]
	var crowded: bool = range(place).any(func(before: int) -> bool: return aims[order[before]] == act.judge)
	_cue(Cue.ENTER, who, place)
	_cue(Cue.TO_JUDGE, who, place)["crowded"] = crowded
	_step(who)
	if act.effect in PREVIEWED:
		act.say(PREVIEW, {&"who": who})
	var lines: Array[int] = [Gen4ContestLines.Line.PERFORMED]
	if crowded:
		lines.append(Gen4ContestLines.Line.CROWDED)
	_cue(Cue.MOVE, who, place)["lines"] = lines
	_step(who)
	act.score = appeal(act.effect)
	_cue(Cue.APPEAL, who, place)
	_step(who)
	var marks: Array = _marks()
	if act.effect not in AFTER_ALL and act.effect != Effect.PITY_POINTS:
		_effect(who, place)
	act.score += act.extra
	var told: Dictionary = _cue(Cue.EFFECT, who, place)
	told["marks"] = _changed_marks(marks)
	_step(who)
	if doubles[who] != Effect.NONE:
		act.extra = act.score
		act.say(0, {&"who": who, &"number": act.score / HEART})
		act.said = doubles[who]
	act.score += act.extra
	_cue(Cue.DOUBLED, who, place)
	_step(who)
	var spoken: Array[int] = _move_voltage(who)
	_cue(Cue.VOLTAGE, who, place)["lines"] = spoken
	if voltage[act.judge] >= FULL:
		voltage[act.judge] = 0
	_cue(Cue.LEAVE, who, place)


func _step(who: int) -> void: ## `ov17_02246090`
	acts[who].before = acts[who].score
	acts[who].extra = 0
	_was = voltage.duplicate()
	for act: Gen4ContestAct in acts:
		act.said = Gen4ContestAct.NOTHING_SAID


func _cue(cue: Cue, who: int, place: int) -> Dictionary:
	var act: Gen4ContestAct = acts[who]
	var out: Dictionary = {
		"cue": cue, "who": who, "place": place, "judge": act.judge, "from": act.before, "to": act.score, "voltage_was": _was, "voltage": voltage.duplicate(),
		"said": act.said, "variant": act.variant, "words": act.words.duplicate(), "lowered": act.lowered, "burst": act.burst, "lines": [] as Array[int],
	}
	_cues.append(out)
	return out


func _marks() -> Array:
	return acts.map(func(act: Gen4ContestAct) -> Vector2i: return Vector2i(act.turn_kind, act.turn_rank))


func _changed_marks(before: Array) -> Dictionary[int, int]: ## By place, the rank shown on the contestant's panel.
	var out: Dictionary[int, int] = {}
	for place: int in order.size():
		var act: Gen4ContestAct = acts[order[place]]
		if before[order[place]] != Vector2i(act.turn_kind, act.turn_rank):
			out[place] = act.turn_rank
	return out


func _move_voltage(who: int) -> Array[int]: ## `ov17_022463C4`
	var act: Gen4ContestAct = acts[who]
	var by: int = swing(act.move)
	var out: Array[int] = []
	if by > 0 and not act.keeps_low:
		voltage[act.judge] = mini(voltage[act.judge] + by, FULL)
		out.append(Gen4ContestLines.Line.SUITS + kind_of(act.move))
	elif by < 0 and not act.keeps_high and voltage[act.judge] > 0:
		voltage[act.judge] = maxi(voltage[act.judge] + by, 0)
		out.append(Gen4ContestLines.Line.JARS + kind_of(act.move))
	if voltage[act.judge] >= FULL:
		act.burst = BURSTS[int(act.judge == Gen4SuperContest.HEAD_JUDGE)]
		out.append(Gen4ContestLines.Line.WILD)
	elif voltage[act.judge] >= 2 * HEART and not out.is_empty() and by > 0:
		out.append(Gen4ContestLines.Line.EXCITED)
	act.words[&"number"] = act.burst / HEART
	act.score += act.burst
	return out


func _impress() -> void: ## `ov17_0223C350`: the judges, the one most looked at first, and those who performed for each.
	var judges: Array[int] = [0, 1, 2]
	var groups: Array = [[], [], []]
	for who: int in order:
		(groups[aims[who]] as Array).append(who)
	for round_at: int in JUDGES - 1:
		for at: int in range(JUDGES - 1, round_at, -1):
			if (groups[judges[at - 1]] as Array).size() < (groups[judges[at]] as Array).size():
				judges.insert(at - 1, judges.pop_at(at))
	for judge: int in judges:
		var group: Array = groups[judge]
		if group.is_empty():
			return
		var out: Dictionary = _cue(Cue.IMPRESSED, group[0], order.find(group[0]))
		out["group"] = group.map(func(who: int) -> Dictionary: return {"who": who, "place": order.find(who), "from": acts[who].before, "to": acts[who].score})
		out["lines"] = [Gen4ContestLines.IMPRESSED[group.size() - 1]] as Array[int]


func _close(effects: Array[int], cue: Cue) -> void: ## `ov17_02246304`, `ov17_02246364`: the effects that wait for everyone.
	for place: int in order.size():
		var who: int = order[place]
		_step(who)
		if acts[who].effect in effects:
			_effect(who, place)
			acts[who].score += acts[who].extra
			_cue(cue, who, place)


func all_drawn() -> bool: ## Whether every place of the next turn is already given.
	return acts.all(func(act: Gen4ContestAct) -> bool: return act.turn_kind != Turn.FREE)


func close_turn() -> void: ## `ov17_02246044`, `ov17_02243B0C`: the lowest score goes first, and of two the one who went later.
	var keys: Array[Vector2i] = []
	for who: int in order.size():
		var act: Gen4ContestAct = acts[who]
		totals[who] += act.score
		last_scores[who] = act.score
		keys.append(Vector2i(act.score if act.turn_kind == Turn.FREE else PLACE_KEYS[act.turn_kind][act.turn_rank], -order.find(who)))
	order = [0, 1, 2, 3]
	order.sort_custom(func(one: int, other: int) -> bool: return keys[one] < keys[other])
	last_moves = moves.duplicate()
	turn += 1


# --- The effects -----------------------------------------------------------------------------------------------

func _effect(who: int, place: int) -> void: ## `Unk_ov17_02253AF8`
	var act: Gen4ContestAct = acts[who]
	match act.effect:
		Effect.FIRST_NEXT_TURN, Effect.LAST_NEXT_TURN:
			_take_place(who, act.effect == Effect.FIRST_NEXT_TURN)
		Effect.DOUBLED_JUDGE:
			_gain(who, act.others * 2 * HEART, act.others)
		Effect.UNIQUE_JUDGE:
			_gain(who, 3 * HEART if act.others == 0 else 0, int(act.others != 0))
		Effect.ALL_SAME_JUDGE:
			_gain(who, 15 * HEART if act.others == 3 else 0, int(act.others != 3))
		Effect.CONSECUTIVE_USE:
			if act.move != last_moves[who]:
				repeats[who] = act.move
				_gain(who, 0)
		Effect.DOUBLE_NEXT_TURN:
			act.carried = act.effect
		Effect.RANDOM_ORDER:
			_draw_order(act)
		Effect.PITY_POINTS:
			if range(order.size()).all(func(other: int) -> bool: return other == who or acts[other].before >= act.settled):
				_gain(who, 3 * HEART)
		_:
			_place_effect(who, place)
			_voltage_effect(who, place)
			if place > 0:
				_pair_effect(who, order[place - 1])


func _place_effect(who: int, place: int) -> void:
	var act: Gen4ContestAct = acts[who]
	var last: bool = place == order.size() - 1
	match act.effect:
		Effect.LATER_TURN:
			_gain(who, (place + 1) * HEART, place)
		Effect.FIRST_PERFORMANCE when place == 0:
			_gain(who, 2 * HEART)
		Effect.FINAL_PERFORMANCE when last:
			_gain(who, 2 * HEART)
		Effect.DOUBLE_FINAL_ACT when last:
			_gain(who, act.score, 0, {&"number": act.score / HEART})


func _voltage_effect(who: int, place: int) -> void:
	var act: Gen4ContestAct = acts[who]
	match act.effect:
		Effect.TWO_HEARTS_WHEN_VOLTAGE_UP:
			if swing(act.move) > 0 and not act.keeps_low:
				_gain(who, 2 * HEART)
		Effect.VOLTAGE:
			_gain(who, _was[act.judge], 0, {&"number": _was[act.judge] / HEART})
		Effect.LOW_VOLTAGE:
			var more: int = LOW[_was[act.judge] / HEART]
			_gain(who, more, 0, {&"number": more / HEART})
		Effect.LOWERS_VOLTAGE:
			if not act.keeps_high and Array(voltage).any(func(level: int) -> bool: return level != 0):
				act.lowered = true
				for judge: int in JUDGES:
					voltage[judge] = maxi(voltage[judge] - HEART, 0)
				_gain(who, 0)
		Effect.SUPPRESS_VOLTAGE, Effect.NO_VOLTAGE_DOWN:
			for later: int in range(place, order.size()):
				if act.effect == Effect.SUPPRESS_VOLTAGE:
					acts[order[later]].keeps_low = true
				else:
					acts[order[later]].keeps_high = true
			_gain(who, 0)


func _pair_effect(who: int, other: int) -> void: ## With the one who performed just before.
	var act: Gen4ContestAct = acts[who]
	var before: Gen4ContestAct = acts[other]
	match act.effect:
		Effect.STEAL_VOLTAGE:
			if before.burst != 0:
				_gain(who, before.burst, 0, {&"other": other})
		Effect.TWO_IN_A_ROW:
			if not act.keeps_low and not before.keeps_low and swing(act.move) > 0 and swing(before.move) > 0:
				_gain(who, 3 * HEART, 0, {&"other": other})
		Effect.MAX_VOLTAGE:
			if before.burst >= FULL:
				_gain(who, 3 * HEART)


func _gain(who: int, points: int, line: int = 0, with: Dictionary = {}) -> void:
	acts[who].extra += points
	acts[who].say(line, with)


func _take_place(who: int, first: bool) -> void: ## `ov17_02246578`, `ov17_02246668`: those who hold a place give way one by one.
	var wanted: int = Turn.FIRST if first else Turn.LAST
	var end: int = 0 if first else order.size() - 1
	var by: int = 1 if first else -1
	var was: int = -1
	var held: Dictionary[int, int] = {}
	for contestant: int in order.size():
		var act: Gen4ContestAct = acts[contestant]
		if act.turn_kind == wanted and act.turn_rank == end:
			was = contestant
		if act.turn_kind != Turn.FREE and contestant != who:
			held[contestant] = act.turn_rank
	for rank: int in range(end, end + by * order.size(), by):
		var moved: bool = false
		for contestant: int in held:
			if held[contestant] == rank and acts[contestant].turn_rank == rank:
				held[contestant] += by
				moved = true
		if not moved:
			break
	for contestant: int in held:
		acts[contestant].turn_rank = held[contestant]
	acts[who].turn_kind = wanted
	acts[who].turn_rank = end
	acts[who].say(int(was >= 0), {&"who": who} if was < 0 else {&"who": who, &"other": was})


func _draw_order(act: Gen4ContestAct) -> void: ## `ov17_02246AB0`
	var left: Array[int] = [0, 1, 2, 3]
	for rank: int in order.size():
		var drawn: int = left.pop_at(_random.next() % left.size())
		acts[drawn].turn_kind = Turn.DRAWN
		acts[drawn].turn_rank = rank
	act.say(0, {})
