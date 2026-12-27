class_name Gen3BattleSetup
extends RefCounted # battle_setup.c: what a battle request becomes, the ground it is fought on, its song and the transition into it.

enum Terrain { GRASS, LONG_GRASS, SAND, UNDERWATER, WATER, POND, MOUNTAIN, CAVE, BUILDING, PLAIN }
enum Place { NORMAL, CAVE, FLASH, WATER } # `TRANSITION_TYPE_*`.

const DOUBLE: int = 1 # `BATTLE_TYPE_*`, in Emerald's numbering; FireRed's own come after its last.
const TRAINER: int = 8
const FIRST_BATTLE: int = 0x10
const SAFARI: int = 0x80
const BATTLE_TOWER: int = 0x100
const TUTORIAL: int = 0x200
const ROAMER: int = 0x400
const KYOGRE_GROUDON: int = 0x1000
const LEGENDARY: int = 0x2000
const REGI: int = 0x4000
const TWO_OPPONENTS: int = 0x8000
const TRAINER_TOWER: int = 0x800000000
const PARTNER: int = 0x400040 # `BATTLE_TYPE_INGAME_PARTNER | BATTLE_TYPE_MULTI`.
const STEVEN: int = 804 # `TRAINER_STEVEN`, whose name and class his partner self goes by.
const VOICES: Array[StringName] = [Gen3Font.MALE, Gen3Font.FEMALE, Gen3Font.NORMAL, Gen3Font.NORMAL] # `sNpcTextColorToFont`.
const STEVEN_OT_ID: int = 61226
const STEVEN_ROW: int = 20 # `struct StevenBattleMon`.
const GHOST: int = 0x10000000
const GHOST_UNVEILED: int = 0x1000000000
const POKEDUDE: int = 0x100000000
const FIRERED_STYLES: Dictionary = {"wild": 0x200000000, "legendary": 0x400000000} # `BATTLE_TYPE_WILD_SCRIPTED` and `_LEGENDARY_FRLG`, which choose how a wild foe thinks.
const RIVAL_TUTORIAL: int = 3 # `RIVAL_BATTLE_TUTORIAL`, either bit.
const POKEMON_TOWER := Rect2i(1, 88, 1, 7) # Map group, then its floors.
const STYLE_FLAGS: Dictionary = {"first": FIRST_BATTLE, "old_man": TUTORIAL, "wally": TUTORIAL, "legendary": LEGENDARY, "regi": LEGENDARY | REGI,
	"ghost": GHOST, "ghost_unveiled": GHOST | GHOST_UNVEILED}
