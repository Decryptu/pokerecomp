class_name Gen3Rematches
extends RefCounted # battle_setup.c's rematches: who wants another battle, with which team, and the steps that make them ask.

const TEAMS: int = 5
const ROW: int = 16
const NOBODY: int = -1
const STEPS: int = 255
const CHANCE: int = 30 # `Random() % 100` up to and with this one.
const BADGES_NEEDED: int = 5
const BADGES: int = 8
const TRAINER_BATTLES: int = 9 # `GAME_STAT_TRAINER_BATTLES`.
const SPECIAL_ROW: int = 64 # Emerald's `REMATCH_WALLY_VR`: below it are the trainers met on the road, above it the leaders.
const LEADER_ROWS: Array[int] = [65, 66, 67, 68, 69, 70, 71, 72]
const WATTSON_ROW: int = 67
const HAS_MATCH_CALL: int = 0x12F
const WALLY_BEATEN: int = 0x7E
const WATTSON_READY: int = 0x5B
const GAME_CLEAR: int = 0x864
const READY: String = "ready" # Beside the registered ids in [member Gen3EventData.registered_trainers]: `trainerRematches` by row,
const WALKED: String = "steps" # and `trainerRematchStepCounter`.

var engine: StringName
var teams: int = TEAMS
var _data: GameData
var _events: Gen3EventData
var _table := PackedByteArray()


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events = events
	engine = Gen3FieldInput.ENGINES[data.id]
	_table = data.gen3_assets(&"match_call").bytes("rematches")


func bind(_avatar: Gen3PlayerAvatar) -> void: # The player on the map now loaded.
	pass


func size() -> int:
	return _table.size() / ROW


func team(row: int, index: int) -> int: # A trainer id, 0 past the last.
	return _table.decode_u16(row * ROW + index * 2) if row >= 0 and row < size() and index < teams else 0


func map_of(row: int) -> Array[int]:
	return [_table.decode_u16(row * ROW + teams * 2), _table.decode_u16(row * ROW + teams * 2 + 2)]


func section_of(row: int) -> int:
	var map: Array[int] = map_of(row)
	return int(_data.world_map_header(map[0], map[1]).get("region_map_section", 0))


func row_of(trainer: int, any_team: bool = false) -> int: # `FirstBattleTrainerIdToRematchTableId`, or with [param any_team] `TrainerIdToRematchTableId`.
	for row: int in size() if trainer != 0 else 0:
		for index: int in teams if any_team else 1:
			if team(row, index) == trainer:
				return row
	return NOBODY


func beaten(trainer: int) -> bool:
	return _events.flag_get(Gen3TrainerBattle.TRAINER_FLAGS_START + trainer)


func won(row: int) -> int: # `CountBattledRematchTeams`: the teams beaten in a row, the first battle's among them.
	var count: int = 0
	while count < TEAMS and team(row, count) != 0 and beaten(team(row, count)):
		count += 1
	return count


func badges() -> int:
	return range(BADGES).filter(func(index: int) -> bool: return _events.flag_get(Gen3MapSpecials.FIRST_BADGE[engine] + index)).size()


func wants(row: int) -> int: # The team that asks for a battle, 0 while none does.
	return int((_events.registered_trainers.get(READY, {}) as Dictionary).get(row, 0))


func _want(row: int, index: int) -> void:
	var ready: Dictionary = _events.registered_trainers.get_or_add(READY, {})
	if index == 0:
		ready.erase(row)
	else:
		ready[row] = index


func ask(row: int) -> void: # `UpdateRematchIfDefeated`: with the first team not beaten yet, the last one for ever.
	if beaten(team(row, 0)):
		_want(row, won(row))


func registered(row: int) -> bool: # Ruby's Trainer's Eyes knows whoever was beaten.
	return beaten(team(row, 0)) if engine == &"ruby" else _events.registered_trainers.has(team(row, 0))


func register(trainer: int) -> void: # `RegisterTrainerInMatchCall`, after any won battle.
	if engine == &"emerald" and _events.flag_get(HAS_MATCH_CALL) and row_of(trainer) != NOBODY:
		_events.registered_trainers[trainer] = true


