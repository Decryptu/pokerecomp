class_name Gen3Frontier
extends Gen3Facility # frontier_util.c and what field_specials.c adds for Emerald's Battle Frontier: streaks, points, symbols, the Brains, and its lounges' talk.

enum Site { TOWER, DOME, PALACE, ARENA, FACTORY, PIKE, PYRAMID } # `FRONTIER_FACILITY_*`.
enum Mode { SINGLES, DOUBLES, MULTIS, LINK_MULTIS } # `FRONTIER_MODE_*`.
enum Status { NONE, SAVING, PAUSED, WON, LOST } # `CHALLENGE_STATUS_*`.

const ROWS: Dictionary = {
	"CallFrontierUtilFunc": [&"_ask", [&"_tell_status", &"_tell_data", &"_set_data", &"_bring_party", &"_quit", &"_nothing", &"_keep_party", &"_show_results", &"_raise_records",
		&"_tell_brain", &"_tell_whether_brain", &"_give_points", &"_tell_symbols", &"_give_symbol", &"", &"_check_party", &"_absent", &"_raise_streak", &"_restore_items", &"",
		&"_buffer_name", &"_forget_sketched", &"_send_brain"]],
	"ChoosePartyForBattleFrontier": [&"_choose_party"], "GetBattleTowerSinglesStreak": [&"_singles_streak"], "GetFrontierBattlePoints": [&"_points"],
	"TakeFrontierBattlePoints": [&"_change_points", -1], "GiveFrontierBattlePoints": [&"_change_points", 1], "ShowBattlePointsWindow": [&"_points_window", true],
	"UpdateBattlePointsWindow": [&"_nothing"], "CloseBattlePointsWindow": [&"_points_window", false], "ShowRankingHallRecordsWindow": [&"_ranking_hall", 0],
	"ScrollRankingHallRecordsWindow": [&"_ranking_hall", 1], "ShowFrontierManiacMessage": [&"_maniac"], "ShowFrontierGamblerLookingMessage": [&"_gambler_asks"],
	"ShowFrontierGamblerGoMessage": [&"_gambler_goes"], "CallApprenticeFunction": [&"_apprentice"],
	"ShowFrontierExchangeCornerItemIconWindow": [&"_goods_window", true], "CloseFrontierExchangeCornerItemIconWindow": [&"_goods_window", false],
	"BufferBattleFrontierTutorMoveName": [&"_tutor_name"], "GetBattleFrontierTutorMoveIndex": [&"_tutor_number"], "CloseBattleFrontierTutorWindow": [&"_close_tutor"],
	"BufferVarsForIVRater": [&"_rate_ivs"], "ShowNatureGirlMessage": [&"_tell_nature"],
	"CallBattlePyramidFunction": [&"_pyramid"], "CallTrainerHillFunction": [&"_shut_door", TRAINER_HILL_SAVE],
}
const EMPTY: Dictionary = {"status": 0, "level_mode": 0, "battle": 0, "paused": 0, "heard": {}, "points": 0, "card_points": 0, "trainers": [], "chosen": [],
	"streaks_won": {}, "streaks_best": {}, "streaks_live": {}, "cleared": {}, "prizes": {}, "rents": {}, "rentals": [], "hinted": [0, 0], "no_healing": 0, "held": [], "dome": {}, "dome_two": [], "dome_record": {}}
