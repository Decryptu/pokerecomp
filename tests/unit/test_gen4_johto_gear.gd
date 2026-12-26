extends GutTest

const Book = preload("res://game/gen4/gen4_heart_gold_phone_book.gd")
const Rings = preload("res://game/gen4/gen4_heart_gold_phone_rings.gd")
const Savings = preload("res://game/gen4/gen4_heart_gold_savings.gd")
const Fixture = preload("res://tests/unit/nds_sound_fixture.gd")
const Radio = preload("res://game/gen4/gen4_heart_gold_radio_rules.gd")
const Shows = preload("res://game/gen4/gen4_heart_gold_radio_shows.gd")
const Memos = preload("res://game/gen4/gen4_heart_gold_memos.gd")
const Sheet = preload("res://game/gen4/gen4_heart_gold_memo_sheet.gd")
const MapRules = preload("res://game/gen4/gen4_heart_gold_town_map_rules.gd")
const ROW: Array[int] = [100, Book.SKIPPED, 120, 130, 0, 0] ## A trainer, and who they come back as.

var state: Gen4State


func before_each() -> void:
	state = Gen4State.new(&"heartgold")


func test_the_phones_list_is_sorted_by_exchanges_and_a_contact_moves_between_two_others() -> void:
	var numbers: Array[int] = [7, 3, 9, 5]
	assert_eq(Book.sorted(numbers, [2, 0, 3, 1] as Array[int]), [3, 5, 7, 9] as Array[int])
	assert_eq(Book.sorted(numbers, [1, 1, 1, 1] as Array[int]), numbers, "Nobody passes an equal.")
	assert_eq(Book.moved(numbers, 0, 2), [3, 9, 7, 5] as Array[int])
	assert_eq(Book.moved(numbers, 3, 0), [5, 7, 3, 9] as Array[int])


func test_somebody_comes_back_as_the_first_not_beaten_that_the_story_lets_come() -> void:
	var beaten: Array[int] = []
	var open: Array[int] = []
	var next: Callable = func() -> int: return Book.next_of(ROW, func(who: int) -> bool: return who in beaten, func(flag: int) -> bool: return flag - Book.REMATCH_FLAGS in open)
	assert_eq(next.call(), 0, "Row 1 is skipped and 2 is not open: the first one again.")
	open.append(2)
	assert_eq(next.call(), 2)
	beaten.append(120)
	assert_eq(next.call(), 2, "The third may not come yet.")
	open.append(3)
	assert_eq(next.call(), 3)
	beaten.append(130)
	assert_eq(next.call(), 3, "The last one comes back for ever.")


func test_a_promise_is_kept_until_it_is_taken_back() -> void:
	assert_false(Book.seeks(state, 30))
	Book.seek(state, 30)
	Book.promise(state, 31, 155)
	assert_true(Book.seeks(state, 30))
	assert_eq(Book.gift(state, 31), 155)
	assert_eq(Book.gift(state, 30), 0)
	Book.seek(state, 30, false)
	assert_false(Book.seeks(state, 30))


func test_the_day_is_night_from_eight_in_the_evening_until_four() -> void:
	var hours: Array = [3, 4, 9, 10, 19, 20].map(Book.hour_of)
	assert_eq(hours, [Book.Hour.NIGHT, Book.Hour.MORNING, Book.Hour.MORNING, Book.Hour.DAY, Book.Hour.DAY, Book.Hour.NIGHT])


func test_whoever_called_last_waits_until_the_others_have() -> void:
	var recent: Array = []
	for who: int in [1, 2, 3]:
		Rings.remember(recent, 2, 5, who)
	assert_eq(recent, [2, 3])
	Rings.remember(recent, 2, 3, 4)
	assert_eq(recent, [4], "All but one of a group of three have called.")


func test_the_safari_zones_warden_calls_about_what_is_new_there() -> void:
	var of: Rings.Trigger = Rings.safari_call(3, 0, true)
	assert_eq(of, Rings.Trigger.NEXT_TEST)
	assert_eq([0, 1, 2, 3].map(func(level: int) -> int: return Rings.safari_call(7, level, true)), [
		Rings.Trigger.OBJECTS, Rings.Trigger.MORE_OBJECTS, Rings.Trigger.MORE_OBJECTS, Rings.Trigger.EVEN_MORE_OBJECTS])
	assert_eq(Rings.safari_call(7, 1, false), Rings.Trigger.MEMORY_LOSS)


