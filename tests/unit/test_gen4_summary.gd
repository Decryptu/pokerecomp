extends Gen4BattleTest

const Page := Gen4SummaryRules.Page
const Kind := Gen4SummaryMemo.Kind
const SURF: int = 57
const HM_SURF: int = Gen4BagRules.FIRST_HM + 2 - Gen4Records.FIRST_TM + 1 # As [method GameData.tmhm_move] counts them.
const PATHS: Array[StringName] = [&"platinum", &"heartgold"]


class Deck: # One hidden machine, fonts of thin letters, and how one species does in the Pokéathlon.
	extends Cartridge

	func _init(name: StringName) -> void:
		id = name
		directory = "summary of %s" % name # Fonts are kept by it.
		var letters := PackedByteArray()
		letters.resize(4096)
		letters.fill(1)
		for word: Array in [[0, 16], [4, 16], [8, 0]]:
			letters.encode_u32(word[0], word[1])
		var marks := PackedByteArray()
		marks.resize(0x30 + 32 * 17)
		marks.encode_u32(0x28, 32 * 17)
		var fonts: Array[PackedByteArray] = [letters, letters, letters, letters]
		fonts.append_array([letters, marks] if name == &"heartgold" else [marks, marks])
		members = {
			&"font": fonts, &"winframe": Gen4BattleTest.frames(), &"table/performance_members": [PackedByteArray([0, 0, 0, 0])], &"table/performance_natures": [PackedByteArray([10, 0, 0, 0, 0])],
			&"performance": [PackedByteArray([2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 4, 0, 2, 0, 4, 1, 4, 2, 2])],
		}

	func tmhm_move(number: int) -> int:
		return SURF if number == HM_SURF else 0

	func move(number: int) -> Dictionary:
		return super(number).merged({"description": "", "contest_type": 0, "contest_effect": 0})


func _mon(more: Dictionary = {}) -> Dictionary:
	return Gen4Mon.create(Deck.new(&"platinum"), 1, 5, Dice.new(), {"personality": 0, "iv": 31}).merged(
			{"moves": [1, SURF, 3], "pp": [5, 6, 7], "pp_ups": [0, 0, 0]}, true).merged(more, true)


func _state(id: StringName, party: Array) -> Gen4State:
	var out := Gen4State.new(id)
	out.party.assign(party)
	return out


func _open(id: StringName, party: Array, how: Dictionary = {}) -> Gen4Page:
	var out: Gen4Page = Gen4SummaryPage.open_for(Deck.new(id), _state(id, party), how)
	_wait(out)
	return out


func _wait(page: Gen4Page, steps: int = 40) -> void:
	var pad := Gen4Pad.new()
	for step: int in steps:
		page.advance(pad.step([], []))


func _press(page: Gen4Page, buttons: Array) -> void: # Each is let go of until whatever slides in has.
	for button: int in buttons:
		page.advance(Gen4Pad.new().step([button], [button]))
		_wait(page, 15)


func test_each_region_has_a_summary_of_its_own() -> void:
	for id: StringName in PATHS:
		var page: Gen4Page = _open(id, [_mon()])
		assert_eq(page is Gen4HeartGoldSummaryPage, id == &"heartgold")
		assert_eq(page is Gen4SummaryPage, id == &"platinum")
		_press(page, [PokeButton.B])
		_wait(page)
		assert_true(page.finished)
		assert_eq(page.result, {"at": 0})
		page.close()


func test_the_mods_pages_stand_between_the_last_and_the_first() -> void:
	Gen2ModHost.reset()
	for title: String in ["One", "Two"]:
		Gen2ModHost.instance().register_stats_page(StringName(title), {"title": title, "build": func(_mon: Dictionary) -> Array: return []})
	for id: StringName in PATHS:
		var page: Gen4Page = _open(id, [_mon()])
		_press(page, [PokeButton.LEFT])
		var extra: Gen4SummaryExtra = page.opened[0][0]
		_wait(extra)
		assert_eq(extra.number, 1, "from the first, the last of them")
		_press(extra, [PokeButton.LEFT, PokeButton.LEFT])
		assert_eq([extra.finished, extra.result], [true, {"by": -1}])
		var before: int = page.get("sheet" if id == &"heartgold" else "page")
		page.opened.pop_back()[1].call(extra.result)
		assert_ne(page.get("sheet" if id == &"heartgold" else "page"), before)
		_wait(page)
		_press(page, [PokeButton.RIGHT])
		assert_eq((page.opened[0][0] as Gen4SummaryExtra).number, 0)
		page.opened[0][0].close()
		extra.close()
		page.close()
	Gen2ModHost.reset()


