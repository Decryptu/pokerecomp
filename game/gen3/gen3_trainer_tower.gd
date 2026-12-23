class_name Gen3TrainerTower
extends Gen3Specials # trainer_tower.c on the cartridge's own floors: what each holds, its trainers' words and teams, the clock, the records and the owner's prize.

enum Challenge {SINGLE, DOUBLE, KNOCKOUT, MIXED}
enum Speech {INTRO = 2, PLAYER_LOST, PLAYER_WON, AFTER}

const ROWS: Dictionary = {"CallTrainerTowerFunc": [&"_call"]}
const FUNCTIONS: Array[StringName] = [&"_init_floor", &"_speak", &"_battle", &"_challenge_type", &"_clear_floor", &"_floor_cleared", &"_start", &"_owner_state",
	&"_give_prize", &"_final_time", &"_resume_clock", &"_set_lost", &"_status", &"_tell_time", &"", &"", &"_doubles", &"_floor_count", &"_should_warp", &"_music", &"_beaten"] # `sTrainerTowerFunctions`, whose own results board no script opens.
const VAR_FUNCTION: int = 0x8004
const VAR_ARGUMENT: int = 0x8005
const VAR_TRAINER: int = 0x8006
const VAR_TEXT_COLOR: int = 0x8012 # `gSpecialVar_TextColor`, the one before it next.
const VAR_FOE: int = 0x4001 # `VAR_TEMP_1`: which of a floor's trainers.
const VAR_VOICE: int = 0x4003 # `VAR_TEMP_3`: which of a pair speaks.
const LOOKS: Array = [[0x4011], [0x4010, 0x4013], [0x4012, 0x4010, 0x4011]] # The `VAR_OBJ_GFX_ID_*` of each kind of floor's trainers.
const LAYOUT_LOBBY: int = 297
const LAYOUT_1F: int = 298
const LAYOUT_ROOF: int = 306
const HEIGHT: int = Gen3TrainerTowerAssets.HEIGHT
const CHALLENGES: int = Gen3TrainerTowerAssets.CHALLENGES
const NO_FLOOR: int = 3 # What the roof answers for its kind of floor.
const MOST_TIME: int = 215999 # `TRAINER_TOWER_MAX_TIME`, in frames.
const YOUNGSTER: int = 18 # `OBJ_EVENT_GFX_YOUNGSTER`, for a class with no look of its own.
const WIDEST: int = 196
const WORDS: int = 6
const TRAINER_BYTES: int = 0x148
const SPEECH_AT: Dictionary = {Speech.INTRO: 0x0E, Speech.PLAYER_LOST: 0x1A, Speech.PLAYER_WON: 0x26, Speech.AFTER: 0x32}
const MONS_AT: int = 0x40
const MON_BYTES: int = 44 # `struct BattleTowerPokemon`.
const NAME_BYTES: int = 11

var battles: Gen3BattleSpecials
var set_layout := Callable() # `SetCurrentMapLayout`, for the map about to be laid out.
var _assets: Gen3Assets


func _init(host_services: Gen3ScriptServices, player: Gen3PlayerAvatar, battle_specials: Gen3BattleSpecials = null) -> void:
	super(host_services, player)
	battles = battle_specials
	_assets = data.gen3_assets(&"trainer_tower")


func rows() -> Dictionary:
	return ROWS


static func record(from: Gen3EventData, challenge: int = -1) -> Dictionary: # `gSaveBlock1Ptr->trainerTower`'s row for [param challenge], or for the one under way.
	var number: int = int(from.trainer_tower.get("challenge", 0)) if challenge < 0 else challenge
	return from.trainer_tower.get_or_add("record_%d" % number, {"timer": 0, "best": MOST_TIME, "cleared": 0, "set": 0, "prize": false, "checked": false, "met_owner": false, "lost": false})


static func tick(from: Gen3EventData) -> void: # `VBlankIntr`'s `vblankCounter1`.
	if from.tower_clock:
		var row: Dictionary = record(from)
		row["timer"] = int(row["timer"]) + 1


