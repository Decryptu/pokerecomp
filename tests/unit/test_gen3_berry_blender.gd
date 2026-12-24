extends GutTest

const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const CHERI: int = 133
const CHESTO: int = 134
const LEPPA: int = 138
const PAMTRE: int = 164
const FLAG_MASTER_AWAY: int = 0x340
const BEST: int = Gen3BerryBlender.Score.BEST
const GOOD: int = Gen3BerryBlender.Score.GOOD
const MISS: int = Gen3BerryBlender.Score.MISS
const WORDS: Dictionary = {"start": "START", "was_made": " MADE", "mister": "MISTER", "laddie": "LADDIE", "lassie": "LASSIE", "master": "MASTER", "dude": "DUDE", "miss": "MISS", "again": "AGAIN",
	"out_of_berries": "NO BERRIES", "case_full": "FULL", "results": "RESULTS", "berry": " BERRY", "time": "TIME", "min": "M", "sec": "S", "max_speed": "SPEED", "rpm": "RPM", "ranking": "RANKING", "level_is": "LEVEL ",
	"feel_is": " FEEL ", "period": ".", "record": "RECORD", "players": "2\n3\n4"}


class Dice extends Gen3Random: # Always the same roll.
	var roll: int = 0

	func next() -> int:
		return roll


func _dice(percent: int) -> Dice:
	var out := Dice.new()
	out.roll = percent * 655
	return out


func _berry(item: int, flavors: Array) -> Dictionary:
	return {"item": item, "name": "B%d" % item, "flavors": flavors}


func _rules(players: int, percent: int = 0, engine: StringName = &"emerald") -> Gen3BerryBlender:
	var rules := Gen3BerryBlender.new(engine, players, _dice(percent))
	rules.start()
	return rules


func _point(rules: Gen3BerryBlender, player: int, at: int) -> void: # The arrow comes to the [param at]th 256th of the player's range with the next frame.
	rules.arrow = ((Gen3BerryBlender.HIT_FROM[rules.corner(player)] - Gen3BerryBlender.AHEAD + at) * 256 - rules.speed) & 0xFFFF


func test_a_block_is_what_each_flavor_has_over_the_next_and_grows_with_the_speed() -> void:
	var berries: Array = [_berry(CHERI, [10, 0, 0, 0, 0, 25]), _berry(CHESTO, [0, 10, 0, 0, 0, 25])]
	assert_eq(Gen3BerryBlender.block(berries, 0, _dice(0)), [2, 0, 9, 0, 0, 0, 23], "Dry 10, less 1 for the sour that went below 0.")
	assert_eq(Gen3BerryBlender.block(berries, 10000, _dice(0)), [2, 0, 12, 0, 0, 0, 23], "9 by 130 hundredths is 11.7.")


func test_a_blocks_color_tells_its_flavors() -> void:
	var cases: Dictionary = {
		[40, 0, 0, 0, 0]: 1, [40, 0, 0, 30, 0]: 6, [20, 0, 30, 0, 0]: 8, [0, 0, 20, 0, 30]: 10, [30, 20, 10, 0, 0]: 11, [40, 30, 20, 10, 0]: 13, [80, 0, 0, 0, 0]: 14, [0, 10, 20, 30, 40]: 12, [10, 10, 10, 10, 10]: 12,
	}
	for sums: Array in cases:
		var berries: Array = [_berry(CHERI, sums + [0]), _berry(CHESTO, [0, 0, 0, 0, 0, 0])]
		assert_eq(Gen3BerryBlender.block(berries, 0, _dice(0))[0], cases[sums], str(sums))
	var twins: Array = [_berry(CHERI, [40, 0, 0, 0, 0, 30]), _berry(CHERI, [40, 0, 0, 0, 0, 30])]
	assert_eq(Gen3BerryBlender.block(twins, 9000, _dice(0)), [12, 0, 0, 2, 2, 2, 28], "Two alike are black, with three flavors drawn.")


func test_the_opponents_leave_the_players_berry_out() -> void:
	assert_eq(Gen3BerryBlender.opponents_berries(_berry(CHERI, []), 4), [137, 136, 135] as Array[int])
	assert_eq(Gen3BerryBlender.opponents_berries(_berry(LEPPA, []), 3), [133, 135] as Array[int])
	assert_eq(Gen3BerryBlender.opponents_berries(_berry(Gen3BerryBlender.ENIGMA, [5, 0, 5, 5, 5, 0]), 2), [134] as Array[int], "The Enigma Berry goes by its faintest flavor.")
	assert_eq(Gen3BerryBlender.opponents_berries(_berry(CHESTO, []), 2, true), [PAMTRE] as Array[int])
	assert_eq(Gen3BerryBlender.opponents_berries(_berry(PAMTRE, []), 2, true), [159] as Array[int], "The Master has another when it is his own.")


