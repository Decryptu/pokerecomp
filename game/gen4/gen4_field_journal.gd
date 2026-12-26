class_name Gen4FieldJournal
extends RefCounted

## What walking, shopping and fighting write into the Journal of Diamond, Pearl and Platinum
## (`field_map_change_flags.c`, `encounter.c`, `shop_menu.c`).

const Place = Gen4Journal.Place
const HOUSE: int = 414 ## `MAP_HEADER_TWINLEAF_TOWN_PLAYER_HOUSE_1F`
const LAB: int = 422
const GYMS: Array[Vector3i] = [ ## `sGymsInfo`: a leader, their Gym's map and its badge.
	Vector3i(246, 47, 0), Vector3i(315, 67, 1), Vector3i(316, 122, 3), Vector3i(317, 133, 2), Vector3i(318, 88, 4), Vector3i(319, 167, 6), Vector3i(250, 35, 5), Vector3i(320, 154, 7),
]
const ELITE: Array[int] = [261, 262, 263, 264, 866, 867, 868, 869]
const CHAMPIONS: Array[int] = [267, 870]
const BUILDINGS: Array[int] = [ ## `sMapsInfo`: the names of those worth a line.
	90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 71, 103, 64, 104, 105, 80, 106, 107, 108, 109, 110, 47, 49, 70,
]
const STORE: int = 101 ## The name of Veilstone's, which has clerks of its own.
const OTHER_SHOPS: Array[int] = [81, 446] ## Eterna's herbs, and the house in Celestic Town.
const DEFEATS: int = 5 ## On one map before a line is written.
const APART: int = 0x284 ## Battles that leave no trace: `BATTLE_TYPE_LINK`, `BATTLE_TYPE_FRONTIER` and `BATTLE_TYPE_PAL_PARK`.
const WILD: Array[StringName] = [&"wild", &"roamer", &"wild_with_partner", &"safari"]
const EVENTS: Array[int] = [ ## Those a script can write.
	Place.GAME_CORNER, Place.SAFARI, Place.ITEM, Place.CUT, Place.SURF, Place.STRENGTH, Place.DEFOG, Place.ROCK_SMASH, Place.WATERFALL, Place.ROCK_CLIMB,
	Place.TOWER, Place.FACTORY, Place.CASTLE, Place.HALL, Place.ARCADE,
]

var _field: Gen4Field
var _defeated: int = 0


func _init(field: Gen4Field) -> void:
	_field = field


func open_day(map: int) -> void:
	Gen4Journal.new(_field.state).open_day(Gen4Journal.today(_field.clock.now.call()), map)


func note(kind: Place, about: int = 0, trainer: int = 0) -> void:
	Gen4Journal.note(_field.state, kind, about, trainer)


func arrive(warped: bool) -> void: ## On another map, before it counts as one the player has been to.
	_defeated = 0
	var spawn: int = _field.places.fly_spawn(_field.map)
	var before: int = int(_field.places.recall("previous").get("map", _field.map))
	if spawn != 0 and not _field.places.visited(spawn):
		note(Place.ARRIVED, _field.map)
	elif warped and before != _field.map:
		_pass(before, _field.header_of(before), _field.header)


func _pass(from: int, was: Dictionary, now: Dictionary) -> void: ## `JournalEntry_CreateAndSaveEventMapTransition`
	var label: int = int(was.get("label", 0))
	if Gen4FieldWarps.is_outdoors(was) and Gen4FieldWarps.is_building(now):
		for gym: int in GYMS.size():
			if GYMS[gym].y == _field.map and _field.state.badges >> GYMS[gym].z & 1 == 0:
				note(Place.TOO_TOUGH, gym)
	elif not Gen4FieldWarps.is_outdoors(now):
		return
	elif Gen4FieldWarps.is_cave(was):
		note(Place.LEFT_CAVE, label)
	elif from == HOUSE:
		note(Place.RESTED)
	elif from == LAB:
		note(Place.LEFT_LAB)
	elif Gen4FieldWarps.is_building(was) and label in BUILDINGS:
		note(Place.LEFT_BUILDING, label)


func shopped(kind: Gen4MartGoods.Kind, bought: int, sold: int) -> void: ## Each 0, 1 or 2 for more.
	if kind != Gen4MartGoods.Kind.ITEMS or _field.header.label == STORE or _field.map in OTHER_SHOPS:
		return
	if bought > 0 and sold > 0:
		note(Place.TRADED)
	elif bought > 0:
		note(Place.BOUGHT_MUCH if bought > 1 else Place.BOUGHT)
	elif sold > 0:
		note(Place.SOLD_MUCH if sold > 1 else Place.SOLD)


func fought(setup: Dictionary, results: Dictionary) -> void: ## `UpdateJournal`
	var won: bool = _field.battles.outcome() == Gen4BattleIds.BATTLE_RESULT_WIN
	var type: int = int(setup.type)
	if type & APART != 0:
		return
	if WILD.any(func(kind: StringName) -> bool: return Gen4BattleSetup.TYPE[kind] == type):
		var caught: Dictionary = results.get("caught", {})
		_defeated += int(won)
		if not caught.is_empty():
			_meet(Gen4Journal.Fate.CAUGHT, caught, setup)
		elif won and _defeated >= DEFEATS:
			_meet(Gen4Journal.Fate.DEFEATED, setup.enemy[0], setup)
	elif won and type & Gen4BattleSetup.TYPE[&"trainer"] != 0:
		_beat(int(setup.trainer_a))


func _meet(fate: Gen4Journal.Fate, mon: Dictionary, setup: Dictionary) -> void:
	Gen4Journal.meet(_field.state, fate, int(mon.species), Gen4Mon.gender(_field.data, mon), int(setup.time))


func _beat(trainer: int) -> void: ## `JournalEntry_CreateAndSaveEventTrainer`
	for gym: int in GYMS.size():
		if GYMS[gym].x == trainer:
			note(Place.BEAT_LEADER, gym, trainer)
			return
	if trainer in ELITE:
		note(Place.BEAT_ELITE, 0, trainer)
	elif trainer in CHAMPIONS:
		note(Place.BEAT_CHAMPION, 0, trainer)
	else:
		Gen4Journal.battle(_field.state, _field.map, trainer)
