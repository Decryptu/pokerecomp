extends GutTest

const NONE: Array[int] = []
const TOWN: int = Gen3HelpTopics.Context.OVERWORLD
const TITLE: int = Gen3HelpTopics.Context.TITLE
const DO: int = Gen3HelpTopics.Topic.WHAT_TO_DO
const HOW: int = Gen3HelpTopics.Topic.HOW_TO
const TERMS: int = Gen3HelpTopics.Topic.TERMS
const L: Array[int] = [PokeButton.L]
const KEYS: Array[String] = ["cancel", "greetings", "help", "keys_next", "keys_end", "keys_back", "keys_cancel"]


class Cartridge extends Gen3FieldFixture: # A town can be asked three things, the title screen one.
	static func of(game: StringName) -> Cartridge:
		var from: Gen3FieldFixture = Gen3FieldFixture.cartridge_with_maps(game)
		var out := Cartridge.new()
		out.id = game
		out.generation = RomRegistry.GEN3
		out._sections = from._sections
		out._world_tilesets = from._world_tilesets
		out._world_headers = from._world_headers
		out._world_scripts = from._world_scripts
		return out


	func _runs_of(section: StringName) -> Dictionary:
		if section != &"help":
			return super(section)
		var out: Dictionary = _table(Gen3HelpAssets)
		out["order"] = PackedByteArray([3, 0, 1, 2, 4, 5])
		for row: Array in [[TOWN, [1, 1, 1, 0, 0, 1]], [TITLE, [0, 0, 0, 1, 0, 1]]]:
			for topic: int in 6:
				out["topics"][int(row[0]) * 6 + topic] = row[1][topic]
		out["basic_terms"].fill(0xFF)
		out["basic_terms"][0] = 2
		out["basic_terms"][1] = 41
		for name: String in ["centers", "marts", "gyms"]:
			out[name].fill(0xFF)
		out.merge({"list_%d_0" % TOWN: PackedByteArray([1, 4, 6, 28]), "list_%d_1" % TOWN: PackedByteArray([4, 14, 40]), "list_%d_2" % TOWN: PackedByteArray([41, 40]),
			"list_%d_3" % TITLE: PackedByteArray([1, 2, 3, 4, 5, 6, 7])})
		for name: String in KEYS:
			out[name] = Gen3Text.encode("A")
		out["bill"] = Gen3Text.encode("BILL")
		out["someone"] = Gen3Text.encode("SOMEONE")
		out["tell_0_1"] = PackedByteArray([Gen3Text.PLACEHOLDER, 1, 0xFB, Gen3Text.PLACEHOLDER, 2, Gen3Text.EOS])
		return out


func _topics(context: int = TOWN) -> Gen3HelpTopics:
	var data: Cartridge = Cartridge.of(RomRegistry.FIRERED)
	return Gen3HelpTopics.new(data, Gen3MenuFixture.events_for(data), context)


func _screen(context: int = TOWN, options: Dictionary = {}) -> Gen3HelpScreen:
	var data: Cartridge = Cartridge.of(RomRegistry.FIRERED)
	var out := Gen3HelpScreen.new(data, Gen3MenuFixture.events_for(data), {"context": context}.merged(options))
	Gen3MenuFixture.settle(out, 6)
	return out


func _press(screen: Gen3Screen, button: int) -> void:
	Gen3MenuFixture.step(screen, button, 3)


func _game(id: StringName = RomRegistry.FIRERED) -> Gen3Game:
	return Gen3Game.new(Gen3FieldScreen.open(Cartridge.of(id), 0, 0, Vector2i(3, 3), 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT, -1))


func _kinds(rows: Array[Dictionary]) -> Array:
	return rows.map(func(row: Dictionary) -> String: return row.get("name", row["kind"]))


func test_a_context_offers_its_own_topics_in_the_cartridges_order() -> void:
	assert_eq(_topics().topics(), [DO, HOW, TERMS, Gen3HelpTopics.Topic.EXIT] as Array[int])
	assert_eq(_topics(TITLE).topics(), [Gen3HelpTopics.Topic.THE_GAME, Gen3HelpTopics.Topic.EXIT] as Array[int])


