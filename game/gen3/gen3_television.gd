class_name Gen3Television
extends RefCounted # What tv.c keeps in Hoenn's save: the shows a lone player's interviews make, the news, the mass outbreak, and Gabby and Ty's tape. Every other show only airs in the games records are mixed with.

enum Show { NONE, FAN_LETTER, HAPPENINGS, OPINIONS, NAME_RATER = 5, CONTEST_PROFILE, TOWER_PROFILE, LIVE_CONTEST, CHEERS, FAN_SPECIAL = 11, CONTEST_LADY, OUTBREAK = 41 }
enum News { NONE, SLATEPORT, GAME_CORNER, LILYCOVE, BLEND_MASTER }
enum Air { OFF, SOON, NOW } # `POKENEWS_STATE_*`.

const EMPTY: Dictionary = {"shows": [], "news": [], "outbreak": {}, "tape": {}, "words": [], "tower": {}, "contest": {}}
const NO_TAPE: Dictionary = {"mons": [0, 0], "move": 0, "quote": Gen3EasyChat.NO_WORD, "hurt": 0, "lost": 0, "healed": 0, "told": {}, "on_air": 0, "place": 0, "battles": 0}
const NOTHING: int = 0xFF
const SLOTS: int = 5 # `NUM_NORMAL_TVSHOW_SLOTS`; the others hold what was mixed.
const NEWS_SLOTS: int = 16
const NEWS_ODDS: int = 655 # `rbernoulli(1, 100)` and `rbernoulli(1, 200)`, of 65536.
const OUTBREAK_ODDS: int = 327
const NEWS_DAYS: int = 4
const OUTBREAK_DAYS: int = 2
const OUTBREAK_SHARE: int = 50
const OUTBREAK_BYTES: int = 12
const MOST_BATTLES: int = 0xFF
const GAME_CLEAR: Dictionary = {&"ruby": 0x804, &"emerald": 0x864}
const SYSTEM_FLAGS: Dictionary = {&"ruby": 0x800, &"emerald": 0x860}
const TV_HOME: int = 0x30 # `FLAG_SYS_TV_*`, from the first system flag.
const TV_WATCH: int = 0x31
const TV_START: int = 0x32
const TV_LATI: int = 0x5D
const HOUSES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 2)] # The player's own ground floor, by gender.
const MOTEL: Vector2i = Vector2i(13, 0) # Someone watches there day and night.
const SLATEPORT: Vector2i = Vector2i(0, 1)
const ROOFTOP: Dictionary = {&"ruby": Vector2i(13, 22), &"emerald": Vector2i(13, 21)}
const ENERGY_GURU: Dictionary = {&"ruby": 26, &"emerald": 25}
const TV_OFF: int = 2 # Metatiles.
const TV_ON: int = 3
const MB_TELEVISION: int = 0x86

var data: GameData
var events: Gen3EventData
var engine: StringName


func _init(game_data: GameData, event_data: Gen3EventData) -> void:
	data = game_data
	events = event_data
	engine = Gen3FieldInput.ENGINES[event_data.game]


func kept(name: String) -> Variant: # One of [constant EMPTY]'s parts, which a save from before the television lacks.
	if not events.television.has(name):
		events.television[name] = EMPTY[name].duplicate(true)
	return events.television[name]


func shows() -> Array:
	return kept("shows")


func tape() -> Dictionary: # `gabbyAndTyData`.
	var row: Dictionary = kept("tape")
	return NO_TAPE.duplicate(true) if row.is_empty() else row


func record(changes: Dictionary) -> void:
	events.television["tape"] = tape().merged(changes, true)


func reserve(kind: int) -> int: # `TryReplaceOldTVShowOfKind`: the slot for a show of [param kind], or -1 while one is still to be seen or none is free.
	for show: Dictionary in shows():
		if int(show["kind"]) == kind:
			if int(show["active"]) != 0:
				return -1
			shows().erase(show)
			break
	return shows().size() if shows().size() < SLOTS else -1