func test_a_hit_is_graded_by_where_the_arrow_is() -> void:
	var rules: Gen3BerryBlender = _rules(4)
	for row: Array in [[-1, MISS], [0, GOOD], [19, GOOD], [20, BEST], [27, BEST], [28, GOOD], [47, GOOD], [48, MISS]]:
		_point(rules, 0, row[0])
		rules.arrow += rules.speed
		assert_eq(rules.grade(0), row[1], str(row[0]))


func test_hits_change_the_speed_and_fill_the_bar() -> void:
	var rules: Gen3BerryBlender = _rules(4)
	_point(rules, 0, 20)
	rules.play(true)
	assert_eq([rules.speed, rules.progress, rules.shown, rules.rpm(), rules.scores[0]], [128 + 384 / 4, 224 / 55, 2, 360000 * 224 / 65536, [1, 0, 0]])
	_point(rules, 0, 5)
	rules.play(true)
	assert_eq([rules.speed, rules.progress, rules.scores[0]], [224 + 256 / 4, 4 + 288 / 70, [1, 1, 0]])
	_point(rules, 0, 60)
	rules.play(true)
	assert_eq([rules.speed, rules.max_rpm, rules.scores[0]], [288 - 256 / 4, 360000 * 288 / 65536, [1, 1, 1]])
	rules.speed = 130
	rules.play(true)
	assert_eq(rules.speed, Gen3BerryBlender.SLOWEST)


func test_a_perfect_hit_at_full_speed_shakes_the_machine() -> void:
	var rules: Gen3BerryBlender = _rules(4, 50)
	rules.speed = 2000
	_point(rules, 0, 24)
	rules.play(true)
	assert_eq(rules.speed, 2000 + 128 / 4)
	assert_eq(rules.shake, Vector2i.ONE * (32750 % 10 - 5 + 1), "A tenth of the speed less ten, and a pixel back.")
	rules.play(false)
	assert_eq(rules.shake, Vector2i.ONE * -3)


func test_the_arrow_loses_speed_every_sixth_frame() -> void:
	var rules: Gen3BerryBlender = _rules(2)
	rules.speed = 200
	rules.arrow = 0x4000
	for frame: int in 12:
		rules.play(false)
	assert_eq(rules.speed, 198)


func test_an_opponent_has_one_go_at_each_pass_and_misses_late() -> void:
	var slow: Gen3BerryBlender = _rules(2, 100)
	_point(slow, 1, 20)
	slow.play(false)
	assert_eq(slow.scores[1], [0, 0, 0], "What it does counts in the next frame.")
	for frame: int in 4:
		slow.play(false)
	assert_eq(slow.scores[1], [0, 1, 0], "The first opponent is never perfect at a low speed.")
	var fast: Gen3BerryBlender = _rules(2, 5)
	fast.speed = 1000
	_point(fast, 1, 20)
	for frame: int in 6:
		fast.play(false)
	assert_eq(fast.scores[1], [0, 0, 0])
	fast.play(false)
	assert_eq(fast.scores[1], [0, 0, 1])


func test_the_ranking_counts_perfect_hits_first() -> void:
	var rules: Gen3BerryBlender = _rules(4)
	rules.scores = [[1, 9, 0], [2, 0, 5], [1, 9, 3], [2, 0, 5]]
	assert_eq(rules.ranking(), [1, 3, 0, 2] as Array[int])


func test_rubys_music_follows_every_hit_and_emeralds_the_third_player_and_misses() -> void:
	for engine: StringName in [&"ruby", &"emerald"]:
		var rules: Gen3BerryBlender = _rules(4, 0, engine)
		rules.speed = 1750
		rules.sounds.clear()
		_point(rules, 0, 5)
		rules.play(true)
		var tempos: Array = rules.sounds.filter(func(row: Dictionary) -> bool: return row["kind"] == "tempo")
		assert_eq(tempos, [{"kind": "tempo", "scale": 306}] if engine == &"ruby" else [], String(engine))


