extends GutTest

## What a new Generation 4 slot shows before the field, without a cartridge: when a title listens and
## gives up, the timing and paths of the professors' talks, and the printer's rarer controls.

const Fixture := preload("res://tests/unit/nds_model_fixture.gd")


class Title extends Gen4TitlePage:
	var blinks: Array[bool] = []

	func _init() -> void:
		view = Gen4TitleView.on(bottom, 1)
		view.look(Vector3.ZERO, Vector3.FORWARD)

	func _blink(on: bool) -> void:
		blinks.append(on)


class Opener extends Gen4Page:
	var over := Title.new()
	var answers: Array = []

	func _init() -> void:
		data = null

	func step(_pad: Gen4Pad) -> void:
		if opened.is_empty() and answers.is_empty():
			open(over, answers.append)


func after_each() -> void: ## A closed page's nodes go at the end of the frame.
	await get_tree().process_frame


func _steps(page: Gen4Page, held: Array[int], most: int) -> int: ## Until the music is told to fade.
	var pad := Gen4Pad.new()
	for step: int in range(1, most + 1):
		page.advance(pad.step(held, held))
		if page.take_sounds().any(func(row: Dictionary) -> bool: return row["kind"] == "fade_out_music"):
			return step
	return -1


func _font() -> Gen4Font: ## Every letter is six pixels wide.
	var file := PackedByteArray()
	file.resize(16 + 0x200 * 17)
	file.encode_u32(0, 16)
	file.encode_u32(4, 16 + 0x200 * 16)
	file.encode_u32(8, 0x200)
	file[14] = 1
	file[15] = 1
	for index: int in 0x200:
		file[16 + 0x200 * 16 + index] = 6
	return Gen4Font.parse(file)


func test_a_title_is_deaf_for_a_second() -> void:
	var title := Title.new()
	assert_eq(_steps(title, [PokeButton.A], 60), 2 + Gen4TitlePage.HOLD)
	assert_eq(title.blinks.count(true), 1, "the prompt comes when a button counts")
	for step: int in Gen4TitlePage.FADE_OUT + 7:
		title.advance(Gen4Pad.new())
	assert_eq(title.result, {"action": &"start"})
	title.close()


func test_a_title_nobody_touches_starts_over() -> void:
	var title := Title.new()
	assert_eq(_steps(title, [], 1000), 2 + Gen4TitlePage.HOLD + title._patience())
	for step: int in Gen4TitlePage.FADE_OUT + 7:
		assert_false(title.finished)
		title.advance(Gen4Pad.new())
	assert_eq(title.result, {"action": &"restart"})
	title.close()


func test_a_backdrop_never_ends() -> void:
	var title := Title.new()
	title._backdrop = true
	title._state = Gen4TitlePage.State.RUN
	assert_eq(_steps(title, [PokeButton.A], 1000), -1)
	assert_eq(title.top.brightness, 0)
	assert_eq(title.blinks, [] as Array[bool])
	title.close()


func test_a_page_opened_from_a_page_answers_it() -> void:
	var data := GameData.new()
	data.id = RomRegistry.PLATINUM
	var game := Gen4Game.new(data, Gen4State.new(data.id))
	var under := Opener.new()
	game.push(under)
	game.step(Gen4Pad.new())
	assert_eq(game.page(), under.over)
	under.over.finish({"action": &"start"})
	game.step(Gen4Pad.new())
	assert_eq(game.page(), under)
	assert_eq(under.answers, [{"action": &"start"}])
	game.close()


func test_a_page_closes_what_it_never_got_to_show() -> void:
	var under := Opener.new()
	under.step(Gen4Pad.new())
	var over: Gen4Page = under.over
	under.close()
	assert_true(over.top.is_queued_for_deletion())


func test_a_light_of_one_wraps_round() -> void:
	assert_eq(Gen4TitleView.ten_bits(Vector3(0.0, 1.0, -1.0)), Vector3(0.0, -1.0, -1.0))
	assert_eq(Gen4TitleView.ten_bits(Vector3(0.4768, -0.001, 0.5)), Vector3(244.0 / 512.0, -1.0 / 512.0, 0.5))


