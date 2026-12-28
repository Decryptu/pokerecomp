class_name Gen5FieldEncounters
extends RefCounted
## When somebody comes out of the grass, the water or a cave (`encounter.c`): the chance climbs with each step.

enum How { WALKING, PHENOMENON, SWEET_SCENT }
enum Ground { ANY = 0, GRASS = 5, WATER = 6 }

const PACES: Array[Vector4i] = [ ## By a table's own rate, less one: how much it climbs, after how many steps, to what, and the first steps that are safe.
	Vector4i(3, 1, 13, 2), Vector4i(3, 1, 19, 2), Vector4i(2, 3, 13, 3), Vector4i(2, 2, 19, 2), Vector4i(5, 1, 31, 2), Vector4i(5, 1, 31, 2),
	Vector4i(2, 18, 7, 8), Vector4i(2, 9, 7, 4), Vector4i(2, 3, 13, 3), Vector4i(1, 12, 7, 3), Vector4i(1, 9, 7, 3), Vector4i(2, 3, 13, 3),
]
const PACE_AT: int = 7
const VERY_TALL_MORE: int = 10 ## In Black and White, whose chance is the table's own from the second step on.
const CONTEST_ZONES: Array[int] = [255, 317, 321, 324, 370, 423]
const SOUND_REPEL: StringName = &"SEQ_SE_SYS_92"
const N_FLAG: int = 0x98A
const N_CHANCES: Array[Vector2i] = [Vector2i(0, 40), Vector2i(5, 20), Vector2i(11, 10), Vector2i(99, 5)] ## Up to how many caught.

var table := PackedByteArray()
var phenomenon: Gen5Phenomenon
var in_sight := Callable() ## `(Vector2i) -> Dictionary`: who of a mod's wild Pokémon stands there, instead of whoever hides in the grass.
var fishing: Gen5FieldFishing
var _field: Gen5Field
var _terrains: Dictionary[int, int] = {}
var _square: int = Gen5FieldTiles.NONE ## The last one stood on.
var _steps: int = 0
var _since: int = 0
var _rate: int = 1
var _begun: bool = false
var _walked: int = 0 ## Since the last battle, in Black and White,
var _from := Vector3i.ZERO ## and where that was.


func _init(field: Gen5Field) -> void:
	_field = field
	phenomenon = Gen5Phenomenon.new(field)
	fishing = Gen5FieldFishing.new(field)
	var pairs: PackedByteArray = Gen5Tables.of(field.files, &"square_terrains")
	for at: int in range(0, pairs.size(), 2):
		_terrains[pairs[at]] = pairs[at + 1]


func enter_zone() -> void:
	table = Gen5EncounterTables.table(_field.data, _field.zone, _field.season())
	phenomenon.leave()
	_start_again(_field.player.body.under)


func rate_of(kind: Gen5Wild.Kind) -> int:
	return table[kind] if kind < table.size() else 0


func pace() -> int:
	return table[PACE_AT] if not table.is_empty() and table[PACE_AT] < Gen5Phenomenon.PACES.size() else 0


func terrain_of(square: int) -> int: ## The ground of a battle fought there.
	return _terrains.get(Gen5FieldTiles.kind(square), Ground.ANY)


func kind_at(square: int, how: How = How.WALKING) -> int: ## `FieldEncounter_DecideTypeByTerrain`, -1 for nobody.
	if Gen5FieldTiles.kind(square) in [Gen5FieldTiles.NONE, Gen5FieldTiles.NOWHERE & 0xFFFF]:
		return -1
	if how != How.PHENOMENON and not Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WILD):
		return -1
	if Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WATER):
		return Gen5Wild.Kind.SURF_RARE if how == How.PHENOMENON else Gen5Wild.Kind.SURF
	if how == How.PHENOMENON:
		return Gen5Wild.Kind.SHAKING
	return Gen5Wild.Kind.DARK if Gen5FieldTiles.for_two(square) else Gen5Wild.Kind.GRASS


func _start_again(square: int) -> void:
	_square = square
	_steps = 0
	_since = 0
	_rate = 1
	_begun = false


func pass_step(moved: bool) -> void: ## `EncounterSystem_Update`: the player came to a square, or turned.
	if table.is_empty():
		return
	var square: int = _field.player.body.under
	_changed_ground(square)
	if _begun:
		_climb(square)
	elif moved:
		_climb(square)
		_begun = true


func _changed_ground(square: int) -> void:
	var wild: bool = Gen5FieldTiles.has(square, Gen5FieldTiles.Flag.WILD)
	if wild != Gen5FieldTiles.has(_square, Gen5FieldTiles.Flag.WILD) or wild and terrain_of(square) != terrain_of(_square):
		_start_again(square)
	else:
		_square = square


func _pace_at(kind: int) -> Vector4i:
	var index: int = rate_of(kind) - 1
	return PACES[index if index >= 0 and index < PACES.size() else 0]


func _climb(square: int) -> void:
	var kind: int = kind_at(square)
	if kind < 0:
		return
	var how: Vector4i = _pace_at(kind)
	_steps += 1
	if _steps <= how.w:
		return
	_since += int(_begun)
	if _since >= how.y:
		_since = 0
		_rate = mini(_rate + how.x, how.z)


func _count_step() -> void: ## `FIELD_ENCOUNT_UpdateStepWork`
	_walked += int(_walked > 0 or _field.player.body.grid() != _from)


