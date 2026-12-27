class_name Gen3Battle
extends Gen3BattleTutorials # One battle of a Generation 3 cartridge, from the slide-in to the way out: `advance()` runs to the next question, `answer()` replies to it.

const STEP_LIMIT: int = 100000 # Far more commands than a turn has; reaching it means a script that never ends.
const LEAGUE: Array[String] = ["leader", "elite_four", "champion"] # Of [constant Gen3BattleSetup.CLASSES].
const VICTORY_CLASSES: Dictionary = { # Trainer classes by the song that greets their defeat.
	&"ruby": {24: "league", 32: "league", 3: "villain", 2: "villain", 4: "villain", 49: "villain", 50: "villain", 51: "villain", 25: "leader"},
	&"firered": {84: "leader", 90: "leader"},
	&"emerald": {31: "league", 38: "league", 3: "villain", 9: "villain", 11: "villain", 13: "villain", 49: "villain", 53: "villain", 32: "leader"},
}
const TOWERS: int = FRONTIER | Type.EREADER_TRAINER | Type.TRAINER_TOWER
const FLEE_SCRIPTS: Array[String] = ["GotAwaySafely", "SmokeBallEscape", "RanAwayUsingMonAbility"]
const POKERUS_ROLLS: Array[int] = [0x4000, 0x8000, 0xC000]

var outcome: int = Gen3TrainerBattle.Outcome.NONE


func _init(from: GameData, options: Dictionary) -> void:
	_open(from, options)
	trainer_a = int(options.get("trainer_a", 0))
	trainer_b = int(options.get("trainer_b", 0))
	facility_ai = int(options.get("ai_flags", -1))
	house = options.get("house", {})
	battler_count = BATTLERS if _is_double() else 2
	_seat_parties(options)
	safari_balls = int(options.get("safari_balls", safari_balls))
	if not bool((options.get("options", {}) as Dictionary).get("scene", true)) and not _is(Type.POKEDUDE):
		hit_marker |= HITMARKER_NO_ANIMATIONS
	_load_trainer_items()
	_rouse_party()


func _rouse_party() -> void: # `FRIENDSHIP_EVENT_LEAGUE_BATTLE`: facing a leader, the Elite Four or a champion draws the party closer.
	if _is(Type.TRAINER) and Gen3BattleSetup.CLASSES[engine].get(int(data.trainer_party(trainer_a).get("class", -1)), "") in LEAGUE:
		for row: Dictionary in parties[PLAYER]:
			if not row.is_empty():
				Gen3Mon.adjust_friendship(data, row, Gen3Mon.Friendship.LEAGUE_BATTLE, map_section, random)


func _seat_parties(options: Dictionary) -> void:
	var own: Array = (options["player"] as Array).slice(0, PARTY_SIZE)
	var foes: Array = (options["enemy"] as Array).slice(0, PARTY_SIZE)
	if options.has("partner") and not (options["partner"] as Dictionary).is_empty():
		var partner: Dictionary = options["partner"]
		type_flags |= Type.INGAME_PARTNER | Type.MULTI
		partner_trainer = int(partner.get("trainer", 0))
		own = halves(own, partner.get("party", []))
	if _is(Type.TWO_OPPONENTS) and foes.size() < PARTY_SIZE and not foes.slice(0, PARTNER_START).has({}):
		var first: int = mini((data.trainer_party(trainer_a).get("party", []) as Array).size(), PARTNER_START) if trainer_a != 0 else PARTNER_START
		foes = halves(foes.slice(0, first), foes.slice(first))
	parties = [own, foes]
	for party: Array in parties:
		while party.size() < PARTY_SIZE:
			party.append({})


static func halves(first: Array, second: Array) -> Array: # Two trainers on one side bring three Pokémon each.
	var out: Array = []
	for team: Array in [first, second]:
		for slot: int in PARTNER_START:
			out.append(team[slot] if slot < team.size() else {})
	return out


func advance() -> Array[Dictionary]: # Everything that happens until the next question or the end.
	events = []
	var steps: int = 0
	while not finished and request.is_empty():
		call(main)
		steps += 1
		if steps > STEP_LIMIT:
			push_error("%s: the battle never leaves %s (action %d, script 0x%08X)." % [game, main, action, script_at])
			battle_outcome = B_OUTCOME_DREW
			_finish()
	return events


func answer(given: Dictionary) -> void:
	reply = given if not given.is_empty() else {"cancel": true}
	request = {}


