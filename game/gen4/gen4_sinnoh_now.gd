class_name Gen4SinnohNow
extends RefCounted
## The programmes that need nobody's doings (`tv_segment.c`, from `TVSegment_LoadMessage_DiscoveringGroups` on): Sinnoh
## Now, and Platinum's Variety Hour. Each segment writes its names and answers with its line of the programme's bank.

enum Segment { GROUPS = 1, WEATHER, BEST_THREE, SWARM = 5, MATCHUP = 7, BERRIES = 9, RESEARCH = 11, RICH_BOY, ROAMER = 15, PHOTO = 17 } ## `TV_PROGRAM_SEGMENT_*`

const Kind := Gen4Television.Kind
const TYPES: int = 18
const MYSTERY: int = 9
const NEUTRAL: Array[int] = [0, 6, 12, 18, 24]
const SKIES: Dictionary[int, int] = {1: 5, 2: 6, 3: 7, 4: 11, 5: 8, 6: 9, 7: 10, 11: 12} ## The line by `OVERWORLD_WEATHER_*`.
const FAIR: int = 1 ## The first of four for a clear sky.
const TOWNS: Array[Array] = [ ## The first and last maps of each with a line of its own, in the lines' order.
	[411, 411, 412, 417], [418, 418, 422, 425], [426, 426, 430, 432, 257, 257], [433, 433, 437, 441], [442, 442, 445, 449], [3, 3, 8, 32],
	[33, 33, 38, 44, 491, 491], [45, 45, 50, 64], [65, 65, 71, 85], [86, 86, 103, 119], [120, 120, 125, 131], [132, 132, 136, 149, 305, 310],
	[150, 150, 157, 164, 516, 516], [165, 165, 170, 171],
]
const FIRST_TOWN: int = 13
const SWARM_LINE: Dictionary = {&"diamond": 28, &"platinum": 29}
const MATCHUP_LINES: Array[int] = [33, 32, 30, 31] ## Without effect, not very effective, super effective, neither.
const RIPE_LINE: Dictionary = {&"diamond": 35, &"platinum": 36} ## Then blooming, growing, sprouted and nothing.
const RESEARCH_LINE: int = 42
const RESEARCH_MEMBER: int = 2 ## Of the archive `tv`: who holds what.
const RICH_BOY_LINE: int = 44 ## Then of a flavour, and of no preference.
const ROAMER_LINE: int = 49
const PHOTO_LINE: Dictionary = {&"diamond": 50, &"platinum": 52}
const PATCHES: StringName = &"table/television_patches" ## `sBerryLookoutPatchInfo`: a town that opens the way there, and the map.
const SKY_MAPS: StringName = &"table/television_weather" ## `sOnTheSpotWeatherLocations`
const MATCHUPS: StringName = &"table/television_matchups"
const OREBURGH_MINE: int = 18 ## `FIRST_ARRIVAL_*`, as in [enum Gen4TelevisionShows.Town].
const HEARTHOME: int = 11
const ETERNA: int = 10
const SPECIES: int = 493
const ACCESSORIES: int = 100
const LAST_SONG: int = 467 ## `LCRNG_Next() % 467 - 2`

var field: Gen4Field
var names: Gen4ScriptNames
var _shows: Gen4TelevisionShows


func _init(shows: Gen4TelevisionShows) -> void:
	_shows = shows
	field = shows.field
	names = shows.names


func fits(kind: Kind, segment: int) -> bool:
	if kind == Kind.VARIETY:
		match segment:
			2, 5:
				return field.dex()["obtained"]
			7:
				return field.state.badges & 1 != 0
		return true
	match segment as Segment:
		Segment.GROUPS:
			return not _groups().is_empty()
		Segment.SWARM:
			return field.memory.get("swarms", false)
		Segment.BEST_THREE, Segment.RICH_BOY:
			return field.family == &"platinum"
		Segment.MATCHUP, Segment.RESEARCH:
			return field.family == &"diamond"
		Segment.BERRIES:
			return _shows.visited(Gen4TelevisionShows.Town.OREBURGH)
		Segment.ROAMER:
			return field.family == &"platinum" and field.roamers.any()
		Segment.PHOTO:
			return not _photos().is_empty()
	return true


