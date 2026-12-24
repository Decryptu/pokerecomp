extends GutTest

class RentalCartridge extends Gen3MenuFixture:
	func _runs_of(section: StringName) -> Dictionary:
		return {"text_palette": _blank(0x20), "button_palette": _blank(0x20)} if section == &"rental" else super(section)


func _open(page: GDScript, options: Dictionary) -> Gen3RentalScreen:
	var data := RentalCartridge.new()
	data.id = RomRegistry.EMERALD
	data.generation = RomRegistry.GEN3
	var out: Gen3RentalScreen = page.new(data, Gen3MenuFixture.events_for(data), options)
	Gen3MenuFixture.settle(out)
	return out


static func _mons(species: Array) -> Array:
	return species.map(func(number: int) -> Dictionary: return Gen3MenuFixture.mon("MON", {"species": number}))


func _press(screen: Gen3Screen, buttons: Array) -> void:
	for button: int in buttons:
		Gen3MenuFixture.step(screen, button, 120)


func test_three_are_rented_in_the_order_they_were_picked() -> void:
	var screen: Gen3RentalSelectScreen = _open(Gen3RentalSelectScreen, {"mons": _mons([1, 2, 3, 4, 5, 6])})
	var rent: Array = [PokeButton.A, PokeButton.DOWN, PokeButton.A]
	_press(screen, [PokeButton.LEFT] + rent + [PokeButton.RIGHT] + rent + [PokeButton.RIGHT, PokeButton.RIGHT] + rent)
	assert_eq([screen.info, screen.finished], ["all_three", false])
	_press(screen, [PokeButton.A])
	assert_eq([screen.finished, screen.result], [true, {"chosen": [5, 0, 2]}])


func test_a_refused_team_loses_its_last_pick() -> void:
	var screen: Gen3RentalSelectScreen = _open(Gen3RentalSelectScreen, {"mons": _mons([1, 2, 3, 4, 5, 6])})
	var rent: Array = [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.RIGHT]
	_press(screen, rent + rent + rent.slice(0, 3) + [PokeButton.B])
	assert_eq([screen.chosen, screen.info], [[0, 1] as Array[int], "third"])


func test_the_same_species_is_not_rented_twice() -> void:
	var screen: Gen3RentalSelectScreen = _open(Gen3RentalSelectScreen, {"mons": _mons([1, 1, 3, 4, 5, 6])})
	var rent: Array = [PokeButton.A, PokeButton.DOWN, PokeButton.A]
	_press(screen, rent + [PokeButton.RIGHT] + rent)
	assert_eq([screen.chosen, screen.info], [[0] as Array[int], "same"])
	_press(screen, [PokeButton.A])
	assert_eq(screen.info, "second")


func _swapping(own: Array, foes: Array) -> Gen3RentalSwapScreen:
	return _open(Gen3RentalSwapScreen, {"party": _mons(own), "foes": _mons(foes)})


func test_one_is_swapped_for_one() -> void:
	var screen: Gen3RentalSwapScreen = _swapping([1, 2, 3], [4, 5, 6])
	_press(screen, [PokeButton.RIGHT, PokeButton.A, PokeButton.DOWN, PokeButton.A])
	Gen3MenuFixture.settle(screen, 300)
	assert_eq([screen.side, screen.info], [1, "take"])
	_press(screen, [PokeButton.LEFT, PokeButton.LEFT, PokeButton.LEFT, PokeButton.A, PokeButton.A])
	assert_eq([screen.finished, screen.result], [true, {"given": 1, "taken": 2}])


func test_a_species_kept_in_the_team_cannot_be_taken() -> void:
	var screen: Gen3RentalSwapScreen = _swapping([1, 2, 3], [1, 2, 6])
	_press(screen, [PokeButton.A, PokeButton.DOWN, PokeButton.A])
	Gen3MenuFixture.settle(screen, 300)
	_press(screen, [PokeButton.RIGHT, PokeButton.A])
	assert_eq([screen.info, screen.finished], ["already", false])
	_press(screen, [PokeButton.A, PokeButton.LEFT, PokeButton.A, PokeButton.A])
	assert_eq([screen.finished, screen.result], [true, {"given": 0, "taken": 0}])


func test_quitting_keeps_the_team() -> void:
	var screen: Gen3RentalSwapScreen = _swapping([1, 2, 3], [4, 5, 6])
	_press(screen, [PokeButton.B, PokeButton.B])
	assert_false(screen.finished)
	_press(screen, [PokeButton.UP, PokeButton.A, PokeButton.A])
	assert_eq([screen.finished, screen.result], [true, {}])
