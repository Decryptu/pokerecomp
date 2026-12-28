class_name Gen5MedalCase
extends RefCounted
## The medals in the Medal Box and the order chosen for them (`medalbox_data_sys.c`).

enum Order { OLDEST, MEDALS, HINTS, TYPE, NAME, NEWEST }

const COLUMN: int = 5
const FEWEST: int = 10 ## Columns.
const NAMES: int = 83
const NAMELESS: Array[String] = [" ", ",", ".", "'", "-"] ## What the names' order passes over; an arrow comes before the letters.
const ARROW: String = "↑"

var order: Order = Order.OLDEST:
	set(value):
		order = value
		_sort()
var names: PackedStringArray
var _state: Gen4State
var _all: Array[int] = []
var _sorted: Array[int] = []


func _init(data: GameData, state: Gen4State) -> void:
	_state = state
	names = data.gen4_text(NAMES)
	for medal: int in Gen5Medals.ALL:
		if Gen5Medals.shown(state, medal) != Gen5Medals.Status.UNKNOWN:
			_all.append(medal)
	_sort()


func total() -> int:
	return _all.size()


func obtained() -> int:
	return Gen5Medals.how_many(_state, Gen5Medals.Status.OBTAINED)


func has(medal: int) -> bool:
	return Gen5Medals.shown(_state, medal) == Gen5Medals.Status.OBTAINED


func columns() -> int:
	return maxi(ceili(_all.size() / float(COLUMN)), FEWEST)


func at(column: int, slot: int) -> int: ## The medal there, or [constant Gen5Medals.NO_MEDAL].
	var index: int = posmod(column, columns()) * COLUMN + slot
	return _sorted[index] if index < _sorted.size() else Gen5Medals.NO_MEDAL


func place_of(medal: int) -> int: ## 0 for one that is not there.
	return maxi(_sorted.find(medal), 0)


func _sort() -> void:
	match order:
		Order.MEDALS: _sorted = _all.filter(has)
		Order.HINTS: _sorted = _all.filter(func(medal: int) -> bool: return not has(medal))
		_: _sorted = _all.duplicate()
	match order:
		Order.OLDEST, Order.MEDALS: _sorted.sort_custom(_is_older)
		Order.NEWEST: _sorted.sort_custom(func(one: int, other: int) -> bool: return _day(one) > _day(other) or _day(one) == _day(other) and one < other)
		Order.TYPE, Order.NAME: _sorted.sort_custom(_comes_before)


func _is_older(one: int, other: int) -> bool:
	return _day(one) < _day(other) or _day(one) == _day(other) and one < other


func _day(medal: int) -> Array:
	return Gen5Medals.date(_state, medal)


func _comes_before(one: int, other: int) -> bool: ## Hints last.
	if has(one) != has(other):
		return has(one)
	return _plain(names[one]).naturalnocasecmp_to(_plain(names[other])) < 0 if order == Order.NAME else one < other


static func _plain(text: String) -> String:
	for sign: String in NAMELESS:
		text = text.replace(sign, "")
	return text.replace(ARROW, " ")
