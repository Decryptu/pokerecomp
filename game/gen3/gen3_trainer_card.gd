class_name Gen3TrainerCard
extends RefCounted # trainer_card.c's `struct TrainerCard`, filled from the running game.

const FLAGS: Dictionary = {&"ruby": {"dex": 0x801, "badges": 0x807}, &"firered": {"dex": 0x829, "badges": 0x820}, &"emerald": {"dex": 0x861, "badges": 0x867}} # `FLAG_SYS_POKEDEX_GET` and `FLAG_BADGE01_GET`.
const BADGES: int = 8
const DEX_LAST: Dictionary = {&"ruby": 200, &"firered": 150, &"emerald": 200} # The mythical species are not asked for.
const PAINTING_FLAG: int = 0xA0 # `FLAG_COOL_PAINTING_MADE` and the other four, which stand in for the museum's contest winners.
const PAINTINGS: int = 5
const SYMBOL_FLAG: int = 0x8C4 # `FLAG_SYS_TOWER_SILVER`, then each facility's silver and gold.
const SYMBOLS: int = 14
const TOWER_STREAK: int = 49
const GAMES_RECORD: int = 200 # Berries picked and jumps in a row for FireRed's last star.
const STAT_DEBUT: int = 1
const STAT_TRADES: int = 21
const STAT_WINS: int = 23
const STAT_LOSSES: int = 24
const STAT_POKEBLOCKS: int = 34
const STAT_CONTESTS: int = 35
const STAT_UNION_ROOM: int = 50
const STAT_BERRY_CRUSH: int = 51
const HOURS_LIMIT: int = 999

var engine: StringName
var name: String
var girl: bool
var id: int # The number shown, `playerTrainerId`'s low half.
var money: int = 0
var dex: int = -1 # Seen in Ruby and Sapphire, caught in the others; below 0 without a Pokédex.
var debut := Vector3i.ZERO # Hours, minutes and seconds played at the first Hall of Fame.
var wins: int
var losses: int
var trades: int
var contests: int
var pokeblocks: int
var union_room: int
var berry_crush: int
var tower := Vector2i.ZERO # Ruby's Battle Tower wins and best streak.
var battle_points: int = 0
var badges: Array[bool] = []
var stars: int = 0
var _events: Gen3EventData


func _init(data: GameData, events: Gen3EventData, records: Dictionary = {}) -> void: # [param records] holds what no model keeps: `tower_wins`, `tower_streak`, `battle_points`, `berries_picked` and `jumps_in_row`.
	engine = Gen3FieldInput.ENGINES[data.id]
	_events = events
	name = events.player_name
	girl = events.gender == 1
	id = events.trainer_id & 0xFFFF
	money = events.bag.money if events.bag != null else 0
	var regional: Dictionary = Gen3Dex.regional(data)
	if events.flag_get(FLAGS[engine]["dex"]):
		var within: Dictionary = {} if events.flag_get(Gen3Dex.NATIONAL_FLAGS[engine]) else regional
		dex = events.seen_count(within) if engine == &"ruby" else events.caught_count(within)
	if _stat(Gen3FieldInput.GAME_STAT_ENTERED_HOF, 1) > 0:
		var time: int = _stat(STAT_DEBUT, 0xFFFFFFFF)
		debut = Vector3i(time >> 16, time >> 8 & 0xFF, time & 0xFF) if time >> 16 <= HOURS_LIMIT else Vector3i(HOURS_LIMIT, 59, 59)
	wins = _stat(STAT_WINS, 9999)
	losses = _stat(STAT_LOSSES, 9999)
	trades = _stat(STAT_TRADES, 0xFFFF)
	contests = _stat(STAT_CONTESTS, 999)
	pokeblocks = _stat(STAT_POKEBLOCKS, 0xFFFF)
	union_room = _stat(STAT_UNION_ROOM, 0xFFFF)
	berry_crush = _stat(STAT_BERRY_CRUSH, 0xFFFF)
	tower = Vector2i(mini(int(records.get("tower_wins", 0)), 9999), mini(int(records.get("tower_streak", 0)), 9999))
	battle_points = int(records.get("battle_points", 0))
	for badge: int in BADGES:
		badges.append(events.flag_get(int(FLAGS[engine]["badges"]) + badge))
	stars = [debut != Vector3i.ZERO, Gen3Dex.completed(events, regional, DEX_LAST[engine]), _third_star(), _fourth_star(records)].count(true)


func _stat(stat: int, limit: int) -> int: # `GetCappedGameStat`.
	return mini(int(_events.stats.get(stat, 0)), limit)


func _third_star() -> bool:
	return Gen3Dex.completed_national(_events) if engine == &"firered" else _all_flags(PAINTING_FLAG, PAINTINGS)


func _fourth_star(records: Dictionary) -> bool:
	match engine:
		&"ruby":
			return tower.y > TOWER_STREAK
		&"emerald":
			return _all_flags(SYMBOL_FLAG, SYMBOLS)
	return int(records.get("berries_picked", 0)) >= GAMES_RECORD and int(records.get("jumps_in_row", 0)) >= GAMES_RECORD


func _all_flags(first: int, count: int) -> bool:
	return range(first, first + count).all(_events.flag_get)
