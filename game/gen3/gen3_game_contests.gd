class_name Gen3GameContests
extends RefCounted # The pages behind the script commands a contest has for itself: who enters, the appeals, the results and the portraits.

const FITTING: Array[int] = [Gen3Contest.Entry.FITS, Gen3Contest.Entry.OVER]

var game: Gen3Game
var events: Gen3EventData


func _init(session: Gen3Game) -> void:
	game = session
	events = session.events


func run(row: Dictionary) -> void:
	match String(row["kind"]):
		"choosecontestmon": _choose()
		"startcontest": _cover(&"contest")
		"showcontestresults": _cover(&"contest_results")
		"showcontestwinner", "showcontestpainting": _show_portrait(int(row["operands"][0]))


func _choose() -> void: # Anyone can be chosen; the script turns away who does not fit.
	var category: int = events.var_get(Gen3ContestSpecials.VAR_CATEGORY)
	var rank: int = events.var_get(Gen3ContestSpecials.VAR_RANK)
	game.cover(&"party", {"mode": "choose", "able": func(mon: Dictionary) -> bool: return Gen3Contest.entry(mon, category, rank) in FITTING}, _chosen)


func _chosen(answer: Dictionary) -> void:
	events.contest_slot = int(answer.get("party", Gen3GameSpecials.NOTHING_CHOSEN))
	events.var_set(Gen3ScriptHost.VAR_0X8004, events.contest_slot)
	game.back_to_script()


func _cover(page: StringName) -> void:
	game.cover(page, {"contest": events.contest}, _back)


func _back(_answer: Dictionary) -> void:
	game.back_to_script()


func _show_portrait(number: int) -> void: # `SetContestWinnerForPainting`; 0 is the artist's. The script has already darkened the field.
	var slot: int = number - 1
	var portrait: Dictionary = events.contest.portrait if slot < 0 else Gen3ContestWinners.new(game.data, events).at(slot)
	var place: StringName = Gen3ContestPainting.ARTIST if slot < 0 else Gen3ContestPainting.LOBBY if slot < Gen3ContestWinners.MUSEUM else Gen3ContestPainting.MUSEUM
	game.push(game.open(&"contest_painting", {"portrait": portrait, "place": place}), _back)