const DATA: Array[String] = ["status", "level_mode", "battle", "paused"] # `FRONTIER_DATA_*`, the numbers a script reads and sets.
const DATA_CHOSEN: int = 4
const DATA_OUTCOME: int = 5
const DATA_UNRECORDED: int = 6
const DATA_HEARD: int = 7
const NO_CHALLENGE: int = 0xFF
const HALLS: Dictionary = {351: &"pike", 352: &"pike", 358: &"pike", 359: &"pike", 361: &"pyramid", 378: &"pyramid_top"} # By layout, but for the corridor and the last room.
const PARTNER_ROOM: int = 390
const VAR_TUTOR_ROW: int = 0x400D # `VAR_TEMP_FRONTIER_TUTOR_SELECTION` and `_ID`.
const VAR_TUTOR: int = 0x400E
const VAR_MODE: int = 0x40CE
const VAR_SITE: int = 0x40CF
const VAR_MANIAC: int = 0x402F
const VAR_GAMBLER: int = 0x4030
const VAR_GAMBLER_SET: int = 0x4031
const VAR_GAMBLER_STATE: int = 0x4033
const BET_PLACED: int = 1
const BET_WON: int = 2
const BET_LOST: int = 3
const FLAG_SYMBOLS: int = 0x8C4 # `FLAG_SYS_TOWER_SILVER`, a silver and a gold one each.
const BATTLES: int = 7 # To a challenge.
const ROOMS: int = 14 # To the Pike's.
const BRAIN: int = 1022 # `TRAINER_FRONTIER_BRAIN`.
const BRAIN_ID: int = 61226 # `FRONTIER_BRAIN_OTID`.
const BRAIN_MON_BYTES: int = 20
const BRAIN_BONUS: int = 10
const TEAM: int = 3
const LEAST_OPEN: int = 60 # `FRONTIER_MIN_LEVEL_OPEN`.
const LEAST_TENT: int = 30 # `TENT_MIN_LEVEL`.
const TENT_LEVEL: int = 2 # `FRONTIER_LVL_TENT`, after 50 and open.
const TENTS: Dictionary = {Site.PALACE: "verdanturf_", Site.ARENA: "fallarbor_", Site.FACTORY: "slateport_"} # Whose rules each tent fights by.
const STAT_SINGLES: int = 32
const SKETCH: int = 166
const APPRENTICE_CHECK_GONE: int = 10
const PYRAMID_RESTORE_PARTY: int = 17
const TRAINER_HILL_SAVE: int = 14
const GOODS: Dictionary = {3: Vector2i(0, 11), 4: Vector2i(11, 6), 5: Vector2i(17, 7), 6: Vector2i(24, 10)} # Each corner's run of the tables, by `SCROLL_MULTI_*`; the first two sell decorations.
const TUTORS: Dictionary = {9: Vector2i(0, 11), 10: Vector2i(11, 11)}
const TUTOR_MOVES: int = 10
const FLAG_APPRENTICE_LEFT: int = 0x934 # `FLAG_DAILY_APPRENTICE_LEAVES`.
const MANIAC_SITES: Array = [[Site.TOWER, 0], [Site.TOWER, 1], [Site.TOWER, 2], [Site.TOWER, 3], [Site.DOME, 0], [Site.FACTORY, 0], [Site.PALACE, 0], [Site.ARENA, 0], [Site.PIKE, 0], [Site.PYRAMID, 0]]
const MANIAC_STREAKS: Array = [[21, 56], [21, 35], [255, 255], [255, 255], [2, 4], [7, 21], [7, 21], [14, 28], [13, 112], [7, 56]]
const BETS: Array = [[Site.TOWER, 0], [Site.TOWER, 1], [Site.TOWER, 2], [Site.DOME, 0], [Site.DOME, 1], [Site.FACTORY, 0], [Site.FACTORY, 1], [Site.PALACE, 0], [Site.PALACE, 1],
	[Site.ARENA, 0], [Site.PIKE, 0], [Site.PYRAMID, 0]]


func rows() -> Dictionary:
	return ROWS


static func of(from: Gen3EventData) -> Dictionary:
	from.frontier.merge(EMPTY.duplicate(true))
	return from.frontier


static func pass_days(from: Gen3EventData, days: int) -> void: # `UpdateFrontierManiac` and `UpdateFrontierGambler`.
	from.var_set(VAR_MANIAC, (from.var_get(VAR_MANIAC) + days) % MANIAC_SITES.size())
	from.var_set(VAR_GAMBLER, (from.var_get(VAR_GAMBLER) + days) % BETS.size())


static func best(from: Gen3EventData, site: int) -> int: # The longest streak ever won at [param site], at any level and in any mode.
	var records: Dictionary = of(from)["streaks_best"]
	return records.keys().filter(func(place: String) -> bool: return place.begins_with("%d_" % site)).reduce(func(most: int, place: String) -> int: return maxi(most, int(records[place])), 0)


static func key(site: int, mode: int, level: int) -> String:
	return "%d_%d_%d" % [site, mode, level]


