extends GutTest

const Rules = preload("res://game/gen4/gen4_heart_gold_start_menu_rules.gd")
const Choice = preload("res://game/gen4/gen4_heart_gold_lower_menu_choice.gd")
const PartyMenu = preload("res://game/gen4/gen4_heart_gold_party_menu.gd")
const TownMap = preload("res://game/gen4/gen4_heart_gold_town_map_rules.gd")
const Pokegear = preload("res://game/gen4/gen4_heart_gold_pokegear_page.gd")
const TOWN: int = 60
const JOHTO_TOWN := Vector2i(8, 6) ## Blocks.
const KANTO_TOWN := Vector2i(35, 6)

var state: Gen4State


func before_each() -> void:
	state = Gen4State.new(&"heartgold")


func _give(actions: Array) -> void:
	for action: StringName in actions:
		state.set_flag(Rules.GIVEN[action])


func _menu(own: int = 0) -> Array[StringName]:
	var out: Array[StringName] = Rules.places(state, TOWN)
	for row: int in own:
		out.append(StringName("own%d" % row))
	return out


func test_an_icon_keeps_its_place_while_those_before_it_are_not_given_yet() -> void:
	assert_eq(_menu(), [&"", &"", &"", &"", &"", &"", &"", &""])
	_give([&"pokemon", &"save"])
	assert_eq(_menu(), [&"", &"pokemon", &"", &"", &"", &"save", &"", &""])
	_give(Rules.GIVEN.keys())
	assert_eq(_menu(), [&"pokedex", &"pokemon", &"bag", &"pokegear", &"trainer", &"save", &"options", &""])


func test_a_place_with_rules_of_its_own_can_be_left_but_not_saved_in() -> void:
	_give(Rules.GIVEN.keys())
	state.set_flag(Rules.CONTEST)
	assert_eq(Rules.kind(state, TOWN), Rules.Kind.CONTEST)
	assert_eq(_menu()[0], &"retire")
	assert_does_not_have(_menu(), &"save")
	assert_does_not_have(_menu(), &"bag")
	state.set_flag(Rules.CONTEST, false)
	state.set_flag(Gen4FieldFlags.SAFARI)
	assert_has(_menu(), &"bag")
	assert_does_not_have(_menu(), &"save")
	state.set_flag(Gen4FieldFlags.SAFARI, false)
	assert_eq(Rules.places(state, Rules.PARTNER_ROOM), [&"pokemon", &"trainer", &"options", &"", &"", &"", &"", &""])


func test_the_menu_opens_where_the_cursor_stood_or_on_the_first_icon() -> void:
	_give([&"pokemon", &"trainer"])
	assert_eq(Rules.first(_menu(1), &"trainer"), 4)
	assert_eq(Rules.first(_menu(1), &""), 1)
	assert_eq(Rules.first(_menu(1), &"bag"), 1)
	state = Gen4State.new(&"heartgold")
	assert_eq(Rules.first(_menu(1), &""), Rules.OWN, "with nothing given yet, on this project's first row")


func test_the_cursor_goes_round_a_column_past_what_is_missing() -> void:
	_give([&"pokedex", &"bag", &"trainer", &"save", &"options"])
	var menu: Array[StringName] = _menu(3)
	assert_eq(Rules.moved(menu, 0, Vector2i.DOWN), 2)
	assert_eq(Rules.moved(menu, 2, Vector2i.DOWN), 0)
	assert_eq(Rules.moved(menu, 4, Vector2i.UP), 6)
	assert_eq(Rules.moved(menu, Rules.OWN, Vector2i.UP), Rules.OWN + 2)
	assert_eq(Rules.moved(menu, 0, Vector2i.ZERO), 0)


func test_the_cursor_crosses_to_this_projects_rows_and_comes_round() -> void:
	_give(Rules.GIVEN.keys())
	var menu: Array[StringName] = _menu(2)
	assert_eq(Rules.moved(menu, 0, Vector2i.RIGHT), 4)
	assert_eq(Rules.moved(menu, 4, Vector2i.RIGHT), Rules.OWN)
	assert_eq(Rules.moved(menu, Rules.OWN, Vector2i.RIGHT), 0)
	assert_eq(Rules.moved(menu, 3, Vector2i.RIGHT), 6, "the last icon of the first column has none beside it")
	assert_eq(Rules.moved(menu, 6, Vector2i.RIGHT), Rules.OWN + 1)
	assert_eq(Rules.moved(menu, 3, Vector2i.LEFT), Rules.OWN + 1)


