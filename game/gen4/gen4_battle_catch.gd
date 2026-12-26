class_name Gen4BattleCatch
extends Gen4BattleExp

## Throwing a ball (`BattleScript_CatchMonTask`) and whether it holds (`BattleScript_CalcCatchShakes`).

enum Throw { START, PAID, NAME, NAMING, STORE, DONE }

const ALL_SHAKES: int = 4
const BASIC_BALLS: Array[int] = [20, 15, 10, 15] ## `sBasicBallMod`, from the Ultra Ball: in tenths, like every rate here.
const SAFARI_RATES: Array = [[10, 40], [10, 35], [10, 30], [10, 25], [10, 20], [10, 15], [10, 10], [15, 10], [20, 10], [25, 10], [30, 10], [35, 10], [40, 10]] ## `sSafariCatchRate`.
const MOON_BALL_FAMILIES: Array[int] = [ ## `sMoonBallPokemon`.
	SPECIES_NIDORAN_F, SPECIES_NIDORINA, SPECIES_NIDOQUEEN, SPECIES_NIDORAN_M, SPECIES_NIDORINO, SPECIES_NIDOKING, SPECIES_CLEFAIRY, SPECIES_CLEFABLE,
	SPECIES_JIGGLYPUFF, SPECIES_WIGGLYTUFF, SPECIES_CLEFFA, SPECIES_IGGLYBUFF, SPECIES_SKITTY, SPECIES_DELCATTY,
]
const HEAVY_STEPS: Array = [[4096, 40], [3072, 30], [2048, 20]]
const FRIEND_BALL_FRIENDSHIP: int = 200
const HIGHEST_RATE: int = 255
const NIGHT: int = 3 ## `TIMEZONE_NIGHT`; late night follows.
const BALL_PAUSE: int = 30

## The balls of HeartGold and SoulSilver, by number: the other two families have no such items.
const FAST_BALL: int = 492
const LEVEL_BALL: int = 493
const LURE_BALL: int = 494
const HEAVY_BALL: int = 495
const LOVE_BALL: int = 496
const FRIEND_BALL: int = 497
const MOON_BALL: int = 498
const SPORT_BALL: int = 499

var catch_step: int = Throw.START
var catch_safari: bool = false
var catch_ball: int = 0
var catch_named: bool = false


func _cmd_start_catch_mon_task() -> void:
	catch_step = Throw.START
	catch_safari = _read() != 0
	catch_ball = msg_item


func _cmd_wait_catch_mon_task() -> void:
	while catch_step != Throw.DONE and request.is_empty():
		_catch_step()


func _caught_battler() -> int:
	return 3 if switching_mask & 2 != 0 else 1


func _catch_step() -> void:
	match catch_step:
		Throw.START: _throw_ball()
		Throw.PAID: _step_catch_exp()
		Throw.NAME:
			match _ask_yes_no(868, TAG_NICKNAME, [_nickname_tag(_caught_battler())]):
				0: catch_step = Throw.STORE
				1: catch_step = Throw.NAMING
		Throw.NAMING: _name_caught()
		Throw.STORE: _store_caught()


func _throw_ball() -> void:
	var target: int = _caught_battler()
	var row: Dictionary = {"battler": 0, "target": target, "item": catch_ball, "safari": catch_safari, "shakes": 0, "caught": false, "blocked": battle_type & BATTLE_TYPE_TRAINER != 0}
	results["balls_thrown"] = int(results["balls_thrown"]) + 1
	catch_named = false
	if row["blocked"]:
		_emit("ball_throw", row)
		_say(859, TAG_NONE, [], BALL_PAUSE)
		_say(860, TAG_NONE, [], BALL_PAUSE)
		catch_step = Throw.DONE
		return
	var shakes: int = _catch_shakes()
	row.merge({"shakes": mini(shakes, 3), "caught": shakes == ALL_SHAKES}, true)
	_emit("ball_throw", row)
	_sync()
	if shakes < ALL_SHAKES:
		_emit("appear", {"battler": target, "mon": _look(target), "from_ball": true})
		_sync()
		_say(863 + shakes, TAG_NONE, [], BALL_PAUSE)
		catch_step = Throw.DONE
		return
	_celebrate_catch(target)


