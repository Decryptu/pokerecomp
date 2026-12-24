class_name Gen3EventData
extends RefCounted

## `event_data.c`'s flags and vars: flag 0 reads clear and ignores writes; `VarGet` returns an id below `VARS_START` itself.

const VARS_START: int = 0x4000
const TEMP_FLAGS_COUNT: int = 0x20
const TEMP_VARS_COUNT: int = 0x10
const STRENGTH_FLAG: Dictionary = {
	&"ruby": 0x829, &"sapphire": 0x829, &"firered": 0x805, &"leafgreen": 0x805, &"emerald": 0x889,
}
## The system flags `ClearTempFieldEventData` clears after the temporary ones.
const CLEARED_SYSTEM_FLAGS: Dictionary = {
	&"ruby": [0x84D, 0x84E, STRENGTH_FLAG[&"ruby"], 0x861],
	&"sapphire": [0x84D, 0x84E, STRENGTH_FLAG[&"sapphire"], 0x861],
	&"firered": [0x803, 0x804, STRENGTH_FLAG[&"firered"], 0x807, 0x842],
	&"leafgreen": [0x803, 0x804, STRENGTH_FLAG[&"leafgreen"], 0x807, 0x842],
	&"emerald": [0x8AD, 0x8AE, STRENGTH_FLAG[&"emerald"], 0x8C1, 0x880],
}
const SAVED: Array[StringName] = [ # What a save keeps beside the flags, the vars and the models with rows of their own.
	&"weather", &"weather_cycle_stage", &"flash_level", &"saved_music", &"stats", &"secret_bases", &"party", &"player_name", &"rival_name",
	&"registered_item", &"last_heal_location", &"daycare", &"roamer", &"fame_checker", &"gender", &"trainer_id", &"play_time", &"clock_offset",
	&"berry_minute", &"options", &"dex_seen", &"dex_caught", &"decorations", &"base_decorations", &"room_decorations", &"registered_trainers", &"hall_of_fame", &"continue_warp",
	&"dex_view", &"mailbox", &"easy_chat", &"frontier", &"pokeblocks", &"blender_records", &"trainer_tower", &"television", &"lilycove_lady", &"mauville_man", &"walda",
	&"contest_winners",
]
const DEX_LOOKS: Dictionary = {201: "unown", 327: "spinda"} # `unownPersonality` and `spindaPersonality`, in [member dex_view].

var berries: Gen3BerryTrees
## The field's `gRngValue`, which is not saved.
var random := Gen3Random.new()
var game: StringName
## `gSaveBlock1Ptr->weather` and `weatherCycleStage`.
var weather: int = 0
var weather_cycle_stage: int = 0
var flash_level: int = 0
var saved_music: int = 0 # `gSaveBlock1Ptr->savedMusic`, which outranks the map's until the next map.
## `IncrementGameStat`'s counters by `GAME_STAT_*`.
var stats: Dictionary = {}
## `gSaveBlock1Ptr->secretBases[].secretBaseId`, the player's first, and secret_base.c's `sCurSecretBaseId`.
var secret_bases: Array[int] = []
var current_secret_base: int = 0
var bag: Gen3Bag # `gSaveBlock1Ptr`'s items, money and coins; hosts create it, since it reads item pockets.
var party: Array[Dictionary] = [] # `gPlayerParty`: `species`, `nickname`, `moves`, `egg`, `hp`, `personality` and `ot_id`, with no empty rows.
var player_name: String = ""
var rival_name: String = "" # FireRed and LeafGreen's `gSaveBlock1Ptr->rivalName`.
var registered_item: int = 0 # `gSaveBlock1Ptr->registeredItem`.
var last_heal_location: Dictionary = {}
var first_visit: bool = false # `sHasVisitedMapBefore`, true the first time despite its name.
var battle_outcome: int = 0 # `gBattleOutcome`.
var battle_results: Dictionary = {} # `gBattleResults` of the last battle, and its `flags`.
var controls_locked: bool = false # script.c's `sLockFieldControls`.
var help_context: int = 0 # FireRed's HELP context as a script sets it, and the one kept while another shows; 0 is the map's own.
var help_kept: int = 0
var pc_away: bool = false # `gPlayerPcMenuManager.notInRoom`: the last PC was not the bedroom's.
var script_delay: int = 0 # scrcmd.c::sPauseCounter is shared by foreground and immediate contexts.
var storage: Gen3Storage # `gPokemonStorage`; [method Gen3Storage.of] creates it, since it reads moves' PP.
var daycare: Dictionary = Gen3Daycare.empty()
var roamer: Dictionary = {} # `gSaveBlock1Ptr->roamer` with its location, empty while none is out.
var fame_checker: Dictionary = {} # FireRed's `fameChecker`: person to {`state`, `texts`}.
var gender: int = 0 # `gSaveBlock2Ptr->playerGender`: 0 is the boy.
var trainer_id: int = 0 # `playerTrainerId`'s four bytes; the low half is the number shown.
var play_time: Dictionary = {"hours": 0, "minutes": 0, "seconds": 0, "frames": 0}
var clock_offset: int = 0 # Seconds between the host's clock and [method Gen3Clock.local]'s day 0.
var berry_minute: int = 0 # `lastBerryTreeUpdate`, in minutes of [Gen3Clock].
enum ButtonMode { NORMAL, LR, L_IS_A }

