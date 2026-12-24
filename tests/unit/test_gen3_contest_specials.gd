extends GutTest

const HOENN: Array[StringName] = [RomRegistry.RUBY, RomRegistry.EMERALD]
const MASTER: int = 3
const BEAUTY: int = 1

var field: Gen3FieldScreen
var events: Gen3EventData
var scripts: Gen3ContestSpecials


func _stand(game: StringName, rank: int = MASTER, mon: Dictionary = {}) -> void:
	field = Gen3FieldFixture.stand(game)
	var hall: Gen3ContestFixture = Gen3ContestFixture.hall(game)
	for section: StringName in [&"contest", &"summary_ui"]:
		(field.data as Gen3FieldFixture).sections[section] = hall.gen3_assets(section)
	events = field.host.objects.events
	events.player_name = "MAY"
	events.party.assign([Gen3MenuFixture.mon("B"), Gen3MenuFixture.mon("A", {"moves": [1, 2, 3, 4], "ribbons": {"beauty": rank}}.merged(mon, true))])
	events.contest_slot = 1
	events.var_set(Gen3ContestSpecials.VAR_CATEGORY, BEAUTY)
	events.var_set(Gen3ContestSpecials.VAR_RANK, rank)
	scripts = Gen3ContestSpecials.new(field.host.services, field.host.avatar)


func _finish(place: int, points: int = 900) -> void:
	for seat: int in Gen3Contest.SEATS:
		events.contest.seats[seat].place = [3 if place != 3 else 0, 1 if place != 1 else 0, 2 if place != 2 else 0, place][seat]
	events.contest.seats[Gen3Contest.PLAYER].points = points


func _result() -> int:
	return events.var_get(Gen3ScriptServices.VAR_RESULT)


func test_whoever_fits_enters_against_three_others() -> void:
	for game: StringName in HOENN:
		_stand(game)
		scripts.run("TryEnterContestMon")
		assert_eq(_result(), Gen3Contest.Entry.FITS, game)
		assert_eq([events.contest.category, events.contest.rank, events.contest.seats[Gen3Contest.PLAYER].nickname, events.contest.seats[Gen3Contest.PLAYER].trainer], [BEAUTY, MASTER, "A", "MAY"])
		scripts.run("SetContestTrainerGfxIds")
		assert_eq(range(3).map(func(seat: int) -> int: return events.var_get(Gen3ObjectEvents.VAR_OBJ_GFX_ID_0 + seat)), events.contest.seats.slice(0, 3).map(func(seat: Gen3Contestant) -> int: return seat.graphics))


func test_whoever_has_not_won_the_rank_before_is_turned_away() -> void:
	_stand(RomRegistry.EMERALD, MASTER, {"ribbons": {"beauty": 2}})
	scripts.run("TryEnterContestMon")
	assert_eq(_result(), Gen3Contest.Entry.BARRED)
	assert_null(events.contest)


func test_a_ribbon_goes_to_a_winner_who_lacks_it() -> void:
	for game: StringName in HOENN:
		_stand(game)
		scripts.run("TryEnterContestMon")
		_finish(1)
		scripts.run("GiveMonContestRibbon")
		assert_eq([events.party[1]["ribbons"]["beauty"], scripts.run("HasMonWonThisContestBefore")], [3, 0], game)
		_finish(0)
		for time: int in 2:
			scripts.run("GiveMonContestRibbon")
		assert_eq([events.party[1]["ribbons"]["beauty"], scripts.run("HasMonWonThisContestBefore")], [4, 1], game)


func test_the_artist_waits_for_a_master_who_won_with_eight_hundred_points() -> void:
	for row: Array in [[MASTER, 0, 800, 1], [MASTER, 0, 799, 0], [MASTER, 1, 900, 0], [2, 0, 900, 0]]:
		_stand(RomRegistry.EMERALD, row[0])
		scripts.run("TryEnterContestMon")
		_finish(row[1], row[2])
		scripts.run("ShouldReadyContestArtist")
		assert_eq(events.var_get(0x8004), row[3], str(row))
		assert_eq(scripts.run("GiveMonArtistRibbon"), row[3], str(row))
		assert_eq(scripts.run("GiveMonArtistRibbon"), 0, "One ribbon is all there is.")


func test_the_hall_is_told_who_everybody_is() -> void:
	_stand(RomRegistry.EMERALD)
	scripts.run("TryEnterContestMon")
	_finish(0)
	var strings: Array[String] = scripts.services.strings
	events.var_set(0x8006, 1)
	scripts.run("BufferContestTrainerAndMonNames")
	assert_eq([strings[0], strings[2]], [events.contest.seats[1].trainer, events.contest.seats[1].nickname])
	scripts.run("BufferContestWinnerTrainerName")
	scripts.run("BufferContestWinnerMonName")
	assert_eq([strings[2], strings[0]], ["MAY", "A"])
	scripts.run("GetContestWinnerId")
	scripts.run("GetContestPlayerId")
	assert_eq([events.var_get(0x8005), events.var_get(0x8004)], [Gen3Contest.PLAYER, Gen3Contest.PLAYER])
	scripts.run("SaveMuseumContestPainting")
	assert_eq(scripts.run("CountPlayerMuseumPaintings"), 1)