func _shop() -> PackedByteArray: ## Berries of 100 each, three at a time, and goods from 1000 on, a thousand apart, for 10.
	var out := PackedByteArray()
	out.resize(Savings.GOODS_AT + Savings.GOODS * 6)
	for berry: int in Savings.BERRIES:
		out[berry * 3] = berry
		out[berry * 3 + 1] = 3
		out[berry * 3 + 2] = 100
	for good: int in Savings.GOODS:
		out.encode_u16(Savings.GOODS_AT + good * 6, 200 + good)
		out.encode_u16(Savings.GOODS_AT + good * 6 + 2, (good + 1) * 1000)
		out.encode_u16(Savings.GOODS_AT + good * 6 + 4, 10)
	return out


func test_mother_buys_what_the_savings_have_grown_enough_for_and_each_thing_once() -> void:
	var gear: Dictionary = {"savings": 2005}
	var fifth: Callable = func(_below: int) -> int: return 5
	assert_true(Savings.buy(gear, _shop(), 0, fifth))
	assert_eq(gear["presents"], [[200, 1]], "The second costs more than what the first left.")
	assert_eq(gear["savings"], 1995)
	assert_false(Savings.buy(gear, _shop(), 1995, fifth))


func test_mother_buys_berries_at_every_three_thousand_and_nothing_with_five_presents_waiting() -> void:
	var gear: Dictionary = {"savings": 6100, "bought": range(Savings.GOODS)}
	var fifth: Callable = func(_below: int) -> int: return 5
	assert_true(Savings.buy(gear, _shop(), 5900, fifth))
	assert_eq(gear["presents"], [[Savings.FIRST_BERRY + 5, 3]])
	assert_eq(gear["savings"], 6000)
	assert_false(Savings.buy(gear, _shop(), 6000, fifth))
	gear["presents"] = [[1, 1], [1, 1], [1, 1], [1, 1], [1, 1]]
	gear["savings"] = 9000
	assert_false(Savings.buy(gear, _shop(), 6000, fifth))


func test_a_quarter_of_a_prize_is_put_by_once_mother_is_asked_to() -> void:
	state.money = 1000
	assert_false(Savings.put_by(null, state, 400, Callable()))
	assert_eq(state.money, 1000)


# --- The radio -------------------------------------------------------------------------------------------------

func _header(signal_there: bool, kanto: bool) -> Dictionary:
	return {"radio": signal_there, "kanto": kanto}


func test_what_is_on_the_air_goes_by_the_place_and_the_story() -> void:
	assert_eq(Radio.air_at(60, _header(true, false), state), Radio.Air.JOHTO)
	assert_eq(Radio.air_at(60, _header(false, false), state), Radio.Air.SILENT)
	assert_eq(Radio.air_at(Radio.ALPH_MAPS[0], _header(true, false), state), Radio.Air.ALPH)
	assert_eq(Radio.air_at(Radio.MAHOGANY_MAPS[0], _header(true, false), state), Radio.Air.MAHOGANY)
	state.set_flag(Radio.TAKEOVER)
	state.set_flag(Radio.HIDEOUT_CLEARED)
	assert_eq(Radio.air_at(Radio.MAHOGANY_MAPS[0], _header(true, false), state), Radio.Air.ROCKET)
	assert_eq(Radio.air_at(1, _header(true, true), state), Radio.Air.SILENT, "Kanto waits for its power plant.")
	state.set_flag(Radio.POWER)
	assert_eq(Radio.air_at(1, _header(true, true), state), Radio.Air.KANTO)
	state.set_flag(Radio.EXPANSION)
	assert_eq(Radio.air_at(1, _header(true, true), state), Radio.Air.KANTO_EXPANDED)


func test_a_station_is_clear_near_its_middle_and_drowned_in_static_around_it() -> void:
	var middle: Vector2i = Radio.FOUR[2][0]
	assert_eq(Radio.tuned(Radio.Air.JOHTO, middle), Vector2i(2, Radio.Strength.CLEAR))
	assert_eq(Radio.tuned(Radio.Air.JOHTO, middle + Vector2i(-4, 0)), Vector2i(2, Radio.Strength.STATIC))
	assert_eq(Radio.tuned(Radio.Air.JOHTO, middle + Vector2i(-16, 0)).x, Radio.NOBODY)
	assert_eq(Radio.tuned(Radio.Air.KANTO, Radio.FOUR[3][0]).x, Radio.NOBODY, "Only Johto and the expansion card have the fourth.")
	assert_eq(Radio.tuned(Radio.Air.KANTO_EXPANDED, Radio.FOUR[4][0]), Vector2i(4, Radio.Strength.CLEAR))
	assert_eq(Radio.tuned(Radio.Air.JOHTO, Radio.FOUR[4][0]).x, Radio.NOBODY)
	assert_eq(Radio.tuned(Radio.Air.ROCKET, middle), Vector2i(6, Radio.Strength.CLEAR), "They are heard on the whole dial.")
	assert_eq(Radio.tuned(Radio.Air.SILENT, middle).x, Radio.NOBODY)


