extends GutTest

const Challenge = Gen3TrainerTower.Challenge
const FLOOR_BYTES: int = Gen3TrainerTowerAssets.FLOOR_BYTES
const SAILOR: int = 40 # Facility classes: one of the single trainers,
const TWINS: int = 41 # a pair,
const NOBODY: int = 42 # and one with no look.
const HP_UP: int = 63
const NONE: Array[int] = []

var data: Gen3FieldFixture
var field: Gen3FieldScreen
var events: Gen3EventData
var tower: Gen3TrainerTower
var laid_out: Array[int] = []


func before_each() -> void:
	data = Gen3FieldFixture.cartridge_with_maps(RomRegistry.FIRERED).with_text()
	data.sections[&"trainer_tower"] = Gen3Assets.from_runs(_runs())
	data.sections[&"ui"] = Gen3Assets.from_runs({"font_normal": _bytes(0x8000), "font_normal_widths": _bytes(0x200, 6), "text_palette": _bytes(0xA0), "frame_0": _bytes(288), "frame_palette_0": _bytes(32)})
	field = Gen3FieldScreen.open(data, 0, 0, Vector2i(3, 3), 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT)
	events = field.host.objects.events
	events.bag = Gen3Bag.new(data, events)
	events.party.assign([Gen3MenuFixture.mon("LOW", {"level": 30}), Gen3MenuFixture.mon("HIGH", {"level": 55}), Gen3MenuFixture.mon("EGG", {"level": 90, "egg": true})])
	tower = field.host.trainer_tower
	laid_out = []
	tower.set_layout = func(id: int) -> void: laid_out.append(id)
	_stand_on(1)


func _bytes(size: int, value: int = 0) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	out.fill(value)
	return out


func _runs() -> Dictionary: # Every challenge has a single floor, a double one, then knockout ones.
	var floors: PackedByteArray = _bytes(FLOOR_BYTES * 32)
	for index: int in 32:
		var at: int = index * FLOOR_BYTES
		var kind: int = mini(index % 8, 2)
		floors[at + 1] = 8
		floors[at + 2] = kind
		floors[at + 3] = 1
		for trainer: int in 3:
			_put_trainer(floors, at + 4 + trainer * Gen3TrainerTower.TRAINER_BYTES, [SAILOR, TWINS, NOBODY][kind], trainer)
	var layouts: PackedByteArray = _bytes(48)
	for at: int in 24:
		layouts.encode_u16(at * 2, 500 + at)
	var pictures: PackedByteArray = _bytes(0x96)
	pictures[SAILOR] = 9
	var classes: PackedByteArray = _bytes(0x96)
	classes[SAILOR] = 2
	var names: PackedByteArray = _bytes(13 * 4, 0xFF)
	var sailor: PackedByteArray = Gen3Text.encode("SAILOR")
	for at: int in sailor.size():
		names[26 + at] = sailor[at]
	return {"header": PackedByteArray([8, 7, 0, 0, 0, 0, 0, 0]), "floors": floors, "layouts": layouts, "pictures": pictures, "classes": classes, "class_names": names,
		"single_looks": PackedByteArray([33, SAILOR, 1, 0]), "double_looks": PackedByteArray([51, 52, TWINS, 1, 0, 0, 0, 0]), "class_music": PackedByteArray([2, 1, 0, 0]),
		"music": PackedByteArray([10, 1, 11, 1]), "prizes": PackedByteArray([1, 0, HP_UP, 0]), "single_mons": PackedByteArray(range(16).map(func(at: int) -> int: return [0, 2, 1, 3][at % 4])),
		"double_mons": PackedByteArray(range(16).map(func(at: int) -> int: return at % 2 * 4)), "knockout_mons": PackedByteArray(range(24).map(func(at: int) -> int: return at % 3 * 2)),
		"board_tiles": _bytes(0xC0), "board_palette": _bytes(32), "board_map": _bytes(0x800)}


func _put_trainer(floors: PackedByteArray, at: int, facility: int, trainer: int) -> void:
	var name: PackedByteArray = Gen3Text.encode("FOE%d" % trainer)
	for letter: int in name.size():
		floors[at + letter] = name[letter]
	floors[at + 11] = facility
	for speech: int in 4:
		for word: int in 6:
			floors.encode_u16(at + 14 + speech * 12 + word * 2, (speech + 1) << 9 | trainer)
	for slot: int in 6:
		var mon: int = at + 0x40 + slot * 44
		floors.encode_u16(mon, 1 + slot + trainer * 10)
		floors.encode_u16(mon + 2, 200)
		floors.encode_u16(mon + 4, 33)
		floors.encode_u16(mon + 6, 45)
		floors[mon + 13] = 0b1001
		floors[mon + 14] = 252
		floors.encode_u32(mon + 24, 31 | 7 << 25 | 1 << 31)
		floors.encode_u32(mon + 28, 0x1234)
		floors[mon + 32] = 0xFF
		floors[mon + 43] = 200


