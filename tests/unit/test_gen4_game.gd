extends GutTest


class Page extends Gen4Page:
	var seen: Array = []

	func _init() -> void:
		data = null

	func step(pad: Gen4Pad) -> void:
		seen.append([pad.pressed.duplicate(), pad.touch, pad.touched, pad.lifted])
		if pad.hit(PokeButton.B):
			finish({"out": true})


class Part extends RefCounted:
	var page: Gen4Page

	func _init(on: Gen4Page) -> void:
		page = on


class PageWithParts extends Page:
	var part := Part.new(self)
	var gone := Node.new()
	var parts: Array[Part] = [Part.new(self)]
	var then: Callable = func() -> void: finish({})


func _game() -> Gen4Game:
	var data := GameData.new()
	data.id = RomRegistry.PLATINUM
	return Gen4Game.new(data, Gen4State.new(data.id))


func _screen(game: Gen4Game, window: Node = self) -> Gen4GameScreen:
	var screen: Gen4GameScreen = load("res://game/gen4/gen4_game_screen.tscn").instantiate()
	screen._data = game.data
	window.add_child(screen)
	autofree(screen)
	screen.play(game)
	screen.set_process(false)
	return screen


func test_a_page_answers_whoever_opened_it() -> void:
	var game: Gen4Game = _game()
	var under := Page.new()
	var over := Page.new()
	var answers: Array = []
	game.push(under)
	game.push(over, func(answer: Dictionary) -> void: answers.append(answer))
	game.step(Gen4Pad.new().step([PokeButton.B], [PokeButton.B]))
	assert_eq(answers, [{"out": true}])
	assert_eq(game.page(), under)
	assert_eq(under.seen.size(), 0)
	game.push(null, func(answer: Dictionary) -> void: answers.append(answer))
	assert_eq(answers[1], {})
	game.close()


func test_a_closed_page_is_freed_though_its_parts_hold_it() -> void:
	var game: Gen4Game = _game()
	game.push(PageWithParts.new())
	var seen: WeakRef = weakref(game.page())
	assert_not_null(seen.get_ref())
	(game.page() as PageWithParts).gone.free()
	game.close()
	assert_null(seen.get_ref())


func test_play_time_counts_thirty_steps_a_second_once_it_runs() -> void:
	var game: Gen4Game = _game()
	for index: int in 30:
		game.step(Gen4Pad.new())
	assert_eq(game.state.play_seconds, 0)
	game.count_time()
	for index: int in 60:
		game.step(Gen4Pad.new())
	assert_eq(game.state.play_seconds, 2)
	game.state.play_seconds = Gen4Game.MOST_SECONDS
	for index: int in 30:
		game.step(Gen4Pad.new())
	assert_eq(game.state.play_seconds, Gen4Game.MOST_SECONDS)


func _click(window: Viewport, at: Vector2, down: bool) -> void: # Its controls may take it first.
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	event.global_position = at
	window.push_input(event)


func test_a_tap_between_two_steps_still_reaches_the_page() -> void:
	var game: Gen4Game = _game()
	var page := Page.new()
	game.push(page)
	var window := SubViewport.new() # Away from the test runner's own controls.
	window.size = Vector2i(1280, 720)
	add_child_autofree(window)
	var screen: Gen4GameScreen = _screen(game, window)
	var display: Gen4Display = screen.get_node("%Screen")
	var areas: Array[Rect2] = Gen4Display.fit(display.size, display.layout)
	var point: Vector2 = display.get_global_transform_with_canvas() * (areas[1].position + Vector2(50.5, 8.5) * areas[1].size / Vector2(Gen4Display.NATIVE))
	_click(window, point, true)
	_click(window, point, false)
	screen._step()
	screen._step()
	assert_eq(page.seen[0].slice(1), [Vector2i(50, 8), true, false])
	assert_eq(page.seen[1].slice(1), [Gen4Pad.NO_TOUCH, false, true])
	_click(window, display.get_global_transform_with_canvas() * areas[0].get_center(), true)
	screen._step()
	assert_eq(page.seen[2][1], Gen4Pad.NO_TOUCH, "the top screen feels nothing")