static func runs(site: int, mode: int) -> bool: # Whether this port has the rooms behind a lobby's door.
	return site in [Site.TOWER, Site.DOME, Site.PALACE, Site.ARENA, Site.FACTORY, Site.PIKE] and mode != Mode.LINK_MULTIS


static func beside(game: GameData, list: int) -> Dictionary: # What a list's chosen row shows next to it.
	if TUTORS.has(list):
		var row: Vector2i = TUTORS[list]
		return {"notes": Gen3FieldAssets.texts(game, "tutor_notes").slice(row.x, row.x + row.y)}
	if not GOODS.has(list):
		return {}
	var run: Vector2i = GOODS[list]
	var table: PackedByteArray = game.gen3_assets(&"field").bytes("exchange_goods")
	var goods: Array = range(run.x, run.x + run.y).map(func(at: int) -> int: return table.decode_u16(at * 2))
	return {"notes": Gen3FieldAssets.texts(game, "exchange_notes").slice(run.x, run.x + run.y), "goods": goods, "decor": list <= 4}


func hall() -> StringName:
	return &"partners" if _layout() == PARTNER_ROOM and _mode() == Mode.MULTIS else HALLS.get(_layout(), &"")


func _layout() -> int:
	return int(avatar.objects.camera.header.get("layout_id", 0))


func _nothing() -> void:
	pass


func _site() -> int:
	return events.var_get(VAR_SITE)


func _mode() -> int:
	return events.var_get(VAR_MODE)


func _here() -> String:
	return key(_site(), _mode(), int(of(events)["level_mode"]))


func _streak() -> int: # `GetCurrentFacilityWinStreak`.
	return int(of(events)["streaks_won"].get(_here(), 0))


func _ask(methods: Array) -> void:
	var asked: int = events.var_get(0x8004)
	if asked < methods.size() and methods[asked] != &"":
		call(methods[asked])
	else:
		requests.append({"kind": "unsupported_special", "name": "frontier function %d" % asked})


func _tell_status() -> void:
	var status: int = int(of(events)["status"])
	events.var_set(VAR_TEMP_0, status if status != Status.NONE else NO_CHALLENGE)
	var bet: Array = BETS[mini(events.var_get(VAR_GAMBLER_SET), BETS.size() - 1)]
	if status in [Status.SAVING, Status.WON, Status.LOST] and events.var_get(VAR_GAMBLER_STATE) == BET_PLACED and bet == [_site(), _mode()]:
		events.var_set(VAR_GAMBLER_STATE, BET_WON if status == Status.WON else BET_LOST)


func _brain_key() -> String: # A Brain's first words are said once before each symbol.
	return "%d_%d" % [_site(), mini(_symbols(), 1)]


func _tell_data() -> void:
	var field: int = events.var_get(0x8005)
	match field:
		DATA_OUTCOME:
			result(events.battle_outcome)
			events.battle_outcome = 0
		DATA_UNRECORDED: result(1) # Nothing here can be recorded, so no script offers to.
		DATA_HEARD: result(int(of(events)["heard"].has(_brain_key())))
		_ when field < DATA.size(): result(int(of(events)[DATA[field]]))


func _set_data() -> void:
	var field: int = events.var_get(0x8005)
	match field:
		DATA_CHOSEN: of(events)["chosen"] = events.chosen_party.duplicate()
		DATA_HEARD: of(events)["heard"][_brain_key()] = 1
		_ when field < DATA.size(): of(events)[DATA[field]] = events.var_get(0x8006)


func _bring_party() -> void: # `SetSelectedPartyOrder`.
	events.chosen_party.assign((of(events)["chosen"] as Array).slice(0, events.var_get(0x8005)))
	events.party.assign(events.chosen_party.map(func(index: int) -> Dictionary: return events.party[index]))


func _quit() -> void:
	screen("BattleTower_SoftReset")


func _keep_party(chosen: Array = of(events)["chosen"]) -> void: # `SaveSelectedParty`.
	for place: int in mini(chosen.size(), events.party.size()):
		events.saved_party[int(chosen[place])] = events.party[place].duplicate(true)


func _show_results() -> void:
	requests.append({"kind": "text_window", "shown": Gen3FrontierBoards.results(data, events, events.var_get(0x8005), events.var_get(0x8006))})


