extends Gen4BattleTest

const GRASS_MAIL: int = 137
const POTION: int = 17
const ROTOM: int = 479
const WIN: int = Gen4Sentence.Kind.WIN
const LISTS: int = 0x2000 # An address, of what is first in the table of words.
const BLANKS: Array[String] = ["No blanks", "Say {STRVAR_1 1,0,0}!", "{STRVAR_1 1,0,0} or {STRVAR_1 1,1,0}?"] # Of the first lines of every bank.


class Office:
	extends Cartridge

	func gen4_text(bank: int) -> PackedStringArray:
		var out := PackedStringArray()
		var sentences: bool = Gen4Sentence.BANKS[Gen4Layout.family(id)].has(bank)
		for entry: int in 80:
			out.append(BLANKS[entry] if sentences and entry < BLANKS.size() else "%d:%d" % [bank, entry])
		return out

	func item(number: int) -> Dictionary:
		return {"name": "ITEM%d" % number, "pocket": Gen4Bag.Pocket.MAIL if Gen4Mail.is_mail(number) else Gen4Bag.Pocket.ITEMS, "hold_effect": 0}


class Asked: # In place of the party page: what it was told.
	extends Gen4Page

	var how: Dictionary

	func _init(game_data: GameData, told: Dictionary) -> void:
		super(game_data)
		how = told


class Sinnoh:
	extends Gen4MailboxFlow

	func _party(how: Dictionary) -> Gen4Page:
		return Asked.new(page.data, how)


class Johto:
	extends Gen4HeartGoldMailboxPage

	func _party(how: Dictionary) -> Gen4Page:
		return Asked.new(data, how)


class Desk: # The page the PC is on.
	extends Gen4Page

	var flow: Sinnoh

	func step(pad: Gen4Pad) -> void:
		flow.step(pad)


var _data: Office
var _state: Gen4State
var _pad: Gen4Pad


func before_each() -> void:
	_start(&"platinum")


func _start(id: StringName) -> void:
	_data = Office.new()
	_data.id = id
	_data.directory = "mail" # Fonts are kept by it.
	_data.members = {&"font": [_font(), _font(), _font(), _font(), _font()], &"table/easy_chat_words": [_words()], &"winframe": frames(), &"pmsi": _maps(12, 8), &"a/2/5/0": _maps(3, 1)}
	_state = Gen4State.new(id)
	_state.player_name = "ANNA"
	_state.gender = 1
	_state.trainer_id = 0x12345678
	_state.party.assign([fighter(), fighter({"species": ROTOM, "form": 2})])
	_pad = Gen4Pad.new()


func _font() -> PackedByteArray: # Every letter is clear and six pixels wide.
	var out := PackedByteArray()
	out.resize(16 + 0x200 * 17)
	out.encode_u32(0, 16)
	out.encode_u32(4, 16 + 0x200 * 16)
	out.encode_u32(8, 0x200)
	out[14] = 1
	out[15] = 1
	for index: int in 0x200:
		out[16 + 0x200 * 16 + index] = 6
	return out


static func _maps(first: int, count: int) -> Array: # An archive with nothing but maps of clear tiles from [param first] on.
	var map := PackedByteArray()
	map.resize(0x24 + 32 * 24 * 2)
	map.encode_u16(0x18, 256)
	map.encode_u16(0x1A, 192)
	map.encode_u32(0x20, 32 * 24 * 2)
	var out: Array = []
	for index: int in first + count:
		out.append(map if index >= first else PackedByteArray())
	return out


func _words() -> PackedByteArray: # Pokémon 3, 5 and 6, which begin with an A; the last two are written alike.
	var out := PackedByteArray()
	out.resize(Gen4Words.GROUPS_AT + Gen4Words.Group.size() * Gen4Words.GROUP_ROW)
	var lists: Array[int] = [Gen4Words.NONE, 3, Gen4Words.SAME, 2, 5, 6, Gen4Words.NONE, 3, 5, 6]
	for index: int in lists.size():
		out.encode_u16(index * 2, lists[index])
	for letter: int in Gen4Words.LETTERS:
		out.encode_u32(Gen4Words.LETTERS_AT + letter * 4, LISTS + (2 if letter == 0 else 0))
	for group: int in Gen4Words.Group.size():
		out.encode_u32(Gen4Words.GROUPS_AT + group * Gen4Words.GROUP_ROW + 4, LISTS + 14)
	out.encode_u32(Gen4Words.GROUPS_AT + 8, 3)
	return out


