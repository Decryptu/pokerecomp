extends GutTest

const LETTERS: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


class BlankAssets extends Gen3Assets: # Every run there is, empty as a text and zeros after that.
	var runs: Dictionary = {}

	func has(_name: String) -> bool:
		return true

	func bytes(name: String) -> PackedByteArray:
		if not runs.has(name):
			var blank := PackedByteArray()
			blank.resize(0x4000)
			blank[0] = Gen3Text.EOS
			runs[name] = blank
		return runs[name]


class BlankData extends GameData:
	var sections: Dictionary = {}
	var rows: Dictionary = {}

	func gen3_assets(section: StringName) -> Gen3Assets:
		if not sections.has(section):
			sections[section] = BlankAssets.new()
		return sections[section]

	func species(number: int) -> Dictionary:
		var gray: Array = range(16).map(func(level: int) -> int: return level * 0x421)
		var row: Dictionary = {"name": "MON%d" % number, "index": number, "learnset": [], "evolutions": [], "base_stats": [40, 40, 40, 40, 40, 40], "abilities": [1, 0], "growth_rate": 0, "gender_ratio": 127, "friendship": 70, "palette": {"normal": gray, "shiny": gray}}
		return row.merged(rows.get(number, {}), true)

	func move(number: int) -> Dictionary:
		return {"name": "MOVE%d" % number, "pp": 10}

	func species_pic(_number: int, _back: bool = false, _frame: int = -1) -> Dictionary:
		return {}


func _data(id: StringName) -> BlankData:
	var data := BlankData.new()
	data.id = id
	data.generation = RomRegistry.GEN3
	var keys := PackedByteArray()
	for page: int in 3:
		keys.append_array(Gen3Text.encode(LETTERS.rpad(96, "A")).slice(0, 96))
	data.gen3_assets(&"naming").runs["characters"] = keys
	var experience := PackedByteArray()
	experience.resize(101 * 4)
	for level: int in 101:
		experience.encode_u32(level * 4, level * 100)
	data.gen3_assets(&"mon").runs["experience"] = experience
	return data


func _run(screen: Gen3Screen, frames: int, buttons: Array[int] = []) -> void: # The buttons are new on the first frame and held on the rest.
	for frame: int in frames:
		if not screen.finished:
			screen.frame(buttons, buttons if frame == 0 else ([] as Array[int]))


func _tap(screen: Gen3Screen, button: int, wait: int = 30) -> void:
	_run(screen, 1, [button] as Array[int])
	_run(screen, wait)


func _until(screen: Gen3Screen, ready: Callable, button: int = PokeButton.NONE) -> void: # Taps [param button] every tenth frame.
	for frame: int in 4000:
		if ready.call():
			return
		_run(screen, 1, ([button] as Array[int]) if button != PokeButton.NONE and frame % 10 == 0 else ([] as Array[int]))
	fail_test("The screen never got there.")


func _letter(screen: Gen3NamingScreen, column: int) -> String:
	return Gen3Text.decode_fixed(screen.data.id, PackedByteArray([screen.character(Vector2i(column, 0))]), 0, 1)


func _mon(data: GameData, species: int, moves: Array) -> Dictionary:
	return Gen3Mon.create(data, species, 16, Gen3Random.new(), {"moves": moves})


func test_a_name_is_typed_deleted_and_left_to_the_caller_when_empty() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var screen := Gen3NamingScreen.new(_data(id), {"kind": "rival"})
		_run(screen, 40)
		_tap(screen, PokeButton.A)
		_tap(screen, PokeButton.RIGHT)
		_tap(screen, PokeButton.A)
		_tap(screen, PokeButton.B)
		_tap(screen, PokeButton.START)
		_tap(screen, PokeButton.A, 60)
		assert_eq(screen.result, {"name": _letter(screen, 0)}, "%s keeps the letter B left." % id)
		screen = Gen3NamingScreen.new(_data(id), {"kind": "rival"})
		_run(screen, 40)
		_tap(screen, PokeButton.START)
		_tap(screen, PokeButton.A, 60)
		assert_eq(screen.result, {"name": ""})


