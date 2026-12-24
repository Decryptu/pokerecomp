extends GutTest

const ROUTE: int = 26
const TOWN: int = 5
const RIBBON: Dictionary = {RomRegistry.RUBY: 0x83B, RomRegistry.EMERALD: 0x89B}

var asked: Array = []
var data: Gen3MenuFixture
var events: Gen3EventData


func before_each() -> void:
	asked.clear()
	_cartridge(RomRegistry.EMERALD)


func _cartridge(game: StringName) -> void:
	data = Gen3MenuFixture.cartridge(game)
	var layout := PackedByteArray()
	layout.resize(28 * 15)
	layout.fill(ROUTE)
	layout[0] = TOWN
	data.sections[&"region_map"] = Gen3Assets.from_runs({"layout": layout})
	events = Gen3MenuFixture.events_for(data)


func _open(options: Dictionary = {}) -> Gen3PokenavScreen:
	var screen := Gen3PokenavScreen.new(data, events, options)
	Gen3MenuFixture.settle(screen, 60)
	screen.take_sounds()
	return screen


func _press(screen: Gen3PokenavScreen, buttons: Array, after: int = 120) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, after)


func _host(answer: Callable) -> Callable:
	return func(name: StringName, options: Dictionary) -> Gen3Screen:
		asked.append([name, options])
		return answer.call()


func _ids(screen: Gen3PokenavScreen) -> Array:
	return screen.take_sounds().map(func(sound: Dictionary) -> int: return sound["id"])


func test_the_main_menu_lists_what_the_player_has() -> void:
	assert_eq(_open().entries, ["map", "condition", "off"] as Array[String])
	events.flag_set(0x130)
	events.flag_set(RIBBON[RomRegistry.EMERALD])
	assert_eq(_open().entries, ["map", "condition", "trainers", "ribbons", "off"] as Array[String])
	_cartridge(RomRegistry.RUBY)
	assert_eq(_open().entries, ["map", "condition", "trainers", "off"] as Array[String], "Ruby always has Trainer's Eyes.")


func test_the_cursor_wraps_and_the_message_follows() -> void:
	var screen: Gen3PokenavScreen = _open()
	_press(screen, [PokeButton.UP], 10)
	assert_eq([screen.cursor, screen.described], [2, "off"])
	_press(screen, [PokeButton.DOWN], 10)
	assert_eq([screen.cursor, screen.described], [0, "map"])


func test_b_leaves_each_submenu_on_the_entry_that_opened_it() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		_cartridge(game)
		var screen: Gen3PokenavScreen = _open()
		_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.A])
		assert_eq([screen.menu, screen.cursor], [&"search", 0], game)
		_press(screen, [PokeButton.B])
		assert_eq([screen.menu, screen.cursor], [&"condition", 1], game)
		_press(screen, [PokeButton.B])
		assert_eq([screen.menu, screen.cursor], [&"main", 1], game)
		_press(screen, [PokeButton.B])
		assert_eq(screen.result, {"action": "close"}, game)


func test_a_page_nobody_provides_is_refused_and_the_menu_stays() -> void:
	var screen: Gen3PokenavScreen = _open({"open_screen": _host(func() -> Gen3Screen: return null)})
	_press(screen, [PokeButton.DOWN, PokeButton.A])
	screen.take_sounds()
	_press(screen, [PokeButton.A])
	assert_eq(asked, [[&"condition", {"mode": &"party"}]])
	assert_eq(_ids(screen), [32])
	_press(screen, [PokeButton.DOWN], 10)
	assert_eq([screen.menu, screen.cursor], [&"condition", 1])


func test_the_lesson_lets_only_a_call_through_then_the_way_out() -> void:
	var lesson: Dictionary = {"called": false}
	var screen: Gen3PokenavScreen = _open({"lesson": lesson, "open_screen": _host(func() -> Gen3Screen: return null)})
	_press(screen, [PokeButton.B, PokeButton.A])
	assert_eq([screen.finished, screen.menu, asked, _ids(screen)], [false, &"main", [], [32, 32]])
	lesson["called"] = true
	_press(screen, [PokeButton.A])
	assert_eq([screen.menu, _ids(screen)], [&"main", [32]])
	_press(screen, [PokeButton.B])
	assert_true(screen.finished)


