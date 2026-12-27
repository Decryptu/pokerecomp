extends Gen4PageTest

const FAMILIES: Array[StringName] = [&"platinum", &"heartgold"]
const MEMBERS: int = 300
const CELLS: Array[Array] = [[63, 24, 25], [95, 93, 94], [49, 26, 27], [50, 28, 29], [66, 71, 72], [64, 38, 39], [91, 89, 90], [65, 46, 47]]
const HERE := Vector2i(128, 90)
const EXIT := Vector2i(128, 168)
const PLAY := Vector2i(128, 88)
const SIDES := Vector2i(128, 32)
const YES := Vector2i(76, 56)
const NO := Vector2i(180, 56)
const LONG: int = 150


static func _row(index: int, count: int) -> Vector2i: # Of a list of [param count].
	return Vector2i(128, 25 + 36 * index + 16 * (5 - count))


func _state(family: StringName, park: bool = false) -> Gen4State:
	var out := Gen4State.new(family)
	out.player_name = "ANNA"
	out.set_flag(Gen4Recorder.PARK, park)
	return out


static func _video(more: Dictionary = {}) -> Dictionary: # Between nobody and nobody.
	return {"kind": 0, "streak": 7, "number": 0, "team": range(12).map(func(_index: int) -> Array: return [0, 0])}.merged(more)


func _shown(family: StringName, state: Gen4State) -> Gen4RecorderPage: # As far as its menu.
	var data := Desk.new(family)
	var drawn: Array[PackedByteArray] = []
	drawn.resize(MEMBERS)
	drawn.fill(_map())
	var trainers: Array[PackedByteArray] = drawn.duplicate()
	for cells: Array in CELLS:
		for index: int in 3:
			drawn[cells[index]] = [frames()[0], _cell(), _moves()][index]
	for index: int in range(12, MEMBERS, 2):
		trainers[index] = frames()[0]
	for index: int in range(18, 50):
		trainers[index] = frames()[0]
	trainers[9] = _cell()
	trainers[10] = _moves()
	data.members.merge({&"winframe": frames(), Gen4Recorder.ARCHIVE: drawn, Gen4RecorderSides.TRAINERS: trainers, &"icons": drawn})
	var page := Gen4RecorderPage.new(data, state)
	_wait(page, LONG)
	_tap(page, HERE, LONG)
	return page


static func _heard(page: Gen4Page, name: StringName) -> bool: # Since it was last asked.
	var out: bool = page.sounds.any(func(row: Dictionary) -> bool: return name in row.values())
	page.sounds.clear()
	return out


# --- The recorder ---------------------------------------------------------------------------------------------------

func test_the_frontier_record_is_for_those_who_have_seen_it() -> void:
	for family: StringName in FAMILIES:
		assert_eq([Gen4Recorder.new(_state(family)).menu(), Gen4Recorder.new(_state(family, true)).menu()], ["first", "root"])


func test_a_battle_of_ones_own_is_signed_as_the_player_is_now() -> void:
	var state: Gen4State = _state(&"platinum")
	var recorder := Gen4Recorder.new(state)
	recorder.keep(0, _video())
	recorder.keep(1, _video({"name": "BOB", "gender": 1}))
	state.player_name = "ZOE"
	assert_eq([recorder.profile(recorder.video(0))["name"], recorder.profile(recorder.video(1))["name"]], ["ZOE", "BOB"])
	recorder.erase(0)
	assert_eq([recorder.video(0).is_empty(), recorder.video(1).is_empty(), recorder.video(3).is_empty()], [true, false, true])
	recorder.set_colour(6)
	assert_eq(Gen4Recorder.new(Gen4State.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))).colour(), 6)


func test_an_empty_place_is_refused_and_its_menu_stays() -> void:
	for family: StringName in FAMILIES:
		var page: Gen4RecorderPage = _shown(family, _state(family))
		_tap(page, _row(0, 2), LONG)
		assert_false(_heard(page, Gen4RecorderPage.REFUSE))
		_tap(page, _row(0, 4))
		assert_eq([page.swapped, _heard(page, Gen4RecorderPage.REFUSE)], [true, true])
		_tap(page, _row(3, 4), LONG)
		_tap(page, _row(1, 2), LONG)
		assert_eq(page.sounds[-1].get("volume"), Gen4Audio.VOLUME_MAX, "%s: back and out." % family)
		page.close()


