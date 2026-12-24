extends GutTest

const SIZES: Dictionary = {"palette": 0x40, "tiles": 0x20, "map": 0x1000}


func _open(game: StringName, caught: Array = []) -> Gen3DiplomaScreen:
	var data: Gen3MenuFixture = Gen3MenuFixture.cartridge(game)
	var runs: Dictionary = {}
	for name: String in SIZES:
		runs[name] = PackedByteArray()
		runs[name].resize(SIZES[name])
	data.sections[&"diploma"] = Gen3Assets.from_runs(runs)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	for number: int in caught:
		events.dex_caught[number] = true
	var screen := Gen3DiplomaScreen.new(data, events)
	Gen3MenuFixture.settle(screen, 30)
	return screen


func test_the_national_paper_takes_everyone_but_the_mythical_ones() -> void:
	assert_false(_open(RomRegistry.EMERALD, range(1, 203)).national)
	assert_true(_open(RomRegistry.EMERALD, range(1, 387).filter(func(number: int) -> bool: return not number in [151, 249, 250, 251, 385, 386])).national)


func test_firered_plays_its_fanfare_out_before_a_closes_the_paper() -> void:
	var screen: Gen3DiplomaScreen = _open(RomRegistry.FIRERED)
	assert_eq(screen.take_sounds().map(func(row: Dictionary) -> String: return row["kind"]), ["fanfare"])
	Gen3MenuFixture.step(screen, PokeButton.A)
	assert_false(screen.finished)
	Gen3MenuFixture.settle(screen, Gen3DiplomaScreen.FANFARE_FRAMES)
	Gen3MenuFixture.step(screen, PokeButton.B)
	assert_false(screen.finished, "B does nothing there.")
	Gen3MenuFixture.step(screen, PokeButton.A)
	assert_true(screen.finished)


func test_b_closes_hoenns_at_once() -> void:
	var screen: Gen3DiplomaScreen = _open(RomRegistry.RUBY)
	Gen3MenuFixture.step(screen, PokeButton.B)
	assert_true(screen.finished)
