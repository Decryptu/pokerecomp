class_name Gen3PartySpecials
extends Gen3Specials # The specials that read or change the party, the storage, the daycare and the Pokédex.

const ROWS: Dictionary = {
	"BufferMonNickname": [&"_nickname"], "BufferMoveDeleterNicknameAndMove": [&"_nickname_and_move"],
	"CountPartyAliveNonEggMons_IgnoreVar0x8004Slot": [&"_alive_others"], "CountPartyAliveNonEggMons": [&"_alive_everywhere"],
	"CreateInGameTradePokemon": [&"_create_trade"], "GetInGameTradeSpeciesInfo": [&"_trade_info"],
	"GetTradeSpecies": [&"_trade_species"], "DoInGameTradeScene": [&"_trade_scene"],
	"GetDaycareState": [&"_daycare_state"], "GetDaycareMonNicknames": [&"_daycare_names"],
	"SetDaycareCompatibilityString": [&"_daycare_compatibility"], "GetSelectedMonNicknameAndSpecies": [&"_selected"],
	"StoreSelectedPokemonInDaycare": [&"_daycare_store"], "GetDaycareCostAndPrepareString": [&"_daycare_cost", false],
	"GetNumLevelsGainedFromDaycare": [&"_daycare_levels", false], "TakePokemonFromDaycare": [&"_daycare_take"],
	"ShowDaycareLevelMenu": [&"_daycare_menu"], "GiveEggFromDaycare": [&"_daycare_egg", true],
	"RejectEggFromDayCare": [&"_daycare_egg", false], "PutMonInRoute5Daycare": [&"_route5_store"],
	"GetCostToWithdrawRoute5DaycareMon": [&"_daycare_cost", true], "IsThereMonInRoute5Daycare": [&"_route5_occupied"],
	"GetNumLevelsGainedForRoute5DaycareMon": [&"_daycare_levels", true], "TakePokemonFromRoute5Daycare": [&"_route5_take"],
	"CheckDaycareMonReceivedMail": [&"_zero"], "EggHatch": [&"_hatch"],
	"GetLeadMonFriendshipScore": [&"_friendship_score"], "GetNumMovesSelectedMonHas": [&"_move_count"],
	"IsMonOTIDNotPlayers": [&"_foreign_id"], "MonOTNameNotPlayer": [&"_foreign_name"], "IsSelectedMonEgg": [&"_is_egg"],
	"MoveDeleterForgetMove": [&"_forget_move"], "SavePlayerParty": [&"_save_party"], "LoadPlayerParty": [&"_load_party"],
	"ReducePlayerPartyToSelectedMons": [&"_reduce_party"], "CallFrontierUtilFunc": [&"_frontier_util"], "ScriptCheckFreePokemonStorageSpace": [&"_storage_space"],
	"ScriptGetPartyMonSpecies": [&"_party_species"], "GetPCBoxToSendMon": [&"_send_box"],
	"ShouldShowBoxWasFullMessage": [&"_box_was_full"], "ScriptGetPokedexInfo": [&"_dex_info"], "SetSeenMon": [&"_set_seen"],
	"IsNationalPokedexEnabled": [&"_national"], "EnableNationalPokedex": [&"_enable_national"],
	"HasAllHoennMons": [&"_has_all", [1, 200], true], "HasAllKantoMons": [&"_has_all", [1, 150], false],
	"HasAllMons": [&"_has_all_national"], "GetStarterSpecies": [&"_starter"], "IsStarterInParty": [&"_starter_in_party"],
	"IsGrassTypeInParty": [&"_grass_in_party"], "DoesPlayerPartyContainSpecies": [&"_party_contains", false],
	"PlayerPartyContainsSpeciesWithPlayerID": [&"_party_contains", true], "IsBadEggInParty": [&"_zero"],
	"IsDodrioInParty": [&"_result_species", 85], "IsPokemonJumpSpeciesInParty": [&"_result_zero"],
	"DoesPartyHaveEnigmaBerry": [&"_enigma_berry"], "CheckRelicanthWailord": [&"_relicanth_wailord"],
	"CheckLeadMonCool": [&"_condition", 0], "CheckLeadMonBeauty": [&"_condition", 1], "CheckLeadMonCute": [&"_condition", 2],
	"CheckLeadMonSmart": [&"_condition", 3], "CheckLeadMonTough": [&"_condition", 4],
	"Special_AreLeadMonEVsMaxedOut": [&"_evs_maxed"], "LeadMonHasEffortRibbon": [&"_has_effort"],
	"GiveLeadMonEffortRibbon": [&"_give_effort"], "IsLeadMonNicknamedOrNotEnglish": [&"_lead_nicknamed"],
	"IsLastMonThatKnowsSurf": [&"_last_surfer"], "LoadWallyZigzagoon": [&"_wally"], "DaisyMassageServices": [&"_massage"],
	"CapeBrinkGetMoveToTeachLeadPokemon": [&"_cape_brink"], "HasLearnedAllMovesFromCapeBrinkTutor": [&"_cape_brink_learned"],
	"CompareSeedotSize": [&"_compare_size", 273, 0x4047], "GetSeedotSizeRecordInfo": [&"_size_record", 273, 0x4047],
	"CompareLotadSize": [&"_compare_size", 270, 0x404F], "GetLotadSizeRecordInfo": [&"_size_record", 270, 0x404F],
	"CompareShroomishSize": [&"_compare_size", 285, 0x4047], "GetShroomishSizeRecordInfo": [&"_size_record", 285, 0x4047],
	"CompareBarboachSize": [&"_compare_size", 339, 0x404F], "GetBarboachSizeRecordInfo": [&"_size_record", 339, 0x404F],
	"CompareHeracrossSize": [&"_compare_size", 214, 0x403D], "GetHeracrossSizeRecordInfo": [&"_size_record", 214, 0x403D],
	"CompareMagikarpSize": [&"_compare_size", 129, 0x4040], "GetMagikarpSizeRecordInfo": [&"_size_record", 129, 0x4040],
	"RetrieveLotteryNumber": [&"_lottery_number"], "PickLotteryCornerTicket": [&"_lottery_ticket"],
	"GetPokeblockNameByMonNature": [&"_favorite_pokeblock"], "GetFirstFreePokeblockSlot": [&"_free_pokeblock_slot"], "BufferLottoTicketNumber": [&"_lottery_text"], "GameClear": [&"_game_clear"],
	"TryPutNameRaterShowOnTheAir": [&"_renamed"], "NameRaterWasNicknameChanged": [&"_renamed"], "InitRoamer": [&"_init_roamer"], "UpdateTrainerCardPhotoIcons": [&"_card_icons"],
	"SampleResortGorgeousMonAndReward": [&"_resort_gorgeous"],
	"ChoosePartyForBattleFrontier": [&"_refuse", "ChoosePartyForBattleFrontier"], "ChooseBattleTowerPlayerParty": [&"_refuse", "ChooseBattleTowerPlayerParty"],
}
const SPECIES_EGG: int = 412
const TRADED_FRIENDSHIP: int = 70
const VAR_STARTER_MON: Dictionary = {&"ruby": 0x4023, &"firered": 0x4031, &"emerald": 0x4023}
const STARTERS: Dictionary = {&"ruby": [252, 255, 258], &"firered": [1, 7, 4], &"emerald": [252, 255, 258]}
const GRASS: int = 12
const FULL_EVS: int = 510
const RIBBON_FLAG: Dictionary = {&"ruby": 0x83B, &"firered": 0x83B, &"emerald": 0x89B}
const GAME_CLEAR_FLAG: Dictionary = {&"ruby": 0x804, &"firered": 0x82C, &"emerald": 0x864}
const STAT_FIRST_HOF_TIME: int = 1
const STAT_RIBBONS: int = 42
const MOVE_SURF: int = 57
const FRIENDSHIP_STEPS: Array[int] = [1, 50, 100, 150, 200, 255]
const CAPE_BRINK: Array = [[3, 338, 15, 0x2DE], [6, 307, 16, 0x2DF], [9, 308, 17, 0x2E0]] # Species, move, tutor, flag.
const LOTTERY_PRIZES: Array[int] = [0x45, 0xB6, 0x19, 1]
const SIZE_STEPS: Array = [[290, 1, 0], [300, 1, 10], [400, 2, 110], [500, 4, 310], [600, 20, 710], [700, 50, 2710],
	[800, 100, 7710], [900, 150, 17710], [1000, 150, 32710], [1100, 100, 47710], [1200, 50, 57710], [1300, 20, 62710],
	[1400, 5, 64710], [1500, 2, 65210], [1600, 1, 65410], [1700, 1, 65510]]
