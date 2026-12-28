class_name Gen5Funfest
extends RefCounted
## The sequels' Funfest Missions (`system_link_festival.c`), hosted by a player alone: which there are, their clock and what they bring.

enum Kind { NONE, PHENOMENA, DISGUISED, ERRANDS, SPARKLES, PEOPLE }
enum Event { ## What is done, as the missions' own log numbers it; from the phenomena on it may count.
	STARTED = 1, WENT = 3, BEATEN = 5, CAUGHT, TRAINER_BEATEN = 9,
	PHENOMENON_BEATEN = 19, PHENOMENON_CAUGHT, DISGUISED_BEATEN, DISGUISED_CAUGHT, SPARKLE, BELL, WING, DUST, HATCHED, FISHED, GROTTO, PEOPLE
}
enum Version { BOTH, WHITE, BLACK, NEVER } ## Those above come with a download.
enum Bonus { NONE, TIME, SCORE }

const RECORD: String = "funfest" ## In [member Gen4State.extra].
const COUNT: int = 55
const HEAD: int = 4
const ROW: int = 40
const LEVELS_AT: int = 24
const SECRET_LEVEL: int = 3 ## Only a code on the buttons brings it.
const FIRST: int = 0 ## The mission everybody begins with, alone on the list until it was cleared.
const LAST_GIFT: int = 44 ## Its medal does not ask for this one.
const VISITED: int = 0x986
const VISIT: int = 0x404D ## A variable: how the first mission went.
const DISGUISES: Vector2i = Vector2i(0x3A1, 12) ## Flags of those that lie about like items: they are all back.
const MOST: int = 9999
const MOST_SECONDS: int = 3599
const EXTRA_SECONDS: Array[int] = [0, 30, 60, 180]
const MOST_ITEMS: int = 99
const MOST_LEVEL: int = 999
const MOST_LEVELS: int = 10 ## At once.
const MOST_POINTS: int = 1000
const HOSTED: Dictionary[int, int] = {10: 225, 50: 226} ## Medals by how often.
const SCORED: Dictionary[int, int] = {100: 223, 1000: 224}
const COMPLETED: Dictionary[int, int] = {30: 229, 100: 230}
const EVERY_MISSION: int = 231
const TEXTS: int = 412
const TEXT_OVER: int = 1
const TEXT_RETIRED: int = 3
const TEXT_TITLE: int = 8
const TEXT_TIME: int = 11
const TEXT_SECONDS: int = 12
const TEXT_GOAL: int = 13
const FANFARE: StringName = &"SEQ_ME_MISSION_START"
const START_WAIT: int = 70
const LEAVE_WAIT: int = 30
const MOST_LOGGED: int = 30
const ABOUT_ITEMS: Array[int] = [Event.SPARKLE, Event.WING, Event.DUST, 31, 33, 37] ## What the log's other values are are species.
const TIME_IS_UP: int = 105 ## The scene over the land that says so.

var on: Dictionary = {} ## The mission that runs, which no save keeps: [method mission] and what [method prepare] adds, `read` being how much of `log` was seen.
var places: Gen5FunfestPlaces
var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field
	places = Gen5FunfestPlaces.new(field, self)


func record() -> Dictionary:
	return record_in(_field.state)


static func record_in(state: Gen4State) -> Dictionary:
	return state.extra.get_or_add(RECORD, {"missions": {}, "hosted": 0, "completed": 0, "players": 0, "points": [0, 0], "levels": [0, 0]})


func record_of(number: int) -> Dictionary:
	return mission_in(_field.state, number)


static func mission_in(state: Gen4State, number: int) -> Dictionary: ## `level`: the highest cleared, from 1.
	return (record_in(state).missions as Dictionary).get_or_add(str(number), {"level": 0, "count": 0, "best": 0, "seen": false})


func _side() -> int: ## White 2 raises the first of the two levels, Black 2 the second.
	return int(_field.data.id == RomRegistry.BLACK2)


func mission(number: int, level: int) -> Dictionary: ## `FunfestMission_Load`
	var heads: PackedByteArray = _field.files.member(&"fmission_data", 0)
	var rows: PackedByteArray = _field.files.member(&"fmission_data", 1)
	var at: int = number * ROW
	var step: int = at + LEVELS_AT + level * 4
	return {
		"number": number, "level": level, "kind": heads[number * HEAD], "version": heads[number * HEAD + 1], "clears": heads.decode_u16(number * HEAD + 2),
		"stops": rows[at] != 0, "extra": EXTRA_SECONDS[rows[at + 2] & 3], "bonus": rows[at + 3], "extra_item_count": rows[at + 4], "unit": rows[at + 5],
		"title": rows[at + 6], "text": rows[at + 7], "extra_item": rows.decode_u16(at + 8), "target": rows.decode_u16(at + 10),
		"variant": rows.decode_u16(at + 12), "item": rows.decode_u16(at + 14), "opened_by": rows.decode_u16(at + 16), "needs": rows.decode_u16(at + 18),
		"stages": rows.decode_u32(at + 20), "seconds": rows.decode_u16(step), "goal": rows[step + 2], "item_count": rows[step + 3],
	}