func test_the_pages_shown_depend_on_contests_and_on_what_is_asked() -> void:
	assert_eq(Gen4SummaryRules.pages({}, true), Array(Page.values(), TYPE_INT, &"", null))
	assert_eq(Gen4SummaryRules.pages({"locked": true}, false), [Page.INFO, Page.MEMO, Page.SKILLS, Page.BATTLE, Page.EXIT] as Array[int])
	assert_eq(Gen4SummaryRules.pages({"move": 0}, true), [Page.BATTLE, Page.CONTEST] as Array[int])
	assert_eq(Gen4SummaryRules.pages({"move": 0}, false), [Page.BATTLE] as Array[int])
	assert_eq(Gen4SummaryRules.pages({"feed": true}, false), [Page.CONDITION, Page.EXIT] as Array[int])
	assert_eq(Gen4SummaryRules.pages({"poffin": []}, false), [Page.CONDITION] as Array[int])
	assert_eq(Gen4HeartGoldSummaryPage.shown_sheets({}), [0, 1, 2] as Array[int])
	assert_eq(Gen4HeartGoldSummaryPage.shown_sheets({"pages": [Page.MEMO, Page.BATTLE]}), [0, 1] as Array[int])
	assert_eq(Gen4HeartGoldSummaryPage.shown_sheets({"move": 0}), [1] as Array[int])


func test_pages_turn_round_both_ends_and_an_egg_has_two() -> void:
	var all: Array[int] = Gen4SummaryRules.pages({}, false)
	assert_eq(Gen4SummaryRules.turned(all, false, Page.INFO, -1), Page.EXIT)
	assert_eq(Gen4SummaryRules.turned(all, false, Page.BATTLE, 1), Page.EXIT)
	assert_eq(Gen4SummaryRules.turned(all, true, Page.MEMO, 1), Page.EXIT)
	assert_eq(Gen4SummaryRules.turned(all, true, Page.EXIT, 1), Page.MEMO)
	assert_eq(Gen4SummaryRules.first_page(Gen4SummaryRules.Mode.NORMAL, true), Page.MEMO)


func test_the_next_one_is_no_egg_where_eggs_have_nothing_to_show() -> void:
	var list: Array = [{"species": 1}, {"species": 1, "egg": true}, {"species": 0}, {"species": 2}]
	assert_eq(Gen4SummaryRules.next_mon(list, 0, 1, true), 1)
	assert_eq(Gen4SummaryRules.next_mon(list, 0, 1, false), 3)
	assert_eq(Gen4SummaryRules.next_mon(list, 3, 1, true), -1)
	assert_eq(Gen4SummaryRules.next_mon(list, 1, -1, false), 0)
	assert_eq(Gen4SummaryRules.next_mon(list, 0, -1, true), -1)
	var page: Gen4Page = _open(&"heartgold", [_mon(), _mon({"egg": true}), _mon()])
	_press(page, [PokeButton.RIGHT, PokeButton.DOWN])
	assert_eq(page.at, 2)
	_press(page, [PokeButton.LEFT, PokeButton.UP, PokeButton.RIGHT])
	assert_eq([page.at, page.sheet], [1, Gen4HeartGoldSummarySheets.Sheet.NOTES])
	page.close()


func test_the_notes_tell_where_one_comes_from() -> void:
	var from: Dictionary = {"egg_location": 0, "met_location": 16, "fateful": false}
	var cases: Array = [
		[{}, true, Kind.MET], [{}, false, Kind.MET_TRADED], [{"met_location": Gen4SummaryMemo.PAL_PARK}, false, Kind.MIGRATED],
		[{"met_location": Gen4SummaryMemo.LINK_TRADE}, false, Kind.ARRIVED], [{"fateful": true}, true, Kind.FATEFUL], [{"egg_location": 3}, true, Kind.HATCHED],
		[{"egg_location": 2000}, false, Kind.HATCHED_GIFT_TRADED], [{"egg_location": Gen4SummaryMemo.RANGER, "fateful": true}, true, Kind.RANGER_HATCHED],
		[{"egg": true}, true, Kind.EGG], [{"egg": true}, false, Kind.EGG_TRADED], [{"egg": true, "fateful": true}, true, Kind.FATEFUL_EGG],
	]
	for row: Array in cases:
		assert_eq(Gen4SummaryMemo.kind(from.merged(row[0], true), row[1]), row[2], str(row[0]))
	var primo: Dictionary = from.merged({"egg_location": Gen4SummaryMemo.JOHTO_GIVERS[1]}, true)
	assert_eq([Gen4SummaryMemo.kind(primo, true), Gen4SummaryMemo.kind(primo, true, true)], [Kind.HATCHED, Kind.HATCHED_GIFT])