func _celebrate_catch(target: int) -> void:
	_emit("music", {"battler": 0, "id": _wild_victory()})
	_message(867, TAG_NICKNAME | TAG_GLOBAL_MESSAGE, [_nickname_tag(target)])
	_sync()
	_emit("wait", {"frames": BALL_PAUSE, "skippable": false})
	_emit("ball_vanish", {"battler": 0})
	_sync()
	var mon: Dictionary = _party_mon(target, mons[target].party_slot)
	if battle_type & (BATTLE_TYPE_PAL_PARK | BATTLE_TYPE_CATCH_TUTORIAL) != 0:
		_own_caught(mon)
		_finish_catch(mon)
		return
	if battle_type & BATTLE_TYPE_NO_EXPERIENCE == 0 and Gen2ModHost.awards_catch_experience():
		victory_music = true
		fainted_mon = target
		_share_exp()
		_cmd_start_get_exp_task()
		catch_step = Throw.PAID
		return
	_show_caught(target, mon)


func _step_catch_exp() -> void: ## [method Gen2ModHost.awards_catch_experience]: what beating it would have given.
	_exp_step()
	if exp_step == Step.DONE:
		_show_caught(_caught_battler(), _party_mon(_caught_battler(), mons[_caught_battler()].party_slot))


func _show_caught(target: int, mon: Dictionary) -> void:
	var species: int = int(mon["species"])
	if not _has_caught(species):
		_say(871, TAG_NICKNAME | TAG_GLOBAL_MESSAGE, [_nickname_tag(target)], BALL_PAUSE)
		_emit("dex_page", {"battler": target, "species": species, "mon": mon})
	elif battle_type & BATTLE_TYPE_BUG_CONTEST == 0:
		_emit("caught_page", {"battler": target, "species": species, "mon": mon})
	catch_step = Throw.NAME if battle_type & BATTLE_TYPE_BUG_CONTEST == 0 else Throw.STORE


func _own_caught(mon: Dictionary) -> void:
	var trainer: Dictionary = {"ot_id": int(setup.get("ot_id", 0)), "ot_name": String(setup.get("player_name", "")), "ot_gender": int(setup.get("player_gender", 0))}
	Gen4Mon.set_catch_data(data, mon, trainer, catch_ball, map_header, terrain, setup.get("date", [0, 0, 0]))


func _name_caught() -> void:
	var target: int = _caught_battler()
	var mon: Dictionary = _party_mon(target, mons[target].party_slot)
	var full: bool = _party(0).size() >= PARTY_SIZE
	var given: Dictionary = _ask({"kind": "nickname", "battler": 0, "species": int(mon["species"]), "mon": mon, "to_box": full})
	if given.is_empty():
		return
	var chosen: String = String(given.get("nickname", ""))
	if not chosen.is_empty():
		mon["nickname"] = chosen
		mons[target].nickname = chosen
		_record(0, BATTLER_TYPE_SOLO_PLAYER, RECORDS[family][Counted.NICKNAMED])
	catch_named = true
	catch_step = Throw.STORE


func _store_caught() -> void:
	var target: int = _caught_battler()
	var mon: Dictionary = _party_mon(target, mons[target].party_slot)
	(results["seen"] as Array).append(mon)
	_own_caught(mon)
	_record(0, BATTLER_TYPE_SOLO_PLAYER, RECORDS[family][Counted.CAUGHT])
	if battle_type & BATTLE_TYPE_BUG_CONTEST != 0: ## The field asks which one to keep.
		_finish_catch(mon)
		return
	var party: Array = _party(0)
	if party.size() < PARTY_SIZE:
		party.append(mon)
		results["caught_slot"] = party.size() - 1
	else:
		for slot: int in (mon["moves"] as Array).size():
			mon["pp"][slot] = Gen4Mon.slot_max_pp(data, mon, slot)
		Gen4Mon.update_held_form(data, mon)
		results["to_box"] = true
		if not catch_named:
			_say_boxed(target)
	_finish_catch(mon)


func _say_boxed(target: int) -> void: ## `setup.box` is the one open in the PC, `setup.free_box` the first with room.
	var open: int = int(setup.get("box", 0))
	var free: int = int(setup.get("free_box", open))
	var met: int = int(bool(setup.get("met_bebe", true)))
	var tag: int = _nickname_tag(target)
	if open == free:
		_say(1174 + met, TAG_NICKNAME_BOX | TAG_GLOBAL_MESSAGE, [tag, open], BALL_PAUSE)
	else:
		_say(1176 + met, TAG_NICKNAME_BOX_BOX | TAG_GLOBAL_MESSAGE, [tag, open, free], BALL_PAUSE)


func _finish_catch(mon: Dictionary) -> void:
	results["caught"] = mon
	_emit("caught", {"mon": mon, "new": not _has_caught(int(mon["species"])), "tutorial": battle_type & BATTLE_TYPE_CATCH_TUTORIAL != 0,
		"destination": &"box" if results["to_box"] else &"party"})
	_emit("fade_out")
	result_mask = BATTLE_RESULT_CAPTURED_MON
	catch_step = Throw.DONE


