class_name Gen4FrontierArcade
extends Gen4FrontierTrio
## `battle_arcade.c`, `battle_arcade_helpers.c` and the rules of `applications/frontier/battle_arcade`: before each
## battle a roulette of sixteen squares stops at what changes it. `state.extra.frontier.arcade` is the round, its
## `party` the copies that fight, whole again after each battle but for what they hold.

enum Ask { SET_MODE = 2, SQUARE, STREAK, WON_ONE, RESET = 7, KEPT = 9, KEEP, SCREEN, FREE_POINTS, NEXT = 14, HELD, EVENT, MODE, ROUND = 19, LOOKS, LOST, WON,
	BATTLE, SECOND, SWAP, SEVERAL = 28, ICONS = 31, NO_ICONS, ITEMS = 35, NO_ITEMS, WHOSE = 38, SHOW_OWN = 41, SHOW_FOE, DIM_ROOM, DIM_PERSON, POINTS, NO_SCREEN, SAFE, KIND,
	HEARD_DAHLIA = 51 } ## `BA_FUNC_*`
enum Stat { BEST, LATEST }
enum Event { LOWER_HP, POISON, PARALYSIS, BURN, SLEEP, FREEZE, BERRY, ITEM, LEVEL, OWN, SUN = 18, RAIN, SAND, HAIL, FOG, TRICK_ROOM, FASTER, SLOWER, RANDOM, SWAP,
	POINT, NO_BATTLE, NOTHING, POINTS, NONE } ## `ARCADE_EFFECT_*`: the first [constant Event.OWN] befall the trainer's Pokémon, as many more the challenger's.

const FIRST_STAT: int = 94
const DAHLIA: Dictionary[int, int] = {21: 311, 49: 312} ## By the battle of a single streak.
const POINTS: Array[int] = [0, 2, 2, 2, 2, 4, 4, 5, 6]
const PLACE: int = 20 ## `BACKGROUND_BATTLE_ARCADE` and `TERRAIN_BATTLE_ARCADE`.
const WEATHERS: Dictionary[StringName, Array] = {&"platinum": [1001, 2, 10, 5, 14, 1002], &"heartgold": [1001, 1, 7, 4, 9, 1002]} ## From [constant Event.SUN] on, as the field numbers them.
const CONDITIONS: Dictionary[int, Array] = { ## A status, then the types and the abilities that are safe from it.
	Event.POISON: [Gen4BattleIds.MON_CONDITION_POISON, [Gen4BattleIds.TYPE_POISON, Gen4BattleIds.TYPE_STEEL], [Gen4BattleIds.ABILITY_IMMUNITY]],
	Event.PARALYSIS: [Gen4BattleIds.MON_CONDITION_PARALYSIS, [Gen4BattleIds.TYPE_GROUND], [Gen4BattleIds.ABILITY_LIMBER]],
	Event.BURN: [Gen4BattleIds.MON_CONDITION_BURN, [Gen4BattleIds.TYPE_FIRE], [Gen4BattleIds.ABILITY_WATER_VEIL]],
	Event.SLEEP: [0, [], [Gen4BattleIds.ABILITY_INSOMNIA, Gen4BattleIds.ABILITY_VITAL_SPIRIT]],
	Event.FREEZE: [Gen4BattleIds.MON_CONDITION_FREEZE, [Gen4BattleIds.TYPE_ICE], [Gen4BattleIds.ABILITY_MAGMA_ARMOR]],
}
const LEVELS: int = 3
const MOST_SPEED: int = 7
const SPEEDS: Dictionary[int, int] = {7: 5, 4: 4, 0: 3} ## From so many rounds on.
const SQUARES: int = 16
const PRIZES: Dictionary[int, Array] = { ## Where [code]arcade_prizes[/code] has the Berries and the items of the first three rounds, the next three and all others, and how many.
	Event.BERRY: [Vector2i(0, 8), Vector2i(138, 20), Vector2i(48, 10)], Event.ITEM: [Vector2i(68, 11), Vector2i(112, 13), Vector2i(90, 11)]}
