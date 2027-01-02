extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.FIRERED, RomRegistry.EMERALD]
const LIMIT: int = 6000
const NONE: Array[int] = []


class Fight: # Plays its turns: an Array of events, or a Dictionary to ask.
	extends RefCounted

	var turns: Array = []
	var request: Dictionary = {}
	var answers: Array[Dictionary] = []
	var finished: bool = false
	var outcome: int = 0
	var results: Dictionary = {}
	var silent: bool = false
	var parties: Array = [[{"species": 1, "nickname": "MON"}], []]

	func advance() -> Array:
		if silent:
			return []
		if turns.is_empty():
			finished = true
			outcome = 1
			results = {"money": 80}
			return []
		var turn: Variant = turns.pop_front()
		if turn is Array:
			return turn
		request = turn
		return []

	func answer(value: Dictionary) -> void:
		answers.append(value)
		request = {}

	func mon(battler: int) -> Dictionary:
		return snapshot(battler)

	static func snapshot(battler: int) -> Dictionary:
		return {"battler": battler, "party_index": 0, "species": 1, "nickname": "MON", "level": 5, "hp": 20, "max_hp": 20, "status": 0, "gender": 0, "personality": 0, "ot_id": 0, "moves": [33], "pp": [35], "max_pp": [35],
			"types": [0, 0], "ability": 0, "item": 0, "stages": [], "substitute": false, "transformed": 0, "exp": 0, "exp_floor": 0, "exp_next": 100, "caught": false}


class Page: # A page of the host's that answers as soon as it is shown.
	extends Gen3Screen

	func _init(answer: Dictionary) -> void:
		finish(answer)


func after_each() -> void:
	Gen2ModHost.reset()


func _screen(turns: Array, game: StringName = RomRegistry.EMERALD, more: Dictionary = {}) -> Gen3BattleScreen:
	var data: Gen3MenuFixture = Gen3MenuFixture.cartridge(game)
	var fight := Fight.new()
	fight.turns = turns
	var setup: Dictionary = {"kind": "wild", "flags": 0, "player": [Gen3MenuFixture.mon("MON")], "enemy": [Gen3MenuFixture.mon("FOE")], "options": {"scene": true, "text_speed": 2, "frame": 0}}
	setup.merge(more, true)
	return Gen3BattleScreen.new(data, setup, fight)


func _spelled(screen: Gen3BattleScreen, text: String) -> PackedByteArray: # As a printer holds it.
	var printer := Gen3Printer.new(screen.scene.box.font, Vector2i(64, 16), PackedInt32Array([0, 0, 0]), [1, 2, 0])
	printer.start(text)
	return printer._text


func _play(screen: Gen3BattleScreen, button: int = PokeButton.A) -> int: # Taps [param button] until the battle is over; the frames it took.
	var keys: Array[int] = [button]
	for at: int in LIMIT:
		if screen.finished:
			return at
		screen.frame(keys if at % 8 == 0 else NONE, keys if at % 8 == 0 else NONE)
	return LIMIT


func _ask(request: Dictionary, button: int = PokeButton.A, more: Dictionary = {}) -> Dictionary:
	var screen: Gen3BattleScreen = _screen([request], RomRegistry.EMERALD, more)
	assert_lt(_play(screen, button), LIMIT, String(request["kind"]))
	var answers: Array[Dictionary] = (screen.engine as Fight).answers
	return answers[0] if answers.size() == 1 else {}


func test_a_battle_plays_every_event_and_hands_back_the_engines_outcome() -> void:
	var foe: Dictionary = Fight.snapshot(1)
	var own: Dictionary = Fight.snapshot(0)
	var stats: Array = [20, 10, 10, 10, 10, 10]
	var events: Array = [{"kind": "intro", "wild": true}, {"kind": "message", "text": "HELLO"}, {"kind": "wild_appear", "battler": 1, "mon": foe}, {"kind": "send_out", "battler": 0, "mon": own},
		{"kind": "message", "text": "HELP", "tutor": true, "focus": 1}, {"kind": "move_animation", "attacker": 0, "target": 1, "move": 33, "turn": 0}, {"kind": "hit", "battler": 1, "effect": "normal"}, {"kind": "hp", "battler": 1, "from": 20, "to": 5, "max": 20},
		{"kind": "animation", "attacker": 1, "target": 1, "id": 1, "argument": 0}, {"kind": "status", "battler": 1, "status": 8}, {"kind": "status_animation", "battler": 1, "status": 8, "volatile": false},
		{"kind": "substitute", "battler": 0, "shown": true, "behind": false}, {"kind": "substitute", "battler": 0, "shown": false, "behind": false}, {"kind": "transform", "battler": 1, "species": 2, "personality": 0},
		{"kind": "invisible", "battler": 1, "hidden": true}, {"kind": "invisible", "battler": 1, "hidden": false}, {"kind": "ball_throw", "item": 4, "target": 1, "shakes": 2, "blocked": false},
		{"kind": "faint", "battler": 1}, {"kind": "exp", "party_index": 0, "battler": 0, "level": 5, "from": 0, "to": 100, "floor": 0, "next": 100}, {"kind": "level_up", "party_index": 0, "battler": 0, "level": 6, "old": stats, "new": stats},
		{"kind": "healthbox", "battler": 0, "mon": own}, {"kind": "recall", "battler": 0, "mon": own}, {"kind": "end", "outcome": 1}]
	for game: StringName in GAMES:
		var screen: Gen3BattleScreen = _screen([events.duplicate(true)], game)
		assert_lt(_play(screen), LIMIT, game)
		assert_eq(screen.result, {"outcome": 1, "results": {"money": 80}}, game)


