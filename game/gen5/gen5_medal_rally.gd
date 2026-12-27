class_name Gen5MedalRally
extends RefCounted
## What Mr. Medal looks for as he enters a Pokémon Center of Black 2 and White 2 (`PokemonCenter_CheckMedals`): the journey's
## records, what the player owns and where they have been, medal by medal, and the medals one hears of on the way.

enum Has { SIGNS = 10007, TYPES = 10009, BOXED = 10028, CAUGHT_IN_A_DAY, BOULDERS = 10031, PASSERSBY, GROTTOES, OF_N, SHINY, POKERUS, TRAINS = 10038,
	BRIDGES = 10044, TOWNS, FIRST_KIND, LINK_BATTLES, SINGLE, DOUBLE, MULTI, EXPERIENCE_IN_A_DAY, SECOND_KIND = 10070, LINK_TRADES, PROPS = 10073, FRIENDS,
	MEMORIES = 10100, THIRD_KIND, FOURTH_KIND = 10120 }
enum Kind { ALONE, RANKED, HEARD_BY_RANK }

const FIRST: int = 10000 ## Below it, what a medal asks for is a record.
const CHECK: int = 4
const RANK: int = 11
const RANKS: int = 6
const TYPES: Array[int] = [0, 9, 10, 12, 11, 14, 1, 3, 4, 2, 13, 6, 5, 7, 15, 16, 8] ## By the medals' order.
const SPECIES_ROW: int = 8 ## `{species, types, counted}`
const LISTS: Dictionary[Has, Vector2i] = { ## Flags in the table, and how many. Memories are variables.
	Has.BRIDGES: Vector2i(0, 3), Has.MEMORIES: Vector2i(3, 8), Has.TRAINS: Vector2i(11, 10), Has.SIGNS: Vector2i(38, 18), Has.GROTTOES: Vector2i(56, 20),
	Has.TOWNS: Vector2i(76, 24),
}
const HEARD_OF := Vector2i(21, 17) ## `{medal, flag}`, there too.
const SUMS: Dictionary[Has, Array] = { ## Of records.
	Has.LINK_BATTLES: [0x0D, 0x11, 0x25], Has.LINK_TRADES: [0x0C, 0x10, 0x24],
}
const DAYS: Dictionary[Has, Array] = {Has.CAUGHT_IN_A_DAY: [0x53, 0x54], Has.EXPERIENCE_IN_A_DAY: [0x1A, 0x1B]} ## The best day and today.
const KINDS: Array[Has] = [Has.FIRST_KIND, Has.SECOND_KIND, Has.THIRD_KIND, Has.FOURTH_KIND]

var _field: Gen5Field
var _state: Gen5State
var _defs: Array[PackedByteArray] = []
var _flags: PackedByteArray
var _own: Array = [] ## Every Pokémon of the player's that has hatched.


func _init(field: Gen5Field) -> void:
	_field = field
	_state = field.state
	for medal: int in field.files.count(&"medal_def"):
		_defs.append(field.files.member(&"medal_def", medal))
	_flags = Gen5Tables.of(field.files, &"medal_flags")


func check() -> void:
	_own = _everyone()
	for medal: int in _defs.size():
		if Gen5Medals.status(_state, medal) < Gen5Medals.Status.EARNED and _met(_defs[medal].decode_s32(CHECK), _defs[medal].decode_u32(0)):
			Gen5Medals.give(_state, medal)
	_hear_by_rank()
	for row: int in HEARD_OF.y:
		var pair: int = _word(HEARD_OF.x + row)
		if _state.flag(pair >> 16):
			Gen5Medals.discover(_state, pair & 0xFFFF)


func first_earned() -> int: ## Not handed over yet, or -1.
	for medal: int in _defs.size():
		if Gen5Medals.status(_state, medal) == Gen5Medals.Status.EARNED:
			return medal
	return -1


func hint_all(date: Array) -> void: ## Every medal heard of gets its hint.
	for medal: int in _defs.size():
		if Gen5Medals.status(_state, medal) == Gen5Medals.Status.HEARD:
			Gen5Medals.set_status(_state, medal, Gen5Medals.Status.HINTED, date)


