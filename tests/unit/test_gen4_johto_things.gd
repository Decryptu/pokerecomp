extends GutTest

const Juice = preload("res://game/gen4/gen4_heart_gold_aprijuice.gd")
const Rings = preload("res://game/gen4/gen4_heart_gold_phone_rings.gd")
const Report = preload("res://game/gen4/gen4_heart_gold_unown_report_page.gd")
const Signature = preload("res://game/gen4/gen4_signature_page.gd")

var state: Gen4State


func before_each() -> void:
	state = Gen4State.new(&"heartgold")


func _walk(steps: int) -> void:
	for index: int in steps:
		Gen4FieldRecords.add(state, Rings.STEPS_WALKED)
		Juice.on_step(state)


func test_an_apricorn_becomes_juice_after_a_hundred_steps() -> void:
	state.extra["apricorns"] = {Juice.Colour.RED: 2}
	assert_true(Juice.put(state, Juice.Colour.RED))
	assert_eq(Juice.count(state, Juice.Colour.RED), 1)
	var juice: Dictionary = Juice.blender(state)
	assert_eq(Juice.phase(juice), 1)
	_walk(50)
	assert_eq(Juice.phase(juice), 2)
	_walk(49)
	assert_eq(int(juice["servings"]), 0)
	_walk(1)
	assert_eq(int(juice["servings"]), Juice.SERVINGS)
	assert_eq(juice["flavours"], [4, 0, 0, 0, 0])
	assert_eq(int(juice["told"]), Juice.Told.READY)
	assert_eq(Juice.phase(juice), 0)


func test_the_steps_start_again_with_every_apricorn_and_five_fill_the_blender() -> void:
	for index: int in Juice.IN_BLENDER:
		assert_true(Juice.put(state, Juice.Colour.PINK))
		_walk(60)
	assert_eq(int(Juice.blender(state)["servings"]), 0)
	assert_false(Juice.put(state, Juice.Colour.PINK))
	_walk(40)
	assert_eq(Juice.blender(state)["flavours"], [0, 0, 0, 0, 20])


func test_a_juice_gets_milder_with_steps_and_days_and_harsher_with_a_third_flavour() -> void:
	var juice: Dictionary = Juice.blender(state)
	juice.merge({"servings": 3, "mild": 50, "flavours": [10, 8, 0, 0, 0]}, true)
	_walk(250)
	assert_eq(int(juice["mild"]), 52)
	Juice.pass_days(state, 2)
	assert_eq(int(juice["mild"]), 72)
	juice["blend"] = [Juice.Colour.BLUE]
	Juice.mix(juice)
	assert_eq(int(juice["mild"]), 62)
	assert_eq(juice["flavours"], [10, 8, 4, 0, 0])
	Juice.pass_days(state, 99)
	assert_eq(int(juice["mild"]), Juice.MILD_MOST)


func test_a_juice_is_never_stronger_than_a_hundred() -> void:
	var juice: Dictionary = {"mild": 0, "flavours": [60, 40, 0, 0, 0], "blend": [Juice.Colour.RED]}
	Juice.mix(juice)
	assert_eq(juice["flavours"], [63, 37, 0, 0, 0], "The clashing flavour pays.")
	assert_eq(Juice.strength(juice["flavours"]), 100)


func test_a_juice_tastes_of_its_strongest_flavours_or_of_everything() -> void:
	assert_eq(Juice.tastes([22, 10, 0, 0, 0]), [Vector3i(0, 2, 22), Vector3i(1, 1, 10), Vector3i(Juice.NOTHING, 0, 0)] as Array[Vector3i])
	assert_eq(Juice.tastes([12, 10, 9, 8, 0])[0], Vector3i(Juice.EVEN, 2, 12))
	assert_eq(Juice.tastes([0, 0, 0, 0, 0])[0].x, Juice.NOTHING)
	assert_eq(Juice.named([0, 0, 9, 9, 0]), 3, "The first of two equals.")
	assert_eq(Juice.named([0, 0, 0, 0, 0]), 0)


func test_a_drunk_juice_helps_two_performances_and_harms_a_third_less_when_mild() -> void:
	assert_eq(Juice.modifiers([20, 10, 0, 0, 0], 0), [40, 15, 0, 0, -30] as Array[int])
	assert_eq(Juice.modifiers([20, 10, 0, 0, 0], 255), [40, 15, 0, 0, -3] as Array[int])
	var mon: Dictionary = {"mood": 0}
	Juice.blender(state).merge({"servings": 1, "mild": 255, "flavours": [20, 10, 0, 0, 0]}, true)
	Juice.drink(state, mon, Juice.OWN)
	assert_eq(int(mon["mood"]), Juice.PLEASED)
	assert_eq(mon["aprijuice"], [40, 15, 0, 0, -3] as Array[int])
	assert_true(Juice.served(state, Juice.OWN).is_empty(), "That was the last one.")


func test_a_stand_sells_its_own_juices_and_those_that_were_received() -> void:
	assert_eq(Juice.price(Juice.served(state, 2)), 150)
	assert_true(Juice.served(state, 5).is_empty())
	Juice.blender(state)["received"] = [{"value": 100000, "mild": 1, "flavours": [1, 0, 0, 0, 0], "name": "A"}]
	assert_eq(Juice.price(Juice.served(state, 5)), 5000)


