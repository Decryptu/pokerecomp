extends GutTest


func _list(rows: Array, shown: int) -> Gen4List:
	var window: Gen4Window = autofree(Gen4Window.new(Vector2i(8, 8)))
	return Gen4List.new(window, Gen4Font.parse(PackedByteArray()), rows, shown)


func _rows(count: int) -> Array:
	return range(count).map(func(index: int) -> Array: return ["", index])


func test_a_list_keeps_the_cursor_in_the_middle_until_an_end_comes() -> void:
	var list: Gen4List = _list(_rows(8), 5)
	var seen: Array = []
	for turn: int in 7:
		list.move(1)
		seen.append(Vector2i(list.top, list.at))
	assert_eq(seen, [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(3, 4)])
	list.move(-1)
	assert_eq(list.index(), 6)
	list.move(1)
	list.move(1)
	assert_false(list.moved and list.index() != 7)


func test_a_list_passes_over_its_headers() -> void:
	var list: Gen4List = _list([["", 0], ["", Gen4List.HEADER], ["", 2]], 3)
	list.move(1)
	assert_eq(list.value(), 2)
	var pad := Gen4Pad.new()
	assert_eq(list.step(pad.step([PokeButton.A], [PokeButton.A])), 2)
	assert_eq(list.step(pad.step([PokeButton.B], [PokeButton.B])), Gen4List.CANCEL)


func test_a_menu_goes_round_only_when_told_to() -> void:
	var window: Gen4Window = autofree(Gen4Window.new(Vector2i(8, 4)))
	var menu := Gen4Menu.new(window, Gen4Font.parse(PackedByteArray()), _rows(4), 2)
	var pad := Gen4Pad.new()
	menu.step(pad.step([PokeButton.RIGHT], [PokeButton.RIGHT]))
	assert_eq([menu.value(), menu.heard], [2, true])
	menu.step(pad.step([PokeButton.RIGHT], [PokeButton.RIGHT]))
	assert_eq([menu.value(), menu.heard], [2, false])
	menu.loop = true
	menu.step(pad.step([PokeButton.RIGHT], [PokeButton.RIGHT]))
	assert_eq(menu.value(), 0)


func test_a_held_button_repeats_every_fourth_step_after_eight() -> void:
	var pad := Gen4Pad.new()
	var hits: Array = []
	for step: int in 18:
		var now: Array[int] = [PokeButton.DOWN]
		var fresh: Array[int] = []
		if step == 0:
			fresh.append(PokeButton.DOWN)
		if pad.step(now, fresh).again(PokeButton.DOWN):
			hits.append(step)
	assert_eq(hits, [0, 8, 12, 16])


func test_the_buttons_option_renames_what_is_pressed() -> void:
	var pad := Gen4Pad.new()
	pad.mode = Gen4Pad.Mode.L_IS_A
	pad.step([PokeButton.L, PokeButton.R], [PokeButton.L])
	assert_eq([pad.held, pad.pressed], [[PokeButton.A], [PokeButton.A]])
	pad.mode = Gen4Pad.Mode.START_IS_X
	assert_true(pad.step([PokeButton.START], [PokeButton.START]).hit(PokeButton.X))