static func validate(from: Gen3EventData, assets: Gen3Assets) -> void: # `ValidateOrResetCurTrainerTowerRecord`: another set of floors makes the record void.
	var row: Dictionary = record(from)
	var header: PackedByteArray = assets.bytes("header")
	if header.size() > 1 and int(row["set"]) != header[1]:
		row.merge({"set": header[1], "best": MOST_TIME, "prize": false}, true)


static func time_words(frames: int) -> Array[String]: # `PRINT_TOWER_TIME`: minutes, seconds and hundredths.
	return ["%2d" % (frames / 3600), "%2d" % (frames % 3600 / 60), "%02d" % (frames % 60 * 168 / 100)]


func _call() -> void: # `CallTrainerTowerFunc`.
	validate(events, _assets)
	var number: int = events.var_get(VAR_FUNCTION)
	if number < FUNCTIONS.size() and FUNCTIONS[number] != &"":
		call(FUNCTIONS[number])


func _layout() -> int: # `gMapHeader.mapLayoutId`, which `SetCurrentMapLayout` leaves as the map's own.
	var camera: Gen3FieldCamera = avatar.objects.camera
	return int(data.world_map_header(camera.group, camera.number).get("layout_id", 0))


func floor_index() -> int:
	return _layout() - LAYOUT_1F


func _floor(index: int = floor_index()) -> PackedByteArray: # `CURR_FLOOR`.
	var start: int = (int(events.trainer_tower.get("challenge", 0)) * HEIGHT + index) * Gen3TrainerTowerAssets.FLOOR_BYTES
	return _assets.bytes("floors").slice(start, start + Gen3TrainerTowerAssets.FLOOR_BYTES) if index >= 0 and index < HEIGHT else PackedByteArray()


func _kind(from: PackedByteArray) -> int:
	return from[2] if from.size() > 2 else NO_FLOOR


func _trainer(from: PackedByteArray, index: int) -> PackedByteArray:
	return from.slice(4 + index * TRAINER_BYTES, 4 + (index + 1) * TRAINER_BYTES)


func _init_floor() -> void:
	var laid: PackedByteArray = _floor()
	var kind: int = _kind(laid) if _layout() - LAYOUT_LOBBY <= _assets.bytes("header")[0] else NO_FLOOR
	result(kind)
	set_layout.call(LAYOUT_ROOF if kind == NO_FLOOR else _assets.bytes("layouts").decode_u16((floor_index() * 3 + kind) * 2))
	if kind == NO_FLOOR:
		return
	for index: int in (LOOKS[kind] as Array).size():
		var facility: int = _trainer(laid, 0 if kind == Challenge.DOUBLE else index)[NAME_BYTES]
		var look: PackedByteArray = _look(kind, facility)
		events.var_set(LOOKS[kind][index], YOUNGSTER if look.is_empty() else look[index if kind == Challenge.DOUBLE else 0])


func _look(kind: int, facility: int) -> PackedByteArray: # A class's graphics and genders, the pairs' two of each.
	var pair: bool = kind == Challenge.DOUBLE
	var table: PackedByteArray = _assets.bytes("double_looks" if pair else "single_looks")
	var stride: int = 8 if pair else 4
	for at: int in range(0, table.size(), stride):
		if table[at + (2 if pair else 1)] == facility:
			return table.slice(at, at + stride)
	return PackedByteArray()


func _take_voice(kind: int, facility: int) -> int: # `TrainerTowerGetOpponentTextColor`.
	var look: PackedByteArray = _look(kind, facility)
	var gender: int = 0
	if not look.is_empty():
		gender = look[4 if events.var_get(VAR_VOICE) != 0 else 3] if kind == Challenge.DOUBLE else look[2]
	events.var_set(VAR_TEXT_COLOR + 1, events.var_get(VAR_TEXT_COLOR))
	events.var_set(VAR_TEXT_COLOR, gender)
	return gender


func _words(trainer: PackedByteArray, speech: Speech) -> String: # `TT_ConvertEasyChatMessageToString`.
	var phrase: Array = range(WORDS).map(func(index: int) -> int: return trainer.decode_u16(int(SPEECH_AT[speech]) + index * 2))
	var chat := Gen3EasyChat.new(data, events)
	var out: String = "\n".join(chat.lines(phrase, 3, 2))
	if Gen3Font.new(data.gen3_assets(&"ui"), engine).width(out) <= WIDEST:
		return out
	var rows_of_two: PackedStringArray = chat.lines(phrase, 2, 3)
	return "%s\n%s<PROMPT_SCROLL>%s" % [rows_of_two[0], rows_of_two[1], rows_of_two[2]]