func _letter(writer: String = "BOB") -> Gen4Mail:
	var out: Gen4Mail = Gen4Mail.create(_data, _state, GRASS_MAIL + 3, 0)
	out.writer = writer
	out.sentences[1] = Gen4Sentence.create(WIN, 2, 1, 41)
	return out


func _fill(letters: int) -> void:
	for slot: int in letters:
		Gen4Mail.box(_state)[slot] = _letter("W%d" % slot).kept()


func _wait(page: Gen4Page, steps: int) -> void:
	for index: int in steps:
		page.advance(_pad.step([] as Array[int]))


func _press(page: Gen4Page, buttons: Array, after: int = 40) -> void: # Each of them, and then the time for what it starts.
	for button: int in buttons:
		page.advance(_pad.step([button] as Array[int], [button] as Array[int]))
		_wait(page, after)


func _tap(page: Gen4Page, at: Vector2i, after: int = 40) -> void:
	page.advance(_pad.step([] as Array[int], [] as Array[int], at))
	_wait(page, after)


func _shown(page: Gen4Page) -> Gen4Page:
	_let_go(page)
	_wait(page, 10)
	return page


func _let_go(page: Gen4Page) -> void:
	autofree(page.top)
	autofree(page.bottom)


func _answer(page: Gen4Page, answer: Dictionary) -> Gen4Page: # For the last page it opened, which is not shown.
	var row: Array = page.opened.pop_back()
	_let_go(row[0])
	(row[1] as Callable).call(answer)
	return row[0]


func _desk() -> Desk:
	var out := Desk.new(_data)
	out.flow = Sinnoh.new(out, _state, {})
	out.flow._open()
	return _shown(out) as Desk


# --- Letters ------------------------------------------------------------------------------------------------

func test_a_letter_is_the_same_out_of_its_bytes() -> void:
	var raw: PackedByteArray = _letter().bytes()
	assert_eq(raw.size(), Gen4Mail.SIZE)
	assert_eq(raw.decode_u32(0), 0x12345678)
	assert_eq(raw[7], 3)
	assert_eq(raw.decode_u16(Gen4Mail.LINES_AT + Gen4Sentence.SIZE), WIN)
	var again: Gen4Mail = Gen4Mail.from_bytes(raw)
	assert_eq(again.writer, "BOB")
	assert_eq(again.gender, 1)
	assert_true(again.sentences[1].same(_letter().sentences[1]))
	assert_true(again.sentences[0].empty())
	assert_eq(again.bytes(), raw)


func test_a_blank_letter_is_kept_as_nothing() -> void:
	var blank: PackedByteArray = Gen4Mail.new(&"platinum").bytes()
	assert_eq(Gen4Mail.keep(&"platinum", blank), "")
	assert_eq(Gen4Mail.raw_of(&"platinum", ""), blank)
	var kept: String = _letter().kept()
	assert_eq(Gen4Mail.keep(&"platinum", Gen4Mail.raw_of(&"platinum", kept)), kept)
	assert_false(Gen4Mail.read("").valid())


func test_a_new_letter_is_from_the_player_and_of_the_party() -> void:
	var letter: Gen4Mail = Gen4Mail.create(_data, _state, GRASS_MAIL + 11, 0)
	assert_eq(letter.writer, "ANNA")
	assert_eq(letter.item(), GRASS_MAIL + 11)
	assert_true(letter.empty())
	assert_eq(letter.icon_of(_data, 0).x, Gen4Pics.ICON_FIRST + 1)
	assert_eq(letter.icon_of(_data, 2).x, -1, "there are only two in the party")


func test_diamond_shows_the_first_form_where_the_others_show_its_own() -> void:
	var letter: Gen4Mail = Gen4Mail.create(_data, _state, GRASS_MAIL, 1)
	assert_eq(letter.icon_of(_data, 0).x, Gen4Pics.ICON_FIRST + Gen4Pics.icon_number(ROTOM, 2))
	_data.id = &"diamond"
	assert_eq(letter.icon_of(_data, 0).x, Gen4Pics.ICON_FIRST + ROTOM)


# --- Sentences ----------------------------------------------------------------------------------------------

