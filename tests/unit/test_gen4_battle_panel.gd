extends GutTest

## The battle's bottom screen over a cartridge whose pictures are all empty.

const UP: int = 0 # The ways the cursor goes.
const DOWN: int = 1
const LEFT: int = 2
const RIGHT: int = 3
const SHEET_WIDTH: int = 64


class Cartridge:
	extends GameData

	var files: Gen4Files

	func _init() -> void:
		id = &"platinum"
		var blank: Array[PackedByteArray] = []
		blank.resize(400)
		blank.fill(PackedByteArray())
		var map := PackedByteArray()
		map.resize(0x24 + 32 * 32 * 2)
		map.encode_u16(0x18, 256)
		map.encode_u16(0x1A, 256)
		map.encode_u32(0x20, 32 * 32 * 2)
		var maps: Array[PackedByteArray] = []
		maps.resize(400)
		maps.fill(map)
		files = Gen4Files.from_members({&"batt_bg": maps, &"batt_obj": blank, &"font": blank, &"poke_icon": blank, &"ev_pokeselect": blank})

	func gen4_files() -> Gen4Files:
		return files


class Board: # Three buttons in a row; the sheet's entries are the numbers of their places.
	extends Gen4BattleSubScreen

	const LOOKS: Array = [Vector2i(0, 0), Vector2i(8, 0), Vector2i(16, 0), Vector2i(24, 0)]

	var chosen: Array[int] = []

	func _init(over: Gen4Page) -> void:
		super(over, Gen4State.new(), false)
		kinds = {&"button": [Vector2i(4, 4), 0, LOOKS, HOPS], &"still": [Vector2i(4, 4), 0, LOOKS, []]}
		sheets.append({"width": SHEET_WIDTH, "height": 8, "entries": PackedInt32Array(range(SHEET_WIDTH * 8))})
		show_buttons(
			[[Rect2i(0, 0, 32, 32), Vector2i(0, 0), &"button"], [Rect2i(32, 0, 32, 32), Vector2i(4, 0), &"still"], [Rect2i(64, 0, 32, 32), Vector2i(8, 0), &"button"]],
			[[0, 0, 0, 1], [1, 1, 0, 2], [2, 2, 1, 2]], 0)

	func wait() -> void:
		chosen.append(await choose())

	func corner(button: int) -> int: # The entry in the button's first tile.
		return surface.layer(Layer.BUTTONS).entries[button * 4]


var _pad: Gen4Pad


func before_each() -> void:
	_pad = Gen4Pad.new()


func _page() -> Gen4Page:
	var page := Gen4Page.new(Cartridge.new())
	autofree(page.top)
	autofree(page.bottom)
	return page


func _press(button: int) -> Gen4Pad:
	return _pad.step([button] as Array[int], [button] as Array[int])


func _tap(at: Vector2i) -> Gen4Pad:
	return _pad.step([] as Array[int], [] as Array[int], at)


func _nothing() -> Gen4Pad:
	return _pad.step([] as Array[int])


# --- The cursor -----------------------------------------------------------------------------------------------

func test_the_cursor_passes_over_what_is_absent_and_stops_at_the_edge() -> void:
	var grid: Array = [[0, 1], [2, 3], [4, 4]]
	assert_eq(Gen4BattleCursor.across(grid, Vector2i(0, 0), RIGHT, []), Vector2i(1, 0))
	assert_eq(Gen4BattleCursor.across(grid, Vector2i(0, 0), UP, []), Vector2i(0, 0))
	assert_eq(Gen4BattleCursor.across(grid, Vector2i(1, 0), DOWN, [3]), Vector2i(1, 2))
	assert_eq(Gen4BattleCursor.across(grid, Vector2i(0, 2), RIGHT, []), Vector2i(0, 2), "both places are the one button")


