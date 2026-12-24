class_name Gen3MatchCall
extends RefCounted # Whom Trainer's Eyes and MATCH CALL list, what their page says and, on Emerald, what they answer to a call.

enum Kind { NPC, TRAINER, WALLY, BIRCH, RIVAL, LEADER }

const NOBODY: int = Gen3Rematches.NOBODY
const ALWAYS: int = 0xFFFF
const REMATCH_CALLS: int = 0xFFFE # From here on a leader's four calls follow his next battle.
const REGISTERED_FLAGS: int = 0x15C # `TRAINER_REGISTERED_FLAGS_START`, one a rematch row: [member Gen3EventData.registered_trainers] is what this port keeps.
const WATTSON: int = 11 # His place among the contacts.
const LINES: int = 4
const CALLER_ROW: int = 20
const NATIONAL_DEX: int = 0x896
const COMPLETE_DEX: int = 200
const MYTHICAL: Array[int] = [385, 386]
const LAND_AND_WATER: Array[StringName] = [&"land", &"surf"]
const FRONTIER_TALK: Array = [ # `GetFrontierStreakInfo`: a facility and the topic its record is told under, in the order of the names.
	[Gen3Frontier.Site.TOWER, 3], [Gen3Frontier.Site.DOME, 4], [Gen3Frontier.Site.PALACE, 3], [Gen3Frontier.Site.ARENA, 3],
	[Gen3Frontier.Site.PIKE, 5], [Gen3Frontier.Site.FACTORY, 3], [Gen3Frontier.Site.PYRAMID, 6],
]

var rematches: Gen3Rematches
var _data: GameData
var _events: Gen3EventData
var _assets: Gen3Assets
var _regions: Gen3RegionMap
var _talked_of: int = 0 # `sBattleFrontierStreakInfo`: the row of [constant FRONTIER_TALK] a call is about.


func _init(data: GameData, events: Gen3EventData) -> void:
	_data = data
	_events = events
	_assets = data.gen3_assets(&"match_call")
	_regions = Gen3RegionMap.new(data)
	rematches = Gen3Rematches.new(data, events)


func contacts() -> Array[Dictionary]: # `title` and `name` as the list shows them, `section`, the rematch `row` and the special `contact`, -1 for none, and the page of `check_<check>`.
	return _beaten() if rematches.engine == &"ruby" else _known()


func _beaten() -> Array[Dictionary]: # Ruby: everybody beaten once, then the leaders and the League.
	var out: Array[Dictionary] = []
	for row: int in rematches.size():
		if rematches.registered(row):
			out.append(_trainer(rematches.team(row, 0), row, rematches.section_of(row)))
	var leaders: PackedByteArray = _assets.bytes("leaders")
	for index: int in leaders.size() / 4:
		if rematches.beaten(leaders.decode_u16(index * 4)):
			var leader: Dictionary = _trainer(leaders.decode_u16(index * 4), NOBODY, leaders.decode_u16(index * 4 + 2))
			leader["check"] = rematches.size() + index
			out.append(leader)
	return out


func _trainer(id: int, row: int, section: int) -> Dictionary:
	var trainer: Dictionary = _data.trainer(id)
	return {"title": String(trainer.get("class_name", "")), "name": String(trainer.get("name", "")), "section": section, "row": row, "contact": NOBODY,
		"check": row, "picture": int(trainer.get("picture", 0))}


func _known() -> Array[Dictionary]: # Emerald: the people of the story first, then whoever gave a number.
	var out: Array[Dictionary] = []
	var taken: Array[int] = []
	var index: int = 0
	while _assets.has("contact_%d" % index):
		var contact: Dictionary = _contact(index)
		taken.append(contact["row"])
		if contact["listed"]:
			out.append(contact)
		index += 1
	for row: int in rematches.size():
		if row not in taken and rematches.registered(row):
			out.append(_trainer(rematches.team(row, 0), row, rematches.section_of(row)))
	return out


