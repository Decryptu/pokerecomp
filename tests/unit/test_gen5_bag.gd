extends GutTest


func test_machines_are_numbered_past_the_hidden_ones() -> void:
	assert_eq([Gen5Bag.machine(328), Gen5Bag.machine(420), Gen5Bag.machine(618)], [1, 93, 99])
	assert_eq([Gen5Bag.machine_label(419), Gen5Bag.machine_label(425), Gen5Bag.machine_label(620)], [92, 6, 95])


func test_names_sort_by_letters_alone() -> void:
	var names: Array = ["X Sp. Def", "X Speed", "Poké Ball", "Pokémon Box"]
	assert_eq(names.map(Gen5Bag.letters_of), ["xspdef", "xspeed", "pokeball", "pokemonbox"])


func test_moving_items_leaves_what_is_set_aside() -> void:
	var state := Gen5State.new(&"black2")
	Gen4Bag.contents(state, 0).assign([[1, 1], [2, 5], [3, 1]])
	state.extra[Gen5Bag.SET_ASIDE] = [2]
	Gen5Bag.arrange(state, 0, [[3, 1], [1, 1]])
	assert_eq(Gen4Bag.contents(state, 0), [[3, 1], [1, 1], [2, 5]])


func test_shortcuts_keep_their_place() -> void:
	var state := Gen5State.new(&"white2")
	for kind: Gen5Shortcuts.Kind in [Gen5Shortcuts.Kind.PARTY, Gen5Shortcuts.Kind.FUSING_SPLICERS, Gen5Shortcuts.Kind.ITEMS]:
		Gen5Shortcuts.put(state, kind, true)
	Gen5Shortcuts.swap_splicers(state)
	Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.PARTY, true)
	assert_eq(Gen5Shortcuts.listed(state), [Gen5Shortcuts.Kind.PARTY, Gen5Shortcuts.Kind.PARTING_SPLICERS, Gen5Shortcuts.Kind.ITEMS] as Array[int])
	Gen5Shortcuts.move(state, 2, 0)
	Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.PARTY, false)
	assert_eq(Gen5Shortcuts.listed(state), [Gen5Shortcuts.Kind.ITEMS, Gen5Shortcuts.Kind.PARTING_SPLICERS] as Array[int])