func test_the_cursor_goes_back_to_the_button_it_came_from() -> void:
	var cursor := Gen4BattleCursor.new(_page(), 0, 0, 0)
	var ways: Array = Gen4BattlePartyLayout.SCREENS[&"moves"]["ways"]
	cursor.start(0)
	assert_true(cursor.walk(ways, DOWN, []))
	assert_eq(cursor.at, 2)
	cursor.start(6)
	assert_true(cursor.walk(ways, UP, []))
	assert_eq(cursor.at, 3)
	assert_true(cursor.walk(ways, DOWN, []))
	assert_eq(cursor.at, 6, "not the neighbour it has of its own")
	cursor.start(3)
	assert_true(cursor.walk(ways, DOWN, []))
	assert_eq(cursor.at, 7)


func test_the_cursor_walks_past_empty_slots() -> void:
	var cursor := Gen4BattleCursor.new(_page(), 0, 0, 0)
	var ways: Array = Gen4BattlePartyLayout.SCREENS[&"party"]["ways"]
	cursor.start(1)
	assert_true(cursor.walk(ways, DOWN, [2, 3, 4, 5]))
	assert_eq(cursor.at, 6)


func test_the_places_of_moves_a_pokemon_lacks_have_a_look_on_every_page() -> void:
	var lacks: Array = range(1, Gen4Mon.MOVES)
	for which: StringName in [&"moves", &"about", &"restore"]:
		for slot: int in Gen4Mon.MOVES:
			var button: Array = Gen4BattlePartyLayout.SCREENS[which]["buttons"][slot]
			var looks: Array = Gen4BattlePartyLayout.KINDS[button[Gen4BattleSubScreen.Part.KIND]][Gen4BattleSubScreen.Kind.LOOKS]
			assert_lt(Gen4BattlePartyScreen.look_on(which, slot, 0, lacks), looks.size(), "%s %d" % [which, slot])


func test_the_first_key_only_brings_the_cursor_out() -> void:
	var cursor := Gen4BattleCursor.new(_page(), 0, 0, 0)
	assert_false(cursor.wakes(_press(PokeButton.START)))
	assert_true(cursor.wakes(_press(PokeButton.A)))
	assert_false(cursor.wakes(_press(PokeButton.A)))
	cursor.hide()
	assert_true(cursor.wakes(_press(PokeButton.LEFT)))


# --- The menu -------------------------------------------------------------------------------------------------

func _choose(menu: Gen4BattlePanelMenu, first: Gen4Pad) -> int:
	var button: int = menu.step(first)
	for step: int in 8:
		if button != Gen4BattlePanelMenu.NOTHING:
			break
		button = menu.step(_nothing())
	return button


func test_the_pen_and_the_keys_press_the_same_buttons() -> void:
	var menu := Gen4BattlePanelMenu.new(_page(), false, 0)
	for which: StringName in [&"action", &"park", &"move", &"target", &"yes_no"]:
		var buttons: Array = Gen4BattlePanelScreens.SCREENS[which]["buttons"]
		for button: int in buttons.size():
			menu.open(which, [])
			assert_eq(_choose(menu, _tap((buttons[button][Gen4BattlePanelScreens.Part.TOUCH] as Rect2i).get_center())), button, "%s %d with the pen" % [which, button])
			_nothing()
			menu.cursor.shown = true
			menu.open(which, [], menu.spot_of(button))
			assert_eq(_choose(menu, _press(PokeButton.A)), button, "%s %d with the keys" % [which, button])
			_nothing()


func test_the_action_buttons_have_ways_of_their_own() -> void:
	var menu := Gen4BattlePanelMenu.new(_page(), false, 0)
	menu.cursor.shown = true
	menu.open(&"action", [])
	menu.step(_press(PokeButton.RIGHT))
	assert_eq(menu.at, Vector2i(2, 1), "from the wide button to the one under its right end")
	menu.step(_press(PokeButton.LEFT))
	assert_eq(menu.at, Vector2i(1, 1))
	menu.step(_press(PokeButton.UP))
	assert_eq(menu.at, Vector2i(1, 1), "nothing leads up from the middle")
	assert_eq(_choose(menu, _press(PokeButton.B)), Gen4BattlePanelMenu.NOTHING, "nor back from here")


