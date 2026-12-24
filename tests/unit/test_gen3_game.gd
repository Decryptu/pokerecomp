extends GutTest

const NONE: Array[int] = []


class Page extends Gen3Screen:
	var seen: int = 0


	func frame(_held: Array[int], _pressed: Array[int]) -> void:
		seen += 1


class Waiting extends RefCounted:
	var heard: Array


	func _init(into: Array) -> void:
		heard = into


	func answer(result: Dictionary) -> void:
		heard.append(result)


class Bare extends Gen3Game: # Every page it opens is a [Page].
	func open(_screen: StringName, _options: Dictionary = {}) -> Gen3Screen:
		return Page.new()


func after_each() -> void:
	Gen2ModHost.reset()


func _game(id: StringName = RomRegistry.EMERALD) -> Gen3Game:
	return Gen3Game.new(Gen3FieldFixture.stand(id))


func _run(game: Gen3Game, most: int = 600) -> void: # Until nothing covers the field and the player is free.
	for frame: int in most:
		game.frame(NONE, NONE)
		if game.page() == null and not game.events.controls_locked and not game.field.vram.palette.fade_active and frame > 40:
			return


func test_a_page_holds_the_field_until_it_ends_and_keeps_whoever_waits_for_it() -> void:
	var game: Gen3Game = _game()
	var heard: Array = []
	var page := Page.new()
	game.push(page, Waiting.new(heard).answer) # Nothing else holds the listener.
	game.frame(NONE, NONE)
	assert_eq([game.page(), page.seen, heard], [page, 1, []])
	page.finish({"slot": 2})
	game.frame(NONE, NONE)
	assert_null(game.page())
	assert_eq(heard, [{"slot": 2}])


func test_a_game_that_is_left_leaves_nothing_in_memory() -> void:
	var game: Gen3Game = _game()
	game.push(Page.new())
	game.frame(NONE, NONE)
	var left: Array[WeakRef] = [weakref(game.field), weakref(game.field.host.avatar), weakref(game.field.host.objects), weakref(game.events)]
	game = null
	assert_eq(left.map(func(kept: WeakRef) -> bool: return kept.get_ref() == null), [true, true, true, true])


func test_what_follows_an_evolution_survives_the_battle_that_asked_for_it() -> void:
	var game: Gen3Game = Bare.new(Gen3FieldFixture.stand(RomRegistry.EMERALD))
	var heard: Array = []
	game.events.party.assign([Gen3MenuFixture.mon("PAL")])
	var menus := Gen3GameMenus.new(game)
	menus.evolve(0, 2, true, Waiting.new(heard).answer.bind({"after": true}))
	assert_true(game.page() is Page)
	game.page().finish({"evolved": false})
	game.frame(NONE, NONE)
	assert_eq(heard, [{"after": true}])


func test_the_three_who_fought_beside_a_partner_go_back_to_their_places() -> void:
	var game: Gen3Game = _game()
	var events: Gen3EventData = game.events
	events.party.assign(["A", "B", "C", "D"].map(func(name: String) -> Dictionary: return Gen3MenuFixture.mon(name)))
	var specials: Gen3PartySpecials = game.field.host.party_specials
	var ask := func(asked: int) -> void:
		events.var_set(0x8004, asked)
		game.field.host.battle_specials.tower.run("CallFrontierUtilFunc")
	specials.run("SavePlayerParty")
	events.chosen_party.assign([3, 1])
	events.var_set(0x8005, Gen3Frontier.DATA_CHOSEN)
	ask.call(2)
	specials.run("ReducePlayerPartyToSelectedMons")
	assert_eq(events.party.map(func(mon: Dictionary) -> String: return mon["nickname"]), ["D", "B"])
	events.party[0]["exp"] = 777
	ask.call(6)
	specials.run("LoadPlayerParty")
	assert_eq(events.party.map(func(mon: Dictionary) -> String: return mon["nickname"]), ["A", "B", "C", "D"])
	assert_eq(int(events.party[3]["exp"]), 777)


