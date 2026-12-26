extends Gen4FieldTest
## The Pokéathlon Dome's records on invented scores.

const FIRST: Array = [[25, 0], [152, 0], [201, 5]]


func _athletics(changes: Dictionary = {}) -> Gen4Athletics:
	var state := Gen4State.new(RomRegistry.HEARTGOLD)
	if not changes.is_empty():
		state.extra[Gen4Athletics.KEY] = Gen4Athletics.fresh().merged(changes, true)
	return Gen4Athletics.new(state)


func _rows(event: int, scores: Array) -> Dictionary: ## Those of one event, the others empty.
	var solo: Array = Gen4Athletics.fresh()["solo"]
	solo[event] = {"rows": scores.map(func(score: int) -> Dictionary: return {"score": score, "mons": FIRST}), "times": scores.size()}
	return {"solo": solo}


func test_asking_leaves_nothing_behind_and_counting_does() -> void:
	var athletics: Gen4Athletics = _athletics()
	assert_eq([athletics.total(0), athletics.grade(0), athletics.medalists(), athletics.all_medals(), athletics.counter(Gen4Athletics.Counter.JOINED)], [0, 0, 0, 0, 0])
	assert_false(athletics.state.extra.has(Gen4Athletics.KEY))
	athletics.count(Gen4Athletics.Counter.FAME, 100, Gen4Athletics.MOST_FAME)
	athletics.count(Gen4Athletics.Counter.FAME, -300, Gen4Athletics.MOST_FAME)
	assert_eq(athletics.counter(Gen4Athletics.Counter.FAME), 0)
	athletics.count(Gen4Athletics.Counter.JUMPS, Gen4Athletics.MOST + 5)
	assert_eq(athletics.counter(Gen4Athletics.Counter.JUMPS), Gen4Athletics.MOST)


func test_the_domes_own_record_stands_among_the_players() -> void:
	var points: Gen4Athletics = _athletics(_rows(1, [61, 35, 20, 10, 5]))
	assert_eq(points.standings(1).map(func(row: Dictionary) -> int: return row["score"]), [61, 35, 35, 20, 10], "Ahead of an equal score.")
	assert_true(bool(points.standings(1)[1].get("house", false)))
	assert_true(points.leads(1))
	assert_true(points.has_trophy(1))
	assert_false(points.leads(2), "Nobody has entered it.")
	var hurdles: Gen4Athletics = _athletics(_rows(Gen4Athletics.HURDLES, [2400, 3100]))
	assert_eq(hurdles.standings(0).map(func(row: Dictionary) -> int: return row["score"]), [2400, 3000, 3100], "The least time is the best.")
	assert_true(hurdles.has_trophy(0), "Its mark is enough.")
	assert_false(_athletics(_rows(Gen4Athletics.HURDLES, [2401])).has_trophy(0))


func test_trophies_count_what_was_reached() -> void:
	assert_eq([0, 1, 2, 199, 200, 493].map(func(count: int) -> int: return Gen4Athletics.stars(count, Gen4Athletics.MEDALIST_STEPS)), [0, 1, 2, 9, 10, 10])
	assert_eq([2999, 3000, 3300, 4500].map(func(count: int) -> int: return Gen4Athletics.stars(count, Gen4Athletics.POINT_STEPS)), [0, 1, 4, 10])
	var courses: Array = Gen4Athletics.fresh()["courses"]
	courses[2] = {"scores": [150, 140, 140], "total": 430, "mons": []}
	courses[3] = {"scores": [150, 150, 150], "total": 450, "mons": []}
	var athletics: Gen4Athletics = _athletics({"courses": courses, "medals": {25: 0x1F, 133: 0x05}})
	assert_eq([athletics.grade(0), athletics.grade(2), athletics.grade(3)], [0, 1, 2])
	assert_eq([athletics.medalists(), athletics.all_medals()], [1, 7])


