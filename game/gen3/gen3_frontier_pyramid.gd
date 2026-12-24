class_name Gen3FrontierPyramid
extends Gen3FrontierDome # battle_pyramid.c: seven dark floors of trainers, items and wild Pokémon, found through by touch, and the bag that comes along.

enum Hint { WAY_OUT, ITEMS, TRAINERS } # `HINT_*`; those after are the way out from afar, and the last two in turn from close by.

const PYRAMID_ROWS: Dictionary = {
	"CallBattlePyramidFunction": [&"_ask_at", "pyramid", [&"_begin_pyramid", &"_tell_pyramid", &"_set_pyramid", &"_save_pike", &"_draw_prize", &"_give_prize", &"_seed_floor",
		&"_find_item", &"_hide_item", &"_nothing", &"_show_hint", &"_raise_floors", &"_tell_where", &"_light", &"_clear_items", &"_nothing", &"_nothing", &"_bring_back"]],
	"GetBattlePyramidHint": [&"_tell_misfortune"], "DoBattlePyramidMonsHaveHeldItem": [&"_tell_whether_held"], "TryStoreHeldItemsInPyramidBag": [&"_store_items"],
	"ChooseItemsToTossFromPyramidBag": [&"_sort_out", "ChooseItemsToTossFromPyramidBag"], "BattlePyramidChooseMonHeldItems": [&"_sort_out", "BattlePyramidChooseMonHeldItems"],
}
const FLOOR_LAYOUT: int = 361
const TOP_LAYOUT: int = 378
const PRIZE: int = 0 # `PYRAMID_DATA_*`.
const PYRAMID_STREAK: int = 1
const PYRAMID_LIVE: int = 2
const STREAK_AT: int = 3 # Then the open level's, then whether either is still running.
const LIVE_AT: int = 5
const BEATEN: int = 7
const MOST_FLOORS: int = 999
const WILD_ROUNDS: int = 20 # `TOTAL_PYRAMID_ROUNDS`.
const ROUND_ITEMS: int = 10
const FLOOR_ODDS: int = 9
const AWAY: int = 0x7FFF # Where a ball taken is put.
const VAR_ITEM: int = 0x8000
const WANDER: int = 2 # `MOVEMENT_TYPE_WANDER_AROUND`.
const HINTS: int = 21 # To a way of speaking.
const HINTS_AT: Array[int] = [0, 4, 13] # By [enum Hint].
const NEAR: int = 8 # A step of the distances from which the way out is told.
const VAR_PLAYING: int = 0x400E # `VAR_TEMP_PLAYING_PYRAMID_MUSIC`.
const WIDEST: int = 120
const LIGHT_GROWS: int = 1 # `PYRAMID_LIGHT_INCR_RADIUS`.
const PYRAMID_WILD_LEVELS: int = 0x7D0
const PYRAMID_WILD_KINDS: int = 8
const ANY_ABILITY: int = 2
const STRONG_STREAK: int = 140
const MALE_SONG: int = 0
const FLOORS_NAMED: int = 7
const MAZE_TRAINERS: int = 8 # `MAX_PYRAMID_TRAINERS`.
const MISREAD_FROM: int = 43 # Past the streaks in the save, by level: `rentalMons`, six words each.


func rows() -> Dictionary:
	return super().merged(PYRAMID_ROWS, true)


static func maze(from: Gen3EventData) -> Dictionary: # `pyramidRandoms` and what else the save keeps of the floor under way.
	var kept: Dictionary = of(from)["pyramid"]
	kept.merge({"randoms": [0, 0, 0, 0], "beaten": 0, "light": 0})
	return kept


func _maze() -> Gen3PyramidFloor:
	return Gen3PyramidFloor.new(data, mini(_room(), FLOORS_NAMED - 1), maze(events)["randoms"])


func _round() -> int:
	return _streak() / BATTLES % WILD_ROUNDS


