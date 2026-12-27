extends GutTest

const DELAY: int = 0 # What the words of a script stand for, in `COMMANDS`.
const WAIT: int = 1
const LOOP: int = 2
const AGAIN: int = 3
const END: int = 4
const SOUND: int = 5
const CALL: int = 10
const RETURN: int = 11
const SET: int = 12
const BY_CHANCE: int = 13
const JUMP: int = 15
const PANNED: int = 22
const LATE: int = 26
const EFFECT: int = 45
const BY_SIDE: int = 64
const BY_WEATHER: int = 70
const LONGEST: int = 200


class Cartridge:
	extends GameData

	var files: Gen4Files

	func _init() -> void:
		id = &"platinum"
		files = Gen4Files.from_members({&"winframe": Gen4BattleTest.frames()})

	func gen4_files() -> Gen4Files:
		return files


class Marker: # Its only effect makes a sound of each of its first two numbers, one a step.
	extends Gen4MoveAnimation

	func start(_number: int) -> void:
		_run(_mark.bind(vars.duplicate()))

	func _mark(a: PackedInt32Array) -> void:
		for index: int in 2:
			await ticked
			play_sound(a[index], 0)


func _view() -> Gen4BattleView:
	var page := Gen4Page.new(Cartridge.new())
	autofree(page.top)
	autofree(page.bottom)
	return Gen4BattleView.new(page, {}, {})


func _show(words: Array, more: Dictionary = {}) -> Gen4MoveAnimation:
	var row: Dictionary = {"attacker": 0, "defender": 1, "mons": []}
	row.merge(more, true)
	var out := Gen4MoveAnimation.new(_view(), row)
	out.reader = Gen4MoveScript.new(out, PackedInt32Array(words))
	return out


func _heard(show: Gen4MoveAnimation) -> Array: # At which step each sound came, and which it was.
	var out: Array = []
	var steps: int = 0
	while show.reader.active and steps < LONGEST:
		show.step()
		for sound: Dictionary in show.view.page.sounds:
			out.append([steps, sound["id"]])
		show.view.page.sounds.clear()
		steps += 1
	assert_lt(steps, LONGEST, "it ends")
	return out


func test_a_script_goes_on_until_it_has_to_wait() -> void:
	assert_eq(_heard(_show([SOUND, 1, SOUND, 2, DELAY, 3, SOUND, 3, END])), [[0, 1], [0, 2], [5, 3]], "three steps, and one that finds the wait over")


func test_a_loop_and_a_part_called_from_it() -> void:
	var words: Array = [LOOP, 3, CALL, 5, DELAY, 1, AGAIN, END, SOUND, 7, RETURN]
	assert_eq(_heard(_show(words)), [[0, 7], [3, 7], [6, 7]])


func test_jumps_count_from_their_own_word() -> void:
	assert_eq(_heard(_show([JUMP, 3, SOUND, 1, SOUND, 2, END])), [[0, 2]])
	var chance: Array = [BY_CHANCE, 2, 4, SOUND, 1, END, SOUND, 2, END]
	assert_eq(_heard(_show(chance, {"chance": 4})), [[0, 1]])
	assert_eq(_heard(_show(chance, {"chance": 5})), [[0, 2]])
	var side: Array = [BY_SIDE, 0, 2, 4, SOUND, 1, END, SOUND, 2, END]
	assert_eq(_heard(_show(side)), [[0, 1]])
	assert_eq(_heard(_show(side, {"attacker": 1, "defender": 0})), [[0, 2]])


func test_the_weather_chooses_a_part() -> void:
	var words: Array = [BY_WEATHER, 5, 7, 9, 11, 13]
	for sound: int in 5:
		words.append_array([SOUND, sound, END])
	for index: int in 5:
		words[1 + index] = 5 + index * 3 - index
	var weathers: Array[int] = [0]
	weathers.append_array(Gen4MoveScript.WEATHERS)
	for index: int in 5:
		assert_eq(_heard(_show(words, {"weather": weathers[index]})), [[0, index]])


func test_an_unknown_command_ends_the_script() -> void:
	var show: Gen4MoveAnimation = _show([SOUND, 1, Gen4MoveScript.LAST + 1, SOUND, 2, END])
	assert_eq(_heard(show), [[0, 1]])


func test_an_effect_starts_a_step_after_the_script_asks_for_it() -> void:
	var show := Marker.new(_view(), {"attacker": 0, "defender": 1, "mons": []})
	show.reader = Gen4MoveScript.new(show, PackedInt32Array([EFFECT, 36, 2, 5, 6, WAIT, SOUND, 1, END]))
	assert_eq(_heard(show), [[1, 5], [2, 6], [3, 1]], "with its own numbers, and the script goes on a step after its last")


func test_a_late_sound_keeps_the_script_from_ending() -> void:
	assert_eq(_heard(_show([LATE, 9, 0, 4, END])), [[5, 9]])


