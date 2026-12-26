class_name Gen4TelevisionNews
extends RefCounted
## What the player does that Sinnoh's television hears of (`TVSegment_Save_*` and `TVBroadcast_Set*` of `tv_segment.c`),
## each written into a segment of [Gen4Television] as the cartridge lays it out. In Johto nobody listens.

enum Sighting {
	CAUGHT = 1, NOT_CAUGHT, FISHED, GROUP_LEFT, HIDDEN_ITEM = 6, SHOPPING, EGG, RENAMED = 10, TREASURE = 13, SAFARI = 15, STORAGE, HERBS, BERRIES,
	NO_BERRIES, GROUP_MADE, SEALS, FLAG_TAKEN, FLAG_LOST, BARE_VILLA = 25, FURNITURE,
} ## `TV_PROGRAM_SEGMENT_*` of the trainer sightings.
enum Record { TOWER = 1, SIZE = 3, SLOTS, RIBBONS, BERRIES, TRAPS = 8, FLAGS, BATTLE_POINTS, TRADES }

const NAME: int = 11 ## Letters, the end among them.
const FEW_BALLS: int = 2 ## Up to these, nobody tells of one that got away.
const FOE_FLED: int = 6 ## `BATTLE_RESULT_ENEMY_FLED`
const MOST: int = 999
const FIRST_ROD: int = 445
const BULK: int = 10
const HERBS: Array[int] = [34, 35, 36, 37] ## `Item_IsHerbalMedicine`
const GOOD_CROP: int = 4 ## `BerryPatches_GetPatchYieldRating`
const BEST_CROP: int = 5
const WINNINGS: int = 1000
const RIBBON_COUNTS: Array[int] = [15, 20, 25, 30, 35, 40]
const MANY_TRAPS: int = 10
const ROUND: int = 7
const MOST_POINTS: int = 9999
const MANY_POINTS: int = 30
const MANY_TRADES: int = 10
const COUNTED_RIBBONS: StringName = &"table/television_ribbons" ## `sRibbonMonDataParams`


static func _airs(state: Gen4State, platinum: bool = false) -> bool:
	var family: StringName = Gen4Layout.family(state.game)
	return family == &"platinum" or family == &"diamond" and not platinum


static func _body() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(Gen4Television.BODY)
	return out


static func _sighted(state: Gen4State, what: Sighting, body: PackedByteArray) -> void:
	Gen4Television.new(state).tell(Gen4Television.Kind.SIGHTINGS, what, body)


static func _recorded(state: Gen4State, what: Record, body: PackedByteArray) -> void:
	Gen4Television.new(state).tell(Gen4Television.Kind.RECORDS, what, body)


static func write_mon(to: PackedByteArray, at: int, data: GameData, mon: Dictionary) -> void: ## `TVSegment_CopyPokemonValues`
	var game: Variant = mon.get("met_game", 0)
	to.encode_u16(at, int(mon["species"]))
	to[at + 2] = Gen4Mon.gender(data, mon)
	to[at + 3] = int(mon.get("language", 2))
	to[at + 4] = int(Gen4MonCodec.GAMES.get(StringName(String(game)), 0)) if game is String or game is StringName else int(game)


static func write_nickname(to: PackedByteArray, flag: int, at: int, data: GameData, mon: Dictionary) -> void: ## `TVSegment_TryGetPokemonNickname`
	to[flag] = int(Gen4Mon.has_nickname(data, mon))
	if to[flag] == 1:
		Gen4Television.write_name(to, at, String(mon["nickname"]), NAME)


# --- Trainer sightings -------------------------------------------------------------------------------------------

static func fought(state: Gen4State, data: GameData, results: Dictionary, foe: Dictionary) -> void: ## `TVSegment_Save_CatchThatPokemonShow`, after a battle in the wild; [param foe] is the first of the other side.
	var balls: int = int(results.get("balls_thrown", 0))
	if balls == 0 or not _airs(state):
		return
	var outcome: int = int(results.get("outcome", Gen4BattleIds.BATTLE_RESULT_WIN))
	var caught: bool = outcome == Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON
	var lost: bool = outcome in [Gen4BattleIds.BATTLE_RESULT_WIN, Gen4BattleIds.BATTLE_RESULT_PLAYER_FLED, FOE_FLED] and balls > FEW_BALLS
	if not caught and not lost:
		return
	var mon: Dictionary = results["caught"] if caught else foe
	var body: PackedByteArray = _body()
	body.encode_s32(0, outcome)
	body.encode_u16(4, mini(balls, MOST))
	write_mon(body, 6, data, mon)
	write_nickname(body, 11, 12, data, mon)
	body.encode_u16(34, int(mon.get("ball", Gen4Mon.POKE_BALL)))
	_sighted(state, Sighting.CAUGHT if caught else Sighting.NOT_CAUGHT, body)