const TALL_GRASS: Dictionary = {&"ruby": [0x02], &"firered": [0x02, 0xD1], &"emerald": [0x02]}
const LONG_GRASS: int = 0x03
const SAND: Dictionary = {&"ruby": [0x21, 0x06], &"firered": [0x21, 0x17], &"emerald": [0x21, 0x06]}
const INDOOR_ENCOUNTER: int = 0x0B
const MOUNTAIN_TOP: int = 0x0C
const DEEP_WATER: Dictionary = {&"ruby": [0x11, 0x12, 0x15], &"firered": [0x11, 0x12, 0x15], &"emerald": [0x11, 0x12, 0x15]}
const POND_BRIDGES: Array[int] = [0x71, 0x72, 0x73, 0x7A, 0x7B, 0x7C, 0x7D]
const OCEAN_BRIDGE: int = 0x70
const ROUTE_113 := Vector2i(0, 28)
const SANDSTORM: int = 8
const UNDERGROUND: int = 4
const UNDERWATER: int = 5
const OCEAN_ROUTE: int = 6
const INDOORS: Array[int] = [8, 9]
const WILD_TRANSITIONS: Array = [["slice", "white_bars_fade"], ["clockwise_wipe", "grid_squares"], ["blur", "grid_squares"], ["wave", "ripple"]] # By [enum Place]: against a weaker, then a stronger foe.
const TRAINER_TRANSITIONS: Array = [["pokeballs_trail", "angled_wipes"], ["shuffle", "big_pokeball"], ["blur", "grid_squares"], ["swirl", "ripple"]]
const FRONTIER_TRANSITIONS: Dictionary = { # Emerald's, by where they fight.
	0: ["logo_wiggle", "logo_wave", "squares", "squares_scroll", "circles_meet", "circles_cross", "circles_uneven_spiral", "circles_even_spiral",
		"circles_meet_in_turn", "circles_cross_in_turn", "circles_uneven_spiral_in_turn", "circles_even_spiral_in_turn"],
	Gen3BattleState.Type.DOME: ["logo_wiggle", "squares", "squares_scroll", "squares_spiral"], Gen3BattleState.Type.PYRAMID: ["squares", "squares_scroll", "squares_spiral"],
}
const MUGSHOTS: Dictionary = { # The Elite Four's own, by trainer.
	&"ruby": {261: "sidney", 262: "phoebe", 263: "glacia", 264: "drake"}, &"emerald": {261: "sidney", 262: "phoebe", 263: "glacia", 264: "drake"},
	&"firered": {410: "lorelei", 411: "bruno", 412: "agatha", 413: "lance", 735: "lorelei", 736: "bruno", 737: "agatha", 738: "lance"},
}
const CLASSES: Dictionary = { # `TRAINER_CLASS_*` that choose a song or a transition.
	&"ruby": {2: "villain_leader", 49: "villain_leader", 3: "aqua", 4: "aqua", 50: "magma", 51: "magma", 25: "leader", 32: "champion", 46: "rival", 24: "elite_four"},
	&"firered": {84: "leader", 87: "leader", 90: "champion"},
	&"emerald": {13: "villain_leader", 53: "villain_leader", 3: "aqua", 11: "aqua", 9: "magma", 49: "magma", 32: "leader", 38: "champion", 50: "rival", 31: "elite_four"},
}
const SONGS: Dictionary = {
	&"ruby": {"wild": 0x1C9, "trainer": 0x1CB, "leader": 0x1CC, "champion": 0x1CD, "rival": 0x1D0, "elite_four": 0x1D1, "aqua": 0x1CA, "magma": 0x1CA,
		"villain_leader": 0x1D2},
	&"firered": {"wild": 0x12A, "trainer": 0x129, "leader": 0x128, "champion": 0x12B, "roamer": 0x155},
	&"emerald": {"wild": 0x1DA, "trainer": 0x1DC, "leader": 0x1DD, "champion": 0x1DE, "rival": 0x1E1, "elite_four": 0x1E2, "aqua": 0x1DB, "magma": 0x1DB,
		"villain_leader": 0x1E3},
}
const WALLY: String = "WALLY"
const BRAIN_CLASSES: Array[int] = [0x3A, 0x3B, 0x3C, 0x3D, 0x3E, 0x3F, 0x40] # Salon Maiden to Pyramid King.
const BRAIN_SONG: int = 471
const ELITE_FOUR: Dictionary = {&"ruby": 24, &"firered": 87, &"emerald": 31}
const MAGMA_CLASSES: Array[int] = [9, 49, 53] # Emerald's two teams have a transition each.
const AQUA_CLASSES: Array[int] = [3, 11, 13]
const LEGEND_TRANSITIONS: Dictionary = { # By national species.
	&"ruby": {382: "ripple", 383: "angled_wipes", 377: "grid_squares", 378: "grid_squares", 379: "grid_squares"},
	&"firered": {}, &"emerald": {382: "kyogre", 383: "groudon", 384: "rayquaza", 386: "blur", 249: "blur", 250: "blur", 151: "grid_squares",
		377: "regirock", 378: "regice", 379: "registeel"},
}

var field: Gen3FieldScreen
var data: GameData
var events: Gen3EventData
var engine: StringName


func _init(screen: Gen3FieldScreen) -> void:
	field = screen
	data = screen.data
	events = screen.host.objects.events
	engine = screen.host.input.engine


func build(request: Dictionary) -> Dictionary: # A `wild_battle` or `trainer_battle` request as [Gen3Battle]'s setup, with `music` and `transition` for the host.
	var out: Dictionary = _common("trainer" if request["kind"] == "trainer_battle" else "wild")
	if request.has("opponent"):
		_facility(out, request["opponent"])
	elif out["kind"] == "trainer":
		_trainer(out, request)
	else:
		_wild(out, request)
	return out


func lesson(number: int) -> Dictionary: # `InitPokedudePartyAndOpponent` for one of [Gen3TeachyTvScreen]'s fights.
	var out: Dictionary = _common("wild")
	var teams: Array = [[], []]
	var rows: PackedByteArray = data.gen3_assets(&"teachy_tv").bytes("party_%d" % number)
	for at: int in range(0, rows.size(), Gen3TeachyTvAssets.PARTY_BYTES):
		if rows[at] < teams.size():
			teams[rows[at]].append(_dude_mon(rows.slice(at, at + Gen3TeachyTvAssets.PARTY_BYTES)))
	out.merge({"pokedude": number, "flags": POKEDUDE, "player": teams[0], "enemy": teams[1], "bag": null, "environment": Terrain.GRASS, "music": SONGS[engine]["wild"],
		"transition": "white_bars_fade" if number == 0 else "slice"}, true)
	return out