var options: Dictionary = {"text_speed": 1, "scene": true, "style": 0, "stereo": false, "button_mode": 0, "frame": 0}
var dex_seen: Dictionary = {} # By national number.
var dex_caught: Dictionary = {}
var decorations: Array[int] = []
var base_decorations: Array = [] # What [Gen3Decor] placed in the player's secret base, and in their room.
var room_decorations: Array = []
var registered_trainers: Dictionary = {} # The trainers Emerald's Match Call knows, by id.
var trainer_tower: Dictionary = {} # `gSaveBlock1Ptr->trainerTower` and `towerChallengeId`, or Emerald's `trainerHill` and `trainerHillTimes`, by [method Gen3TimeAttack.record].
var tower_clock: bool = false # Whether `gMain.vblankCounter1` counts on that challenge's timer; no save keeps it.
var frontier: Dictionary = {} # `gSaveBlock2Ptr->frontier`, what the lobbies' scripts read back.
var saved_party: Array = [] # `gSaveBlock1Ptr->playerParty`: the save's own, until `SavePlayerParty` writes over it.
var chosen_party: Array[int] = [] # `gSelectedOrderFromParty`, as party indexes.
var hall: StringName = &"" # Which of the Frontier's halls with rules of its own the player walks: `pike`, `pyramid`, `pyramid_top`, or `partners` for the Tower's room of partners.
var pike_room: Dictionary = {} # What the Battle Pike keeps of its room out of the save: its `kind`, the `status` given there and the Pokémon it came `by`, and the `npc`.
var rented: Dictionary = {} # What the Battle Factory keeps out of the save: the rows `drawn` for an opponent, the `foes` made of them, and whether anything was `swapped`.
var hall_of_fame: Array = [] # Each clear's party, the first one first.
var continue_warp: Dictionary = {} # `continueGameWarp`: where the next CONTINUE starts after the credits, once.
var dex_view: Dictionary = {"national": false, "order": 0} # `pokedex.mode` and `pokedex.order`, beside [constant DEX_LOOKS].
var mailbox: Array = [] # The PC's letters, [Gen3Mailbox] rows.
var pokeblocks: Array = [] # The case's slots, [Gen3Pokeblocks] rows.
var blender_records: Array[int] = [0, 0, 0] # The highest speeds of two, three and four players, in hundredths of a turn a minute.
var feeders := Gen3SafariFeeders.new()
var pokeblock_place := Vector2i.ZERO # Where the case was left, as scroll and row; a new session starts at the top.
var easy_chat: Dictionary = {} # The player's phrases and `trendy`, the hipster's words, by [Gen3EasyChat]'s names.
var mauville_man: Dictionary = {} # `oldMan`, by [Gen3MauvilleMan]; the song is in [member easy_chat].
var lilycove_lady: Dictionary = {} # `lilycoveLady`, by [Gen3LilycoveLady].
var walda: Dictionary = {} # `waldaPhrase`, by [Gen3Walda].
var television: Dictionary = {} # `tvShows`, `pokeNews`, the mass outbreak and `gabbyAndTyData`, by [Gen3Television].
var contest_winners: Array = [] # `contestWinners`, by [Gen3ContestWinners].
var contest: Gen3Contest # The one being held or just over, from the lobby to the hall and back.
var contest_slot: int = 0 # `gContestMonPartyIndex`.
var _flags: Dictionary = {}
var _vars: Dictionary = {}


func _init(game_id: StringName) -> void:
	game = game_id


func in_challenge() -> bool: # `InBattlePike() || CurrentBattlePyramidLocation() != PYRAMID_LOCATION_NONE || InTrainerHillChallenge()`.
	return hall in [&"pike", &"pyramid", &"pyramid_top", &"hill"]


func set_heal_location(id: int) -> void:
	var location: Dictionary = Gen3Warp.heal_location(game, id)
	if not location.is_empty():
		last_heal_location = location


