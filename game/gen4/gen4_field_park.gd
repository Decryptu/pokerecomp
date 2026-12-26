class_name Gen4FieldPark
extends RefCounted

## Pal Park's Catching Show (`catching_show.c`): the six Pokémon that came over from the Game Boy Advance's games,
## `extra.migrants`, wait in the park's grass and water, and are worth points for what they are, how fast they
## are caught and in which order. `park` in the field's memory has `{caught, steps, since, time}`: the slots in
## the order they were caught, the steps to the next draw, and the seconds played as it began.

const MONS: int = 6
const DONE_SCRIPT: int = 3
const SCORE: int = 17 ## `TRAINER_SCORE_EVENT_FINISHED_CATCHING_SHOW`
const PLACE: int = 55 ## The name of the park among the places of Pokémon.
const MOST_SECONDS: int = 1000
const SECOND_POINTS: int = 2
const NOBODY: int = 20 ## The weight of nobody.
const NEW_TYPE: int = 50
const OTHER_TYPE: int = 200 ## For each one that shares no type with the last.
const ROW: int = 6
const MIDDLE: int = 32 ## Squares to either side of it are other areas.
const WATER: int = 5 ## The first area of water; those of grass begin at 1.
enum Row { LAND, WATER, POINTS, RARITY }
enum Act { START, END, ENTER } ## HeartGold sets the flag as the park is entered, before the countdown.
enum Points { CATCHING, TIME, TYPES, ALL }

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func on() -> bool:
	return _field.state.flag(Gen4FieldFlags.PARKS[_field.family])


func act(what: Act) -> void: ## `SetClearInCatchingShowFlag`
	if what != Act.START or not _field.is_heartgold():
		_field.state.set_flag(Gen4FieldFlags.PARKS[_field.family], what != Act.END)
	if what != Act.END:
		_field.memory["park"] = {"caught": [], "steps": _new_steps(), "since": _field.state.play_seconds, "time": 0}
		_field.memory["park_balls"] = MONS
		return
	var show: Dictionary = _show()
	show["time"] = maxi(MOST_SECONDS - (_field.state.play_seconds - int(show.get("since", 0))), 0) * SECOND_POINTS
	Gen4FieldRecords.score(_field.state, _field.family, SCORE)


func _show() -> Dictionary:
	return _field.memory.get_or_add("park", {"caught": [], "steps": 1, "since": 0, "time": 0})


func _new_steps() -> int:
	return _field.below(10) + 5


func migrants() -> Array:
	return _field.state.extra.get("migrants", [])


func on_step() -> bool: ## `CatchingShow_CheckWildEncounter`
	var show: Dictionary = _show()
	show["steps"] = int(show["steps"]) - 1
	if int(show["steps"]) != 0:
		return false
	show["steps"] = _new_steps()
	var slot: int = _drawn()
	if slot >= 0:
		_field.run_task(_meet.bind(slot))
	return slot >= 0


func area_here() -> int: ## 0 where nobody can be.
	var body: Gen4Object = _field.player.body
	var quarter: int = int(body.tile.x >= MIDDLE) + int(body.tile.z >= MIDDLE) * 2
	if body.under == Gen4FieldTiles.TALL_GRASS:
		return 1 + quarter
	return WATER + quarter if _field.ground.tiles.surfable(body.under) else 0


func _drawn() -> int: ## Among those of this area that are still free, by how rare they are; -1 for nobody.
	var area: int = area_here()
	var caught: Array = _show()["caught"]
	var here: Array = range(migrants().size()).filter(func(slot: int) -> bool: return slot not in caught and area_of(slot) == area) if area != 0 else []
	if here.is_empty():
		return -1
	var roll: int = _field.below(here.reduce(func(sum: int, slot: int) -> int: return sum + _worth(slot, Row.RARITY), NOBODY)) - NOBODY
	for slot: int in here if roll >= 0 else []:
		roll -= _worth(slot, Row.RARITY)
		if roll < 0:
			return slot
	return -1


func area_of(slot: int) -> int:
	var land: int = _worth(slot, Row.LAND)
	return land if land != 0 else WATER - 1 + _worth(slot, Row.WATER)


func _worth(slot: int, what: Row) -> int:
	return _field.files.member(&"ppark", 0)[(int(migrants()[slot]["species"]) - 1) * ROW + what]


func _meet(slot: int) -> void: ## `FieldTask_PalParkEncounter`: what the battle does to it is forgotten.
	var battles: Gen4FieldBattles = _field.battles
	await battles.fight(Gen4BattleSetup.wild(battles.own({"method": &"park", "safari_balls": int(_field.memory["park_balls"])}), (migrants()[slot] as Dictionary).duplicate(true), &"pal_park"))
	if battles.outcome() != Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON:
		return
	var caught: Array = _show()["caught"]
	caught.append(slot)
	if caught.size() == MONS:
		_field.run_script(DONE_SCRIPT)


func points(which: Points) -> int: ## `CalcCatchingShowPoints`
	match which:
		Points.CATCHING: return range(migrants().size()).reduce(func(sum: int, slot: int) -> int: return sum + _worth(slot, Row.POINTS), 0)
		Points.TIME: return int(_show()["time"])
		Points.TYPES: return _type_points()
	return points(Points.CATCHING) + points(Points.TIME) + points(Points.TYPES)


func _type_points() -> int:
	var out: int = 0
	var met: Dictionary = {}
	var before: Array = []
	for slot: int in _show()["caught"]:
		var types: Array = _field.data.species(int(migrants()[slot]["species"]))["types"]
		if not before.is_empty() and not types.any(before.has):
			out += OTHER_TYPE
		for type: int in types:
			met[type] = true
		before = types
	return out + met.size() * NEW_TYPE


func settle() -> void: ## `MoveCatchingShowMonsToPCBoxes`
	for mon: Dictionary in migrants():
		mon.merge({"met_location": PLACE, "met_level": int(mon["level"]), "met_date": _field.clock.date()}, true)
		_field.state.store(mon)
		_field.own(mon)
	_field.state.extra["migrants"] = []