func offers(number: int) -> bool: ## `MonolithMission_IsAvailable`
	var state: Gen4State = _field.state
	if state.flag(VISITED) == (number == FIRST):
		return false
	var row: Dictionary = mission(number, 0)
	if row.version not in [Version.BOTH, Version.WHITE + _side()]:
		return false
	return (row.opened_by == 0 or state.flag(row.opened_by)) and (row.needs == 0 or state.flag(row.needs))


func offered() -> Array[Dictionary]: ## For the page: `{number, title, texts, seconds, goals, items, open, cleared, new}`, the lists by level.
	var out: Array[Dictionary] = []
	for number: int in COUNT if _field.family == Gen5Layout.SECOND else 0:
		if not offers(number):
			continue
		var row: Dictionary = {"number": number, "texts": [], "seconds": [], "goals": [], "items": []}
		for level: int in SECRET_LEVEL + 1:
			var one: Dictionary = mission(number, level)
			row.merge({"kind": one.kind, "unit": one.unit, "target": one.target, "title": title(one)})
			row.texts.append(words(one, one.text))
			row.seconds.append(one.seconds)
			row.goals.append(one.goal)
			row.items.append([one.item, one.item_count])
		var known: Dictionary = record_of(number)
		out.append(row.merged({"open": mini(int(known.level), SECRET_LEVEL - 1), "cleared": int(known.level), "new": not known.seen}))
	return out


func words(row: Dictionary, message: int) -> String:
	var species: bool = row.kind in [Kind.PHENOMENA, Kind.DISGUISED] and row.target != 0
	var about: String = _field.host.word(&"species_names", row.target) if species else ""
	return Gen4Text.filled(_field.host.word(&"funfest_missions", message), {0: about, 1: str(row.goal)})


func title(row: Dictionary) -> String:
	return words(row, row.title)


func running() -> bool: ## It has begun, though its clock may still stand.
	return not on.is_empty()


func prepare(number: int, level: int) -> void: ## `LinkFestival_StartMission`: chosen on the stone.
	var seed: int = (_field.state.random as Gen5Random).draw()
	on = mission(number, level).merged({"score": 0, "seed": seed, "since": -1, "gained": 0, "log": [], "read": 1, "town": -1})
	record_of(number).seen = true
	places.forget()


func _now() -> int:
	return Time.get_unix_time_from_datetime_dict(_field.clock.now.call())


func seconds_left() -> int:
	if on.since < 0:
		return on.seconds
	var passed: int = _now() - int(on.since)
	return maxi(on.seconds - passed, 0) if passed >= 0 else 0


func over() -> bool: ## `LinkFestival_IsMissionOver`
	return running() and on.since >= 0 and (on.stops and on.score >= on.goal or seconds_left() == 0)


func tell(event: int, value: int = 0) -> void: ## `GameBeaconSystem_AddMissionScore`: something was done that the mission may count.
	if not running():
		return
	var counts: bool = _counts(event, value)
	if counts:
		_score()
	_note(event, _field.host.word(&"item_names" if event in ABOUT_ITEMS else &"species_names", value), counts)


func _score() -> void:
	on.score = mini(on.score + 1, MOST)
	var more: int = mini(on.extra, MOST_SECONDS - on.seconds)
	on.seconds += more
	on.gained += more


func _note(event: int, about: String, counts: bool) -> void: ## `FunfestMissionLog_Add`
	var log: Array = on.log
	log.append({"event": event, "about": about, "counts": counts, "score": on.score})
	if log.size() > MOST_LOGGED:
		log.pop_front()
		on.read = maxi(on.read - 1, 0)


func _counts(event: int, value: int) -> bool:
	match on.kind:
		Kind.PHENOMENA:
			return event in [Event.PHENOMENON_BEATEN, Event.PHENOMENON_CAUGHT] and on.target in [0, value]
		Kind.DISGUISED:
			return event in [Event.DISGUISED_BEATEN, Event.DISGUISED_CAUGHT]
		Kind.ERRANDS:
			return event - Event.BELL == on.target
		Kind.SPARKLES:
			return event == Event.SPARKLE
	return event - Event.PEOPLE == on.target


