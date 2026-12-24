extends GutTest

const Lesson = Gen3TeachyTvScreen.Lesson
const NONE: Array[int] = []
const TACKLE: int = 33
const FADES: int = 40
const PATIENCE: int = 4000

var data: Gen3FieldFixture
var events: Gen3EventData


class Talk: # The Poké Dude's side of a battle, without its scripts.
	extends Gen3Battle

	func _init() -> void:
		setup = {"pokedude": Lesson.STATUS}
		type_flags = Gen3BattleSetup.POKEDUDE
		engine = &"firered"

	func _text(name: String) -> String:
		return name

	func said() -> Array:
		return events.map(func(event: Dictionary) -> String: return event["text"])


func before_each() -> void:
	data = Gen3FieldFixture.cartridge_with_maps(RomRegistry.FIRERED)
	data.sections[&"teachy_tv"] = Gen3Assets.from_runs({"tiles": _bytes(0x800), "screen": _bytes(0x800), "title": _bytes(0x800), "palette": _bytes(0x80), "end_card": _bytes(0x20), "grass": _bytes(0x90),
		"party_0": _team([[0, 15, 19, [TACKLE, 45, 98, 0]], [1, 18, 16, [TACKLE, 0, 0, 0]]]),
		"party_2": _team([[0, 15, 60, [TACKLE, 0, 0, 0]], [0, 15, 12, [93, 0, 0, 0]], [1, 14, 43, [71, 0, 0, 0]]])})
	events = Gen3MenuFixture.events_for(data, [Gen3MenuFixture.mon("MINE")])


func _bytes(size: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size)
	return out


func _team(rows: Array) -> PackedByteArray:
	var out: PackedByteArray = _bytes(rows.size() * Gen3TeachyTvAssets.PARTY_BYTES)
	for index: int in rows.size():
		var at: int = index * Gen3TeachyTvAssets.PARTY_BYTES
		out[at] = rows[index][0]
		out[at + 1] = rows[index][1]
		out.encode_u16(at + 2, rows[index][2])
		for slot: int in 4:
			out.encode_u16(at + 4 + slot * 2, rows[index][3][slot])
	out.append_array(_bytes(Gen3TeachyTvAssets.PARTY_BYTES))
	out[rows.size() * Gen3TeachyTvAssets.PARTY_BYTES] = 0xFF
	return out


func _switched_on(options: Dictionary = {}) -> Gen3TeachyTvScreen:
	var tv := Gen3TeachyTvScreen.new(data, events, options)
	Gen3MenuFixture.settle(tv, FADES)
	return tv


func _sit_through(screen: Gen3Screen) -> int: # Taps A until it is over; the frames it took.
	var keys: Array[int] = [PokeButton.A]
	for at: int in PATIENCE:
		if screen.finished:
			return at
		screen.frame(keys if at % 8 == 0 else NONE, keys if at % 8 == 0 else NONE)
	return PATIENCE


func test_the_lessons_about_machines_and_the_bag_wait_for_the_tm_case() -> void:
	assert_eq(_switched_on().list.count, Gen3TeachyTvScreen.FIGHTS + 1)
	events.bag.add(Gen3TeachyTvScreen.TM_CASE, 1)
	assert_eq(_switched_on().list.count, Lesson.size() + 1)


func test_cancel_b_and_the_registered_button_switch_it_off() -> void:
	var tv: Gen3TeachyTvScreen = _switched_on()
	Gen3MenuFixture.step(tv, PokeButton.SELECT)
	assert_false(tv.finished, "SELECT is only for a set that SELECT switched on")
	Gen3MenuFixture.step(tv, PokeButton.UP, 2)
	assert_eq(tv.list.at(), 0, "the list does not wrap")
	Gen3MenuFixture.step(tv, PokeButton.B)
	assert_eq(tv.result, {"action": "cancel"})
	tv = _switched_on({"registered": true})
	Gen3MenuFixture.step(tv, PokeButton.SELECT)
	assert_eq(tv.result, {"action": "cancel"})
	tv = _switched_on()
	for row: int in Gen3TeachyTvScreen.FIGHTS:
		Gen3MenuFixture.step(tv, PokeButton.DOWN, 2)
	Gen3MenuFixture.step(tv, PokeButton.A)
	assert_eq(tv.result, {"action": "cancel"})


func test_a_fought_lesson_ends_its_introduction_in_a_battle() -> void:
	var tv: Gen3TeachyTvScreen = _switched_on()
	Gen3MenuFixture.step(tv, PokeButton.DOWN, 2)
	assert_lt(_sit_through(tv), PATIENCE)
	assert_eq([tv.result["action"], tv.result["lesson"], tv.result["place"]], ["battle", Lesson.STATUS, Vector2i(0, 1)])
	assert_eq((tv.result["picture"] as Image).get_size(), Vector2i(240, 160))