func test_a_mod_hears_a_battle_in_its_channels_own_events_and_may_answer_with_a_line() -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	var heard: Array = []
	host.set_battle_messages_open(true)
	host.subscribe(Gen2ModHost.CHANNEL_BATTLE, &"probe", func(event: Dictionary) -> void:
		heard.append([event["type"], event["side"], event["species"]])
		if event["type"] == Gen2Battle.HP_BAR:
			heard.back().append_array([event["hp"], event["to_hp"]])
			host.request_battle_message(&"probe", "OUCH"))
	var screen: Gen3BattleScreen = _screen([[{"kind": "wild_appear", "battler": 1, "mon": Fight.snapshot(1)}, {"kind": "hp", "battler": 1, "from": 20, "to": 5, "max": 20}, {"kind": "faint", "battler": 1},
		{"kind": "exp", "party_index": 0, "battler": 0, "level": 5, "from": 0, "to": 100, "floor": 0, "next": 100}, {"kind": "end", "outcome": 4}]])
	var lines: Array = [null]
	for at: int in LIMIT:
		screen.frame(NONE, NONE)
		if lines.back() != screen.scene.box.printer._text:
			lines.append(screen.scene.box.printer._text)
		if screen.finished:
			break
	assert_eq(heard, [[Gen2Battle.SENT_OUT, 1, 1], [Gen2Battle.HP_BAR, 1, 1, 20, 5], [Gen2Battle.FAINTED, 1, 1], [Gen2Battle.EXP_GAINED, 0, 1], [Gen2Battle.FLED, 0, 1]])
	assert_has(lines, _spelled(screen, "OUCH"))


func test_a_battle_that_is_over_leaves_nothing_in_memory() -> void:
	var screen: Gen3BattleScreen = _screen([[{"kind": "move_animation", "attacker": 0, "target": 1, "move": 33, "turn": 0}], {"kind": "yes_no", "text": "REALLY?"}])
	var left: Array[WeakRef] = [weakref(screen), weakref(screen.scene), weakref(screen.scene.vm), weakref(screen.scene.stage)]
	assert_lt(_play(screen), LIMIT)
	screen = null
	assert_eq(left.map(func(kept: WeakRef) -> bool: return kept.get_ref() == null), [true, true, true, true])


func test_an_animation_told_both_battlers_in_one_number_tells_them_apart() -> void:
	var vm: Gen3AnimVm = _screen([]).scene.vm
	vm.argument = 0x0203
	vm.of(&"ball").anim_task_get_battlers_from_arg(0)
	assert_eq([vm.attacker, vm.target], [3, 2])


func test_effect_battler_tasks_restore_the_original_battlers() -> void:
	var vm: Gen3AnimVm = _screen([]).scene.vm
	vm.battler_attacker = 0
	vm.battler_target = 1
	vm.effect_battler = 2
	vm.attacker = 3
	vm.target = 3
	var lib: Gen3AnimLibrary = vm.of(&"screen")
	lib.anim_task_set_anim_target_to_battler_target(0)
	assert_eq(vm.target, 1)
	vm.target = 3
	lib.anim_task_set_anim_attacker_and_target_for_effect_atk(0)
	assert_eq([vm.attacker, vm.target], [0, 2])
	vm.attacker = 3
	vm.target = 3
	lib.anim_task_set_anim_attacker_and_target_for_effect_tgt(0)
	assert_eq([vm.attacker, vm.target], [1, 2])


func test_a_veiled_foe_is_drawn_as_a_ghost_until_unveiled() -> void:
	var screen: Gen3BattleScreen = _screen([], RomRegistry.FIRERED)
	var mons: Gen3BattleMons = screen.scene.mons
	(mons.assets as Gen3Assets).bytes("ghost_palette").fill(1)
	mons.enter(1, Fight.snapshot(1).merged({"veiled": true, "nickname": "GHOST"}, true))
	assert_eq(mons.default_y(1), mons.coord(1, Gen3BattleMons.COORD_Y))
	var palette: PackedByteArray = mons.palette_bytes(1)
	mons.unveil(1)
	assert_ne(mons.palette_bytes(1), palette)
	assert_eq(mons.views[1].mon["nickname"], mons.data.species(1)["name"])



