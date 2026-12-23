extends GutTest


func _card(game: StringName, setup: Callable, records: Dictionary = {}) -> Gen3TrainerCard: # Three species: two regional and one of another region.
	var data := GameData.new()
	data.id = game
	data._species = [{"number": 1, "hoenn_number": 1}, {"number": 2, "hoenn_number": 200}, {"number": 3, "hoenn_number": 201}]
	var events := Gen3EventData.new(game)
	events.flag_set(Gen3TrainerCard.FLAGS[Gen3FieldInput.ENGINES[game]]["dex"])
	setup.call(events)
	return Gen3TrainerCard.new(data, events, records)


func test_ruby_counts_the_seen_and_the_others_the_caught() -> void:
	var fill := func(events: Gen3EventData) -> void:
		events.set_caught(1)
		events.set_seen(2)
	assert_eq(_card(RomRegistry.RUBY, fill).dex, 2)
	assert_eq(_card(RomRegistry.EMERALD, fill).dex, 1)


func test_each_feat_adds_a_star() -> void:
	var fill := func(events: Gen3EventData) -> void:
		events.stats = {1: 12 << 16 | 34 << 8 | 56, 10: 1}
		for national: int in [1, 2]:
			events.set_caught(national)
	assert_eq(_card(RomRegistry.EMERALD, fill).debut, Vector3i(12, 34, 56))
	assert_eq(_card(RomRegistry.EMERALD, fill).stars, 2, "the last regional species are not asked for")
	for best: int in [49, 50]:
		var tower := func(events: Gen3EventData) -> void:
			fill.call(events)
			events.frontier["best"] = best
		assert_eq(_card(RomRegistry.RUBY, tower).stars, 2 + int(best == 50))
	var symbols := func(events: Gen3EventData) -> void:
		for index: int in 14:
			events.flag_set(0x8C4 + index)
	assert_eq(_card(RomRegistry.EMERALD, symbols).stars, 1)
	assert_eq(_card(RomRegistry.FIRERED, symbols, {"berries_picked": 200, "jumps_in_row": 200}).stars, 1)


func test_a_debut_time_needs_the_hall_of_fame() -> void:
	assert_eq(_card(RomRegistry.RUBY, func(events: Gen3EventData) -> void: events.stats = {1: 1 << 16}).debut, Vector3i.ZERO)


func test_the_flip_starts_flat_and_leans_away_as_it_closes() -> void:
	assert_eq(Array(Gen3TrainerCardScreen.rows(0, false)), range(160))
	assert_eq(Array(Gen3TrainerCardScreen.rows(0, true)), range(160))
	var closing: PackedInt32Array = Gen3TrainerCardScreen.rows(40, false)
	var opening: PackedInt32Array = Gen3TrainerCardScreen.rows(40, true)
	assert_eq([closing[0], opening[0], opening.size()], [0, 0, 80])
	assert_gt(closing[79], 160, "past the card's bottom")
	assert_between(opening[79], 150, 160)
