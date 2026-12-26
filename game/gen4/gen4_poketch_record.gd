class_name Gen4PoketchRecord
extends RefCounted
## What a save keeps of the Pokétch (`poketch.c`), under `extra.poketch`. The scripts own `on` and `apps`; the rest
## appears when the watch first needs it.

enum App {
	DIGITAL_WATCH, CALCULATOR, MEMO_PAD, PEDOMETER, PARTY_STATUS, FRIENDSHIP_CHECKER, DOWSING_MACHINE, BERRY_SEARCHER, DAY_CARE_CHECKER,
	POKEMON_HISTORY, COUNTER, ANALOG_WATCH, MARKING_MAP, LINK_SEARCHER, COIN_TOSS, MOVE_TESTER, CALENDAR, DOT_ARTIST, ROULETTE, TRAINER_COUNTER,
	KITCHEN_TIMER, COLOUR_CHANGER, MATCHUP_CHECKER, STOPWATCH, ALARM_CLOCK,
}

const HIDDEN: int = 0x97C ## `FLAG_POKETCH_HIDDEN`
const MOST_STEPS: int = 99999
const COLOURS: int = 8
const HISTORY: int = 12
const DOTS: int = 120 ## Bytes of four dots each.
const MARKERS: Array[Array] = [[104, 152], [120, 152], [136, 152], [152, 152], [168, 152], [184, 152]]

var _kept: Dictionary
var _state: Gen4State


func _init(state: Gen4State) -> void:
	_state = state
	_kept = of(state)


static func of(state: Gen4State) -> Dictionary: ## The one record.
	return complete(state.extra.get_or_add("poketch", {}))


static func complete(row: Dictionary) -> Dictionary: ## [param row], what it lacks being as `Poketch_Init` leaves it.
	row.merge({
		"on": false, "apps": [], "app": App.DIGITAL_WATCH, "colour": 0, "steps": 0, "alarm": [0, 0, 0], "marks": 0, "month": 1, "markers": MARKERS.duplicate(true), "history": [],
	})
	if not App.DIGITAL_WATCH in row.apps:
		row.apps.push_front(App.DIGITAL_WATCH)
	return row


func worn() -> bool: ## The watch is on the lower screen, not the cover that stands for it.
	return bool(_kept.on) and not _state.flag(HIDDEN)


func has(app: int) -> bool:
	return app in _kept.apps


func app() -> int:
	return clampi(int(_kept.app), 0, App.size() - 1)


func turn(by: int) -> int: ## `Poketch_IncrementAppID` and `Poketch_DecrementAppID`: the next one owned.
	var at: int = app()
	for _step: int in App.size():
		at = posmod(at + by, App.size())
		if has(at):
			break
	_kept.app = at
	return at


func colour() -> int:
	return clampi(int(_kept.colour), 0, COLOURS - 1)


func set_colour(number: int) -> void:
	_kept.colour = number


func steps() -> int:
	return int(_kept.steps)


func set_steps(count: int) -> void: ## Nothing is counted before the pedometer is owned.
	if has(App.PEDOMETER):
		_kept.steps = count if count <= MOST_STEPS else 0


func alarm() -> Array: ## `[set, hour, minute]`
	return _kept.alarm


func set_alarm(hour: int, minute: int) -> void:
	_kept.alarm = [1, hour, minute]


func marked(month: int, day: int) -> bool:
	return int(_kept.month) == month and int(_kept.marks) >> (day - 1) & 1 != 0


func mark(month: int, day: int, on: bool) -> void: ## Only one month's marks are kept.
	var before: int = int(_kept.marks) if int(_kept.month) == month else 0
	_kept.month = month
	_kept.marks = before | 1 << (day - 1) if on else before & ~(1 << (day - 1))


func marker(index: int) -> Vector2i:
	return Vector2i(_kept.markers[index][0], _kept.markers[index][1])


func set_marker(index: int, at: Vector2i) -> void:
	_kept.markers[index] = [at.x & 0xFF, at.y & 0xFF]


func dots() -> PackedByteArray: ## Empty until the player drew.
	return Marshalls.base64_to_raw(String(_kept.get("dots", "")))


func set_dots(bytes: PackedByteArray) -> void:
	_kept.dots = Marshalls.raw_to_base64(bytes)


func history() -> Array: ## `[species, form]`, the oldest first.
	return _kept.history


static func remember(state: Gen4State, mon: Dictionary) -> void: ## `Poketch_PokemonHistoryEnqueue`
	var list: Array = of(state).history
	list.append([int(mon["species"]), int(mon.get("form", 0))])
	if list.size() > HISTORY:
		list.pop_front()