func after_battle(setup: Dictionary, results: Dictionary) -> void: ## In the wild, whoever was beaten or caught.
	if not running():
		return
	if setup.kind != Gen5FieldBattles.Kind.WILD:
		if int(results.get("result", 0)) == Gen5FieldBattles.Result.VICTORY:
			tell(Event.TRAINER_BEATEN)
		return
	var disguised: bool = int(setup.get("flags", 0)) & Gen5FieldBattles.DISGUISED != 0
	var beaten: Event = Event.PHENOMENON_BEATEN if setup.get("phenomenon", false) else Event.DISGUISED_BEATEN if disguised else Event.BEATEN
	var caught: int = int((results.get("caught", {}) as Dictionary).get("species", 0))
	for species: int in results.get("beaten", _beaten(setup, results, caught)):
		tell(beaten, species)
	if caught != 0:
		tell(beaten + 1, caught)


static func _beaten(setup: Dictionary, results: Dictionary, caught: int) -> Array[int]:
	var out: Array[int] = []
	if caught == 0 and int(results.get("result", 0)) != Gen5FieldBattles.Result.VICTORY:
		return out
	for mon: Dictionary in setup.wild:
		out.append(int(mon.species))
	out.erase(caught)
	return out


func stronger() -> int: ## `FMGimmick_BoostPartyLevels`: how many levels more the people of a mission's fights have.
	return mini(on.score, 30) if running() and on.kind == Kind.PEOPLE and on.target == Gen5FunfestPlaces.Task.BATTLE else 0


func enter_zone() -> void:
	if not running():
		return
	places.enter_zone()
	var town: int = int(_field.header["parent"])
	if on.since >= 0 and town != on.town:
		_note(Event.WENT, _field.host.word(&"locations", int(_field.header_of(town)["label"])), false)
	on.town = town


func check(stepped: bool) -> bool: ## Whether something of the mission's begins now, before the player goes on.
	if not running():
		return false
	if over():
		_field.run_task(finish)
		return true
	return stepped and places.pick_up()


func summary() -> Array[String]: ## `FunfestMission_Print`: its lines on the window at the start.
	var time: int = on.seconds
	var clock: String = _field.line(TEXTS, TEXT_TIME if time >= 60 else TEXT_SECONDS)
	return [
		Gen4Text.filled(_field.line(TEXTS, TEXT_TITLE), {0: title(on)}), words(on, on.text), Gen4Text.filled(clock, {2: str(time / 60), 3: str(time % 60)}),
		Gen4Text.filled(_field.line(TEXTS, TEXT_GOAL + on.unit), {4: str(on.goal)}),
	]


func start() -> void: ## `EventFunfestMission_Callback`: a task of the stone's script.
	_note(Event.STARTED, "", true)
	var known: Dictionary = record()
	known.hosted = mini(int(known.hosted) + 1, MOST)
	_reward(HOSTED, known.hosted)
	if on.kind == Kind.DISGUISED:
		for flag: int in DISGUISES.y:
			_field.state.set_flag(DISGUISES.x + flag, false)
	_field.put({"kind": "fanfare", "id": FANFARE})
	await _field.ask({"kind": "screen", "screen": "mission", "lines": summary(), "mission": on})
	(_field.puzzle as Gen5FieldPuzzleEntralink).start_mission()
	await _field.wait(START_WAIT)
	(_field.puzzle as Gen5FieldPuzzleEntralink).leave_mission()
	await _field.wait(LEAVE_WAIT)
	_field.music.mission = true
	await Gen5Entralink.leave(_field)
	begin()


func begin() -> void: ## The clock goes.
	on.since = _now()


func finish() -> void: ## `EventFestival_Callback`: its results, and the field goes on without it.
	var results: Dictionary = settle()
	_field.crowd.set_paused(true)
	await _field.scenes.start(&"effect", {"number": TIME_IS_UP})
	await _tell(TEXT_OVER)
	await _field.changes.cover(Gen5FieldChanges.Look.WHITE)
	stop()
	await _field.ask({"kind": "screen", "screen": "mission_results", "leaves": true}.merged(results))
	await _field.changes.uncover(Gen5FieldChanges.Look.WHITE)
	_field.crowd.set_paused(false)


