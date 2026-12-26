extends GutTest


func test_a_text_survives_the_way_to_codes_and_back() -> void:
	for text: String in ["Pokémon Lv.5!", "{STRVAR_1 3,0,0} used\n{COLOR 1}Cut{COLOR 0}!\rNext\fpage", "It’s 100% ♂…"]:
		assert_eq(Gen4Text.decode(Gen4Text.encode(text)), text)


func _scramble(bytes: PackedByteArray, order: Array, key: int, times: int, plus: int) -> void: # Word by word, as the consoles do.
	for at: int in order:
		bytes.encode_u16(at, bytes.decode_u16(at) ^ key & 0xFFFF)
		key = key * times + plus & 0xFFFFFFFF


func test_the_import_unscrambles_a_bank_of_texts() -> void:
	var texts: PackedStringArray = ["AB", "", "Pokémon"]
	var bank := PackedByteArray()
	bank.resize(4 + texts.size() * 8)
	bank.encode_u16(0, texts.size())
	bank.encode_u16(2, 0x1234)
	for index: int in texts.size():
		var words: PackedByteArray = Gen4Text.encode(texts[index])
		var key: int = 0x1234 * 0x2FD * (index + 1) & 0xFFFF
		bank.encode_u32(4 + index * 8, bank.size() ^ (key | key << 16))
		bank.encode_u32(8 + index * 8, words.size() / 2 ^ (key | key << 16))
		_scramble(words, range(0, words.size(), 2), 0x91BD3 * (index + 1), 1, 0x493D)
		bank.append_array(words)
	assert_eq(Gen4Text.bank(Gen4Keystream.undone(&"diamond", &"msg", [bank] as Array[PackedByteArray])[0]), texts)


func test_the_import_unscrambles_a_picture_from_either_end() -> void:
	for backwards: bool in [false, true]:
		var plain := PackedByteArray()
		plain.resize(Gen4Pics.PIXELS / 2)
		for at: int in plain.size():
			plain[at] = at * 7 & 0xFF
		plain.encode_u16(plain.size() - 2 if backwards else 0, 0) # The word the keys begin at is one with the first key.
		var order: Array = range(0, plain.size(), 2)
		if backwards:
			order.reverse()
		var picture: PackedByteArray = plain.duplicate()
		_scramble(picture, order, 0xBEEF, 0x41C64E6D, 0x6073)
		var head: PackedByteArray = "RGCN".to_ascii_buffer()
		head.resize(Gen4Keystream.PICTURE_AT)
		assert_eq(Gen4Keystream.of_pictures().picture(head + picture, backwards), head + plain, "Backwards: %s" % backwards)


func test_slots_fill_a_template_and_a_list_drops_its_codes() -> void:
	var text: String = Gen4Text.filled("{STRVAR_1 3,1,0} got\nthe {STRVAR_1 8,0,0}!", {0: "Potion", 1: "Dawn"})
	assert_eq(text, "Dawn got\nthe Potion!")
	assert_eq(Gen4Text.plain("{COLOR 2}Dawn\ngot{PAUSE 3} it"), "Dawn got it")


func test_an_items_name_with_its_article_and_its_plural_are_banks_of_their_own() -> void: # `BufferItemName`, `BufferItemNameWithIndefArticle` and `BufferItemNamePlural`. Diamond has a bank in capitals between the first two.
	for id: StringName in [RomRegistry.DIAMOND, RomRegistry.PEARL]:
		assert_eq([&"item_names", &"item_names_with_articles", &"item_names_plural"].map(func(name: StringName) -> int: return Gen4Records.bank_number(id, name)), [344, 346, 347])