func test_questions_wait_for_what_they_speak_of() -> void:
	var topics: Gen3HelpTopics = _topics()
	assert_eq(topics.questions(DO), [1] as Array[int])
	topics.events.flag_set(Gen3HelpTopics.VIRIDIAN_CITY)
	topics.events.flag_set(Gen3HelpTopics.HM_FLAGS[3])
	assert_eq(topics.questions(DO), [1, 6, 28] as Array[int], "any one hidden machine will do")
	assert_eq(topics.questions(HOW), [40] as Array[int])
	topics.events.set_caught(1)
	topics.events.set_caught(152)
	assert_eq(topics.questions(HOW), [40] as Array[int], "only Kanto's count")
	topics.events.set_caught(4)
	topics.events.bag.add(Gen3HelpTopics.TOWN_MAP, 1)
	assert_eq(topics.questions(HOW), [4, 14, 40] as Array[int])


func test_every_basic_term_follows_the_first_badge() -> void:
	var topics: Gen3HelpTopics = _topics()
	assert_eq(topics.questions(TERMS), [41, 40] as Array[int])
	topics.events.flag_set(Gen3HelpTopics.DEFEATED_BROCK)
	assert_eq(topics.questions(TERMS), [40, 2, 41] as Array[int], "none twice")


func test_an_answer_names_the_player_and_whose_pc_it_is() -> void:
	var topics: Gen3HelpTopics = _topics()
	topics.events.player_name = "RED"
	assert_eq(topics.text("tell_0_1"), Gen3Text.encode("RED\nSOMEONE"))
	topics.events.flag_set(Gen3HelpTopics.KNOWS_BILL)
	assert_eq(topics.text("tell_0_1"), Gen3Text.encode("RED\nBILL"))


func test_the_map_says_what_help_is_about() -> void:
	var data: Cartridge = Cartridge.of(RomRegistry.FIRERED)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	var help: Gen3Assets = data.gen3_assets(&"help")
	assert_eq(Gen3HelpTopics.of_map(data, 0, 1, events, false), TOWN)
	data._world_headers["0:1"]["map_type"] = 8
	assert_eq(Gen3HelpTopics.of_map(data, 0, 1, events, false), Gen3HelpTopics.Context.INDOORS)
	help.bytes("marts").encode_u16(0, 1)
	assert_eq(Gen3HelpTopics.of_map(data, 0, 1, events, false), Gen3HelpTopics.Context.MART)
	assert_eq(Gen3HelpTopics.of_map(data, 0, 1, events, true), Gen3HelpTopics.Context.SURFING)
	help.bytes("dungeons")[Gen3HelpTopics.LAST_DUNGEON * 3 + 1] = 1
	help.bytes("dungeons")[Gen3HelpTopics.LAST_DUNGEON * 3 + 2] = 1
	assert_eq(Gen3HelpTopics.of_map(data, 0, 1, events, false), Gen3HelpTopics.Context.MART, "the chambers are still shut")
	events.flag_set(Gen3HelpTopics.TANOBY_OPEN)
	assert_eq(Gen3HelpTopics.of_map(data, 0, 1, events, false), Gen3HelpTopics.Context.DUNGEON)


func test_a_question_is_read_and_its_place_is_kept() -> void:
	var screen: Gen3HelpScreen = _screen(TITLE)
	for badge: int in 2:
		screen.events.flag_set(Gen3HelpTopics.FIRST_BADGE + badge)
	_press(screen, PokeButton.A)
	assert_eq(screen.rows.size(), 7)
	_press(screen, PokeButton.RIGHT)
	assert_eq([screen.list.at(), screen.list.above(), screen.list.below()], [7, true, false], "a page at a time, onto the way out")
	_press(screen, PokeButton.UP)
	_press(screen, PokeButton.A)
	assert_eq(screen.view, Gen3HelpScreen.View.ANSWER)
	_press(screen, PokeButton.B)
	assert_eq([screen.view, screen.list.at()], [Gen3HelpScreen.View.QUESTIONS, 6])
	_press(screen, PokeButton.B)
	assert_eq(screen.view, Gen3HelpScreen.View.TOPICS)