const TIERS: int = 4 ## The board's table: the ratings that lead to a row of shares, which events a round's battles have, those shares, and which events a round has.
const BY_BATTLE: int = 4
const SHARES: int = 52
const BY_ROUND: int = 156
const RARE: Array[Event] = [Event.SWAP, Event.FASTER, Event.SLOWER, Event.RANDOM, Event.POINT, Event.NO_BATTLE, Event.POINTS] ## Those that not every battle has.
const BEFALLS: Array[int] = [Event.OWN, Event.SUN, Event.SWAP, Event.NONE] ## Where the trainer's, the challenger's, the battle's and the other events end.
const HEALTHY: Array[int] = [8, 6, 4, 0] ## A battle's rating by how many end it with a status, by how many fainted and by its turns.
const STANDING: Array[int] = [6, 4, 2, 0]
const QUICK: Array[Vector2i] = [Vector2i(3, 10), Vector2i(5, 6), Vector2i(7, 4), Vector2i(9, 2)]

var event: Event = Event.NONE
var number: int = 0 ## Drawn with the board, for whom or what its event picks.
var safe: bool = false ## None of them could suffer the event.
var rating: int = 0 ## Of the last battle since the round began or went on.
var heard: bool = false ## Dahlia has announced herself.
var _before: Array = [] ## The party's stats, which three more levels change for one battle.
var _fought: Array = [] ## The two parties of the battle.


func _init(data: GameData, state: Gen4State) -> void:
	super(data, state)
	_called = "arcade"
	_masters = DAHLIA
	_pay = POINTS
	_places = Vector2i(FIRST_STAT, Stat.size())
	run = memory.get(_called, {})


func load_round(resuming: bool) -> void:
	super(resuming)
	if not resuming:
		run["random"] = 0
		run["speed"] = SPEEDS[SPEEDS.keys().filter(func(from: int) -> bool: return int(run["round"]) >= from)[0]]


func draw_foes() -> void: ## They come without their items.
	super()
	for mon: Dictionary in foes[0]["party"]:
		mon["item"] = 0


func open_board() -> bool: ## `SetupBattleArcadeAppArgs`; whether the cursor leaps about, this once.
	safe = false
	_before = run["party"].map(func(mon: Dictionary) -> Array: return mon["stats"].duplicate())
	number = _draw()
	var random: bool = int(run["random"]) != 0
	run["random"] = 0
	return random


func first_square() -> int:
	return _draw() % SQUARES


static func befalls(which: int) -> int: ## `BattleArcade_GetCategoryFromEffect`
	return BEFALLS.find_custom(func(end: int) -> bool: return which < end)


func _table() -> PackedByteArray:
	return Gen4Tables.of(_files, &"arcade_board")


func _offered() -> Array[Array]: ## `GetAvailableEffects`, the events of each kind.
	var table: PackedByteArray = _table()
	var streak: int = int(run["streak"])
	var battle: int = ROUND - 1 if streak >= MOST_STREAK else streak % ROUND
	var out: Array[Array] = [[], [], [], []]
	for which: int in Event.NONE:
		var seldom: int = RARE.find(which)
		if table[BY_ROUND + which] >> mini(int(run["round"]), ROUND - 1) & 1 == 1 and (seldom < 0 or table[BY_BATTLE + seldom] >> battle & 1 == 1):
			out[befalls(which)].append(which)
	return out


func board() -> Array[int]: ## `AssignEffectsToGrid`
	var table: PackedByteArray = _table()
	var tier: int = 0
	while tier < TIERS and rating < table[tier]:
		tier += 1
	var offered: Array[Array] = _offered()
	var out: Array[int] = []
	for _square: int in SQUARES:
		var left: int = _draw() % 100
		var kind: int = 0
		while left >= table[SHARES + tier * offered.size() + kind]:
			left -= table[SHARES + tier * offered.size() + kind]
			kind += 1
		var drawn: int = _draw()
		if offered[kind].is_empty(): # Whose remainder by none is 0: the first of the next kind that has any.
			drawn = 0
			while offered[kind].is_empty():
				kind = (kind + 1) % offered.size()
		out.append(offered[kind][drawn % offered[kind].size()])
	return out