func test_the_notes_say_what_it_is_like_and_only_sinnoh_what_it_eats() -> void:
	var mon: Dictionary = _mon({"personality": 1, "ivs": [31, 20, 31, 0, 0, 0]}) # Lonely, and its search starts at the second stat.
	assert_eq(Gen4SummaryMemo.character(mon), Gen4SummaryMemo.Entry.CHARACTER + 2 * 5 + 1)
	assert_eq(Gen4SummaryMemo.flavor(mon), Gen4SummaryMemo.Entry.FLAVOR)
	assert_eq(Gen4SummaryMemo.entries(mon, Kind.MET).map(func(row: Vector2i) -> int: return row.x), [1, 2, 6, 7])
	assert_eq(Gen4SummaryMemo.entries(mon, Kind.MET, false).size(), 3)
	assert_eq(Gen4SummaryMemo.entries(mon, Kind.FATEFUL_HATCHED).size(), 3)
	assert_eq([5, 6, 11, 41].map(Gen4SummaryMemo.watch), [105, 106, 107, 108])


func test_the_cursor_goes_over_known_moves_and_the_last_place() -> void:
	var moves: Array = Gen4SummaryRules.moves_by_place({"moves": [1, 2]}, 9)
	assert_eq(moves, [1, 2, 0, 0, 9])
	assert_eq(Gen4SummaryRules.next_move(moves, 1, 1), Gen4SummaryRules.LAST_MOVE)
	assert_eq(Gen4SummaryRules.next_move(moves, 0, -1), Gen4SummaryRules.LAST_MOVE)
	assert_eq(Gen4SummaryRules.next_move(moves, 1, 1, Gen4SummaryRules.LAST_MOVE - 1), 0)
	assert_eq(Gen4SummaryRules.next_move([1, 0, 0, 0, 0], 0, 1, Gen4SummaryRules.LAST_MOVE - 1), 0)


func test_two_moves_change_places_with_their_points() -> void:
	var presses: Dictionary = {
		&"platinum": [PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.RIGHT, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A],
		&"heartgold": [PokeButton.RIGHT, PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A],
	}
	for id: StringName in PATHS:
		var mon: Dictionary = _mon()
		var page: Gen4Page = _open(id, [mon])
		_press(page, presses[id])
		assert_eq([mon["moves"], mon["pp"]], [[3, SURF, 1], [7, 6, 5]], id)
		page.close()
		mon = _mon()
		page = _open(id, [mon], {"locked": true})
		_press(page, presses[id])
		assert_eq(mon["moves"], [1, SURF, 3], id)
		page.close()


func test_a_hidden_machines_move_stays_when_another_wants_its_place() -> void:
	var data := Deck.new(&"platinum")
	assert_true(Gen4SummaryRules.is_hidden_move(data, SURF))
	assert_false(Gen4SummaryRules.can_forget(data, SURF, 9))
	assert_true(Gen4SummaryRules.can_forget(data, SURF, 0))
	assert_true(Gen4SummaryRules.can_forget(data, 1, 9))
	for id: StringName in PATHS:
		var page: Gen4Page = _open(id, [_mon()], {"move": 9})
		_press(page, [PokeButton.DOWN, PokeButton.A, PokeButton.A])
		_wait(page)
		assert_false(page.finished, id)
		_press(page, [PokeButton.DOWN, PokeButton.A, PokeButton.A])
		_wait(page)
		assert_eq(page.result, {"at": 0, "slot": 2}, id)
		page.close()


func test_giving_up_forgets_nothing() -> void:
	for id: StringName in PATHS:
		for buttons: Array in [[PokeButton.B], [PokeButton.UP, PokeButton.A]]:
			var page: Gen4Page = _open(id, [_mon()], {"move": 9})
			_press(page, buttons)
			_wait(page)
			assert_eq(page.result, {"at": 0, "slot": -1}, id)
			page.close()


func test_ribbons_are_kept_in_three_words() -> void:
	var mon: Dictionary = {"ribbons": {"sinnoh": 1, "hoenn": 2, "contest": 4}}
	assert_eq([25, 26, 78, 79, 123, 125, 24].map(func(data: int) -> bool: return Gen4SummaryRules.has_ribbon(mon, data)), [true, false, false, true, false, true, false])