func _begin_pyramid() -> void: # `InitPyramidChallenge`: a new streak starts with a bag of its own.
	var running: bool = of(events)["streaks_live"].has(_here())
	_begin_pike()
	if not running:
		Gen3PyramidBag.fill(events)
	events.bag.places.erase(&"pyramid")


func _tell_pyramid() -> void:
	var field: int = events.var_get(0x8005)
	match field:
		PRIZE: _tell_prize()
		PYRAMID_STREAK: result(_streak())
		PYRAMID_LIVE: result(int(of(events)["streaks_live"].has(_here())))
		_ when field < LIVE_AT: result(int(of(events)["streaks_won"].get(key(Site.PYRAMID, Mode.SINGLES, field - STREAK_AT), 0)))
		_: result(int(of(events)["streaks_live"].has(key(Site.PYRAMID, Mode.SINGLES, field - LIVE_AT))))


func _set_pyramid() -> void:
	match events.var_get(0x8005):
		PRIZE: _set_prize()
		PYRAMID_STREAK: of(events)["streaks_won"][_here()] = mini(events.var_get(0x8006), MOST_FLOORS)
		PYRAMID_LIVE: _set_live()
		BEATEN: maze(events)["beaten"] = events.var_get(0x8006)


func _seed_floor() -> void:
	maze(events).merge({"randoms": range(4).map(func(_index: int) -> int: return events.random.next()), "beaten": 0}, true)


func _raise_streak() -> void:
	super()
	if _site() == Site.PYRAMID:
		of(events)["streaks_won"][_here()] = mini(_streak(), MOST_FLOORS)


func _raise_floors() -> void: # `UpdatePyramidWinStreak`.
	_raise_streak()
	_raise_records()


func _find_item() -> void: # `SetPickupItem`: the floor's own numbers tell what is in each ball.
	var index: int = events.var_get(Gen3ScriptHost.VAR_LAST_TALKED) - _maze().trainers - 1
	var value: int = int(maze(events)["randoms"][index / 2])
	var roll: int = 0
	for draw: int in index + 1:
		value = (value * 1103515245 + 24691) & 0xFFFFFFFF
		roll = (value >> 16) % 100
	events.var_set(VAR_ITEM, _item_at(_round(), _odds_of("pyramid_item_odds", mini(_room(), FLOORS_NAMED - 1) * FLOOR_ODDS, roll)))
	events.var_set(VAR_ITEM + 1, 1)


func _odds_of(table: String, first: int, roll: int) -> int:
	var odds: PackedByteArray = _assets.bytes(table)
	while (first + 1) * 2 < odds.size() and roll >= odds[first * 2]:
		first += 1
	return odds[first * 2 + 1]


func _item_at(set_of: int, index: int) -> int:
	return _assets.bytes("pyramid_items").decode_u16(((int(int(of(events)["level_mode"]) != 0) * WILD_ROUNDS + set_of) * ROUND_ITEMS + index) * 2)


func _hide_item() -> void:
	for template: Dictionary in avatar.objects.templates:
		if int(template["local_id"]) == events.var_get(Gen3ScriptHost.VAR_LAST_TALKED):
			template.merge({"x": AWAY, "y": AWAY}, true)


func _tell_where() -> void: # `PYRAMID_LOCATION_*`: neither, on a floor, at the top.
	result(int(_layout() == FLOOR_LAYOUT) + 2 * int(_layout() == TOP_LAYOUT))


func _light() -> void: # `UpdatePyramidLightRadius`: set at once, or a step wider each time a script's loop asks.
	var kept: Dictionary = maze(events)
	if events.var_get(0x8006) != LIGHT_GROWS:
		kept["light"] = events.var_get(0x8005)
		return
	var asked: int = events.var_get(Gen3ScriptServices.VAR_RESULT)
	if asked == 0 and not avatar.objects.sprites.palette.fade_active:
		if int(kept["light"]) < WIDEST:
			requests.append({"kind": "sound", "id": events.var_get(0x8007)})
		result(1)
	elif asked == 1:
		var left: int = events.var_get(0x8005)
		events.var_set(0x8005, maxi(left - 1, 0))
		result(2 if left == 0 or int(kept["light"]) >= WIDEST else 1)
		kept["light"] = mini(int(kept["light"]) + int(left != 0), WIDEST)
		requests.append({"kind": "setflashradius", "operands": [kept["light"]]})


