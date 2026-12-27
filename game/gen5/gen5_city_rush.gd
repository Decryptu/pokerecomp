class_name Gen5CityRush
extends RefCounted
## The crowds of Castelia City's streets and of Tubeline Bridge: passers-by hurry down their lanes one after another and
## around whoever stands there, some of them stop to talk to the player, and words are overheard from all sides.

const FILE: StringName = &"castelia_rush"
const ZONES: int = 5 ## The members that say whose the first ones are, and what each kind of person has to say.
const SPEECHES: int = 6
const SPEECH_ROW: int = 16
const LANES: int = 26 ## Where these are in a zone's member.
const LANE_ROW: int = 12
const SIZE: int = 32
const FIRST_ID: int = 48
const SILENT: int = 2000 ## The script of whoever has no time.
const WALKS: Dictionary[int, int] = {2: 0x14, 4: 0x10, 6: Gen5ActorAction.WALK_UPHILL, 8: 0x0C, 16: 0x08} ## By the frames that a square takes.
const LUCK: int = 0x10000
const TALKS_IN: int = 10
const ELBOW: int = 4 ## Units that one walks beside the middle of the lane at most.
const FILLED_AT: int = 6 ## Frames a square, as the lanes are filled at first.
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 159, Gen5Layout.SECOND: 209}
const WORD_SIZE := Vector2i(8, 2)
const WORD_STAYS: int = 16
const WORD_PLACES: Array[Vector2i] = [
	Vector2i(1, 6), Vector2i(22, 2), Vector2i(2, 17), Vector2i(20, 14), Vector2i(4, 17), Vector2i(21, 10), Vector2i(3, 14), Vector2i(19, 2),
	Vector2i(1, 10), Vector2i(19, 17), Vector2i(2, 10), Vector2i(22, 6), Vector2i(3, 2), Vector2i(20, 6), Vector2i(4, 14), Vector2i(21, 6),
]


class Lane:
	var left: int
	var right: int
	var start: int
	var way: int
	var length: int
	var waited: int = 0


class Passer:
	var who: Gen5Actor
	var speech: int = SILENT
	var talks: bool = false
	var lane: Lane
	var left: int = 0 ## Squares to go, -1 once it has gone.
	var aside: int = -1 ## The way it went around somebody last.


var _field: Gen5Field
var _rules: PackedByteArray
var _lanes: Array[Lane] = []
var _people: Array[Passer] = []
var _words: Dictionary[int, int] = {} ## The frames that those on show have been there, by place.
var _next_word: int
var _until_word: int


func _init(field: Gen5Field) -> void:
	_field = field
	var zones: PackedInt32Array = field.files.member(FILE, ZONES).to_int32_array()
	_rules = field.files.member(FILE, maxi(zones.find(field.zone), 0))
	for at: int in range(LANES, LANES + _rules[12] * LANE_ROW, LANE_ROW):
		var lane := Lane.new()
		lane.start = _rules.decode_u16(at)
		lane.left = _rules.decode_u16(at + 4)
		lane.right = _rules.decode_u16(at + 6)
		lane.way = _rules.decode_u16(at + 8)
		lane.length = _rules.decode_u16(at + 10)
		_lanes.append(lane)
	_next_word = _below(WORD_PLACES.size())
	_until_word = _below(_every()) + WORD_STAYS


func step() -> void:
	if _people.is_empty():
		_gather()
	for lane: Lane in _lanes:
		_let_in(lane)
	for one: Passer in _people:
		if not one.who.hidden:
			_go_on(one)
	if _field.idle():
		_step_words()
	else:
		for place: int in _words.keys():
			_hush(place)


func _below(limit: int) -> int:
	return _field.below(limit)


func _every() -> int: ## Frames from one passer-by to the next, at this time of the day.
	return _rules.decode_s16(_field.day_part() * 2)


func _gather() -> void:
	for index: int in SIZE:
		var one := Passer.new()
		var look: int = _rules.decode_u16(14 + _below(_rules[13]) * 2)
		_field.crowd.remove(_field.crowd.find(FIRST_ID + index))
		one.who = _field.crowd.spawn(0, 0, 0, FIRST_ID + index, look, 0)
		one.speech = _speech_of(look)
		one.who.nudge.x = _below(ELBOW * 2 * Gen4Object.UNIT) - ELBOW * Gen4Object.UNIT
		one.who.flies = true
		one.who.dustless = true
		one.who.passes_by = true
		one.who.hidden = true
		_people.append(one)
	for lane: Lane in _lanes:
		for index: int in lane.length * FILLED_AT / _every():
			_send(lane, _every() * index / FILLED_AT)


