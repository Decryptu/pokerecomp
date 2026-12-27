extends GutTest
## Generation 5's letters: the same bytes as Generation 4's but for Unicode names and a word for a stamp.


func _letter() -> Gen5Mail:
	var out := Gen5Mail.new(&"black2")
	out.type = 7
	out.writer = "Hilda"
	out.gender = 1
	out.forms = 0x803
	out.sentences[0] = Gen5Sentence.new()
	out.sentences[0].kind = Gen5Sentence.List.LETTER
	out.sentences[0].line = 4
	out.sentences[0].words = [20, Gen5Sentence.PICTURE | 3] as Array[int]
	return out


func test_a_letter_comes_back_from_its_bytes() -> void:
	var back: Gen5Mail = Gen5Mail.open(_letter().kept())
	assert_eq(back.writer, "Hilda")
	assert_eq(back.gender, 1)
	assert_eq(back.item(), 144)
	assert_eq(back.sentences[0].words, [20, Gen5Sentence.PICTURE | 3])
	assert_true(back.sentences[1].empty())


func test_the_stamp_is_one_word() -> void:
	var stamp: Gen5Sentence = Gen5Mail.open(_letter().kept()).stamp()
	assert_eq(stamp.kind, Gen5Sentence.List.WORD)
	assert_eq(stamp.words[0], 0x803)


func test_names_are_unicode_words() -> void:
	var raw: PackedByteArray = _letter().bytes()
	assert_eq(raw.slice(Gen4Mail.NAME_AT, Gen4Mail.NAME_AT + 10).get_string_from_utf16(), "Hilda")
	assert_eq(raw.decode_u16(Gen4Mail.NAME_AT + 10), Gen5Text.EOS)
