class_name Gen3FanClub
extends RefCounted # The Trainer Fan Club's eight members, kept as `VAR_FANCLUB_FAN_COUNTER`: who follows the player, and what wins or loses one.

const VARS: Dictionary = {&"ruby": [0x4041, 0x4042, 0x4095], &"firered": [0x4038, 0x4039, 0x4073], &"emerald": [0x4041, 0x4042, 0x4095]} # Flags, timer, scene.
const IDOLS: Dictionary = {10: "WINONA", 11: "STEVEN", 12: "WALLACE", 13: "PHOEBE", 14: "GLACIA"}
const KANTO_IDOLS: Dictionary = {4: "LT. SURGE", 6: "KOGA"}
const HIDERS: Dictionary = {&"ruby": [0x315, 0x316, 0x317, 0x318], &"firered": [0x6C, 0x6D, 0x6E, 0x6F], &"emerald": [0x315, 0x316, 0x317, 0x318, 0x2DA]}
const FIRST: Dictionary = {&"ruby": [13, 8, 10], &"firered": [0, 1, 2], &"emerald": [13, 8, 10]}
const COUNTS: Array[int] = [2, 1, 2, 1] # By `FANCOUNTER_*`.
const CONTEST: int = 2 # `FANCOUNTER_FINISHED_CONTEST`.
const FOUNDED: int = 0x80
const COUNTER: int = 0x7F
const ENOUGH: int = 3 # Fans past whom no counter wins another.
const FEW: int = 5 # Below this many none leaves.
const HOURS: int = 12
const FULL: int = 20

var _events: Gen3EventData
var _engine: StringName


func _init(events: Gen3EventData) -> void:
	_events = events
	_engine = Gen3FieldInput.ENGINES[events.game]


func _bit(member: int) -> int: # FireRed keeps its members in the high byte that the others number from 8.
	return 1 << (member + 8 if _engine == &"firered" else member)


func _members() -> Array:
	return range(8) if _engine == &"firered" else range(8, 16)


func _word() -> int:
	return _events.var_get(VARS[_engine][0])


func count() -> int:
	return _members().filter(likes).size()


func likes(member: int) -> bool:
	return _word() & _bit(member) != 0


func idol(member: int) -> String:
	return KANTO_IDOLS.get(member, _events.rival_name) if _engine == &"firered" else IDOLS.get(member, "WALLACE")


func gain(counter: int) -> int: # `TryGainNewFanFromCounter`.
	var points: int = _word() & COUNTER
	if _events.var_get(VARS[_engine][2]) != 2:
		return points
	points += COUNTS[counter & 3]
	if points >= FULL:
		points = FULL if count() >= ENOUGH else 0
		if points == 0:
			_flip(false)
	_events.var_set(VARS[_engine][0], _word() & ~COUNTER | points)
	return points


func _flip(leaving: bool) -> void: # A coin for each member in turn, else the last one that could change.
	var able: Array = _members().filter(func(member: int) -> bool: return likes(member) == leaving)
	var chosen: int = able.back()
	for member: int in able:
		if _events.random.next() & 1 != 0:
			chosen = member
			break
	_events.var_set(VARS[_engine][0], _word() ^ _bit(chosen))


func leave() -> void: # `TryLoseFansFromPlayTime`.
	var hours: int = int(_events.play_time["hours"])
	var timer: int = VARS[_engine][1]
	if hours >= Gen3Game.MOST_HOURS:
		return
	for attempt: int in 8:
		if count() < FEW:
			_events.var_set(timer, hours)
			return
		if hours - _events.var_get(timer) < HOURS:
			return
		_flip(true)
		_events.var_set(timer, _events.var_get(timer) + HOURS)


func found() -> void: # `UpdateTrainerFanClubGameClear`.
	if _word() & FOUNDED != 0:
		return
	var word: int = _word() | FOUNDED
	for member: int in FIRST[_engine]:
		word |= _bit(member)
	_events.var_set(VARS[_engine][0], word)
	_events.var_set(VARS[_engine][1], int(_events.play_time["hours"]))
	for flag: int in HIDERS[_engine]:
		_events.flag_clear(flag)
	_events.var_set(VARS[_engine][2], 1)
