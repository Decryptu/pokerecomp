class_name Gen4BattleExp
extends Gen4BattlePowerMoves

## Experience, levels and the moves they bring (`BattleScript_GetExpTask`), one step at a time:
## the script command is run again after each answer of the player.

enum Step { SLOT, GAIN, LEVEL, LEARN, WANTS, FORGET, WHICH, GIVE_UP, DONE }

const SUMMARY_ORDER: Array[int] = [0, 1, 2, 4, 5, 3] ## The level up window lists Speed last.
const MESSAGE_PAUSE: int = 7
const WILD_VICTORY: int = 1127 ## `SEQ_WINPOKE`.
const WILD_VICTORY_JOHTO: int = 1129 ## `SEQ_GS_WIN2`.

var exp_step: int = Step.SLOT
var exp_slot: int = 0
var exp_battler: int = 0
var exp_from: int = 0 ## Where the gauge stands, above the level's base.
var learn_queue: Array = []
var victory_music: bool = false ## The wild fanfare plays once.


## Asks the player something; {} until [method Gen4Battle.answer] has been called.
func _ask(row: Dictionary) -> Dictionary:
	if reply != null:
		var given: Dictionary = reply
		reply = null
		return given
	request = row
	return {}


func _say(entry: int, tags: int, params: Array = [], pause: int = 0) -> void: ## For the tasks that wait for each message.
	_message(entry, tags, params)
	_sync()
	if pause != 0:
		_emit("wait", {"frames": pause, "skippable": false})


func _ask_yes_no(entry: int, tags: int, params: Array) -> int: ## 1 for yes, 0 for no, -1 while waiting.
	var given: Dictionary = _ask({"kind": "yes_no", "battler": 0, "text": _battle_text(entry, tags, params), "bank": Gen4Records.bank_number(data.id, &"battle_strings"), "entry": entry})
	return -1 if given.is_empty() else int(bool(given.get("yes", false)))


func _wild_victory() -> int:
	return WILD_VICTORY_JOHTO if family == &"heartgold" else WILD_VICTORY


func _cmd_calc_exp_gain() -> void:
	var skip: int = _read()
	if _side(fainted_mon) == 0 or battle_type & BATTLE_TYPE_NO_EXPERIENCE != 0:
		_jump(skip)
		return
	_share_exp()


func _share_exp() -> void:
	var party: Array = _party(0)
	var living: Array = range(party.size()).filter(func(slot: int) -> bool: return _is_mon(party[slot]) and int(party[slot]["hp"]) != 0)
	var fought: Array = living.filter(func(slot: int) -> bool: return exp_masks[fainted_mon >> 1 & 1] & 1 << slot != 0)
	var sharing: Array = living.filter(func(slot: int) -> bool: return _hold_effect_of(int(party[slot]["item"])).x == HOLD_EFFECT_EXP_SHARE)
	exp_bystander = Gen2ModHost.experience_bystander_share({"participants": fought, "exp_share_holders": sharing, "living": living, "is_trainer_battle": battle_type & BATTLE_TYPE_TRAINER != 0})
	var foe: Gen4Battler = mons[fainted_mon]
	var total: int = int(Gen4Mon.record(data, foe.species, foe.form)["base_exp"]) * foe.level / 7
	if not sharing.is_empty() and exp_bystander <= 0.0:
		total /= 2
	gained_exp = maxi(total / maxi(fought.size(), 1), 1)
	shared_exp = maxi(total / sharing.size(), 1) if not sharing.is_empty() else 0


func _cmd_start_get_exp_task() -> void:
	exp_step = Step.SLOT
	exp_slot = 0


func _cmd_wait_get_exp_task() -> void:
	while exp_step != Step.DONE and request.is_empty():
		_exp_step()


func _exp_mon() -> Dictionary:
	return _party(0)[exp_slot]


func _exp_tag() -> int:
	return exp_battler | exp_slot << 8


func _on_field() -> bool:
	return mons[exp_battler].party_slot == exp_slot


