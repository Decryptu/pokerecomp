class_name Gen3BattleRewards
extends Gen3BattleSwitches # What a battle gives: experience and the moves it teaches, money, found items and caught Pokémon.

const HM_MOVES: Array[int] = [MOVE_CUT, MOVE_FLY, MOVE_SURF, MOVE_STRENGTH, MOVE_FLASH, MOVE_ROCK_SMASH, MOVE_WATERFALL, MOVE_DIVE]
const ALREADY_KNOWN: int = -2 # `MON_ALREADY_KNOWS_MOVE`.
const MOVES_FULL: int = -1 # `MON_HAS_MAX_MOVES`.
const LOSS_BY_BADGES: Array[int] = [2, 4, 6, 9, 12, 16, 20, 25, 30] # `sWhiteOutMoneyLossMultipliers`.
const SECRET_BASE_PRIZE: int = 20
const SHAKE_SCALE: int = 16711680
const SHAKE_ODDS: int = 1048560
const CAUGHT: int = 4 # `BALL_3_SHAKES_SUCCESS`.
const SURE_CATCH: int = 254

var _new_species: bool = false


func _exp_row() -> Dictionary: # The Pokémon now being given experience.
	return parties[PLAYER][exp_getter]


func _is_traded(row: Dictionary) -> bool: # `IsTradedMon`.
	return int(row["ot_id"]) != int(setup.get("ot_id", row["ot_id"])) or String(row["ot_name"]) != String(setup.get("player_name", row["ot_name"]))


func _c_getexp(args: Array[int]) -> bool:
	if exp_state != 6:
		_step_exp(_battler_for(args[0]))
		return false
	mons[fainted_battler].item = 0
	mons[fainted_battler].ability = 0
	return true


func _step_exp(fallen: int) -> void: # A step a call: 0 who may be paid, 1 the shares, 2 to 5 each of the party in turn, 6 the end.
	fainted_battler = fallen
	match exp_state:
		0:
			var unpaid: int = Type.LINK | Type.SAFARI | FRONTIER | Type.EREADER_TRAINER | Type.TRAINER_TOWER
			exp_state = 6 if _side(fainted_battler) != OPPONENT or type_flags & unpaid != 0 else 1
			if exp_state == 1:
				given_exp |= 1 << mons[fainted_battler].party_index
		1:
			_share_exp()
			exp_state = 2
			exp_getter = 0
		2:
			_pay_exp()
		3:
			exp_state = 4
			_raise_exp()
		4:
			exp_state = 5
			if level_reached:
				_announce_level()
			else:
				move_damage = 0
		5:
			exp_getter += 0 if move_damage != 0 else 1
			exp_state = 3 if move_damage != 0 else (2 if exp_getter < PARTY_SIZE else 6)


func _share_exp() -> void:
	var fallen: Gen3Battler = mons[fainted_battler]
	exp_sent_in = sent_in[fainted_battler >> 1]
	var living: Array = range(PARTY_SIZE).filter(func(slot: int) -> bool: return not (parties[PLAYER][slot] as Dictionary).is_empty() and int(parties[PLAYER][slot]["hp"]) != 0)
	var sent: Array = living.filter(func(slot: int) -> bool: return exp_sent_in & 1 << slot != 0)
	var sharing: Array = living.filter(func(slot: int) -> bool: return int(_item(int(parties[PLAYER][slot]["item"]))["effect"]) == HOLD_EFFECT_EXP_SHARE)
	exp_bystander = Gen2ModHost.experience_bystander_share({"participants": sent, "exp_share_holders": sharing, "living": living, "is_trainer_battle": _is(Type.TRAINER)})
	var total: int = int(_species_info(fallen.species)["base_exp"]) * fallen.level / 7
	if not sharing.is_empty() and exp_bystander <= 0.0:
		total /= 2
	exp_share_value = maxi(1, total / sharing.size()) if not sharing.is_empty() else 0
	exp_value = maxi(1, total / maxi(1, sent.size()))