func _contact(index: int) -> Dictionary:
	var name: String = "contact_%d" % index
	var bytes: PackedByteArray = _assets.bytes(name)
	var kind: Kind = bytes[0] as Kind
	var row: int = bytes.decode_u16(4) if bytes.size() > 4 else NOBODY
	var out: Dictionary = _trainer(rematches.team(row, 0), row, bytes[1])
	out["contact"] = index
	out["listed"] = _flag(bytes.decode_u16(2)) and (kind != Kind.RIVAL or bytes[1] == _events.gender)
	out["title"] = _text(name + "_about")
	if _assets.has(name + "_name"):
		out["name"] = _text(name + "_name")
	match kind:
		Kind.BIRCH, Kind.RIVAL: out["section"] = _regions.none
		Kind.WALLY: out["section"] = _wally(_assets.bytes(name + "_places"))
	return out


func _wally(places: PackedByteArray) -> int: # He is at the first place whose flag has not come yet.
	for at: int in range(0, places.size(), 4):
		if places.decode_u16(at) == ALWAYS or not _events.flag_get(places.decode_u16(at)):
			return places[at + 2]
	return _regions.none


func _flag(id: int) -> bool:
	if id == ALWAYS:
		return true
	var row: int = id - REGISTERED_FLAGS
	return rematches.registered(row) if row >= 0 and row < rematches.size() else _events.flag_get(id)


func _text(name: String, skip: int = 0) -> String:
	var bytes: PackedByteArray = _assets.bytes(name)
	return Gen3Text.decode_fixed(_data.id, bytes, skip, bytes.size() - skip)


func place(contact: Dictionary) -> PackedByteArray: # Where they are, as the map names it.
	return _assets.bytes("text_unknown") if int(contact["section"]) == _regions.none else _regions.title(contact["section"])


func ready(contact: Dictionary) -> bool: # The Poké Ball beside the name.
	var row: int = contact["row"]
	return row != NOBODY and rematches.wants(row) != 0


func check(contact: Dictionary) -> Dictionary: # `lines`, the strategy, the Pokémon and two of introduction, and the `picture`; empty for someone without a page.
	var name: String = "check_%d" % contact["check"]
	if _assets.has(name):
		return {"lines": _lines(_assets.bytes(name), 0), "picture": contact["picture"]}
	var out: Dictionary = {}
	var index: int = 0
	while _assets.has("special_%d" % index):
		var bytes: PackedByteArray = _assets.bytes("special_%d" % index)
		if bytes.decode_u16(0) == int(contact["contact"]) and (out.is_empty() or _flag(bytes.decode_u16(4))):
			out = {"lines": _lines(bytes, 6), "picture": bytes.decode_u16(2)}
		index += 1
	return out


func _lines(bytes: PackedByteArray, at: int) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	while out.size() < LINES and at < bytes.size():
		var length: int = maxi(Gen3Text.span(_data.id, bytes, at, bytes.size() - at), 1)
		out.append(bytes.slice(at, at + length))
		at += length
	return out


func close_by(contact: Dictionary, map: Array) -> bool: # `ShouldDoNearbyMessage`: someone here, with no battle to ask for, wants to be spoken to.
	if int(_header(map).get("region_map_section", NOBODY)) != int(contact["section"]):
		return false
	if int(contact["contact"]) == NOBODY:
		return not ready(contact)
	return int(contact["contact"]) == WATTSON and _events.flag_get(Gen3MapSpecials.FIRST_BADGE[&"emerald"] + 4) and not _events.flag_get(Gen3Rematches.WATTSON_READY)


