extends GutTest

const NONE: Array[int] = []
const PRESS: Array[int] = [PokeButton.A]
const HERE: int = 1 # The map sections of the player's town,
const AWAY: int = 2 # and of the next.
const TOWN: Dictionary = {"map_type": 1, "region_map_section": HERE}
const LUCKY: int = 0
const UNLUCKY: int = 4 # Of ten, but not for a Pokémon that draws lightning.
const LONGEST: int = 2000


class Rolled extends Gen3Random: # Always the same number.
	func next() -> int:
		return value


class Cartridge extends Gen3FieldFixture:
	var charged: bool = false


	func species(number: int) -> Dictionary:
		return super(number).merged({"abilities": [Gen3Ringer.LIGHTNING_ROD, 0]} if charged else {}, true)


	func trainer(number: int) -> Dictionary:
		return {"name": "T%d" % number, "party": []}


var data: Cartridge
var events: Gen3EventData
var game: Gen3Game


func before_each() -> void: # The first of two trainers lives next door, the second right here.
	data = Cartridge.new()
	var plain: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(RomRegistry.EMERALD)
	for name: String in ["id", "generation", "_sections", "_world_tilesets", "_world_headers", "_world_scripts"]:
		data.set(name, plain.get(name))
	var rows := PackedByteArray()
	var callers := PackedByteArray()
	for row: int in 2:
		for value: int in [row + 1, 0, 0, 0, 0, 0, 1 - row, 0]:
			rows.append_array([value, 0])
		for value: int in [row + 1, 0, 0x101, 0x101, 0x101, 0x101, 0, 0x101, 0x201, 0]:
			callers.append_array([value & 0xFF, value >> 8])
	var plain_words: PackedByteArray = PackedByteArray([0xFF, 0xFF, 0xFF]) + Gen3Text.encode("HI")
	data.sections[&"match_call"] = Gen3Assets.from_runs({"rematches": rows, "callers": callers, "say_battle_1_1": plain_words, "say_general_1_1": plain_words,
		"say_request_1_1": plain_words, "say_request_2_1": plain_words, "ring_tiles": Gen3MenuFixture._blank(0x1000), "ring_palette": Gen3MenuFixture._blank(0x20),
		"call_frame_tiles": Gen3MenuFixture._blank(0x100), "call_frame_palette": Gen3MenuFixture._blank(0x20)})
	events = Gen3EventData.new(RomRegistry.EMERALD)
	events.random = Rolled.new()
	events.party.assign([Gen3MenuFixture.mon("PAL")])
	events.flag_set(Gen3Rematches.HAS_MATCH_CALL)
	events.registered_trainers[1] = true
	game = Gen3Game.new(Gen3FieldScreen.open(data, 0, 0, Vector2i(3, 3), 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT, -1, events))
	for frame: int in 60:
		game.frame(NONE, NONE)


func _walk(header: Dictionary = TOWN, steps: int = Gen3Ringer.STEPS) -> int: # Whoever rings on the last of [param steps].
	var ringer := Gen3Ringer.new(data, events, Gen3Rematches.new(data, events))
	for step: int in steps - 1:
		assert_eq(ringer.step(header), Gen3Rematches.NOBODY)
	return ringer.step(header)


func _let_pass(minutes: int) -> void:
	events.clock_offset -= minutes * 60


func _until(ready: Callable, answering: bool) -> void:
	for frame: int in LONGEST:
		if ready.call():
			return
		game.frame(NONE, PRESS if answering and frame % 10 == 0 else NONE)
	fail_test("The call never got there.")


func test_a_registered_trainer_rings_on_the_tenth_step() -> void:
	assert_eq(_walk(), 0)
	assert_eq(_walk(TOWN, Gen3Ringer.STEPS - 1), Gen3Rematches.NOBODY)
	events.flag_clear(Gen3Rematches.HAS_MATCH_CALL)
	assert_eq(_walk(), Gen3Rematches.NOBODY)


func test_ten_minutes_pass_between_two_chances() -> void:
	var ringer := Gen3Ringer.new(data, events, Gen3Rematches.new(data, events))
	var heard: Array = []
	for minutes: int in [0, 5, 6]:
		_let_pass(minutes)
		for step: int in Gen3Ringer.STEPS:
			var caller: int = ringer.step(TOWN)
			if step == Gen3Ringer.STEPS - 1:
				heard.append(caller)
	assert_eq(heard, [0, Gen3Rematches.NOBODY, 0])