func test_two_stations_change_their_programme_with_the_hour() -> void:
	assert_eq([0, 1, 2].map(func(hour: int) -> int: return Radio.on_air(2, hour)), [Radio.Show.PROFILES, Radio.Show.TOWNS, Radio.Show.PROFILES])
	assert_eq([0, 1, 2].map(func(hour: int) -> int: return Radio.on_air(3, hour)), [Radio.Show.SEARCH_PARTY, Radio.Show.DRAMA, Radio.Show.PASSWORD])
	assert_eq(Radio.on_air(0, 13), Radio.Show.MUSIC)


func test_the_radio_tells_of_more_as_the_player_gets_further() -> void:
	assert_eq(Radio.commercials(state, false, 1), range(9))
	assert_eq(Radio.commercials(state, true, 2), [0, 1, 2, 3, 4, 9, 10], "Four are for Johto alone.")
	state.set_flag(Radio.OLIVINE)
	assert_eq(Radio.commercials(state, false, 1).slice(9), range(23, 29))
	assert_eq(Radio.towns(state), range(7))
	state.set_flag(Radio.VERMILION)
	assert_eq(Radio.towns(state), range(7) + range(10, 20))
	assert_eq(Radio.search_parties(state), [0, 1, 7, 8, 9])
	state.badges = 0xFFFF
	assert_eq(Radio.search_parties(state), [0, 1, 3, 5, 6, 7, 8, 9, 10, 11, 12])


func test_nothing_is_told_twice_in_a_row() -> void:
	var first: Callable = func(_below: int) -> int: return 0
	assert_eq(Radio.another(5, 0, first), 1)
	assert_eq(Radio.another(5, 3, first), 0)
	var draws: Array[int] = [0, 0, 1, 0, 2]
	assert_eq(Radio.some([4, 5, 6] as Array[int], 3, func(_below: int) -> int: return draws.pop_front()), [4, 5, 6] as Array[int])


func test_the_song_of_the_day_changes_with_the_national_pokedex_and_the_gb_sounds() -> void:
	assert_eq(Shows.day_song(3, false, false), [Shows.MARCH, 6])
	assert_eq(Shows.day_song(3, true, false), [&"SEQ_GS_RADIO_R_101", Shows.HOENN_DAY])
	assert_eq(Shows.day_song(2, true, false), [Shows.LULLABY, 5])
	assert_eq(Shows.day_song(0, false, false), [Shows.MARCH, Shows.NO_GB_SOUNDS])
	assert_eq(Shows.day_song(0, false, true), [&"", Shows.DAYS])


func _tell(show: Gen4HeartGoldRadioShow, steps: int, weekday: Callable) -> Gen4HeartGoldRadioTalk:
	var out := Gen4HeartGoldRadioTalk.new(show, autofree(Gen4Window.new(Vector2i(28, 4))), Gen4Font.new(), weekday, func() -> bool: return false)
	for step: int in steps:
		if not out.over:
			out.step()
	return out


func test_a_programme_ends_with_its_jingle_and_one_that_goes_round_does_not_end() -> void:
	var show := Gen4HeartGoldRadioShow.new()
	show.song = &"SONG"
	show.texts = ["", ""]
	var monday: Callable = func() -> int: return 1
	assert_eq(_tell(show, 0, monday).asked, [{"kind": "stop_music"}, {"kind": "music", "id": &"SONG", "own_bank": true}])
	show.closing = "\n"
	var talk: Gen4HeartGoldRadioTalk = _tell(show, 400, monday)
	assert_true(talk.over and talk.in_jingle)
	assert_eq(talk.asked.back()["id"], Gen4HeartGoldRadioTalk.JINGLE)
	show.closing = ""
	show.again = 1
	assert_false(_tell(show, 1000, monday).over)
	show.day = 1
	assert_false(_tell(show, 1000, monday).over)
	assert_true(_tell(show, 1000, func() -> int: return 2).over, "The day it was about is over.")