func line(kind: Kind, segment: int) -> int:
	if kind == Kind.VARIETY:
		return _variety(segment)
	match segment as Segment:
		Segment.GROUPS:
			return _group()
		Segment.WEATHER:
			return _weather()
		Segment.BEST_THREE:
			return _best_three()
		Segment.SWARM:
			names.write(0, _place(field.encounters.wild.swarm_map()))
			names.write(1, names.species_name(field.encounters.wild.swarm_species()))
			return SWARM_LINE[field.family]
		Segment.MATCHUP:
			return _matchup()
		Segment.BERRIES:
			return _berries()
		Segment.RESEARCH:
			return _research()
		Segment.RICH_BOY:
			return _rich_boy()
		Segment.ROAMER:
			return _roamer()
	return _photo()


func _place(map: int) -> String:
	return names.of(&"locations", int(field.header_of(map)["label"]))


func _roll(count: int) -> int:
	return field.state.random.next() % count


# --- Sinnoh Now ------------------------------------------------------------------------------------------------------

func _groups() -> Array:
	var groups := Gen4RecordGroups.new(field.state)
	return range(Gen4RecordGroups.Entry.CURRENT, Gen4RecordGroups.Entry.size()).filter(groups.exists)


func _group() -> int: ## `TVSegment_LoadMessage_DiscoveringGroups`
	var groups := Gen4RecordGroups.new(field.state)
	var entry: int = _groups().pick_random()
	names.write(0, groups.leader_of(entry))
	names.write(1, groups.name_of(entry))
	names.write(2, names.of(&"type_names", _type()))
	return 0


func _type() -> int:
	var type: int = field.below(TYPES - 1)
	return type if type < MYSTERY else type + 1


func _weather() -> int: ## `TVSegment_LoadMessage_OnTheSpotWeather`
	var maps: PackedByteArray = field.files.member(SKY_MAPS)
	var map: int = maps.decode_u16(field.below(maps.size() / 2) * 2)
	names.write(0, _place(map))
	var sky: int = field.clock.weather_of(int(field.header_of(map)["weather"]), map)
	return FAIR + field.below(4) if sky == 0 else int(SKIES.get(sky, FAIR))


func _best_three() -> int: ## `TVSegment_LoadMessage_YourTownsBestThree`
	names.write(0, field.state.player_name)
	names.write(1, field.state.rival_name)
	for town: int in TOWNS.size():
		var maps: Array = TOWNS[town]
		if range(0, maps.size(), 2).any(func(at: int) -> bool: return field.map >= maps[at] and field.map <= maps[at + 1]):
			if town == 1:
				names.write(1, names.of(&"counterpart", 1 if field.state.gender == 0 else 0))
			return FIRST_TOWN + town
	return FIRST_TOWN + TOWNS.size()


func _matchup() -> int: ## `sub_020622C4` of Diamond and Pearl
	var from: int = _type()
	var to: int = _type()
	names.write(0, names.of(&"type_names", from))
	names.write(1, names.of(&"type_names", to))
	var rows: PackedByteArray = field.files.member(MATCHUPS)
	for at: int in range(0, rows.size(), 3):
		if rows[at] == from and rows[at + 1] == to:
			return MATCHUP_LINES[rows[at + 2]]
	return MATCHUP_LINES[3]


func _berries() -> int: ## `TVSegment_LoadMessage_BerryLookout`
	var rows: PackedByteArray = field.files.member(PATCHES)
	var known: Array = range(rows.size() / 4).filter(func(patch: int) -> bool: return _shows.visited(rows.decode_u16(patch * 4)))
	var patch: int = known[field.below(known.size())]
	names.write(0, _place(rows.decode_u16(patch * 4 + 2)))
	var stage: int = int((field.memory["patches"] as Array)[patch]["stage"])
	return int(RIPE_LINE[field.family]) + Gen4BerryGrowth.Stage.FRUIT - maxi(stage, Gen4BerryGrowth.Stage.PLANTED)