func blank(count: int) -> void: # `InitializeEasyChatWordArray`, for the show being made.
	events.television["words"] = Gen3EasyChatScreen.blank(count)


func words() -> Array:
	return kept("words")


func note_contest(facts: Dictionary) -> void: # `BravoTrainerPokemonProfile_BeforeInterview1` and `2`: what an interview after the contest will tell of.
	if shows().size() < SLOTS:
		events.television["contest"] = (kept("contest") as Dictionary).merged(facts, true)


func file(kind: int, facts: Dictionary) -> void:
	shows().append({"kind": kind, "active": 1, "player": events.player_name}.merged(facts))


func random_show() -> int: # `GetRandomActiveShowIdx`; the slots past the first five are empty.
	var from: int = events.random.next() % SLOTS
	for step: int in SLOTS:
		var at: int = posmod(from - step, SLOTS)
		if at < shows().size() and _airs(shows()[at]):
			return at
	return NOTHING


func _airs(show: Dictionary) -> bool:
	return int(show["active"]) != 0 and (int(show["kind"]) != Show.OUTBREAK or int(show["days"]) == 0)


func unless_outbreak(at: int) -> int: # `GetNextActiveShowIfMassOutbreak`: while Pokémon swarm, no second swarm is announced.
	if at >= shows().size() or int(shows()[at]["kind"]) != Show.OUTBREAK or outbreak().is_empty():
		return at
	for other: int in shows().size():
		if int(shows()[other]["kind"]) != Show.OUTBREAK and int(shows()[other]["active"]) != 0:
			return other
	return NOTHING


func news() -> Array:
	return kept("news")


func headline() -> int: # `FindAnyPokeNewsOnTheAir`.
	for at: int in news().size():
		if int(news()[at]["state"]) == Air.SOON and int(news()[at]["days"]) < NEWS_DAYS - 1:
			return at
	return -1


func news_active(kind: int, map: Vector2i) -> bool: # `IsPokeNewsActive`: Slateport's prices only fall at the Energy Guru's stall, Lilycove's on the roof.
	for row: Dictionary in news():
		if int(row["kind"]) != kind:
			continue
		if kind == News.SLATEPORT and (map != SLATEPORT or events.var_get(Gen3ScriptHost.VAR_LAST_TALKED) != ENERGY_GURU[engine]):
			return false
		return int(row["state"]) == Air.NOW and (kind != News.LILYCOVE or map == ROOFTOP[engine])
	return false


func outbreak() -> Dictionary:
	return kept("outbreak")


func swarm(map: Vector2i) -> Dictionary: # `DoMassOutbreakEncounterTest`: the swarm's Pokémon if [param map] is its and the dice agree.
	var row: Dictionary = outbreak()
	if row.is_empty() or map != Vector2i(0, int(row["map"])) or events.random.next() % 100 >= OUTBREAK_SHARE:
		return {}
	return {"species": int(row["species"]), "level": int(row["level"]), "moves": Array(row["moves"])}


func break_out(show: Dictionary) -> void: # `StartMassOutbreak`.
	events.television["outbreak"] = {"species": show["species"], "level": show["level"], "moves": show["moves"], "map": show["map"], "days": OUTBREAK_DAYS}


func after_battle() -> void: # `TryPutPokemonTodayOnAir`'s share of a game that mixes no records.
	if not GAME_CLEAR.has(engine) or not events.flag_get(GAME_CLEAR[engine]):
		return
	if news().size() < NEWS_SLOTS and events.random.next() <= NEWS_ODDS:
		var kind: int = events.random.next() % (News.LILYCOVE if engine == &"ruby" else News.BLEND_MASTER) + 1
		if not news().any(func(row: Dictionary) -> bool: return int(row["kind"]) == kind):
			news().append({"kind": kind, "state": Air.SOON, "days": NEWS_DAYS})
	if shows().any(func(show: Dictionary) -> bool: return int(show["kind"]) == Show.OUTBREAK) or events.random.next() > OUTBREAK_ODDS:
		return
	var maps: Array[int] = swarm_maps(data)
	if shows().size() < SLOTS and not maps.is_empty():
		var map: int = maps[events.random.next() % maps.size()]
		var mon: Dictionary = data.world_encounter(&"swarm_grass", 0, map)["slots"][0]
		file(Show.OUTBREAK, {"species": int(mon["species"]), "level": int(mon["min_level"]), "map": map, "days": 1, "moves": mon["moves"]})


