class_name Gen5FieldRoamers
extends RefCounted
## Thundurus and Tornadus, who wander over Black and White's routes and bring their storms along (`move_pokemon.c`); a script wakes each of them once.

enum Mood { ASLEEP, AWAKE, BEATEN, CAUGHT }

const WHO: Array[int] = [642, 641]
const LEVEL: int = 40
const ROUTES: Array[int] = [319, 321, 326, 329, 331, 337, 345, 348, 355, 365, 368, 370, 374, 378, 383, 387]
const NOWHERE: int = 16 ## Past [constant ROUTES].
const HAUNTS: Array[Array] = [[0, 1, 15], [2, 3, 14], [4, 5, 6], [7, 8, 9], [10, 11, 12, 13]] ## By part of the day.
const FIRST_SEEN: int = 5 ## The route that they start out from.
const VANISHES: int = 20 ## In a hundred,
const STIRRED: int = 30 ## and after a battle with somebody else.
const MEETING: int = 0x80 ## One time in two, as [method Gen2ModHost.roam_encounter_chance] counts.

var memory: Dictionary ## A number to `{mood, at, species, level, ivs, personality, nature, hp, status}`.
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field
	memory = field.memory.get_or_add("roamers", {})


static func own(data: GameData) -> Array: ## The cartridge's, for [method GameData.world_roaming_mons].
	return WHO.map(func(species: int) -> Dictionary: return {"species": species, "level": LEVEL}) if Gen5Layout.family(data.id) == Gen5Layout.FIRST else []


func slots() -> int: ## How many may wander.
	return WHO.size() if _field.family == Gen5Layout.FIRST else 0


func mood(which: int) -> Mood:
	return int((memory.get(str(which), {}) as Dictionary).get("mood", Mood.ASLEEP)) as Mood


func wake(which: int) -> void:
	if which < WHO.size() and mood(which) != Mood.AWAKE:
		_send_out(which)


func return_beaten() -> void: ## After the League.
	for which: int in WHO.size():
		if mood(which) == Mood.BEATEN:
			_send_out(which)


func _send_out(which: int) -> void:
	var who: Dictionary = _field.data.world_roaming_mons()[which] if _field.family == Gen5Layout.FIRST else {"species": WHO[which], "level": LEVEL}
	_field.dex.meet(release(which, who["species"], who["level"]))


func release(which: int, species: int, level: int) -> Dictionary: ## `MOVE_POKEMON_SpawnEntry`
	var mon: Dictionary = Gen5Mon.create(_field.data, species, level, _field.state.random, {"ot_id": _field.state.trainer_id})
	memory[str(which)] = {
		"mood": Mood.AWAKE, "at": NOWHERE, "species": species, "level": level, "ivs": mon.ivs, "personality": mon.personality, "nature": mon.nature, "hp": mon.hp, "status": 0,
	}
	_move(which, FIRST_SEEN)
	return mon


func move() -> void: ## Whenever the player's zone changes.
	for which: int in WHO.size():
		if mood(which) == Mood.AWAKE:
			_move(which)


func _move(which: int, but: int = -1) -> void: ## `MOVE_POKEMON_MoveToNeighbor`
	var row: Dictionary = memory[str(which)]
	var here: int = int(row.at)
	if here != NOWHERE and _field.below(100) < VANISHES:
		row.at = NOWHERE
		return
	var next: Array = HAUNTS[_field.day_part()].filter(func(route: int) -> bool: return route != here and route != but)
	row.at = next[_field.below(next.size())]


func zone_of(which: int) -> int: ## -1 for one that is nowhere.
	return ROUTES[int(memory[str(which)].at)] if mood(which) == Mood.AWAKE and int(memory[str(which)].at) < NOWHERE else -1


func any_awake() -> bool:
	return range(WHO.size()).any(func(which: int) -> bool: return mood(which) == Mood.AWAKE)


func storm_in(zone: int) -> int: ## The weather of theirs, or -1.
	for which: int in WHO.size():
		if zone_of(which) == zone:
			return Gen5ZoneWeather.THUNDERSTORM + which
	return -1


func met(wild: Gen5Wild) -> Dictionary: ## `{mon, number}` of one that shows itself, or `{}`.
	var here: Array = range(WHO.size()).filter(func(which: int) -> bool: return zone_of(which) == _field.zone)
	if here.is_empty() or not wild.meets(LEVEL) or not _shows_itself():
		return {}
	var which: int = here[_field.below(here.size())]
	return {"mon": _mon(memory[str(which)], WHO[which]), "number": which}


func _shows_itself() -> bool:
	var chance: int = Gen2ModHost.roam_encounter_chance({"map_group": 0, "map_number": _field.zone, "roamers": abroad()}, MEETING)
	return _field.below(1000) >= 500 if chance == MEETING else _field.below(0x100) < chance


func abroad() -> Array: ## [method Gen2ModHost.roamers]' rows.
	return range(WHO.size()).filter(func(which: int) -> bool: return mood(which) == Mood.AWAKE).map(func(which: int) -> Dictionary:
		var row: Dictionary = memory[str(which)]
		return {"species": int(row.get("species", WHO[which])), "level": int(row.get("level", LEVEL)), "hp": int(row.hp), "map_group": 0, "map_number": zone_of(which)})


func _mon(row: Dictionary, first: int) -> Dictionary:
	var options: Dictionary = {"ivs": Array(row.ivs).map(func(iv: Variant) -> int: return int(iv)), "personality": int(row.personality), "nature": int(row.nature)}
	var out: Dictionary = Gen5Mon.create(_field.data, int(row.get("species", first)), int(row.get("level", LEVEL)), _field.state.random, options.merged({"ot_id": _field.state.trainer_id}))
	out.hp = int(row.hp)
	out.status = int(row.status)
	return out


func after_battle(setup: Dictionary, result: Gen5FieldBattles.Result) -> void: ## `MOVE_POKEMON_HandleBattleResult`, of one in the wild.
	if setup.get("double", false):
		return
	if not setup.has("roaming"):
		if _field.below(100) < STIRRED:
			move()
		return
	var row: Dictionary = memory[str(setup.roaming)]
	var foe: Dictionary = setup.wild[0]
	row.hp = int(foe.hp)
	row.status = int(foe.status)
	if result == Gen5FieldBattles.Result.CAUGHT:
		row.mood = Mood.CAUGHT
	elif result in [Gen5FieldBattles.Result.VICTORY, Gen5FieldBattles.Result.DRAW] and row.hp == 0:
		row.mood = Mood.BEATEN
	else:
		move()
