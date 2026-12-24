extends GutTest

const NEAR: int = 1 # Local ids: a trainer beside the player,
const TWIN: int = 2 # a partner with the same battle,
const FAR: int = 3 # one out of the item's reach,
const PASSER_BY: int = 4 # and someone who does not battle.
const YOUNGSTER: int = 18
const LORD: int = 100
const ROWS: Array = [[10, 11, 0xFFFF, 13, 14, 0, 0, 0], [20, 21, 0, 0, 0, 0, 0, 0], [30, 0, 0, 0, 0, 0, 0, 0]]
const NONE: Array[int] = []
const HELD_UP: int = 60 # The frames the pose takes.

var field: Gen3FieldScreen
var events: Gen3EventData
var seeker: Gen3VsSeeker


func before_each() -> void:
	_stand([[NEAR, Vector2i(4, 3), 10], [FAR, Vector2i(3, 40), 20], [PASSER_BY, Vector2i(2, 2), 0]])


func _stand(people: Array, graphics: int = YOUNGSTER) -> void:
	var data: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(RomRegistry.FIRERED)
	var table := PackedByteArray()
	for row: Array in ROWS:
		for value: int in row:
			table.append_array([value & 0xFF, value >> 8])
	data.sections[&"match_call"] = Gen3Assets.from_runs({"rematches": table})
	data._world_scripts["sprite_anims"] = {"1": [[HELD_UP << 16, 0xFFFF]]}
	data._world_scripts["object_graphics"] = range(8).map(func(_index: int) -> Dictionary: return {"anims": 1})
	var objects: Array = []
	for person: Array in people:
		var script: int = 100 + int(person[0])
		data._world_scripts["instructions"][str(script)] = {"bytes": [0x5C, 0, int(person[2]), 0], "next_offset": script + 4, "command": "end", "operands": []}
		var row: Dictionary = Gen3ObjectEvents.EMPTY_TEMPLATE.duplicate()
		row.merge({"local_id": person[0], "x": person[1].x, "y": person[1].y, "movement_type": 8, "graphics_id": graphics, "script_offset": script, "trainer_type": int(person[2] != 0)}, true)
		objects.append(row)
	data._world_headers["0:0"]["events"]["objects"] = objects
	field = Gen3FieldScreen.open(data, 0, 0, Vector2i(3, 3), 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT)
	events = field.host.objects.events
	events.bag = Gen3Bag.new(data, events)
	seeker = field.host.rematches as Gen3VsSeeker


func _beat(trainer: int) -> void:
	events.flag_set(Gen3TrainerBattle.TRAINER_FLAGS_START + trainer)


func _charge() -> void:
	events.registered_trainers[Gen3Rematches.WALKED] = Gen3VsSeeker.CHARGED


func _ask_until(reply: Gen3VsSeeker.Reply) -> void:
	for attempt: int in 200:
		seeker.entered([])
		if seeker.ask_around() == reply:
			return
	fail_test("Nobody ever gave that answer.")


func _person(id: int) -> Gen3ObjectEvents.ObjectEvent:
	return field.host.objects.by_identity(id, 0, 0)


func test_a_hundred_steps_with_the_item_in_the_bag_charge_it() -> void:
	seeker.step()
	assert_eq(seeker.steps_left(), 100, "It is not in the bag yet.")
	events.bag.add(Gen3VsSeeker.ITEM, 1)
	seeker.step(true)
	assert_eq(seeker.steps_left(), 100, "Being carried along is no walking.")
	for walked: int in 120:
		assert_false(seeker.step())
	assert_eq(seeker.steps_left(), 0)
	_beat(10)
	seeker.ask_around()
	assert_eq(seeker.steps_left(), 100, "Using it empties it, whatever the answer.")


func test_only_trainers_in_reach_can_answer() -> void:
	assert_true(seeker.anybody_near(), "Someone not fought yet is worth the use.")
	_beat(10)
	assert_true(seeker.anybody_near())
	_stand([[NEAR, Vector2i(4, 3), 30], [FAR, Vector2i(3, 40), 20]])
	_beat(30)
	assert_false(seeker.anybody_near(), "One without another team never asks.")


func test_each_answers_with_a_mark_of_their_own() -> void:
	assert_eq(seeker.ask_around(), Gen3VsSeeker.Reply.UNFOUGHT)
	assert_eq(seeker.movements.values(), [PackedByteArray(Gen3VsSeeker.UNFOUGHT_MARK)])
	_beat(10)
	_ask_until(Gen3VsSeeker.Reply.NOBODY)
	assert_eq(seeker.movements.values(), [PackedByteArray(Gen3VsSeeker.REFUSAL_MARK)])
	assert_eq([seeker.wants(NEAR), events.flag_get(Gen3VsSeeker.CHARGING)], [0, false])
	_ask_until(Gen3VsSeeker.Reply.REMATCHES)
	assert_eq(seeker.movements.values(), [PackedByteArray(Gen3VsSeeker.REMATCH_MARK)])
	assert_eq([seeker.wants(NEAR), events.flag_get(Gen3VsSeeker.CHARGING)], [1, true])


func test_partners_answer_alike() -> void:
	_stand([[NEAR, Vector2i(4, 3), 10], [TWIN, Vector2i(5, 3), 10]])
	_beat(10)
	for attempt: int in 40:
		seeker.ask_around()
		assert_eq(seeker.movements.values()[0], seeker.movements.values()[1])