static func fished(state: Gen4State, data: GameData, rod: int, mon: Dictionary) -> void: ## [param mon] is empty when it got away.
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	if not mon.is_empty():
		write_mon(body, 0, data, mon)
	body.encode_u16(6, FIRST_ROD + rod)
	body.encode_s32(8, int(not mon.is_empty()))
	_sighted(state, Sighting.FISHED, body)


static func grouped(state: Gen4State, made: bool, name: String) -> void: ## `TVSegment_Save_LoveThatGroupCorner`
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	Gen4Television.write_name(body, 0, name, NAME)
	_sighted(state, Sighting.GROUP_MADE if made else Sighting.GROUP_LEFT, body)


static func found(state: Gen4State, item: int, place: int) -> void: ## `TVSegment_Save_HiddenItemBreakingNews`; [param place] is a map's name.
	var body: PackedByteArray = _body()
	body.encode_u16(0, item)
	body.encode_u16(2, place)
	_sighted(state, Sighting.HIDDEN_ITEM, body)


static func bought(state: Gen4State, item: int, amount: int) -> void: ## `TVSegment_Save_SinnohShoppingChampCorner`
	if amount < BULK or not _airs(state, true):
		return
	var body: PackedByteArray = _body()
	body.encode_u16(0, item)
	body[2] = amount
	_sighted(state, Sighting.SHOPPING, body)


static func hatched(state: Gen4State, data: GameData, mon: Dictionary, place: int) -> void: ## `TVSegment_Save_HappyHappyEggClub`
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	write_mon(body, 0, data, mon)
	body.encode_u16(6, place)
	_sighted(state, Sighting.EGG, body)


static func renamed(state: Gen4State, data: GameData, mon: Dictionary) -> void: ## `TVSegment_Save_RateThatNameChange`
	var body: PackedByteArray = _body()
	write_mon(body, 0, data, mon)
	Gen4Television.write_name(body, 6, String(mon["nickname"]), NAME)
	_sighted(state, Sighting.RENAMED, body)


static func dug(state: Gen4State, thing: int) -> void: ## `TVSegment_Save_UndergroundTreasuresCorner`, one at a time.
	var body: PackedByteArray = _body()
	body.encode_u16(0, thing)
	body.encode_u16(2, 1)
	_sighted(state, Sighting.TREASURE, body)


static func safari_begun(state: Gen4State) -> void: ## `TVBroadcast_ResetSafariGameData`
	if not _airs(state):
		return
	var television := Gen4Television.new(state)
	television.bytes[Gen4Television.SAFARI_AT] = 1
	television.bytes[Gen4Television.SAFARI_AT + 7] = 0
	television.keep()


static func safari_caught(state: Gen4State, data: GameData, mon: Dictionary) -> void: ## `TVBroadcast_UpdateSafariGameData`: the first is the one shown.
	if not _airs(state):
		return
	var television := Gen4Television.new(state)
	var count: int = Gen4Television.SAFARI_AT + 7
	if television.bytes[count] == 0:
		write_mon(television.bytes, Gen4Television.SAFARI_AT + 2, data, mon)
	television.bytes[count] = television.bytes[count] + 1 & 0xFF
	television.keep()


static func safari_over(state: Gen4State) -> void: ## `TVSegment_Save_SafariGameSpecialNewsBulletin`
	if not _airs(state):
		return
	var safari: PackedByteArray = Gen4Television.new(state).bytes.slice(Gen4Television.SAFARI_AT, Gen4Television.SAFARI_AT + 8)
	if safari[7] == 0:
		return
	var body: PackedByteArray = safari.slice(2)
	body.resize(Gen4Television.BODY)
	_sighted(state, Sighting.SAFARI, body)