const DEFAULT_SIZES: Array[int] = [0x8000, 0x8100]
const VAR_RESORT_MON: int = 0x4036
const VAR_RESORT_STEPS: int = 0x4035
const VAR_RESORT_REWARD: int = 0x403B
const RESORT_REWARDS: Array[int] = [0x6B, 0x6A, 0x6C, 0x6D, 0x6E, 0x44]
const LUXURY_BALL: int = 0xB

var daycare: Gen3Daycare
const GET_STATUS: int = 0 # `FRONTIER_UTIL_FUNC_*`.
const GET_DATA: int = 1
const SET_DATA: int = 2
const SAVE_PARTY: int = 6
const NO_CHALLENGE: int = 0xFF
const VAR_CHALLENGE_STATUS: int = 0x4000
const FRONTIER_DATA: Array[String] = ["status", "level_mode", "battle", "paused", "", "", "unrecorded"] # `FRONTIER_DATA_*` in [member Gen3EventData.frontier].
const BATTLE_OUTCOME: int = 5
const SELECTED_ORDER: int = 4 # `FRONTIER_DATA_SELECTED_MON_ORDER`.

var _saved_party: Array = [] # `gSaveBlock1Ptr->playerParty` between `SavePlayerParty` and `LoadPlayerParty`.
var _trade: Dictionary = {} # `gEnemyParty[0]` between `CreateInGameTradePokemon` and the scene.