func test_a_matrix_used_again_is_sent_once() -> void:
	var list: PackedByteArray = Fixture.words([NdsModelList.BEGIN, NdsModelList.TRIANGLES])
	for corner: int in 9:
		if corner % 3 == 0:
			list.append_array(Fixture.words([NdsModelList.RESTORE, [1, 2, 1][corner / 3]]))
		list.append_array(Fixture.words([NdsModelList.WIDE]) + Fixture.halves([corner % 3 * 4096, corner / 3 * 4096, 0, 0]))
	list.append_array(Fixture.words([NdsModelList.END]))
	var commands: Array = [
		NdsModelPose.NODE_MATRIX | NdsModelPose.STORES, 0, 0, 0, 1, NdsModelPose.NODE_MATRIX | NdsModelPose.STORES, 1, 0, 0, 2,
		NdsModelPose.MATERIAL, 0, NdsModelPose.SHAPE, 0, NdsModelPose.RETURN,
	]
	var nodes: Array = [Fixture.node(Vector3(10, 0, 0)), Fixture.node(Vector3(0, 5, 0))]
	var model: NdsModel = NdsModel.parse(Fixture.file({"MDL0": Fixture.model(PackedByteArray(commands), [list], nodes, 1.0, "paper")}))
	var rows: Array[Dictionary] = [{"row": 0, "kinds": [NdsModelMesh.SOLID], "hidden": false, "colour": 0x7FFF, "double": false}]
	var shapes := Gen4ModelBody.Shapes.new()
	shapes.add(model, model.pose(), rows, true)
	assert_eq(shapes.bones.map(func(bone: Dictionary) -> int: return bone["slot"]).filter(func(slot: int) -> bool: return slot > 0), [1, 2])


func test_a_sum_of_backgrounds_is_drawn_by_a_shader_of_its_own() -> void:
	var plain: Gen4Layer = autofree(Gen4Layer.new())
	var summed: Gen4Layer = autofree(Gen4Layer.new())
	summed.add_up(26, 10)
	assert_ne((summed.material as ShaderMaterial).shader, (plain.material as ShaderMaterial).shader)
	assert_true((summed.material as ShaderMaterial).shader.code.contains(Gen4Layer.SUMMED))
	assert_eq((summed.material as ShaderMaterial).get_shader_parameter(&"parts"), Vector2(1.0, 0.625))


func test_the_mark_flashes_three_quarters_of_the_time() -> void:
	var palette := Gen4Palette.new(Gen4Palette.ROW)
	for index: int in Gen4Palette.ROW:
		palette.set_colour(index, Color8(index, 0, 0))
	var blink := Gen4IndicatorBlink.new(palette)
	var seen: int = 0
	for step: int in 64:
		blink.step()
		seen += int(palette.colour(Gen4IndicatorBlink.FIRST) != palette.colour(Gen4Font.PAPER))
	assert_eq(seen, 48)
	blink.stop()
	assert_eq(palette.colour(Gen4IndicatorBlink.FIRST + 3), Color8(Gen4IndicatorBlink.FIRST + 3, 0, 0))


func test_oak_greets_by_the_hour() -> void:
	var greetings: Array = [0, 3, 4, 10, 11, 15, 16, 18, 19, 23].map(Gen4IntroOak.greeting)
	assert_eq(greetings, [4, 4, 0, 0, 1, 1, 2, 2, 3, 3])


func test_the_ball_s_pokemon_leaves_one_screen_and_lands_on_the_other() -> void:
	for family: StringName in [&"platinum", &"diamond"]:
		var path: Array = Gen4IntroJump.path(family)
		assert_eq(path[0], [Gen4IntroJump.On.BOTTOM, Vector2i(0, Gen4IntroJump.HIDDEN), Vector2i.ZERO])
		assert_eq(path[-1][0], Gen4IntroJump.On.TOP)
		assert_eq((path[-1][1] as Vector2i).y, 0, "on the ground")
		var screens: Array = path.map(func(row: Array) -> int: return row[0])
		var sorted: Array = screens.duplicate()
		sorted.sort()
		assert_eq(screens, sorted, "never back down")


func test_a_centred_text_starts_where_the_middle_says() -> void:
	var window: Gen4Window = autofree(Gen4Window.new(Vector2i(4, 2)))
	var printer := Gen4Printer.new(window, _font(), "{ALN_CENTER}ab")
	printer.finish()
	assert_eq(printer._pen.x, (32 - 12) / 2 + 12)
	printer = Gen4Printer.new(window, _font(), "{ALN_RIGHT}ab")
	printer.finish()
	assert_eq(printer._pen.x, 32)


func test_a_touch_passes_a_stop_only_where_it_may() -> void:
	for by_touch: bool in [true, false]:
		var window: Gen4Window = autofree(Gen4Window.new(Vector2i(4, 2)))
		var printer := Gen4Printer.new(window, _font(), "a\rb")
		printer.by_touch = by_touch
		var pad := Gen4Pad.new()
		for step: int in 4:
			printer.step(pad.step([], []))
		assert_true(printer.waiting())
		printer.step(pad.step([], [], Vector2i(5, 5)))
		assert_eq(printer.waiting(), not by_touch)