func _pay_exp() -> void:
	var row: Dictionary = _exp_row()
	var held: int = int(_item(int(row.get("item", 0)))["effect"])
	var fought: bool = exp_sent_in & 1 != 0
	exp_sent_in >>= 1
	var paid: bool = fought or held == HOLD_EFFECT_EXP_SHARE
	var partners: bool = _is(Type.INGAME_PARTNER) and exp_getter >= PARTNER_START
	if row.is_empty() or not paid and (exp_bystander <= 0.0 or partners) or int(row["level"]) == Gen3Mon.MAX_LEVEL:
		exp_state = 5
		move_damage = 0
		return
	exp_state = 3
	exp_aside = not paid
	_sing_of_victory()
	if int(row["hp"]) == 0:
		return
	var boosted: bool = _is_traded(row) and not _is(Type.POKEDUDE) and not partners
	var part: int = (exp_value if fought else 0) + (exp_share_value if held == HOLD_EFFECT_EXP_SHARE else 0) if paid else maxi(1, int(exp_value * exp_bystander))
	_earn(part, [held == HOLD_EFFECT_LUCKY_EGG, _is(Type.TRAINER), boosted])
	exp_battler = 0
	if _is_double() and (mons[2].party_index == exp_getter and not _gone(2) or _gone(0)):
		exp_battler = 2
	_buff_nick(text_buffer_1, exp_battler, exp_getter, true)
	_buff_string(text_buffer_2, STRINGID_ABOOSTED if boosted else STRINGID_EMPTYSTRING4)
	_buff_number(text_buffer_3, 5, move_damage, 4)
	_message(STRINGID_PKMNGAINEDEXP, exp_battler)
	results["exp"] += move_damage
	Gen3Mon.gain_evs(data, row, mons[fainted_battler].species)


func _sing_of_victory() -> void: # Over a wild Pokémon, before anyone's share of it.
	if _is(Type.TRAINER) or _is(Type.POKEDUDE) or mons[0].hp == 0 or wild_victory or catch_pay != 0:
		return
	_play_music("wild")
	wild_victory = true


func _earn(amount: int, halves: Array[bool]) -> void: # Half as much again for each reason, rounded down every time.
	move_damage = amount
	for raised: bool in halves:
		move_damage = move_damage * 150 / 100 if raised else move_damage
	move_damage = maxi(1, int(move_damage * Gen2ModHost.experience_scale()))


func _raise_exp() -> void: # `Task_GiveExpToMon` and its kin: the bar goes no further than one level at a time.
	var row: Dictionary = _exp_row()
	level_reached = false
	if row.is_empty() or int(row["hp"]) == 0 or int(row["level"]) == Gen3Mon.MAX_LEVEL:
		return
	old_stats = (row["stats"] as Array).duplicate()
	active = exp_battler
	var species: int = int(row["species"])
	var level: int = int(row["level"])
	var before: int = int(row["exp"])
	var next: int = maxi(before, Gen3Mon.exp_for_level(data, species, level + 1))
	level_reached = before + move_damage >= next
	row["exp"] = next if level_reached else before + move_damage
	_emit("exp", {"party_index": exp_getter, "battler": _shown_at(exp_getter) if not _is_double() else -1, "level": level, "from": before, "to": int(row["exp"]), "bystander": exp_aside,
		"floor": Gen3Mon.exp_for_level(data, species, level), "next": next})
	if level_reached:
		row["level"] = level + 1
		Gen3Mon.calculate_stats(data, row)
		move_damage -= next - before


func _shown_at(slot: int) -> int: # The player's battler that is this party slot, or -1.
	for battler: int in range(0, battler_count, 2):
		if mons[battler].party_index == slot and not _gone(battler):
			return battler
	return -1


func _announce_level() -> void:
	var row: Dictionary = _exp_row()
	_buff_nick(text_buffer_1, exp_battler, exp_getter, true)
	_buff_number(text_buffer_2, 3, int(row["level"]), 1)
	levelled |= 1 << exp_getter
	Gen3Mon.adjust_friendship(data, row, Gen3Mon.Friendship.GROW_LEVEL, map_section, random)
	for battler: int in range(0, battler_count, 2):
		if mons[battler].party_index == exp_getter and mons[battler].hp != 0:
			_take_new_stats(mons[battler], row)
	var shown: int = _shown_at(exp_getter)
	if shown >= 0:
		_animate(shown, B_ANIM_LVL_UP)
		_emit("healthbox", {"battler": shown, "mon": mon(shown)})
	_detour("LevelUp")


func _take_new_stats(who: Gen3Battler, row: Dictionary) -> void: # The second battler's Sp. Def is left as it was: the cartridge copies Speed twice.
	var special: int = who.stats[5]
	who.level = int(row["level"])
	who.hp = int(row["hp"])
	for stat: int in 6:
		who.stats[stat] = int(row["stats"][stat])
	who.stats[5] = special if who.index == 2 else who.stats[5]