func _exp_step() -> void:
	match exp_step:
		Step.SLOT: _find_exp_slot()
		Step.GAIN: _gain_exp()
		Step.LEVEL: _raise_level()
		Step.LEARN: _learn_next()
		Step.WANTS:
			_say(1178, TAG_NICKNAME_MOVE, [_exp_tag(), learn_queue[0]])
			_say(1179, TAG_NICKNAME, [_exp_tag()])
			exp_step = Step.FORGET
		Step.FORGET: _ask_forget()
		Step.WHICH: _forget_for_new()
		Step.GIVE_UP: _ask_give_up()


func _earns() -> bool: ## Fought, or holds the Exp. Share.
	return exp_masks[fainted_mon >> 1 & 1] & 1 << exp_slot != 0 or _hold_effect_of(int(_exp_mon()["item"])).x == HOLD_EFFECT_EXP_SHARE


func _find_exp_slot() -> void:
	var party: Array = _party(0)
	while exp_slot < party.size() and not _earns() and (exp_bystander <= 0.0 or not _is_mon(_exp_mon())):
		exp_slot += 1
	if exp_slot >= party.size():
		exp_step = Step.DONE
		return
	var second: bool = battle_type & BATTLE_TYPE_DOUBLES != 0 and battle_type & BATTLE_TYPE_AI == 0 and mons[2].party_slot == exp_slot
	exp_battler = 2 if second else 0
	exp_step = Step.GAIN


func _next_exp_slot() -> void:
	exp_masks[fainted_mon >> 1 & 1] &= ~(1 << exp_slot)
	exp_slot += 1
	exp_step = Step.SLOT


func _gain_exp() -> void:
	var mon: Dictionary = _exp_mon()
	if battle_type & BATTLE_TYPE_TRAINER == 0 and mons[1].hp + (mons[3].hp if battler_count > 2 else 0) == 0 and int(mon["hp"]) != 0 and not victory_music:
		_emit("music", {"battler": 0, "id": _wild_victory()})
		victory_music = true
	var amount: int = _exp_share_of(mon) if int(mon["hp"]) != 0 and int(mon["level"]) != Gen4Mon.MAX_LEVEL else 0
	if int(mon["hp"]) != 0 and int(mon["level"]) != Gen4Mon.MAX_LEVEL:
		var own: bool = _is_own_mon(mon)
		if not own:
			amount = amount * (150 if int(mon.get("language", 0)) == int(setup.get("language", 0)) else 170) / 100
		amount = maxi(int(amount * Gen2ModHost.experience_scale()), mini(amount, 1))
		exp_from = int(mon["exp"]) - Gen4Mon.exp_for_level(data, int(mon["species"]), int(mon["level"]))
		mon["exp"] = int(mon["exp"]) + amount
		if _on_field():
			mons[exp_battler].exp = int(mon["exp"])
		Gen4Mon.gain_evs(data, mon, mons[fainted_mon].species, mons[fainted_mon].form)
		if amount != 0:
			_emit("exp_gained", {"slot": exp_slot, "amount": amount, "exp": int(mon["exp"]), "bystander": not _earns()})
			_say(1 if own else 2, TAG_NICKNAME_NUM, [_exp_tag(), amount], MESSAGE_PAUSE)
	if amount != 0:
		exp_step = Step.LEVEL
	else:
		_next_exp_slot()


func _exp_share_of(mon: Dictionary) -> int:
	var held: int = _hold_effect_of(int(mon["item"])).x
	if not _earns():
		return maxi(int(gained_exp * exp_bystander), 1) * (150 if battle_type & BATTLE_TYPE_TRAINER != 0 else 100) / 100
	var amount: int = gained_exp if exp_masks[fainted_mon >> 1 & 1] & 1 << exp_slot != 0 else 0
	if held == HOLD_EFFECT_EXP_SHARE:
		amount += shared_exp
	if held == HOLD_EFFECT_EXP_UP:
		amount = amount * 150 / 100
	return amount * 150 / 100 if battle_type & BATTLE_TYPE_TRAINER != 0 else amount