func _dude_mon(row: PackedByteArray) -> Dictionary:
	var species: int = data.gen3_species_number(row.decode_u16(2))
	var moves: Array = range(4, 12, 2).map(func(at: int) -> int: return row.decode_u16(at))
	return Gen3Mon.create(data, species, row[1], events.random, {"iv": 0, "personality": _personality(species, row[13], row[12]), "moves": moves, "ot_id": events.trainer_id, "ot_name": events.player_name,
		"ot_gender": events.gender})


func _common(kind: String) -> Dictionary: # What every battle is told.
	return {
		"kind": kind, "flags": 0, "player": events.party, "trainer_a": 0, "trainer_b": 0,
		"player_name": events.player_name, "player_gender": events.gender, "rival_name": events.rival_name, "ot_id": events.trainer_id,
		"badges": badges(), "bag": events.bag, "random": events.random, "environment": terrain(), "weather": events.weather,
		"map_section": int(field.host.objects.camera.header.get("region_map_section", 0)), "battle_scene": int(field.host.objects.camera.header.get("battle_scene", 0)), "options": events.options,
		"caught": func(species: int) -> bool: return events.dex_caught.has(species), "seen": func(species: int) -> bool: return events.dex_seen.has(species), "day": Gen3Clock.is_day(events), "house": field.host.battle_specials.tower.rules(),
		"store": func(mon: Dictionary) -> Dictionary: return _store(mon), "storage_full": events.party.size() >= Gen3Battle.PARTY_SIZE and Gen3Storage.of(data, events).is_full(), "pc_owner_known": events.flag_get(Gen3MapSpecials.PC_OWNER_FLAG[engine]),
		"map": Vector2i(field.host.objects.camera.group, field.host.objects.camera.number),
	}


func _store(mon: Dictionary) -> Dictionary: # `SendMonToPC` for a full party, and the boxes `Cmd_givecaughtmon` names.
	var storage: Gen3Storage = Gen3Storage.of(data, events)
	var aimed: int = events.var_get(Gen3Storage.SEND_VAR[engine]) if Gen3Storage.SEND_VAR.has(engine) else storage.current
	var placed: Dictionary = Gen3Storage.send(data, events, mon)
	return {"name": storage.names[int(placed["box"])], "next": storage.names[aimed] if Gen3Storage.box_was_full(events) else ""}


func badges() -> int:
	var out: int = 0
	for index: int in 8:
		out |= int(events.flag_get(Gen3MapSpecials.FIRST_BADGE[engine] + index)) << index
	return out


func _wild(out: Dictionary, request: Dictionary) -> void:
	var style: String = String(request.get("style", ""))
	var foe: Dictionary = request.get("roamer", {})
	if not foe.is_empty():
		out["flags"] |= ROAMER
	else:
		foe = wild_mon(request)
		out["flags"] |= int(request.get("flags", 0))
		if style not in ["legendary", "regi"] and not request.has("flags"):
			_give_held_item(foe)
	out["enemy"] = [foe] as Array[Dictionary]
	if request.has("lent"):
		out.merge({"player": request["lent"], "lent": true}, true)
	out["flags"] |= int(STYLE_FLAGS.get(style, 0))
	if engine != &"firered" and int(foe["species"]) in [382, 383] and style == "legendary":
		out["flags"] |= KYOGRE_GROUDON
	if engine == &"firered":
		out["flags"] |= int(FIRERED_STYLES.get(style, 0))
	if events.flag_get(int(field.host.input.flags["safari"])):
		out["flags"] |= SAFARI
	elif engine == &"firered" and style == "" and out["flags"] == 0 and _haunted():
		out["flags"] |= GHOST
	out["style"] = style
	out["area"] = String(request.get("area", ""))
	out["music"] = int(request.get("music", SONGS[engine].get("roamer", SONGS[engine]["wild"]) if request.has("roamer") else SONGS[engine]["wild"]))
	out["transition"] = _wild_transition(style, foe)


func _haunted() -> bool: # `CheckSilphScopeInPokemonTower`.
	var camera: Gen3FieldCamera = field.host.objects.camera
	return POKEMON_TOWER.has_point(Vector2i(camera.group, camera.number)) and not events.bag.has(Gen3BattleSpecials.SILPH_SCOPE, 1)