func answer(contact: Dictionary, map: Array) -> Dictionary: # `text`, and `asked` when the call has them ask for a battle; it sets what the call sets.
	var header: Dictionary = _header(map)
	if int(header.get("map_type", 0)) not in Gen3FieldInput.OUTDOOR_SURFACE_MAP_TYPES:
		return {"text": _filled(_text("text_no_signal")), "asked": false}
	if int(contact["contact"]) == NOBODY:
		return chat(contact["row"], int(header.get("region_map_section", NOBODY)))
	var name: String = "contact_%d" % contact["contact"]
	match _assets.bytes(name)[0]:
		Kind.BIRCH: return {"text": _rating(), "asked": false}
		Kind.LEADER: return {"text": _filled(_text("%s_call_%d" % [name, _leader_call(name, contact["row"])], 4)), "asked": false}
	return {"text": _filled(_text("%s_call_%d" % [name, _story_call(name)], 4)), "asked": false}


func _header(map: Array) -> Dictionary:
	return _data.world_map_header(int(map[0]), int(map[1])) if map.size() == 2 else {}


func _filled(text: String, buffers: Array[String] = ["", "", ""]) -> String:
	var rival: String = _events.rival_name if _events.rival_name != "" else ("MAY" if _events.gender == 0 else "BRENDAN")
	return Gen3Text.expand_placeholders(text, {"STR_VAR_1": buffers[0], "STR_VAR_2": buffers[1], "STR_VAR_3": buffers[2], "KUN": "", "PLAYER": _events.player_name, "RIVAL": rival})


func _count(name: String) -> int:
	var count: int = 0
	while _assets.has("%s_call_%d" % [name, count]):
		count += 1
	return count


func _spoken(name: String, index: int) -> int:
	var done: int = _assets.bytes("%s_call_%d" % [name, index]).decode_u16(2)
	if done != ALWAYS:
		_events.flag_set(done)
	return index


func _story_call(name: String) -> int: # The last thing that has happened, else the first call.
	for index: int in range(_count(name) - 1, 0, -1):
		var flag: int = _assets.bytes("%s_call_%d" % [name, index]).decode_u16(0)
		if flag != ALWAYS and _flag(flag):
			return _spoken(name, index)
	return _spoken(name, 0)


func _leader_call(name: String, row: int) -> int:
	var index: int = 0
	while index < _count(name):
		var flag: int = _assets.bytes("%s_call_%d" % [name, index]).decode_u16(0)
		if flag == REMATCH_CALLS:
			return index + _rematch_call(row)
		if not _flag(flag):
			break
		index += 1
	return _spoken(name, maxi(index - 1, 0))


func _rematch_call(row: int) -> int:
	if not _events.flag_get(Gen3Rematches.GAME_CLEAR):
		return 0
	if rematches.wants(row) != 0:
		return 2
	return 3 if rematches.won(row) >= 2 else 1


func _rating() -> String: # `BufferPokedexRatingForMatchCall`.
	var region: Dictionary = Gen3Dex.regional(_data)
	var caught: int = _events.caught_count(region)
	var line: int = caught / 10
	if caught >= COMPLETE_DEX:
		var rare: int = MYTHICAL.filter(func(species: int) -> bool: return _events.dex_caught.has(species)).size()
		line = 20 if caught - rare >= COMPLETE_DEX else 19
	var pages: Array[String] = [_text("text_curious"), _text("text_seen"), _text("rating_%d" % line)]
	var out: String = _filled("<PROMPT_CLEAR>".join(pages), [str(_events.seen_count(region)), str(caught), ""])
	if _events.flag_get(NATIONAL_DEX):
		out += "<PROMPT_CLEAR>" + _filled(_text("text_national"), [str(_events.seen_count()), str(_events.caught_count()), ""])
	return out


func chat(row: int, here: int) -> Dictionary: # `SelectMatchCallMessage`, for a trainer met on the road. [param here] is the player's own section.
	var caller: int = row * CALLER_ROW
	var callers: PackedByteArray = _assets.bytes("callers")
	if row < 0 or caller + CALLER_ROW > callers.size():
		return {"text": "", "asked": false}
	if rematches.wants(row) != 0 and rematches.section_of(row) == here:
		return {"text": _say("request", callers.decode_u16(caller + 14), row), "asked": false}
	if _asks_now(row):
		rematches.ask(row)
		return {"text": _say("request", callers.decode_u16(caller + 16), row), "asked": true}
	if _events.random.next() % 3 != 0:
		return {"text": _say("battle", callers.decode_u16(caller + 4 + _events.random.next() % 3 * 2), row), "asked": false}
	return {"text": _say("general", _general_topic(callers, caller), row), "asked": false}