func _sounds() -> Gen4Files:
	var rows: Array[Dictionary] = [{}]
	for row: Array in [["SEQ_TOWN", Gen4AudioEngine.Player.FIELD], ["SEQ_ROUTE", Gen4AudioEngine.Player.FIELD], ["SEQ_GS_RADIO_MARCH", Gen4AudioEngine.Player.MUSIC]]:
		rows.append({"name": row[0], "code": Fixture.TEMPO + [60, 127, 0, Fixture.END], "player": row[1], "bank": 0})
	return Gen4Files.from_members(NdsSoundArchive.split(Fixture.sdat(rows, [[{}]], range(8).map(func(_player: int) -> Array: return [2, 0]))))


func test_the_radio_stays_on_until_the_field_has_another_song() -> void:
	var asked: Array[Dictionary] = []
	var files: Gen4Files = _sounds()
	var music := Gen4FieldMusic.new(files, state, &"diamond", func(row: Dictionary) -> void: asked.append(row))
	var memory: Dictionary = state.extra["field"]
	assert_true(music.play(1, 1))
	music.tune_in(&"SEQ_GS_RADIO_MARCH")
	assert_eq([memory["radio"], memory["radio_song"]], ["march", Radio.Song.MARCH])
	assert_false(music.resume(1, 1), "A page is closed.")
	assert_true(music.on_air)
	music.turn_to(1, 30, false)
	assert_eq(asked.back()["kind"], "fade_to_music", "The same map's song begins again.")
	assert_false(music.on_air or memory.has("radio") or memory.has("radio_song"))
	music.playing = Gen4FieldMusic.NONE
	assert_true(music.resume(1, 1), "After a battle.")


func test_a_song_of_the_fields_silences_the_radio() -> void:
	var files: Gen4Files = _sounds()
	var engine := Gen4AudioEngine.new(NdsSoundArchive.new(files.member), &"heartgold")
	engine.play_music(3, true)
	assert_true(engine.is_song_playing())
	engine.play_music(2)
	assert_eq(engine.sound.count(Gen4AudioEngine.Player.MUSIC), 0)
	assert_eq(engine.sound.count(Gen4AudioEngine.Player.FIELD), 1)
	engine.stop_music()
	assert_false(engine.is_song_playing())


func test_a_place_is_forgotten_with_the_last_thing_noted_down_there() -> void:
	var memos := Memos.new(state)
	memos.write(60, Memos.Kind.SIGN, 3, 0)
	memos.write(60, Memos.Kind.WORD, 1, 1200)
	memos.swap(60, Memos.Kind.SIGN, 3, 0)
	assert_eq([memos.read(60, Memos.Kind.SIGN, 0), memos.read(60, Memos.Kind.SIGN, 3), memos.read(61, Memos.Kind.WORD, 1)], [0, Memos.NONE, Memos.NONE])
	memos.remove(60, Memos.Kind.WORD, 1)
	assert_true(Memos.new(state).has(60))
	memos.remove(60, Memos.Kind.SIGN, 0)
	assert_eq(state.extra["gear"]["memos"], {})


func test_the_pen_finds_every_slot_and_sign_of_the_memos_and_the_pad_comes_back_from_each() -> void:
	assert_eq([Vector2i(24, 24), Vector2i(127, 43), Vector2i(128, 44), Vector2i(231, 63), Vector2i(200, 90), Vector2i(23, 24)].map(Sheet.place_under), [0, 1, 6, 7, Sheet.EXIT, -1])
	assert_eq([Vector2i(32, 124), Vector2i(50, 124), Vector2i(215, 139)].map(Sheet.sign_under), [0, -1, 7])
	for ways: Array in [[PokeButton.LEFT, PokeButton.RIGHT], [PokeButton.UP, PokeButton.DOWN]]:
		for place: int in Sheet.EXIT + 1:
			assert_eq(Sheet.NEXT[ways[1]][Sheet.NEXT[ways[0]][place]], place)


func test_nothing_is_noted_down_on_the_ferry_and_a_mark_stands_in_the_middle_of_its_place() -> void:
	var rows := PackedByteArray([60, 0, 20, 14, 0x11, 0x40, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 307 & 0xFF, 307 >> 8, 24, 15, 0x11, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var rules := MapRules.new(rows, PackedByteArray())
	assert_eq(rules.places[0]["spot"], Vector2i(164, 120))
	assert_eq([rules.places[0], rules.places[1], {}].map(MapRules.notable), [true, false, false])