static func swarm_maps(source: GameData) -> Array[int]: # Of `sPokeOutbreakSpeciesList`, each once.
	var table: PackedByteArray = source.gen3_assets(&"field").bytes("outbreaks")
	var out: Array[int] = []
	for at: int in range(0, table.size(), OUTBREAK_BYTES):
		out.append(table[at + 11])
	return out


static func swarm_record(source: GameData, group: int, number: int) -> Dictionary: # That list's row for a map, as [method GameData.world_encounter] tells its own.
	var index: int = swarm_maps(source).find(number) if group == 0 else -1
	if index < 0:
		return {}
	var row: PackedByteArray = source.gen3_assets(&"field").bytes("outbreaks").slice(index * OUTBREAK_BYTES, (index + 1) * OUTBREAK_BYTES)
	return {"rate": 0, "slots": [{"slot": 0, "min_level": row[10], "max_level": row[10], "species": source.gen3_species_number(row.decode_u16(0)), "chance": OUTBREAK_SHARE,
		"moves": range(2, 10, 2).map(func(move: int) -> int: return row.decode_u16(move))}]}


func pass_days(days: int) -> void: # `UpdateTVShowsPerDay`.
	if outbreak().is_empty():
		for show: Dictionary in shows():
			if int(show["kind"]) == Show.OUTBREAK and int(show["active"]) != 0:
				show["days"] = maxi(int(show["days"]) - days, 0)
	elif int(outbreak()["days"]) <= days:
		events.television["outbreak"] = {}
	else:
		outbreak()["days"] = int(outbreak()["days"]) - days
	events.television["news"] = news().filter(func(row: Dictionary) -> bool: return int(row["days"]) >= days)
	for row: Dictionary in news():
		if int(row["state"]) == Air.OFF and events.flag_get(GAME_CLEAR[engine]):
			row["state"] = Air.SOON
		row["days"] = int(row["days"]) - days


func tv_flag(offset: int) -> int:
	return int(SYSTEM_FLAGS[engine]) + offset


func house_news(map: Vector2i) -> int: # `CheckForPlayersHouseNews`: 1 for the flash about the Pokémon in the sky, 2 for the film of the first day.
	if map != HOUSES[events.gender]:
		return 0
	return 2 if events.flag_get(tv_flag(TV_HOME)) and not events.flag_get(tv_flag(TV_LATI)) else 1


func light_screens(camera: Gen3FieldCamera) -> void: # `UpdateTVScreensOnMap`: the picture runs where there is something to see.
	if not SYSTEM_FLAGS.has(engine):
		return
	var map := Vector2i(camera.group, camera.number)
	var at_home: int = house_news(map)
	var on_air: bool = false
	events.flag_set(tv_flag(TV_WATCH))
	if at_home == 0 and map != MOTEL and events.flag_get(tv_flag(TV_START)):
		on_air = unless_outbreak(random_show()) != NOTHING or headline() >= 0 or int(tape()["on_air"]) != 0
		if on_air:
			events.flag_clear(tv_flag(TV_WATCH))
	if at_home == 1 or map == MOTEL or on_air:
		paint(camera.grid, TV_ON)


static func paint(grid: Gen3MapGrid, metatile: int) -> void: # `SetTVMetatilesOnMap`.
	for y: int in grid.height:
		for x: int in grid.width:
			if grid.behavior_at(x, y) & 0xFF == MB_TELEVISION:
				grid.set_metatile_id(x, y, metatile | Gen3MapSpecials.IMPASSABLE)