func _c_drawlvlupbox(_args: Array[int]) -> bool:
	var row: Dictionary = _exp_row()
	_emit("level_up", {"party_index": exp_getter, "battler": _shown_at(exp_getter), "level": int(row["level"]), "old": old_stats, "new": (row["stats"] as Array).duplicate()})
	return true


func _next_level_move(first: bool) -> int: # `MonTryLearningNewMove`: 0 when the level teaches nothing more.
	var row: Dictionary = _exp_row()
	var taught: Array = Gen3Mon.moves_at_level(data, int(row["species"]), int(row["level"]))
	learn_index = 0 if first else learn_index
	if learn_index >= taught.size():
		return 0
	move_to_learn = int(taught[learn_index])
	learn_index += 1
	if move_to_learn in (row["moves"] as Array):
		return ALREADY_KNOWN
	return move_to_learn if Gen3Mon.add_move(data, row, move_to_learn) else MOVES_FULL


func _c_handlelearnnewmove(args: Array[int]) -> bool:
	var learnt: int = _next_level_move(args[2] != 0)
	while learnt == ALREADY_KNOWN:
		learnt = _next_level_move(false)
	if learnt == 0:
		return _jump(args[1])
	if learnt == MOVES_FULL:
		return true
	for battler: int in range(0, battler_count, 2):
		var who: Gen3Battler = mons[battler]
		var slot: int = who.slot_of(0)
		if who.party_index == exp_getter and who.status2 & STATUS2_TRANSFORMED == 0 and slot < 4:
			who.moves[slot] = learnt
			who.pp[slot] = int(_move(learnt)["pp"])
			who.pp_ups[slot] = 0
	return _jump(args[0])


func _c_buffermovetolearn(_args: Array[int]) -> bool:
	_buff_move(text_buffer_2, move_to_learn)
	return true


func _c_yesnoboxlearnmove(args: Array[int]) -> bool:
	active = 0
	if learn_state == 0:
		var yes: int = _ask_yes_no()
		learn_state = 1 if yes == 1 else 0
		if yes != 1:
			return yes == 0
	if reply.is_empty():
		_ask({"kind": "forget_move", "party_index": exp_getter, "move": move_to_learn})
		return false
	var slot: int = 4 if bool(reply.get("cancel", false)) else int(reply.get("slot", 4))
	reply = {}
	if slot < 0 or slot >= 4:
		return true
	var row: Dictionary = _exp_row()
	var forgotten: int = int(row["moves"][slot])
	if forgotten in HM_MOVES:
		_message(STRINGID_HMMOVESCANTBEFORGOTTEN, active)
		return false
	_buff_move(text_buffer_2, forgotten)
	Gen3Mon.replace_move(data, row, slot, move_to_learn)
	for battler: int in range(0, battler_count, 2):
		if mons[battler].party_index == exp_getter and _is_permanent(battler, slot):
			mons[battler].moves[slot] = move_to_learn
			mons[battler].pp[slot] = int(_move(move_to_learn)["pp"])
			mons[battler].pp_ups[slot] = 0
	return _jump(args[0])


func _c_yesnoboxstoplearningmove(args: Array[int]) -> bool:
	var yes: int = _ask_yes_no()
	return yes >= 0 and _jump_if(yes == 0, args[0])


func _prize(number: int, party: Array) -> int: # `GetTrainerMoneyToGive`.
	if number == Gen3TrainerBattle.TRAINER_SECRET_BASE:
		return SECRET_BASE_PRIZE * int(party[0]["level"]) * money_multiplier
	var trainer: Dictionary = data.trainer_party(number)
	var team: Array = trainer.get("party", [])
	if team.is_empty():
		return 0
	var pair: int = 2 if _is_double() and not _is(Type.TWO_OPPONENTS) else 1
	return 4 * int(team[-1]["level"]) * money_multiplier * pair * int(trainer["base_money"])


func _white_out_loss() -> int: # `ComputeWhiteOutMoneyLoss`; whoever takes the player home takes the money.
	var badges: int = int(setup.get("badges", 0))
	var count: int = range(8).filter(func(badge: int) -> bool: return badges & 1 << badge != 0).size()
	var highest: int = 0
	for row: Dictionary in setup["player"]:
		highest = maxi(highest, 0 if bool(row["egg"]) else int(row["level"]))
	return mini(highest * 4 * LOSS_BY_BADGES[count], bag.money if bag != null else 0)


