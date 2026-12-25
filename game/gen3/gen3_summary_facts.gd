class_name Gen3SummaryFacts
extends RefCounted # What the summary screens say about a Pokémon: whose it is, where it was met, its numbers and its moves'.

const STRESS: String = "\u0001" # Opens a run in the memo's second colour, and [constant PLAIN] closes it.
const PLAIN: String = "\u0002"
const HOENN_GAMES: Array[String] = ["ruby", "sapphire", "emerald"]
const KANTO_GAMES: Array[String] = ["firered", "leafgreen"]
const MET_SPECIAL_EGG: int = 253 # `METLOC_*`.
const MET_TRADE: int = 254
const MET_FATEFUL: int = 255
const HATCH_LEVEL: int = 5
const NIDORANS: Array[int] = [29, 32]
const TERSE_NATURES: Array[int] = [5, 21] # Bold and Gentle, after which Ruby prints no space.
const KANTO_SECTIONS: Vector2i = Vector2i(0x58, 0xC5) # `KANTO_MAPSEC_START` to `MAPSEC_NONE`.
const HOENN_SECTIONS: Dictionary = {&"ruby": 88, &"emerald": 213} # `MAPSEC_NONE`.
const STATUSES: Array[String] = ["", "poison", "paralysis", "sleep", "freeze", "burn", "pokerus", "faint"] # `AILMENT_*`; an icon's frame is one less.
const HMS: Array[int] = [15, 19, 57, 70, 148, 249, 127, 291] # `sHMMoves`.
const TYPE_MYSTERY: int = 9
const CATEGORIES: int = 18 # `NUMBER_OF_MON_TYPES`, which the contest categories' icons follow.
const HEART: int = 10
const NO_HEARTS: int = 0xFF
const EXP_TICKS: int = 64
const DEX_COUNTS: Dictionary = {&"ruby": 202, &"firered": 151, &"emerald": 202} # `HOENN_DEX_COUNT` and `KANTO_DEX_COUNT`.

var data: GameData
var events: Gen3EventData
var engine: StringName
var borrowed: Array = [] # Pokémon that are not the player's to know: a partner's in battle, whose memo is their nature alone.
var _assets: Gen3Assets
var _texts: Dictionary = {}
var _map: Gen3RegionMap


func _init(game_data: GameData, event_data: Gen3EventData) -> void:
	data = game_data
	events = event_data
	engine = Gen3FieldInput.ENGINES[data.id]
	_assets = data.gen3_assets(&"summary_ui")


func text(table: String, index: int) -> String: # The [param index]th text of `move_text`, `natures`, `contest_text` or `categories`.
	if not _texts.has(table):
		var rows: Array[PackedByteArray] = []
		var bytes: PackedByteArray = _assets.bytes(table)
		var from: int = 0
		while from < bytes.size():
			var end: int = bytes.find(Gen3Text.EOS, from)
			if end < 0:
				break
			rows.append(bytes.slice(from, end + 1))
			from = end + 1
		_texts[table] = rows
	var found: Array[PackedByteArray] = _texts[table]
	return Gen3Text.decode_fixed(data.id, found[index], 0, found[index].size()) if index >= 0 and index < found.size() else ""


func place(section: int) -> String: # `GetMapName`.
	if _map == null:
		_map = Gen3RegionMap.new(data)
	var title: PackedByteArray = _map.title(section)
	return Gen3Text.decode_fixed(data.id, title, 0, title.size())


func is_own(mon: Dictionary) -> bool: # `DoesMonOTMatchOwner`; only Emerald compares the genders.
	if int(mon["ot_id"]) & 0xFFFF != events.trainer_id & 0xFFFF or String(mon["ot_name"]) != events.player_name:
		return false
	return engine != &"emerald" or int(mon.get("ot_gender", 0)) == events.gender


func dex_number(mon: Dictionary) -> int: # `SpeciesToPokedexNum`, 0 where the Pokédex has no number for it yet.
	var national: int = int(mon["species"])
	if Gen3ScriptServices.new(data, events).national_dex():
		return national
	var number: int = national if engine == &"firered" else int(data.species(national).get("hoenn_number", 0))
	return number if number <= int(DEX_COUNTS[engine]) else 0