func _clear_items() -> void: # From the chosen three's own places in the whole party.
	for index: Variant in of(events)["chosen"]:
		if int(index) < events.party.size():
			events.party[int(index)]["item"] = 0


func _bring_back() -> void: # `RestorePyramidPlayerParty`: the three may have changed places since they were chosen, and are told apart by their species.
	var chosen: Array = (of(events)["chosen"] as Array).slice(0, TEAM)
	var order: Array = chosen.duplicate()
	for index: Variant in chosen:
		var species: int = int(events.saved_party[int(index)]["species"])
		for place: int in mini(TEAM, events.party.size()):
			if int(events.party[place]["species"]) == species:
				order[place] = int(index)
				break
	_forget_sketched(order)
	of(events)["chosen"] = order


func _sort_out(page: String) -> void: # The script goes on under the fade, so its next line is never read.
	screen(page)
	waits = false


func _tell_misfortune() -> void: # `GetBattlePyramidHint`, by the streak.
	result(events.var_get(0x8004) / BATTLES % WILD_ROUNDS)


func _is_maze() -> bool:
	return _layout() == FLOOR_LAYOUT


func entrance(map: Vector2i, at: Vector2i) -> Vector2i:
	return _maze().way_in() if int(data.world_map_header(map.x, map.y).get("layout_id", 0)) == FLOOR_LAYOUT else at


func people(templates: Array) -> void: # Nobody comes twice on a floor.
	if not _is_maze():
		return
	_forget_trainers()
	var here: Gen3PyramidFloor = _maze()
	here.fill(func(place: int) -> int:
		_trainers()[place] = _unmet(place, _random_trainer.bind(_room(), int(_room() == BATTLES)))
		return _person(_class_of(int(_trainers()[place]))))
	templates.assign(here.people)
	_give_scripts(templates)


func _give_scripts(templates: Array) -> void: # `LoadBattlePyramidFloorObjectEventScripts`.
	for template: Dictionary in templates:
		if int(template["local_id"]) != 0:
			template["script_offset"] = data.world_native_script_offset("pyramid_item" if int(template["graphics_id"]) == Gen3PyramidFloor.ITEM_BALL else "pyramid_trainer")


func lay(grid: Gen3MapGrid) -> void:
	if _is_maze():
		_maze().lay(grid)


func floor_colors() -> PackedByteArray: # `SetPyramidFloorPalette`.
	return _assets.bytes("pyramid_colors").slice(_room() * 0x20, (_room() + 1) * 0x20) if _is_maze() else PackedByteArray()


func light() -> int:
	return int(maze(events)["light"]) if _in_pyramid() else 0


func map_name() -> String:
	return Gen3FieldAssets.texts(data, "pyramid_banners")[FLOORS_NAMED if not _is_maze() else _room()] if _in_pyramid() else ""


func floor_note() -> Dictionary: # `ShowPyramidFloorWindow`.
	if not _in_pyramid():
		return {}
	var number: int = mini(_room(), FLOORS_NAMED)
	return {"width": 12 if number == FLOORS_NAMED else 10, "text": Gen3Text.expand_placeholders(Gen3FieldAssets.texts(data, "pyramid_window")[0], {"STR_VAR_1": Gen3FieldAssets.texts(data, "pyramid_floor_names")[number]})}


func pause() -> void: # `PausePyramidChallenge`.
	_bring_back()
	of(events)["status"] = Status.PAUSED
	events.var_set(VAR_PLAYING, 0)
	events.party.assign(events.saved_party.duplicate(true))


func way_up() -> String: # The native script of the way out underfoot.
	return "pyramid_next_floor" if _is_maze() else ""