func _catch_shakes() -> int:
	var johto: bool = family == &"heartgold"
	if battle_type & BATTLE_TYPE_ALWAYS_CATCH != 0:
		return ALL_SHAKES
	var foe: Gen4Battler = _target()
	var rate: int = int(data.species(foe.species)["catch_rate"])
	if catch_ball == ITEM_SAFARI_BALL:
		rate = rate * int(SAFARI_RATES[safari_catch_stage][0]) / int(SAFARI_RATES[safari_catch_stage][1])
	if johto and catch_ball > ITEM_SAFARI_BALL:
		rate = _johto_rate(rate)
	var value: int = rate * _ball_rate(foe) / 10 * (foe.max_hp() * 3 - foe.hp * 2) / (foe.max_hp() * 3)
	if foe.status & (MON_CONDITION_SLEEP | MON_CONDITION_FREEZE) != 0:
		value *= 2
	if foe.status & (MON_CONDITION_ANY_POISON | MON_CONDITION_BURN | MON_CONDITION_PARALYSIS) != 0:
		value = value * 15 / 10
	var shakes: int = ALL_SHAKES if value >= HIGHEST_RATE else _roll_shakes(0xFFFF0 / int(sqrt(int(sqrt(0xFF0000 / maxi(value, 1))))))
	if shakes == ALL_SHAKES and catch_ball == FRIEND_BALL and johto:
		_party_mon(defender, foe.party_slot)["friendship"] = FRIEND_BALL_FRIENDSHIP
	return shakes


func _roll_shakes(odds: int) -> int:
	var shakes: int = 0
	while shakes < ALL_SHAKES and _next() < odds:
		shakes += 1
	return ALL_SHAKES if catch_ball == ITEM_MASTER_BALL else shakes


func _ball_rate(foe: Gen4Battler) -> int:
	if catch_ball <= ITEM_SAFARI_BALL:
		return BASIC_BALLS[clampi(catch_ball - ITEM_ULTRA_BALL, 0, BASIC_BALLS.size() - 1)]
	match catch_ball:
		ITEM_NET_BALL: return 30 if _has_type(defender, TYPE_WATER) or _has_type(defender, TYPE_BUG) else 10
		ITEM_DIVE_BALL: return 35 if terrain == TERRAIN_WATER else 10
		ITEM_NEST_BALL: return maxi(40 - foe.level, 10)
		ITEM_REPEAT_BALL: return 30 if _has_caught(foe.species) else 10
		ITEM_TIMER_BALL: return mini(total_turns + 10, 40)
		ITEM_DUSK_BALL: return 35 if time_of_day >= NIGHT or terrain == TERRAIN_CAVE else 10
		ITEM_QUICK_BALL: return 40 if total_turns < 1 else 10
		SPORT_BALL: return 15 if family == &"heartgold" else 10
	return 10


func _johto_rate(rate: int) -> int: ## The Apricorn Balls change the species' own rate, up to 255.
	var foe: Gen4Battler = _target()
	var own: Gen4Battler = _user()
	match catch_ball:
		FAST_BALL: rate *= 4 if int(data.species(foe.species)["stats"]["speed"]) >= 100 else 1
		LEVEL_BALL: rate *= 1 if own.level <= foe.level else 2 if own.level / 2 <= foe.level else 4 if own.level / 4 <= foe.level else 8
		LURE_BALL: rate *= 3 if bool(setup.get("fishing", false)) else 1
		HEAVY_BALL: rate += _heavy_bonus(_weight(foe.species, 0))
		LOVE_BALL: rate *= 8 if own.species == foe.species and own.gender != foe.gender else 1
		MOON_BALL: rate *= 4 if foe.species in MOON_BALL_FAMILIES else 1
	return 1 if rate < 0 else mini(rate, HIGHEST_RATE)


static func _heavy_bonus(weight: int) -> int: ## Below 204.8 kg it always costs 20: the cartridge compares the rate, not the weight, with 1024.
	for row: Array in HEAVY_STEPS:
		if weight >= int(row[0]):
			return row[1]
	return -20


func _cmd_check_safari_game_done() -> void: ## HeartGold and SoulSilver ask it before the throw, and jump to where there is no room.
	var room: bool = _party(0).size() != PARTY_SIZE or not bool(setup.get("storage_full", false))
	_jump_if(not room if family == &"heartgold" else room and safari_balls != 0, _read())
