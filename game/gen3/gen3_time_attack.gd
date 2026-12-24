class_name Gen3TimeAttack
extends RefCounted # What FireRed's Trainer Tower and Emerald's Trainer Hill share: the race against the clock up to the owner, its records, and the way both keep a Pokémon.

const MOST_TIME: int = 215999 # `TRAINER_TOWER_MAX_TIME` and `HILL_MAX_TIME`, in frames.
const MON_BYTES: int = 44 # `struct BattleTowerPokemon`.
const NICKNAME: Vector2i = Vector2i(32, 11)


static func record(from: Gen3EventData, challenge: int = -1) -> Dictionary: # The save's row for [param challenge], or for the one under way.
	var number: int = int(from.trainer_tower.get("challenge", 0)) if challenge < 0 else challenge
	return from.trainer_tower.get_or_add("record_%d" % number, {"timer": 0, "best": MOST_TIME, "cleared": 0, "set": 0, "prize": false, "checked": false, "met_owner": false, "lost": false})


static func tick(from: Gen3EventData) -> void: # `VBlankIntr`'s `vblankCounter1` and `gTrainerHillVBlankCounter`.
	if from.tower_clock:
		var row: Dictionary = record(from)
		row["timer"] = int(row["timer"]) + 1


static func time_words(frames: int) -> Array[String]: # Minutes, seconds and hundredths.
	return ["%2d" % (frames / 3600), "%2d" % (frames % 3600 / 60), "%02d" % (frames % 60 * 168 / 100)]


static func start(from: Gen3EventData) -> void:
	record(from).merge({"timer": 0, "met_owner": false, "checked": false}, true)
	from.tower_clock = true


static func meet_owner(from: Gen3EventData) -> int: # 0 at first, 2 once he has nothing more to say.
	var row: Dictionary = record(from)
	from.tower_clock = false
	var state: int = int(row["met_owner"]) + int(row["prize"] and row["checked"])
	row["met_owner"] = true
	return state


static func check_time(from: Gen3EventData) -> int: # 0 for a new best time, 2 once it was asked.
	var row: Dictionary = record(from)
	if row["checked"]:
		return 2
	row["checked"] = true
	if int(row["best"]) <= int(row["timer"]):
		return 1
	row["best"] = int(row["timer"])
	return 0


static func resume_clock(from: Gen3EventData) -> void:
	var row: Dictionary = record(from)
	if row["met_owner"]:
		return
	from.tower_clock = int(row["timer"]) < MOST_TIME
	row["timer"] = mini(int(row["timer"]), MOST_TIME)


static func status(from: Gen3EventData) -> int: # 0 on coming back beaten, else 2.
	var lost: bool = record(from)["lost"]
	record(from)["lost"] = false
	return 0 if lost else 2


static func show_time(from: Gen3EventData, strings: Array[String]) -> void:
	var row: Dictionary = record(from)
	if int(row["timer"]) >= MOST_TIME:
		from.tower_clock = false
		row["timer"] = MOST_TIME
	var words: Array[String] = time_words(int(row["timer"]))
	for index: int in words.size():
		strings[index] = words[index]


static func top_level(party: Array) -> int: # `GetHighestLevelInPlayerParty`.
	return party.reduce(func(top: int, mon: Dictionary) -> int: return top if bool(mon["egg"]) else maxi(top, int(mon["level"])), 0)


static func mon(data: GameData, random: Gen3Random, row: PackedByteArray, level: int) -> Dictionary: # `CreateBattleTowerMon`, at a level of the player's own.
	var out: Dictionary = Gen3Mon.create(data, data.gen3_species_number(row.decode_u16(0)), level, random, {"iv": 0, "personality": row.decode_u32(28),
		"ot_id": row.decode_u32(20), "item": row.decode_u16(2), "moves": range(4).map(func(slot: int) -> int: return row.decode_u16(4 + slot * 2)),
		"nickname": Gen3Text.decode_fixed(data.id, row, NICKNAME.x, NICKNAME.y)})
	var bits: int = row.decode_u32(24)
	out["pp_ups"] = range((out["moves"] as Array).size()).map(func(slot: int) -> int: return row[13] >> slot * 2 & 3)
	out["evs"] = Array(row.slice(14, 20))
	out["ivs"] = range(6).map(func(stat: int) -> int: return bits >> stat * 5 & 31)
	out["ability_num"] = bits >> 31
	out["friendship"] = row[43]
	Gen3Mon.calculate_stats(data, out)
	out["hp"] = Gen3Mon.max_hp(out)
	return out
