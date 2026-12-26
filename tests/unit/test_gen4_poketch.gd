extends GutTest
## Sinnoh's watch without a cartridge: its record, its save, the areas its pen presses and the sums its applications do.

const ONE: int = Gen4PoketchBumpers.ONE
const PEN := Vector2i(20, 20)

var _pad: Gen4Pad
var _buttons: Gen4PoketchButtons


func before_each() -> void:
	_pad = Gen4Pad.new()
	_buttons = Gen4PoketchButtons.new()


func _state(apps: Array = []) -> Gen4State:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	state.extra["poketch"] = {"on": true, "apps": apps}
	return state


# --- The record -------------------------------------------------------------------------------------------------

func test_a_watch_not_given_yet_has_its_first_application_and_is_not_worn() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	var record := Gen4PoketchRecord.new(state)
	assert_false(record.worn())
	assert_true(record.has(Gen4PoketchRecord.App.DIGITAL_WATCH))
	assert_eq(record.marker(5), Vector2i(184, 152))
	assert_eq(record.dots().size(), 0)


func test_the_scripts_can_hide_a_watch_that_was_given() -> void:
	var state: Gen4State = _state()
	assert_true(Gen4PoketchRecord.new(state).worn())
	state.set_flag(Gen4PoketchRecord.HIDDEN, true)
	assert_false(Gen4PoketchRecord.new(state).worn())


func test_turning_passes_over_what_is_not_owned() -> void:
	var record := Gen4PoketchRecord.new(_state([3, 0, 20]))
	assert_eq([record.turn(1), record.turn(1), record.turn(1)], [3, 20, 0])
	assert_eq([record.turn(-1), record.turn(-1)], [20, 3])


func test_steps_count_once_the_pedometer_is_owned_and_start_again_at_the_end() -> void:
	var record := Gen4PoketchRecord.new(_state())
	record.set_steps(5)
	assert_eq(record.steps(), 0)
	record = Gen4PoketchRecord.new(_state([Gen4PoketchRecord.App.PEDOMETER]))
	record.set_steps(Gen4PoketchRecord.MOST_STEPS)
	assert_eq(record.steps(), 99999)
	record.set_steps(record.steps() + 1)
	assert_eq(record.steps(), 0)


func test_only_one_month_of_the_calendar_keeps_its_marks() -> void:
	var record := Gen4PoketchRecord.new(_state())
	record.mark(5, 1, true)
	record.mark(5, 31, true)
	assert_true(record.marked(5, 1) and record.marked(5, 31))
	record.mark(5, 1, false)
	assert_false(record.marked(5, 1))
	record.mark(6, 2, true)
	assert_true(record.marked(6, 2))
	assert_false(record.marked(5, 31) or record.marked(6, 31))


func test_the_history_keeps_the_last_twelve() -> void:
	var state: Gen4State = _state()
	for species: int in range(1, 15):
		Gen4PoketchRecord.remember(state, {"species": species, "form": species % 2})
	var list: Array = Gen4PoketchRecord.new(state).history()
	assert_eq(list.size(), 12)
	assert_eq([list[0], list[11]], [[3, 1], [14, 0]])


# --- The cartridge's save ---------------------------------------------------------------------------------------

func _through_a_save(family: StringName, bytes: PackedByteArray, row: Dictionary) -> Dictionary:
	Gen4SramPoketch.new(Gen4SramBlock.new(null, bytes, true), 16, family).run({"poketch": row})
	var back: Dictionary = {}
	Gen4SramPoketch.new(Gen4SramBlock.new(null, bytes, false), 16, family).run(back)
	return back.poketch


func test_every_field_goes_through_both_games_saves() -> void:
	var dots := PackedByteArray()
	dots.resize(Gen4PoketchRecord.DOTS)
	dots[7] = 0xE4
	var row: Dictionary = {
		"on": true, "apps": [0, 3, 24], "app": 24, "colour": 5, "steps": 70000, "alarm": [1, 23, 59], "marks": 1 << 30 | 1, "month": 12,
		"markers": [[45, 60], [120, 152], [136, 152], [152, 152], [168, 152], [184, 20]], "history": [[25, 0], [422, 1], [201, 27]], "dots": Marshalls.raw_to_base64(dots),
	}
	for family: StringName in [&"diamond", &"platinum"]:
		var bytes := PackedByteArray()
		bytes.resize(0x140)
		assert_eq(_through_a_save(family, bytes, row.duplicate(true)), row, String(family))
		assert_eq(bytes[16], 1 | 1 << 1 | 1 << 2 | 5 << 3)
		assert_eq([bytes[17], bytes[18], bytes[19], bytes[19 + 3], bytes[19 + 4]], [3, 24, 1, 1, 0])
		assert_eq(bytes.decode_u16(16 + 0x28), 1 | 23 << 1 | 59 << 6)
	assert_eq(Gen4SramPoketch.HISTORY_AT, {&"diamond": 0xB6, &"platinum": 0xB8} as Dictionary[StringName, int])