func gender(mon: Dictionary) -> String: # "♂", "♀" or nothing; a Nidoran's name already says it, on FireRed unless it has another.
	var species: int = int(mon["species"])
	if species in NIDORANS and (engine != &"firered" or String(mon["nickname"]) == String(data.species(species)["name"])):
		return ""
	return {Gen3Mon.GENDER_MALE: "♂", Gen3Mon.GENDER_FEMALE: "♀"}.get(Gen3Mon.gender(data, mon), "")


func status(mon: Dictionary) -> int: # `GetMonAilment`, an index of [constant STATUSES].
	return maxi(STATUSES.find(Gen3PartyView.ailment(mon)), 0)


static func was_infected(mon: Dictionary) -> bool: # Pokérus come and gone.
	return int(mon.get("pokerus", 0)) & 0xF == 0 and int(mon.get("pokerus", 0)) != 0


static func ribbons(mon: Dictionary) -> int:
	var count: int = 0
	for name: Variant in mon.get("ribbons", {}):
		count += int(mon["ribbons"][name])
	return count


func experience(mon: Dictionary) -> Dictionary: # `points`, `next` and the bar's `ticks`.
	var level: int = int(mon["level"])
	var points: int = int(mon["exp"])
	if level >= Gen3Mon.MAX_LEVEL:
		return {"points": points, "next": 0, "ticks": 0}
	var species: int = int(mon["species"])
	var from: int = Gen3Mon.exp_for_level(data, species, level)
	var to: int = Gen3Mon.exp_for_level(data, species, level + 1)
	var ticks: int = (points - from) * EXP_TICKS / maxi(to - from, 1)
	return {"points": points, "next": to - points, "ticks": 1 if ticks == 0 and points > from else ticks}


func hearts(move: int, jam: bool) -> int: # A contest move's appeal or jam in tens.
	var effects: PackedByteArray = _assets.bytes("contest_effects")
	var value: int = effects[contest(move).x * 4 + (2 if jam else 1)]
	return 0 if value == NO_HEARTS else value / HEART


func describe(move: int) -> String:
	var own: String = String(data.move(move).get("description", ""))
	return own if own != "" else text("move_text", move - 1)


func contest(move: int) -> Vector2i: # A move's contest effect and category.
	var moves: PackedByteArray = _assets.bytes("contest_moves")
	var at: int = Gen3BattleAnimAssets.shown_as(data, move) * 8
	return Vector2i(moves[at], moves[at + 1] & 7)


static func emerald_pp(pp: int, most: int) -> int: # `GetCurrentPPToMaxPPState`: 3 for plenty, 0 for half, 1 for a quarter and 2 for none.
	if pp == most:
		return 3
	if most <= 7:
		return 3 if pp > (1 if most <= 2 else 2) else 2 - pp
	if pp == 0:
		return 2
	return 1 if pp <= most / 4 else (3 if pp > most / 2 else 0)


static func kanto_pp(pp: int, most: int) -> int: # `PokeSum_PrintMoveName`'s colour: 0 for plenty, 1 for half, 2 for a quarter and 3 for none.
	if pp == most or pp == 0:
		return 0 if pp == most else 3
	if most <= 3:
		return pp
	return 2 if pp <= most / 4 else (1 if pp <= most / 2 else 0)


func egg_state(mon: Dictionary) -> String: # The text key of how soon it hatches.
	var cycles: int = int(mon["friendship"])
	return "egg_soonest" if cycles <= 5 else ("egg_soon" if cycles <= 10 else ("egg_some" if cycles <= 40 else "egg_long"))


func egg_origin(mon: Dictionary) -> String: # `PrintEggMemo`, `PokeSum_PrintTrainerMemo_Egg` and Ruby's own, as a text key.
	var section: int = int(mon["met_location"])
	var from: String = String(mon["met_game"])
	var fateful: bool = section == MET_FATEFUL
	if engine == &"firered":
		if fateful or bool(mon.get("fateful", false)):
			return "egg_nice_place"
		if from not in KANTO_GAMES or not is_own(mon):
			return "egg_trade"
		return "egg_traveler" if section == MET_SPECIAL_EGG else "egg_day_care"
	if engine == &"ruby" and from not in HOENN_GAMES:
		return "egg_trade"
	if fateful:
		return "egg_nice_place"
	if not is_own(mon) or from not in HOENN_GAMES + KANTO_GAMES:
		return "egg_trade"
	if section == MET_SPECIAL_EGG:
		return "egg_springs" if from in HOENN_GAMES else "egg_traveler"
	return "egg_day_care"