func rows() -> Dictionary:
	return ROWS


func _init(host_services: Gen3ScriptServices, player: Gen3PlayerAvatar) -> void:
	super(host_services, player)
	daycare = Gen3Daycare.new(data, events)


func _mon(id: int = 0x8004) -> Dictionary: # The party member a variable names.
	var index: int = events.var_get(id)
	return events.party[index] if index < events.party.size() else {}


func _favorite_pokeblock() -> int: # `CopyMonFavoritePokeblockName`.
	var blocks := Gen3Pokeblocks.new(data, events)
	var color: int = blocks.favorite(Gen3Mon.nature(_lead()))
	if color != 0:
		services.strings[0] = blocks.title(color)
	return int(color != 0)


func _free_pokeblock_slot() -> int:
	return Gen3Pokeblocks.new(data, events).first_free() & 0xFFFF


func _lead() -> Dictionary: # `GetLeadMonIndex`.
	for mon: Dictionary in events.party:
		if not bool(mon["egg"]):
			return mon
	return events.party[0] if not events.party.is_empty() else {}


func _hatched() -> Array:
	return events.party.filter(func(mon: Dictionary) -> bool: return not bool(mon["egg"]))


func _name_of(mon: Dictionary) -> String:
	return String(mon.get("nickname", ""))


func _internal(mon: Dictionary) -> int: # `MON_DATA_SPECIES_OR_EGG` as a script compares it.
	if mon.is_empty():
		return 0
	return SPECIES_EGG if bool(mon["egg"]) else data.gen3_species_id(int(mon["species"]))


func _renamed() -> int: # Against what `ChangePokemonNickname` kept.
	return int(services.strings[2] != String(_mon().get("nickname", "")))


func _nickname() -> void:
	services.strings[0] = _name_of(_mon())


func _nickname_and_move() -> void:
	var slot: int = events.var_get(0x8005)
	services.strings[0] = _name_of(_mon())
	services.strings[1] = String(data.move(int(_mon()["moves"][slot]) if slot < _mon().get("moves", []).size() else 0).get("name", ""))


func _alive_others() -> int:
	return _alive(events.var_get(0x8004))


func _alive(except: int) -> int:
	return range(events.party.size()).filter(func(index: int) -> bool:
		return index != except and not bool(events.party[index]["egg"]) and int(events.party[index]["hp"]) != 0).size()


func _alive_everywhere() -> int:
	var stored: int = 0
	for box: Array in Gen3Storage.of(data, events).boxes:
		stored += box.filter(func(mon: Dictionary) -> bool: return not mon.is_empty() and not bool(mon["egg"])).size()
	return stored + _alive(-1)


