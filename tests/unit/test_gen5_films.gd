extends GutTest
## The studios' films: how they are listed, kept and played again, without a cartridge.


func test_films_are_listed_by_series() -> void:
	assert_eq([0, 6, 7, 17, 18, 27, 28, 38, 39, 40].map(Gen5FilmListPage.series), [0, 0, 1, 1, 2, 2, 3, 3, 0, 0])


func test_a_gross_is_told_in_tenths() -> void:
	var texts := PackedStringArray()
	texts.resize(Gen5FilmListPage.Text.BILLIONS + 1)
	texts[Gen5FilmListPage.Text.BILLIONS] = "{STRVAR_1 2,3,0}.{STRVAR_1 0,4,0}"
	assert_eq([1204, 7, -13].map(func(score: int) -> String: return Gen5FilmTitlePage.gross(texts, score)), ["120.4", "0.7", "-1.3"])


func test_a_record_is_new_until_it_is_looked_at() -> void:
	var state := Gen5State.new(RomRegistry.BLACK2)
	var studio := Gen5Studio.new(Gen4Files.from_members({}), state)
	studio._keep_best(3, {"score": -5, "cast": []})
	assert_false(studio.record.best.has("3"), "Less than nothing is no record.")
	studio._keep_best(3, {"score": 5, "cast": []})
	assert_eq([studio.best(3).score, studio.best(3).known, studio.best(3).new], [5, false, false])
	studio.look_at([3, 4])
	assert_true(studio.best(3).known and studio.best(4).known)
	studio._keep_best(3, {"score": 9, "cast": []})
	assert_true(studio.best(3).new)
	studio.look_at([3])
	assert_eq([studio.best(3).score, studio.best(3).new], [9, false])


func test_a_cut_in_slides_and_brakes() -> void:
	assert_eq([1, 2, 4].map(func(tick: int) -> Vector2i: return Gen5FilmCutIn.steady(Vector2i(256, 0), 4, tick)), [Vector2i(64, 0), Vector2i(128, 0), Vector2i(256, 0)])
	var steps: Array = range(1, 8).map(func(tick: int) -> int: return Gen5FilmCutIn.braked(Vector2i(256, 0), 8, tick).x)
	for index: int in range(1, steps.size() - 1):
		assert_true(steps[index + 1] - steps[index] <= steps[index] - steps[index - 1] + 1, "Slower and slower.")


func test_a_reel_gives_back_what_was_chosen() -> void:
	var fight := PackedByteArray([0x11 | Gen5FilmReel.SEVERAL << 4, 1, 0, 0, 0, 0])
	fight.encode_u32(2, Gen5FilmReel.FIGHT | 85 << 7)
	assert_eq(Gen5FilmReel.answers(fight, [33, 85]), [{"action": "fight"}, {"slot": 1}])


func test_an_audience_has_a_seat_each() -> void:
	var taken: int = Gen5Audience.draw(7)
	assert_eq(range(Gen5Audience.SEATS).filter(func(seat: int) -> bool: return taken >> seat & 1 == 1).size(), 7)