func keeps_trainers() -> bool:
	return _in_pyramid()


func _in_pyramid() -> bool: # `CurrentBattlePyramidLocation`.
	return HALLS.get(_layout(), &"") in [&"pyramid", &"pyramid_top"]


func trainer_of(local_id: int) -> int:
	return int(_trainers()[local_id - 1]) if _in_pyramid() and local_id in range(1, TRAINER_PLACES + 1) else -1


func has_fought(local_id: int) -> bool:
	return int(maze(events)["beaten"]) >> local_id - 1 & 1 != 0


func greeting(local_id: int) -> String:
	return _speech(trainer_of(local_id), "greet")


func song_of(number: int) -> int:
	return _entrance_song(_class_of(number))


func _entrance_song(facility: int) -> int: # `GetTrainerEncounterMusicIdInBattlePyramid`, whose table Trainer Hill repeats.
	var kind: int = _assets.bytes("class_numbers")[facility]
	var songs: PackedByteArray = _assets.bytes("pyramid_songs")
	for at: int in range(0, songs.size(), 4):
		if songs[at] == kind:
			return songs[at + 1]
	return MALE_SONG


func fight(pair: bool) -> Dictionary: # Each sends one Pokémon.
	events.var_set(VAR_PLAYING, 0)
	var first: Dictionary = _foe(battle.opponent_a, 1).merged({"flags": Gen3BattleState.Type.PYRAMID})
	if pair:
		first["second"] = _foe(battle.opponent_b, 1, first["party"])
	return first


func beaten(number: int, person: Gen3ObjectEvents.ObjectEvent) -> void: # `MarkPyramidTrainerAsBattled`, as the battle starts: from then on they wander about.
	for place: int in MAZE_TRAINERS:
		if int(_trainers()[place]) == number:
			maze(events)["beaten"] = int(maze(events)["beaten"]) | 1 << place
	Gen3ObjectEvents.set_trainer_movement_type(person, WANDER)
	person.initial = person.current
	var talked: int = events.var_get(Gen3ScriptHost.VAR_LAST_TALKED)
	if talked in range(1, avatar.objects.templates.size() + 1):
		avatar.objects.templates[talked - 1]["movement_type"] = WANDER


func opponent() -> Dictionary:
	if _site() == Site.PYRAMID:
		events.var_set(VAR_PLAYING, 0)
	return super()


func _show_hint() -> void: # `ShowPostBattleHintText`.
	var here: Gen3PyramidFloor = _maze()
	var camera: Gen3FieldCamera = avatar.objects.camera
	var person: Gen3ObjectEvents.ObjectEvent = avatar.objects.by_identity(events.var_get(Gen3ScriptHost.VAR_LAST_TALKED), camera.number, camera.group)
	var speakers: PackedByteArray = _assets.bytes("pyramid_speakers")
	var kind: int = _class_of(trainer_of(person.local_id))
	var way: int = 0
	for at: int in range(0, speakers.size(), 2):
		if speakers[at] == kind:
			way = speakers[at + 1]
			break
	var asked: int = _assets.bytes("pyramid_hint_kinds")[person.local_id - 1]
	var off: Vector2i = here.hatch() - (person.initial - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET)
	var told: int = Hint.WAY_OUT if maxi(absi(off.x), absi(off.y)) >= NEAR * ((asked - 1) / 2) else Hint.TRAINERS if asked % 2 == 1 else Hint.ITEMS
	var index: int = _side(off)
	if told == Hint.ITEMS:
		index = avatar.objects.templates.filter(func(row: Dictionary) -> bool: return int(row["graphics_id"]) == Gen3PyramidFloor.ITEM_BALL and int(row["x"]) != AWAY).size()
	elif told == Hint.TRAINERS:
		index = here.trainers - range(MAZE_TRAINERS).filter(func(place: int) -> bool: return has_fought(place + 1)).size()
	say(Gen3FieldAssets.texts(data, "pyramid_hints")[way * HINTS + HINTS_AT[told] + index])