func _create_trade() -> void: # `CreateInGameTradePokemonInternal`, at the level of the Pokémon given away.
	var row: Dictionary = Gen3FieldAssets.trade(data, events.var_get(0x8004))
	_trade = Gen3Mon.create(data, int(row["species"]), int(_mon(0x8005)["level"]), events.random, {"personality": row["personality"],
		"ot_id": row["ot_id"], "ot_name": row["ot_name"], "ot_gender": row["ot_gender"], "nickname": row["nickname"],
		"item": row["item"], "met_location": Gen3Daycare.MET_SPECIAL_EGG + 1})
	_trade["ivs"] = row["ivs"]
	_trade["contest"] = row["contest"]
	_trade["ability_num"] = row["ability_num"]
	Gen3Mon.calculate_stats(data, _trade)
	Gen3Mon.heal(data, _trade)


func _trade_info() -> int:
	var row: Dictionary = Gen3FieldAssets.trade(data, events.var_get(0x8004))
	services.strings[0] = species_name(int(row["requested"]))
	services.strings[1] = species_name(int(row["species"]))
	return data.gen3_species_id(int(row["requested"]))


func _trade_species() -> int:
	return 0 if bool(_mon(0x8005).get("egg", true)) else data.gen3_species_id(int(_mon(0x8005)["species"]))


func _trade_scene() -> void: # `TradeMons`: the swap is over before the scene shows it.
	var slot: int = events.var_get(0x8005)
	var sent: Dictionary = events.party[slot]
	_trade["friendship"] = TRADED_FRIENDSHIP
	events.party[slot] = _trade
	services.register(_trade)
	screen("DoInGameTradeScene", {"sent": sent, "received": _trade, "slot": slot})


func _daycare_state() -> int:
	return daycare.state()


func _daycare_names() -> void:
	if not daycare.boarder(0).is_empty():
		services.strings[0] = _name_of(daycare.boarder(0)["mon"])
		services.strings[2] = String(daycare.boarder(0)["mon"]["ot_name"])
	if not daycare.boarder(1).is_empty():
		services.strings[1] = _name_of(daycare.boarder(1)["mon"])


func _daycare_compatibility() -> void:
	services.field_text = Gen3FieldAssets.texts(data, "compatibility")[daycare.compatibility_text()]


func _selected() -> int:
	services.strings[0] = _name_of(_mon())
	return data.gen3_species_id(int(_mon()["species"])) if not _mon().is_empty() else 0


func _daycare_store() -> void:
	daycare.store(events.var_get(0x8004))


func _boarding(route5: bool) -> Dictionary:
	return events.daycare["route5"] if route5 else daycare.boarder(clampi(events.var_get(0x8004), 0, 1))


func _daycare_cost(route5: bool) -> void:
	var row: Dictionary = _boarding(route5)
	services.strings[0] = _name_of(row.get("mon", {}))
	services.strings[1] = str(daycare.fee(row))
	events.var_set(0x8005, daycare.fee(row))


func _daycare_levels(route5: bool) -> int:
	var row: Dictionary = _boarding(route5)
	services.strings[0] = _name_of(row.get("mon", {}))
	services.strings[1] = str(daycare.levels_gained(row))
	return daycare.levels_gained(row)


func _daycare_take() -> int:
	return data.gen3_species_id(int(daycare.take(events.var_get(0x8004)).get("species", 0)))


func _daycare_menu() -> void: # Answers the row, or 2 when left.
	var choices: Array = []
	for slot: int in Gen3Daycare.SLOTS:
		var row: Dictionary = daycare.boarder(slot)
		choices.append("%s%s  Lv%d" % [_name_of(row["mon"]), ["♂", "♀", ""][Gen3Mon.gender(data, row["mon"])], int(row["mon"]["level"]) + daycare.levels_gained(row)])
	menu(choices + ["EXIT"], Rect2i(12, 1, 0, 0), {"cancel": 2})


func _daycare_egg(taken: bool) -> void:
	if taken:
		daycare.give_egg()
	else:
		daycare.reject_egg()


func _route5_store() -> void:
	daycare.store_route5(events.var_get(0x8004))


func _route5_occupied() -> int:
	return int(not events.daycare["route5"].is_empty())


func _route5_take() -> int:
	return data.gen3_species_id(int(daycare.take_route5().get("species", 0)))


func _zero() -> int:
	return 0


func _result_zero() -> void:
	result(0)


func _hatch() -> void:
	var mon: Dictionary = _mon()
	Gen3Daycare.hatch(data, events, mon, map_section())
	services.register(mon)
	services.strings[0] = _name_of(mon)
	screen("EggHatch", {"mon": mon, "slot": events.var_get(0x8004)})


func _friendship_score() -> int:
	return FRIENDSHIP_STEPS.filter(func(step: int) -> bool: return int(_lead()["friendship"]) >= step).size()


