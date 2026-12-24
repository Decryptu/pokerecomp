class_name Gen3ContestSpecials
extends Gen3Specials # contest_util.c's half that the lobby, the hall and the museum run. The link's own rows have nobody to answer them.

const ROWS: Dictionary = {
	"TryEnterContestMon": [&"_enter"], "HasMonWonThisContestBefore": [&"_has_won"], "GiveMonContestRibbon": [&"_give_ribbon"], "GiveMonArtistRibbon": [&"_give_artist_ribbon"],
	"ShouldReadyContestArtist": [&"_artist_waits"], "SaveMuseumContestPainting": [&"_give_portrait"], "CountPlayerMuseumPaintings": [&"_count_portraits"],
	"GetContestWinnerId": [&"_winner"], "GetContestPlayerId": [&"_player"],
	"BufferContestWinnerTrainerName": [&"_name_winner", 2, &"trainer"], "BufferContestWinnerMonName": [&"_name_winner", 0, &"nickname"], "BufferContestTrainerAndMonNames": [&"_name_contestant"],
	"GetContestMonCondition": [&"_condition"], "SetContestTrainerGfxIds": [&"_dress"],
	"ShowContestEntryMonPic": [&"_show_entry"], "HideContestEntryMonPic": [&"_hide_entry"], "GetContestMultiplayerId": [&"result", ALONE], "GenerateContestRand": [&"_random"],
	"IsContestDebugActive": [&"_no"], "IsWirelessContest": [&"_no"], "IsContestWithRSPlayer": [&"_no"], "SetLinkContestPlayerGfx": [&"_no"], "ClearLinkContestFlags": [&"_no"], "LoadLinkContestPlayerPalettes": [&"_no"],
	"LinkContestTryShowWirelessIndicator": [&"_no"], "LinkContestTryHideWirelessIndicator": [&"_no"],
}
const VAR_RANK: int = 0x8010
const VAR_CATEGORY: int = 0x8011
const ALONE: int = 4 # What `GetMultiplayerId` never gives.
const ARTIST_POINTS: int = 800
const PICTURE := Vector2i(10, 3)


func rows() -> Dictionary:
	return {} if engine == &"firered" else ROWS


func _no() -> int:
	return 0


func _category() -> int:
	return events.var_get(VAR_CATEGORY)


func _rank() -> int:
	return events.var_get(VAR_RANK)


func _mon() -> Dictionary:
	return events.party[events.contest_slot]


func _enter() -> void: # Whoever is an egg or has fainted is turned away by the script, after the others were drawn.
	var fits: int = Gen3Contest.entry(_mon(), _category(), _rank())
	if fits != Gen3Contest.Entry.BARRED:
		var contest := Gen3Contest.new(data, events.random, _category(), _rank())
		contest.invite(data, events.flag_get(Gen3Television.GAME_CLEAR[engine]))
		contest.enter(_mon(), events.player_name, events.gender)
		contest.party_index = events.contest_slot
		events.contest = contest
	result(fits)


func _ribbon() -> int:
	return int(_mon().get("ribbons", {}).get(Gen3Ribbons.CONTESTS[_category()], 0))


func _has_won() -> int:
	return int(_ribbon() > _rank())


func _give_ribbon() -> void:
	if _player_place() == 0 and _ribbon() <= _rank() and _ribbon() < Gen3Ribbons.RANKS:
		(_mon().get_or_add("ribbons", {}) as Dictionary)[Gen3Ribbons.CONTESTS[_category()]] = _ribbon() + 1


func _player_place() -> int:
	return events.contest.seats[Gen3Contest.PLAYER].place


func _is_art() -> bool:
	return _player_place() == 0 and _rank() == Gen3Ribbons.RANKS - 1 and events.contest.seats[Gen3Contest.PLAYER].points >= ARTIST_POINTS


func _artist_waits() -> void:
	events.var_set(0x8004, int(_is_art()))


func _give_artist_ribbon() -> int:
	var ribbons: Dictionary = _mon().get_or_add("ribbons", {})
	if int(ribbons.get("artist", 0)) != 0 or not _is_art():
		return 0
	ribbons["artist"] = 1
	return 1


func _give_portrait() -> void:
	Gen3ContestWinners.new(data, events).give(events.contest)


func _count_portraits() -> int:
	return Gen3ContestWinners.new(data, events).in_museum()


func _winner() -> void:
	events.var_set(0x8005, events.contest.winner())


func _player() -> void:
	events.var_set(0x8004, Gen3Contest.PLAYER)


func _name_winner(string: int, field: StringName) -> void:
	services.strings[string] = events.contest.seats[events.contest.winner()].get(field)


func _contestant() -> Gen3Contestant:
	return events.contest.seats[events.var_get(0x8006)]


func _name_contestant() -> void:
	services.strings[0] = _contestant().trainer
	services.strings[2] = _contestant().nickname
	events.var_set(0x8004, data.gen3_species_id(_contestant().species))


func _condition() -> void:
	events.var_set(0x8004, _contestant().first_points)


func _dress() -> void: # The three others, as the objects that take their looks from a variable.
	for seat: int in Gen3Contest.PLAYER:
		events.var_set(Gen3ObjectEvents.VAR_OBJ_GFX_ID_0 + seat, events.contest.seats[seat].graphics)


func _show_entry() -> void:
	requests.append({"kind": "picture", "at": PICTURE, "image": Gen3Pictures.mon(data, _contestant().row())})


func _hide_entry() -> void:
	requests.append({"kind": "picture", "at": Vector2i.ZERO, "image": null})


func _random() -> void:
	result(events.random.next() % events.var_get(Gen3ScriptServices.VAR_RESULT))