func test_a_finger_is_the_pen_and_a_stylus_presses_the_buttons() -> void:
	var game: Gen4Game = _game()
	var page := Page.new()
	game.push(page)
	var window := SubViewport.new()
	window.size = Vector2i(1200, 700)
	add_child_autofree(window)
	var screen: Gen4GameScreen = _screen(game, window)
	var display: Gen4Display = screen.get_node("%Screen")
	var finger := InputEventScreenTouch.new()
	finger.index = 1
	finger.pressed = true
	finger.position = display.get_global_transform_with_canvas() * Gen4Display.fit(display.size, display.layout)[1].get_center()
	window.push_input(finger, true)
	screen._step()
	assert_eq(page.seen[0][1], Vector2i(128, 96), "nothing in the scene keeps it")
	var pad: Gen2TouchPad = screen.get_node("%TouchPad")
	pad.show()
	var stylus := InputEventMouseButton.new()
	stylus.button_index = MOUSE_BUTTON_LEFT
	stylus.pressed = true
	stylus.position = pad.get_global_transform_with_canvas() * (pad.layout().button_rects(pad.area(), pad.orientation(), PokeTouchLayout.DUAL)[PokeButton.A].get_center() * Gen2LauncherUI.point_scale(pad))
	window.push_input(stylus, true)
	assert_true(pad._is_held(PokeButton.A))
	pad.release_all()


func test_both_screens_fit_any_window_at_a_whole_scale() -> void:
	var stacked: Array[Rect2] = Gen4Display.fit(Vector2(600, 900), Gen4Display.Layout.AUTO)
	assert_eq(stacked, [Rect2(44, 66, 512, 384), Rect2(44, 450, 512, 384)] as Array[Rect2])
	var beside: Array[Rect2] = Gen4Display.fit(Vector2(1600, 700), Gen4Display.Layout.AUTO)
	assert_eq(beside, [Rect2(32, 62, 768, 576), Rect2(800, 62, 768, 576)] as Array[Rect2])
	var large: Array[Rect2] = Gen4Display.fit(Vector2(1280, 576), Gen4Display.Layout.LARGE_TOP)
	assert_eq(large, [Rect2(0, 0, 768, 576), Rect2(768, 192, 512, 384)] as Array[Rect2])
	assert_false(Gen4Display.fit(Vector2(512, 384), Gen4Display.Layout.AUTO, true)[1].has_area())


func test_a_state_comes_back_from_json_as_it_was() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	state.player_name = "LUCAS"
	state.trainer_id = 0x12345678
	state.play_seconds = 3725
	state.set_flag(300)
	state.set_variable(0x4010, 7)
	state.party.append({"species": 387, "level": 5, "egg": false})
	state.place = {"map": 414, "x": 5}
	var slot := Gen2SaveData.new()
	state.store_in(slot)
	assert_eq(slot.player_id, 0x5678)
	assert_eq([slot.game_time.hours, slot.game_time.minutes, slot.game_time.seconds], [1, 2, 5])
	var read: Gen2SaveData = Gen2SaveData.from_dict(JSON.parse_string(JSON.stringify(slot.to_dict())))
	assert_eq(Gen4State.from_dict(read.gen4).to_dict(), state.to_dict())


func test_the_right_stick_carries_a_pen() -> void:
	var pen := Gen4StickPen.new()
	assert_eq(pen.move(Vector2.ZERO, false), Gen4Pad.NO_TOUCH)
	assert_eq(pen.mark(), Gen4Pad.NO_TOUCH, "nobody uses it")
	assert_eq(pen.move(Vector2(1, 0), false), Gen4Pad.NO_TOUCH)
	assert_eq(pen.mark(), Vector2i(128 + int(Gen4StickPen.PACE), 96))
	assert_eq(pen.move(Vector2.ZERO, true), pen.mark())
	for step: int in 60:
		pen.move(Vector2(1, 1), false)
	assert_eq(pen.mark(), Gen4Surface.SIZE - Vector2i.ONE)