func test_diamonds_contest_ribbons_are_numbered_one_lower() -> void:
	var table := PackedByteArray()
	table.resize((Gen4SummaryRules.CONTEST_RIBBON + 1) * Gen4SummaryRules.RIBBON_ROW)
	table.encode_s32(Gen4SummaryRules.CONTEST_RIBBON * Gen4SummaryRules.RIBBON_ROW, 122)
	var deck := Deck.new(&"diamond")
	deck.members[&"table/ribbons"] = [table]
	assert_eq([25, 109, 122, 141].map(func(own: int) -> int: return Gen4SummaryRules.ribbon_data(deck.gen4_files(), own)), [25, 109, 123, 142])


func test_the_frame_goes_over_the_ribbons_as_each_region_lays_them_out() -> void:
	assert_eq(Gen4SummaryRules.ribbon_moved(Vector2i(3, 0), Vector2i.RIGHT, 9), Vector2i(3, 0))
	assert_eq(Gen4SummaryRules.ribbon_moved(Vector2i(3, 0), Vector2i.DOWN, 6), Vector2i(5, 0))
	assert_eq(Gen4SummaryRules.ribbon_moved(Vector2i(4, 0), Vector2i.DOWN, 9), Vector2i(4, 1))
	assert_eq(Gen4SummaryRules.ribbon_moved(Vector2i(1, 1), Vector2i.UP, 9), Vector2i(1, 0))
	assert_eq(Gen4HeartGoldSummaryRibbons.moved(Vector2i(2, 0), Vector2i.RIGHT, 12), Vector2i(2, 0))
	assert_eq(Gen4HeartGoldSummaryRibbons.moved(Vector2i(0, 0), Vector2i.RIGHT, 1), Vector2i(1, 0))
	assert_eq(Gen4HeartGoldSummaryRibbons.moved(Vector2i(7, 0), Vector2i.DOWN, 12), Vector2i(1, 1))
	assert_eq(Gen4HeartGoldSummaryRibbons.moved(Vector2i(7, 0), Vector2i.DOWN, 9), Vector2i(7, 0))
	assert_eq(Gen4HeartGoldSummaryRibbons.moved(Vector2i(1, 1), Vector2i.UP, 12), Vector2i(7, 0))
	assert_eq(Gen4HeartGoldSummaryRibbons.moved(Vector2i(1, 1), Vector2i(0, -3), 12), Vector2i(1, 0))


func test_a_poffin_raises_what_its_flavors_are_liked_for() -> void:
	var mon: Dictionary = _mon({"personality": 1, "contest": [0, 0, 0, 0, 0, 250], "friendship": 255}) # Lonely: spicy is liked, sour is not.
	assert_eq(Gen4SummaryRules.feed(mon, [20, 0, 0, 0, 20, 30]), [0, 4] as Array[int])
	assert_eq([mon["contest"], mon["friendship"]], [[22, 0, 0, 0, 18, 255], 255])


func test_the_pokeathlon_stars_follow_the_nature_the_day_and_a_drink() -> void:
	var data := Deck.new(&"heartgold")
	var mon: Dictionary = {"species": 1, "form": 0, "personality": 0} # Hardy here has 10 points of power, and every digit of the personality is 0.
	assert_eq(Gen4Performance.today(data.gen4_files(), mon, Gen4Performance.Stat.POWER, 1), 10 + 2 * (8 * 4 % 10) - 9)
	assert_eq([-120, -41, -15, 14, 15, 120].map(Gen4Performance.gained), [-4, -2, -1, 0, 1, 4])
	assert_eq(Gen4Performance.stars(data, mon, 1), [
		{"stars": 2, "most": 4, "than": Gen4Performance.Than.SAME}, {"stars": 2, "most": 4, "than": Gen4Performance.Than.SAME},
		{"stars": 2, "most": 2, "than": Gen4Performance.Than.SAME}, {"stars": 2, "most": 4, "than": Gen4Performance.Than.SAME},
		{"stars": 2, "most": 2, "than": Gen4Performance.Than.SAME},
	] as Array[Dictionary])
	var drunk: Array[Dictionary] = Gen4Performance.stars(data, mon, 1, [100, -100, 100, 0, 0])
	assert_eq(drunk.map(func(row: Dictionary) -> Array: return [row["stars"], row["than"]]), [
		[4, Gen4Performance.Than.ABOVE], [1, Gen4Performance.Than.BELOW], [2, Gen4Performance.Than.SAME], [2, Gen4Performance.Than.SAME], [2, Gen4Performance.Than.SAME],
	])