func _move_count() -> void:
	result(_mon().get("moves", []).size())


func _foreign_id() -> void:
	result(int(int(_mon()["ot_id"]) != events.trainer_id))


func _foreign_name() -> int:
	services.strings[0] = String(_mon()["ot_name"])
	return int(services.strings[0] != events.player_name)


func _is_egg() -> void:
	result(int(bool(_mon().get("egg", false))))


func _forget_move() -> void:
	Gen3Mon.forget_move(_mon(), events.var_get(0x8005))


func _save_party() -> void:
	_saved_party = events.party.duplicate(true)


func _load_party() -> void:
	events.party.assign(_saved_party.duplicate(true))


func _reduce_party() -> void:
	events.party.assign(events.chosen_party.map(func(index: int) -> Dictionary: return events.party[index]))


func _frontier_util() -> void: # The part of `CallFrontierUtilFunc` its lobbies cannot do without, and what stands around the battle beside Steven.
	var field: int = events.var_get(0x8005)
	var named: String = FRONTIER_DATA[field] if field < FRONTIER_DATA.size() else ""
	match events.var_get(0x8004):
		GET_STATUS:
			var status: int = int(events.frontier.get("status", 0))
			events.var_set(VAR_CHALLENGE_STATUS, status if status != 0 else NO_CHALLENGE)
		GET_DATA when field == BATTLE_OUTCOME:
			events.var_set(Gen3ScriptServices.VAR_RESULT, events.battle_outcome)
			events.battle_outcome = 0
		GET_DATA when not named.is_empty():
			events.var_set(Gen3ScriptServices.VAR_RESULT, int(events.frontier.get(named, 0)))
		SET_DATA when not named.is_empty():
			events.frontier[named] = events.var_get(0x8006)
		SET_DATA when field == SELECTED_ORDER: pass # [member Gen3EventData.chosen_party] is that order.
		SAVE_PARTY:
			for place: int in mini(events.chosen_party.size(), events.party.size()):
				_saved_party[events.chosen_party[place]] = events.party[place].duplicate(true)
		_: requests.append({"kind": "unsupported_special", "name": "CallFrontierUtilFunc"})


func _refuse(name: String) -> void: # Nobody chosen: the receptionist calls the challenge off before the script saves and walks into rooms this port cannot run.
	requests.append({"kind": "unsupported_special", "name": name})
	events.var_set(Gen3ScriptServices.VAR_RESULT, 0)


func _storage_space() -> int:
	return int(not Gen3Storage.of(data, events).is_full())


func _party_species() -> int:
	return _internal(_mon())


func _send_box() -> int:
	return events.var_get(Gen3Storage.SEND_VAR[engine]) if Gen3Storage.SEND_VAR.has(engine) else 0


func _box_was_full() -> int:
	return int(Gen3Storage.box_was_full(events))


func _dex_info() -> int: # `ScriptGetPokedexInfo`: the regional count for 0, else the national one.
	var national: bool = events.var_get(0x8004) != 0
	events.var_set(0x8005, _dex_count(events.dex_seen, national))
	events.var_set(0x8006, _dex_count(events.dex_caught, national))
	return _national()


func _dex_count(marked: Dictionary, national: bool) -> int:
	if national:
		return marked.size()
	return marked.keys().filter(func(number: int) -> bool:
		return number <= 151 if engine == &"firered" else services.in_hoenn_dex(number)).size()


func _set_seen() -> void:
	events.set_seen(services.species(events.var_get(0x8004)))


func _national() -> int:
	return int(services.national_dex())


func _enable_national() -> void:
	services.enable_national_dex()


func _has_all(range_of: Array, hoenn: bool) -> int:
	return int(range(range_of[0], range_of[1] + 1).all(func(number: int) -> bool:
		return events.dex_caught.has(services.hoenn_species(number) if hoenn else number)))


func _has_all_national() -> int:
	return int(Gen3Dex.completed_national(events))


func _starter() -> int:
	return data.gen3_species_id(starter_species())


func starter_species() -> int:
	var index: int = events.var_get(VAR_STARTER_MON[engine])
	return STARTERS[engine][index if index < 3 else 0]


func _starter_in_party() -> int:
	return int(_hatched().any(func(mon: Dictionary) -> bool: return int(mon["species"]) == starter_species()))