func test_a_lobby_finds_no_challenge_until_one_is_set() -> void:
	var game: Gen3Game = _game()
	var events: Gen3EventData = game.events
	var tower: Gen3Facility = game.field.host.battle_specials.tower
	tower.run("CallFrontierUtilFunc")
	assert_eq(events.var_get(Gen3Facility.VAR_TEMP_0), Gen3Frontier.NO_CHALLENGE, "Else its frame script starts again for ever.")
	events.var_set(0x8004, 2)
	events.var_set(0x8006, 3)
	tower.run("CallFrontierUtilFunc")
	events.var_set(0x8004, 0)
	tower.run("CallFrontierUtilFunc")
	assert_eq(events.var_get(Gen3Facility.VAR_TEMP_0), 3)


func test_a_scene_this_port_lacks_gives_the_light_back() -> void:
	var game: Gen3Game = _game()
	game.field.weather.fade_screen(Gen3FieldWeather.Fade.TO_BLACK, 0)
	_run(game)
	assert_true(game.field.is_dark())
	game.take({"kind": "unsupported_special", "name": "DoNoSuchScene"})
	_run(game)
	assert_false(game.field.is_dark())
	assert_eq(game.problems.size(), 1)


func test_a_script_reads_how_its_battle_ended() -> void:
	var host: Gen3ScriptHost = _game().field.host
	host.battle_specials.style = Gen3BattleSpecials.STEVEN
	assert_eq(host.finish_battle(Gen3TrainerBattle.Outcome.LOST), [] as Array[Dictionary], "The script sees to a loss beside Steven.")
	assert_eq(host.objects.events.var_get(Gen3ScriptServices.VAR_RESULT), Gen3TrainerBattle.Outcome.LOST)
	host.finish_wild_battle(Gen3TrainerBattle.Outcome.CAUGHT)
	assert_eq(host.objects.events.var_get(Gen3ScriptServices.VAR_RESULT), Gen3TrainerBattle.Outcome.CAUGHT)


func test_a_gift_the_pc_took_is_named_there() -> void:
	var game: Gen3Game = Bare.new(Gen3FieldFixture.stand(RomRegistry.EMERALD))
	var gift: Dictionary = {"species": 1, "nickname": "MON", "moves": [], "pp": [], "pp_ups": []}
	Gen3Storage.send(null, game.events, gift)
	game.take({"kind": "field_special", "name": "ChangeBoxPokemonNickname"})
	for frame: int in 60:
		game.frame(NONE, NONE)
	game.page().finish({"name": "BOX"})
	game.frame(NONE, NONE)
	assert_eq(game.events.storage.at(0, 0)["nickname"], "BOX")


func test_a_page_this_port_lacks_answers_at_once_and_is_reported() -> void:
	var game: Gen3Game = _game()
	var heard: Array = []
	game.cover(&"no_such_page", {}, func(answer: Dictionary) -> void: heard.append(answer))
	assert_null(game.page())
	assert_eq(heard, [{}])
	assert_eq(game.problems, [{"kind": "missing_page", "page": &"no_such_page"}])


func test_a_loss_costs_money_heals_the_party_and_wakes_at_the_last_heal_location() -> void:
	var game: Gen3Game = _game()
	game.events.bag = Gen3Bag.new(game.data, game.events)
	game.events.bag.money = 3001
	game.events.party.assign([Gen3MenuFixture.mon("HURT", {"hp": 0, "status": Gen3Mon.POISON, "pp": [0]})])
	game.events.last_heal_location = Gen3Warp.record(0, 1, -1, 5, 6)
	game.take({"kind": "white_out"})
	_run(game)
	assert_eq(game.map(), [0, 1])
	assert_eq(game.field.host.avatar.object().current, Vector2i(5, 6) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET)
	assert_eq(game.events.bag.money, 1501)
	var mon: Dictionary = game.events.party[0]
	assert_eq([mon["hp"], mon["status"], mon["pp"]], [30, 0, [10]])
	assert_null(game.page())


func test_play_time_carries_and_stops_at_the_last_second_it_can_show() -> void:
	var game: Gen3Game = _game()
	game.events.play_time = {"hours": 1, "minutes": 59, "seconds": 59, "frames": 59}
	game.frame(NONE, NONE)
	assert_eq(game.events.play_time, {"hours": 2, "minutes": 0, "seconds": 0, "frames": 0})
	game.events.play_time = {"hours": 999, "minutes": 59, "seconds": 59, "frames": 7}
	game.frame(NONE, NONE)
	assert_eq(game.events.play_time, {"hours": 999, "minutes": 59, "seconds": 59, "frames": 7})