class Growth: ## Two berries at best for each point, an hour a stage, ten of water an hour.
	extends "res://game/gen4/gen4_berry_growth.gd"

	func _init() -> void:
		super(null)

	func _record(_found: Dictionary) -> PackedByteArray:
		return PackedByteArray([0, 0, 0, 2, 1, 10])


func test_a_berry_grows_by_the_hour_and_bears_by_how_moist_it_was_kept() -> void:
	var growth := Growth.new()
	var found: Dictionary = Growth.bare()
	growth.plant(found, Growth.FIRST_BERRY)
	growth.elapse(found, 90)
	assert_eq([found.stage, found.moisture, found.stage_left], [Growth.Stage.SPROUTED, 90, 30])
	growth.elapse(found, 150)
	assert_eq([found.stage, found.yield, found.stage_left], [Growth.Stage.FRUIT, 10, 240])
	growth.elapse(found, 240)
	assert_eq([found.stage, found.turns], [Growth.Stage.SPROUTED, 1])
	found.moisture = 0
	growth.elapse(found, 180)
	assert_eq([found.stage, found.yield], [Growth.Stage.FRUIT, 4], "Three dry hours cost three points.")
	growth.elapse(found, 100000)
	assert_eq(found, Growth.bare(), "Nobody came for too long.")


func test_a_mulch_changes_how_fast_a_berry_grows() -> void:
	var growth := Growth.new()
	var minutes: Array = range(5).map(func(mulch: int) -> int: return growth.duration({"berry": 1, "mulch": mulch}))
	assert_eq(minutes, [60, 45, 90, 60, 60])


func test_the_unown_report_lists_the_letters_as_caught_until_they_are_put_in_order() -> void:
	assert_eq(Report.listed([4, 27, 0], 1), [4, 27, 0] as Array[int])
	var all: Array = [27] + range(25, -1, -1)
	assert_eq(Report.listed(all, Report.ORDERED_FROM).slice(-2), [25, 27] as Array[int])
	assert_eq(Report.listed(all, Report.ORDERED_FROM).slice(0, 2), [0, 1] as Array[int])
	assert_eq(range(9).map(Report.notes_at), [0, 1, 2, 2, 3, 4, 4, 5, 6])


func test_the_trainer_card_has_a_colour_for_each_feat() -> void:
	for family: StringName in [&"diamond", &"platinum", &"heartgold"]:
		state = Gen4State.new(family)
		var levels: Array[int] = [Gen4FieldRecords.card_level(null, state, family)]
		var feats: Array[Callable] = [
			func() -> void: state.set_flag(Gen4FieldFlags.CLEARED, true),
			func() -> void: Gen4FieldRecords.add(state, 0x35 + 8, 100),
			func() -> void: state.extra["frontier"] = {"stats": [99, 200, 0, 0, 0, 0, 0, 0, 100]},
			func() -> void: state.set_flag(0xF1),
			func() -> void: state.set_flag(0x184),
			func() -> void: state.set_flag(0x96C),
			func() -> void: state.set_flag(0x968),
			func() -> void: state.extra["underground"] = {"record": {"flags_captured": 49}},
			func() -> void: state.extra["underground"] = {"record": {"flags_captured": 50}},
			func() -> void: state.dex_caught.merge(_all_but(Gen4FieldRecords.RARE[family])),
		]
		for feat: Callable in feats:
			feat.call()
			levels.append(Gen4FieldRecords.card_level(null, state, family))
		assert_eq(levels, {&"diamond": [0, 1, 2, 2, 2, 2, 3, 3, 3, 4, 5], &"platinum": [0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 5], &"heartgold": [0, 1, 1, 2, 3, 4, 4, 4, 4, 4, 5]}[family], family)


func _all_but(rare: Array) -> Dictionary:
	var out: Dictionary = {}
	for species: int in range(1, Gen4FieldRecords.SPECIES + 1):
		if species not in rare:
			out[species] = true
	return out


func test_a_signature_is_kept_a_bit_a_pixel_tile_by_tile() -> void:
	var paper := Image.create_empty(192, 64, false, Image.FORMAT_R8)
	paper.fill(Color8(Signature.BLANK, 0, 0))
	for spot: Vector2i in [Vector2i(0, 0), Vector2i(7, 0), Vector2i(10, 3), Vector2i(1, 8), Vector2i(191, 63)]:
		paper.set_pixelv(spot, Color8(Signature.INK, 0, 0))
	var bits: PackedByteArray = Signature.packed(paper)
	assert_eq(bits.size(), 1536)
	assert_eq([bits[0], bits[8 + 3], bits[24 * 8], bits[1535]], [0x81, 0x04, 0x02, 0x80])
	assert_eq(bits.count(0), 1536 - 4)


func test_the_pen_draws_the_same_line_either_way() -> void:
	var there: Array[Vector2i] = Signature.line(Vector2i(2, 1), Vector2i(6, 3))
	assert_eq(there, [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 3)] as Array[Vector2i])
	assert_eq(Signature.line(Vector2i(6, 3), Vector2i(2, 1)), there)
	assert_eq(Signature.line(Vector2i(4, 4), Vector2i(4, 4)), [Vector2i(4, 4)] as Array[Vector2i], "A pen that rests leaves a dot.")
	assert_eq(Signature.line(Vector2i(0, 0), Vector2i(-1, 3)).size(), 4)