func _grass_in_party() -> void:
	result(int(_hatched().any(func(mon: Dictionary) -> bool: return GRASS in data.species(int(mon["species"]))["types"].map(func(id: Variant) -> int: return int(id)))))


func _party_contains(own: bool) -> int:
	return int(events.party.any(func(mon: Dictionary) -> bool:
		return _internal(mon) == events.var_get(0x8004) and (not own or int(mon["ot_id"]) == events.trainer_id)))


func _result_species(species: int) -> void:
	result(int(_hatched().any(func(mon: Dictionary) -> bool: return int(mon["species"]) == species)))


func _enigma_berry() -> int:
	return int(events.party.any(func(mon: Dictionary) -> bool: return int(mon["item"]) == Gen3Bag.LAST_BERRY))


func _relicanth_wailord() -> int: # Wailord first and Relicanth last, but for Ruby and Sapphire's opposite order.
	var ends: Array = [321, 369] if engine == &"emerald" else [369, 321]
	return int(_internal(events.party[0]) == data.gen3_species_id(ends[0]) and _internal(events.party.back()) == data.gen3_species_id(ends[1]))


func _condition(index: int) -> int:
	return int(int(_lead()["contest"][index]) >= 200)


func _evs_maxed() -> int:
	return int(Gen3Mon.ev_total(_lead()) >= FULL_EVS)


func _has_effort() -> int:
	return int(_lead()["ribbons"].has("effort"))


func _give_effort() -> void:
	events.increment_stat(STAT_RIBBONS)
	events.flag_set(RIBBON_FLAG[engine])
	_lead()["ribbons"]["effort"] = 1


func _lead_nicknamed() -> int:
	services.strings[0] = _name_of(_lead())
	return int(services.strings[0] != species_name(int(_lead()["species"])))


func _last_surfer() -> void:
	var chosen: Dictionary = _mon()
	var slot: int = events.var_get(0x8005)
	var others: Array = events.party.filter(func(mon: Dictionary) -> bool: return not is_same(mon, chosen))
	for box: Array in Gen3Storage.of(data, events).boxes:
		others += box
	var known: bool = slot < chosen["moves"].size() and int(chosen["moves"][slot]) == MOVE_SURF
	result(int(known and not others.any(func(mon: Dictionary) -> bool: return MOVE_SURF in mon.get("moves", []))))


func _wally() -> void:
	events.party.assign([Gen3Mon.create(data, 263, 7, events.random, {"ot_id": events.trainer_id, "ot_name": events.player_name, "ot_gender": events.gender, "moves": [33]})])
	events.party[0]["ability_num"] = 1


func _massage() -> void:
	Gen3Mon.adjust_friendship(data, _mon(), Gen3Mon.Friendship.MASSAGE, map_section(), events.random)
	events.var_set(0x4025, 0)


func _cape_brink() -> int:
	var lead: Dictionary = _lead()
	events.var_set(0x8007, events.party.find(lead))
	for row: Array in CAPE_BRINK:
		if _internal(lead) != data.gen3_species_id(row[0]) or int(lead["friendship"]) != 255:
			continue
		services.strings[1] = String(data.move(row[1])["name"])
		events.var_set(0x8005, row[2])
		events.var_set(0x8006, lead["moves"].size())
		return int(not events.flag_get(row[3]))
	return 0


func _cape_brink_learned() -> int:
	for row: Array in CAPE_BRINK:
		if row[2] == events.var_get(0x8005):
			events.flag_set(row[3])
	return int(CAPE_BRINK.all(func(row: Array) -> bool: return events.flag_get(row[3])))


func _compare_size(species: int, record: int) -> void: # `CompareMonSize`: none 0, another species 1, no larger 2, a record 3.
	var index: int = events.var_get(Gen3ScriptServices.VAR_RESULT)
	if index >= events.party.size():
		result(0)
		return
	var mon: Dictionary = events.party[index]
	if bool(mon["egg"]) or int(mon["species"]) != species:
		result(1)
		return
	var ivs: Array = mon["ivs"].map(func(value: Variant) -> int: return int(value) & 15)
	var high: int = ((ivs[1] ^ ivs[2]) * ivs[0]) ^ (int(mon["personality"]) & 0xFF)
	var hash_value: int = ((high << 8) + (((ivs[4] ^ ivs[5]) * ivs[3]) ^ ((int(mon["personality"]) & 0xFFFF) >> 8))) & 0xFFFF
	services.strings[1] = _size_text(_size(species, hash_value))
	var larger: bool = _size(species, hash_value) > _size(species, events.var_get(record))
	if larger:
		events.var_set(record, hash_value)
	result(3 if larger else 2)


