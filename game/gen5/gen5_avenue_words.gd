class_name Gen5AvenueWords
extends RefCounted
## What the people in Join Avenue say, all of them at once: every now and then two or three small windows for two seconds (`JoinAvenueBubbles_Update`).

enum Phase { PAUSE, SPEAK, LAST }
enum Words { GREETING, PLEASED, IMPRESSED, OWN_PLEASED = 4, OWN_IMPRESSED, TITLE, CHEER }

const Own = Gen5Avenue.Own
const KEYS: Dictionary[Words, String] = {Words.GREETING: "greeting", Words.PLEASED: "message1", Words.IMPRESSED: "message2"}
const EDGES: Dictionary[Words, int] = {Words.GREETING: 0, Words.IMPRESSED: 2}
const OTHER_EDGE: int = 1
const CHEER: int = 29
const PLACES: Array[Vector2i] = [
	Vector2i(1, 6), Vector2i(18, 2), Vector2i(2, 19), Vector2i(16, 14), Vector2i(4, 17), Vector2i(18, 10), Vector2i(3, 14), Vector2i(15, 2),
	Vector2i(1, 10), Vector2i(15, 17), Vector2i(2, 10), Vector2i(18, 6), Vector2i(3, 2), Vector2i(17, 6), Vector2i(4, 14), Vector2i(16, 19),
]
const FEAST_X: Array[int] = [1, 16, 2, 15, 4, 16, 3, 13, 1, 13, 2, 16, 3, 15, 4, 14] ## Then all is fuller.
const SIZE := Vector2i(14, 4)
const FEAST_WIDER: int = 2
const PAUSES: Array[Vector2i] = [Vector2i(22, 60), Vector2i(16, 120), Vector2i(10, 180), Vector2i(4, 240), Vector2i(1, 360), Vector2i.ZERO] ## By people.
const APART: int = 30
const FEAST_APART: int = 10
const LASTS: int = 60
const TRIES: int = 30

var feast: bool = false: ## Scripts have them speak, and not the time.
	set(value):
		feast = value
		_on = false
var _avenue: Gen5Avenue
var _on: bool = false
var _phase: Phase = Phase.PAUSE
var _time: int = 0
var _pause: int = 0
var _more: int = 0 ## After the one that is next.
var _kind: Words = Words.GREETING
var _said: Array[int] = [] ## Places, in this round.
var _open: Dictionary[int, int] = {} ## Place: steps.


func _init(avenue: Gen5Avenue) -> void:
	_avenue = avenue
	_pause = _pause_for(_people().size())


func cheer(on: bool) -> void: ## Only at a feast.
	if not feast:
		return
	_on = on
	if on:
		_phase = Phase.PAUSE
		_time = _pause
	else:
		hush()


func hush() -> void:
	for place: int in _open.keys():
		_close(place)


func step() -> void:
	if not _avenue.record.open:
		return
	if feast and not _on:
		return
	if not feast and not _avenue.field.idle():
		hush()
		return
	match _phase:
		Phase.PAUSE:
			_wait()
		Phase.SPEAK:
			_speak()
		Phase.LAST:
			if not _said.slice(0, _more).any(func(place: int) -> bool: return _open.has(place)):
				_phase = Phase.PAUSE
				_on = false
	for place: int in _open.keys():
		_open[place] += 1
		if _open[place] >= LASTS:
			_close(place)


func _wait() -> void:
	_time += 1
	if _time <= _pause:
		return
	_pause = _pause_for(_people().size())
	_said = []
	_more = 1 + _avenue.field.below(2)
	_kind = _avenue.field.below(3) as Words
	_time = 0
	_phase = Phase.SPEAK


func _speak() -> void:
	_time += 1
	if _time <= (FEAST_APART if feast else APART):
		return
	_time = 0
	var all: Array[Dictionary] = _people()
	if all.is_empty():
		return
	var who: Dictionary = all[_avenue.field.below(all.size())]
	var place: int = _free_place()
	if place < 0:
		_more -= 1
		_phase = Phase.LAST
		return
	var kind: Words = (Words.OWN_PLEASED + _avenue.field.below(4)) as Words if feast else _kind
	_said.append(place)
	_open[place] = 0
	_avenue.field.put({"kind": "note", "slot": place, "text": _text(kind, who), "at": _corner(place), "frame": EDGES.get(kind, OTHER_EDGE)})
	if _said.size() > _more:
		_phase = Phase.LAST


func _text(kind: Words, who: Dictionary) -> String:
	match kind:
		Words.OWN_PLEASED:
			return _avenue.own(Own.PLEASED)
		Words.OWN_IMPRESSED:
			return _avenue.own(Own.IMPRESSED)
		Words.TITLE:
			return _avenue.record.title
		Words.CHEER:
			return _avenue.text(CHEER)
	return who[KEYS[kind]]


func _free_place() -> int: ## -1 when none was found in time.
	for _try: int in TRIES + 1:
		var place: int = _avenue.field.below(PLACES.size())
		if not _said.any(func(other: int) -> bool: return _area(other).intersects(_area(place), true)):
			return place
	return -1


func _corner(place: int) -> Vector2i:
	return Vector2i(FEAST_X[place], PLACES[place].y) if feast else PLACES[place]


func _area(place: int) -> Rect2:
	return Rect2(_corner(place), SIZE + Vector2i(FEAST_WIDER if feast else 0, 0))


func _close(place: int) -> void:
	_open.erase(place)
	_avenue.field.put({"kind": "close_note", "slot": place})


func _people() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for who: Gen5Avenue.Who in [Gen5Avenue.Who.KEEPER, Gen5Avenue.Who.CUSTOMER]:
		for index: int in _avenue.people(who).size():
			if not _avenue.person(who, index).is_empty():
				out.append(_avenue.person(who, index))
	return out


static func _pause_for(people: int) -> int:
	return PAUSES[PAUSES.find_custom(func(row: Vector2i) -> bool: return people >= row.x)].y