func test_medals_are_found_again_in_a_stored_game() -> void:
	var state := Gen4State.from_dict(JSON.parse_string(JSON.stringify(_athletics({"medals": {25: 0x1F}}).state.to_dict())))
	assert_eq(Gen4Athletics.new(state).medals(25), 0x1F)


func test_the_next_goals_are_told_once_all_three_are_reached() -> void:
	var athletics: Gen4Athletics = _athletics()
	for id: int in Gen4Athletics.GOALS:
		assert_false(athletics.reached_goals())
		athletics.state.set_flag(id)
	assert_true(athletics.reached_goals())


func test_data_cards_tell_only_what_was_bought() -> void:
	var data := GameData.new()
	data.id = RomRegistry.HEARTGOLD
	var counters: Array = Gen4Athletics.fresh()["counters"]
	counters[Gen4Athletics.Counter.MINUTES] = 125
	counters[Gen4Athletics.Counter.FIRSTS] = 45
	counters[Gen4Athletics.Counter.EVENT_FIRSTS + 3] = 8
	counters[Gen4Athletics.Counter.EVENT_FIRSTS + 4] = 2
	var texts := PackedStringArray(range(Gen4AthleticsCards.Entry.NAMES + Gen4AthleticsCards.COUNT).map(func(entry: int) -> String: return "Line %d" % entry))
	texts[Gen4AthleticsCards.Entry.HOURS] = "{0}:{1}"
	data._gen4_texts = {Gen4AthleticsCards.BANK: texts}
	var state: Gen4State = _athletics({"counters": counters}).state
	state.extra["data_cards"] = [0]
	var cards := Gen4AthleticsCards.new(data, state)
	assert_eq([1, 4, 13].map(func(line: int) -> String: return cards.value_of(line).lstrip(Gen4SummaryText.DIGIT_SPACE)), ["45", "10", "8"])
	assert_true(cards.lines(0).any(func(line: Array) -> bool: return line[0] == "Line 5"), "The first card tells the second line.")
	assert_false(cards.lines(0).any(func(line: Array) -> bool: return line[0] == "Line 6"))
	assert_eq([0, 1, 2].map(func(part: int) -> int: return cards.lines(part).size() / 2), [10, 10, 9])


func test_a_statue_is_golden() -> void:
	assert_eq(NdsModelAtlas._whitened(PackedByteArray([0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0]), NdsModelAtlas.GILT), PackedByteArray([0xFF, 0xAD, 0, 0xFF, 0, 0, 0, 0]))
	var statue := Gen4Object.new()
	statue.gilt = true
	assert_true(Gen4Object.from_dict(statue.to_dict()).gilt)


func test_scripts_ask_how_often_and_open_the_records() -> void:
	const FAME: int = 11
	const JUMPS: int = 14
	var on: Gen4Field = field(cartridge(RomRegistry.HEARTGOLD, [[
		["hg_2d5", 0, 300], ["hg_2d5", 1, 100], ["hg_2d4", FAME, 0x4001], ["hg_2d4", 3, 0x4002], ["hg_2d4", JUMPS, 0x4003], ["hg_2d4", 40, 0x4004],
		["open_pokeathlon_records", 2], ["hg_2e7", 1], ["end"],
	]]))
	var own := Gen4Athletics.new(on.state)
	own.count(Gen4Athletics.Counter.EVENT_FIRSTS + 3, 8)
	own.count(Gen4Athletics.Counter.JUMPS, 70000)
	on.scripts.start(1)
	var rows: Array[Dictionary] = run(on, [null, null])
	assert_eq([1, 2, 3, 4].map(func(index: int) -> int: return on.state.variable(0x4000 + index)), [200, 8, 0xFFFF, 0])
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "screen").map(func(row: Dictionary) -> int: return row["room"]), [2])
	assert_eq(rows.filter(func(row: Dictionary) -> bool: return row.kind == "athlete_data").map(func(row: Dictionary) -> int: return row["part"]), [1])
	on.close()