func test_a_sentence_says_its_words() -> void:
	var words: Array = Gen4Words.BANKS[&"platinum"]
	assert_eq(Gen4Sentence.create(WIN, 0).text(_data), "No blanks")
	assert_eq(Gen4Sentence.create(WIN, 1, 3).text(_data), "Say %d:3!" % words[0])
	assert_eq(Gen4Sentence.create(WIN, 2, 3, 81).text(_data), "%d:3 or %d:1?" % [words[0], words[1]], "each bank goes on where the one before it ends")
	assert_eq(Gen4Sentence.new().text(_data), "")


func test_a_sentence_is_complete_with_all_its_words() -> void:
	assert_true(Gen4Sentence.create(WIN, 0).complete(_data))
	assert_false(Gen4Sentence.create(WIN, 1).complete(_data))
	assert_false(Gen4Sentence.create(WIN, 2, 5).complete(_data))
	assert_true(Gen4Sentence.create(WIN, 2, 5, 6).complete(_data))


func test_only_pokemon_that_were_seen_can_be_named() -> void:
	assert_eq(Gen4Words.new(_data, _state).groups[Gen4Words.Group.POKEMON], PackedInt32Array())
	_state.dex_seen.merge({3: true, 5: true, 6: true})
	var words := Gen4Words.new(_data, _state)
	assert_eq(words.groups[Gen4Words.Group.POKEMON], PackedInt32Array([3, 5, 6]))
	assert_eq(words.letters[0], PackedInt32Array([3, 5]), "one of those written alike will do")


# --- The mailbox --------------------------------------------------------------------------------------------

func test_a_letter_goes_to_the_mailbox_and_back() -> void:
	var mon: Dictionary = _state.party[0]
	Gen4Mail.give(mon, _letter())
	assert_eq(mon["item"], GRASS_MAIL + 3)
	assert_true(Gen4Mail.to_box(_state, mon))
	assert_eq([mon["item"], mon["mail"], Gen4Mail.count(_state), Gen4Mail.free_slot(_state)], [0, "", 1, 1])
	Gen4Mail.from_box(_state, 0, _state.party[1])
	assert_eq(_state.party[1]["item"], GRASS_MAIL + 3)
	assert_eq(Gen4Mail.read(_state.party[1]["mail"]).writer, "BOB")
	assert_eq(Gen4Mail.count(_state), 0)


func test_the_mailbox_holds_twenty() -> void:
	_fill(Gen4Mail.SLOTS)
	var mon: Dictionary = _state.party[0]
	Gen4Mail.give(mon, _letter())
	assert_eq(Gen4Mail.free_slot(_state), -1)
	assert_false(Gen4Mail.to_box(_state, mon))
	assert_eq(mon["item"], GRASS_MAIL + 3)
	Gen4Mail.box(_state)[7] = ""
	assert_eq(Gen4Mail.free_slot(_state), 7)


# --- Writing ------------------------------------------------------------------------------------------------

func test_an_empty_letter_is_not_sent() -> void:
	var page := _shown(Gen4MailPage.for_game(_data, _state, {"item": GRASS_MAIL, "slot": 0})) as Gen4MailPage
	_press(page, [PokeButton.UP], 2)
	assert_eq(page.row, Gen4MailPage.BUTTONS_ROW, "up from the first sentence is on the buttons")
	_press(page, [PokeButton.A])
	assert_false(page.finished)
	_press(page, [PokeButton.A, PokeButton.UP], 2)
	assert_eq(page.row, 2)
	_press(page, [PokeButton.A])
	var words: Gen4Page = _answer(page, {"sentence": Gen4Sentence.create(WIN, 0)})
	assert_true(words is Gen4WordsPage)
	_wait(page, 10)
	_press(page, [PokeButton.START, PokeButton.A])
	assert_true(page.finished)
	assert_eq(Gen4Mail.read(page.result["letter"]).sentences[2].text(_data), "No blanks")


func test_a_letter_that_is_read_goes_at_a_press() -> void:
	var page: Gen4Page = _shown(Gen4MailPage.for_game(_data, _state, {"letter": _letter().kept()}))
	_press(page, [PokeButton.B])
	assert_eq([page.finished, page.result], [true, {}])


# --- Sinnoh's PC --------------------------------------------------------------------------------------------

