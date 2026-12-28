extends GutTest
## The lists that Unova's phrases take their words from.


func test_words_written_alike_are_listed_once() -> void:
	var table := PackedByteArray()
	for number: int in [5, Gen5WordLists.SAME, 2, 9, 11, 7, Gen5WordLists.END, 3]:
		table.append_array([number & 0xFF, number >> 8])
	assert_eq(Gen5WordLists._read(table, 0), [PackedInt32Array([5]), PackedInt32Array([9, 11]), PackedInt32Array([7])] as Array[PackedInt32Array])


func test_only_letters_count_when_a_word_is_looked_up() -> void:
	assert_eq(Gen5WordLists._plain("Let's go"), "LETSGO")
	assert_eq(Gen5WordLists._plain("X-SCISSOR"), "XSCISSOR")
	assert_eq(Gen5WordLists._plain("POKé TRANSFER"), "POKETRANSFER")


func test_a_phrase_begins_as_in_a_new_game_and_keeps_its_words() -> void:
	var state := Gen5State.new()
	state.extra[Gen5Sentence.KEPT] = {"0": {"kind": 3.0, "line": 7.0, "words": [12.0, 65535.0]}}
	var said: Gen5Sentence = Gen5Sentence.kept(null, state, "0")
	assert_eq(said.row(), {"kind": 3, "line": 7, "words": [12, 0xFFFF] as Array[int]})