func test_the_last_letter_moves_the_cursor_to_ok() -> void:
	var screen := Gen3NamingScreen.new(_data(RomRegistry.EMERALD), {"kind": "pokemon", "mon": {"species": 1}, "initial": "ABCDEFGHI"})
	_run(screen, 40)
	_tap(screen, PokeButton.A)
	assert_eq(screen.cursor, Vector2i(screen.columns(), Gen3NamingScreen.OK_ROW))
	_tap(screen, PokeButton.A, 60)
	assert_eq(screen.result, {"name": "ABCDEFGHIA"})


func test_the_main_menu_offers_continue_only_with_a_save() -> void:
	var saved: Dictionary = {"player_name": "MAY", "gender": 1, "play_time": 60, "badges": 0}
	var screen := Gen3MainMenuScreen.new(_data(RomRegistry.EMERALD), {"save": saved})
	_run(screen, 40)
	_tap(screen, PokeButton.A, 60)
	assert_eq(screen.result, {"action": "continue"})
	screen = Gen3MainMenuScreen.new(_data(RomRegistry.EMERALD), {})
	_run(screen, 40)
	_tap(screen, PokeButton.DOWN)
	_tap(screen, PokeButton.A, 60)
	assert_eq(screen.result, {"action": "option"})
	screen = Gen3MainMenuScreen.new(_data(RomRegistry.FIRERED), {})
	_run(screen, 60)
	assert_eq(screen.result, {"action": "new_game"}, "FireRed has nothing to choose without a save.")


func test_options_come_back_as_they_were_set() -> void:
	var options: Dictionary = {"text_speed": 1, "scene": true, "style": 0, "stereo": true, "button_mode": 0, "frame": 0}
	var screen := Gen3OptionScreen.new(_data(RomRegistry.EMERALD), options)
	_run(screen, 40)
	for button: int in [PokeButton.RIGHT, PokeButton.DOWN, PokeButton.RIGHT, PokeButton.B]:
		_tap(screen, button)
	_run(screen, 60)
	assert_eq(screen.result["text_speed"], 2)
	assert_false(screen.result["scene"])
	assert_eq(screen.result["style"], 0)


func test_saving_waits_for_the_host_and_reports_its_answer() -> void:
	for ok: bool in [true, false]:
		var backdrop: Image = Image.create_empty(240, 160, false, Image.FORMAT_RGBA8)
		var screen := Gen3SavePrompt.new(_data(RomRegistry.EMERALD), {"backdrop": backdrop, "save_info": {"player_name": "MAY"}})
		_until(screen, func() -> bool: return screen.wants_save, PokeButton.A)
		_run(screen, 300)
		assert_false(screen.finished, "Nothing goes on while the host saves.")
		screen.saved(ok)
		_until(screen, func() -> bool: return screen.finished, PokeButton.A)
		assert_eq(screen.result["saved"], ok)
	var refused := Gen3SavePrompt.new(_data(RomRegistry.EMERALD), {"save_info": {"player_name": "MAY"}})
	_until(refused, func() -> bool: return refused.finished, PokeButton.B)
	assert_eq(refused.result, {"saved": false, "cancelled": true})


func test_a_question_starts_on_no_and_a_rest_is_made_ready_before_it_saves() -> void:
	for press: Array in [[PokeButton.A, {"saved": false, "cancelled": true}], [PokeButton.UP, {"yes": true}]]:
		var asked := Gen3SavePrompt.new(_data(RomRegistry.EMERALD), {"question": "SURE?"})
		_until(asked, func() -> bool: return asked._menu != null, PokeButton.B)
		_until(asked, func() -> bool: return asked._menu == null or asked._menu.cursor == 0 or press[0] == PokeButton.A, press[0])
		_until(asked, func() -> bool: return asked.finished, PokeButton.A)
		assert_eq(asked.result, press[1])
	var steps: Array = []
	var rest := Gen3SavePrompt.new(_data(RomRegistry.EMERALD), {"save_info": {"player_name": "MAY"}, "ask": "REST?", "before": func() -> void: steps.append(rest_wants(steps))})
	_until(rest, func() -> bool: return rest.wants_save, PokeButton.A)
	assert_eq(steps, ["ready"])


static func rest_wants(steps: Array) -> String:
	return "ready" if steps.is_empty() else "again"


