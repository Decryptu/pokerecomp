class_name Gen4FieldRecords
extends RefCounted
## What the game counts of the player's deeds (`game_records.c`), and how full the Pokédex is (`pokedex.c`). The
## counts are `state.extra.records`, by the family's own numbers.

const MOST: int = 999999999
const MOST_SCORE: int = 99999999
const SCORE: Dictionary[StringName, int] = {&"diamond": 0, &"platinum": 1, &"heartgold": 2}
const BERRIES_PLANTED: Dictionary[StringName, int] = {&"diamond": 3, &"platinum": 4, &"heartgold": 5}
const HALL_OF_FAME: int = 0x49 ## `RECORD_TIMES_ENTERED_HALL_OF_FAME`, Platinum's alone.
const POINTS_WON: Dictionary[StringName, int] = {&"platinum": 0x44, &"heartgold": 0x45}
const POINTS_SPENT: Dictionary[StringName, int] = {&"platinum": 0x45, &"heartgold": 0x46}
const FIRST_SCORES: Array[int] = [1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 7, 7, 7, 10, 10, 11, 11, 11, 11, 20, 30, 35, 40, 500, 10000]
const SINNOH_SCORES: Array[int] = [30, 30, 2, 5, 1, 1, 5, 3, 1, 1, 7, 7, 7, 7, 1000, 11, 20, 10, 15, 11, 11, 10, 10] ## The Underground's come first.
const JOHTO_SCORES: Array[int] = [
	1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 7, 7, 7, 10, 10, 11, 11, 11, 20, 30, 35, 40, 500, 10000, 7, 7, 7, 7, 1000, 11, 20, 10, 15, 11, 11, 10, 10,
]
const RARE: Dictionary[StringName, Array] = { ## Not needed for a complete National Pokédex.
	&"diamond": [151, 249, 250, 251, 385, 386, 489, 490, 491, 492, 493],
	&"platinum": [151, 249, 250, 251, 385, 386, 489, 490, 491, 492, 493],
	&"heartgold": [151, 251, 385, 386, 489, 490, 491, 492, 493],
}
const RARE_NEARBY: Dictionary[StringName, Array] = {&"diamond": [490], &"platinum": [], &"heartgold": [151, 251]}
const NEARBY: Dictionary[StringName, int] = {&"diamond": 150, &"platinum": 210, &"heartgold": 254}
const SPECIES: int = 493
const JOHTO_FEATS: Array[int] = [0xF1, 0x184] ## Flags: the record of every event of the Pokéathlon beaten, and a crown of Shiny Leaves.
const LONG_STREAK: int = 100
const STREAKS: Array[int] = [0, 2, 4, 6, 8] ## Of the Battle Tower's numbers, the best of each of its ways.
const PLATINUM_FLAG: int = 50 ## Captured from others' bases: `BASE_FLAG_PLATINUM`.

const RED: int = 260 ## `TRAINER_PKMN_TRAINER_RED_RED`

enum Event { BADGE = 23, HALL_OF_FAME = 24 } ## `TRAINER_SCORE_EVENT_*`


static func progress(state: Gen4State, data: GameData) -> Dictionary: ## What [method Gen2ModProgress.of_ds] asks of each generation.
	var out: Dictionary = {&"hall_of_fame": state.flag(Gen4FieldFlags.CLEARED), &"starter_species": state.variable(Gen4FieldFlags.VAR_STARTER),
		&"national_dex": state.has_national_dex()}
	if Gen4Layout.family(state.game) == &"heartgold":
		out[&"beat_red"] = Gen4FieldSight.beaten(state, RED)
	if data != null:
		out[&"regional_caught_count"] = count(data.gen4_files(), state.dex_caught, true)
	return out


static func value(state: Gen4State, record: int) -> int:
	return int(state.extra.get("records", {}).get(record, 0))


static func add(state: Gen4State, record: int, amount: int = 1) -> void:
	var records: Dictionary = state.extra.get_or_add("records", {})
	records[record] = mini(int(records.get(record, 0)) + amount, MOST)


static func score(state: Gen4State, family: StringName, event: int) -> void: ## `GameRecords_IncrementTrainerScore`
	var points: Array[int] = JOHTO_SCORES if family == &"heartgold" else FIRST_SCORES + SINNOH_SCORES
	var record: int = SCORE[family]
	add(state, record, mini(points[event] if event < points.size() else 0, MOST_SCORE - value(state, record)))


static func nearby(files: Gen4Files, species: int) -> bool: ## Has a number of the regional Pokédex (`Pokemon_SinnohDexNumber`, `SpeciesToJohtoDexNo`): Johto's cartridges hold Sinnoh's as well.
	var numbers: PackedByteArray = files.member(&"johtozukan" if files.has(&"johtozukan") else &"pokezukan", 0)
	return species * 2 + 1 < numbers.size() and numbers.decode_u16(species * 2) != 0


static func count(files: Gen4Files, found: Dictionary, regional: bool, without: Array = []) -> int:
	var out: int = 0
	for species: int in found:
		out += int(species > 0 and species <= SPECIES and species not in without and (not regional or nearby(files, species)))
	return out


static func told(files: Gen4Files, state: Gen4State, family: StringName) -> int: ## `Pokedex_CountSeen`, HeartGold's `Pokedex_CountDexOwned`: what the trainer card and the save say of the Pokédex.
	if not Gen4PokedexRecords.is_obtained(state):
		return 0
	return count(files, state.dex_caught if family == &"heartgold" else state.dex_seen, not Gen4PokedexRecords.is_national(state))


static func regional_done(files: Gen4Files, state: Gen4State, family: StringName) -> bool: ## Johto's wants them caught, Sinnoh's seen.
	return count(files, state.dex_caught if family == &"heartgold" else state.dex_seen, true, RARE_NEARBY[family]) >= NEARBY[family]


## `TrainerCase_CalculateTrainerCardLevel`, HeartGold's `sub_020691E8`: a colour of the trainer card for each feat.
static func card_level(files: Gen4Files, state: Gen4State, family: StringName) -> int:
	var feats: Array[bool] = [state.flag(Gen4FieldFlags.CLEARED), national_done(files, state, family), _long_streak(state, family)]
	if family == &"heartgold":
		feats.append_array(JOHTO_FEATS.map(state.flag))
	else:
		feats.append(range(Gen4SuperContest.Kind.size()).any(func(kind: int) -> bool: return state.flag(Gen4SuperContest.MASTER_FLAG + kind)))
		feats.append(int(state.extra.get("underground", {}).get("record", {}).get("flags_captured", 0)) >= PLATINUM_FLAG)
	return feats.count(true)


static func _long_streak(state: Gen4State, family: StringName) -> bool:
	return STREAKS.any(func(number: int) -> bool: return best_streak(state, family, number) >= LONG_STREAK)


static func best_streak(state: Gen4State, family: StringName, number: int) -> int: ## [param number] is one of [constant STREAKS]. Diamond has them among its records.
	if family == &"diamond":
		return value(state, Gen4FrontierTower.STREAKS + number)
	var stats: Array = state.extra.get("frontier", {}).get("stats", [])
	return int(stats[number]) if number < stats.size() else 0


static func national_done(files: Gen4Files, state: Gen4State, family: StringName) -> bool:
	return count(files, state.dex_caught, false, RARE[family]) >= SPECIES - RARE[family].size()
