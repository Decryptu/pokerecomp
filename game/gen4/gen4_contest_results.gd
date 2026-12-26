class_name Gen4ContestResults
extends RefCounted
## Who wins a full contest (`ov17_02251A1C`): each of its three rounds is worth a third, the best of a round getting all
## of it and the others their part.

enum Part { LOOKS, DANCE, ACTING }

const WHOLE: int = 10000
const WORTH: int = 3333
const BAR: int = 24 * 8 ## How long the bar of a perfect contest is, in pixels.

var points: Array[PackedInt32Array] = [] ## For each part, by contestant.
var bars: Array[PackedInt32Array] = [] ## How far each part moves a contestant's bar.
var lengths := PackedInt32Array([0, 0, 0, 0])
var order: Array[int] = [] ## The winner first.


func _init(scores: Array[PackedInt32Array], random: Gen3Random) -> void:
	for part: PackedInt32Array in scores:
		points.append(points_of(part))
	for part: PackedInt32Array in points:
		bars.append(_bars(part))
	for contestant: int in lengths.size():
		for part: PackedInt32Array in bars:
			lengths[contestant] += part[contestant]
	_rank(random)


func before(contestant: int, part: int) -> int: ## The bars of the parts that came before.
	var out: int = 0
	for index: int in part:
		out += bars[index][contestant]
	return out


static func _best(of: PackedInt32Array) -> int:
	return Array(of).max()


static func points_of(scores: PackedInt32Array) -> PackedInt32Array: ## `ov17_02251930`
	var out := PackedInt32Array()
	var each: int = WORTH / _best(scores) if _best(scores) > 0 else 0
	for score: int in scores:
		out.append((score * each + 50) / 100)
	return out


static func _bars(part: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var best: int = maxi(_best(part), 1)
	var longest: int = (BAR * WORTH + WHOLE / 2) / WHOLE
	for value: int in part:
		out.append(longest * (100 * value / best) / 100)
	return out


func _rank(random: Gen3Random) -> void: ## Of two bars alike, the higher draw is first.
	var draws := PackedInt32Array()
	for _contestant: int in lengths.size():
		draws.append(random.next())
	order.assign(range(lengths.size()))
	order.sort_custom(func(one: int, other: int) -> bool: return Vector2i(lengths[one], draws[one]) > Vector2i(lengths[other], draws[other]))