func _wild_transition(style: String, foe: Dictionary) -> String:
	if style in ["old_man", "wally"]:
		return "slice"
	if style == "first":
		return "blur"
	if style in ["legendary", "regi"] and LEGEND_TRANSITIONS[engine].has(int(foe["species"])):
		return LEGEND_TRANSITIONS[engine][int(foe["species"])]
	if style == "legendary" and engine == &"ruby":
		return "blur"
	return WILD_TRANSITIONS[place()][int(int(foe["level"]) >= party_levels(1))]


func wild_mon(row: Dictionary) -> Dictionary: # `CreateWildMon` and the scripted kin: the fixed gender, nature and Unown letter are drawn for.
	var species: int = int(row["species"])
	var options: Dictionary = {"ot_id": events.trainer_id, "ot_name": events.player_name, "ot_gender": events.gender, "item": int(row.get("item", 0)),
		"met_location": int(field.host.objects.camera.header.get("region_map_section", 0))}
	for key: String in ["iv", "ivs", "moves", "ability_num", "personality"]:
		if row.has(key):
			options[key] = row[key]
	var asked := Vector2i(int(row.get("gender", -1)), int(row.get("nature", -1)))
	if not row.has("personality"):
		if row.has("area") and engine != &"firered":
			var camera: Gen3FieldCamera = field.host.objects.camera
			asked.x = field.host.wild.gender(species)
			asked.y = field.host.wild.nature(Vector2i(camera.group, camera.number), field.host.avatar.object().current)
		if asked != -Vector2i.ONE or row.has("letter"):
			options["personality"] = _personality(species, asked.x, asked.y, int(row.get("letter", -1)))
	var mon: Dictionary = Gen3Mon.create(data, species, int(row["level"]), events.random, options)
	if not row.has("personality"):
		mon = _roll_again(mon, row, asked, options)
	for key: String in ["hp", "status"]: # Which only a mod's request has.
		if row.has(key):
			mon[key] = mini(int(row[key]), Gen3Mon.max_hp(mon)) if key == "hp" else int(row[key])
	return mon.merged({"fateful": true}) if row.has("fateful") else mon


func _roll_again(mon: Dictionary, row: Dictionary, asked: Vector2i, options: Dictionary) -> Dictionary: # The rolls a mod gives past the cartridge's one: the first shiny is kept.
	var place: Array = Gen3Mods.place(field)
	var rolls: int = Gen2ModHost.shiny_roll_count({"species": int(row["species"]), "level": int(row["level"]), "method": StringName(row.get("area", &"")), "map_group": place[0], "map_number": place[1]})
	for extra: int in rolls - 1:
		if Gen3Mon.is_shiny(mon):
			break
		options["personality"] = _personality(int(row["species"]), asked.x, asked.y, int(row.get("letter", -1)))
		mon = Gen3Mon.create(data, int(row["species"]), int(row["level"]), events.random, options)
	return mon


func _personality(species: int, gender: int, nature: int, letter: int = -1) -> int:
	for attempt: int in 10000:
		var value: int = Gen3Mon.random_long(events.random)
		if (gender < 0 or Gen3Mon.gender_of(data, species, value) == gender) and (nature < 0 or value % Gen3Mon.NATURES == nature) \
				and (letter < 0 or Gen3Mon.unown_letter(value) == letter):
			return value
	return Gen3Mon.random_long(events.random)


func _give_held_item(mon: Dictionary) -> void: # `SetWildMonHeldItem`, less often a lead with Compound Eyes' improvement in Emerald.
	var items: Array = data.species(int(mon["species"])).get("items", [0, 0])
	var roll: int = events.random.next() % 100
	var common: int = 45
	var rare: int = 95
	if engine == &"emerald" and not events.party.is_empty() and not bool(events.party[0]["egg"]) and Gen3Mon.ability(data, events.party[0]) == 14:
		common = 20
		rare = 80
	if int(items[0]) == int(items[1]) and int(items[0]) != 0:
		mon["item"] = int(items[0])
	elif roll >= common:
		mon["item"] = int(items[0]) if roll < rare else int(items[1])


