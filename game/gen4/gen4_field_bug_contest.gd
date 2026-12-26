class_name Gen4FieldBugContest
extends RefCounted
## HeartGold's Bug-Catching Contest (`overlay_bug_contest.c`, `unk_0206D494.c`): one Pokémon of the party, twenty
## balls, twenty minutes and one catch to keep, which is judged with those of five others.

const ACTIVE: int = 0x993 ## `FLAG_SYS_BUG_CONTEST_ACTIVE`
const BALLS: int = 20
const MINUTES: int = 20
const TIME_UP: int = 10400
const BALLS_UP: int = 10401
const JUDGES: Dictionary = {"map": 96, "warp": -1, "x": 46, "z": 50, "way": Gen4Object.Way.NORTH}
const OTHERS: int = 5 ## The player is the one after them.
const NAMES: int = 10
const CATCHES: int = 8 ## Of each of those in `mushi_trainer.bin`, of which the day and the National Pokédex leave some.
const WILD: int = 10 ## In each set of `mushi_encount.bin`.
const ROW: int = 8
const EVERY_DAY: int = 7
const LOSER: int = 3
const PRIZES: Array[int] = [80, 229, 158, 295] ## The first's is drawn from the six stones that follow, or from four more.
const STONES: int = 6
const LATER_STONES: int = 107
const FADE: int = 20

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field
	field.clock.minutes_pass.append(func(past: int, _hour: int) -> void:
		if on():
			_kept()["minutes"] = int(_kept()["minutes"]) + past)


func on() -> bool:
	return _field.state.flag(ACTIVE) and not _kept().is_empty()


func _kept() -> Dictionary:
	return _field.memory.get("contest", {})


func caught() -> Dictionary: ## `{}` until something was.
	return _kept().get("caught", {})


func party_was_full() -> bool:
	return (_kept().get("party", []) as Array).size() >= Gen4State.MOST_PARTY


func minutes_left() -> int:
	var left: int = MINUTES - int(_kept().get("minutes", MINUTES))
	return left if left > 0 else 1


func time_up() -> bool: ## `FieldSystem_UpdateBugContest`
	if not on() or int(_kept()["minutes"]) < MINUTES:
		return false
	_field.run_script(TIME_UP)
	return true


# --- Before and after -----------------------------------------------------------------------------------------

func begin(weekday: int) -> void: ## `BugContest_New`: all but the first able Pokémon wait outside.
	var state: Gen4State = _field.state
	_field.memory.erase("contest")
	_field.clock.catch_up()
	var slot: int = maxi(state.party.find_custom(func(mon: Dictionary) -> bool: return not mon.egg and int(mon.hp) > 0), 0)
	var kept: Dictionary = {"party": state.party.duplicate(), "slot": slot, "minutes": 0, "caught": {},
		"set": weekday / 2 if _field.national_dex() else 0}
	kept["others"] = _opponents(weekday)
	state.party.assign([state.party[slot]])
	_field.memory["contest"] = kept
	_field.memory["sport_balls"] = BALLS


func end() -> void: ## `BugContest_Delete`: the others are back, and the catch joins them.
	var kept: Dictionary = _kept()
	if kept.is_empty():
		return
	var party: Array = kept["party"]
	party[int(kept["slot"])] = _field.state.party[0]
	_field.state.party.assign(party)
	if not caught().is_empty():
		_field.state.keep(caught())
	_field.memory.erase("contest")
	_field.memory.erase("sport_balls")


func _opponents(weekday: int) -> Array: ## `BugContest_InitOpponents`: `[who, species, score]`, no one twice.
	var random: Gen3Random = _field.state.random
	var table: PackedByteArray = _field.files.member(&"mushi_trainer.bin")
	var out: Array = []
	while out.size() < OTHERS:
		var who: int = random.next() % NAMES
		if out.any(func(row: Array) -> bool: return row[0] == who):
			continue
		var fitting: Array[int] = []
		for index: int in CATCHES:
			var row: int = (who * CATCHES + index) * ROW
			if (table[row] == 0 or _field.national_dex()) and (table[row + 1] >= EVERY_DAY or table[row + 1] == weekday):
				fitting.append(row)
		var at: int = fitting[random.next() % fitting.size()]
		var spread: int = table.decode_u16(at + 6)
		out.append([who, table.decode_u16(at + 2), random.next() % (spread * 2) - spread + table.decode_u16(at + 4)])
	return out


func registered(who: int) -> bool:
	return (_kept().get("others", []) as Array).any(func(row: Array) -> bool: return int(row[0]) == who)


# --- In the grass ----------------------------------------------------------------------------------------------