func test_a_lesson_about_the_bag_ends_in_the_bag() -> void:
	events.bag.add(Gen3TeachyTvScreen.TM_CASE, 1)
	var tv: Gen3TeachyTvScreen = _switched_on({"place": Vector2i(1, 3)})
	assert_lt(_sit_through(tv), PATIENCE)
	assert_eq([tv.result["action"], tv.result["lesson"]], ["bag", Lesson.TMS])


func test_b_cuts_a_show_short_and_the_list_comes_back() -> void:
	var tv: Gen3TeachyTvScreen = _switched_on()
	Gen3MenuFixture.step(tv, PokeButton.A, 300)
	tv.take_sounds()
	Gen3MenuFixture.step(tv, PokeButton.B, 80)
	assert_true(tv.take_sounds().any(func(row: Dictionary) -> bool: return row.get("id", 0) == Gen3TeachyTvScreen.MENU_MUSIC))
	Gen3MenuFixture.step(tv, PokeButton.B)
	assert_eq(tv.result, {"action": "cancel"})


func test_after_its_battle_a_lesson_is_summed_up_and_the_list_kept() -> void:
	var tv: Gen3TeachyTvScreen = _switched_on({"lesson": Lesson.MATCHUPS, "place": Vector2i(0, 2)})
	assert_false(tv._script.is_empty())
	var keys: Array[int] = [PokeButton.A]
	for at: int in PATIENCE:
		if tv._script.is_empty():
			break
		tv.frame(keys if at % 8 == 0 else NONE, keys if at % 8 == 0 else NONE)
	assert_true(tv._script.is_empty(), "the list is up again")
	assert_false(tv.finished, "no second battle")
	assert_eq(tv.list.at(), Lesson.MATCHUPS)


func test_a_lesson_is_fought_by_the_teams_the_cartridge_lists() -> void:
	var setup: Dictionary = Gen3BattleSetup.new(Gen3FieldScreen.open(data, 0, 0, Vector2i(3, 3), 1, 0, Gen3PlayerAvatar.Flag.ON_FOOT, -1, events)).lesson(Lesson.MATCHUPS)
	var rows: Callable = func(mon: Dictionary) -> Array: return [mon["species"], mon["level"], mon["moves"][0]]
	assert_eq((setup["player"] as Array).map(rows), [[60, 15, TACKLE], [12, 15, 93]])
	assert_eq((setup["enemy"] as Array).map(rows), [[43, 14, 71]])
	assert_eq([setup["flags"], setup["pokedude"], setup["bag"]], [Gen3BattleSetup.POKEDUDE, Lesson.MATCHUPS, null])
	assert_eq(events.party.size(), 1, "the player's own stay out of it")


func test_the_poke_dude_remarks_on_each_cue_once_and_in_order() -> void:
	var battle := Talk.new()
	battle._remark("bag", 0)
	assert_eq(battle.said(), [], "not its turn yet")
	battle._remark("action", 0)
	assert_eq(battle.said(), [], "his first action goes without a word")
	battle._remark("action", 1)
	assert_eq(battle.said(), [], "nor does he speak for the other side")
	battle._remark("action", 0)
	battle._remark("action", 0)
	battle._remark("bag", 0)
	assert_eq(battle.said(), ["dude_poisoned", "dude_heal"])


func test_what_he_says_before_one_cue_follows_on_at_once() -> void:
	var battle := Talk.new()
	battle.setup = {"pokedude": Lesson.CATCHING}
	battle._remark("action", 0)
	battle._remark("action", 0)
	assert_eq(battle.said(), ["dude_weaken", "dude_statused"])


func test_he_shows_his_own_bag_and_leaves_the_players_alone() -> void:
	var before: Dictionary = events.bag.to_row().duplicate(true)
	for show: String in ["register", "catching"]:
		var page := Gen3PokedudeShow.new(data, events, {"show": show} if show == "register" else {"show": show, "party": [Gen3MenuFixture.mon("HIS")]})
		assert_true(page.his.bag.has(Gen3TeachyTvScreen.TM_CASE, 1))
		for at: int in PATIENCE:
			if page.finished:
				break
			page.frame(NONE, NONE)
		assert_eq(page.result, {"action": "done"}, show)
	assert_eq(events.bag.to_row(), before)


func test_b_leaves_his_bag() -> void:
	var page := Gen3PokedudeShow.new(data, events, {"show": "register"})
	Gen3MenuFixture.settle(page, FADES)
	Gen3MenuFixture.step(page, PokeButton.B)
	assert_eq(page.result, {"action": "quit"})