func _give_money(amount: int) -> void:
	if bag != null:
		bag.add_money(amount)
	results["money"] += amount
	_emit("money", {"amount": amount})


func _c_getmoneyreward(args: Array[int]) -> bool:
	var amount: int = 0
	if engine == &"firered" and battle_outcome != B_OUTCOME_WON:
		amount = _white_out_loss()
		results["money_lost"] = amount
	else:
		amount = _prize(trainer_a, parties[OPPONENT]) + (_prize(trainer_b, parties[OPPONENT]) if _is(Type.TWO_OPPONENTS) else 0)
		_give_money(amount)
	_buff_number(text_buffer_1, 5, amount, 4)
	return args.is_empty() or _jump_if(amount == 0, args[0])


func _c_givepaydaymoney(_args: Array[int]) -> bool:
	if payday_money == 0:
		return true
	var amount: int = payday_money * money_multiplier
	_give_money(amount)
	_buff_number(text_buffer_1, 5, payday_money if engine == &"ruby" else amount)
	return _enter("PrintPayDayMoneyString")


func _c_pickup(_args: Array[int]) -> bool:
	if house.get("finds", [0]).is_empty():
		return true
	for row: Dictionary in parties[PLAYER]:
		if row.is_empty() or bool(row["egg"]) or int(row["item"]) != 0 or _ability_of(int(row["species"]), int(row["ability_num"])) != ABILITY_PICKUP:
			continue
		if _next() % 10 == 0:
			row["item"] = _house_item() if house.has("finds") else _found_item(int(row["level"]))
	return true


func _house_item() -> int: # `GetBattlePyramidPickupItemId`.
	var roll: int = _next() % 100
	var passed: int = (house["finds_odds"] as Array).filter(func(most: int) -> bool: return most <= roll).size()
	return int(house["finds"][mini(passed, house["finds"].size() - 1)])


func _found_item(level: int) -> int: # Emerald's finds follow the level; the others share one list of items and running odds.
	var roll: int = _next() % 100
	if engine != &"emerald":
		var at: int = 0
		while _table_word("pickup_items", at * 2 + 1) <= roll and (at + 1) * 4 < _assets.bytes("pickup_items").size():
			at += 1
		return _table_word("pickup_items", at * 2)
	var tier: int = mini(9, (level - 1) / 10)
	var odds: PackedByteArray = _assets.bytes("pickup_odds")
	for at: int in odds.size():
		if odds[at] > roll:
			return _table_word("pickup_items", tier + at)
		if roll >= 98:
			return _table_word("rare_pickup_items", tier + 99 - roll)
	return 0


func _c_handleballthrow(_args: Array[int]) -> bool:
	active = attacker
	target = attacker ^ 1
	if engine == &"firered" and _is(Type.GHOST):
		return _throw_ball(0, true, "GhostBallDodge")
	if _is(Type.TRAINER):
		return _throw_ball(0, true, "TrainerBallBlock")
	if type_flags & (Type.WALLY_TUTORIAL | Type.POKEDUDE) != 0:
		return _throw_ball(CAUGHT, false, "OldMan_Pokedude_CaughtMessage" if engine == &"firered" else "WallyBallThrow")
	var shakes: int = _shakes(_catch_odds(mons[target]))
	if shakes != CAUGHT:
		communication[CHOOSER] = shakes
		return _throw_ball(shakes, false, "ShakeBallThrow")
	_row(target)["ball"] = last_item
	communication[CHOOSER] = 0 if (setup["player"] as Array).size() >= PARTY_SIZE else 1
	return _throw_ball(CAUGHT, false, "SuccessBallThrow")


func _throw_ball(shakes: int, blocked: bool, script: String) -> bool:
	_emit("ball_throw", {"item": last_item, "target": target, "shakes": shakes, "blocked": blocked, "dodged": script == "GhostBallDodge"})
	return _go(script)


func _shakes(odds: int) -> int:
	if odds > SURE_CATCH:
		return CAUGHT
	var limit: int = SHAKE_ODDS / int(sqrt(int(sqrt(SHAKE_SCALE / maxi(1, odds)))))
	var shakes: int = 0
	while shakes < CAUGHT and _next() < limit:
		shakes += 1
	return CAUGHT if last_item == ITEM_MASTER_BALL else shakes


