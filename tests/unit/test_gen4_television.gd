extends Gen4FieldTest
## Sinnoh's television with a made-up week: one programme of what trainers did, one of the news.

const Kind := Gen4Television.Kind
const WEEK: int = 7
const SIGHTED: int = 1 ## The programmes.
const NOW: int = 2
const MONDAY_AT_FIVE: int = 4 * 1440 + 5 * 60 ## Minutes since 1970 began.


func _cartridge(id: StringName = RomRegistry.PLATINUM) -> Cartridge:
	var out: Cartridge = cartridge(id, [[["end"]]])
	var week := PackedByteArray()
	week.resize(24 * 4 * WEEK)
	week.fill(SIGHTED)
	week[WEEK + 1] = NOW # Tuesday, a quarter past five.
	week[95 * WEEK] = NOW # Monday, a quarter to five: the rows begin with five, the days do not.
	var row: int = 1 + int(Gen4TelevisionGuide.SEGMENTS[Gen4Layout.family(id)])
	var programmes := PackedByteArray()
	programmes.resize(row * 2)
	programmes[0] = Kind.SIGHTINGS
	programmes[1] = Gen4TelevisionNews.Sighting.HIDDEN_ITEM
	programmes[2] = Gen4TelevisionNews.Sighting.GROUP_MADE
	programmes[row] = Kind.SINNOH_NOW
	out.members[&"tv"] = [week, programmes]
	return out


func _guide(on: Gen4Field) -> Gen4TelevisionGuide:
	return Gen4TelevisionGuide.new(on.scripts.helper(Gen4ScriptNames))


func test_the_programme_is_that_of_the_day_and_the_quarter() -> void:
	var on: Gen4Field = field(_cartridge())
	for row: Array in [[0, SIGHTED], [1440 + 14, SIGHTED], [1440 + 15, NOW], [1440 + 29, NOW], [1440 + 30, SIGHTED], [7 * 1440 - 15, NOW], [7 * 1440 - 16, SIGHTED]]:
		on.memory["minute"] = MONDAY_AT_FIVE + int(row[0])
		assert_eq(_guide(on).programme(), row[1], "%d minutes" % row[0])
	on.close()


func test_a_story_makes_room_for_its_like_once_it_was_shown_three_times() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	Gen4TelevisionNews.found(state, 17, 5)
	Gen4TelevisionNews.found(state, 18, 6)
	var television := Gen4Television.new(state)
	assert_eq(television.body_of(Kind.SIGHTINGS, 1).decode_u16(0), 17, "the first stays")
	assert_eq(television.segment_of(Kind.SIGHTINGS, 2), 0)
	for time: int in Gen4Television.STALE:
		television.count_showing(Kind.SIGHTINGS, 1)
	Gen4TelevisionNews.found(state, 18, 6)
	television = Gen4Television.new(state)
	assert_eq([television.body_of(Kind.SIGHTINGS, 1).decode_u16(0), television.times(Kind.SIGHTINGS, 1)], [18, 0])


func test_a_set_shows_what_is_new_and_then_takes_its_leave() -> void:
	var on: Gen4Field = field(_cartridge())
	on.memory["minute"] = MONDAY_AT_FIVE
	Gen4TelevisionNews.found(on.state, 17, 5)
	Gen4TelevisionNews.grouped(on.state, true, "PALS")
	assert_eq(_guide(on).television.status(), Gen4Television.Status.BEGIN)
	var shown: Array = []
	for time: int in 2:
		var number: int = _guide(on).next()
		shown.append(_guide(on).show(number).y)
	shown.sort()
	assert_eq(shown, [10, 32])
	assert_eq(_guide(on).television.status(), Gen4Television.Status.CONTINUE)
	assert_eq(_guide(on).next(), 0, "nothing twice in a quarter")
	_guide(on).television.finish()
	assert_eq(_guide(on).television.status(), Gen4Television.Status.FINISHED)
	_guide(on).television.pass_minutes(15, 31)
	assert_eq([_guide(on).television.status(), _guide(on).television.bytes.decode_s32(Gen4Television.LEFT_AT)], [Gen4Television.Status.BEGIN, 14])
	assert_ne(_guide(on).next(), 0, "an old story is better than none")
	on.close()