func test_the_prints_come_in_and_go_out() -> void:
	for family: StringName in FAMILIES:
		var state: Gen4State = _state(family, true)
		state.set_variable(Gen4RecorderPrints.FIRST_VAR[family], 4)
		state.extra["battle_points"] = 30
		var page: Gen4RecorderPage = _shown(family, state)
		var before: int = page.first.get_child_count()
		_tap(page, _row(1, 3), LONG)
		assert_eq([page.swapped, page.first.get_child_count() - before], [false, 15], "A player, a brain and a print for each of five.")
		_tap(page, EXIT, LONG)
		assert_eq([page.swapped, page.first.get_child_count() - before], [true, 0])
		page.close()


func test_a_battle_is_looked_at_and_deleted() -> void:
	for family: StringName in FAMILIES:
		var state: Gen4State = _state(family)
		var recorder := Gen4Recorder.new(state)
		recorder.keep(0, _video())
		var page: Gen4RecorderPage = _shown(family, state)
		_tap(page, _row(0, 2), LONG)
		_tap(page, _row(0, 4), LONG)
		assert_false(page.swapped)
		_tap(page, SIDES)
		_tap(page, PLAY)
		assert_eq([page.opened.size(), _heard(page, Gen4RecorderPage.REFUSE)], [0, true], "What the console recorded is not for this engine.")
		_tap(page, SIDES) # Only puts the message away.
		_tap(page, EXIT, LONG)
		assert_true(page.swapped)
		_tap(page, _row(2, 4), LONG)
		_tap(page, _row(0, 3), LONG)
		_tap(page, NO, LONG)
		assert_false(recorder.video(0).is_empty())
		_tap(page, _row(0, 3), LONG)
		_tap(page, YES)
		_tap(page, YES, LONG)
		assert_true(recorder.video(0).is_empty())
		_tap(page, HERE, LONG)
		assert_true(page.swapped)
		page.close()


# --- A battle fought again ------------------------------------------------------------------------------------------