func test_b_goes_back_from_the_moves_and_a_mute_button_stays_silent() -> void:
	var menu := Gen4BattlePanelMenu.new(_page(), false, 0)
	menu.cursor.shown = true
	menu.open(&"move", [])
	assert_eq(_choose(menu, _press(PokeButton.B)), Gen4BattlePanel.CANCEL)
	menu.open(&"move", [])
	menu.mute.append(1)
	assert_eq(_choose(menu, _tap(Vector2i(190, 50))), Gen4BattlePanelMenu.NOTHING)


func test_targets_that_go_together_are_one_button() -> void:
	var menu := Gen4BattlePanelMenu.new(_page(), false, 0)
	menu.cursor.shown = true
	menu.open(&"target", [])
	menu.gather([1, 3], [1, 3])
	assert_eq(_choose(menu, _press(PokeButton.A)), 1)
	menu.step(_press(PokeButton.DOWN))
	assert_eq(_choose(menu, _press(PokeButton.A)), Gen4BattlePanel.CANCEL)


# --- The pages in the menu's place ----------------------------------------------------------------------------

func test_a_button_goes_down_and_comes_back_before_it_answers() -> void:
	var board := Board.new(_page())
	board.wait()
	assert_eq(board.corner(0), 0)
	board.step(_tap(Vector2i(5, 5)))
	assert_eq(board.corner(0), 8)
	board.step(_nothing())
	assert_eq(board.corner(0), 16)
	assert_eq(board.chosen, [] as Array[int])
	for step: int in 3:
		board.step(_nothing())
	assert_eq(board.corner(0), 0)
	assert_eq(board.chosen, [0] as Array[int])


func test_dead_buttons_are_grey_and_silent_and_missing_ones_are_not_there() -> void:
	var board := Board.new(_page())
	board.off = [0]
	board.absent = [1]
	board.show_buttons(board._buttons, board._neighbours, 0)
	assert_eq(board.corner(0), 24)
	board.wait()
	board.step(_tap(Vector2i(5, 5)))
	board.step(_nothing())
	board.step(_tap(Vector2i(40, 5)))
	for step: int in 5:
		board.step(_nothing())
	assert_eq(board.chosen, [] as Array[int])
	board.step(_tap(Vector2i(70, 5)))
	for step: int in 5:
		board.step(_nothing())
	assert_eq(board.chosen, [2] as Array[int])


func test_the_keys_walk_the_page_and_b_is_its_last_button() -> void:
	var board := Board.new(_page())
	board.wait()
	board.step(_press(PokeButton.B))
	assert_eq(board.chosen, [] as Array[int], "the cursor comes out first")
	board.step(_press(PokeButton.RIGHT))
	assert_eq(board.cursor.at, 1)
	board.step(_press(PokeButton.A))
	assert_eq(board.chosen, [1] as Array[int], "a button that does not move answers at once")
	board.wait()
	board.step(_press(PokeButton.B))
	for step: int in 5:
		board.step(_nothing())
	assert_eq(board.chosen, [1, 2] as Array[int])


func test_every_page_is_drawn_with_buttons_that_exist() -> void:
	for source: Array in [[Gen4BattlePartyLayout.SCREENS, Gen4BattlePartyLayout.KINDS], [Gen4BattleBagScreen.SCREENS, Gen4BattleBagScreen.KINDS]]:
		for which: StringName in source[0]:
			var buttons: Array = source[0][which]["buttons"]
			var ways: Array = source[0][which]["ways"]
			assert_eq(ways.size(), buttons.size(), which)
			for button: int in buttons.size():
				var row: Array = buttons[button]
				assert_true(source[1].has(row[Gen4BattleSubScreen.Part.KIND]), "%s %d" % [which, button])
				assert_true(Rect2i(0, 0, 256, 192).encloses(row[Gen4BattleSubScreen.Part.TOUCH]), "%s %d is on the screen" % [which, button])
				assert_eq((ways[button] as Array).filter(func(next: int) -> bool: return next & ~Gen4BattleCursor.PREVIOUS >= buttons.size()), [], "%s %d leads to buttons" % [which, button])