func test_a_pokemon_that_draws_lightning_draws_calls() -> void:
	(events.random as Rolled).value = UNLUCKY
	assert_eq(_walk(), Gen3Rematches.NOBODY)
	data.charged = true
	assert_eq(_walk(), 0)
	events.party[0]["egg"] = true
	assert_eq(_walk(), Gen3Rematches.NOBODY)


func test_nobody_rings_indoors_in_the_safari_zone_or_amid_trouble() -> void:
	assert_eq(_walk({"map_type": 8, "region_map_section": HERE}), Gen3Rematches.NOBODY)
	assert_eq(_walk({"map_type": 3, "region_map_section": Gen3Ringer.SAFARI_ZONE}), Gen3Rematches.NOBODY)
	for trouble: Array in Gen3Ringer.TROUBLES:
		var place: Dictionary = {"map_type": 3, "region_map_section": trouble[0]}
		assert_eq(_walk(place), 0)
		events.flag_set(trouble[1])
		assert_eq(_walk(place), Gen3Rematches.NOBODY)
		events.flag_set(trouble[2])
		assert_eq(_walk(place), 0)


func test_a_trainer_right_here_rings_only_for_a_battle() -> void:
	events.registered_trainers.erase(1)
	assert_eq(_walk(), Gen3Rematches.NOBODY, "Nobody is registered.")
	events.registered_trainers[2] = true
	assert_eq(_walk(), Gen3Rematches.NOBODY)
	assert_eq(_walk({"map_type": 1, "region_map_section": AWAY}), 1)
	events.registered_trainers[Gen3Rematches.READY] = {1: 1}
	assert_eq(_walk(), 1)


func test_the_player_stands_still_until_they_hang_up() -> void:
	var requests: Array = []
	for step: int in Gen3Ringer.STEPS:
		game.field.host._on_step(requests)
	assert_eq(requests.filter(func(row: Dictionary) -> bool: return row["kind"] == "phone_call"), [{"kind": "phone_call", "caller": 0}])
	assert_true(events.controls_locked)
	game.take(requests.back())
	_until(func() -> bool: return game.phone.state == Gen3PhoneCall.State.RINGING, false)
	for frame: int in 200:
		game.frame(NONE, NONE)
	assert_eq([game.phone.state, game.phone.said], [Gen3PhoneCall.State.RINGING, ""], "The dots wait for an answer.")
	_until(func() -> bool: return game.phone.state == Gen3PhoneCall.State.SPEAKING, true)
	assert_eq(game.phone.said, "HI")
	for frame: int in 200:
		game.frame(NONE, NONE)
	assert_true(events.controls_locked)
	_until(func() -> bool: return game.phone.state == Gen3PhoneCall.State.GONE, true)
	assert_false(events.controls_locked)
	assert_eq(game.problems, [])


func test_the_call_ends_once_its_last_sound_has() -> void:
	var phone := Gen3PhoneCall.new(data)
	var ended: Array = []
	assert_eq(phone.ring(func() -> String: return "HI", func() -> void: ended.append(true), 2)["id"], Gen3PhoneCall.SE_CALL)
	var sounds: Array = []
	for frame: int in 300:
		sounds.append_array(phone.frame(PRESS, PRESS if frame % 10 == 0 else NONE, phone.state == Gen3PhoneCall.State.CLOSING))
	assert_has(sounds, {"kind": "sound", "id": Gen3PhoneCall.SE_HANG_UP})
	assert_eq([phone.state, phone.is_shown(), ended], [Gen3PhoneCall.State.CLOSING, false, []])
	phone.frame(NONE, NONE, false)
	assert_eq([phone.state, ended], [Gen3PhoneCall.State.GONE, [true]])


func test_a_script_reads_a_call_out_and_goes_on_after_it() -> void:
	var script := PackedByteArray([0, 0xDF, 0x40, 0, 0, 0x08, 0x66, 0x29, 5, 0, 0x02])
	var rom := RomFile.from_bytes(script, RomRegistry.EMERALD)
	var at: int = 1
	while at < script.size():
		var row: Dictionary = Gen3Script.instruction(rom, at)
		data._world_scripts["instructions"][str(at)] = row
		at = int(row["next_offset"])
	data._world_scripts["texts"]["64"] = {"bytes": Gen3Text.encode("MOM")}
	game.field.host.start(1)
	_until(func() -> bool: return game.phone.state == Gen3PhoneCall.State.SPEAKING, true)
	assert_eq([game.phone.said, events.flag_get(5)], ["MOM", false])
	_until(func() -> bool: return game.phone.state == Gen3PhoneCall.State.GONE, true)
	for frame: int in 5:
		game.frame(NONE, NONE)
	assert_true(events.flag_get(5))