func memo(mon: Dictionary, words: Callable) -> String: # The trainer memo; [param words] is [method Gen3MenuScreen.words].
	return call({&"ruby": &"_ruby_memo", &"firered": &"_kanto_memo", &"emerald": &"_emerald_memo"}[engine], mon, words)


func _emerald_memo(mon: Dictionary, words: Callable) -> String: # `BufferMonTrainerMemo`.
	var section: int = int(mon["met_location"])
	var level: int = int(mon["met_level"])
	var nowhere: bool = section >= int(HOENN_SECTIONS[engine])
	var key: String = "memo_trade"
	if bool(mon.get("rental", false)) or borrowed.any(func(row: Dictionary) -> bool: return is_same(row, mon)):
		key = "memo_nature"
	elif is_own(mon):
		key = ("memo_hatched" if level == 0 else "memo_met") + ("_somewhere" if nowhere else "")
	elif section == MET_FATEFUL:
		key = "memo_fateful"
	elif String(mon["met_game"]) in HOENN_GAMES + KANTO_GAMES and not nowhere:
		key = "memo_probably"
	return words.call(key, {"DYNAMIC 0": STRESS, "DYNAMIC 1": PLAIN, "DYNAMIC 2": text("natures", Gen3Mon.nature(mon)),
		"DYNAMIC 3": level if level != 0 else HATCH_LEVEL, "DYNAMIC 4": "" if nowhere else place(section), "DYNAMIC 5": ""})


func _ruby_memo(mon: Dictionary, words: Callable) -> String: # `PokemonSummaryScreen_PrintTrainerMemo`.
	var nature: int = Gen3Mon.nature(mon)
	var section: int = int(mon["met_location"])
	var level: int = int(mon["met_level"])
	var own: bool = is_own(mon)
	var nowhere: bool = section >= int(HOENN_SECTIONS[engine])
	var out: String = STRESS + text("natures", nature) + PLAIN + ("" if nature in TERSE_NATURES else String(words.call("memo_nature_space"))) + String(words.call("memo_nature"))
	var at_level: String = STRESS + "<LV>%d" % (level if level != 0 or not own else HATCH_LEVEL) + PLAIN + String(words.call("memo_comma")) + "\n"
	if own and level == 0:
		return out + at_level + STRESS + place(section) + PLAIN + String(words.call("memo_hatched"))
	if not own and String(mon["met_game"]) in HOENN_GAMES and section == MET_FATEFUL:
		return out + at_level + String(words.call("memo_fateful"))
	if nowhere or not own and String(mon["met_game"]) not in HOENN_GAMES:
		return out + "\n" + String(words.call("memo_trade"))
	return out + at_level + STRESS + place(section) + PLAIN + String(words.call("memo_met" if own else "memo_probably"))


func _kanto_memo(mon: Dictionary, words: Callable) -> String: # `PokeSum_PrintTrainerMemo_Mon_HeldByOT` and `_NotHeldByOT`.
	var section: int = int(mon["met_location"])
	var level: int = int(mon["met_level"])
	var known: bool = section >= KANTO_SECTIONS.x and section < KANTO_SECTIONS.y
	var fateful: bool = bool(mon.get("fateful", false))
	var key: String = "memo_fateful" if section == MET_FATEFUL else "memo_met"
	if is_own(mon):
		if level == 0:
			key = "memo_fateful_hatched" if fateful else "memo_hatched"
	elif section != MET_FATEFUL:
		key = "memo_trade" if not known or String(mon["met_game"]) not in HOENN_GAMES + KANTO_GAMES else ("memo_probably_fateful" if level == 0 and fateful else "memo_probably")
	return words.call(key, {"DYNAMIC 0": text("natures", Gen3Mon.nature(mon)), "DYNAMIC 1": level if level != 0 else HATCH_LEVEL,
		"DYNAMIC 2": place(section) if known else String(words.call("a_trade"))})