func test_small_doings_are_no_news() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	var data := GameData.new()
	Gen4TelevisionNews.bought(state, 4, Gen4TelevisionNews.BULK - 1)
	Gen4TelevisionNews.fought(state, data, {"balls_thrown": Gen4TelevisionNews.FEW_BALLS, "outcome": Gen4BattleIds.BATTLE_RESULT_WIN}, {})
	Gen4TelevisionNews.disarmed(state, [1, 2, 3] as Array[int])
	Gen4TelevisionNews.safari_begun(state)
	Gen4TelevisionNews.safari_over(state)
	state.coins = 1500
	Gen4TelevisionNews.gambled(state, 501, 9)
	var television := Gen4Television.new(state)
	assert_eq([television.segment_of(Kind.SIGHTINGS, 1), television.segment_of(Kind.RECORDS, 1)], [0, 0])
	Gen4TelevisionNews.gambled(state, 500, 9)
	assert_eq(Gen4Television.new(state).segment_of(Kind.RECORDS, 1), Gen4TelevisionNews.Record.SLOTS)


func test_a_day_of_many_points_is_a_record_the_next_morning() -> void:
	var state := Gen4State.new(RomRegistry.PLATINUM)
	Gen4TelevisionNews.points_won(state, Gen4TelevisionNews.MANY_POINTS - 1)
	Gen4TelevisionNews.new_day(state)
	assert_eq(Gen4Television.new(state).segment_of(Kind.RECORDS, 1), 0)
	Gen4TelevisionNews.points_won(state, Gen4TelevisionNews.MANY_POINTS - 1)
	Gen4TelevisionNews.points_won(state, 1)
	Gen4TelevisionNews.new_day(state)
	var television := Gen4Television.new(state)
	assert_eq([television.segment_of(Kind.RECORDS, 1), television.body_of(Kind.RECORDS, 1).decode_u32(4)], [Gen4TelevisionNews.Record.BATTLE_POINTS, Gen4TelevisionNews.MANY_POINTS])
	assert_eq(television.bytes.decode_u32(Gen4Television.POINTS_AT + 4), 0)


func test_johto_hears_of_nothing() -> void:
	var state := Gen4State.new(RomRegistry.HEARTGOLD)
	Gen4TelevisionNews.bought(state, 4, 99)
	Gen4TelevisionNews.fished(state, GameData.new(), 1, {})
	Gen4TelevisionNews.grouped(state, true, "PALS")
	assert_false(state.extra.has(Gen4Television.KEY))


func test_a_reporter_asks_once() -> void:
	var on: Gen4Field = field(_cartridge())
	var television := on.scripts.helper(Gen4ScriptTelevision) as Gen4ScriptTelevision
	var asks: Callable = func(segment: int) -> int:
		television.cmd_check_tv_interview_eligible(null, PackedInt32Array([segment, RESULT]))
		return on.scripts.variable(RESULT)
	const POFFIN: int = Gen4TelevisionShows.Interview.POFFIN
	assert_eq(asks.call(POFFIN), 0)
	Gen4TelevisionNews.cooked(on.state, 25)
	assert_eq(asks.call(POFFIN), 1)
	television.cmd_call_tv_interview(null, PackedInt32Array([0, POFFIN, RESULT, RESULT + 1]))
	assert_eq([on.scripts.variable(RESULT), on.scripts.variable(RESULT + 1)], [621, POFFIN + 2])
	television.cmd_call_tv_interview(null, PackedInt32Array([1, POFFIN, 700, 0]))
	assert_eq(Array(Gen4Television.new(on.state).body_of(Kind.INTERVIEWS, 1).slice(0, 4)), [1, 25, 700 & 0xFF, 700 >> 8])
	Gen4TelevisionNews.cooked(on.state, 24)
	assert_eq(asks.call(POFFIN), 0, "not before the last one was shown")
	on.close()


func test_the_members_of_a_group_have_the_same_days() -> void:
	var state := Gen4State.new(RomRegistry.DIAMOND)
	state.player_name = "ANNA"
	var groups := Gen4RecordGroups.new(state)
	assert_false(groups.exists(Gen4RecordGroups.Entry.CURRENT))
	groups.rename("PALS")
	assert_true(groups.knows("PALS") and not groups.exists(Gen4RecordGroups.Entry.OWN))
	groups.found()
	assert_eq([groups.name_of(Gen4RecordGroups.Entry.CURRENT), groups.leader_of(Gen4RecordGroups.Entry.CURRENT)], ["PALS", "ANNA"])
	assert_true(groups.is_current(Gen4RecordGroups.Entry.OWN))
	var number: int = Gen4RecordGroups.number(state)
	groups.pass_days(2)
	assert_eq(Gen4RecordGroups.number(state), Gen4RecordGroups.after(Gen4RecordGroups.after(number)))
	groups.rename("OTHERS")
	assert_eq([groups.is_current(Gen4RecordGroups.Entry.OWN), groups.others()], [false, 1])