func test_a_save_whose_player_never_drew_brings_no_dots() -> void:
	var bytes := PackedByteArray()
	bytes.resize(0x140)
	assert_false(_through_a_save(&"platinum", bytes, {"on": true, "apps": [0]}).has("dots"))


# --- What the pen presses ---------------------------------------------------------------------------------------

func _press(steps: int, at: Vector2i = PEN) -> Array: ## The news of each step.
	var out: Array = []
	for time: int in steps:
		out.append(_buttons.event if _buttons.step(_pad.step([], [], at)) else Gen4PoketchButtons.Event.NONE)
	return out


func test_a_button_tells_of_the_touch_and_of_the_tap() -> void:
	_buttons.add(16, 16, 32, 32)
	assert_eq(_press(2), [Gen4PoketchButtons.Event.TOUCH, Gen4PoketchButtons.Event.NONE])
	assert_eq(_buttons.pen, Gen4PoketchButtons.Pen.DOWN)
	assert_eq(_press(1, Gen4Pad.NO_TOUCH), [Gen4PoketchButtons.Event.TAP])
	assert_eq(_buttons.pen, Gen4PoketchButtons.Pen.UP)


func test_a_button_the_pen_slides_off_is_not_tapped_and_one_it_slides_onto_is_not_pressed() -> void:
	_buttons.add(16, 16, 32, 32)
	_press(1)
	assert_eq(_press(1, Vector2i(32, 20)), [Gen4PoketchButtons.Event.DRAG], "The right edge is not part of it.")
	assert_eq(_press(2), [Gen4PoketchButtons.Event.NONE, Gen4PoketchButtons.Event.NONE])


func test_a_held_button_tells_once_and_is_deaf_when_spent() -> void:
	_buttons.add(16, 16, 32, 32).timers[0] = 3
	assert_eq(_press(4).back(), Gen4PoketchButtons.Event.TIMER)
	_buttons.spend(0)
	assert_eq(_press(1, Gen4Pad.NO_TOUCH), [Gen4PoketchButtons.Event.NONE])
	assert_eq(_press(1), [Gen4PoketchButtons.Event.TOUCH])


func test_a_button_that_repeats() -> void:
	_buttons.add(16, 16, 32, 32).repeat = 2
	assert_eq(_press(5).count(Gen4PoketchButtons.Event.REPEAT), 2)


func test_a_second_tap_in_time_takes_the_place_of_the_first() -> void:
	_buttons.add_circle(PEN, 8).double_tap = 5
	assert_eq(_press(1) + _press(2, Gen4Pad.NO_TOUCH) + _press(1), [Gen4PoketchButtons.Event.TOUCH, Gen4PoketchButtons.Event.NONE, Gen4PoketchButtons.Event.NONE, Gen4PoketchButtons.Event.DOUBLE_TAP])
	_press(1, Gen4Pad.NO_TOUCH)
	_press(1)
	assert_eq(_press(8, Gen4Pad.NO_TOUCH).count(Gen4PoketchButtons.Event.TAP), 1)


func test_each_games_frame_has_its_own_buttons() -> void:
	for family: StringName in Gen4Poketch.MAKES:
		var make: Dictionary = Gen4Poketch.MAKES[family]
		assert_eq(make.buttons.map(func(button: Dictionary) -> int: return button.way), [-1, 1] if family == &"platinum" else [1])
		for button: Dictionary in make.buttons:
			assert_eq(button.looks.size(), Gen4Poketch.Look.size())
			assert_false((button.zone as Rect2i).intersects(Gen4Poketch.LISTENS))
			var drawn := Rect2i(button.at * 8, Vector2i(32, button.rows.size() * 8))
			assert_true(drawn.encloses(button.zone))


func test_every_application_has_its_class() -> void:
	assert_eq(Gen4Poketch.APPS.size(), Gen4PoketchRecord.App.size())
	for app: int in Gen4PoketchRecord.App.values():
		var path: String = "res://game/gen4/gen4_poketch_%s.gd" % Gen4Poketch.APPS[app]
		assert_true((load(path) as GDScript).new() is Gen4PoketchApp, path)


# --- The applications' sums -------------------------------------------------------------------------------------

func _number(text: String) -> Gen4PoketchNumber:
	var out := Gen4PoketchNumber.new()
	var after: bool = false
	for letter: String in text:
		if letter == ".":
			after = true
		else:
			out.append(int(letter), after)
	return out


func _shown(number: Gen4PoketchNumber) -> String:
	return "".join(Array(number.symbols()).map(func(symbol: int) -> String: return "0123456789.-"[symbol]))


