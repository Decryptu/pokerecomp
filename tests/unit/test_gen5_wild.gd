extends Gen5FieldTest
## How each pair of Unova's games makes a wild Pokémon.

const FISH: int = 1
const OWN_ABILITY: int = 69
const FIRST_ABILITY: int = 120


class Lake:
	extends Gen5FieldTest.Cartridge

	func species(number: int) -> Dictionary: ## The only one has a second form, whose record is the next.
		return Gen5Records.personal(Lake.row(FIRST_ABILITY)).merged({"name": "FISH", "learnset": [{"level": 1, "move": 1}]}) if number == FISH else {}

	static func row(ability: int) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(56)
		out.fill(50)
		out.encode_u32(12, 0)
		out.encode_u16(16, 0)
		out[21] = 0
		out[24] = ability
		out[25] = ability
		out.encode_u16(28, FISH + 1)
		out[32] = 2
		return out


func _wild(id: StringName) -> Gen5Wild:
	var game := Lake.new()
	game.id = id
	game.generation = RomRegistry.GEN5
	game.members = cartridge(id, [[["end"]]]).members
	var growth := PackedInt32Array()
	growth.resize(101)
	game.members.merge({&"personal": [Lake.row(0), Lake.row(0), Lake.row(OWN_ABILITY)], &"growtbl": [growth.to_byte_array()]})
	return Gen5Wild.new(field(game), PackedByteArray(), Gen5Wild.Kind.SURF, true)


func test_a_wild_form_has_its_first_form_s_ability_in_black_and_white() -> void:
	for row: Array in [[RomRegistry.BLACK, FIRST_ABILITY], [RomRegistry.WHITE2, OWN_ABILITY]]:
		var mon: Dictionary = _wild(row[0]).create(FISH, 20, 1)
		assert_eq([mon.form, mon.ability], [1, row[1]], row[0])


func test_a_percent_goes_from_none_to_99_in_every_game() -> void:
	for id: StringName in [RomRegistry.BLACK, RomRegistry.WHITE2]:
		var wild: Gen5Wild = _wild(id)
		var seen: Dictionary[int, bool] = {}
		for turn: int in 4000:
			seen[wild.percent()] = true
		assert_eq([seen.size(), seen.keys().min(), seen.keys().max()], [100, 0, 99], id)