func test_registered_items_are_shown_where_they_can_be_used() -> void:
	state.registered = [450, 0]
	assert_eq(Rules.registered(state, TOWN, 0), 450)
	assert_eq(Rules.registered(state, TOWN, 1), 0)
	assert_eq(Rules.registered(state, TOWN, 2), 0)
	assert_eq(Rules.registered(state, Rules.PARTNER_ROOM, 0), 0)
	state.set_flag(Rules.CONTEST)
	assert_eq(Rules.registered(state, TOWN, 0), 0)


func test_answers_stand_in_one_column_up_to_four_and_then_in_two() -> void:
	assert_false(Choice.fits(1))
	assert_true(Choice.fits(8))
	assert_false(Choice.fits(9))
	for count: int in range(Choice.FEWEST, Choice.MOST + 1):
		for at: int in count:
			assert_true(Rect2i(0, 0, 32, 24).encloses(Choice.text_area(count, at)), "%d of %d" % [at, count])
	assert_eq(Choice.moved(3, 2, Vector2i.DOWN), 2)
	assert_eq(Choice.moved(3, 0, Vector2i.RIGHT), 0)
	assert_eq(Choice.moved(6, 0, Vector2i.RIGHT), 1)
	assert_eq(Choice.moved(6, 1, Vector2i.DOWN), 3)
	assert_eq(Choice.moved(7, 6, Vector2i.UP), 5, "an odd last one stands on the right")
	assert_eq(Choice.moved(7, 4, Vector2i.DOWN), 6)


func test_what_is_told_of_a_save_leaves_out_a_pokedex_with_nothing_in_it() -> void:
	state.player_name = "GOLD"
	state.play_seconds = 100 * 3600 + 5 * 60 + 59
	state.badges = 0x105
	var numbers: PackedByteArray = PackedInt32Array([0, 1 << 16]).to_byte_array() # Of the third species alone.
	var files := Gen4Files.from_members({&"johtozukan": [numbers], &"pokezukan": [PackedByteArray()]}) # Sinnoh's is on the cartridge too, and counts for nothing.
	state.dex_seen = {1: true, 2: true, 3: true}
	state.dex_caught = {2: true, 3: true}
	assert_eq(Gen4HeartGoldLowerMenuSave.values(files, state), PackedStringArray(["GOLD", "3", "", "100:05"]))
	state.extra["dex"] = {"obtained": true}
	assert_eq(Gen4HeartGoldLowerMenuSave.values(files, state)[2], "1", "Of Johto's alone, and caught.")
	state.extra["dex"]["national"] = true
	assert_eq(Gen4HeartGoldLowerMenuSave.values(files, state)[2], "2")


func test_the_partys_buttons_fill_the_right_column_first_with_the_way_out_last() -> void:
	assert_eq(PartyMenu.way_out(3, false), 2)
	assert_eq(PartyMenu.way_out(6, false), 3)
	assert_eq(PartyMenu.way_out(5, true), 4)
	var places: Array = range(6).map(func(index: int) -> int: return PartyMenu.place(index, 6, false))
	assert_eq(places, [0, 1, 2, PartyMenu.OUT, PartyMenu.FIRST_LEFT, PartyMenu.FIRST_LEFT + 1])
	assert_eq(PartyMenu.place(0, 5, true), PartyMenu.FIRST_SECOND)
	assert_eq(PartyMenu.place(4, 5, true), PartyMenu.OUT)


func test_the_partys_cursor_goes_round_its_column_and_across() -> void:
	assert_eq(PartyMenu.moved(0, 6, false, PokeButton.UP), 3)
	assert_eq(PartyMenu.moved(3, 6, false, PokeButton.DOWN), 0)
	assert_eq(PartyMenu.moved(0, 6, false, PokeButton.LEFT), 4)
	assert_eq(PartyMenu.moved(2, 6, false, PokeButton.LEFT), 5)
	assert_eq(PartyMenu.moved(5, 6, false, PokeButton.RIGHT), 1)
	assert_eq(PartyMenu.moved(3, 6, false, PokeButton.LEFT), 3, "nothing is beside the way out")
	assert_eq(PartyMenu.moved(0, 4, false, PokeButton.LEFT), 0)
	assert_eq(PartyMenu.moved(4, 5, true, PokeButton.DOWN), 0)