func test_an_evolution_teaches_its_level_and_asks_which_move_to_forget() -> void:
	var data: BlankData = _data(RomRegistry.EMERALD)
	data.rows[2] = {"learnset": [{"level": 16, "move": 9}]}
	var mon: Dictionary = _mon(data, 1, [1, 2, 3, 4])
	var asked: Array = []
	var screen := Gen3EvolutionScreen.new(data, mon, 2, {"text_speed": 2})
	screen.open_screen = func(name: StringName, options: Dictionary) -> Gen3Screen:
		asked.append([name, options["move"]])
		var summary := Gen3Screen.new()
		summary.finish({"slot": 1})
		return summary
	_until(screen, func() -> bool: return screen.finished, PokeButton.A)
	assert_eq(asked, [[&"summary", 9]])
	assert_eq(mon["species"], 2)
	assert_eq(mon["nickname"], "MON2")
	assert_eq(mon["moves"], [1, 9, 3, 4])
	assert_eq(screen.result, {"evolved": true, "shedinja": false})


func test_b_stops_an_evolution_only_where_it_may() -> void:
	for can_stop: bool in [true, false]:
		var data: BlankData = _data(RomRegistry.FIRERED)
		data.rows[1] = {"evolutions": [{"method": Gen3Mon.Evolve.NINJASK, "parameter": 16, "target": 2}]}
		var mon: Dictionary = _mon(data, 1, [1])
		var screen := Gen3EvolutionScreen.new(data, mon, 2, {"can_stop": can_stop, "text_speed": 2})
		_until(screen, func() -> bool:
			_run(screen, 5, [PokeButton.B] as Array[int])
			return screen.finished)
		assert_eq(screen.result, {"evolved": not can_stop, "shedinja": not can_stop})
		assert_eq(mon["species"], 1 if can_stop else 2)


func test_the_starter_is_the_ball_under_the_hand() -> void:
	var screen := Gen3StarterScreen.new(_data(RomRegistry.RUBY), {})
	_run(screen, 40)
	_tap(screen, PokeButton.LEFT)
	_until(screen, func() -> bool: return screen.finished, PokeButton.A)
	assert_eq(screen.result, {"index": 0})


func test_a_hatched_pokemon_keeps_its_name_unless_the_player_gives_one() -> void:
	var data: BlankData = _data(RomRegistry.RUBY)
	var mon: Dictionary = _mon(data, 1, [1])
	var screen := Gen3EggHatchScreen.new(data, mon, {"text_speed": 2})
	_until(screen, func() -> bool: return screen.finished, PokeButton.B)
	assert_eq(screen.result, {"nickname": "MON1"})
	screen = Gen3EggHatchScreen.new(data, mon, {"text_speed": 2})
	_until(screen, func() -> bool: return screen.finished, PokeButton.A)
	assert_eq(mon["nickname"], _letter(Gen3NamingScreen.new(data), 0).repeat(10), "YES, then A until the name is full and OK takes it.")


func test_the_title_starts_or_goes_back_to_the_opening() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var screen := Gen3TitleScreen.new(_data(id))
		_until(screen, func() -> bool: return screen.finished, PokeButton.START)
		assert_eq(screen.result, {"action": "start"})
		screen = Gen3TitleScreen.new(_data(id))
		_run(screen, 6100)
		assert_eq(screen.result, {"action": "restart"}, "%s runs out of music." % id)


func test_the_hall_of_fame_saves_once_and_keeps_a_team_as_the_save_does() -> void:
	var data: BlankData = _data(RomRegistry.EMERALD)
	var team: Array = [_mon(data, 1, [1]), _mon(data, 2, [1])]
	var screen := Gen3HallOfFameScreen.new(data, {"party": team, "player_name": "MAY"})
	_until(screen, func() -> bool: return screen.wants_save)
	_run(screen, 200)
	assert_true(screen.wants_save)
	screen.saved(true)
	_until(screen, func() -> bool: return screen.finished, PokeButton.A)
	assert_eq(screen.result["team"].map(func(row: Dictionary) -> int: return row["species"]), [1, 2])
	var records := Gen3HallOfFameRecords.new(data, {"teams": [screen.result["team"], [screen.result["team"][1]]], "entries": 2})
	_run(records, 20)
	assert_eq(records.team.size(), 1, "The newest team comes first.")
	_tap(records, PokeButton.A)
	assert_eq(records.team.size(), 2)
	_tap(records, PokeButton.A)
	assert_true(records.finished)