func _begin() -> void: # `BattleStartClearSetData` and the intro.
	random_turn = _next() if engine == &"emerald" else 0 # A Quick Claw may already decide whose ability speaks first.
	safari_catch = _safari_catch_rate()
	safari_escape = 3
	if engine == &"firered":
		safari_escape = maxi(2, int(_species_info(int(parties[OPPONENT][0]["species"])).get("safari_flee_rate", 0)) * 100 / 1275)
	for who: Gen3Battler in mons.slice(0, battler_count):
		who.party_index = _first_able(who)
		who.disable.first_turn = 2
		if who.index == 0 and _is(Type.SAFARI) or _row(who.index).is_empty():
			continue
		_load_battler(who)
	for side: int in 2:
		hp_on_switch_out[side] = mons[side].hp
	if arena != null:
		arena.open(mons[PLAYER].hp, mons[OPPONENT].hp)
	veiled = _is(Type.GHOST)
	if veiled:
		_rename(OPPONENT, _text("ghost_name"))
	_take_places()
	main = &"_send_player"
	if _is(Type.GHOST_UNVEILED):
		_execute(_script("SilphScopeUnveiled"))


func _first_able(who: Gen3Battler) -> int: # `SetBattlePartyIds`.
	var slots: Array = _slots(who.index)
	for slot: int in slots:
		if _row_alive(parties[who.side()][slot]) and not (who.index >= 2 and slot == mons[who.partner()].party_index):
			return slot
	absent |= _bit(who.index) if who.index >= 2 else 0
	return slots[0] if who.index < 2 else slots[1]


func _take_places() -> void:
	var trainers: bool = _is(Type.TRAINER)
	_emit("intro", {"wild": not trainers, "mons": {} if trainers else {1: mon(1), 3: mon(3) if _is_double() else {}}})
	for battler: int in _knows_battlers(OPPONENT):
		_see(battler)
		if not trainers:
			_emit("wild_appear", {"battler": battler, "mon": mon(battler)})
	if trainers:
		for side: int in [OPPONENT, PLAYER]:
			_emit("party_summary", {"side": side, "states": _party_states(side), "shown": true})
	_message(STRINGID_INTROMSG, OPPONENT if trainers else PLAYER)
	if trainers:
		_message(STRINGID_INTROSENDOUT, OPPONENT)
		_send_out_side(OPPONENT)


func _send_player() -> void: # `BattleIntroPrintPlayerSendsOut`.
	main = &"_before_first_turn"
	if type_flags & Type.SAFARI == 0 and not (_is(Type.OLD_MAN_TUTORIAL) and engine == &"firered"):
		_message(STRINGID_INTROSENDOUT, PLAYER)
		_send_out_side(PLAYER)
	if _is(Type.SAFARI):
		_show_balls()
	if _is(Type.FIRST_BATTLE) and engine == &"firered":
		_begin_lesson()


func _send_out_side(side: int) -> void:
	_emit("party_summary", {"side": side, "states": _party_states(side), "shown": false})
	for battler: int in _knows_battlers(side):
		if not _gone(battler):
			_throw_out(battler)


func _end_battle() -> void: # `sEndTurnFuncsTable` past its first row.
	action = 0
	main = &"_leave_battle"
	match battle_outcome & 0x7F:
		B_OUTCOME_WON:
			script_at = _script(_won())
		B_OUTCOME_LOST, B_OUTCOME_DREW:
			communication[CHOOSER] = 0
			if engine == &"firered" and _is(Type.TRAINER) and int(setup.get("rival_flags", -1)) >= 0:
				communication[CHOOSER] = 1 if int(setup["rival_flags"]) & Gen3TrainerBattle.RIVAL_HEAL_AFTER != 0 else 2
				attacker = OPPONENT
			if setup.has("won"):
				_boast()
			script_at = _script("LocalBattleLost")
		B_OUTCOME_RAN when _in_frontier() and _is(Type.TRAINER):
			script_at = _script("PrintPlayerForfeited")
			battle_outcome = Gen3TrainerBattle.Outcome.FORFEITED
		B_OUTCOME_RAN:
			script_at = _script(FLEE_SCRIPTS[mons[attacker].protect.flee_type])
		B_OUTCOME_MON_FLED:
			_buff_nick(text_buffer_1, attacker, mons[attacker].party_index)
			script_at = _script("WildMonFled")
		_: # The script that ended it runs on, by the action after the last battler's.
			action = action_order[battler_count] if battler_count < BATTLERS else B_ACTION_FINISHED


