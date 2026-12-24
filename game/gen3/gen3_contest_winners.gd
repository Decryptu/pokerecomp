class_name Gen3ContestWinners
extends RefCounted # `gSaveBlock1Ptr->contestWinners`: whose portraits hang in the contest lobby and in Lilycove's museum.

const LOBBY: int = 6 # The lobby's, the newest first.
const MUSEUM: int = 8 # The museum's first, one for each category.
const SLOTS: int = 13
const CAPTIONS: int = 3
const ROW: int = 0x20 # `struct ContestWinner`.
const NICKNAME_LENGTH: int = 10
const TRAINER_LENGTH: int = 7

var _events: Gen3EventData
var _rows: Array


func _init(data: GameData, events: Gen3EventData) -> void:
	_events = events
	if events.contest_winners.is_empty():
		_hang_first(data)
	_rows = events.contest_winners


func _hang_first(data: GameData) -> void: # `ClearContestWinnerPicsInContestHall`: the portraits a new game starts with.
	var bytes: PackedByteArray = data.gen3_assets(&"contest").bytes("winners")
	for slot: int in SLOTS:
		var row: Dictionary = {}
		var at: int = slot * ROW
		if at + ROW <= bytes.size():
			row = {"personality": bytes.decode_u32(at), "ot_id": bytes.decode_u32(at + 4), "species": data.gen3_species_number(bytes.decode_u16(at + 8)), "category": bytes[at + 0xA],
				"nickname": Gen3Text.decode_fixed(data.id, bytes, at + 0xB, NICKNAME_LENGTH), "trainer": Gen3Text.decode_fixed(data.id, bytes, at + 0x16, TRAINER_LENGTH), "rank": bytes[at + 0x1E]}
		_events.contest_winners.append(row)


func at(slot: int) -> Dictionary:
	return _rows[slot]


func hang(contest: Gen3Contest) -> void: # `SaveContestWinner` for the lobby, whose oldest makes room.
	_caption(contest)
	for slot: int in range(LOBBY - 1, 0, -1):
		_rows[slot] = _rows[slot - 1]
	_rows[0] = _portrait(contest).merged({"category": contest.category})


func sketch(contest: Gen3Contest) -> Dictionary: # `CONTEST_SAVE_FOR_ARTIST`, which no slot keeps.
	return _portrait(contest).merged({"category": _caption(contest)})


func give(contest: Gen3Contest) -> bool: # To the museum, which takes only the player's.
	var caption: int = _caption(contest)
	if contest.winner() != Gen3Contest.PLAYER:
		return false
	_rows[MUSEUM + contest.category] = _portrait(contest).merged({"category": caption})
	return true


func in_museum() -> int: # `CountPlayerMuseumPaintings`.
	return _rows.slice(MUSEUM).filter(func(row: Dictionary) -> bool: return not row.is_empty()).size()


func _caption(contest: Gen3Contest) -> int: # Every save draws one, needed or not.
	return _events.random.next() % CAPTIONS + CAPTIONS * contest.category


func _portrait(contest: Gen3Contest) -> Dictionary:
	var best: Gen3Contestant = contest.seats[contest.winner()]
	return {"personality": best.personality, "ot_id": best.ot_id, "species": best.species, "nickname": best.nickname, "trainer": best.trainer, "rank": contest.rank}