func _ranking_hall(level: int) -> void:
	requests.append({"kind": "text_window", "shown": Gen3FrontierBoards.hall(data, events, events.var_get(0x8005), level)})


func _raise_records() -> void: # `CheckPutFrontierTVShowOnAir`, whose show only a record mix puts on the air.
	var best: Dictionary = of(events)["streaks_best"]
	best[_here()] = maxi(int(best.get(_here(), 0)), _streak())


func _symbols() -> int:
	return int(events.flag_get(FLAG_SYMBOLS + _site() * 2)) + int(events.flag_get(FLAG_SYMBOLS + _site() * 2 + 1))


func _tell_symbols() -> void:
	result(_symbols())


func _give_symbol() -> void:
	events.flag_set(FLAG_SYMBOLS + _site() * 2 + int(_symbols() != 0))


func _brain_status(ahead: int = 0) -> int: # `GetFrontierBrainStatus` for the battle [param ahead]: 0 not yet, 1 for silver, 2 for gold, 3 and 4 when both are won.
	if _mode() != Mode.SINGLES:
		return 0
	var due: PackedByteArray = _assets.bytes("brain_streaks").slice(_site() * 4, _site() * 4 + 4)
	var streak: int = _streak() + ahead + due[3]
	if _symbols() < 2:
		return _symbols() + 1 if streak == due[_symbols()] else 0
	if streak == due[0]:
		return 3
	return 4 if streak >= due[1] and (streak - due[1]) % due[2] == 0 else 0


func _tell_brain() -> void:
	result(_brain_status())


func _tell_whether_brain() -> void:
	result(int(battle.opponent_a == BRAIN))


func _send_brain() -> void:
	battle.opponent_a = BRAIN
	events.var_set(VAR_PERSON, _assets.bytes("brain_people").decode_u16(_site() * 2))


func _give_points() -> void:
	var state: Dictionary = of(events)
	var challenge: int = _streak() if _site() == Site.DOME else _streak() / (ROOMS if _site() == Site.PIKE else BATTLES)
	var given: int = _assets.bytes("points")[(clampi(challenge - 1, 0, 29) * 7 + _site()) * 4 + _mode()] + (BRAIN_BONUS if battle.opponent_a == BRAIN else 0)
	state["points"] = mini(int(state["points"]) + given, MOST_WINS)
	state["card_points"] = mini(int(state["card_points"]) + given, 0xFFFF)
	services.strings[0] = str(given)


func _points() -> int:
	return int(of(events)["points"])


func _change_points(way: int) -> void:
	of(events)["points"] = clampi(_points() + way * events.var_get(0x8004), 0, MOST_WINS)


func _points_window(shown: bool) -> void:
	requests.append({"kind": "points_window", "shown": shown})


func _party_size() -> int:
	match _mode():
		Mode.MULTIS, Mode.LINK_MULTIS: return 2
		Mode.DOUBLES when _site() == Site.TOWER: return 4
	return TEAM


func _admitted(mon: Dictionary, level: int) -> bool:
	return super(mon, level) and (_site() != Site.PYRAMID or int(mon["item"]) == 0)


func _check_party() -> void: # `CheckPartyIneligibility`, which starts from each member in turn.
	var level: int = events.var_get(Gen3ScriptServices.VAR_RESULT)
	var most: int = range(events.party.size()).map(func(first: int) -> int: return _able(level, first)).max()
	events.var_set(0x8004, int(most < _party_size()))
	if most < _party_size():
		services.strings[0] = _kept_out()
	else:
		of(events)["level_mode"] = level


func _choose_party() -> void: # Nobody chosen where this port has no rooms: the receptionist calls the challenge off before the script saves.
	if runs(_site(), _mode()):
		screen("ChoosePartyForBattleFrontier")
		return
	requests.append({"kind": "unsupported_special", "name": "ChoosePartyForBattleFrontier"})
	result(0)


func _absent() -> void: # `ValidateVisitingTrainer`, whom only an e-Reader brings.
	result(1)