func test_a_script_goes_on_after_what_this_port_cannot_show() -> void:
	var game: Gen3Game = _game()
	game.events.controls_locked = true
	game.take({"kind": "contestlinktransfer"})
	assert_eq(game.problems, [{"kind": "contestlinktransfer"}])


func test_the_option_screen_changes_what_the_field_prints_and_is_heard() -> void:
	var game: Gen3Game = _game()
	assert_false(game.events.options["stereo"], "A cartridge starts on MONO.")
	(game.data as Gen3FieldFixture).sections[&"ui"] = Gen3Assets.from_runs({"text_palette": PackedByteArray(), "frame_0": PackedByteArray([1]), "frame_palette_0": PackedByteArray([2]),
		"frame_1": PackedByteArray([3]), "frame_palette_1": PackedByteArray([4])})
	Gen3GameMenus.new(game)._options_set({"text_speed": 2, "frame": 1, "stereo": true, "unknown": 1})
	assert_eq(game.field.message.text_speed, 2)
	assert_eq(game.field.message._config["std_frame"], PackedByteArray([3]))
	assert_true(game.events.options["stereo"])
	assert_false(game.events.options.has("unknown"))


func test_input_the_field_answers_sends_the_place_name_away() -> void:
	var game: Gen3Game = _game()
	_run(game)
	for keys: Array in [[NONE, Gen3MapPopup.State.RESTING], [[PokeButton.START] as Array[int], Gen3MapPopup.State.GONE]]:
		game.popup.state = Gen3MapPopup.State.RESTING
		game.popup.set("_timer", 9)
		game.frame(NONE, keys[0])
		assert_eq(game.popup.state, keys[1])


func test_the_rain_is_as_dark_after_a_page_as_before_it() -> void:
	for weather: int in [Gen3FieldWeather.Weather.RAIN, Gen3FieldWeather.Weather.SHADE]:
		var game: Gen3Game = _game()
		var palette: Gen3Palette = game.field.vram.palette
		palette.load(PackedByteArray([0x18, 0x63, 0x94, 0x52]), 1)
		game.field.weather.set_current_and_next(weather)
		_run(game)
		var loaded: PackedByteArray = palette.unfaded.duplicate()
		for visit: int in 3:
			game.cover(&"missing", {}, func(_answer: Dictionary) -> void: game.back_to_script())
			_run(game)
			assert_eq(palette.unfaded, loaded, "the weather darkens the cartridge's colours, never its own")
			assert_true(game.field.weather.is_not_fading_in(), "a script waits for the weather's light")


func test_the_shoulders_do_what_the_options_say() -> void:
	const MODES := Gen3EventData.ButtonMode
	for mode: int in [MODES.NORMAL, MODES.LR, MODES.L_IS_A]:
		var game: Gen3Game = _game()
		game.events.options["button_mode"] = mode
		var pressed: Array[int] = [PokeButton.L]
		game.frame(pressed, pressed)
		assert_eq(PokeButton.A in pressed, mode == MODES.L_IS_A)
		assert_eq(game.events.shoulder([PokeButton.L]), -1 if mode == MODES.LR else 0)
		assert_eq(game.events.shoulder([PokeButton.R]), 1 if mode == MODES.LR else 0)


func test_a_mods_gift_waits_until_the_field_stands_free_and_says_where_it_went() -> void:
	var game: Gen3Game = _game()
	_run(game)
	var host: Gen2ModHost = Gen2ModHost.instance()
	var heard: Array = []
	host.subscribe(Gen2ModHost.CHANNEL_WORLD, &"probe", heard.append)
	host.request_pokemon_gift(&"probe", 1, 5, &"starter")
	var page := Page.new()
	game.push(page)
	game.frame(NONE, NONE)
	assert_eq([game.events.party.size(), heard], [0, []])
	page.finish({})
	_run(game)
	assert_eq(game.events.party.map(func(mon: Dictionary) -> Array: return [mon["species"], mon["level"], mon["ot_id"]]), [[1, 5, game.events.trainer_id]])
	assert_eq(heard.map(func(told: Dictionary) -> Array: return [told["type"], told["ok"], told["destination"], told["tag"]]), [[&"pokemon_gift", true, &"party", &"starter"]])