func _speech_of(look: int) -> int:
	var rows: PackedByteArray = _field.files.member(FILE, SPEECHES)
	for at: int in range(0, rows.size(), SPEECH_ROW):
		if rows.decode_u32(at) == look:
			return rows.decode_u16(at + 4 + _below((SPEECH_ROW - 4) / 2) * 2)
	return SILENT


func _let_in(lane: Lane) -> void:
	if lane.waited < _every():
		lane.waited += 1
	elif _send(lane, 0):
		lane.waited = 0


func _send(lane: Lane, along: int) -> bool: ## False when everybody is on the way already.
	var free: int = _people.find_custom(func(one: Passer) -> bool: return one.who.hidden)
	if free < 0:
		return false
	var luck: int = _below(LUCK)
	var at := Vector3i(lane.left + luck % (lane.right - lane.left + 1), 0, lane.start + Gen4Object.STEPS[lane.way].y * along)
	var talkers: Array[Passer] = _people.filter(func(one: Passer) -> bool: return one.talks and not one.who.hidden and one.who.tile.x == at.x)
	if not talkers.any(func(one: Passer) -> bool: return one.who.tile.z == at.z):
		_start(_people[free], lane, at, luck % TALKS_IN == 0 and not talkers.any(func(one: Passer) -> bool:
			return signi(one.who.tile.z - at.z) == Gen4Object.STEPS[lane.way].y))
		_people[free].left = lane.length - along
	return true


func _start(one: Passer, lane: Lane, at: Vector3i, talks: bool) -> void:
	one.lane = lane
	one.aside = -1
	one.talks = talks
	one.who.put_on_grid(at, lane.way)
	one.who.script_id = SILENT
	one.who.solid = talks
	one.who.hidden = false


func _go_on(one: Passer) -> void: ## `Passerby_UpdateWalker` and `Passerby_UpdateTalker`
	if one.talks and one.who.script_id == SILENT and not _field.idle():
		_lose_interest(one)
	if one.who.script_id == SILENT and not one.who.release():
		return
	if one.left < 0:
		one.who.hidden = true
	elif one.left == 0:
		one.left = -1
	elif one.talks and _is_ahead(one, _field.player.body, 1, 1):
		one.who.script_id = one.speech
	else:
		one.who.script_id = SILENT
		_walk(one)


func _lose_interest(one: Passer) -> void:
	one.talks = false
	one.who.solid = false


func _walk(one: Passer) -> void:
	var way: int = one.lane.way
	for other: Gen4Object in _field.crowd.list:
		if other != one.who and other.solid and not other.hidden and _is_ahead(one, other, 0, 1 if one.talks else 2):
			way = _way_around(one, other)
			one.aside = way
			_lose_interest(one)
			break
	if way == one.lane.way:
		one.left -= 1
	one.who.order(Gen4ObjectAction.towards(way, WALKS.get(_rules[24], WALKS[8])))


func _way_around(one: Passer, other: Gen4Object) -> int: ## Never out of the lane.
	var out: int = one.aside
	if out < 0:
		out = Gen4Object.opposite(other.facing)
		if out in [Gen4Object.Way.NORTH, Gen4Object.Way.SOUTH]:
			out = [Gen4Object.Way.WEST, Gen4Object.Way.EAST][_below(2)]
	var to: int = one.who.tile.x + Gen4Object.STEPS[out].x
	return out if to >= one.lane.left and to <= one.lane.right else Gen4Object.opposite(out)


func _is_ahead(one: Passer, other: Gen4Object, least: int, most: int) -> bool: ## Or leaves a square there.
	return [other.tile, other.before].any(func(there: Vector3i) -> bool:
		var far: int = (there.z - one.who.tile.z) * Gen4Object.STEPS[one.lane.way].y
		return there.x == one.who.tile.x and far >= least and far <= most)


func _step_words() -> void: ## `CasteliaRushBalloons_Update`
	_until_word -= 1
	if _until_word <= 0:
		var text: String = _field.line(BANKS[_field.family], _rules[22] + _below(_rules[23]))
		_field.put({"kind": "note", "slot": _next_word, "text": text, "at": WORD_PLACES[_next_word], "size": WORD_SIZE})
		_words[_next_word] = 0
		_next_word = (_next_word + 1) % WORD_PLACES.size()
		_until_word = _below(_every()) + WORD_STAYS
	for place: int in _words.keys():
		_words[place] += 1
		if _words[place] >= WORD_STAYS:
			_hush(place)


func _hush(place: int) -> void:
	_words.erase(place)
	_field.put({"kind": "close_note", "slot": place})