static func stored(state: Gen4State, data: GameData) -> void: ## `TVSegment_Save_PokemonStorageSpecialNewsBulletin`: a party of boys only, or of girls.
	var hatched_ones: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon["egg"])
	var genders: Array = hatched_ones.map(func(mon: Dictionary) -> int: return Gen4Mon.gender(data, mon))
	if not _airs(state, true) or genders.is_empty() or genders[0] == Gen4Mon.GENDERLESS or genders.count(genders[0]) < genders.size():
		return
	var body: PackedByteArray = _body()
	write_mon(body, 0, data, hatched_ones[0])
	_sighted(state, Sighting.STORAGE, body)


static func cured(state: Gen4State, data: GameData, mon: Dictionary, item: int) -> void: ## `TVSegment_Save_HerbalMedicineTrainerSightingDummy`, which only Diamond and Pearl fill in.
	if item not in HERBS or not _airs(state) or _airs(state, true):
		return
	var body: PackedByteArray = _body()
	write_mon(body, 0, data, mon)
	body.encode_u16(6, item)
	_sighted(state, Sighting.HERBS, body)


static func harvested(state: Gen4State, item: int, rating: int, amount: int) -> void: ## `TVSegment_Save_PlantingAndWateringShow`
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	body.encode_u16(0, item)
	body[2] = rating
	body.encode_u16(4, amount)
	match rating:
		BEST_CROP:
			if not _airs(state, true):
				_recorded(state, Record.BERRIES, body)
		GOOD_CROP:
			_sighted(state, Sighting.BERRIES, body)
		0:
			_sighted(state, Sighting.NO_BERRIES, body)


static func sealed(state: Gen4State, data: GameData, mon: Dictionary, seal: int) -> void: ## `TVSegment_Save_SealClubShow`; [param seal] is the entry of its name.
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	write_mon(body, 0, data, mon)
	body[5] = randi() % 3
	body[6] = seal
	_sighted(state, Sighting.SEALS, body)


static func furnished(state: Gen4State, furniture: int = -1) -> void: ## `TVSegment_Save_HomeAndManor`, or of a villa without any.
	var body: PackedByteArray = _body()
	body[0] = furniture if furniture >= 0 else 1
	_sighted(state, Sighting.FURNITURE if furniture >= 0 else Sighting.BARE_VILLA, body)


# --- Records -----------------------------------------------------------------------------------------------------

static func tower_record(state: Gen4State, data: GameData, streak: int, mon: Dictionary, single: bool) -> void: ## `TVSegment_Save_BattleTowerMaster`
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	body.encode_u16(0, streak)
	write_mon(body, 2, data, mon)
	body[7] = int(single)
	_recorded(state, Record.TOWER, body)


static func measured(state: Gen4State, data: GameData, mon: Dictionary, millimetres: int) -> void: ## `TVSegment_Save_RecordsPokemonSize`
	if not _airs(state):
		return
	var body: PackedByteArray = _body()
	write_mon(body, 0, data, mon)
	body.encode_u32(8, millimetres)
	_recorded(state, Record.SIZE, body)


static func gambled(state: Gen4State, before: int, minutes: int) -> void: ## `TVSegment_Save_RecordsSlotGameMaster`
	if state.coins < before + WINNINGS or not _airs(state):
		return
	var body: PackedByteArray = _body()
	body.encode_u32(0, before)
	body.encode_u32(4, state.coins)
	body.encode_u32(8, minutes)
	_recorded(state, Record.SLOTS, body)


static func decorated(state: Gen4State, data: GameData, mon: Dictionary, ribbon: int) -> void: ## `TVSegment_Save_RibbonMaster`; [param ribbon] is its `MON_DATA_*`.
	if not _airs(state, true):
		return
	var files: Gen4Files = data.gen4_files()
	var counted: PackedByteArray = files.member(COUNTED_RIBBONS)
	var count: int = range(counted.size() / 2).filter(func(index: int) -> bool: return Gen4SummaryRules.has_ribbon(mon, Gen4SummaryRules.ribbon_data(files, counted.decode_u16(index * 2)))).size()
	if count not in RIBBON_COUNTS:
		return
	var number: int = range(Gen4SummaryRules.RIBBONS).find_custom(func(row: int) -> bool: return int(Gen4SummaryRules.ribbon(files, row)["data"]) == ribbon)
	var body: PackedByteArray = _body()
	write_nickname(body, 24, 0, data, mon)
	body[22] = int(Gen4SummaryRules.ribbon(files, number)["name"]) & 0xFF
	body[23] = count
	body[25] = Gen4Mon.gender(data, mon)
	body[26] = int(mon.get("language", 2))
	body.encode_u16(28, int(mon["species"]))
	_recorded(state, Record.RIBBONS, body)


