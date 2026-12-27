extends GutTest

## What Unova's Pokédex remembers of those that were met.

const VICTINI: int = 1
const TYNAMO: int = 2
const UNOWN: int = 201


class Deck: # A species that has no gender, and then one with as many of either.
	extends Gen4Files

	func _init() -> void:
		pass

	func member(_archive: StringName, number: int = 0) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(76)
		out[Gen5Dex.RATIO_AT] = 127 if number == TYNAMO else 255
		return out


func _dex(game: StringName = &"black") -> Gen5Dex:
	return Gen5Dex.new(Deck.new(), Gen5State.new(game))


func test_the_first_one_met_stands_for_its_species() -> void:
	var dex: Gen5Dex = _dex()
	dex.meet({"species": TYNAMO, "personality": 3, "shiny": true})
	dex.meet({"species": TYNAMO, "personality": 200, "shiny": false})
	var shown: Dictionary = dex.shown(TYNAMO)
	assert_eq([shown.gender, shown.shiny], [Gen4Mon.GENDER_FEMALE, true])
	assert_true(dex.has_met(TYNAMO, Gen5Dex.Kind.MALE, 0) and dex.has_met(TYNAMO, Gen5Dex.Kind.SHINY_FEMALE, 0))
	assert_false(dex.has_met(TYNAMO, Gen5Dex.Kind.FEMALE, 0) or dex.has(TYNAMO, true))


func test_forms_are_told_apart_and_those_of_battle_come_together() -> void:
	var dex: Gen5Dex = _dex()
	dex.take({"species": UNOWN, "personality": 0, "form": 4, "shiny": false, "language": 7})
	dex.meet({"species": Gen5Dex.CHANGING[0], "personality": 0, "form": 0, "shiny": false})
	assert_eq(range(6).filter(func(form: int) -> bool: return dex.has_met(UNOWN, Gen5Dex.Kind.MALE, form)), [4])
	assert_true(range(4).all(func(form: int) -> bool: return dex.has_met(Gen5Dex.CHANGING[0], Gen5Dex.Kind.MALE, form)))
	assert_true(dex.has_language(UNOWN, 7) and not dex.has_language(UNOWN, 2))
	assert_eq(int(dex.shown(UNOWN).gender), Gen4Mon.GENDERLESS)


func test_an_egg_and_what_a_script_names_leave_little() -> void:
	var dex: Gen5Dex = _dex(&"black2")
	dex.take({"species": VICTINI, "egg": true})
	assert_false(dex.has(VICTINI, false))
	dex.see(TYNAMO)
	assert_eq(int(dex.shown(TYNAMO).gender), Gen4Mon.GENDER_MALE)
	assert_eq([dex.forms(646), _dex().forms(646)], [3, 1])