func _boast() -> void: # What a mod's trainer says of a battle it won, for whom the cartridges have no line.
	for battler: int in _knows_battlers(OPPONENT):
		if mons[battler].hp > 0:
			_emit("recall", {"battler": battler, "mon": mon(battler)})
	_emit("trainer_slide", {"side": OPPONENT, "trainer": 0, "in": true})
	_say(String(setup["won"]) + PRESS)


func _won() -> String:
	if not _is(Type.TRAINER):
		return "PayDayMoneyAndPickUpItems"
	if type_flags & TOWERS != 0:
		if engine != &"ruby":
			_play_music("leader" if bool((setup.get("opponent", {}) as Dictionary).get("brain", false)) else "trainer")
		return "TowerWon"
	_play_music((VICTORY_CLASSES[engine] as Dictionary).get(int(data.trainer_party(trainer_a).get("class", 0)), "trainer"))
	return "LocalTrainerBattleWon"


func _leave_battle() -> void: # `HandleEndTurn_FinishBattle`.
	if action == B_ACTION_TRY_FINISH or action == B_ACTION_FINISHED:
		_finish()
	else:
		_run_script()


func _finish() -> void:
	outcome = battle_outcome & 0x7F
	if outcome == B_OUTCOME_WON:
		for slot: int in PARTY_SIZE:
			if levelled & 1 << slot != 0:
				results["evolutions"].append(slot)
	results["last_move"] = last_used_moves[PLAYER]
	results["foe_move"] = last_used_moves[1 - PLAYER]
	for battler: int in battler_count: # Who stood on the field at the end: the player's own two, then the first foe.
		if _side(battler) == PLAYER:
			results["fought"][battler / 2] = mons[battler].species
	results["foe"] = mons[1].species
	if _is(Type.SAFARI):
		results["safari_balls"] = safari_balls
	if type_flags & Type.POKEDUDE == 0:
		_give_pokerus()
		_spread_pokerus()
	finished = true
	_emit("end", {"outcome": outcome})


func settle(ended: int, seen: Array, grown: Array) -> void: # A battle fought elsewhere over these parties: its money, the Pokédex's news and who may evolve.
	for who: Gen3Battler in mons.slice(0, battler_count):
		who.party_index = _first_able(who)
		if not _row(who.index).is_empty():
			_load_battler(who)
	battle_outcome = ended
	for slot: int in grown:
		levelled |= 1 << slot
	for index: int in seen:
		var foe: Dictionary = parties[OPPONENT][index] if index >= 0 and index < PARTY_SIZE else {}
		if not foe.is_empty():
			results["seen"][int(foe["species"])] = int(foe["personality"]) if engine != &"ruby" else -1
	if ended == B_OUTCOME_WON and _is(Type.TRAINER) or ended == B_OUTCOME_LOST and engine == &"firered":
		_c_getmoneyreward([])
	_finish()


func _give_pokerus() -> void: # `RandomlyGivePartyPokerus`.
	if not _next() in POKERUS_ROLLS:
		return
	var party: Array = setup["player"]
	var healthy: Array = party.filter(func(row: Dictionary) -> bool: return not bool(row["egg"]))
	if healthy.is_empty():
		return
	var row: Dictionary = healthy[_next() % healthy.size()]
	if int(row.get("pokerus", 0)) != 0:
		return
	var strain: int = 0
	while strain & 7 == 0:
		strain = _next() & 0xFF
	if strain & 0xF0 != 0:
		strain &= 7
	row["pokerus"] = ((strain | strain << 4) & 0xF3) + 1


func _spread_pokerus() -> void: # `PartySpreadPokerus`.
	if _next() % 3 != 0:
		return
	var party: Array = setup["player"]
	var slot: int = 0
	while slot < party.size():
		var strain: int = int(party[slot].get("pokerus", 0))
		if strain & 0xF != 0:
			if slot > 0 and int(party[slot - 1].get("pokerus", 0)) & 0xF0 == 0:
				party[slot - 1]["pokerus"] = strain
			if slot + 1 < party.size() and int(party[slot + 1].get("pokerus", 0)) & 0xF0 == 0:
				party[slot + 1]["pokerus"] = strain
				slot += 1
		slot += 1