func test_the_calculator() -> void:
	var out := Gen4PoketchNumber.new()
	out.add(_number("1.25"), _number("2.75"))
	assert_eq(_shown(out), "4")
	out = Gen4PoketchNumber.new()
	out.subtract(_number("1.5"), _number("2"))
	assert_eq(_shown(out), "-0.5")
	out = Gen4PoketchNumber.new()
	out.multiply(_number("12"), _number("0.5"))
	assert_eq(_shown(out), "6")
	out = Gen4PoketchNumber.new()
	out.divide(_number("1"), _number("3"))
	assert_eq(_shown(out), "0.33333333")
	out = Gen4PoketchNumber.new()
	out.divide(_number("1"), _number("0"))
	assert_false(out.fits())
	assert_false(_number("1234567890").append(1, false))


func test_the_bar_of_the_party_is_neither_empty_nor_full_unless_it_is() -> void:
	var most: int = Gen4PoketchPartyStatus.filled(100, 100)
	assert_eq(Gen4PoketchPartyStatus.filled(0, 100), 0)
	assert_eq(Gen4PoketchPartyStatus.filled(1, 700), 2)
	assert_eq(Gen4PoketchPartyStatus.filled(699, 700), most - 2)


func test_a_line_of_the_memo_pad_has_no_holes() -> void:
	var dots: Array[Vector2i] = Gen4PoketchSheet.between(Vector2i(2, 2), Vector2i(8, 5))
	assert_eq([dots.size(), dots.back()], [6, Vector2i(8, 5)])
	assert_eq(Gen4PoketchSheet.between(Vector2i(3, 9), Vector2i(3, 6)), [Vector2i(3, 8), Vector2i(3, 7), Vector2i(3, 6)] as Array[Vector2i])
	assert_eq(Gen4PoketchSheet.between(Vector2i(3, 9), Vector2i(3, 9)).size(), 0)


func test_a_ripe_patch_hides_its_neighbours_on_the_same_square() -> void:
	var places := PackedByteArray([1, 1, 1, 1, 2, 5, 3, 5])
	var fruit: Dictionary = {"grows": true, "stage": Gen4FieldBerries.Stage.FRUIT}
	var young: Dictionary = {"grows": true, "stage": 0}
	assert_eq(Gen4PoketchBerrySearcher.ripe(places, [fruit, fruit, fruit, young]).size(), 2)
	assert_eq(Gen4PoketchBerrySearcher.ripe(places, [young, fruit, young, fruit]).size(), 2)
	assert_eq(Gen4PoketchBerrySearcher.ripe(places, [young, young, young, young]).size(), 0)


# --- The friendship checker's icons -----------------------------------------------------------------------------

func _bumpers(places: Array[Vector2i], speeds: Array[Vector2i]) -> Gen4PoketchBumpers:
	var out := Gen4PoketchBumpers.new()
	for index: int in places.size():
		out.add(places[index])
		out.speeds[index] = speeds[index]
	return out


func test_friendship_has_seven_tiers() -> void:
	assert_eq([0, 1, 34, 35, 69, 70, 149, 150, 199, 200, 254, 255].map(Gen4PoketchFriendshipChecker.tier), [-3, -2, -2, -1, -1, 0, 0, 1, 1, 2, 2, 3])


func test_lengths_round_as_the_console_does() -> void:
	assert_eq(Gen4PoketchBumpers.length(Vector2i(3, 4) * ONE), 5 * ONE)
	assert_eq(Gen4PoketchBumpers.unit(Vector2i(3, 4) * ONE), Vector2i(2458, 3277))
	assert_eq(Gen4PoketchBumpers.unit(Vector2i.ZERO), Vector2i.ZERO)


func test_an_icon_turns_back_at_the_wall() -> void:
	var balls: Gen4PoketchBumpers = _bumpers([Vector2i(216, 80)], [Vector2i(512, 128)])
	balls.step()
	assert_eq(balls.speeds[0], Vector2i(-512, 128))
	assert_gt(balls.places[0].x, Gen4PoketchBumpers.RIGHT, "It sinks in: the time left is divided without its fraction.")
	balls.step()
	assert_eq(balls.speeds[0], Vector2i(-512, 128))
	assert_lt(balls.places[0].x, Gen4PoketchBumpers.RIGHT)


func test_two_icons_exchange_their_speeds() -> void:
	var balls: Gen4PoketchBumpers = _bumpers([Vector2i(60, 80), Vector2i(94, 80)], [Vector2i(256, 0), Vector2i(-256, 0)])
	for time: int in 2:
		balls.step()
	assert_eq(balls.speeds, [Vector2i(-256, 0), Vector2i(256, 0)] as Array[Vector2i])
	assert_eq(balls.dazed, [20, 20] as Array[int])


func test_one_under_the_pen_does_not_give_way() -> void:
	var balls: Gen4PoketchBumpers = _bumpers([Vector2i(60, 80), Vector2i(93, 80)], [Vector2i.ZERO, Vector2i(-256, 0)])
	balls.firm[0] = true
	for time: int in 2:
		balls.step()
	assert_eq([balls.speeds[0], balls.speeds[1]], [Vector2i.ZERO, Vector2i(256, 0)])
	assert_eq([balls.dazed[0], balls.dazed[1]], [0, 20])