func test_those_who_agree_raise_a_hand_by_who_they_are() -> void:
	for row: Array in [[YOUNGSTER, Gen3VsSeeker.JUMP], [43, Gen3VsSeeker.SWIM], [LORD, Gen3VsSeeker.STOP]]:
		_stand([[NEAR, Vector2i(4, 3), 10]], row[0])
		_beat(10)
		_ask_until(Gen3VsSeeker.Reply.REMATCHES)
		seeker.raise_hands()
		assert_eq([_person(NEAR).movement_type, field.host.objects.templates[0]["movement_type"]], [row[1], row[1]])


func test_the_story_holds_the_later_teams_back() -> void:
	_beat(10)
	assert_eq(seeker.opponent(10), 10, "Before the item, the first team again.")
	events.flag_set(Gen3VsSeeker.STAGE_FLAGS[1])
	assert_eq(seeker.opponent(10), 11)
	_beat(11)
	assert_eq(seeker.next_team(10), 3, "The empty place is stepped over,")
	assert_eq(seeker.opponent(10), 11, "and so it is on the way back.")
	events.flag_set(Gen3VsSeeker.STAGE_FLAGS[3])
	assert_eq(seeker.opponent(10), 13)
	_beat(20)
	_beat(21)
	assert_eq(seeker.opponent(20), 21, "The last team comes back for ever.")
	assert_eq(seeker.opponent(30), 0)


func test_a_wish_belongs_to_the_one_spoken_to_and_ends_with_the_battle() -> void:
	_beat(10)
	_ask_until(Gen3VsSeeker.Reply.REMATCHES)
	seeker.raise_hands()
	events.var_set(Gen3ScriptHost.VAR_LAST_TALKED, PASSER_BY)
	assert_eq([seeker.should_try(10), seeker.is_ready(11)], [true, false])
	events.var_set(Gen3ScriptHost.VAR_LAST_TALKED, NEAR)
	assert_true(seeker.is_ready(11))
	Gen3ObjectEvents.set_direction(_person(NEAR), Gen3ObjectEvents.Direction.WEST)
	seeker.fought(11, field.host.objects.objects.find(_person(NEAR)))
	assert_false(seeker.is_ready(11))
	assert_eq([_person(NEAR).movement_type, field.host.objects.templates[0]["movement_type"]], [9, 9])


func test_a_hundred_steps_later_they_give_up() -> void:
	_beat(10)
	_ask_until(Gen3VsSeeker.Reply.REMATCHES)
	seeker.raise_hands()
	for walked: int in 99:
		assert_false(seeker.step())
	assert_eq(seeker.wants(NEAR), 1)
	assert_true(seeker.step())
	assert_eq([seeker.wants(NEAR), events.flag_get(Gen3VsSeeker.CHARGING)], [0, false])
	seeker.settle()
	assert_has(Gen3VsSeeker.FACE_TYPES, _person(NEAR).movement_type)
	assert_eq(field.host.objects.templates[0]["movement_type"], _person(NEAR).movement_type)


func test_another_map_ends_it_and_a_save_does_not() -> void:
	_beat(10)
	_charge()
	_ask_until(Gen3VsSeeker.Reply.REMATCHES)
	seeker.raise_hands()
	var back := Gen3EventData.new(field.data.id)
	back.from_row(field.data, JSON.parse_string(JSON.stringify(events.to_row())))
	assert_eq(Gen3VsSeeker.new(field.data, back).wants(NEAR), 1)
	seeker.entered([0, 1])
	assert_eq([seeker.wants(NEAR), events.flag_get(Gen3VsSeeker.CHARGING)], [0, false])
	assert_has(Gen3VsSeeker.FACE_TYPES, _person(NEAR).movement_type)


func test_it_works_under_the_open_sky_only() -> void:
	assert_true(seeker.usable())
	field.host.objects.camera.header["map_type"] = 4
	assert_false(seeker.usable())


func test_holding_it_up_rings_twice_and_gives_the_field_back() -> void:
	_stand([[NEAR, Vector2i(4, 3), 10], [TWIN, Vector2i(5, 3), 20]])
	_beat(10)
	_charge()
	Gen3VsSeekerUse.new(Gen3FieldActions.new(field)).start()
	assert_true(events.controls_locked)
	var heard: Array = []
	for frame: int in 400:
		for row: Dictionary in field.frame(NONE, NONE):
			if row["kind"] == "sound":
				heard.append(row["name"])
	assert_eq([heard.count("contest_mons_turn"), heard.count("pin")], [2, int(seeker.wants(NEAR) != 0)])
	assert_false(events.controls_locked)
	assert_eq(seeker.steps_left(), 100)


func test_the_raised_hand_goes_on() -> void:
	var person: Gen3ObjectEvents.ObjectEvent = _person(NEAR)
	Gen3ObjectEvents.set_trainer_movement_type(person, Gen3VsSeeker.JUMP)
	var heights: Array = []
	for frame: int in 60:
		field.host.objects.step_movements()
		heights.append(person.jump_y)
	assert_lt(heights.min(), 0)


func test_the_slower_wanderer_sets_off() -> void:
	var person: Gen3ObjectEvents.ObjectEvent = _person(PASSER_BY)
	var home: Vector2i = person.current
	person.movement_range = Vector2i(2, 2)
	Gen3ObjectEvents.set_trainer_movement_type(person, Gen3ObjectEvents.MOVEMENT_TYPE_WANDER_SLOWER)
	for frame: int in 600:
		field.host.objects.step_movements()
		if person.current != home:
			break
	assert_ne(person.current, home)