func _research() -> int: ## `sub_02062474` of Diamond and Pearl
	var rows: PackedByteArray = field.files.member(&"tv", RESEARCH_MEMBER)
	var at: int = 4 + field.below(rows.decode_u16(0)) * 4
	names.write(0, names.species_name(rows.decode_u16(at)))
	names.write(1, names.of(&"item_names", rows.decode_u16(at + 2)))
	return RESEARCH_LINE


func _rich_boy() -> int: ## `TVSegment_LoadMessage_RichBoyNatureCorner`
	var personality: int = _roll(0xFFFF)
	var nature: int = personality % Gen4Mon.NATURES
	names.write(0, names.of(&"nature_names", nature))
	if nature in NEUTRAL:
		return RICH_BOY_LINE + 2
	if personality % 2 == 0:
		var liked: int = range(Gen4Mon.FLAVOR_STATS.size()).find_custom(func(flavor: int) -> bool: return Gen4Mon.flavor_affinity(personality, flavor) == 1)
		names.write(2, names.of(&"flavor_names", liked))
		return RICH_BOY_LINE + 1
	names.write(1, names.of(&"stat_names", range(1, 6).filter(func(stat: int) -> bool: return Gen4Mon.nature_effect(nature, stat) > 0)[0]))
	return RICH_BOY_LINE


func _roamer() -> int: ## `TVSegment_LoadMessage_RoamerNewsFlash`: the route is just a rumour.
	var routes: PackedInt32Array = field.files.member(&"table/roamer_routes").to_int32_array()
	names.write(0, _place(routes[_roll(routes.size())]))
	for roamer: Dictionary in field.roamers.record["list"]:
		if not roamer.is_empty():
			names.write(1, names.species_name(int(roamer["species"])))
			break
	return ROAMER_LINE


func _photos() -> Array:
	return (field.state.extra.get("dress_up_photos", []) as Array).filter(func(photo: Dictionary) -> bool: return not photo.is_empty())


func _photo() -> int: ## `TVSegment_LoadMessage_PokemonPhotoRating`
	var photo: Dictionary = _photos().pick_random()
	names.write(0, String(photo["trainer"]))
	names.write(1, names.word(int(photo.get("title", Gen4Words.NONE))))
	return PHOTO_LINE[field.family]


# --- Variety Hour ------------------------------------------------------------------------------------------------------

func _variety(segment: int) -> int:
	match segment:
		1:
			return _roll(_episodes()) if _episodes() > 0 else 0
		2:
			return _sports()
		3:
			return 11 + _roll(3)
		4:
			return 14 + _roll(3)
		5:
			return _hits()
		6, 7:
			return 12 + segment
	return 20 + _roll(9)


func _episodes() -> int: ## `sub_0206EF7C`: of the serial, as far as the player's own journey goes.
	if field.state.flag(Gen4FieldFlags.CLEARED):
		return 8
	for row: Vector2i in [Vector2i(HEARTHOME, 5), Vector2i(ETERNA, 4), Vector2i(OREBURGH_MINE, 2)] as Array[Vector2i]:
		if _shows.visited(row.x):
			return row.y
	return 0


func _seen_from(species: int, last: int) -> String: ## The next one the player has met, after [param last] starting over.
	for tried: int in SPECIES:
		if field.state.dex_seen.has(species):
			return names.species_name(species)
		species = species + 1 if species + 1 <= last else 1
	return ""


func _sports() -> int: ## `sub_0206F01C`
	names.write(0, _seen_from(_roll(SPECIES - 1) + 1, SPECIES - 1))
	var kind: int = _roll(3)
	if kind == 1:
		names.write(1, str(_roll(34) + 25))
	return 8 + kind


func _hits() -> int: ## `sub_0206F160`
	var leads: Array = field.state.party.filter(func(mon: Dictionary) -> bool: return not mon["egg"])
	names.write(0, names.species_name(int(leads[0]["species"])) if not leads.is_empty() else "")
	names.write(1, names.of(&"accessories", _roll(ACCESSORIES)))
	names.write(2, _seen_from(_roll(SPECIES - 2) + 1, SPECIES - 1))
	names.write(3, names.of(&"move_names", _roll(LAST_SONG) - 1))
	return 17
