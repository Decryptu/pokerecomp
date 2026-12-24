class_name Gen3Facility
extends Gen3Specials # What Ruby's Battle Tower and Emerald's Frontier have in common: whom they send, how the map and the battle show them, and whom they turn away.

const LEVEL_LIMIT: int = 50 # Of the first level; the second has none.
const VAR_TEMP_0: int = 0x4000
const VAR_PERSON: int = 0x4010 # `VAR_OBJ_GFX_ID_0`.
const BOY: int = 7 # `OBJ_EVENT_GFX_BOY_1`.
const FRUSTRATION: int = 218
const RIBBONS: Array[String] = ["winning", "victory"] # A level each.
const RIBBON_STREAK: int = 55
const STAT_RIBBONS: int = 42
const MOST_WINS: int = 9999
const SPEECH_WIDTH: int = 204

var warps: Gen3Warp
var battle: Gen3TrainerBattle
var _assets: Gen3Assets


func _init(host_services: Gen3ScriptServices, player: Gen3PlayerAvatar) -> void:
	super(host_services, player)
	_assets = data.gen3_assets(&"battle_tower")


func opponent() -> Dictionary: # Whom `DoSpecialTrainerBattle` fights, as [Gen3BattleSetup] takes them.
	return {}


func hall() -> StringName: # [member Gen3EventData.hall], by the map's layout.
	return &""


func wild_floor() -> Dictionary: # [member Gen3WildEncounter.hall].
	return {}


func entrance(_map: Vector2i, at: Vector2i) -> Vector2i: # Where a warp to [param _map] sets the player down, which its event gives as [param at].
	return at


func people(_templates: Array) -> void: # A map of its own making puts who stands there in place of the map's templates.
	pass


func lay(_grid: Gen3MapGrid) -> void: # And its ground.
	pass


func floor_colors() -> PackedByteArray: # The background palette it changes, or nothing.
	return PackedByteArray()


func light() -> int: # How far one sees, or 0 for the map's own darkness.
	return 0


func map_name() -> String: # What the banner says in place of the map's name, or nothing.
	return ""


func floor_note() -> Dictionary: # What stands beside the START menu.
	return {}


func pause() -> void: # Before the START menu's REST saves the game.
	pass


func way_up() -> String: # The native script the way out underfoot starts.
	return ""


func keeps_trainers() -> bool: # Whether the map's trainers are the facility's: the next methods answer for them, by the person's number on the map.
	return false


func trainer_of(_local_id: int) -> int: # -1 for nobody.
	return -1


func trainer_here() -> int: # Whoever was spoken to last.
	return trainer_of(events.var_get(Gen3ScriptHost.VAR_LAST_TALKED))


func has_fought(_local_id: int) -> bool:
	return false


func greeting(_local_id: int) -> String:
	return ""


func song_of(_number: int) -> int: # `TRAINER_ENCOUNTER_MUSIC_*`.
	return 0


func fight(_pair: bool) -> Dictionary: # As [method opponent], for one or two who walked up.
	return {}


func beaten(_number: int, _person: Gen3ObjectEvents.ObjectEvent) -> void:
	pass


func rules() -> Dictionary: # [member Gen3Battle.house].
	return {}


func step() -> Array[Dictionary]: # One frame of what a special left running.
	return []


func interview() -> Dictionary: # What the lobby's reporter asks about: how many wins in a row, at which level.
	return {}


func _note_interview(opponent_name: String) -> void: # `SetTowerInterviewData`.
	var fight: Dictionary = events.battle_results
	events.television["tower"] = {"opponent": opponent_name, "species": int(fight.get("fought", [0])[0]), "defeated": int(fight.get("foe", 0)), "won": int(events.battle_outcome == Gen3TrainerBattle.Outcome.WON)}


static func admits(mon: Dictionary, from: GameData, level: int) -> bool: # `IsMonAllowedInBattleTower`.
	return not bool(mon["egg"]) and (level != 0 or int(mon["level"]) <= LEVEL_LIMIT) and int(mon["species"]) not in banned(from)


static func banned(from: GameData) -> Array:
	var species: PackedByteArray = from.gen3_assets(&"battle_tower").bytes("banned")
	return range(species.size() / 2).map(func(row: int) -> int: return from.gen3_species_number(species.decode_u16(row * 2)))