func apply() -> void: ## `BattleArcade_ApplyEffect`
	if befalls(event) < 2:
		_befall(event % Event.OWN, foes[0]["party"] if event < Event.OWN else run["party"])
	elif event == Event.FASTER or event == Event.SLOWER:
		run["speed"] = clampi(int(run["speed"]) + (1 if event == Event.FASTER else -1), 0, MOST_SPEED)
	elif event == Event.RANDOM:
		run["random"] = 1


func _befall(what: int, party: Array) -> void:
	if CONDITIONS.has(what):
		_strike(what, party)
		return
	var prize: int = _prize(what) if PRIZES.has(what) else 0
	for mon: Dictionary in party:
		if prize != 0:
			mon["item"] = prize
		elif what == Event.LOWER_HP:
			var most: int = Gen4Mon.max_hp(mon)
			mon["hp"] = most * 2 - int(most * 1.2)
		else:
			_raise(mon, LEVELS)


func _prize(what: int) -> int:
	var row: Vector2i = PRIZES[what][mini(int(run["round"]) / 3, 2)]
	return Gen4Tables.of(_files, &"arcade_prizes").decode_u16(row.x + number % row.y * 2)


func _raise(mon: Dictionary, by: int) -> void:
	mon["exp"] = Gen4Mon.exp_for_level(_data, int(mon["species"]), int(mon["level"]) + by)
	Gen4Mon.calculate_stats(_data, mon)


func _strike(what: int, party: Array) -> void: ## Sleep and ice take one of them, poison, paralysis and burns all.
	var row: Array = CONDITIONS[what]
	var single: bool = what == Event.SLEEP or what == Event.FREEZE
	var from: int = number % party.size() if single else 0
	safe = true
	for index: int in party.size():
		var mon: Dictionary = party[(from + index) % party.size()]
		if Gen4Mon.ability(_data, mon) in row[2] or Gen4Mon.types(_data, mon).any(func(type: Variant) -> bool: return int(type) in row[1]):
			continue
		mon["status"] = _draw() % 4 + 2 if what == Event.SLEEP else int(row[0])
		safe = false
		if single:
			return


func setup(own: Dictionary) -> Dictionary: ## `BattleArcade_SetupBattle`: copies fight, and those they are made of are well again.
	_fought = [run["party"].duplicate(true), foes[0]["party"].duplicate(true)]
	if event == Event.SWAP:
		_fought.reverse()
	for mon: Dictionary in run["party"] + foes[0]["party"]:
		Gen4Mon.heal(_data, mon)
	var weather: int = WEATHERS[family][event - Event.SUN] if event >= Event.SUN and event <= Event.TRICK_ROOM else 0
	return _against(own.merged({"weather": weather}, true), _fought[0], _fought[1], PLACE)


func settle(result: Dictionary) -> void: ## `FrontierScrCmd_BattleArcade_CleanupBattle`
	rating = _rate(_fought[0], int(result.get("turns", 0)))
	var back: Array = _fought[1 if event == Event.SWAP else 0]
	for slot: int in run["party"].size():
		var mon: Dictionary = run["party"][slot]
		mon["item"] = back[slot]["item"]
		if event == Event.OWN + Event.LEVEL:
			_raise(mon, -LEVELS)
		mon["stats"] = _before[slot]
		mon["hp"] = Gen4Mon.max_hp(mon)


func _rate(party: Array, turns: int) -> int: ## `BattleArcade_GetPerformance`
	var out: int = HEALTHY[party.filter(func(mon: Dictionary) -> bool: return int(mon["status"]) != 0).size()] + STANDING[party.filter(func(mon: Dictionary) -> bool: return int(mon["hp"]) == 0).size()]
	for row: Vector2i in QUICK:
		if turns < row.x:
			return out + row.y
	return out


func free_points() -> int: ## `BattleArcade_GetFreeBPFromEvent`, the same in every round.
	return 1 if event == Event.POINT else 3
