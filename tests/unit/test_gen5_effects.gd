extends GutTest

## What Generation 5's battle animations are made of, without a cartridge.

func test_every_command_has_someone_to_do_it() -> void:
	var helpers: Dictionary[StringName, Script] = {&"": Gen5EffectMachine, &"camera": Gen5EffectCamera, &"emitters": Gen5EffectEmitters, &"actors": Gen5EffectActors, &"sounds": Gen5EffectSounds}
	assert_eq(Gen5EffectMachine.OPS.size(), 78)
	for op: Array in Gen5EffectMachine.OPS:
		var known: Array = helpers[op[0]].get_script_method_list().map(func(method: Dictionary) -> String: return method["name"])
		assert_has(known, String(op[1]))


func test_a_fade_shows_each_level_and_then_ends() -> void:
	var seen: Array[int] = []
	var fade := Gen5Fade.new(func(now: Gen5Fade) -> void: seen.append(now.level))
	fade.start(0, 3, 1, Vector3i.ZERO)
	for tick: int in 7:
		assert_true(fade.running)
		fade.tick()
	assert_false(fade.running)
	assert_eq(seen, [0, 1, 2, 3])
	fade.start(16, 0, -6, Vector3i.ZERO)
	while fade.running:
		fade.tick()
	assert_eq(seen.slice(4), [16, 9, 2, 0])


func test_colours_blend_in_five_bits() -> void:
	var red := PackedByteArray([0xFF, 0, 0, 0xFF])
	assert_eq(Gen5Fade.blended(red, Vector3i(0, 0, 31), 16), PackedByteArray([0, 0, 0xFF, 0xFF]))
	assert_eq(Gen5Fade.blended(red, Vector3i(0, 0, 31), 8), PackedByteArray([0x7B, 0, 0x7B, 0xFF]))
	assert_eq(Gen5Fade.colour_of(0x7C1F), Vector3i(31, 0, 31))


func test_an_axis_of_no_length_makes_what_it_turns_shrink() -> void: ## As the hardware's matrix does.
	var turn: Basis = Gen5EffectEmitters.about(Vector3.ZERO, PI)
	assert_almost_eq(turn * Vector3.UP, Vector3.DOWN, Vector3.ONE * 0.001)
	turn = Gen5EffectEmitters.about(Vector3.UP, PI / 2.0)
	assert_almost_eq(turn * Vector3.RIGHT, Vector3.FORWARD, Vector3.ONE * 0.001)