func _cartridge(game: StringName) -> Gen3MenuFixture:
	var data := Gen3MenuFixture.cartridge(game)
	var runs: Dictionary = {"outer_map": _blank(0x800), "center_map": _blank(0x400), "center_palette": _blank(0x100)}
	for name: String in ["center_tiles", "outer_tiles", "outer_palette", "arrow_tiles", "arrow_palette", "misc_palette", "symbol_tiles", "particle_tiles", "countdown_tiles", "start_tiles", "berry_spin_0", "berry_spin_1"]:
		runs[name] = _blank(0x40)
	for name: String in WORDS:
		runs["text_" + name] = Gen3Text.encode(WORDS[name])
	data.sections[&"berry_blender"] = Gen3Assets.from_runs(runs)
	var rows: PackedByteArray = _blank(43 * Gen3BerryTagAssets.ROW_BYTES)
	for berry: int in 43:
		rows[berry * Gen3BerryTagAssets.ROW_BYTES] = Gen3Text.EOS
		rows[berry * Gen3BerryTagAssets.ROW_BYTES + Gen3BerryTagAssets.FLAVORS_AT + berry % 5] = 10
	var tags: Dictionary = {"berries": rows}
	for berry: int in 43:
		tags["picture_%d" % berry] = _blank(36 * 32)
		tags["colors_%d" % berry] = _blank(0x20)
	data.sections[&"berry_tag"] = Gen3Assets.from_runs(tags)
	var names: Dictionary = {}
	for color: int in Gen3PokeblockAssets.COLORS:
		names["name_%d" % color] = Gen3Text.encode("BLOCK")
	data.sections[&"pokeblock"] = Gen3Assets.from_runs(names)
	return data


func _blank(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	return out


func _until(screen: Gen3BerryBlenderScreen, reached: Callable) -> void: # Presses A now and then until something is so, and leaves the blending to the others.
	for turn: int in 1500:
		if reached.call():
			return
		if screen.rules != null and screen.rules.speed > 0:
			Gen3MenuFixture.settle(screen, 10)
		else:
			Gen3MenuFixture.step(screen, PokeButton.A, 9)
	fail_test("It never came.")


func test_a_game_makes_a_block_and_may_start_again() -> void:
	for game: StringName in HOENN:
		var data: Gen3MenuFixture = _cartridge(game)
		var events: Gen3EventData = Gen3MenuFixture.events_for(data)
		events.bag.add(CHESTO, 2)
		var screen := Gen3BerryBlenderScreen.new(data, events, {"opponents": 3})
		for turn: int in 2:
			_until(screen, func() -> bool: return screen.rules != null)
			assert_eq(screen.berries.map(func(berry: Dictionary) -> int: return berry["item"]), [CHESTO, CHERI, 137, 136])
			_until(screen, func() -> bool: return events.pokeblocks.size() == turn + 1)
			assert_true(Gen3Canvas.SIZE == screen.picture().get_size())
			var speed: int = screen.rules.max_rpm
			assert_eq(events.bag.has(CHESTO, 1), turn == 0)
			if turn == 0:
				_until(screen, func() -> bool: return screen.rules == null)
			else:
				_until(screen, func() -> bool: return screen.finished)
			assert_gte(events.blender_records[2], speed)
		assert_eq([events.blender_records[0], int(events.stats[Gen3BerryBlenderScreen.STAT_POKEBLOCKS])], [0, 2])


func test_the_blend_master_only_waits_in_emerald_until_he_leaves() -> void:
	for row: Array in [[RomRegistry.EMERALD, false, "MASTER"], [RomRegistry.EMERALD, true, "MISTER"], [RomRegistry.RUBY, false, "MISTER"]]:
		var data: Gen3MenuFixture = _cartridge(row[0])
		var events: Gen3EventData = Gen3MenuFixture.events_for(data)
		if row[1]:
			events.flag_set(FLAG_MASTER_AWAY)
		assert_eq(Gen3BerryBlenderScreen.new(data, events, {"opponents": 1}).player_name(1), row[2])


func test_the_bag_gives_the_blender_a_berry_or_stays() -> void:
	for game: StringName in HOENN:
		var data: Gen3MenuFixture = _cartridge(game)
		var events: Gen3EventData = Gen3MenuFixture.events_for(data)
		events.bag.add(CHERI, 1)
		events.bag.add(CHESTO, 1)
		var bag := Gen3BagScreen.new(data, events, {"mode": "blender"})
		Gen3MenuFixture.settle(bag)
		for button: int in [PokeButton.B, PokeButton.RIGHT, PokeButton.DOWN]:
			Gen3MenuFixture.step(bag, button)
		assert_eq([bag.finished, bag.item(), bag.row_count()], [false, CHESTO, 3 if game == RomRegistry.EMERALD else 2])
		Gen3MenuFixture.step(bag, PokeButton.A)
		Gen3MenuFixture.step(bag, PokeButton.A)
		assert_eq(bag.result, {"action": "chosen", "item": CHESTO, "quantity": 1}, "CONFIRM is under the cursor.")