func finished(trainer: int) -> void: # `HandleRematchVarsOnBattleEnd`: whichever team was fought, its trainer is content.
	var row: int = row_of(trainer, true)
	if row != NOBODY:
		_want(row, 0)


func fought(_trainer: int, _selected: int) -> void: # After any trainer battle, won or lost, with the object slot spoken to.
	pass


func should_try(trainer: int) -> bool: # `ShouldTryRematchBattle`.
	var row: int = row_of(trainer)
	return row != NOBODY and (wants(row) != 0 or beaten(team(row, 1)))


func is_ready(trainer: int) -> bool: # `IsTrainerReadyForRematch`.
	var row: int = row_of(trainer, true)
	return row != NOBODY and wants(row) != 0


func opponent(trainer: int) -> int: # `GetRematchTrainerId`: the first team not beaten yet, else the last; 0 for a trainer who never asks.
	var row: int = row_of(trainer)
	for index: int in range(1, TEAMS) if row != NOBODY else []:
		if team(row, index) == 0:
			return team(row, index - 1)
		if not beaten(team(row, index)):
			return team(row, index)
	return team(row, TEAMS - 1)


func last_beaten(trainer: int) -> int: # `GetLastBeatenRematchTrainerId`.
	var row: int = row_of(trainer)
	return team(row, maxi(won(row), 1) - 1)


func step(_forced: bool = false) -> bool: # `IncrementRematchStepCounter`; true when the step starts a script of the rematches' own.
	if badges() >= BADGES_NEEDED:
		_events.registered_trainers[WALKED] = mini(int(_events.registered_trainers.get(WALKED, 0)) + 1, STEPS)
	return false


func entered(map: Array) -> void: # `TryUpdateRandomTrainerRematches`, on every map loaded or walked onto.
	if badges() < BADGES_NEEDED or int(_events.registered_trainers.get(WALKED, 0)) < STEPS:
		return
	var anybody: bool = false
	for row: int in _on(map):
		if _forbidden(row):
			continue
		if wants(row) == 0 and registered(row) and _events.random.next() % 100 <= CHANCE:
			ask(row)
		anybody = anybody or wants(row) != 0
	if anybody:
		_events.registered_trainers[WALKED] = 0


func _on(map: Array) -> Array:
	return range(size()).filter(func(row: int) -> bool: return map_of(row) == map)


func _forbidden(row: int) -> bool: # `IsRematchForbidden`, and the leaders, whom only [method update_leaders] stirs.
	if engine == &"ruby" or row < SPECIAL_ROW:
		return false
	return row > SPECIAL_ROW or not _events.flag_get(WALLY_BEATEN)


func anybody_waiting(map: Array) -> bool: # The PokéNav's lamp: Ruby asks about the map, Emerald about its section and who is registered.
	if engine == &"ruby":
		return _on(map).any(func(row: int) -> bool: return wants(row) != 0)
	var here: int = int(_data.world_map_header(map[0], map[1]).get("region_map_section", 0))
	return range(size()).any(func(row: int) -> bool: return wants(row) != 0 and registered(row) and section_of(row) == here)


func update_leaders() -> void: # `UpdateGymLeaderRematch`, every 60th wild and 20th trainer battle: one of those with the fewest teams beaten.
	if engine != &"emerald" or not _events.flag_get(GAME_CLEAR) or _events.random.next() % 100 > CHANCE:
		return
	var open: bool = _events.flag_get(WATTSON_READY)
	var idle: Array = LEADER_ROWS.filter(func(row: int) -> bool: return wants(row) == 0 and (open or row != WATTSON_ROW))
	var fewest: int = idle.map(won).reduce(func(least: int, count: int) -> int: return mini(least, count), TEAMS)
	var chosen: Array = idle.filter(func(row: int) -> bool: return won(row) == fewest)
	if not chosen.is_empty() and fewest <= (TEAMS if open else 1):
		_want(chosen[_events.random.next() % chosen.size()], fewest)
