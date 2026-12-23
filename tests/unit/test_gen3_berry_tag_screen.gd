extends GutTest

const ENGINES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const ROLL: int = 20


func _open(game: StringName, berries: Array, item: int) -> Gen3BerryTagScreen:
	var data := Gen3MenuFixture.cartridge(game)
	var events: Gen3EventData = Gen3MenuFixture.events_for(data)
	for berry: int in berries:
		events.bag.add(berry, 1)
	var screen := Gen3BerryTagScreen.new(data, events, {"item": item})
	Gen3MenuFixture.settle(screen)
	return screen


func test_the_other_berries_scroll_by_and_the_bag_follows() -> void:
	for game: StringName in ENGINES:
		var screen: Gen3BerryTagScreen = _open(game, [133, 140, 150], 140)
		Gen3MenuFixture.step(screen, PokeButton.DOWN, ROLL)
		assert_eq(screen.parts.values(), [150, 150, 150, 150, 150])
		Gen3MenuFixture.step(screen, PokeButton.DOWN, ROLL)
		assert_eq(screen.item(), 150)
		Gen3MenuFixture.step(screen, PokeButton.UP, ROLL)
		Gen3MenuFixture.step(screen, PokeButton.UP, ROLL)
		Gen3MenuFixture.step(screen, PokeButton.B)
		assert_eq(screen.result, {"item": 133})
		assert_eq(screen.events.bag.places[screen.engine][&"berries"], Vector2i.ZERO)


func test_no_button_answers_while_the_sheet_rolls() -> void:
	var screen: Gen3BerryTagScreen = _open(RomRegistry.EMERALD, [133, 140], 133)
	Gen3MenuFixture.step(screen, PokeButton.DOWN, 6)
	assert_eq([screen.parts[&"name"], screen.parts[&"lines"]], [140, 133])
	Gen3MenuFixture.step(screen, PokeButton.B)
	assert_false(screen.finished)


func test_sizes_are_told_in_inches() -> void:
	var screen: Gen3BerryTagScreen = _open(RomRegistry.RUBY, [133], 133)
	assert_eq([screen.measure(20), screen.measure(35), screen.measure(50)], ["0.8", "1.4", "2.0"])
