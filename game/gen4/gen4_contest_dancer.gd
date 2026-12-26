class_name Gen4ContestDancer
extends RefCounted
## An opponent in the dance round (`ov17_0224E930`): the steps it shows, how it repeats another's, and how far off the beat it
## is by its skill and the hall's rank.

const RATES: Array[int] = [1, 2, 3, 4] ## `Unk_ov17_02254A80`, by skill, 0 the best.
const SAME_AGAIN: Array[int] = [90, 40, 0, 0] ## By rank, how often of 100 it shows the same way again.
const WEAK_WAYS: Array[int] = [1, 2, 4, 3] ## By skill, the [enum Gen4ContestDance.Way] it repeats less well.
const LATEST: Array[int] = [4, 6] ## By metre: at the most this part of a beat late.
const WIDE_GAP: int = 8 ## Half beats.
const REST: int = 2 ## This much under a beat goes by between two steps.

var who: int
var place: int
var _dance: Gen4ContestDance
var _rank: int
var _skill: int
var _seed: int
var _times: Array[int] = [] ## Of what it is about to show.
var _ways: Array[int] = []
var _done: int = 0
var _rest: int = 0
var _aim := Vector2i(-1, 0) ## When and which way it repeats the next step.


func _init(dance: Gen4ContestDance, contestant: int, rank: int, skill: int, of_seed: int) -> void:
	_dance = dance
	who = contestant
	place = dance.places.find(contestant)
	_rank = rank
	_skill = skill
	_seed = of_seed


func _next() -> int: ## `Contest_GetSeededRNGNext`
	_seed = _seed * 1812433253 + 1 & 0xFFFFFFFF
	return _seed >> 16


func open_measure() -> void: ## `ov17_0224E958`
	_done = 0
	_rest = 0
	_aim.x = -1
	_times.clear()
	_ways.clear()
	if place == 0:
		_plan()


func _plan() -> void: ## `ov17_0224E990`
	var fine: bool = _rank >= Gen4SuperContest.Rank.ULTRA ## On half beats too, but never on two in a row.
	var beats: int = _dance.half_beats() / 2
	var spacing: int = _dance.beat / 2 if fine else _dance.beat
	for index: int in _draw_beats(beats if fine else beats / 2, fine):
		_times.append(Gen4ContestDance.rounded(index * spacing))
	var latest: int = Gen4ContestDance.rounded(_dance.beat / LATEST[_dance.metre])
	var spread: int = _lead_spread()
	for step: int in _times.size():
		var off: int = maxi(_times[step] + _next() % (2 + spread) - (1 + spread / 2), 0) - _times[step]
		_times[step] += off if off >= 0 and off < latest else latest - 1 # The cartridge compares without a sign, so that whatever would come early comes late.
	_ways.append(1 + _next() % 4)
	for step: int in range(1, _times.size()):
		var again: bool = step < _times.size() - 1 and SAME_AGAIN[_rank] > _next() % 100
		_ways.append(_ways[-1] if again else 1 + _next() % 4)


func _draw_beats(count: int, fine: bool) -> Array[int]: ## In their order.
	var out: Array[int] = []
	while out.size() < _dance.moves:
		var index: int = _next() % count
		if index == 0 or index in out:
			continue
		if fine and (index - 1 in out or index + 1 in out or index & 1 == 1 and _next() & 0xFF < 128):
			continue
		out.append(index)
	out.sort()
	return out


func _lead_spread() -> int: ## `ov17_0224EBE0`
	var rate: int = RATES[_skill]
	return [rate * 2, rate, rate / 2, rate / 3][_rank]


func _scaled(rate: int) -> int:
	return [rate * 2, rate * 2, rate + rate / 2, rate][_rank]


func _doubt(model: Gen4ContestDance.Step, before: Gen4ContestDance.Step) -> int: ## `ov17_0224ECC4`: how likely it goes the wrong way.
	var out: int = 3 if model.way == WEAK_WAYS[_skill] else 0
	if before != null:
		out += 8 if model.way != before.way else 0
		out += 2 if model.beat & 1 != before.beat & 1 else 0
		out += 5 if model.beat - before.beat >= WIDE_GAP else 0
	return _scaled(out)


func act(time: int) -> Gen4ContestDance.Step: ## What it does at [param time] in the measure, or null.
	var leads: bool = time < _dance.measure >> 1
	if leads != (place == 0) or _done >= _dance.moves or not leads and _done >= _dance.shown.size():
		return null
	if _rest > 0:
		_rest -= 1
		return null
	if not leads and _aim.x < 0:
		_take_aim()
	var due: Vector2i = Vector2i(_times[_done], _ways[_done]) if leads else _aim + Vector2i(_dance.measure / 2, 0)
	if due.x > time:
		return null
	_aim.x = -1
	_done += 1
	_rest = _dance.beat / Gen4ContestDance.FINE - REST
	return _dance.judge(who, due.y as Gen4ContestDance.Way, time, place, _done - 1)


func _take_aim() -> void: ## `ov17_0224EE90`
	var model: Gen4ContestDance.Step = _dance.shown[_done]
	var before: Gen4ContestDance.Step = _dance.shown[_done - 1] if _done > 0 else null
	var spread: int = _scaled(RATES[_skill])
	_aim.x = maxi(Gen4ContestDance.rounded(model.beat * (_dance.beat / 2)) + _next() % (2 + spread) - (1 + spread / 2), 0)
	_aim.y = model.way
	if _next() % 100 < spread + _doubt(model, before):
		while _aim.y == model.way:
			_aim.y = 1 + _next() % 4