static func _twins(mon: Dictionary, team: Array) -> bool: # Whether [param team] already has its species or its item.
	return team.any(func(other: Dictionary) -> bool: return other["species"] == mon["species"] or int(mon["item"]) != 0 and other["item"] == mon["item"])


func _admitted(mon: Dictionary, level: int) -> bool:
	return admits(mon, data, level)


func _able(level: int, first: int = 0) -> int: # How many may enter together, counting round the party from [param first].
	var team: Array = []
	for place: int in events.party.size():
		var mon: Dictionary = events.party[(first + place) % events.party.size()]
		if _admitted(mon, level) and not _twins(mon, team):
			team.append(mon)
	return team.size()


func _kept_out() -> String: # `AppendBattleTowerBannedSpeciesName` for each one caught.
	var joints: Array[String] = Gen3FieldAssets.texts(data, "tower_joints") # and, comma, space, scroll, newline, are, are
	var caught: Array = banned(data).filter(func(species: int) -> bool: return events.dex_caught.has(species))
	var out: String = ""
	for index: int in caught.size():
		out += joints[0] if index == caught.size() - 1 else joints[1]
		if index % 2 == 1:
			out += joints[4] if index == 1 else joints[3]
		out += species_name(caught[index])
	if caught.is_empty():
		return joints[2] + joints[5]
	return out + (joints[3] if caught.size() % 2 == 1 else joints[2]) + joints[6]


func _person(kind: int) -> int: # `SetBattleTowerTrainerGfxId`.
	for sex: String in ["male", "female"]:
		var at: int = _assets.bytes(sex + "_classes").find(kind)
		if at >= 0:
			return _assets.bytes(sex + "_people")[at]
	return BOY


func _spoken(bytes: PackedByteArray, at: int) -> String:
	return _sentence(range(6).map(func(word: int) -> int: return bytes.decode_u16(at + word * 2)))


func _sentence(words: Array) -> String: # `FrontierSpeechToString`: two lines, or three where those are too long.
	var chat := Gen3EasyChat.new(data, events)
	var out: String = "\n".join(chat.lines(words, 3, 2))
	return out if Gen3Font.new(data.gen3_assets(&"ui"), engine).width(out) <= SPEECH_WIDTH else _scrolled(chat.lines(words, 2, 3))


static func _scrolled(lines: PackedStringArray) -> String:
	return lines[0] + "\n" + "<PROMPT_SCROLL>".join(lines.slice(1))


func _shown(name: String, kind: int, team: Array[Dictionary]) -> Dictionary: # The row [Gen3BattleSetup] takes for whom `gTrainers` does not describe.
	var class_bytes: int = Gen3Layout.TRAINER_CLASS_NAME_SIZE
	return {"name": name, "picture": _assets.bytes("class_pictures")[kind], "class": _assets.bytes("class_numbers")[kind],
		"class_name": Gen3Text.decode_fixed(data.id, _assets.bytes("class_names"), kind * class_bytes, class_bytes), "party": team}


func _train(mon: Dictionary, evs: Array, friendship: int) -> Dictionary:
	mon["evs"] = evs
	mon["friendship"] = friendship
	Gen3Mon.calculate_stats(data, mon)
	mon["hp"] = Gen3Mon.max_hp(mon)
	return mon


static func _spread(bits: int) -> Array: # `CreateMonWithEVSpread`: 510 shared out, each in a byte.
	var raised: Array = range(6).map(func(stat: int) -> int: return bits >> stat & 1)
	var share: int = 510 / maxi(raised.count(1), 1) & 0xFF
	return raised.map(func(bit: int) -> int: return bit * share)


func _award(level: int, chosen: Array, party: Array) -> void: # `AwardBattleTowerRibbons`, past the streak that earns them.
	var fresh: Array = chosen.map(func(index: Variant) -> Dictionary: return party[int(index)]).filter(func(mon: Dictionary) -> bool: return not mon["ribbons"].has(RIBBONS[level]))
	for mon: Dictionary in fresh:
		mon["ribbons"][RIBBONS[level]] = 1
	result(int(not fresh.is_empty()))
	if not fresh.is_empty():
		events.increment_stat(STAT_RIBBONS)