func test_events_and_animations_nobody_knows_do_not_hold_the_battle() -> void:
	var screen: Gen3BattleScreen = _screen([[{"kind": "fireworks"}, {}, {"kind": "move_animation", "attacker": 0, "target": 1, "move": 9999}, {"kind": "animation", "attacker": 9, "target": -4, "id": 9999}, {"kind": "hp", "battler": 3, "from": 1, "to": 0, "max": 0}]])
	assert_lt(_play(screen), 200)
	var mute: Gen3BattleScreen = _screen([])
	(mute.engine as Fight).silent = true
	assert_lt(_play(mute), 200, "An engine with nothing to say")


func test_a_message_prints_before_the_events_after_it() -> void:
	var screen: Gen3BattleScreen = _screen([[{"kind": "message", "text": "HELLO"}, {"kind": "sound", "id": 7}]])
	for at: int in 400:
		screen.frame(NONE, NONE)
		if screen.take_sounds().any(func(row: Dictionary) -> bool: return row["kind"] == "sound" and int(row.get("id", 0)) == 7):
			assert_gt(at, 5)
			assert_true(screen.scene.box.printer.done())
			return
	fail_test("The sound after the message was never made.")


func test_requests_are_answered_in_the_contracts_shapes() -> void:
	var moves: Array = [{"move": 33, "pp": 35, "max_pp": 35, "type": 0, "target": 0, "usable": true}]
	assert_eq(_ask({"kind": "action", "battler": 0, "can_cancel_partner": false}), {"action": "fight"})
	assert_eq(_ask({"kind": "move", "battler": 0, "moves": moves, "targets": [1]}), {"slot": 0, "target": 1})
	assert_eq(_ask({"kind": "move", "battler": 0, "moves": moves, "targets": [1]}, PokeButton.B), {"cancel": true})
	assert_eq(_ask({"kind": "yes_no", "text": "REALLY?"}), {"yes": true})
	assert_eq(_ask({"kind": "yes_no", "text": "REALLY?"}, PokeButton.B), {"yes": false})


func test_pages_of_the_host_answer_and_lists_stand_in_for_them() -> void:
	var pages: Dictionary = {&"party": {"party": 1}, &"bag": {"item": Gen3MenuFixture.BALL}, &"naming": {"name": "BOB"}, &"summary": {"slot": 2}, &"pokeblock_case": {"name": "RED", "flavors": [1, 0, 0, 0, 0]}}
	var asked: Array[StringName] = []
	var host: Dictionary = {"player": [Gen3MenuFixture.mon("MON", {"hp": 0}), Gen3MenuFixture.mon("SPARE")], "open_screen": func(page: StringName, _options: Dictionary) -> Gen3Screen:
		asked.append(page)
		return Page.new(pages.get(page, {}))}
	assert_eq(_ask({"kind": "switch", "battler": 0, "reason": "fainted", "blocked": {}}, PokeButton.A, host), {"party": 1})
	assert_eq(int(_ask({"kind": "item", "battler": 0}, PokeButton.A, host).get("item", 0)), Gen3MenuFixture.BALL)
	assert_eq(_ask({"kind": "nickname", "mon": Gen3MenuFixture.mon("MON")}, PokeButton.A, host), {"nickname": "BOB"})
	assert_eq(_ask({"kind": "forget_move", "party_index": 0, "move": 1}, PokeButton.A, host), {"slot": 2})
	assert_eq(_ask({"kind": "block", "battler": 0}, PokeButton.A, host), pages[&"pokeblock_case"])
	assert_eq(asked, [&"party", &"bag", &"naming", &"summary", &"pokeblock_case"] as Array[StringName])
	host.erase("open_screen")
	assert_eq(_ask({"kind": "block", "battler": 0}, PokeButton.A, host), {"cancel": true})
	assert_eq(_ask({"kind": "switch", "battler": 0, "reason": "choice", "blocked": {}}, PokeButton.B, host), {"cancel": true})
	assert_eq(_ask({"kind": "forget_move", "party_index": 0, "move": 1}, PokeButton.B, host), {"cancel": true})


func test_the_field_leaves_through_a_transition_that_always_ends() -> void:
	for game: StringName in GAMES:
		var data: Gen3MenuFixture = Gen3MenuFixture.cartridge(game)
		for transition: String in ["blur", "slice", "no_such_transition"]:
			var screen := Gen3BattleTransition.new(data, {"picture": Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(0x7FFF)), "transition": transition})
			Gen3MenuFixture.settle(screen, 900)
			assert_true(screen.finished, "%s %s" % [game, transition])
			assert_eq(screen.picture().get_pixel(120, 80), Color.BLACK, "%s %s" % [game, transition])
