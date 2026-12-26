extends Gen4PageTest

const FAMILIES: Array[StringName] = [&"diamond", &"platinum", &"heartgold"]
const PROFILE: int = 123456789
const CODE: int = 236346658069 # What the cartridges take for that number: seven bits of a check over it.
const MET := Vector2i(12, 7) # Won and lost.
const MEMBERS: int = 24


func _state(family: StringName) -> Gen4State:
	var out := Gen4State.new(family)
	out.player_name = "ANNA"
	return out


func _with(family: StringName, names: Array) -> Gen4State: # Registered by their codes.
	var out: Gen4State = _state(family)
	var friends := Gen4Friends.new(out, family)
	for index: int in names.size():
		friends.register(Gen4Friends.code_of(PROFILE + index), names[index])
	return out


func _meet(state: Gen4State, family: StringName, friend: int) -> void:
	var friends := Gen4Friends.new(state, family)
	var at: int = Gen4Friends.RECORDS_AT + friend * int(Gen4Friends.RECORD[family])
	friends.bytes.encode_u16(at + int(Gen4Friends.FIELDS["wins"][0]), MET.x)
	friends.bytes.encode_u16(at + int(Gen4Friends.FIELDS["losses"][0]), MET.y)
	friends.bytes[at + int(Gen4Friends.FIELDS["gender"][0])] = 1
	friends.keep()


func _shown(family: StringName, state: Gen4State) -> Gen4PalPadPage:
	var data := Desk.new(family)
	var shape: Dictionary = Gen4PalPadPage.SHAPES[family]
	var paper: Array[PackedByteArray] = []
	paper.resize(MEMBERS)
	paper.fill(_map())
	for index: int in 3:
		paper[shape["cells"][index]] = [frames()[0], _cell(), _moves()][index]
	data.members.merge({&"winframe": frames(), shape.get("archive", Gen4PalPadPage.ARCHIVE): paper})
	var page: Gen4PalPadPage = Gen4PalPadPage.for_game(data, state)
	_wait(page)
	return page


func _answer(page: Gen4Page, answer: Dictionary) -> Gen4Page: # For the page it opened, which is not shown.
	var row: Array = page.opened.pop_back()
	(row[1] as Callable).call(answer)
	(row[0] as Gen4Page).close()
	_wait(page)
	return row[0]


# --- The list -------------------------------------------------------------------------------------------------------

func test_a_code_holds_a_check_of_its_own() -> void:
	assert_eq(Gen4Friends.code_of(PROFILE), CODE)
	assert_true(Gen4Friends.is_code(CODE))
	for figure: int in Gen4Friends.DIGITS:
		assert_false(Gen4Friends.is_code(CODE + int(pow(10, figure))), "one more in its figure %d" % figure)
	assert_false(Gen4Friends.is_code(0))
	assert_eq(Gen4Friends.groups_of(12345678), PackedStringArray(["0000", "1234", "5678"]))


func test_nobody_is_registered_twice_and_the_player_never() -> void:
	for family: StringName in FAMILIES:
		var friends := Gen4Friends.new(_state(family), family)
		assert_false(Gen4Friends.is_used(friends.bytes))
		assert_eq([friends.own_code(), friends.register(CODE, "BOB")], [0, Gen4Friends.Told.NEW])
		assert_eq([friends.register(CODE, "BILL"), friends.register(CODE + 1, "BILL")], [Gen4Friends.Told.KNOWN, Gen4Friends.Told.WRONG])
		friends.bytes.encode_u32(Gen4Friends.PROFILE_AT, PROFILE + 1)
		assert_eq(friends.register(friends.own_code(), "ANNA"), Gen4Friends.Told.WRONG)
		assert_eq([friends.known(), friends.given(0), friends.code(0), friends.has_met(0)], [[0], "BOB", CODE, false])