func test_the_credits_run_out_and_wait_at_the_end_for_a_button() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var data: BlankData = _data(id)
		var credits: BlankAssets = data.gen3_assets(&"credits")
		var lines := PackedByteArray()
		for line: String in LETTERS.left(10):
			lines.append_array(Gen3Text.encode(line))
		credits.runs["lines"] = lines
		credits.runs["script"] = PackedByteArray([0, 0, 60, 0, 4, 1, 60, 0, 5, 0, 0x58, 2])
		var screen := Gen3CreditsScreen.new(data, {"caught": [1], "starter": 1})
		_run(screen, 1000 if id == RomRegistry.FIRERED else 1400)
		assert_false(screen.finished, "%s shows its last picture." % id)
		_tap(screen, PokeButton.A, 200)
		assert_eq([screen.finished, screen.result], [true, {}])


func test_the_credits_show_each_caught_pokemon_once_before_any_again_and_the_starter_last() -> void:
	var shown: Array[int] = Gen3HoennCredits.slides([4, 5, 6, 7], 5, 9, Gen3Random.new())
	var first: Array = shown.slice(0, 4)
	first.sort()
	assert_eq([shown.size(), first, shown[-1]], [9, [4, 5, 6, 7], 5])
	assert_eq(Gen3HoennCredits.slides([4, 5, 6, 7], 5, 4, Gen3Random.new()).count(5), 1, "With enough caught the starter trades places.")
	assert_eq(Gen3HoennCredits.slides([], 0, 2, Gen3Random.new()).size(), 2)


func test_a_trade_shows_both_pokemon_and_waits_for_a_to_leave() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var data: BlankData = _data(id)
		data.gen3_assets(&"trade").runs["signal_steps"] = PackedByteArray([0, 1, 1, 1, 16, 0xFF])
		var screen := Gen3TradeScreen.new(data, _mon(data, 1, [1]), _mon(data, 2, [1]), {"trainer": "REYLEY"})
		_run(screen, 2400)
		assert_false(screen.finished, "%s holds its last message." % id)
		assert_eq(screen.take_sounds().filter(func(row: Dictionary) -> bool: return row["kind"] == "fanfare").size(), 1)
		_tap(screen, PokeButton.B, 60)
		assert_false(screen.finished)
		_tap(screen, PokeButton.A, 60)
		assert_eq([screen.finished, screen.result], [true, {}])


func test_the_opening_runs_out_or_is_cut_short_once_the_notice_is_gone() -> void:
	for id: StringName in [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED, RomRegistry.EMERALD]:
		var whole := Gen3IntroScreen.new(_data(id))
		_run(whole, 4000)
		assert_eq([whole.finished, whole.result], [true, {}], "%s ends by itself." % id)
		var cut := Gen3IntroScreen.new(_data(id))
		_tap(cut, PokeButton.START, 200)
		assert_false(cut.finished, "%s keeps the notice up." % id)
		_tap(cut, PokeButton.B, 0)
		assert_eq(cut.finished, id != RomRegistry.FIRERED)
		_tap(cut, PokeButton.START, 0)
		assert_true(cut.finished)


func test_only_the_sea_and_the_town_take_turns_with_their_colors() -> void: # `CycleSceneryPalette(1)`, the forest's, does nothing.
	for row: Array in [[&"sea", true], [&"sea_dusk", true], [&"forest", false], [&"forest_dusk", false], [&"town_night", true]]:
		var ride := Gen3Ride.new(BlankAssets.new(), row[0], [0, 0, 0], 0)
		var turns: Dictionary = {}
		for frame: int in 16:
			ride.step(frame)
			turns[ride._swapped] = true
		assert_eq(turns.size() == 2, row[1], row[0])


func test_the_road_rises_from_where_the_pond_left_off() -> void:
	var ride := Gen3IntroRide.new(_data(RomRegistry.RUBY))
	var seen: Array = []
	for frame: int in 700:
		ride.frame([], [])
		seen.append(ride._ride.rise)
	assert_eq([seen[0], seen[140], seen[396], seen[699]], [36, 0, 48, 0])