func _fight(given: Gen4Battle, answer: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for question: int in 500:
		out.append_array(given.run())
		if given.finished:
			break
		given.answer(answer.call(given.request))
	return out


func _recorded(more: Dictionary = {}) -> Array: # `[the recording, the rows it was fought with]`
	var random := Gen3Random.new()
	random.value = 0x12345678
	var own: Array = [fighter(), fighter({"nickname": "LAST"})]
	var foes: Array = [foe({"stats": [100, 130, 100, 100, 100, 100]}), foe({"species": 2})]
	var setup: Dictionary = {"type": 0, "player": own, "enemy": foes, "player_name": "P", "ot_id": 1, "badges": 255, "money": 0, "random": random, "language": 2, "caught": {1: true}}.merged(more, true)
	var out: Gen4BattleRecording = Gen4BattleRecording.begin(setup)
	var fought := Gen4Battle.new(cartridge(), setup)
	var rows: Array[Dictionary] = _fight(fought, func(asked: Dictionary) -> Dictionary:
		return {"action": "fight", "slot": fought.answers.size() % 3, "party": 1} if asked["kind"] != "yes_no" else {})
	assert_true(fought.finished)
	out.answers = fought.answers
	return [out, rows]


func test_the_same_answers_make_the_same_battle() -> void:
	var first: Array = _recorded()
	var kept := Gen4BattleRecording.unpacked((first[0] as Gen4BattleRecording).packed())
	var watcher: Gen4State = _state(&"platinum")
	watcher.dex_caught = {1: true}
	for time: int in 2:
		var again := Gen4Battle.new(cartridge(), kept.again(watcher))
		var rows: Array[Dictionary] = _fight(again, func(asked: Dictionary) -> Dictionary:
			assert_true(kept.answers_to(asked))
			return kept.next())
		assert_true(again.finished)
		assert_eq(rows.size(), first[1].size())
		for index: int in mini(rows.size(), first[1].size()):
			assert_eq_deep(rows[index], first[1][index])
	assert_false(kept.answers_to({"kind": "action", "battler": 0}), "There is none left.")


func test_a_recording_tells_who_fought_and_only_what_is_one_is_read() -> void:
	var recording: Gen4BattleRecording = _recorded()[0]
	assert_eq(recording.team(false).slice(0, 8), [[1, 0], [1, 0], [0, 0], [0, 0], [0, 0], [0, 0], [1, 0], [2, 0]])
	assert_eq(recording.team(true).slice(0, 8), [[1, 0], [1, 0], [0, 0], [0, 0], [0, 0], [0, 0], [1, 0], [2, 0]])
	assert_false(recording.setup.has("random") or recording.setup.has("caught"))
	for wrong: String in ["", Marshalls.raw_to_base64(var_to_bytes([1, 2]).compress(FileAccess.COMPRESSION_DEFLATE))]:
		assert_null(Gen4BattleRecording.unpacked(wrong))
	var state: Gen4State = _state(&"platinum")
	Gen4Recorder.new(state).record(recording, 14, 12345)
	assert_eq(Gen4Recorder.new(state).video(0)["streak"], Gen4Recorder.MOST_STREAK)


func _kept_by_a_cartridge(type: int, taps: Array) -> PackedByteArray: # Two of a kind against each other, as `UnkStruct_0202F298` has them.
	var out := PackedByteArray()
	out.resize(Gen4BattleVideo.SIZE + 2)
	out.encode_u32(0, type)
	out.encode_u32(Gen4BattleVideo.RANDOM_AT, 0x12345678)
	for tap: int in taps.size():
		out[Gen4BattleVideo.TAPS_AT + tap] = taps[tap]
	for seat: int in 2:
		var at: int = Gen4BattleVideo.PARTIES_AT + seat * Gen4BattleVideo.PARTY
		out.encode_u32(at, 1 << 16 | Gen4State.MOST_PARTY)
		at += 4
		for field: Array in [[0, 4, 7 + seat], [6, 2, 1 + seat], [0xC, 4, 1 + seat], [0x10, 4, 125000], [0x15, 1, 1], [0x1C, 2, TACKLE], [0x24, 1, 35], [0x2C, 4, 31 << 5], [0x32, 2, Gen4Text.EOS],
				[0x48, 2, Gen4Text.EOS], [0x58, 1, 4], [0x59, 1, 2], [0x60, 1, 50], [0x62, 2, 60]]:
			for byte: int in field[1]:
				out[at + field[0] + byte] = field[2] >> 8 * byte & 0xFF
		for stat: int in 6:
			out.encode_u16(at + 0x64 + stat * 2, 60 if stat == 0 else 100 - 40 * seat)
	out.encode_u16(Gen4BattleVideo.PLAYER_AT, Gen4Text.EOS)
	out.encode_u16(Gen4BattleVideo.MARK_AT, Gen4BattleVideo.MARK)
	var sum: int = Gen4SramImage.crc(out, Gen4BattleVideo.SIZE)
	out.encode_u16(Gen4BattleVideo.SIZE, sum)
	Gen4MonCodec.crypt(out, 0, Gen4BattleVideo.SIZE, sum + ((sum ^ 0xFFFF) << 16))
	var before := PackedByteArray()
	before.resize(Gen4BattleVideo.AT)
	return before + out


func test_a_battle_that_a_cartridge_kept_is_fought_again_from_its_taps() -> void:
	var taps: Array = []
	for turn: int in 20:
		taps.append_array([1, 1])
	var bytes: PackedByteArray = _kept_by_a_cartridge(0, taps)
	var kept: Gen4BattleRecording = Gen4BattleRecording.unpacked(Gen4BattleVideo.read(cartridge(), bytes).packed())
	var foe_mon: Dictionary = kept.setup["enemy"][0]
	assert_eq([kept.random, kept.team(false)[0], foe_mon["species"], foe_mon["level"], foe_mon["stats"], foe_mon["ivs"], foe_mon["moves"]], [0x12345678, [1, 0], 2, 50, [60, 60, 60, 60, 60, 60], [0, 31, 0, 0, 0, 0], [TACKLE]])
	var again := Gen4Battle.new(cartridge(), kept.again(_state(&"platinum")))
	_fight(again, func(asked: Dictionary) -> Dictionary:
		assert_true(kept.answers_to(asked))
		return kept.next())
	assert_true(again.finished)
	assert_gt(again.answers.size(), 2)
	assert_eq([again.answers[0], again.answers[1]], [["action", 0, {"action": "fight"}], ["move", 0, {"slot": 0}]])
	assert_null(Gen4BattleVideo.read(cartridge(), _kept_by_a_cartridge(Gen4BattleIds.BATTLE_TYPE_LINK, taps)), "Somebody else answered.")
	bytes[Gen4BattleVideo.AT + 9] ^= 1
	assert_null(Gen4BattleVideo.read(cartridge(), bytes), "It is broken.")
