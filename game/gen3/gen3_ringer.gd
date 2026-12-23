class_name Gen3Ringer
extends RefCounted # `TryStartMatchCall`: every tenth step, ten minutes after it last asked, a trainer who gave their number may ring. Emerald only.

const STEPS: int = 10
const MINUTES: int = 10
const TENTHS: int = 3 # The chance, which [constant LIGHTNING_ROD] at the head of the party doubles.
const LIGHTNING_ROD: int = 31
const SAFARI_ZONE: int = 57
const TROUBLES: Array = [[14, 0x3E4, 0xDC], [56, 0xCF, 0x8B]] # Nobody rings in Sootopolis or on Mt. Chimney between their two flags.

var _data: GameData
var _events: Gen3EventData
var _rematches: Gen3Rematches
var _steps: int = 0
var _minutes: int = 0


func _init(data: GameData, events: Gen3EventData, rematches: Gen3Rematches) -> void: # `InitMatchCallCounters`.
	_data = data
	_events = events
	_rematches = rematches
	_minutes = _now() + MINUTES


func step(header: Dictionary) -> int: # The rematch row of whoever rings on this step, on the map [param header] is of.
	if _rematches.engine != &"emerald" or not _events.flag_get(Gen3Rematches.HAS_MATCH_CALL):
		return Gen3Rematches.NOBODY
	_steps += 1
	if _steps < STEPS:
		return Gen3Rematches.NOBODY
	_steps = 0
	var section: int = int(header.get("region_map_section", 0))
	if not _time_has_come() or not _is_lucky() or not _reaches(int(header.get("map_type", 0)), section):
		return Gen3Rematches.NOBODY
	return _someone(section)


func _now() -> int:
	var time: Dictionary = Gen3Clock.local(_events)
	return (int(time["days"]) * 24 + int(time["hours"])) * 60 + int(time["minutes"])


func _time_has_come() -> bool:
	var now: int = _now()
	if _minutes <= now and now - _minutes < MINUTES:
		return false
	_minutes = now
	return true


func _is_lucky() -> bool:
	var first: Dictionary = {} if _events.party.is_empty() else _events.party[0]
	var charged: bool = not first.is_empty() and not bool(first.get("egg", false)) and Gen3Mon.ability(_data, first) == LIGHTNING_ROD
	return _events.random.next() % 10 < TENTHS * (2 if charged else 1)


func _reaches(map_type: int, section: int) -> bool: # `MapAllowsMatchCall`.
	if map_type not in Gen3FieldInput.OUTDOOR_SURFACE_MAP_TYPES or section == SAFARI_ZONE:
		return false
	return not TROUBLES.any(func(row: Array) -> bool: return section == row[0] and _events.flag_get(row[1]) and not _events.flag_get(row[2]))


func _someone(section: int) -> int: # `SelectMatchCallTrainer`; who is right here rings only to ask for a battle.
	var known: Array = range(Gen3Rematches.SPECIAL_ROW).filter(_rematches.registered)
	if known.is_empty():
		return Gen3Rematches.NOBODY
	var row: int = known[_events.random.next() % known.size()]
	return Gen3Rematches.NOBODY if _rematches.section_of(row) == section and _rematches.wants(row) == 0 else row