func test_the_pc_is_left_by_its_last_row() -> void:
	_fill(2)
	var desk: Desk = _desk()
	_press(desk, [PokeButton.DOWN, PokeButton.DOWN], 2)
	assert_false(desk.flow.done)
	_press(desk, [PokeButton.A], 2)
	assert_true(desk.flow.done)


func test_an_erased_letter_leaves_its_paper_in_the_bag() -> void:
	_fill(3)
	var desk: Desk = _desk()
	_press(desk, [PokeButton.DOWN, PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A])
	assert_eq(Gen4Mail.count(_state), 3, "not before the second question")
	_press(desk, [PokeButton.B])
	assert_eq(Gen4Mail.count(_state), 2)
	assert_false(Gen4Mail.in_box(_state, 1).valid())
	assert_eq(Gen4Bag.count(_data, _state, GRASS_MAIL + 3), 1)
	_press(desk, [PokeButton.A, PokeButton.B])
	assert_true(desk.flow.done)


func test_the_paper_can_be_written_on_again() -> void:
	_fill(1)
	Gen4Bag.add(_data, _state, GRASS_MAIL + 3, 2)
	var desk: Desk = _desk()
	_press(desk, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A, PokeButton.A])
	_answer(desk, {"action": &"write_mail", "slot": 1})
	_answer(desk, {"letter": _letter("NEW").kept()})
	Gen4Bag.remove(_data, _state, GRASS_MAIL + 3)
	var party := _answer(desk, {"action": &"given", "slot": 1}) as Asked
	assert_eq([party.how["at"], Gen4Mail.read(party.how["letter"]).writer], [1, "NEW"])
	assert_eq(Gen4Bag.count(_data, _state, GRASS_MAIL + 3), 2, "what the party page took is given back")
	assert_eq(Gen4Mail.count(_state), 0)


# --- Johto's PC ---------------------------------------------------------------------------------------------

func _johto(letters: int) -> Gen4HeartGoldMailboxPage:
	_start(&"heartgold")
	_fill(letters)
	return _shown(Johto.new(_data, _state)) as Gen4HeartGoldMailboxPage


func test_the_names_go_on_past_either_side() -> void:
	var page: Gen4HeartGoldMailboxPage = _johto(13)
	_press(page, [PokeButton.RIGHT, PokeButton.RIGHT], 10)
	assert_eq([page.turned, page.at], [1, 1])
	_press(page, [PokeButton.RIGHT], 10)
	assert_eq(page.turned, 1, "there is no third page")
	_press(page, [PokeButton.LEFT, PokeButton.LEFT], 10)
	assert_eq([page.turned, page.at], [0, 0])
	_tap(page, Vector2i(50, 170))
	assert_eq(page.turned, 1)


func test_the_cursor_goes_back_up_where_it_came_from() -> void:
	var page: Gen4HeartGoldMailboxPage = _johto(10)
	_press(page, [PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN, PokeButton.DOWN], 1)
	assert_eq(page.at, Gen4HeartGoldMailboxPage.CANCEL)
	_press(page, [PokeButton.UP], 1)
	assert_eq(page.at, 8)


func test_an_empty_place_is_not_chosen() -> void:
	var page: Gen4HeartGoldMailboxPage = _johto(1)
	_press(page, [PokeButton.DOWN, PokeButton.A, PokeButton.B])
	assert_true(page.finished)


func test_johto_puts_the_paper_away_before_it_asks() -> void:
	var page: Gen4HeartGoldMailboxPage = _johto(11)
	_press(page, [PokeButton.A, PokeButton.DOWN, PokeButton.A, PokeButton.A], 60)
	assert_eq([Gen4Mail.count(_state), page.view.last_page()], [10, 0])
	assert_eq(Gen4Bag.count(_data, _state, GRASS_MAIL + 3), 1)
	_press(page, [PokeButton.A, PokeButton.B, PokeButton.A], 60)
	_press(page, [PokeButton.B])
	assert_true(page.finished)


func test_a_letter_is_given_from_the_mailbox() -> void:
	var page: Gen4HeartGoldMailboxPage = _johto(2)
	_press(page, [PokeButton.RIGHT, PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A], 60)
	Gen4Mail.from_box(_state, 1, _state.party[0])
	var party := _answer(page, {"action": &"given", "slot": 0}) as Asked
	assert_eq(party.how, {"item": GRASS_MAIL + 3, "from_box": 1})
	assert_eq(page.view.slots, [0] as Array[int])
