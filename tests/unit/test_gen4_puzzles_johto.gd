extends Gen4FieldTest

const ELSEWHERE: int = 77 # Another trainer's number than the player's.


func _johto(scripts: Array = [[["end"]]], objects: Array = []) -> Gen4Field:
	return field(cartridge(RomRegistry.HEARTGOLD, scripts, objects))


func _models(rows: Array[Dictionary], kind: String) -> Array:
	return rows.filter(func(row: Dictionary) -> bool: return row.kind == kind).map(func(row: Dictionary) -> Vector2i: return row.span)


func test_the_second_switch_lies_beside_the_first() -> void:
	var on: Gen4Field = _johto()
	var bins := Gen4FieldPuzzle.make(&"vermilion", on, {}) as Gen4FieldPuzzleJohtoVermilion
	bins.begin(0)
	var width: int = Gen4FieldPuzzleJohtoVermilion.BINS.x
	for turn: int in 60:
		bins.hide_switches()
		var first: int = bins.kept.switches[0]
		var second: int = bins.kept.switches[1]
		assert_between(second, 0, width * Gen4FieldPuzzleJohtoVermilion.BINS.y - 1)
		assert_eq(absi(first % width - second % width) + absi(first / width - second / width), 1, "%d and %d" % [first, second])
	on.close()


func test_bins_answer_by_what_is_open() -> void:
	var on: Gen4Field = _johto()
	var bins := Gen4FieldPuzzle.make(&"vermilion", on, {"switches": [7, 8], "open": [false, false]}) as Gen4FieldPuzzleJohtoVermilion
	assert_eq([bins.search(8), bins.search(7)], [Gen4FieldPuzzleJohtoVermilion.Found.NOTHING, Gen4FieldPuzzleJohtoVermilion.Found.FIRST])
	bins.kept.open[0] = true
	assert_eq([bins.search(7), bins.search(8)], [Gen4FieldPuzzleJohtoVermilion.Found.WRONG, Gen4FieldPuzzleJohtoVermilion.Found.SECOND])
	bins.kept.open[1] = true
	assert_eq(bins.search(3), Gen4FieldPuzzleJohtoVermilion.Found.ALL_OPEN)
	on.close()


func test_violet_gym_has_edges_of_its_own() -> void:
	var on: Gen4Field = _johto()
	on.features.begin(&"violet")
	on.take()
	on.features.populate()
	var asked: Array = on.take().filter(func(row: Dictionary) -> bool: return row.kind == "edges")
	assert_eq(asked.map(func(row: Dictionary) -> Array: return row.colours), [Gen4FieldPuzzleJohtoViolet.EDGES])
	on.close()


func test_the_shrine_lights_the_circle_that_was_asked_about() -> void:
	var on: Gen4Field = _johto()
	on.features.begin(&"sinjoh")
	on.take()
	on.features.populate()
	assert_eq(_models(on.take(), "model_add"), [Gen4FieldPuzzleJohtoSinjoh.DULL, Gen4FieldPuzzleJohtoSinjoh.DULL, Gen4FieldPuzzleJohtoSinjoh.DULL])
	on.run_task(on.features.press.bind(2))
	var lit: Array = _models(walk(on, 0, Gen4FieldPuzzleJohtoSinjoh.ROUND + 2), "model_set")
	assert_eq(lit, [Gen4FieldPuzzleJohtoSinjoh.DULL, Gen4FieldPuzzleJohtoSinjoh.CHOSEN, Gen4FieldPuzzleJohtoSinjoh.DULL])
	on.close()


func test_barriers_are_hidden_and_still_in_the_way() -> void:
	var table: Gen4Script = Gen4Script.of(&"heartgold")
	assert_eq([table.names[374], table.names[375]], ["show_object", "hide_object"])
	var on: Gen4Field = _johto([[["hide_object", CLERK], ["end"]]], [person(CLERK, Vector2i(6, 5), 0)])
	on.scripts.start(1)
	run(on)
	var barrier: Gen4Object = on.crowd.find(CLERK)
	assert_true(barrier.hidden)
	assert_true(barrier.solid)
	on.close()


func test_the_lighthouse_stays_lit_once_its_pokemon_is_well() -> void:
	var on: Gen4Field = _johto([[["hg_1cb"], ["end"]]])
	on.scripts.start(1)
	var rows: Array[Dictionary] = walk(on, 0, Gen4ScriptEvents.LAMP_LASTS + Gen4ScriptEvents.LAMP_WHITE + 80)
	var kinds: Array = rows.map(func(row: Dictionary) -> String: return row.kind).filter(func(kind: String) -> bool: return kind in ["model_add", "fade", "model_remove", "light"])
	assert_eq(kinds, ["model_add", "fade", "model_remove", "light", "fade"])
	assert_false(on.scripts.running())
	on.close()


func test_the_contest_puts_the_later_of_equals_first() -> void:
	assert_eq(Gen4FieldBugContest.ranked([300, 120, 200]), [0, 2, 1])
	assert_eq(Gen4FieldBugContest.ranked([200, 200, 100]), [1, 0, 2])


func test_only_the_right_pokemon_begin_an_event() -> void:
	var celebi: Dictionary = {"species": 251, "fateful": true}
	assert_true(Gen4ScriptEvents.opens(celebi, Gen4ScriptEvents.Event.CELEBI, false))
	assert_false(Gen4ScriptEvents.opens(celebi.merged({"fateful": false}, true), Gen4ScriptEvents.Event.CELEBI, false))
	assert_false(Gen4ScriptEvents.opens(celebi.merged({"met_location": Gen4ScriptEvents.PAL_PARK}, true), Gen4ScriptEvents.Event.CELEBI, false))
	assert_false(Gen4ScriptEvents.opens({"species": 25, "fateful": true, "personality": 0, "ot_id": ELSEWHERE}, Gen4ScriptEvents.Event.PICHU, false))
	var arceus: Dictionary = {"species": 493, "met_location": Gen4ScriptEvents.HALL_OF_ORIGIN, "met_game": "platinum"}
	assert_true(Gen4ScriptEvents.opens(arceus, Gen4ScriptEvents.Event.ARCEUS_FROM_ORIGIN, false))
	assert_false(Gen4ScriptEvents.opens(arceus, Gen4ScriptEvents.Event.ARCEUS_FROM_ORIGIN, true), "it has to be another trainer's")


func test_the_embedded_tower_wants_both_of_their_own_games() -> void:
	var kyogre: Dictionary = {"species": 382, "met_game": "heartgold"}
	var groudon: Dictionary = {"species": 383, "met_game": "soulsilver"}
	assert_true(Gen4ScriptEvents.has_both([groudon, kyogre]))
	assert_false(Gen4ScriptEvents.has_both([kyogre]))
	assert_false(Gen4ScriptEvents.has_both([kyogre, groudon.merged({"met_game": "heartgold"}, true)]))