static func disarmed(state: Gen4State, traps: Array[int]) -> void: ## `TVSegment_Save_TrapBustingMaster`, on the way up: how many, and the first.
	if traps.size() < MANY_TRAPS or not _airs(state):
		return
	var body: PackedByteArray = _body()
	body.encode_u16(0, traps[0])
	body.encode_u16(2, mini(traps.size(), MOST))
	_recorded(state, Record.TRAPS, body)


static func points_won(state: Gen4State, count: int) -> void: ## `TVBroadcast_UpdateBattlePointData`
	if not _airs(state, true):
		return
	var television := Gen4Television.new(state)
	var at: int = Gen4Television.POINTS_AT
	television.bytes[at] = 1
	television.bytes.encode_u32(at + 4, mini(television.bytes.decode_u32(at + 4) + count, MOST_POINTS))
	television.keep()


static func new_day(state: Gen4State) -> void: ## `sub_0206F2F0`: the points and trades of the days before.
	if not _airs(state, true):
		return
	var television := Gen4Television.new(state)
	var points: int = Gen4Television.POINTS_AT
	var trades: int = Gen4Television.TRADES_AT
	if television.bytes.decode_u32(points + 4) >= MANY_POINTS:
		television.tell(Gen4Television.Kind.RECORDS, Record.BATTLE_POINTS, television.take(points, 8))
	if television.bytes.decode_u16(trades + 2) >= MANY_TRADES:
		television.tell(Gen4Television.Kind.RECORDS, Record.TRADES, television.take(trades, 4))
	television.bytes.encode_u32(points + 4, 0)
	television.bytes.encode_u16(trades + 2, 0)
	television.keep()


# --- What the reporters will ask about -----------------------------------------------------------------------------

static func contest_over(state: Gen4State, data: GameData, mon: Dictionary, kind: int, rank: int, place: int) -> void: ## `TVBroadcast_SetContestHallShowInfo`; [param place] from 1.
	var television := Gen4Television.new(state)
	var at: int = Gen4Television.CONTEST_AT
	television.bytes[at] = 1
	write_mon(television.bytes, at + 2, data, mon)
	television.put(at + 7, PackedByteArray([rank, kind, place]))
	television.keep()


static func strolled(state: Gen4State, data: GameData, mon: Dictionary) -> void: ## `sub_0206CF48`, in Amity Square.
	var television := Gen4Television.new(state)
	var at: int = Gen4Television.AMITY_AT
	television.bytes[at] = 1
	television.bytes[at + 31] = 0
	television.bytes[at + 30] = Gen4Mon.nature(mon)
	write_mon(television.bytes, at + 2, data, mon)
	write_nickname(television.bytes, at + 7, at + 8, data, mon)
	television.keep()


static func picked_up(state: Gen4State, what: int, accessory: bool) -> void: ## `sub_0206CFB4` and `sub_0206CF9C`, by the Pokémon that walked along.
	var television := Gen4Television.new(state)
	var at: int = Gen4Television.AMITY_AT
	television.bytes[at + 31] = 2 if accessory else 1
	if accessory:
		television.bytes[at + 32] = what
	else:
		television.bytes.encode_u16(at + 34, what)
	television.keep()


static func cooked(state: Gen4State, type: int) -> void: ## `TVBroadcast_SetPoffinCookingInfo`
	var television := Gen4Television.new(state)
	television.put(Gen4Television.POFFIN_AT, PackedByteArray([1, type]))
	television.keep()


static func tower_round(state: Gen4State, won: bool, streak: int) -> void: ## `sub_0206CFE4`
	if streak < ROUND or not _airs(state):
		return
	var television := Gen4Television.new(state)
	television.put(Gen4Television.TOWER_AT, PackedByteArray([1, int(won), streak & 0xFF, streak >> 8 & 0xFF]))
	television.keep()


static func hall_round(state: Gen4State, data: GameData, mon: Dictionary) -> void: ## `sub_0206D048`: the Battle Hall alone.
	if not _airs(state, true):
		return
	var television := Gen4Television.new(state)
	var at: int = Gen4Television.HALL_AT
	television.bytes[at] = 1
	write_mon(television.bytes, at + 2, data, mon)
	write_nickname(television.bytes, at + 7, at + 8, data, mon)
	television.keep()