func _stand_on(storey: int) -> void: # 0 is the lobby and 9 the roof.
	data._world_headers["0:0"]["layout_id"] = Gen3TrainerTower.LAYOUT_LOBBY + storey


func _ask(function: int, argument: int = 0, trainer: int = 0) -> int:
	events.var_set(0x8004, function)
	events.var_set(0x8005, argument)
	events.var_set(0x8006, trainer)
	tower.run("CallTrainerTowerFunc")
	return events.var_get(Gen3ScriptServices.VAR_RESULT)


func _start(challenge: int) -> void:
	_ask(6, challenge)


func test_each_floor_is_laid_out_and_peopled_by_its_own_kind() -> void:
	assert_eq(_ask(0), Challenge.SINGLE)
	assert_eq(events.var_get(0x4011), 33)
	_stand_on(2)
	assert_eq(_ask(0), Challenge.DOUBLE)
	assert_eq([events.var_get(0x4010), events.var_get(0x4013)], [51, 52])
	_stand_on(3)
	assert_eq(_ask(0), Challenge.KNOCKOUT)
	assert_eq([events.var_get(0x4012), events.var_get(0x4010), events.var_get(0x4011)], [18, 18, 18], "A class without a look is a YOUNGSTER.")
	_stand_on(9)
	assert_eq(_ask(0), Gen3TrainerTower.NO_FLOOR)
	assert_eq(laid_out, [500, 504, 508, Gen3TrainerTower.LAYOUT_ROOF] as Array[int])


func test_only_the_next_floor_up_is_still_to_be_won() -> void:
	_start(0)
	assert_eq(_ask(5), 0)
	_stand_on(2)
	assert_eq(_ask(5), 1)
	_ask(4)
	assert_eq(_ask(5), 0)
	_stand_on(1)
	assert_eq(_ask(5), 1)


func test_the_clock_runs_from_the_start_until_the_owner_is_met() -> void:
	Gen3TrainerTower.tick(events)
	assert_eq(int(Gen3TrainerTower.record(events)["timer"]), 0)
	_start(1)
	for frame: int in 3700:
		Gen3TrainerTower.tick(events)
	_ask(13)
	assert_eq(field.host.services.strings, [" 1", " 1", "67"] as Array[String])
	field.host.run_map_script(Gen3FieldScreen.MAP_SCRIPT_ON_RESUME)
	assert_false(events.tower_clock, "Every map stops it, and the tower's own start it again.")
	_ask(10)
	assert_true(events.tower_clock)
	assert_eq(_ask(7), 0)
	_ask(10)
	assert_false(events.tower_clock)
	assert_eq(_ask(20), 1)


func test_the_clock_stands_still_at_an_hour() -> void:
	_start(0)
	Gen3TrainerTower.record(events)["timer"] = Gen3TrainerTower.MOST_TIME + 5
	_ask(13)
	assert_eq(field.host.services.strings, ["59", "59", "99"] as Array[String])
	assert_false(events.tower_clock)


func test_the_owner_gives_one_prize_and_keeps_the_best_time() -> void:
	_start(0)
	Gen3TrainerTower.record(events)["timer"] = 5000
	assert_eq(_ask(7), 0)
	assert_eq(_ask(8), 0)
	assert_true(events.bag.has(HP_UP, 1))
	assert_eq(field.host.services.strings[1], "ITEM%d" % HP_UP)
	assert_eq(_ask(9), 0)
	assert_eq(_ask(9), 2)
	assert_eq(_ask(7), 2, "He has nothing more to say.")
	_start(0)
	Gen3TrainerTower.record(events)["timer"] = 6000
	assert_eq(_ask(7), 0)
	assert_eq(_ask(8), 2)
	assert_eq(_ask(9), 1)
	assert_eq(int(Gen3TrainerTower.record(events)["best"]), 5000)


func test_each_challenge_has_a_record_of_its_own_that_a_save_keeps() -> void:
	_start(2)
	_ask(4)
	Gen3TrainerTower.record(events)["best"] = 1234
	var back := Gen3EventData.new(RomRegistry.FIRERED)
	back.from_row(data, JSON.parse_string(JSON.stringify(events.to_row())))
	assert_eq(Gen3TrainerTower.record(back), Gen3TrainerTower.record(events))
	assert_eq(int(Gen3TrainerTower.record(back, 0)["best"]), Gen3TrainerTower.MOST_TIME)
	assert_eq(int(Gen3TrainerTower.record(back)["cleared"]), 1)