func _raise_streak() -> void: # `IncrementWinStreak`.
	var won: Dictionary = of(events)["streaks_won"]
	won[_here()] = mini(_streak() + 1, MOST_WINS)
	if _site() == Site.TOWER and _mode() == Mode.SINGLES:
		events.stats[STAT_SINGLES] = _streak()
	if _site() == Site.DOME:
		of(events)["cleared"][_here()] = mini(int(of(events)["cleared"].get(_here(), 0)) + 1, MOST_WINS)


func _singles_streak() -> int:
	return int(events.stats.get(STAT_SINGLES, 0))


func _restore_items(chosen: Array = of(events)["chosen"]) -> void:
	for place: int in mini(chosen.size(), events.party.size()):
		events.party[place]["item"] = int(events.saved_party[int(chosen[place])]["item"])


func _forget_sketched(chosen: Array = of(events)["chosen"]) -> void: # `ResetSketchedMoves`, which then keeps the whole Pokémon.
	for place: int in mini(chosen.size(), events.party.size()):
		var before: Array = events.saved_party[int(chosen[place])]["moves"]
		var mon: Dictionary = events.party[place]
		for slot: int in (mon["moves"] as Array).size():
			if int(mon["moves"][slot]) not in before:
				Gen3Mon.replace_move(data, mon, slot, SKETCH)
	_keep_party(chosen)


func _buffer_name() -> void:
	services.strings[clampi(events.var_get(0x8005), 0, 1)] = _name_of(battle.opponent_a)


func _tent() -> String: # The prefix of the tables a tent's challenge reads in place of the Frontier's.
	return TENTS.get(_site(), "") if int(of(events)["level_mode"]) == TENT_LEVEL else ""


func _trainer_bytes(number: int) -> PackedByteArray:
	return _assets.bytes(_tent() + "trainers").slice(number * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES, (number + 1) * Gen3BattleTowerAssets.FRONTIER_TRAINER_BYTES)


func _brain_row(site: int = _site()) -> Dictionary:
	return data.trainer_party(_assets.bytes("brain_trainers").decode_u16(site * 2))


func _name_of(number: int) -> String:
	return String(_brain_row().get("name", "")) if number == BRAIN else Gen3Text.decode_fixed(data.id, _trainer_bytes(number), 4, 8)


func _level() -> int: # `GetFrontierEnemyMonLevel`.
	if int(of(events)["level_mode"]) == 0:
		return LEVEL_LIMIT
	return events.party.reduce(func(most: int, mon: Dictionary) -> int: return maxi(most, 0 if bool(mon["egg"]) else int(mon["level"])), LEAST_OPEN if _tent() == "" else LEAST_TENT)


func _personality(nature: int, ot_id: int = -1) -> int: # [param ot_id] is one its owner must not be shiny by.
	while true:
		var rolled: int = Gen3Mon.random_long(events.random)
		if rolled % Gen3Mon.NATURES == nature and (ot_id < 0 or not Gen3Mon.is_shiny({"personality": rolled, "ot_id": ot_id})):
			return rolled
	return 0


func _stake() -> int: # `GetFronterBrainSymbol`: 2 with both won, when neither is fought for again.
	return _brain_status() - 3 if _symbols() == 2 and _brain_status() != 0 else _symbols()


func _brain() -> Dictionary: # `CreateFrontierBrainPokemon`, and what they say by the symbol at stake.
	var row: Dictionary = _brain_row()
	var symbol: int = _stake()
	var team: Array[Dictionary] = _brain_team(symbol)
	var words: Array[String] = Gen3FieldAssets.texts(data, "brain_texts")
	return {"name": row["name"], "picture": row["picture"], "class": row["class"], "class_name": row["class_name"], "party": team, "brain": true,
		"win": words[symbol * 14 + _site()], "lose": words[symbol * 14 + 7 + _site()]}


func _brain_team(symbol: int) -> Array[Dictionary]:
	var table: PackedByteArray = _assets.bytes("brain_mons")
	var team: Array[Dictionary] = []
	for place: int in TEAM:
		var at: int = ((_site() * 2 + symbol) * TEAM + place) * BRAIN_MON_BYTES
		var moves: Array = range(4).map(func(slot: int) -> int: return table.decode_u16(at + 12 + slot * 2))
		var mon: Dictionary = Gen3Mon.create(data, data.gen3_species_number(table.decode_u16(at)), _level(), events.random, {"iv": table[at + 4], "ot_id": BRAIN_ID,
			"personality": _personality(table[at + 5], BRAIN_ID), "item": table.decode_u16(at + 2), "moves": moves})
		team.append(_train(mon, Array(table.slice(at + 6, at + 12)), 0 if FRUSTRATION in moves else 255))
	return team