func test_whoever_comes_after_a_deleted_friend_moves_up() -> void:
	for family: StringName in FAMILIES:
		var state: Gen4State = _with(family, ["ONE", "TWO", "SIX"])
		_meet(state, family, 2)
		var numbers := PackedByteArray()
		numbers.resize(Gen4Friends.MOST * Gen4Friends.STAT_COUNT * 2)
		numbers.encode_u16((2 * Gen4Friends.STAT_COUNT + 5) * 2, 99)
		var own: Array = []
		own.resize(Gen4Friends.ACTIVE.y)
		own.fill(0)
		own[Gen4Friends.ACTIVE.x] = 0b101
		state.extra["frontier"] = {Gen4Friends.STATS: Marshalls.raw_to_base64(numbers), "stats": own}
		Gen4Friends.new(state, family).remove(0)
		var after := Gen4Friends.new(state, family)
		assert_eq([after.known(), after.given(0), after.given(1), after.given(2)], [[0, 1], "TWO", "SIX", ""])
		assert_eq([after.has_met(0), after.value(1, "wins"), after.value(1, "losses"), after.stat(1, 5)], [false, MET.x, MET.y, 99])
		assert_eq([after.is_active(0, 0), after.is_active(1, 0), after.is_active(2, 0)], [false, true, false])


# --- The screens ----------------------------------------------------------------------------------------------------

func test_a_friend_is_registered_by_hand() -> void:
	for family: StringName in FAMILIES:
		var state: Gen4State = _state(family)
		var page: Gen4PalPadPage = _shown(family, state)
		_press(page, [PokeButton.DOWN, PokeButton.A])
		assert_true(_answer(page, {"name": "BOB"}) is Gen4NamingPage)
		assert_eq(_answer(page, {"code": CODE, "name": str(CODE)}) is Gen4CodePage, family != &"diamond", "Diamond asks on the page of names.")
		assert_eq(Gen4Friends.new(state, family).known(), [] as Array[int], "%s asks first" % family)
		_press(page, [PokeButton.A])
		assert_eq(Gen4Friends.new(state, family).given(0), "BOB")
		_press(page, [PokeButton.B])
		assert_true(page.finished)
		page.close()


func test_a_friend_is_deleted_once_it_is_said_twice() -> void:
	for family: StringName in FAMILIES:
		var state: Gen4State = _with(family, ["ONE", "TWO"])
		var page: Gen4PalPadPage = _shown(family, state)
		_press(page, [PokeButton.A, PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		_press(page, [PokeButton.B])
		assert_eq(Gen4Friends.new(state, family).known().size(), 2, "%s: not yet" % family)
		_press(page, [PokeButton.A, PokeButton.DOWN, PokeButton.DOWN, PokeButton.A])
		if family == &"heartgold":
			_press(page, [PokeButton.UP])
		_press(page, [PokeButton.A], 90)
		assert_eq([Gen4Friends.new(state, family).known(), Gen4Friends.new(state, family).given(0)], [[0], "TWO"], "%s" % family)
		page.close()


func test_johtos_pad_is_for_the_pen() -> void:
	var state: Gen4State = _with(&"heartgold", range(9).map(func(index: int) -> String: return "PAL%d" % index))
	_meet(state, &"heartgold", 8)
	var page: Gen4PalPadPage = _shown(&"heartgold", state)
	_tap(page, Vector2i(60, 48))
	_tap(page, Vector2i(176, 16)) # The second page, by its number.
	_tap(page, Vector2i(60, 48)) # Its first friend, who was met,
	_tap(page, Vector2i(180, 56)) # and what is known of them;
	_tap(page, Vector2i(240, 176)) # then the tab that goes back.
	_tap(page, Vector2i(60, 48))
	_tap(page, Vector2i(180, 80)) # The name is rewritten.
	assert_true(_answer(page, {"name": "PAM"}) is Gen4NamingPage)
	assert_eq(Gen4Friends.new(state, &"heartgold").given(8), "PAM")
	_tap(page, Vector2i(190, 176))
	_tap(page, Vector2i(128, 168))
	assert_true(page.finished)
	page.close()