func test_the_partys_texts_are_found_where_sinnohs_are() -> void:
	var bank := PackedStringArray()
	for entry: int in 200:
		bank.append(str(entry))
	var texts: PackedStringArray = Gen4HeartGoldPartyPage.arranged(bank)
	assert_eq(texts[30], "31")
	assert_eq(texts[91], "92")
	assert_eq(texts[118], "107")
	assert_eq(texts[203], "189")
	assert_eq(texts[Gen4PartyItems.Entry.INCREASE], "175 176")
	var last: int = -1
	for run: Vector3i in Gen4HeartGoldPartyPage.TEXTS:
		assert_between(run.x, last + 1, run.y)
		last = run.y


static func _place(map: int, square: Vector2i) -> PackedByteArray: ## A row of `sLocationSpecs`, one square large.
	var out := PackedByteArray([map & 0xFF, map >> 8, square.x, square.y, 0x11, 0, map & 0x7F, 1, 0, 0, 0, 0, 40, 2, 1, 1])
	return out


static func _flight(map: int, block: Vector2i, flag: int) -> PackedByteArray: ## A row of `gMapFlypointParams`, one square large.
	return PackedByteArray([map & 0xFF, map >> 8, map & 0xFF, map >> 8, flag, 0, block.x, block.y, 50, 3, 0x11, 0x11, 0, 0])


static func _map(level: int) -> TownMap:
	var places: PackedByteArray = _place(70, JOHTO_TOWN + TownMap.LOWER) + _place(50, KANTO_TOWN + TownMap.LOWER) + _place(TownMap.SINJOH_RUINS, Vector2i(5, 3))
	return TownMap.new(places, _flight(70, JOHTO_TOWN, 1) + _flight(50, KANTO_TOWN, 2) + _flight(TownMap.INDIGO_PLATEAU, Vector2i(28, 9), 3), level)


func test_the_border_of_johto_and_kanto_has_mt_silver_beyond_it() -> void:
	assert_eq(TownMap.region_of(Vector2i(21, 8)), TownMap.Region.JOHTO)
	assert_eq(TownMap.region_of(Vector2i(22, 8)), TownMap.Region.KANTO)
	assert_eq(TownMap.region_of(TownMap.SILVER), TownMap.Region.JOHTO)
	assert_eq(TownMap.region_of(Vector2i(28, 6)), TownMap.Region.INDIGO)
	assert_eq(TownMap.region_of(Vector2i(28, 7)), TownMap.Region.KANTO)


func test_the_map_opens_about_the_player_and_ends_where_kanto_is_not_known_yet() -> void:
	for view: Vector2i in [TownMap.VIEW, TownMap.NEAR_VIEW]:
		for level: int in 3:
			var map: TownMap = _map(level)
			assert_eq(map.corner_about(Vector2i.ZERO, view), TownMap.FIRST)
			assert_eq(map.corner_about(Vector2i(60, 60), view) + view - Vector2i.ONE, Vector2i(map.last_column(), TownMap.LAST_ROW))
	assert_eq(_map(2).corner_about(Vector2i(20, 9), TownMap.NEAR_VIEW), Vector2i(15, 5))
	assert_eq(_map(0).moved(Vector2i(25, 9), Vector2i.RIGHT), Vector2i(25, 9))
	assert_eq(_map(1).moved(Vector2i(25, 9), Vector2i.RIGHT), Vector2i(26, 9))
	assert_eq(_map(0).moved(Vector2i(2, 2), Vector2i(-1, -1)), Vector2i(2, 2))