func test_help_quiets_the_music_and_gives_it_back() -> void:
	var screen: Gen3HelpScreen = _screen()
	assert_eq(_kinds(screen.take_sounds()), ["stop_sounds", "help_open", "music_volume"])
	_press(screen, PokeButton.L)
	assert_true(screen.finished)
	assert_eq(screen.take_sounds(), [{"kind": "sound", "name": "help_close"}, {"kind": "music_volume", "volume": Gen3HelpScreen.FULL}] as Array[Dictionary])
	assert_eq(_kinds(_screen(TOWN, {"quiet": true}).take_sounds()), ["stop_sounds", "help_open"], "the Pokédex already has")


func test_the_topic_that_exits_leaves() -> void:
	var screen: Gen3HelpScreen = _screen(TITLE)
	_press(screen, PokeButton.DOWN)
	_press(screen, PokeButton.A)
	assert_true(screen.finished)


func test_l_and_r_answer_only_while_they_are_set_to_help() -> void:
	var data: Cartridge = Cartridge.of(RomRegistry.FIRERED)
	var system := Gen3HelpSystem.new(data)
	assert_true(system.asked({"button_mode": Gen3EventData.ButtonMode.NORMAL}, L))
	assert_true(system.asked({"button_mode": Gen3EventData.ButtonMode.NORMAL}, [PokeButton.R] as Array[int]))
	assert_false(system.asked({"button_mode": Gen3EventData.ButtonMode.LR}, L))
	assert_false(system.asked({"button_mode": Gen3EventData.ButtonMode.NORMAL}, [PokeButton.A] as Array[int]))
	assert_false(Gen3HelpSystem.new(Cartridge.of(RomRegistry.EMERALD)).asked({"button_mode": Gen3EventData.ButtonMode.NORMAL}, L))


func test_it_greets_the_player_once() -> void:
	var data: Cartridge = Cartridge.of(RomRegistry.FIRERED)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	var system := Gen3HelpSystem.new(data)
	assert_eq(system.open(events, TOWN, null).view, Gen3HelpScreen.View.GREETING)
	assert_eq(system.open(events, TOWN, null).view, Gen3HelpScreen.View.TOPICS)
	assert_eq(Gen3HelpSystem.new(data).open(events, TOWN, null, true).view, Gen3HelpScreen.View.TOPICS, "a saved game remembers")
	assert_null(system.open(events, Gen3HelpTopics.OFF, null))


func test_the_game_stands_still_under_the_help() -> void:
	var game: Gen3Game = _game()
	var page := Gen3Screen.new()
	game.help.greeted = true
	game.push(page)
	game.frame(L, L)
	assert_true(game.page() is Gen3HelpScreen)
	assert_eq((game.page() as Gen3HelpScreen).topics.context, TOWN, "a page without a subject leaves the map's")
	for press: Array[int] in [NONE, NONE, NONE, NONE, NONE, L, NONE, NONE, NONE]:
		game.frame(press, press)
	assert_eq(game.page(), page)


func test_a_page_and_then_a_script_speak_before_the_map() -> void:
	var game: Gen3Game = _game()
	assert_eq(game.help_context(), TOWN)
	game.events.var_set(0x8004, Gen3HelpTopics.Context.PC)
	var specials: Gen3MapSpecials = game.field.host.map_specials
	specials.run("Script_SetHelpContext")
	specials.run("BackupHelpContext")
	assert_eq(game.help_context(), Gen3HelpTopics.Context.PC)
	var page := Gen3Screen.new()
	page.help_for = Gen3HelpTopics.Context.BAG
	game.push(page)
	assert_eq(game.help_context(), Gen3HelpTopics.Context.BAG)
	page.finish()
	game.frame(NONE, NONE)
	specials.run("SetHelpContextForMap")
	assert_eq(game.help_context(), TOWN)
	specials.run("RestoreHelpContext")
	assert_eq(game.help_context(), Gen3HelpTopics.Context.PC)


func test_a_scene_that_switches_it_off_goes_on_under_the_buttons() -> void:
	var game: Gen3Game = _game()
	var page := Gen3Screen.new()
	page.help_for = Gen3HelpTopics.OFF
	game.push(page)
	game.frame(L, L)
	assert_eq(game.page(), page)