func flag_get(id: int) -> bool:
	return _flags.has(id & 0xFFFF)


func flag_set(id: int) -> void:
	if id & 0xFFFF != 0:
		_flags[id & 0xFFFF] = true


func flag_clear(id: int) -> void:
	_flags.erase(id & 0xFFFF)


func var_get(id: int) -> int:
	id &= 0xFFFF
	return int(_vars.get(id, 0)) if id >= VARS_START else id


func var_set(id: int, value: int) -> void:
	if id & 0xFFFF >= VARS_START:
		_vars[id & 0xFFFF] = value & 0xFFFF


func clear_temp() -> void: # `ClearTempFieldEventData`, run on every map load.
	for id: int in TEMP_FLAGS_COUNT:
		_flags.erase(id)
	for id: int in TEMP_VARS_COUNT:
		_vars.erase(VARS_START + id)
	for id: int in CLEARED_SYSTEM_FLAGS[game]:
		_flags.erase(id)


func increment_stat(id: int) -> void: # `IncrementGameStat`: counters stop at 0xFFFFFF.
	stats[id] = mini(int(stats.get(id, 0)) + 1, 0xFFFFFF)


func to_row() -> Dictionary: # JSON-safe; [method from_row] takes it back from JSON.
	var row: Dictionary = {"flags": _flags.keys(), "vars": _vars.duplicate()}
	for key: StringName in SAVED:
		var value: Variant = get(key)
		row[String(key)] = value.duplicate(true) if value is Array or value is Dictionary else value
	if bag != null:
		row["bag"] = bag.to_row()
	if berries != null:
		row["berries"] = berries.to_row()
	if storage != null:
		row["storage"] = storage.to_row()
	return row


func from_row(data: GameData, row: Dictionary) -> void: # A key the save lacks keeps its default.
	for id: Variant in row.get("flags", []):
		flag_set(int(id))
	_vars = Gen3Mon.integers(row.get("vars", {}))
	for key: StringName in SAVED:
		if not row.has(String(key)):
			continue
		var value: Variant = Gen3Mon.integers(row[String(key)])
		var kept: Variant = get(key)
		if kept is Array and value is Array:
			(kept as Array).assign(value)
		elif kept is Dictionary and value is Dictionary:
			(kept as Dictionary).merge(value, true)
		elif typeof(kept) == typeof(value):
			set(key, value)
	saved_party = party.duplicate(true) # `LoadPlayerParty` copies it out of there.
	bag = Gen3Bag.new(data, self)
	bag.from_row(row.get("bag", {}))
	berries = Gen3BerryTrees.new(data, random)
	berries.from_row(String(row.get("berries", "")))
	if row.has("storage"):
		Gen3Storage.of(data, self).from_row(row["storage"])


func set_seen(national: int, personality: int = -1) -> void: # `GetSetPokedexFlag`, or with a [param personality] `HandleSetPokedexFlag`.
	_note_look(dex_seen, national, personality)
	dex_seen[national] = true


func set_caught(national: int, personality: int = -1) -> void:
	_note_look(dex_caught, national, personality)
	dex_seen[national] = true
	dex_caught[national] = true


func _note_look(known: Dictionary, national: int, personality: int) -> void:
	if personality >= 0 and DEX_LOOKS.has(national) and not known.has(national):
		dex_view[DEX_LOOKS[national]] = personality


func dex_look(national: int) -> int: # The personality the Pokédex shows a species by.
	return int(dex_view.get(DEX_LOOKS.get(national, ""), 0))


func seen_count(within: Dictionary = {}) -> int: # [param within] is a regional Pokédex by national number, [method Gen3Dex.regional]; empty counts the national one.
	return _dex_count(dex_seen, within)


func caught_count(within: Dictionary = {}) -> int:
	return _dex_count(dex_caught, within)


static func _dex_count(numbers: Dictionary, within: Dictionary) -> int:
	return numbers.size() if within.is_empty() else numbers.keys().reduce(func(count: int, national: int) -> int: return count + int(within.has(national)), 0)


func shoulder(buttons: Array[int]) -> int: # `GetLRKeysPressed`: -1 for L and 1 for R when the options have them turn pages.
	return int(PokeButton.R in buttons) - int(PokeButton.L in buttons) if int(options["button_mode"]) == ButtonMode.LR else 0


func press_shoulder(buttons: Array[int]) -> void: # `ReadKeys`: L is A as well when the options say so.
	if int(options["button_mode"]) == ButtonMode.L_IS_A and PokeButton.L in buttons and PokeButton.A not in buttons:
		buttons.append(PokeButton.A)