func _speak() -> void: # `BufferTowerOpponentSpeech`.
	var laid: PackedByteArray = _floor()
	var speech: int = events.var_get(VAR_ARGUMENT)
	var index: int = events.var_get(VAR_TRAINER)
	if not SPEECH_AT.has(speech) or laid.is_empty():
		return
	if speech != Speech.AFTER:
		_take_voice(_kind(laid), _trainer(laid, 0 if _kind(laid) == Challenge.DOUBLE else index)[NAME_BYTES])
	services.field_text = _words(_trainer(laid, index), speech as Speech)


func _battle() -> void: # `DoTrainerTowerBattle`.
	events.tower_clock = true
	requests.append(battles.begin_tower(opponent()))
	waits = true


func opponent() -> Dictionary: # `InitTrainerTowerBattleStruct` and `BuildEnemyParty`, as [Gen3BattleSetup] puts them in the battle.
	var laid: PackedByteArray = _floor()
	var kind: int = _kind(laid)
	var pair: bool = kind == Challenge.DOUBLE
	var index: int = events.var_get(VAR_FOE)
	var first: PackedByteArray = _trainer(laid, index)
	var facility: int = first[NAME_BYTES]
	var trainer_class: int = _assets.bytes("classes")[facility]
	var speeches: Dictionary = {"speech_fonts": []}
	for side: int in 2 if pair else 1:
		var speaker: PackedByteArray = _trainer(laid, index + side)
		speeches["defeat_text_" + "ab"[side]] = _words(speaker, Speech.PLAYER_WON)
		speeches["victory_text" if side == 0 else "victory_text_b"] = _words(speaker, Speech.PLAYER_LOST)
		events.var_set(VAR_VOICE, side)
		speeches["speech_fonts"].append(Gen3Font.VOICES[_take_voice(kind, facility) & 1])
	return {"name": Gen3Text.decode_fixed(data.id, first, 0, NAME_BYTES), "class": trainer_class, "picture": _assets.bytes("pictures")[facility], "speeches": speeches,
		"class_name": Gen3Text.decode_fixed(data.id, _assets.bytes("class_names"), trainer_class * Gen3Layout.TRAINER_CLASS_NAME_SIZE, Gen3Layout.TRAINER_CLASS_NAME_SIZE),
		"party": _team(laid, kind, index), "flags": Gen3BattleSetup.TRAINER_TOWER | (Gen3BattleSetup.DOUBLE if pair else 0)}


func _team(laid: PackedByteArray, kind: int, index: int) -> Array[Dictionary]: # Whom it is made of goes by the floors cleared.
	var cleared: int = int(record(events)["cleared"]) % HEIGHT
	var level: int = events.party.reduce(func(top: int, mon: Dictionary) -> int: return top if bool(mon["egg"]) else maxi(top, int(mon["level"])), 0)
	var out: Array[Dictionary] = []
	match kind:
		Challenge.DOUBLE:
			for side: int in 2:
				out.append(_mon(_trainer(laid, side), _assets.bytes("double_mons")[cleared * 2 + side], level))
		Challenge.KNOCKOUT:
			out.append(_mon(_trainer(laid, index), _assets.bytes("knockout_mons")[cleared * 3 + index], level))
		_:
			for slot: int in 2:
				out.append(_mon(_trainer(laid, index), _assets.bytes("single_mons")[cleared * 2 + slot], level))
	return out