func _catch_odds(to: Gen3Battler) -> int:
	var rate: int = safari_catch * 1275 / 100 if last_item == ITEM_SAFARI_BALL else int(_species_info(to.species)["catch_rate"])
	var odds: int = (rate & 0xFF) * _ball_bonus(to) / 10 * (to.max_hp() * 3 - to.hp * 2) / (3 * to.max_hp())
	if to.status1 & (STATUS1_SLEEP | STATUS1_FREEZE) != 0:
		odds *= 2
	var slowed: int = STATUS1_POISON | STATUS1_BURN | STATUS1_PARALYSIS | (STATUS1_TOXIC_POISON if engine != &"ruby" else 0)
	return odds * 15 / 10 if to.status1 & slowed != 0 else odds


func _ball_bonus(to: Gen3Battler) -> int: # In tenths.
	match last_item:
		ITEM_NET_BALL:
			return 30 if to.has_type(TYPE_WATER) or to.has_type(TYPE_BUG) else 10
		ITEM_DIVE_BALL:
			return 35 if environment == BATTLE_ENVIRONMENT_UNDERWATER else 10
		ITEM_NEST_BALL:
			return maxi(10, 40 - to.level)
		ITEM_REPEAT_BALL:
			return 30 if _is_caught(to.species) else 10
		ITEM_TIMER_BALL:
			return mini(40, turns + 10)
	return 10 if last_item > ITEM_SAFARI_BALL else _table("ball_bonuses", maxi(0, last_item - ITEM_ULTRA_BALL))


func _caught_row() -> Dictionary:
	return parties[OPPONENT][mons[attacker ^ 1].party_index]


func _catch_pays() -> bool: # [method Gen2ModHost.awards_catch_experience]: what beating it would have, a step a call; true once all is paid.
	if catch_pay == 0:
		catch_pay = 1 if Gen2ModHost.awards_catch_experience() and type_flags & (Type.WALLY_TUTORIAL | Type.POKEDUDE) == 0 else 2
		exp_state = 0
	if catch_pay == 1:
		_step_exp(attacker ^ 1)
		catch_pay = 2 if exp_state == 6 else 1
	return catch_pay == 2


func _c_trysetcaughtmondexflags(args: Array[int]) -> bool:
	if not _catch_pays():
		return false
	_new_species = not _is_caught(int(_caught_row()["species"]))
	return _jump_if(not _new_species, args[0])


func _c_displaydexinfo(_args: Array[int]) -> bool:
	_emit("dex_page", {"species": int(_caught_row()["species"]), "mon": _caught_row()})
	return true


func _c_trygivecaughtmonnick(args: Array[int]) -> bool:
	if communication[0] == 0:
		var yes: int = _ask_yes_no()
		if yes == 0:
			return _jump_if((setup["player"] as Array).size() < PARTY_SIZE, args[0])
		communication[0] = 2 if yes == 1 else 0
		if yes < 0:
			return false
	if reply.is_empty():
		_ask({"kind": "nickname", "mon": _caught_row()})
		return false
	var name: String = String(reply.get("nickname", ""))
	reply = {}
	if name != "":
		_caught_row()["nickname"] = name
	return _jump(args[0])


func _c_givecaughtmon(_args: Array[int]) -> bool: # `GiveMonToPlayer`: into the party, or through `store` to the PC.
	var row: Dictionary = _caught_row()
	var team: Array = setup["player"]
	row["ot_name"] = String(setup.get("player_name", row["ot_name"]))
	row["ot_id"] = int(setup.get("ot_id", row["ot_id"]))
	row["ot_gender"] = int(setup.get("player_gender", row["ot_gender"]))
	var boxed: bool = team.size() >= PARTY_SIZE
	if boxed:
		var box: Dictionary = (setup["store"] as Callable).call(row) if setup.has("store") else {}
		var full: bool = String(box.get("next", "")) != ""
		string_vars = [String(box.get("name", "BOX1")), String(row["nickname"]), String(box.get("next", ""))]
		communication[CHOOSER] = (B_MSG_SOMEONES_BOX_FULL if full else B_MSG_SENT_SOMEONES_PC) + (1 if bool(setup.get("pc_owner_known", false)) else 0)
	else:
		team.append(row)
	results["caught"] = row
	results["to_box"] = boxed
	_emit("caught", {"mon": row, "new_species": _new_species, "destination": "box" if boxed else "party"})
	return true