func test_another_set_of_floors_voids_the_record() -> void:
	Gen3TrainerTower.record(events).merge({"set": 3, "best": 10, "prize": true}, true)
	_ask(12)
	assert_eq([int(Gen3TrainerTower.record(events)["best"]), Gen3TrainerTower.record(events)["prize"]], [Gen3TrainerTower.MOST_TIME, false])


func test_a_defeat_is_told_once() -> void:
	assert_eq(_ask(12), 2)
	_ask(11)
	assert_eq(_ask(12), 0)
	assert_eq(_ask(12), 2)


func test_speeches_are_made_of_words_in_the_speakers_voice() -> void:
	_ask(1, Gen3TrainerTower.Speech.INTRO)
	assert_eq(field.host.services.field_text, "WORD 1 0 WORD 1 0 WORD 1 0\nWORD 1 0 WORD 1 0 WORD 1 0")
	assert_eq(events.var_get(Gen3TrainerTower.VAR_TEXT_COLOR), 1)
	data.sections[&"ui"] = Gen3Assets.from_runs({"font_normal": _bytes(0x8000), "font_normal_widths": _bytes(0x200, 8)})
	_ask(1, Gen3TrainerTower.Speech.AFTER)
	assert_eq(field.host.services.field_text, "WORD 4 0 WORD 4 0\nWORD 4 0 WORD 4 0<PROMPT_SCROLL>WORD 4 0 WORD 4 0", "Too wide for the box in two lines.")


func test_a_team_goes_by_the_floors_won_at_the_best_level_of_the_party() -> void:
	_start(0)
	var foe: Dictionary = tower.opponent()
	assert_eq([foe["name"], foe["class"], foe["class_name"], foe["picture"]], ["FOE0", 2, "SAILOR", 9])
	assert_eq(foe["party"].map(func(mon: Dictionary) -> int: return mon["species"]), [1, 3])
	_ask(4)
	assert_eq(tower.opponent()["party"].map(func(mon: Dictionary) -> int: return mon["species"]), [2, 4])
	var mon: Dictionary = foe["party"][0]
	assert_eq([mon["level"], mon["item"], mon["moves"], mon["pp_ups"], mon["friendship"], mon["ability_num"], mon["personality"]], [55, 200, [33, 45], [1, 2], 200, 1, 0x1234])
	assert_eq([mon["ivs"], mon["evs"]], [[31, 0, 0, 0, 0, 7], [252, 0, 0, 0, 0, 0]])
	assert_eq(mon["hp"], Gen3Mon.max_hp(mon))


func test_a_pair_sends_one_each_and_both_speak() -> void:
	_start(0)
	_stand_on(2)
	var setup: Dictionary = Gen3BattleSetup.new(field).build({"kind": "trainer_battle", "opponent": tower.opponent()})
	assert_eq(setup["flags"], Gen3Battle.Type.TRAINER | Gen3Battle.Type.TRAINER_TOWER | Gen3Battle.Type.DOUBLE)
	assert_eq(setup["enemy"].map(func(mon: Dictionary) -> int: return mon["species"]), [1, 15])
	assert_eq(setup["speech_fonts"], [Gen3Font.FEMALE, Gen3Font.MALE])
	assert_string_starts_with(setup["defeat_text_b"], "WORD 3 1")
	assert_string_starts_with(setup["victory_text_b"], "WORD 2 1")


func test_the_battle_is_the_towers_own_and_hands_its_outcome_to_the_script() -> void:
	events.var_set(Gen3TrainerTower.VAR_FOE, 2)
	_stand_on(3)
	_ask(2)
	assert_true(tower.waits)
	var setup: Dictionary = Gen3BattleSetup.new(field).build(tower.requests[0])
	assert_eq(setup["flags"], Gen3Battle.Type.TRAINER | Gen3Battle.Type.TRAINER_TOWER)
	assert_eq(setup["opponent"]["name"], "FOE2")
	assert_eq(setup["transition"], "big_pokeball")
	assert_eq(field.host.finish_battle(Gen3TrainerBattle.Outcome.LOST), [] as Array[Dictionary], "Nobody blacks out here.")
	assert_eq(events.var_get(Gen3ScriptServices.VAR_RESULT), Gen3TrainerBattle.Outcome.LOST)


func test_a_trainers_song_goes_by_his_class() -> void:
	_ask(19)
	assert_eq(tower.requests, [{"kind": "play_song", "id": 0x10B}] as Array[Dictionary])


func test_the_board_shows_until_a_button_is_pressed() -> void:
	var board := Gen3BattleRecordsScreen.new(data, events, {"tower": true})
	Gen3MenuFixture.settle(board)
	assert_false(board.finished)
	Gen3MenuFixture.step(board, PokeButton.A)
	assert_true(board.finished)
	assert_eq(board.take_sounds(), [{"kind": "sound", "name": "select"}] as Array[Dictionary])