func _mon(trainer: PackedByteArray, index: int, level: int) -> Dictionary: # `CreateBattleTowerMon`.
	var row: PackedByteArray = trainer.slice(MONS_AT + index * MON_BYTES, MONS_AT + (index + 1) * MON_BYTES)
	var mon: Dictionary = Gen3Mon.create(data, data.gen3_species_number(row.decode_u16(0)), level, events.random, {"iv": 0, "personality": row.decode_u32(28),
		"ot_id": row.decode_u32(20), "item": row.decode_u16(2), "moves": range(4).map(func(slot: int) -> int: return row.decode_u16(4 + slot * 2)),
		"nickname": Gen3Text.decode_fixed(data.id, row, 32, NAME_BYTES)})
	var bits: int = row.decode_u32(24)
	mon["pp_ups"] = range((mon["moves"] as Array).size()).map(func(slot: int) -> int: return row[13] >> slot * 2 & 3)
	mon["evs"] = Array(row.slice(14, 20))
	mon["ivs"] = range(6).map(func(stat: int) -> int: return bits >> stat * 5 & 31)
	mon["ability_num"] = bits >> 31
	mon["friendship"] = row[43]
	Gen3Mon.calculate_stats(data, mon)
	mon["hp"] = Gen3Mon.max_hp(mon)
	return mon


func _challenge_type() -> void:
	if events.var_get(VAR_ARGUMENT) == 0:
		result(_kind(_floor()))


func _clear_floor() -> void:
	record(events)["cleared"] = int(record(events)["cleared"]) + 1


func _floor_cleared() -> void: # Only the next floor up is still to be won.
	var laid: PackedByteArray = _floor()
	result(int(laid.is_empty() or floor_index() != int(record(events)["cleared"]) or _layout() - LAYOUT_LOBBY > laid[1]))


func _start() -> void:
	var challenge: int = events.var_get(VAR_ARGUMENT)
	events.trainer_tower["challenge"] = challenge if challenge < CHALLENGES else 0
	validate(events, _assets)
	record(events).merge({"cleared": 0, "timer": 0, "met_owner": false, "checked": false}, true)
	events.tower_clock = true


func _owner_state() -> void:
	var row: Dictionary = record(events)
	events.tower_clock = false
	result(int(row["met_owner"]) + int(row["prize"] and row["checked"]))
	row["met_owner"] = true


func _give_prize() -> void:
	var item: int = _assets.bytes("prizes").decode_u16(_floor(0)[3] * 2)
	if record(events)["prize"]:
		result(2)
	elif events.bag.add(item, 1):
		services.strings[1] = String(data.item(item).get("name", ""))
		record(events)["prize"] = true
		result(0)
	else:
		result(1)


func _final_time() -> void:
	var row: Dictionary = record(events)
	result(2 if row["checked"] else int(int(row["best"]) <= int(row["timer"])))
	if not row["checked"]:
		row["best"] = mini(int(row["best"]), int(row["timer"]))
	row["checked"] = true


func _resume_clock() -> void:
	var row: Dictionary = record(events)
	if row["met_owner"]:
		return
	if int(row["timer"]) >= MOST_TIME:
		row["timer"] = MOST_TIME
	else:
		events.tower_clock = true


func _set_lost() -> void:
	record(events)["lost"] = true


func _status() -> void: # `GetTrainerTowerChallengeStatus`: 0 on coming back beaten.
	result(0 if record(events)["lost"] else 2)
	record(events)["lost"] = false


func _tell_time() -> void:
	var row: Dictionary = record(events)
	if int(row["timer"]) >= MOST_TIME:
		events.tower_clock = false
		row["timer"] = MOST_TIME
	var words: Array[String] = time_words(int(row["timer"]))
	for index: int in words.size():
		services.strings[index] = words[index]


func _doubles() -> void:
	result(services.doubles_state())


func _floor_count() -> void:
	var count: int = _assets.bytes("header")[0]
	result(int(count != _floor(0)[1]))
	if count != _floor(0)[1]:
		services.strings[0] = str(count)


func _should_warp() -> void: # `ShouldWarpToCounter`, whose two branches both say no.
	result(0)


func _music() -> void: # `PlayTrainerTowerEncounterMusic`.
	var trainer_class: int = _assets.bytes("classes")[_trainer(_floor(), events.var_get(VAR_FOE))[NAME_BYTES]]
	var table: PackedByteArray = _assets.bytes("class_music")
	var kind: int = 0
	for at: int in range(0, table.size(), 4):
		if table[at] == trainer_class:
			kind = table[at + 1]
			break
	requests.append({"kind": "play_song", "id": _assets.bytes("music").decode_u16(kind * 2)})


func _beaten() -> void:
	result(int(record(events)["met_owner"]))
