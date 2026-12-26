extends GutTest


func test_a_text_survives_the_way_to_codes_and_back() -> void:
	for text: String in ["Pokémon Lv.5!", "{STRVAR_1 3,0,0} used\n{COLOR 1}Cut{COLOR 0}!\rNext\fpage", "It’s 100% ♂…"]:
		assert_eq(Gen4Text.decode(Gen4Text.encode(text)), text)


func test_a_bank_row_is_read_through_its_own_key() -> void:
	var words: PackedByteArray = Gen4Text.encode("AB")
	var key: int = Gen4Text.KEY_START & 0xFFFF
	for at: int in range(0, words.size(), 2):
		words.encode_u16(at, words.decode_u16(at) ^ key)
		key = key + Gen4Text.KEY_STEP & 0xFFFF
	var seed_value: int = 0x1234
	var row_key: int = seed_value * Gen4Text.ROW_KEY & 0xFFFF
	row_key |= row_key << 16
	var bank := PackedByteArray()
	bank.resize(12)
	bank.encode_u16(0, 1)
	bank.encode_u16(2, seed_value)
	bank.encode_u32(4, 12 ^ row_key)
	bank.encode_u32(8, 3 ^ row_key)
	assert_eq(Gen4Text.bank(bank + words), PackedStringArray(["AB"]))


func test_slots_fill_a_template_and_a_list_drops_its_codes() -> void:
	var text: String = Gen4Text.filled("{STRVAR_1 3,1,0} got\nthe {STRVAR_1 8,0,0}!", {0: "Potion", 1: "Dawn"})
	assert_eq(text, "Dawn got\nthe Potion!")
	assert_eq(Gen4Text.plain("{COLOR 2}Dawn\ngot{PAUSE 3} it"), "Dawn got it")


func test_an_items_name_with_its_article_and_its_plural_are_banks_of_their_own() -> void: # `BufferItemName`, `BufferItemNameWithIndefArticle` and `BufferItemNamePlural`. Diamond has a bank in capitals between the first two.
	for id: StringName in [RomRegistry.DIAMOND, RomRegistry.PEARL]:
		assert_eq([&"item_names", &"item_names_with_articles", &"item_names_plural"].map(func(name: StringName) -> int: return Gen4Records.bank_number(id, name)), [344, 346, 347])