func _raise_level() -> void: ## The gauge fills up to the next level, which may bring moves; then again.
	var mon: Dictionary = _exp_mon()
	var species: int = int(mon["species"])
	var level: int = int(mon["level"])
	var base: int = Gen4Mon.exp_for_level(data, species, level)
	mon["exp"] = mini(int(mon["exp"]), Gen4Mon.exp_for_level(data, species, Gen4Mon.MAX_LEVEL))
	var rises: bool = level < Gen4Mon.MAX_LEVEL and int(mon["exp"]) >= Gen4Mon.exp_for_level(data, species, level + 1)
	if _on_field():
		var span: int = Gen4Mon.exp_for_level(data, species, mini(level + 1, Gen4Mon.MAX_LEVEL)) - base
		_emit("exp", {"battler": exp_battler, "from": exp_from, "to": span if rises else int(mon["exp"]) - base, "next": span})
		_sync()
	exp_from = 0
	if not rises:
		_next_exp_slot()
		return
	var old: Array = (mon["stats"] as Array).duplicate()
	mon["level"] = level + 1
	Gen4Mon.adjust_friendship(data, mon, Gen4Mon.Friendship.LEVEL_UP, map_header, random)
	Gen4Mon.refresh_stats(data, mon)
	if _on_field():
		_animation(0, BATTLE_ANIMATION_LEVEL_UP, exp_battler, exp_battler)
		_emit("level_up_flash", {"battler": exp_battler})
		_sync()
		_reload(exp_battler, exp_slot)
	level_up_mons |= 1 << exp_slot
	_refresh_box(exp_battler)
	_say(3, TAG_NICKNAME_NUM, [_exp_tag(), level + 1])
	var stats: Array = mon["stats"]
	_emit("level_up", {
		"battler": exp_battler if _on_field() else -1, "slot": exp_slot, "level": level + 1,
		"old": SUMMARY_ORDER.map(func(stat: int) -> int: return old[stat]), "new": SUMMARY_ORDER.map(func(stat: int) -> int: return stats[stat]),
	})
	_sync()
	learn_queue = Gen4Mon.moves_at_level(data, species, level + 1, int(mon.get("form", 0)))
	exp_step = Step.LEARN


func _learn_next() -> void:
	var mon: Dictionary = _exp_mon()
	if learn_queue.is_empty() or int(learn_queue[0]) in (mon["moves"] as Array): ## A move it knows ends the list, like in the cartridge.
		learn_queue = []
		exp_step = Step.LEVEL
	elif Gen4Mon.add_move(data, mon, int(learn_queue[0])):
		if _on_field():
			_reload(exp_battler, exp_slot)
		_say(4, TAG_NICKNAME_MOVE, [_exp_tag(), learn_queue.pop_front()])
	else:
		exp_step = Step.WANTS


func _ask_forget() -> void:
	match _ask_yes_no(1180, TAG_NONE, []):
		0: exp_step = Step.GIVE_UP
		1:
			_say(1183, TAG_NONE, [])
			exp_step = Step.WHICH


func _forget_for_new() -> void:
	var given: Dictionary = _ask({"kind": "forget_move", "battler": exp_battler, "slot": exp_slot, "move": learn_queue[0]})
	if given.is_empty():
		return
	var place: int = int(given.get("slot", -1))
	if place not in range(4):
		exp_step = Step.GIVE_UP
		return
	var mon: Dictionary = _exp_mon()
	var move: int = learn_queue.pop_front()
	_say(1189, TAG_NONE, [])
	_say(1190, TAG_NICKNAME_MOVE, [_exp_tag(), int(mon["moves"][place])])
	_say(1191, TAG_NONE, [])
	_say(1192, TAG_NICKNAME_MOVE, [_exp_tag(), move])
	mon["pp_ups"][place] = 0
	Gen4Mon.replace_move(data, mon, place, move)
	if _on_field():
		_reload(exp_battler, exp_slot)
	exp_step = Step.LEARN


func _ask_give_up() -> void:
	if reply == null:
		_say(1184, TAG_NONE, [])
	match _ask_yes_no(1185, TAG_MOVE, [learn_queue[0]]):
		0: exp_step = Step.WANTS
		1:
			_say(1188, TAG_NICKNAME_MOVE, [_exp_tag(), learn_queue.pop_front()])
			exp_step = Step.LEARN