func _met(what: int, least: int) -> bool:
	if what < FIRST:
		return Gen5Counts.of(_state, what) >= least
	if what >= Has.TYPES and what < Has.TYPES + TYPES.size():
		return _whole_type(TYPES[what - Has.TYPES])
	if LISTS.has(what):
		return _listed(what as Has) >= (least if what in [Has.SIGNS, Has.MEMORIES] else LISTS[what].y)
	match what:
		Has.OF_N:
			return _own.any(func(mon: Dictionary) -> bool: return mon.get("of_n", false))
		Has.SHINY:
			return _own.any(Gen4Mon.is_shiny)
		Has.POKERUS:
			return _own.any(func(mon: Dictionary) -> bool: return int(mon.get("pokerus", 0)) != 0)
		Has.PROPS:
			var musical := Gen5Musical.new(_field.files, _state)
			return range(Gen5Musical.PROPS).all(musical.has)
	var many: int = _amount(what)
	return many >= least if many >= 0 else false


func _amount(what: int) -> int: ## -1 for a medal that somebody else gives.
	if KINDS.has(what):
		return _obtained(KINDS.find(what))
	if SUMS.has(what) or DAYS.has(what):
		var records: Array = SUMS.get(what, DAYS.get(what)).map(func(id: int) -> int: return Gen5Counts.of(_state, id))
		return records.max() if DAYS.has(what) else records.reduce(func(sum: int, one: int) -> int: return sum + one)
	var streaks: Array = (_state.extra.get("subway", {}) as Dictionary).get("best", [])
	match what:
		Has.BOXED:
			return _boxed().size()
		Has.BOULDERS:
			return _field.crowd.fallen.size()
		Has.PASSERSBY:
			return int(_state.extra.get("passersby", 0))
		Has.SINGLE, Has.DOUBLE:
			return int(streaks[what - Has.SINGLE]) if streaks.size() > what - Has.SINGLE else 0
		Has.MULTI:
			return maxi(int(streaks[Gen5Subway.Line.MULTI]), int(streaks[Gen5Subway.Line.LINK_MULTI])) if streaks.size() > Gen5Subway.Line.LINK_MULTI else 0
	return -1


## Of the species that live in Unova: none of the type is missing.
func _whole_type(type: int) -> bool:
	var rows: PackedByteArray = _field.files.member(&"medal_type_species", 0)
	for at: int in range(0, rows.size(), SPECIES_ROW):
		if rows[at + 4] == 1 and type in [rows[at + 2], rows[at + 3]] and not _state.dex_caught.has(int(rows.decode_u16(at))):
			return false
	return true


func _listed(what: Has) -> int: ## How many of a list are done.
	var out: int = 0
	for index: int in LISTS[what].y:
		var id: int = _word(LISTS[what].x + index)
		out += int(_state.variable(id) == 1 if what == Has.MEMORIES else _state.flag(id))
	return out


func _obtained(kind: int) -> int:
	return range(_defs.size()).filter(func(medal: int) -> bool:
		var type: int = _defs[medal][Gen5Medals.TYPE]
		return Gen5Medals.status(_state, medal) == Gen5Medals.Status.OBTAINED and Gen5Medals.kind_of(type) == kind).size()


## Whoever has half the medals of a rank hears of those up to the next, and of all those up to the highest that they have.
func _hear_by_rank() -> void:
	var earned := PackedInt32Array()
	var total := PackedInt32Array()
	earned.resize(RANKS)
	total.resize(RANKS)
	var highest: int = -1
	for medal: int in _defs.size():
		var kind: int = _defs[medal][Gen5Medals.HINT]
		if kind == Kind.ALONE:
			continue
		var rank: int = _defs[medal][RANK]
		total[rank] += 1
		if Gen5Medals.status(_state, medal) >= Gen5Medals.Status.EARNED:
			earned[rank] += 1
			highest = maxi(highest, rank if kind == Kind.HEARD_BY_RANK else -1)
	for rank: int in range(RANKS - 1, -1, -1):
		if earned[rank] >= (total[rank] + 1) / 2:
			highest = maxi(highest, rank + 1)
			break
	for medal: int in _defs.size():
		if _defs[medal][Gen5Medals.HINT] == Kind.HEARD_BY_RANK and _defs[medal][RANK] <= highest:
			Gen5Medals.discover(_state, medal)


func _word(index: int) -> int:
	return _flags.decode_u32(index * 4)


func _boxed() -> Array:
	var out: Array = []
	for box: Array in _state.boxes:
		out.append_array(box.filter(func(mon: Dictionary) -> bool: return not mon.is_empty()))
	return out


func _everyone() -> Array:
	var all: Array = _boxed() + _state.party + _state.extra.get("battle_box", []) + _field.daycare.record.mons
	return all.filter(func(mon: Dictionary) -> bool: return not mon.is_empty() and not mon.egg)