func _rate_ivs() -> void: # Their sum in 0x8005, and the best of them in 0x8007 with its place in 0x8006; a coin chooses between equals.
	var ivs: Array = events.party[events.var_get(0x8004)]["ivs"].map(func(value: Variant) -> int: return int(value))
	var best_at: int = 0
	for at: int in range(1, ivs.size()):
		if ivs[at] > ivs[best_at] or ivs[at] == ivs[best_at] and events.random.next() & 1 != 0:
			best_at = at
	events.var_set(0x8005, ivs.reduce(func(sum: int, value: int) -> int: return sum + value, 0))
	events.var_set(0x8006, best_at)
	events.var_set(0x8007, ivs[best_at])


func _maniac() -> void:
	var asked: int = mini(events.var_get(VAR_MANIAC), MANIAC_SITES.size() - 1)
	var won: Dictionary = of(events)["streaks_won"]
	var streak: int = [0, 1].map(func(level: int) -> int: return int(won.get(key(MANIAC_SITES[asked][0], MANIAC_SITES[asked][1], level), 0))).max()
	say(Gen3FieldAssets.texts(data, "frontier_maniac")[asked * 3 + MANIAC_STREAKS[asked].filter(func(most: int) -> bool: return most < streak).size()])


func _tell_nature() -> void: # Whose she was shown, as the party menu left it.
	say(Gen3FieldAssets.texts(data, "nature_girl")[Gen3Mon.nature(events.party[events.var_get(0x8004)])])


func _gambler_asks() -> void:
	var bet: int = events.var_get(VAR_GAMBLER)
	say(Gen3FieldAssets.texts(data, "frontier_gambler")[bet])
	events.var_set(VAR_GAMBLER_SET, bet)


func _gambler_goes() -> void:
	say(Gen3FieldAssets.texts(data, "frontier_gambler")[BETS.size() + events.var_get(VAR_GAMBLER_SET)])


func _goods_window(shown: bool) -> void:
	requests.append({"kind": "goods_window", "shown": shown})


func _close_tutor() -> void:
	requests.append({"kind": "tutor_window"})


func _tutor_move(tutor: int, row: int) -> int:
	return data.gen3_assets(&"field").bytes("frontier_tutors").decode_u16((int(tutor != 0) * TUTOR_MOVES + row) * 2)


func _tutor_name() -> void:
	services.strings[0] = String(data.move(_tutor_move(events.var_get(0x8005), events.var_get(0x8004))).get("name", ""))


func _tutor_number() -> void:
	var move: int = _tutor_move(events.var_get(VAR_TUTOR), events.var_get(VAR_TUTOR_ROW))
	var numbers: Array = range(Gen3Mon.tutor_count(data)).filter(func(tutor: int) -> bool: return Gen3Mon.tutor_move(data, tutor) == move)
	events.var_set(0x8005, 0 if numbers.is_empty() else numbers[0])


func _shut_door(at: int) -> void: # Where no party is chosen, the script turns the player away for a save that failed.
	if events.var_get(0x8004) == at:
		shut = true
		requests.append({"kind": "unsupported_special", "name": "the rooms behind this lobby"})
	result(0)


func _pyramid() -> void: # `BATTLE_PYRAMID_FUNC_RESTORE_PARTY`, the one the Tower's own rooms call.
	if events.var_get(0x8004) == PYRAMID_RESTORE_PARTY:
		_forget_sketched()
	else:
		requests.append({"kind": "unsupported_special", "name": "CallBattlePyramidFunction"})


func _apprentice() -> void: # The lobby's pupil, whose lessons this port does not have, has always left for the day.
	if events.var_get(0x8004) == APPRENTICE_CHECK_GONE:
		events.var_set(0x8004, 1)
		events.flag_set(FLAG_APPRENTICE_LEFT)
	else:
		requests.append({"kind": "unsupported_special", "name": "CallApprenticeFunction"})