func test_a_page_of_the_host_returns_to_its_entry() -> void:
	var child := Gen3Screen.new()
	var screen: Gen3PokenavScreen = _open({"open_screen": _host(func() -> Gen3Screen: return child)})
	_press(screen, [PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.A])
	assert_eq(asked, [[&"condition", {"mode": &"search", "category": 1}]])
	child.finish({"action": "close"})
	Gen3MenuFixture.settle(screen, 120)
	assert_eq([screen.menu, screen.cursor], [&"search", 1])


func test_ribbons_need_a_winner_in_the_party_or_the_boxes() -> void:
	events.flag_set(RIBBON[RomRegistry.EMERALD])
	var screen: Gen3PokenavScreen = _open({"open_screen": _host(func() -> Gen3Screen: return null)})
	_press(screen, [PokeButton.UP, PokeButton.UP], 10)
	screen.take_sounds()
	_press(screen, [PokeButton.A], 10)
	assert_eq([screen.described, asked], ["no_ribbons", []])
	_press(screen, [PokeButton.A], 10)
	assert_eq([screen.described, _ids(screen)], ["ribbons", [32, 5]], "The next press brings the description back.")
	Gen3Storage.of(data, events).boxes[3][7] = Gen3MenuFixture.mon("WINNER", {"ribbons": {"cool": 1}})
	_press(screen, [PokeButton.A], 10)
	assert_eq(asked, [[&"ribbons", {}]])


func test_the_map_moves_zooms_and_remembers_the_zoom() -> void:
	for game: StringName in [RomRegistry.RUBY, RomRegistry.EMERALD]:
		_cartridge(game)
		var screen: Gen3PokenavScreen = _open()
		_press(screen, [PokeButton.A])
		var from: Vector2i = screen.page.cell
		_press(screen, [PokeButton.RIGHT, PokeButton.DOWN], 10)
		assert_eq(screen.page.cell, from + Vector2i.ONE, game)
		assert_eq([screen.page.section, screen.page.zoomed], [ROUTE, false], game)
		_press(screen, [PokeButton.A])
		assert_true(screen.page.zoomed, game)
		_press(screen, [PokeButton.B])
		assert_null(screen.page, game)
		assert_eq([screen.menu, screen.cursor], [&"main", 0], game)
		_press(screen, [PokeButton.A])
		assert_true(screen.page.zoomed, game)


func test_landmarks_wait_for_their_flags() -> void:
	var run := PackedByteArray([0xFF, 0xFF])
	run.append_array(Gen3Text.encode("ROAD"))
	run.append_array([0x34, 0x01])
	run.append_array(Gen3Text.encode("CAVE"))
	var assets := Gen3Assets.from_runs({"landmark_%d_2" % ROUTE: run})
	assert_eq(Gen3PokenavMap.landmarks(assets, events, ROUTE, 2).size(), 1)
	events.flag_set(0x134)
	assert_eq(Gen3PokenavMap.landmarks(assets, events, ROUTE, 2), [Gen3Text.encode("ROAD"), Gen3Text.encode("CAVE")] as Array[PackedByteArray])
	assert_eq(Gen3PokenavMap.landmarks(assets, events, ROUTE, 1).size(), 0)


func test_the_city_key_scrolls_a_word_at_a_time() -> void:
	var ruby: Callable = func(ticks: int) -> int: return Gen3PokenavMap.key_offset(&"ruby", ticks)
	assert_eq([0, 12, 13, 134, 149, 270, 285].map(ruby), [47, 59, 0, 0, 15, 15, 30])
	var emerald: Callable = func(ticks: int) -> int: return Gen3PokenavMap.key_offset(&"emerald", ticks)
	assert_eq([0, 150, 162, 282, 294, 678, 690, 691, 811, 812].map(emerald), [0, 0, 12, 12, 24, 48, 60, 0, 0, 1])