# --- What the buttons say -------------------------------------------------------------------------------------

func test_the_targets_offered_follow_the_range() -> void:
	assert_eq(_places(0, 0), [1, 2, 3])
	assert_eq(_places(0, 2), [0, 1, 3])
	assert_eq(_places(Gen4BattleIds.RANGE_ADJACENT_OPPONENTS, 0), [1, 3])
	assert_eq(_places(Gen4BattleIds.RANGE_USER, 2), [2])
	assert_eq(_places(Gen4BattleIds.RANGE_ALLY, 0), [2])
	assert_eq(Gen4BattlePanelTargets.joined(1), [Rect2i(15, 3, 2, 5)], "a line between the two foes")
	assert_eq(Gen4BattlePanelTargets.joined(8), [], "and none where one is picked")


func _places(in_range: int, battler: int) -> Array:
	return Gen4BattlePanelTargets.PLACES[Gen4BattlePanelTargets.layout_of(in_range, battler)]


func test_pp_change_colour_as_they_run_out() -> void:
	var seen: Array = [[20, 20], [11, 20], [10, 20], [5, 20], [0, 20], [2, 5], [1, 5], [1, 2]].map(func(row: Array) -> Vector3i: return Gen4BattlePanel.pp_inks(row[0], row[1]))
	assert_eq(seen, [Gen4BattlePanel.PLAIN, Gen4BattlePanel.PLAIN, Gen4BattlePanel.HALF, Gen4BattlePanel.QUARTER, Gen4BattlePanel.SPENT, Gen4BattlePanel.HALF, Gen4BattlePanel.QUARTER, Gen4BattlePanel.QUARTER])


func test_counts_take_two_wide_places() -> void:
	assert_eq(Gen4BattlePanel._wide(5), "　５")
	assert_eq(Gen4BattlePanel._wide(40), "４０")


func test_an_icon_hops_by_its_health() -> void:
	var mon: Dictionary = {"status": 0, "hp": 100, "stats": [100, 1, 1, 1, 1, 1], "max_hp": 100}
	assert_eq(Gen4BattlePanel._ball_of({}), Gen4PartyGauge.Ball.NONE)
	assert_eq(Gen4BattlePanel._ball_of(mon), Gen4PartyGauge.Ball.WELL)
	assert_eq(Gen4BattlePanel._ball_of(mon.merged({"status": 8}, true)), Gen4PartyGauge.Ball.AILING)
	assert_eq(Gen4BattlePanel._ball_of(mon.merged({"hp": 0}, true)), Gen4PartyGauge.Ball.FAINTED)
	assert_eq(Gen4BattlePanel.icon_sequence(mon.merged({"status": 8}, true)), Gen4PartyPanels.Icon.STILL)


func test_a_saved_capsule_is_read_as_its_bytes() -> void:
	var flat: Array = [3, 10, 20, 0, 0, 0, 7, 30, 40]
	assert_eq(Gen4Mon.seals_of({"capsule": 1, "seals": flat}), [[3, 10, 20], [7, 30, 40]])
	assert_eq(Gen4Mon.seals_of({"capsule": 0, "seals": flat}), [], "Taken off its capsule.")
	assert_eq(Gen4Mon.seals_of({"seals": [[3, 10, 20]]}), [[3, 10, 20]])
	assert_eq(Gen4Mon.seals_of({}), [])


func test_the_catching_lessons_finger_hops_and_then_comes_down_once() -> void:
	var finger := Gen4BattleFinger.new(_page())
	finger.show(Vector2i(128, 60))
	var pressed_at: Array[int] = []
	for count: int in range(1, 121):
		finger.step()
		if finger.pressed:
			pressed_at.append(count)
			assert_eq(finger._sprite.position, Vector2(128, 68))
	assert_eq(pressed_at, [76] as Array[int], "the first whole hop after sixty steps, and four more")
	assert_false(finger._sprite.visible)