func _general_topic(callers: PackedByteArray, caller: int) -> int: # `GetGeneralMatchCallText`: half the calls are about a streak at the Battle Frontier, if there is one.
	var about: Array = range(FRONTIER_TALK.size()).filter(func(place: int) -> bool: return Gen3Frontier.best(_events, FRONTIER_TALK[place][0]) > 1)
	if _events.random.next() & 1 != 0 or about.is_empty():
		return callers.decode_u16(caller + 10)
	_talked_of = about[_events.random.next() % about.size()]
	return int(FRONTIER_TALK[_talked_of][1]) << 8 | callers[caller + 12]


func _asks_now(row: int) -> bool: # `ShouldTrainerRequestBattle`: the day, the battles fought and the trainer's number pick at most one.
	for badge: int in Gen3Rematches.BADGES_NEEDED:
		if not _events.flag_get(Gen3MapSpecials.FIRST_BADGE[&"emerald"] + badge):
			return false
	var fought: Array = range(rematches.size()).filter(func(other: int) -> bool: return rematches.beaten(rematches.team(other, 0)))
	var count: int = fought.filter(func(other: int) -> bool: return other < Gen3Rematches.SPECIAL_ROW).size()
	var battles: int = int(_events.stats.get(Gen3Rematches.TRAINER_BATTLES, 0))
	var dewford: int = Gen3DewfordTrend.rand_of(_events)
	var pick: int = ((int(Gen3Clock.local(_events)["days"]) ^ dewford) + (dewford ^ battles)) ^ (_events.trainer_id & 0xFFFF)
	pick %= maxi(count * 13 / 10, 1)
	return pick < count and fought[pick] == row


func _say(table: String, id: int, row: int) -> String:
	var name: String = "say_%s_%d_%d" % [table, id >> 8, id & 0xFF]
	var buffers: Array[String] = ["", "", ""]
	for index: int in buffers.size():
		buffers[index] = _word(_assets.bytes(name)[index], row)
	return _filled(_text(name, buffers.size()), buffers)


func _word(which: int, row: int) -> String: # `sPopulateMatchCallStringVarFuncs`.
	match which:
		0:
			var pair: String = "team_%d" % rematches.team(row, 0)
			return _text(pair) if _assets.has(pair) else String(_data.trainer(rematches.team(row, 0)).get("name", ""))
		1:
			var title: PackedByteArray = _regions.title(rematches.section_of(row))
			return Gen3Text.decode_fixed(_data.id, title, 0, title.size())
		2: return _wild_species(rematches.map_of(row))
		3:
			var party: Array = _data.trainer(rematches.last_beaten(rematches.team(row, 0))).get("party", [])
			return "" if party.is_empty() else _species(int(party[_events.random.next() % party.size()]["species"]))
		4: return _text("facility_%d" % _talked_of)
		5: return str(Gen3Frontier.best(_events, FRONTIER_TALK[_talked_of][0]))
	return ""


func _wild_species(map: Array[int]) -> String:
	var found: Array[int] = []
	for method: StringName in LAND_AND_WATER:
		var slots: Array = _data.world_encounter(method, map[0], map[1], 0).get("slots", [])
		var roll: int = _events.random.next() % 100 if not slots.is_empty() else 0
		for slot: Dictionary in slots:
			roll -= int(slot["chance"])
			if roll < 0:
				found.append(int(slot["species"]))
				break
	return "" if found.is_empty() else _species(found[_events.random.next() % found.size()])


func _species(number: int) -> String:
	return String(_data.species(number).get("name", ""))
