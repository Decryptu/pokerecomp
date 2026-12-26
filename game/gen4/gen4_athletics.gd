class_name Gen4Athletics
extends RefCounted

## What the Pokéathlon Dome keeps of a player (`PokeathlonSave`), in `extra.pokeathlon`: `courses` (`{scores, total,
## mons}`, empty for one never won), `medals` (a bit for each course, by species), `solo` and `link` (each event's five
## best and how often it was entered), `firsts` (points by event of the last one won), `counters` and `statues` (whoever won last).

const KEY: String = "pokeathlon"
enum Course { SPEED, POWER, SKILL, STAMINA, JUMP }
const COURSES: int = 5
const EVENTS: int = 10
const TEAM: int = 3
const BEST: int = 5 ## Kept of each event.
const NONE: int = 0xFFFF ## No record.
const EVENTS_OF: Array[Array] = [[0, 1, 6], [3, 2, 9], [8, 9, 1], [7, 6, 3], [5, 4, 0]]
const HURDLES: int = 0 ## The one event that is run against the clock: the least is the best.
const RELAY: int = 6 ## In laps of 1024.
const HOUSE_MARKS: Array[int] = [3000, 35, 40, 80, 40, 350, 12288, 70, 30, 3] ## The Dome's own records, by event.
const TROPHY_MARKS: Array[int] = [2400, 50, 60, 130, 70, 500, 16384, 100, 55, 9]
const HOUSE_TEAM: Array = [[152, 0], [155, 0], [158, 0]] ## Whose the Dome's records are.
const GRADES: Array[int] = [420, 450] ## Points a course gives a trophy for.
const ALL_MEDALS: int = 0x1F
const TROPHIES: int = 10 ## Of each kind in the rooms of the Dome.
const MEDALIST_STEPS: Array[int] = [200, 150, 100, 75, 50, 25, 10, 5, 2, 1]
const POINT_STEPS: Array[int] = [4500, 4200, 4000, 3800, 3600, 3400, 3300, 3200, 3100, 3000]
const GOALS: Array[int] = [0xEF, 0xF0, 0xF1] ## Flags: a record in every course, a Pokémon with every medal, the Dome beaten in every event.
const MOST: int = 9999999
const MOST_FAME: int = 0xFFFF
const COUNTERS: int = 29
## `Pokeathlon_UnkSubStruct_B00`, word by word. One for each event stands between LINK_LAST and EVENT_LASTS.
enum Counter { MINUTES, JOINED, FIRSTS, LASTS, BONUSES, ORDERS, FAILED, JUMPS, POINTS, TACKLES, FALLS, DASHES, SWITCHES, IMPEDED, LINK_JOINED, LINK_FIRSTS, LINK_LASTS, EVENT_FIRSTS, EVENT_LASTS = 27, FAME }

var state: Gen4State


func _init(of: Gen4State) -> void:
	state = of


static func fresh() -> Dictionary: ## `PokeathlonSave_Init`
	var out: Dictionary = {"courses": [], "medals": {}, "solo": [], "link": [], "firsts": [], "counters": [], "statues": []}
	for course: int in COURSES:
		out["courses"].append({})
	for event: int in EVENTS:
		out["solo"].append({"rows": [], "times": 0})
		out["link"].append({"rows": [], "times": 0})
		out["firsts"].append(0)
	out["counters"].resize(COUNTERS)
	out["counters"].fill(0)
	return out


func kept() -> Dictionary: ## To be read.
	return state.extra.get(KEY, fresh())


func own() -> Dictionary: ## To be written.
	return state.extra.get_or_add(KEY, fresh())


func course(number: int) -> Dictionary:
	return kept()["courses"][number]


func total(number: int) -> int:
	return int(course(number).get("total", 0))


func grade(number: int) -> int: ## How many of its trophies the best of a course is worth.
	return GRADES.filter(func(mark: int) -> bool: return total(number) >= mark).size()


func medals(species: int) -> int:
	return int(kept()["medals"].get(species, 0))


func medalists() -> int: ## Species with every medal.
	return kept()["medals"].values().filter(func(bits: int) -> bool: return bits == ALL_MEDALS).size()


func all_medals() -> int:
	var out: int = 0
	for bits: int in kept()["medals"].values():
		for number: int in COURSES:
			out += bits >> number & 1
	return out


func rows(event: int, linked: bool = false) -> Array: ## The best first: `{score, mons}` with `[species, form]` rows, and whose they are when they were [param linked].
	return kept()["link" if linked else "solo"][event]["rows"]


func times(event: int, linked: bool = false) -> int:
	return int(kept()["link" if linked else "solo"][event]["times"])


func firsts(event: int) -> int:
	return int(kept()["firsts"][event])


static func beats(event: int, score: int, mark: int, equal: bool = false) -> bool:
	if score == NONE or equal and score == mark:
		return score != NONE
	return score < mark if event == HURDLES else score > mark


static func figures(event: int, score: int, places: int = 3) -> Dictionary: ## The words of a line that tells [param score]: seconds or laps with their tenths, or points.
	var parts := Vector2i(score, 0)
	if event == HURDLES:
		parts = Vector2i(score / 30, score % 30 * 10 / 30)
	elif event == RELAY:
		parts = Vector2i(score >> 10, (score & 0x3FF) * 10 >> 10)
	return {0: Gen4SummaryText.padded(parts.x, places), 1: str(parts.y)}


func has_trophy(event: int) -> bool: ## Whether the best score of an event passes the mark of its trophy.
	return not rows(event).is_empty() and beats(event, int(rows(event)[0]["score"]), TROPHY_MARKS[event], true)


func standings(event: int) -> Array: ## The five best alone, the Dome's own record (`house`) among them.
	var mine: Array = rows(event)
	var place: int = 0
	while place < mine.size() and beats(event, int(mine[place]["score"]), HOUSE_MARKS[event]):
		place += 1
	var out: Array = mine.duplicate()
	out.insert(place, {"score": HOUSE_MARKS[event], "mons": HOUSE_TEAM, "house": true})
	return out.slice(0, BEST)


func leads(event: int) -> bool: ## Whether the player is ahead of the Dome's own record.
	return not bool(standings(event)[0].get("house", false))


static func stars(count: int, steps: Array[int]) -> int: ## Of [constant TROPHIES].
	for index: int in steps.size():
		if count >= steps[index]:
			return TROPHIES - index
	return 0


func reached_goals() -> bool: ## Whether every kind of trophy is on show, and what the next asks for is told.
	return GOALS.all(func(id: int) -> bool: return state.flag(id))


func reach(goal: int, reached: bool) -> void: ## The flag of a goal, which stays once it is set.
	if reached:
		state.set_flag(goal)


func counter(number: int) -> int:
	if number == Counter.EVENT_FIRSTS:
		return range(EVENTS).reduce(func(sum: int, event: int) -> int: return sum + won(event), 0)
	return int(kept()["counters"][number])


func won(event: int) -> int: ## How often the player came first in it.
	return int(kept()["counters"][Counter.EVENT_FIRSTS + event])


func count(number: int, amount: int = 1, most: int = MOST) -> void:
	var counters: Array = own()["counters"]
	counters[number] = clampi(int(counters[number]) + amount, 0, most)