func retire() -> void: ## As the player chose on the lower screen: nothing is given.
	_field.crowd.set_paused(true)
	await _tell(TEXT_RETIRED)
	await _field.changes.cover(Gen5FieldChanges.Look.WHITE)
	stop()
	await _field.changes.uncover(Gen5FieldChanges.Look.WHITE)
	_field.crowd.set_paused(false)


func _tell(line: int) -> void:
	await _field.ask({"kind": "say", "window": &"system", "text": _field.line(TEXTS, line)})
	_field.put({"kind": "close_window", "window": &"system"})


func stop() -> void: ## Nothing of it is left in the zone, and the zone has its own song again.
	if not running():
		return
	places.clear()
	on = {}
	_field.music.mission = false
	_field.music.change_to(_field.zone)


func settle() -> Dictionary: ## `FunfestMissionLogFApp_EndMission`: for the page, with everything given.
	var state: Gen4State = _field.state
	var known: Dictionary = record_of(on.number)
	var out: Dictionary = {
		"mission": on, "title": title(on), "score": on.score, "goal": on.goal, "seconds": seconds_left(), "cleared": on.score >= on.goal,
		"new_count": on.score > int(known.count), "new_best": on.score > int(known.best), "item": 0, "item_count": 0, "extra_item": 0, "extra_item_count": 0,
		"levels": 0, "side": _side(),
	}
	if on.number == FIRST and not state.flag(VISITED):
		state.set_flag(VISITED)
		state.set_variable(VISIT, 2 + int(out.cleared))
	record().players = maxi(int(record().get("players", 0)), 1)
	known.count = maxi(int(known.count), on.score)
	known.best = maxi(int(known.best), on.score)
	_reward(SCORED, on.score)
	if not out.cleared:
		return out
	known.level = maxi(int(known.level), mini(on.level + 1, SECRET_LEVEL + 1))
	if on.clears != 0:
		state.set_flag(on.clears)
	out.merge({"item": on.item, "item_count": on.item_count + bonus(on, out.seconds)}, true)
	if on.bonus == Bonus.SCORE and on.level >= 2 and on.score >= on.goal * 2 and on.extra_item_count != 0:
		out.merge({"extra_item": on.extra_item, "extra_item_count": on.extra_item_count}, true)
	out.item_count = _hand_over(out.item, out.item_count)
	out.extra_item_count = _hand_over(out.extra_item, out.extra_item_count)
	out.levels = _raise(on.score)
	_complete()
	return out


func _hand_over(item: int, amount: int) -> int: ## As many of them as the Bag has room for.
	var held: int = Gen4Bag.count(_field.data, _field.state, item) if item != 0 else 0
	var given: int = mini(amount, Gen4Bag.most_of(_field.data, Gen4Bag.pocket_of(_field.data, item)) - held) if item != 0 else 0
	return given if given > 0 and Gen4Bag.add(_field.data, _field.state, item, given) else 0


static func bonus(row: Dictionary, seconds: int) -> int: ## Items beyond those promised, for the time left or for the score.
	match row.bonus:
		Bonus.TIME:
			return mini(int(seconds * (row.level + 1) / 45.0) + row.score, MOST_ITEMS)
		Bonus.SCORE:
			return mini(row.score * (row.level + 1) / 3, MOST_ITEMS)
	return 0


func _raise(points: int) -> int: ## The player's level for Pass Powers of their game's colour.
	var known: Dictionary = record()
	var gained: Vector2i = level_up(int(known.levels[_side()]), mini(int(known.points[_side()]) + points, MOST_POINTS))
	var before: int = int(known.levels[_side()])
	known.levels[_side()] = mini(before + gained.x, MOST_LEVEL)
	known.points[_side()] = gained.y
	return known.levels[_side()] - before


static func level_up(level: int, points: int) -> Vector2i: ## Levels gained, and the points left.
	var gained: int = 0
	while points >= mini((level + gained + 1) * 5, 50):
		points -= mini((level + gained + 1) * 5, 50)
		gained += 1
	return Vector2i(gained, points) if gained < MOST_LEVELS else Vector2i(MOST_LEVELS, 0)


func _complete() -> void:
	var known: Dictionary = record()
	known.completed = mini(int(known.completed) + 1, MOST)
	_reward(COMPLETED, known.completed)
	for number: int in range(1, COUNT):
		var version: int = mission(number, 0).version
		if version in [Version.BOTH, Version.WHITE + _side()] and number != LAST_GIFT and int(record_of(number).level) == 0:
			return
	Gen5Medals.give(_field.state, EVERY_MISSION)


func _reward(medals: Dictionary[int, int], amount: int) -> void:
	for least: int in medals:
		if amount >= least:
			Gen5Medals.give(_field.state, medals[least])