func test_the_map_follows_the_cursor_and_is_not_pulled_away_from_it() -> void:
	var map: TownMap = _map(2)
	var corner := Vector2i(10, 5)
	var view: Vector2i = TownMap.NEAR_VIEW
	assert_eq(TownMap.followed(corner, Vector2i(15, 9), view), corner)
	assert_eq(TownMap.followed(corner, Vector2i(21, 9), view), Vector2i(11, 5))
	assert_eq(TownMap.followed(corner, Vector2i(10, 9), view), Vector2i(9, 5))
	assert_eq(map.dragged(corner, Vector2i(-20, 0), Vector2i(15, 9), view), Vector2i(14, 5))
	assert_eq(map.dragged(corner, Vector2i(20, 0), Vector2i(15, 9), view), Vector2i(5, 5))
	assert_eq(TownMap.under(corner, Vector2i.ZERO, view), corner + Vector2i.ONE)
	assert_eq(TownMap.under(corner, Vector2i(3, 4), view), corner + Vector2i(3, 4))


func test_a_place_is_named_once_its_region_is_known_or_the_player_is_there() -> void:
	assert_eq(_map(0).place_at(JOHTO_TOWN + TownMap.LOWER)["map"], 70)
	assert_true(_map(0).place_at(KANTO_TOWN + TownMap.LOWER).is_empty())
	assert_eq(_map(1).place_at(KANTO_TOWN + TownMap.LOWER)["map"], 50)
	var map: TownMap = _map(2)
	assert_true(map.place_at(Vector2i(5, 3)).is_empty())
	map.inside = TownMap.SINJOH_RUINS + 2
	assert_eq(map.place_at(Vector2i(5, 3))["map"], TownMap.SINJOH_RUINS)
	assert_eq(map.blocks_of(70), [Rect2i(40, 2, 1, 1), Rect2i(JOHTO_TOWN + TownMap.LOWER, Vector2i.ONE)] as Array[Rect2i])


func test_nobody_flies_to_the_other_region_but_over_the_indigo_plateau() -> void:
	var map: TownMap = _map(2)
	var seen: Callable = func(flag: int) -> bool: return flag != 2
	assert_eq(map.flight_at(JOHTO_TOWN + TownMap.LOWER, seen), 0)
	assert_eq(map.flight_at(KANTO_TOWN + TownMap.LOWER, seen), -1, "not been there")
	assert_eq(range(3).map(func(index: int) -> bool: return map.reachable(index, TownMap.Region.JOHTO)), [true, false, true])
	assert_eq(range(3).map(func(index: int) -> bool: return map.reachable(index, TownMap.Region.KANTO)), [false, true, true])
	assert_eq(range(3).map(func(index: int) -> bool: return map.reachable(index, TownMap.Region.INDIGO)), [true, true, true])
	assert_eq(map.unseen(seen).map(func(flight: Dictionary) -> int: return flight["map"]), [50])
	assert_true(_map(1).unseen(seen).is_empty(), "Kanto's are not drawn before all of it is")


func test_what_is_dark_around_two_boxes_leaves_only_them_lit() -> void:
	for boxes: Array in [[Rect2i(160, 16, 64, 56), Rect2i(104, 24, 48, 40)], [Rect2i(112, 88, 64, 56), Rect2i(184, 96, 48, 40)]]:
		var dark: int = 0
		for part: Rect2i in Gen4HeartGoldPokegearSkins.around(boxes[0], boxes[1]):
			assert_false(part.intersects(boxes[0]) or part.intersects(boxes[1]))
			dark += part.get_area()
		assert_eq(dark, Gen4Surface.SIZE.x * Gen4Surface.SIZE.y - (boxes[0] as Rect2i).get_area() - (boxes[1] as Rect2i).get_area())


func test_the_pokegear_goes_past_the_cards_the_player_has_not_got() -> void:
	assert_eq(Pokegear.beside_of([Pokegear.App.SKINS, Pokegear.App.OFF] as Array[int], Pokegear.App.SKINS, 1), Pokegear.App.OFF)
	assert_eq(Pokegear.beside_of([Pokegear.App.SKINS, Pokegear.App.MAP, Pokegear.App.OFF] as Array[int], Pokegear.App.OFF, 1), Pokegear.App.SKINS)
	assert_eq(Pokegear.beside_of([Pokegear.App.SKINS, Pokegear.App.MAP, Pokegear.App.OFF] as Array[int], Pokegear.App.SKINS, -1), Pokegear.App.OFF)