func _wild(index: int) -> Dictionary:
	var table: PackedByteArray = _field.files.member(&"mushi_encount.bin")
	var at: int = (int(_kept()["set"]) * WILD + index) * ROW
	return {"species": table.decode_u16(at), "low": table[at + 2], "high": table[at + 3], "above": table[at + 4], "score": table[at + 5]}


func somebody() -> Vector2i: ## `BugContest_GetEncounterSlot`: a species and its level.
	var random: Gen3Random = _field.state.random
	var roll: int = random.next() % 100
	for index: int in WILD:
		var row: Dictionary = _wild(index)
		if roll >= int(row["above"]):
			return Vector2i(row["species"], random.next() % (int(row["high"]) - int(row["low"]) + 1) + int(row["low"]))
	return Vector2i.ZERO


func meet(mon: Dictionary) -> void: ## `Task_BugContestEncounter`
	var battles: Gen4FieldBattles = _field.battles
	var own: Dictionary = battles.own({"method": &"contest", "safari_balls": int(_field.memory["sport_balls"]), "contest_mon": caught()})
	await battles.fight(Gen4BattleSetup.wild(own, mon, &"bug_contest"), false, _after)
	if not battles.won():
		await _carried_off()
	elif int(_field.memory["sport_balls"]) == 0 and battles.outcome() == Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON:
		_field.run_script(BALLS_UP)


func _after() -> void: ## Still in the dark: which catch to keep, and the way to the judges without one more ball.
	if _field.battles.outcome() == Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON:
		var new: Dictionary = _field.battles.results["caught"]
		if bool(await _field.ask({"kind": "bug_catch", "mon": new, "kept": caught()})):
			_kept()["caught"] = new
	elif int(_field.memory["sport_balls"]) == 0:
		await _field.change_map(JUDGES)


func _carried_off() -> void: ## `sub_0205298C`
	for mon: Dictionary in _field.state.party:
		Gen4Mon.heal(_field.data, mon)
	_field.state.set_flag(Gen4FieldFlags.PARTNER, false)
	_field.put({"kind": "fade_out_music", "frames": FADE, "volume": 0})
	await _field.wait(FADE)
	await _field.change_map(JUDGES)
	_field.play_music()
	await _field.warps.fade(false)
	_field.crowd.set_paused(false)


# --- The judges ------------------------------------------------------------------------------------------------

func judge() -> Dictionary: ## `BugContest_Judge`: `{place, prize}`, the place from 0.
	var scores: Array[int] = []
	for row: Array in _kept()["others"]:
		scores.append(int(row[2]))
	scores.append(points(caught()))
	var ranking: Array[int] = ranked(scores)
	var place: int = mini(ranking.find(OTHERS), LOSER)
	_kept().merge({"ranking": ranking, "scores": scores}, true)
	return {"place": place, "prize": _prize(place)}


static func ranked(scores: Array[int]) -> Array[int]: ## Its own way of sorting: of equals the later one wins, which moves the first.
	var out: Array[int] = []
	out.assign(range(scores.size()))
	for index: int in scores.size() - 1:
		var best: int = index
		for other: int in range(index + 1, scores.size()):
			if scores[out[other]] >= scores[out[best]]:
				best = other
		var moved: int = out[index]
		out[index] = out[best]
		out[best] = moved
	return out


func points(mon: Dictionary) -> int: ## `BugContest_JudgePlayerMon`
	if mon.is_empty():
		return 0
	for index: int in WILD:
		var row: Dictionary = _wild(index)
		if int(row["species"]) == int(mon["species"]):
			var talent: int = 0
			for value: Variant in mon["ivs"]:
				talent += int(value)
			return int(row["score"]) + int(mon["level"]) * 100 / int(row["high"]) + talent * 100 / (31 * 6) + int(mon["hp"]) * 100 / Gen4Mon.max_hp(mon)
	return 0


func _prize(place: int) -> int:
	if place > 0:
		return PRIZES[place]
	var drawn: int = _field.state.random.next() % 10 if _field.national_dex() else 0
	return PRIZES[0] + drawn if drawn < STONES else LATER_STONES + drawn - STONES


func finisher(place: int) -> Dictionary: ## `{who, species, score}`, `who` being [constant OTHERS] for the player.
	var who: int = int(_kept()["ranking"][place])
	var other: bool = who < OTHERS
	return {"who": int(_kept()["others"][who][0]) if other else OTHERS, "own": not other,
		"species": int(_kept()["others"][who][1]) if other else int(caught().get("species", 0)), "score": int(_kept()["scores"][who])}