func test_sounds_change_sides_with_the_attacker() -> void:
	var pans: Array[int] = []
	for from: int in 2:
		var show: Gen4MoveAnimation = _show([PANNED, 1, -117, END], {"attacker": from, "defender": 1 - from})
		show.step()
		pans.append(show.view.page.sounds[0]["pan"])
	assert_eq(pans, [-117, 117] as Array[int])


func test_every_number_of_an_effect_has_one() -> void:
	for number: int in 84:
		if number not in [21, 39, 46, 54, 64]: # No script has them.
			assert_true(Gen4MoveEffects.of(number).is_valid(), "%d" % number)


func test_all_is_as_before_once_it_is_over() -> void:
	var view: Gen4BattleView = _view()
	var children: int = view.top.get_child_count()
	var colours: PackedByteArray = view.top.colours.bytes.duplicate()
	var show := Gen4MoveAnimation.new(view, {"attacker": 0, "defender": 1, "mons": []})
	show.ground.show_over()
	show.ground.blend(0, Gen4MoveGround.FIELD_ROWS, Color.RED, 16)
	assert_gt(view.top.get_child_count(), children)
	show.close()
	assert_eq(view.top.get_child_count(), children)
	assert_eq(view.top.colours.bytes, colours)


func test_paths() -> void:
	var line: Gen4MoveMotion = Gen4MoveMotion.line(Vector2i(10, 0), Vector2i(18, -4), 4)
	var seen: Array[Vector2i] = []
	while line.update():
		seen.append(line.at())
	assert_eq(seen, [Vector2i(12, -1), Vector2i(14, -2), Vector2i(16, -3), Vector2i(18, -4)] as Array[Vector2i])
	var shake: Gen4MoveMotion = Gen4MoveMotion.shake(Vector2i(2, 0), 0, 2)
	var places: Array[int] = []
	while shake.update():
		places.append(shake.x)
	assert_eq(places, [2, 0, -2, 0, 2, 0, -2, 0] as Array[int])
	assert_eq(Gen4MoveMotion.sunk(0, Gen4MoveMotion.WHOLE), 0, "a picture of its own size stands where it did")
	assert_eq(Gen4MoveMotion.sunk(0, Gen4MoveMotion.WHOLE / 2), 20)


func test_a_background_glows_row_by_row() -> void:
	var order := PackedByteArray()
	order.resize(Gen4MoveGlow.WAITS + 4)
	order[0] = 1
	order[1] = 0
	order[2] = Gen4MoveGlow.LAST_ROW
	order.encode_u16(Gen4MoveGlow.WAITS, 4)
	order.encode_u16(Gen4MoveGlow.WAITS + 2, 3)
	var colours := PackedByteArray()
	for row: int in 2:
		for index: int in Gen4MoveGlow.ROW:
			colours.append(row)
	var glow := Gen4MoveGlow.new(order, colours)
	var seen: Array = []
	for step: int in 9:
		var row: PackedByteArray = glow.step()
		if not row.is_empty():
			assert_eq(row.size(), Gen4MoveGlow.ROW)
			seen.append([step, row[0]])
	assert_eq(seen, [[0, 1], [2, 0], [5, 1], [7, 0]])
	assert_true(Gen4MoveGlow.new(PackedByteArray(), colours).step().is_empty())


func test_the_layers_program_has_all_it_adds() -> void:
	var code: String = Gen4MoveGround.program().code
	for part: String in [Gen4Layer.SUMMED, Gen4MoveGround.EXTRAS, Gen4MoveGround.CUT]:
		assert_string_contains(code, part)


func test_a_patch_is_drawn_into_the_tiles_it_is_seen_over() -> void: ## So that it fades and shakes with the battle's picture.
	var layer: Gen4Layer = autofree(Gen4Layer.new())
	layer.step = 0
	layer.resize(32, 32)
	layer.put_tiles(PackedByteArray(range(4 * Nds2d.TILE_PIXELS).map(func(_index: int) -> int: return 1)))
	for index: int in 3:
		layer.put_entry(index, 0, index + 1)
	var source := PackedByteArray([5, 0, 6, 0])
	var patch: Gen4Sprite = autofree(Gen4Sprite.new())
	patch.show_cells(Gen4Cells.picture(source, 4, 1))
	patch.position = Vector2(9, 3)
	layer.stamp(patch, 0x70)
	assert_eq(range(6, 12).map(func(x: int) -> int: return layer.pixel(Vector2i(x, 3))), [1, 0x75, 1, 0x76, 1, 1], "Over two tiles, nothing where it is clear.")


func test_a_taught_chatot_speaks_as_itself_and_in_no_recording() -> void:
	var view: Gen4BattleView = _view()
	for case: Array in [[{}, {}, true], [{}, {"transformed": true}, false], [{"seen_again": true}, {}, false]]:
		view.setup = case[0]
		view.cry(0, {"species": Gen4ChatotCry.SPECIES}.merged(case[1]))
		assert_eq(view.page.sounds.back()["own"], case[2])