func _trainer(out: Dictionary, request: Dictionary) -> void:
	var first: int = int(request["opponent_a"])
	var second: int = int(request["opponent_b"])
	var row: Dictionary = data.trainer_party(first)
	var foes: Array[Dictionary] = Gen3Mon.trainer_party(data, first, events.random)
	out["trainer_a"] = first
	out["flags"] = TRAINER | (DOUBLE if bool(row.get("double_battle", false)) else 0)
	var opening: Gen3TrainerBattle = field.host.battle
	if engine == &"firered" and not request.has("mod_tag") and opening.mode == Gen3TrainerBattle.Mode.FACILITY_OR_EARLY_RIVAL:
		out["rival_flags"] = opening.rival_flags
		out["flags"] |= FIRST_BATTLE if opening.rival_flags & RIVAL_TUTORIAL != 0 else 0
	if second != 0:
		out["trainer_b"] = second
		out["flags"] |= DOUBLE | TWO_OPPONENTS
		foes = _pair(foes, Gen3Mon.trainer_party(data, second, events.random))
	if request.get("style", "") == Gen3BattleSpecials.STEVEN:
		out["flags"] |= PARTNER
		out["partner"] = {"trainer": STEVEN, "party": _steven_party()}
	out["enemy"] = foes
	for key: String in ["defeat_a", "defeat_b", "victory"]:
		var name: String = {"defeat_a": "defeat_text_a", "defeat_b": "defeat_text_b", "victory": "victory_text"}[key]
		out[name] = field.host.services.speech(int(request[key]))
	out["defeat_text_a"] = row.get("lost", out["defeat_text_a"])
	if String(row.get("won", "")) != "":
		out["won"] = row["won"]
	var voice: StringName = VOICES[field.host.text_color() & 3]
	out["speech_fonts"] = [voice, voice]
	var kind: String = CLASSES[engine].get(int(row.get("class", -1)), "trainer")
	if kind == "rival" and String(row.get("name", "")) == WALLY:
		kind = "trainer"
	out["music"] = SONGS[engine][kind]
	out["transition"] = _trainer_transition(first, row, 2 if out["flags"] & DOUBLE != 0 else 1)


func _facility(out: Dictionary, foe: Dictionary) -> void: # Whom no row of `gTrainers` describes: a name, `class`, `class_name`, `picture` and `party`, with the `flags` of where they fight, and in FireRed what each of a pair says and in which font.
	out["opponent"] = foe
	out["flags"] = TRAINER | int(foe.get("flags", BATTLE_TOWER)) | (DOUBLE if bool(foe.get("double", false)) else 0)
	out["enemy"] = foe["party"]
	out["defeat_text_a"] = foe.get("lose", "")
	out["victory_text"] = foe.get("win", "")
	if foe.has("ai_flags"):
		out["ai_flags"] = foe["ai_flags"]
	if foe.has("second"):
		var second: Dictionary = foe["second"]
		out["flags"] |= DOUBLE | TWO_OPPONENTS
		out["enemy"] = _pair(foe["party"], second["party"])
		out["defeat_text_b"] = second.get("lose", "")
		out["victory_text_b"] = second.get("win", "")
	if foe.has("partner"):
		out["flags"] |= PARTNER
		out["partner"] = foe["partner"]
	out["music"] = _facility_song(foe)
	out["transition"] = _facility_transition(out["flags"], int(foe["party"][0]["level"]))
	out.merge(foe.get("speeches", {}), true)


func _facility_transition(flags: int, level: int) -> String: # `GetSpecialBattleTransition`, before Emerald `BattleSetup_GetBattleTowerBattleTransition`.
	if engine != &"emerald" or flags & (Gen3BattleState.Type.SECRET_BASE | TRAINER_TOWER) != 0:
		return "pokeballs_trail" if level < party_levels(1) else "big_pokeball"
	var list: Array = FRONTIER_TRANSITIONS.get(flags & (Gen3BattleState.Type.DOME | Gen3BattleState.Type.PYRAMID), FRONTIER_TRANSITIONS[0])
	return list[events.random.next() % list.size()]


func _facility_song(foe: Dictionary) -> int: # `GetTrainerBattleSong` goes by the class even here.
	if engine == &"emerald" and int(foe["class"]) in BRAIN_CLASSES:
		return BRAIN_SONG
	return SONGS[engine].get(CLASSES[engine].get(int(foe["class"]), "trainer") if engine == &"emerald" else "trainer", SONGS[engine]["trainer"])


static func _pair(first: Array[Dictionary], second: Array[Dictionary]) -> Array[Dictionary]: # Two trainers' teams, the second's from the fourth place on.
	var out: Array[Dictionary] = first.slice(0, 3)
	out.resize(3)
	out.append_array(second.slice(0, 3))
	return out


