class_name Gen5MemoryLink
extends RefCounted
## What a journey through Black or White leaves in one of the sequels (`memory_link_savedata.c`), and the memories that this opens.

enum Part { EVENTS, SHOWS, CHAMPIONS } ## Each remembers whose journey it is from.

const RECORD: String = "memory_link" ## `{players: [{id, name, gender, game} or {}], flags, vars, props, total, shows, team}`
const JOINED: String = "joined" ## In [constant Gen5Musical.RECORD]: the props of the other journey are among one's own.
const HAPPENED: Dictionary[int, bool] = {2400: true, 2401: true, 2427: true, 681: false, 682: false, 683: false, 684: false, 685: false} ## Flags there, one for each bit.
const BADGES_FROM: int = 8 ## The bits after them.
const VARS: Array[int] = [0x4030, 0x408E, 0x40BC]
const NEVER_EMPTY: int = 1 ## Of those: a 0 says nothing.
const OF_SHOWS: int = -1
const OPENED_BY: Array[int] = [8, 13, 0, 15, 12, 0, OF_SHOWS, 0] ## A bit for each memory.
const TOLD: int = 0x4045 ## The first memory's variable: 1 once it was heard.

var record: Dictionary
var _state: Gen4State


func _init(state: Gen4State) -> void:
	_state = state
	record = state.extra.get(RECORD, nothing())


static func nothing() -> Dictionary:
	return {"players": [{}, {}, {}], "flags": 0, "vars": [0, 0, 0], "props": [], "total": 0, "shows": 0, "team": []}


static func summary(from: Gen4State) -> Dictionary: ## `WBSaveConvert_Create`: [method nothing] of a journey through Black or White, with its `player`.
	var out: Dictionary = nothing()
	out["player"] = {"id": from.trainer_id, "name": from.player_name, "gender": from.gender, "game": String(from.game)}
	var bit: int = 0
	for flag: int in HAPPENED:
		out["flags"] |= int(from.flag(flag) == HAPPENED[flag]) << bit
		bit += 1
	out["flags"] |= (from.badges & 0xFF) << BADGES_FROM
	out["vars"] = VARS.map(from.variable)
	var musical: Dictionary = from.extra.get(Gen5Musical.RECORD, {})
	for name: String in ["props", "total", "shows"]:
		out[name] = Gen3Mon.integers(musical.get(name, out[name]))
	var halls: Array = from.extra.get("hall_of_fame", [])
	out["team"] = Gen3Mon.integers(from.extra.get("first_team", halls[0] if not halls.is_empty() else {}).get("team", []))
	return out


func _news(from: Dictionary) -> Array[Part]: ## What [param from] has that is not known yet.
	var out: Array[Part] = []
	var vars: Array = range(VARS.size()).filter(func(index: int) -> bool: return int(record["vars"][index]) == 0 and int(from["vars"][index]) != 0)
	if int(from["flags"]) & ~int(record["flags"]) != 0 or not vars.is_empty():
		out.append(Part.EVENTS)
	if int(from["shows"]) != 0 and not joined():
		var own: Array = _own_props()
		if own.size() == Gen5Musical.PROPS or own != _sorted(from["props"]):
			out.append(Part.SHOWS)
	if int(from["flags"]) & 1 != 0 and JSON.stringify(from["team"]) != JSON.stringify(Gen3Mon.integers(record["team"])):
		out.append(Part.CHAMPIONS)
	return out


func is_same(from: Dictionary) -> bool: ## `MemoryLinkSave_CanMerge`: nothing would come to belong to somebody else.
	var players: Array = record["players"]
	return players.all(func(player: Dictionary) -> bool: return player.is_empty()) or \
			_news(from).all(func(part: Part) -> bool: return Gen3Mon.integers(players[part]) == from["player"])


func link(from: Dictionary) -> bool: ## `MemoryLinkSave_Merge`: whether a memory opens.
	var before: Array[int] = opened()
	var news: Array[Part] = _news(from)
	record = _state.extra.get_or_add(RECORD, record)
	record["flags"] = int(record["flags"]) | int(from["flags"])
	for index: int in VARS.size():
		if index != NEVER_EMPTY or int(from["vars"][index]) != 0:
			record["vars"][index] = from["vars"][index]
	if Part.SHOWS in news:
		for name: String in ["props", "total", "shows"]:
			record[name] = from[name]
	if Part.CHAMPIONS in news:
		record["team"] = from["team"]
	for part: Part in news:
		record["players"][part] = from["player"]
	return opened() != before


func has_flag(index: int) -> bool:
	return int(record["flags"]) >> index & 1 != 0


func opened() -> Array[int]:
	var out: Array[int] = []
	for memory: int in OPENED_BY.size():
		if not player(Part.SHOWS).is_empty() if OPENED_BY[memory] == OF_SHOWS else has_flag(OPENED_BY[memory]):
			out.append(memory)
	return out


func was_told(memory: int) -> bool:
	return _state.variable(TOLD + memory) == 1


func listed() -> Array[int]: ## The memories that the list names.
	var open: Array[int] = opened()
	var out: Array[int] = []
	for memory: int in OPENED_BY.size():
		if memory in open or was_told(memory):
			out.append(memory)
	return out


func player(part: int) -> Dictionary: ## Empty while nobody's journey gave it.
	return record["players"][part] if part < Part.size() else {}


func joined() -> bool:
	return bool((_state.extra.get(Gen5Musical.RECORD, {}) as Dictionary).get(JOINED, false))


func _own_props() -> Array:
	return _sorted((_state.extra.get(Gen5Musical.RECORD, Gen5Musical.fresh()) as Dictionary)["props"])


static func _sorted(props: Array) -> Array:
	var out: Array = Gen3Mon.integers(props)
	out.sort()
	return out


func join_props(musical: Gen5Musical) -> bool: ## Whether one was missing.
	var missing: Array = _sorted(record["props"]).filter(func(prop: int) -> bool: return not musical.has(prop))
	missing.map(musical.add)
	musical.record[JOINED] = true
	return not missing.is_empty()