static func _side(off: Vector2i) -> int: # Up, left, right or down.
	if off.x > 0 and off.y > 0:
		return 2 if off.x >= off.y else 3
	if off.x < 0 and off.y < 0:
		return 0 if off.x > off.y else 1
	if off.x == 0:
		return 3 if off.y > 0 else 0
	if off.y == 0:
		return 2 if off.x > 0 else 1
	if off.x < 0:
		return 3 if off.x + off.y > 0 else 1
	return 2 if off.x + off.y >= 0 else 0


func wild_floor() -> Dictionary: # `gBattlePyramidWildMonHeaders`, whose species are places among the round's.
	if not _is_maze():
		return super()
	var bytes: PackedByteArray = _assets.bytes("pyramid_wild_slots").slice(_room() * WILD_BYTES, (_room() + 1) * WILD_BYTES)
	return {"rate": bytes[48], "slots": _slots(bytes), "tune": _tune_pyramid_mon, "stench": Vector2i(3, 4)}


func _tune_pyramid_mon(place: int) -> Dictionary: # `GenerateBattlePyramidWildMon`.
	var bytes: PackedByteArray = _assets.bytes("pyramid_wild_mons")
	var open: bool = int(of(events)["level_mode"]) != 0
	var at: int = int(open) * PYRAMID_WILD_LEVELS + (_round() * PYRAMID_WILD_KINDS + place - 1) * WILD_ROW
	var species: int = data.gen3_species_number(bytes.decode_u16(at))
	var level: int = (_level() - bytes[at + 2] if open else bytes[at + 2]) - 5 + events.random.next() % 11
	var mon: Dictionary = {"species": species, "level": level, "flags": Gen3BattleState.Type.PYRAMID, "moves": range(4).map(func(slot: int) -> int: return bytes.decode_u16(at + 4 + slot * 2))}
	if bytes[at + 3] != ANY_ABILITY:
		mon["ability_num"] = bytes[at + 3]
	if _misread_streak(level) >= STRONG_STREAK:
		mon["iv"] = events.random.next() % 17 + 15
	events.var_set(VAR_PLAYING, 0)
	return mon


func _misread_streak(level: int) -> int: # The cartridge asks for the streak of the level itself, not of the level mode, and finds whoever the Battle Factory rented last.
	var rentals: Array = of(events)["rentals"]
	var word: int = level - MISREAD_FROM
	if word < 0 or word / 6 >= rentals.size() or (rentals[word / 6] as Array).is_empty():
		return 0
	var mon: Array = rentals[word / 6]
	return [int(mon[0]), 0, int(mon[2]) & 0xFFFF, int(mon[2]) >> 16, int(mon[1]) | int(mon[3]) << 8, 0][word % 6]


func rules() -> Dictionary: # What a battle here does otherwise: how it is run from, and what Pickup finds.
	if not _in_pyramid():
		return super()
	var set_of: int = mini(_streak() / BATTLES, WILD_ROUNDS - 1)
	return {"run": _maze().run_odds, "finds": range(ROUND_ITEMS).map(func(index: int) -> int: return _item_at(set_of, index)), "finds_odds": Array(_assets.bytes("pyramid_pickup_odds"))}


func _tell_whether_held() -> void: # `DoBattlePyramidMonsHaveHeldItem`.
	result(int(_team_of_three().any(func(mon: Dictionary) -> bool: return int(mon["item"]) != 0)))


func _store_items() -> void: # `TryStoreHeldItemsInPyramidBag`: all of them or none.
	var held: Array = _team_of_three().filter(func(mon: Dictionary) -> bool: return int(mon["item"]) != 0)
	var before: Array = Gen3PyramidBag.slots(events).duplicate(true)
	for mon: Dictionary in held:
		if not Gen3PyramidBag.add(events, int(mon["item"]), 1):
			Gen3PyramidBag.slots(events).assign(before)
			result(1)
			return
	for mon: Dictionary in held:
		mon["item"] = 0
	result(0)