func _steven_party() -> Array[Dictionary]: # `FillPartnerParty`, which draws for each nature and then uses the loop's counter as the personality.
	var table: PackedByteArray = data.gen3_assets(&"mon").bytes("steven_mons")
	var out: Array[Dictionary] = []
	for index: int in table.size() / STEVEN_ROW:
		var at: int = index * STEVEN_ROW
		var moves: Array = range(4).map(func(slot: int) -> int: return table.decode_u16(at + 12 + slot * 2))
		var mon: Dictionary = Gen3Mon.create(data, data.gen3_species_number(table.decode_u16(at)), table[at + 3], events.random, {"iv": table[at + 2],
			"personality": index, "ot_id": STEVEN_OT_ID, "ot_name": String(data.trainer_party(STEVEN).get("name", "")), "moves": moves})
		mon["evs"] = Array(table.slice(at + 5, at + 11))
		Gen3Mon.calculate_stats(data, mon)
		mon["hp"] = Gen3Mon.max_hp(mon)
		out.append(mon)
	return out


func _trainer_transition(number: int, row: Dictionary, count: int) -> String:
	var trainer_class: int = int(row.get("class", -1))
	if trainer_class == ELITE_FOUR[engine]:
		return MUGSHOTS[engine].get(number, "champion")
	if CLASSES[engine].get(trainer_class, "") == "champion":
		return "champion"
	if engine == &"emerald" and trainer_class in MAGMA_CLASSES:
		return "magma"
	if engine == &"emerald" and trainer_class in AQUA_CLASSES:
		return "aqua"
	var sum: int = 0
	for mon: Dictionary in (row["party"] as Array).slice(0, count):
		sum += int(mon["level"])
	return TRAINER_TRANSITIONS[place()][int(sum & 0xFF >= party_levels(count))]


func party_levels(count: int) -> int: # `GetSumOfPlayerPartyLevel`, a byte.
	var able: Array = events.party.filter(func(mon: Dictionary) -> bool: return not bool(mon["egg"]) and int(mon["hp"]) != 0)
	return able.slice(0, count).reduce(func(sum: int, mon: Dictionary) -> int: return sum + int(mon["level"]), 0) & 0xFF


func _behavior() -> int:
	var at: Vector2i = field.host.avatar.object().current
	return field.host.objects.camera.grid.behavior_at(at.x, at.y) & 0xFF


func place() -> Place: # `GetBattleTransitionTypeByMap`.
	if events.flash_level != 0:
		return Place.FLASH
	if data.world_surfable(_behavior()):
		return Place.WATER
	match int(field.host.objects.camera.header.get("map_type", 0)):
		UNDERGROUND: return Place.CAVE
		UNDERWATER: return Place.WATER
	return Place.NORMAL


func terrain() -> Terrain: # `BattleSetup_GetEnvironmentId`.
	var behavior: int = _behavior()
	if behavior in TALL_GRASS[engine]:
		return Terrain.GRASS
	if behavior == LONG_GRASS and engine != &"firered":
		return Terrain.LONG_GRASS
	if behavior in SAND[engine]:
		return Terrain.SAND
	var water: bool = data.world_surfable(behavior)
	var type: int = int(field.host.objects.camera.header.get("map_type", 0))
	if type == UNDERGROUND:
		return Terrain.BUILDING if behavior == INDOOR_ENCOUNTER else (Terrain.POND if water else Terrain.CAVE)
	if type in INDOORS:
		return Terrain.BUILDING
	if type == UNDERWATER:
		return Terrain.UNDERWATER
	if type == OCEAN_ROUTE:
		return Terrain.WATER if water else Terrain.PLAIN
	if water:
		return Terrain.WATER if behavior in DEEP_WATER[engine] else Terrain.POND
	if behavior == MOUNTAIN_TOP:
		return Terrain.MOUNTAIN
	return Terrain.PLAIN if engine == &"firered" else _hoenn_terrain(behavior)


func _hoenn_terrain(behavior: int) -> Terrain:
	if field.host.avatar.flags & Gen3PlayerAvatar.Flag.SURFING != 0:
		if behavior in POND_BRIDGES:
			return Terrain.POND
		if behavior == OCEAN_BRIDGE:
			return Terrain.WATER
	var camera: Gen3FieldCamera = field.host.objects.camera
	return Terrain.SAND if Vector2i(camera.group, camera.number) == ROUTE_113 or events.weather == SANDSTORM else Terrain.PLAIN