func _comes(wild: Gen5Wild) -> bool: ## `EncounterSystem_CheckRNGEncounter`, or `FIELD_ENCOUNT_CheckEncountRoll`.
	if _field.family == Gen5Layout.SECOND:
		return _steps > _pace_at(wild.kind).w and _field.below(100) <= wild.rate(_rate)
	var base: int = rate_of(wild.kind) + (VERY_TALL_MORE if Gen5FieldTiles.VERY_TALL.has(Gen5FieldTiles.kind(_field.player.body.under)) else 0)
	return _walked > 0 and _field.below(100) <= (1 if _walked == 1 else wild.rate(base))


func meet(how: How = How.WALKING) -> bool: ## `EventWildBattleCall_CreateRandom`: whether a battle begins.
	if how == How.WALKING:
		_count_step()
	if how == How.WALKING and in_sight.is_valid() and not _field.pair.together() and not _field.player.body.rail:
		var there: Dictionary = in_sight.call(Vector2i(_field.player.body.tile.x, _field.player.body.tile.z))
		if not there.is_empty():
			fight(there)
		return not there.is_empty()
	var kind: int = kind_at(_field.player.body.under, how)
	if kind < 0 or rate_of(kind) == 0:
		return false
	var wild := Gen5Wild.new(_field, table, kind, how != How.WALKING)
	if how == How.WALKING and not _comes(wild):
		return false
	var setup: Dictionary = {} if how == How.PHENOMENON else _guest(wild)
	if setup.is_empty():
		setup = setup_of(wild)
	if setup.is_empty():
		return false
	setup["phenomenon"] = how == How.PHENOMENON
	_start_again(_field.player.body.under)
	_walked = 0
	_from = _field.player.body.grid()
	fight(setup)
	return true


func setup_of(wild: Gen5Wild) -> Dictionary:
	var mons: Array[Dictionary] = wild.draw()
	if mons.is_empty() or mons.size() < 2 and _field.pair.together():
		return {}
	return {"wild": mons, "mod_tag": wild.tag, "method": wild.method(), "double": mons.size() > 1, "ally": _field.pair.trainer(), "dark_grass": wild.kind == Gen5Wild.Kind.DARK}


func _guest(wild: Gen5Wild) -> Dictionary: ## One who roams, or one of N's old friends.
	var roaming: Dictionary = _field.roamers.met(wild)
	if not roaming.is_empty():
		return {"wild": [roaming.mon], "roaming": roaming.number}
	var which: int = _friend_of_n(wild)
	if which < 0:
		return {}
	var rows: PackedByteArray = Gen5Tables.of(_field.files, &"n_mons").slice(which * 8, which * 8 + 8)
	return {"wild": [Gen5Mon.of_n(_field.data, rows.decode_u16(2), rows[4], rows[5], rows[6], rows[7], _field.state.random)], "friend": which}


func _friend_of_n(wild: Gen5Wild) -> int: ## `FieldEncounter_RndCheckNPokemon`
	if _field.family != Gen5Layout.SECOND or not _field.state.flag(N_FLAG):
		return -1
	var caught: Array = _field.memory.get("n_caught", [])
	var chance: int = N_CHANCES[N_CHANCES.find_custom(func(row: Vector2i) -> bool: return caught.size() <= row.x)].y
	if _field.below(100) >= chance:
		return -1
	var rows: PackedByteArray = Gen5Tables.of(_field.files, &"n_mons")
	var here: Array[int] = []
	for index: int in rows.size() / 8:
		var where: int = rows.decode_u16(index * 8)
		var past: int = _field.zone - (where & 0x3FFF)
		if not (index in caught or float(index) in caught) and past >= 0 and past < where >> 14 and wild.meets(rows[index * 8 + 4]):
			here.append(index)
	return here[_field.below(here.size())] if not here.is_empty() else -1


func fight(setup: Dictionary) -> void:
	_field.run_task(meet_one.bind(setup))


func meet_one(setup: Dictionary) -> void: ## A task of the field.
	setup["kind"] = Gen5FieldBattles.Kind.WILD
	setup.merge(Gen5BattleEntry.wild(_field, setup))
	setup.get_or_add("terrain", terrain_of(_field.player.body.under))
	_field.battles.fight(setup)
	while _field.battles.busy():
		await _field.passed
	if setup.has("friend") and _field.battles.wild_result() == Gen5FieldBattles.Told.CAUGHT:
		_field.memory.get_or_add("n_caught", []).append(setup.friend)
	if not _field.battles.won():
		await _field.story.black_out()
		return
	_field.battles.come_back()
	while _field.fading():
		await _field.ticked


func phenomenon_item() -> int:
	return phenomenon.item


func any_fished() -> int: ## One of those that bite in the zones of a contest, this season.
	var found: Dictionary[int, bool] = {}
	for zone: int in CONTEST_ZONES:
		var there: PackedByteArray = Gen5EncounterTables.table(_field.data, zone, _field.season())
		for kind: int in [Gen5Wild.Kind.FISHING, Gen5Wild.Kind.FISHING_RARE]:
			for slot: int in 5 if not there.is_empty() and there[kind] != 0 else 0:
				found[there.decode_u16(Gen5Wild.SLOTS_AT + (Gen5Wild.FIRST_SLOTS[kind] + slot) * Gen5Wild.ROW) & 0x7FF] = true
	return found.keys()[_field.below(found.size())] if not found.is_empty() else 0


func has_repel() -> bool:
	return Gen4Bag.count(_field.data, _field.state, int(_field.memory.get("repel_item", 0))) > 0


func use_repel_again() -> int:
	var item: int = int(_field.memory.get("repel_item", 0))
	if not Gen4Bag.remove(_field.data, _field.state, item):
		return 0
	_field.memory["repel"] = int(_field.data.item(item)["hold_effect_parameter"])
	_field.sound(SOUND_REPEL)
	return item
