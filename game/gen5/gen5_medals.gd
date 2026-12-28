class_name Gen5Medals
extends RefCounted
## The Medal Rally of Black 2 and White 2: what the player knows of each medal and the day it was given.

enum Status { UNKNOWN, HEARD, HINTED, EARNED, OBTAINED }
enum Count { HEARD, HINTED, EARNED, OBTAINED, NEXT_RANK, HINTABLE, MISSING, RANK }

const KEY: String = "medals"
const ALL: int = 255
const TYPE: int = 9 ## In a medal's entry of `medal_def`.
const HINT: int = 10
const FOR_ALL: int = 1
const DIAMOND_DUST: int = 101
const KINDS: Array[int] = [5, 10, 15, 20, 27] ## The first type after each of the five categories.
const KIND_ORDER: Array[int] = [4, 3, 1, 2, 0]
const RANKS: Array[int] = [50, 100, 150, 200, 201]
const TOP_RANK: int = 4
const FAVORITE: String = "favorite_medal" ## In [member Gen4State.extra], or [constant NO_MEDAL],
const EXPLAINED: String = "medal_manual" ## and whether the Medal Box has told of itself.
const NO_MEDAL: int = 0xFF


static func of(state: Gen4State) -> Dictionary: ## A medal's number to `[status, date, not looked at yet]`.
	return state.extra.get_or_add(KEY, {})


static func _row(state: Gen4State, medal: int) -> Array:
	var row: Array = of(state).get(str(medal), [Status.UNKNOWN, []])
	return row if row.size() > 2 else row + [0]


static func status(state: Gen4State, medal: int) -> Status:
	return _row(state, medal)[0]


static func date(state: Gen4State, medal: int) -> Array: ## Empty, or the year, the month and the day.
	return _row(state, medal)[1]


static func is_new(state: Gen4State, medal: int) -> bool:
	return bool(_row(state, medal)[2])


static func look_at(state: Gen4State, medal: int) -> void:
	of(state)[str(medal)] = _row(state, medal).slice(0, 2)


static func set_status(state: Gen4State, medal: int, to: Status, day: Array = []) -> void:
	var row: Array = _row(state, medal)
	of(state)[str(medal)] = [to, row[1] if day.is_empty() else day, int(row[2] or to in [Status.HEARD, Status.OBTAINED])]


static func shown(state: Gen4State, medal: int) -> Status: ## In the Medal Box, where one that Mr. Medal has yet to hand over is still a hint.
	var now: Status = status(state, medal)
	if now == Status.EARNED:
		return Status.UNKNOWN if date(state, medal).is_empty() else Status.HINTED
	return Status.UNKNOWN if now == Status.HEARD else now


static func favorite(state: Gen4State) -> int:
	return int(state.extra.get(FAVORITE, NO_MEDAL))


static func shade(data: GameData, rank_reached: int) -> int: ## Of the colours for each rank, of which Black 2 has a highest one of its own.
	return rank_reached + int(rank_reached == TOP_RANK and data.id == &"black2")


static func discover(state: Gen4State, medal: int) -> void:
	if status(state, medal) == Status.UNKNOWN:
		set_status(state, medal, Status.HEARD)


static func begin(state: Gen4State, files: Gen4Files, date: Dictionary) -> void: ## What everyone gets a hint about.
	for medal: int in hintable(files):
		if status(state, medal) == Status.UNKNOWN and files.member(&"medal_def", medal)[HINT] == FOR_ALL:
			set_status(state, medal, Status.HINTED, [date.year, date.month, date.day])


static func give(state: Gen4State, medal: int) -> void: ## Mr. Medal hands it over later.
	if status(state, medal) < Status.EARNED:
		set_status(state, medal, Status.EARNED)


static func how_many(state: Gen4State, wanted: Status) -> int:
	return of(state).values().filter(func(row: Array) -> bool: return int(row[0]) == wanted).size()


static func rank(state: Gen4State) -> int:
	return int(state.extra.get("medal_rank", 0))


static func count(state: Gen4State, what: Count, hintable: Array[int]) -> int:
	match what:
		Count.NEXT_RANK:
			return RANKS[rank(state)] if rank(state) < RANKS.size() else 1
		Count.MISSING:
			return ALL - how_many(state, Status.OBTAINED)
		Count.RANK:
			return rank(state)
		Count.HINTABLE:
			return hintable.filter(func(medal: int) -> bool: return status(state, medal) == Status.UNKNOWN).size()
	return how_many(state, what + 1 as Status)


static func hintable(files: Gen4Files) -> Array[int]: ## Whose hint Mr. Medal may give.
	var out: Array[int] = []
	for medal: int in files.count(&"medal_def"):
		if files.member(&"medal_def", medal)[HINT] != 0:
			out.append(medal)
	return out


static func kind_of(type: int) -> int: ## Of the five categories.
	return KINDS.bsearch(type, false)


static func best_kind(state: Gen4State, files: Gen4Files) -> int: ## The category the player has most of, for its size.
	var given := PackedInt32Array([0, 0, 0, 0, 0])
	var all := PackedInt32Array([0, 0, 0, 0, 0])
	for medal: int in files.count(&"medal_def"):
		var kind: int = kind_of(files.member(&"medal_def", medal)[TYPE])
		all[kind] += 1
		given[kind] += int(status(state, medal) == Status.OBTAINED)
	var best: float = 0.0
	var out: int = 0
	for kind: int in KIND_ORDER:
		if all[kind] > 0 and best < given[kind] / float(all[kind]):
			best = given[kind] / float(all[kind])
			out = kind
	return out