func _size_record(species: int, record: int) -> void:
	services.strings[2] = _size_text(_size(species, events.var_get(record)))
	services.strings[0] = species_name(species)
	services.strings[1] = "MARCO" if events.var_get(record) in DEFAULT_SIZES else events.player_name


func _size(species: int, value: int) -> int:
	var row: Array = SIZE_STEPS[0]
	for candidate: Array in SIZE_STEPS:
		if value >= int(candidate[2]):
			row = candidate
	return services.height(species) * (int(row[0]) + (value - int(row[2])) / int(row[1])) / 10


func _size_text(millimeters: int) -> String:
	var tenths: int = int(millimeters * 10 / 25.4)
	return "%d.%d" % [tenths / 10, tenths % 10]


func _lottery_number() -> void:
	result(events.var_get(Gen3Clock.VAR_LOTTERY_L))


func _lottery_ticket() -> void:
	var owned: Array = events.party.map(func(mon: Dictionary) -> Array: return [mon, 0])
	for box: Array in Gen3Storage.of(data, events).boxes:
		owned += box.map(func(mon: Dictionary) -> Array: return [mon, 1])
	var best: int = 1
	events.var_set(0x8004, 0)
	for row: Array in owned:
		if row[0].is_empty() or bool(row[0]["egg"]):
			continue
		var digits: int = _matching_digits(events.var_get(Gen3ScriptServices.VAR_RESULT), int(row[0]["ot_id"]) & 0xFFFF)
		if digits > maxi(best, events.var_get(0x8004)):
			best = digits - 1
			events.var_set(0x8004, digits - 1)
			events.var_set(0x8005, LOTTERY_PRIZES[digits - 2])
			events.var_set(0x8006, row[1])
			services.strings[0] = _name_of(row[0])


static func _matching_digits(first: int, second: int) -> int:
	for digit: int in 5:
		if first % 10 != second % 10:
			return digit
		first /= 10
		second /= 10
	return 5


func _lottery_text() -> void:
	services.strings[0] = "%05d" % events.var_get(Gen3ScriptServices.VAR_RESULT)


func _game_clear() -> void:
	for mon: Dictionary in events.party:
		Gen3Mon.heal(data, mon)
	var first: bool = not events.flag_get(GAME_CLEAR_FLAG[engine])
	events.flag_set(GAME_CLEAR_FLAG[engine])
	if int(events.stats.get(STAT_FIRST_HOF_TIME, 0)) == 0:
		events.stats[STAT_FIRST_HOF_TIME] = int(events.play_time["hours"]) << 16 | int(events.play_time["minutes"]) << 8 | int(events.play_time["seconds"])
	var unmarked: Array = _hatched().filter(func(mon: Dictionary) -> bool: return not mon["ribbons"].has("champion"))
	for mon: Dictionary in unmarked:
		mon["ribbons"]["champion"] = 1
	if not unmarked.is_empty():
		events.increment_stat(STAT_RIBBONS)
		events.flag_set(RIBBON_FLAG[engine])
	screen("GameClear", {"first": first})


func _init_roamer() -> void:
	Gen3Roamer.create(data, events, events.var_get(0x8004) != 0, events.var_get(VAR_STARTER_MON[engine]))


func _card_icons() -> void:
	for slot: int in Gen3ScriptServices.PARTY_SIZE:
		events.var_set(0x4043 + slot, _internal(events.party[slot]) if slot < events.party.size() else 0)
	events.var_set(0x4042, events.var_get(0x8004))


func _resort_gorgeous() -> void: # `SampleResortGorgeousMonAndReward`: any species already seen.
	if events.var_get(VAR_RESORT_MON) in [0, 0xFFFF]:
		var seen: Array = events.dex_seen.keys()
		events.var_set(VAR_RESORT_MON, data.gen3_species_id(int(seen[events.random.next() % seen.size()])) if not seen.is_empty() else 1)
		events.var_set(VAR_RESORT_REWARD, LUXURY_BALL if events.random.next() % 100 >= 30 else RESORT_REWARDS[events.random.next() % RESORT_REWARDS.size()])
		events.var_set(VAR_RESORT_STEPS, 0)
	services.strings[0] = species_name(services.species(events.var_get(VAR_RESORT_MON)))
