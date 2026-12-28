class_name Gen5BattleMoves
extends Gen5BattleBlows

## A Pokémon uses its move, from the reasons it cannot to what comes of it (`ServerControl_Fight`).

enum { ## Why a move fails (`SV_WAZAFAIL_*`).
	WORKS, NO_PP, ASLEEP, PARALYZED, FROZEN, CONFUSED, FLINCHES, DISTRACTED, IN_LOVE, DISABLED, TAUNTED, TORMENTED, IMPRISONED, HEAL_BLOCKED, FULL_HP,
	KEPT_AWAKE, ENCORED = 0x11, NEEDS_CHARGE, SAID = 0x13, GROUNDED, IGNORES = 0x16, NAPS, SAID_TOO = 0x19, NO_REASON,
}
enum { OBEYS, OB_IGNORES, OB_NAPS, OB_HURTS }

const FAIL_TEXTS: Dictionary = {
	ASLEEP: 0x135, PARALYZED: 0x114, FROZEN: 0x123, FLINCHES: 0x16B, DISTRACTED: 0x16E, IN_LOVE: 0x150, DISABLED: 0x253, NEEDS_CHARGE: 0x1BD,
	TAUNTED: 0x23B, TORMENTED: 0x244, IMPRISONED: 0x24D, HEAL_BLOCKED: 0x37A, FULL_HP: 0x37D, KEPT_AWAKE: 0x1C3, GROUNDED: 0x43E,
}
const FAIL_EFFECTS: Dictionary = {ASLEEP: SLEEP, PARALYZED: PARALYSIS, FROZEN: FREEZE}
const FREE_MOVES: Array[int] = [WORKS, SAID, SAID_TOO]
const WEATHERS: Dictionary = {Move.SUNNY_DAY: SUN, Move.RAIN_DANCE: RAIN, Move.HAIL: HAIL, Move.SANDSTORM: SANDSTORM}
const DAMAGING: Array[int] = [DAMAGE, DAMAGE_INFLICT, DAMAGE_LOWER_STATS, DAMAGE_USER_STATS, DAMAGE_DRAIN]
const PLEDGES: Array[int] = [Move.FIRE_PLEDGE, Move.WATER_PLEDGE, Move.GRASS_PLEDGE]
const PROTECTED: int = 0x20B
const AVOIDED: int = 0xD5
const UNAFFECTED: int = 0xD8
const RECHARGING: int = 0x350
const BADGE_LEVELS: int = 10
const BADGES: int = 8

var obedience: int = OBEYS
var last_move: int = 0 ## Whoever used it.


func obedience_of(mon: Gen5Battler) -> int:
	var badges: int = int(setup.get("badges", BADGES))
	if type > TRAINER or mon.id >= PARTY_SIZE or badges >= BADGES or Gen5Mon.is_owned_by(mon.record, setup):
		return OBEYS
	var limit: int = (badges + 1) * BADGE_LEVELS
	if mon.level <= limit or random.below(mon.level + limit + 1) < limit:
		return OBEYS
	if mon.has(SLEEP):
		return OB_IGNORES
	var rolled: int = random.below(256)
	var gap: int = mon.level - limit
	if rolled < gap and ask(ON_CHECK_SLEEP_PREVENTED, Gen5BattleEvent.of(mon.id), &"fail") == 0:
		return OB_NAPS
	return OB_HURTS if rolled - gap < gap else OB_IGNORES


func use_move(mon: Gen5Battler, act: Action) -> void: ## `ServerControl_Fight`.
	var hidden_before: bool = mon.is_hidden()
	frame.anim_move = 0
	frame.reflected = []
	var forced: int = encored(mon, act.move)
	if forced != 0:
		act.move = forced
		act.place = usual_place(mon, forced)
	var turn_move := Turn.new()
	turn_move.chosen = act.move
	turn_move.used = act.move
	turn_move.place = act.place
	turn_move.slot = mon.slot_of(act.move)
	turn_move.level = act.priority << 16 | act.special << 13 | act.speed
	turn_move.locked = mon.has(MOVE_LOCK)
	turn_move.charging = mon.has(CHARGING)
	add_move(mon, act.move, turn_move.level)
	_tell_apart(ON_MOVE_SEQUENCE_START, Gen5BattleEvent.by(mon.id, NOBODY, act.move))
	_go_through(mon, turn_move)
	_wind_up(mon, turn_move, hidden_before)


class Turn: ## A move from its choice to its end.
	var chosen: int = 0
	var used: int = 0 ## The one it called, or itself.
	var called: int = 0
	var place: int = NOWHERE
	var slot: int = 0
	var level: int = 0
	var locked: bool = false
	var charging: bool = false
	var paid: bool = false
	var worked: bool = false


func _go_through(mon: Gen5Battler, it: Turn) -> void:
	if not can_move(mon, it.chosen, it.locked or it.charging) or not _find_called(mon, it):
		return
	aim(mon, it.place, frame.act, frame.targets)
	var most: int = frame.targets.most
	frame.targets.drop_fainted()
	var live := MonSet.new()
	frame.targets.mons.map(live.add)
	live.aimed = most
	if not it.locked and not it.charging and it.slot != NO_SLOT:
		_pay(mon, it)
	_call(ON_CALL_MOVE, mon, frame.chosen)
	var event: Gen5BattleEvent = _by_move(mon, frame.act)
	frame.act.type = ask(ON_REWRITE_MOVE_TYPE, event, &"type")
	_announce_move(mon, it.used)
	last_move = it.used
	if mon.has(MICLE_BERRY):
		end_condition(mon, MICLE_BERRY)
		mon.set_turn_flag(TURN_SURE)
	if _fails_late(mon, it.used) or _is_put_off(mon, it) or _joins_pledge(mon, it.used, it.place):
		return
	record_move(mon.id, it.used)
	_call(ON_CALLED_MOVE, mon, frame.act)
	if _is_stolen(mon, it.used, live):
		_steal(mon, it.used)
	else:
		it.worked = carry_out(mon, it.used, live)


func _call(moment: int, mon: Gen5Battler, act: Act) -> void:
	_tell_apart(moment, _by_move(mon, act))


func _pay(mon: Gen5Battler, it: Turn) -> void:
	var event := Gen5BattleEvent.by(mon.id, NOBODY, it.chosen)
	event.targets.assign(frame.targets.mons.map(func(target: Gen5Battler) -> int: return target.id))
	event.slot = it.slot
	event.amount = 1
	use_pp(mon, it.slot, ask(ON_CALCULATION_PP_DECREMENT, event, &"amount"))
	it.paid = true


func _find_called(mon: Gen5Battler, it: Turn) -> bool: ## Another move may take its place, as with Metronome.
	var event := Gen5BattleEvent.of(mon.id)
	event.original_position = it.place
	event.position = NOWHERE
	tell(ON_GET_CALLED_MOVE, event)
	if event.fail != 0:
		say_move(mon.id, it.chosen)
		frame.chosen = act_of(it.chosen, mon)
		aim(mon, it.place, frame.chosen, frame.targets)
		_pay(mon, it)
		fail_move(mon, it.chosen, NO_REASON)
		return false
	it.called = event.move
	if it.called == 0:
		frame.chosen = act_of(it.chosen, mon)
		frame.act = act_of(it.chosen, mon)
		return true
	say_move(mon.id, it.chosen)
	put("animation", {"move": it.chosen, "attacker": place_held(mon.id), "defender": it.place, "index": 0})
	add_move(mon, it.called, it.level)
	it.used = it.called
	it.place = event.position
	frame.chosen = act_of(it.chosen, mon)
	frame.act = act_of(it.used, mon)
	frame.act.original = it.chosen
	var why: int = HEAL_BLOCKED if mon.has(HEAL_BLOCK) and has_move_flag(it.used, HEALING) else WORKS
	if why == WORKS and has_field(GRAVITY) and has_move_flag(it.used, GRAVITY_BLOCKS):
		why = GROUNDED
	if why != WORKS:
		fail_move(mon, it.used, why)
		_pay(mon, it)
	return why == WORKS


func _announce_move(mon: Gen5Battler, number: int) -> void:
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	if ask(ON_SET_MOVE_MESSAGE, event) != 0:
		say(event.text)
	else:
		say_move(mon.id, number)


func _wind_up(mon: Gen5Battler, it: Turn, hidden_before: bool) -> void:
	mon.set_turn_flag(TURN_FOUGHT)
	if it.paid or it.locked or it.used == Move.STRUGGLE:
		mon.remember_move(it.place, it.worked, frame.act.type if frame.act != null else 0, it.used, it.chosen)
	elif mon.counters[PROTECT_COUNTER] != 0:
		mon.counters[PROTECT_COUNTER] = 0
	if hidden_before and mon.is_hidden():
		stop_charging(mon)
	if mon.has_turn_flag(TURN_CHARGED):
		show_visible(mon, true)
		let_go(mon, false)
	var event := Gen5BattleEvent.of(mon.id)
	event.move = it.used
	event.flag = int(it.worked)
	_tell_apart(ON_MOVE_SEQUENCE_END, event)
	if it.called != 0:
		remove_move(mon, it.called)
	remove_move(mon, it.chosen)
	_send_back(it.used)


func can_move(mon: Gen5Battler, number: int, free: bool) -> bool: ## `ServerControl_CheckMoveFail`.
	if mon.status() == SLEEP and mon.tick_down(SLEEP):
		wake(mon, SLEEP, true)
	var status: int = mon.status()
	var event := Gen5BattleEvent.of(mon.id)
	event.cause = ASLEEP
	event.move = number
	var why: int = WORKS
	var thaws: bool = false
	if status == SLEEP and ask(ON_CAN_USE_MOVE_ASLEEP, event, &"fail") == 0:
		why = ASLEEP
	else:
		thaws = status == FREEZE and has_move_flag(number, DEFROST)
		if status == FREEZE and not thaws and roll_percent(20):
			wake(mon, FREEZE, true)
		status = mon.status()
		why = FROZEN if status == FREEZE and not thaws else _why_not(mon, number, free, status)
	if why != WORKS:
		fail_move(mon, number, why)
		return false
	if status == SLEEP:
		_say_why(mon, number, ASLEEP)
		_show_ailment(mon, SLEEP)
	elif thaws:
		wake(mon, FREEZE, false)
		say([SET, 0x12F, mon.id, number])
	return true


func _why_not(mon: Gen5Battler, number: int, free: bool, status: int) -> int:
	if obedience == OB_IGNORES:
		return IGNORES
	if obedience == OB_NAPS:
		return NAPS
	var slot: int = mon.slot_of(number)
	if not free and slot != NO_SLOT and mon.pp_of(slot) == 0:
		return NO_PP
	var why: int = _asked_why(ON_CHECK_MOVE_FAIL, mon, number)
	if why == WORKS:
		why = why_forbidden(mon, number)
	if why != WORKS:
		return why
	if _is_confused(mon):
		return CONFUSED
	if status == PARALYSIS and roll_percent(25):
		return PARALYZED
	return IN_LOVE if _is_in_love(mon) else WORKS


func _asked_why(moment: int, mon: Gen5Battler, number: int) -> int:
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	return ask(moment, event, &"cause")


func why_forbidden(mon: Gen5Battler, number: int) -> int:
	if mon.has_turn_flag(TURN_DISTRACTED):
		return DISTRACTED
	if mon.has_turn_flag(TURN_FLINCHED):
		return FLINCHES
	if mon.has(DISABLE) and number != Move.STRUGGLE and number == mon.condition_param(DISABLE):
		return DISABLED
	if mon.has(HEAL_BLOCK) and has_move_flag(number, HEALING):
		return HEAL_BLOCKED
	if has_field(GRAVITY) and has_move_flag(number, GRAVITY_BLOCKS):
		return GROUNDED
	if number == Move.STRUGGLE:
		return WORKS
	if mon.has(ENCORE) and mon.last_used not in [Move.STRUGGLE, number] or mon.has(MOVE_LOCK) and number != mon.last_move:
		return ENCORED
	if mon.has(TAUNT) and move(number).power == 0:
		return TAUNTED
	return IMPRISONED if is_imprisoned(mon, number) else WORKS


func _is_confused(mon: Gen5Battler) -> bool:
	if obedience == OB_HURTS:
		say([STD, 0xBC, mon.id])
		return true
	if not mon.has(CONFUSION):
		return false
	if mon.tick_down(CONFUSION):
		say([SET, 0x15F, mon.id])
		return false
	_show_ailment(mon, CONFUSION)
	say([SET, 0x15C, mon.id])
	return roll_percent(50)


func _is_in_love(mon: Gen5Battler) -> bool:
	if not mon.has(ATTRACT):
		return false
	_show_ailment(mon, ATTRACT)
	say([SET, 0x14D, mon.id, mon.condition_param(ATTRACT)])
	return roll_percent(50)


func _show_ailment(mon: Gen5Battler, condition: int) -> void:
	if is_out(mon.id):
		show_effect(EFFECT_AILMENTS[condition], place_of(mon.id))


func _fails_late(mon: Gen5Battler, number: int) -> bool:
	var why: int = _asked_why(ON_CHECK_MOVE_FAIL_LATE, mon, number) if number != Move.STRUGGLE else WORKS
	if why != WORKS:
		fail_move(mon, number, why)
	return why != WORKS


func fail_move(mon: Gen5Battler, number: int, why: int) -> void: ## `ServerControl_MoveFail`.
	if why == CONFUSED:
		confusion_damage(mon)
		if check_fainted(mon) and is_over():
			return
	else:
		_say_why(mon, number, why)
		if why == NAPS:
			mon.set_condition(SLEEP, usual_condition(SLEEP, mon.id))
			show_status(mon)
		if FAIL_EFFECTS.has(why) or why == NAPS:
			_show_ailment(mon, FAIL_EFFECTS.get(why, SLEEP))
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	event.cause = why
	_tell_apart(ON_MOVE_EXECUTE_FAIL, event)


func _say_why(mon: Gen5Battler, number: int, why: int) -> void:
	match why:
		SAID, SAID_TOO:
			return
		KEPT_AWAKE:
			announce([SET, FAIL_TEXTS[why], mon.id], mon.id)
		IGNORES:
			say([STD, 0xC2, mon.id] if mon.has(SLEEP) else [STD, 0xBC + random.below(4), mon.id])
		NAPS:
			say([STD, 0xC1, mon.id])
		NO_PP:
			say_move(mon.id, number)
			say([STD, 0x52, mon.id])
		_:
			say([SET, FAIL_TEXTS[why], mon.id, number] if FAIL_TEXTS.has(why) else FAILED)


func _is_put_off(mon: Gen5Battler, it: Turn) -> bool: ## `ServerControl_CheckDelayMove`: Future Sight.
	var before: int = open()
	var event := Gen5BattleEvent.by(mon.id, NOBODY)
	event.position = it.place
	var out: bool = ask(ON_CHECK_DELAY_MOVE, event) != 0
	if out:
		it.worked = outcome() == 2
		if it.worked:
			put("animation", {"move": it.used, "attacker": place_held(mon.id), "defender": it.place, "index": 0})
			_tell_apart(ON_DELAY_MOVE_DECIDE, Gen5BattleEvent.by(mon.id, NOBODY))
		else:
			say_failed()
	close(before)
	return out


func _joins_pledge(mon: Gen5Battler, number: int, place: int) -> bool: ## It waits for the ally who is to use another one.
	if number not in PLEDGES or mon.has_turn_flag(TURN_PLEDGED) or not mon.pledge.is_empty():
		return false
	var others: Array[Action] = []
	for other: int in PLEDGES:
		if other != number:
			var from: int = 0
			var act: Action = fighting_with(other)
			while act != null and (not are_allies(mon.id, act.mon.id) or act.mon.is_fainted()):
				from = acts.find(act) + 1
				act = fighting_with(other, from)
			if act != null:
				others.append(act)
	if others.is_empty():
		return false
	others.sort_custom(func(one: Action, other: Action) -> bool: return acts.find(one) < acts.find(other))
	var partner: Gen5Battler = others[0].mon
	mon.set_turn_flag(TURN_PLEDGED)
	partner.pledge = [mon.id, number]
	say([SET, 0x47A, mon.id, partner.id])
	_bring_forward(others[0])
	frame.target_place = place
	return true


func _is_stolen(mon: Gen5Battler, number: int, targets: MonSet) -> bool: ## Snatch.
	var event := Gen5BattleEvent.by(mon.id, NOBODY, number)
	event.targets.assign(targets.mons.map(func(target: Gen5Battler) -> int: return target.id))
	event.mon = NOBODY
	tell(ON_CHECK_MOVE_STEAL, event)
	frame.stolen = [] if event.mon == NOBODY else [event.mon, place_of(event.defender)]
	return event.mon != NOBODY


func _steal(mon: Gen5Battler, number: int) -> void:
	var thief: Gen5Battler = mons[frame.stolen[0]]
	var event := Gen5BattleEvent.by(mon.id, NOBODY, number)
	event.mon = thief.id
	_tell_apart(ON_STEAL_MOVE, event)
	frame.act = act_of(number, thief)
	var targets := MonSet.new()
	aim(thief, frame.stolen[1], frame.act, targets)
	if thief.has(HEAL_BLOCK) and has_move_flag(number, HEALING):
		_say_why(thief, number, HEAL_BLOCKED)
		return
	add_move(thief, number, thief.stat(SPEED))
	carry_out(thief, number, targets)
	remove_move(thief, number)


func send_back(mon: int, whom: int) -> void: ## Magic Coat: once the move is over.
	if frame.reflected.size() < PLACES:
		frame.reflected.append([mon, whom, place_of(whom)])


func _send_back(number: int) -> void: ## `ServerControl_ReflectMoves`.
	for entry: Array in frame.reflected.duplicate():
		var mon: Gen5Battler = mons[entry[0]]
		if not mon.can_battle():
			continue
		var event := Gen5BattleEvent.by(entry[1], NOBODY, number)
		event.mon = mon.id
		_tell_apart(ON_REFLECT_MOVE, event)
		frame.act = act_of(number, mon)
		frame.act.reflected = true
		var targets := MonSet.new()
		aim(mon, entry[2], frame.act, targets)
		pause_moves(mon.id, true)
		add_move(mon, number, mon.stat(SPEED))
		carry_out(mon, number, targets)
		remove_move(mon, number)
		pause_moves(mon.id, false)


func stop_charging(mon: Gen5Battler) -> void: ## `ServerControl_ClearChargeState`.
	if mon.has(CHARGING):
		end_condition(mon, CHARGING)
		mon.set_turn_flag(TURN_CHARGED)
	while mon.is_hidden():
		mon.set_flag(mon.hidden_flag(), false)


func carry_out(mon: Gen5Battler, number: int, targets: MonSet) -> bool: ## `ServerControl_ExecuteMove`.
	if mon.id < PARTY_SIZE and number in [Move.SPLASH, Move.STRUGGLE]:
		tally(Count.SPLASHES if number == Move.SPLASH else Count.STRUGGLES)
	if has_move_flag(number, CHARGE):
		var charged: Array = _charge(mon, targets, number)
		if not charged[0]:
			return charged[1]
	frame.damaged.clear()
	var row: int = reserve()
	_aim_animation(mon, targets)
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	event.targets.assign(targets.mons.map(func(target: Gen5Battler) -> int: return target.id))
	_tell_apart(ON_MOVE_EXECUTE_START, event)
	if event.anim_move != 0:
		frame.anim_move = event.anim_move
	if event.result != 0:
		frame.worked = true
		if event.result == 2:
			show_move(number, row)
			return true
	var out: bool = _pick_out(mon, number, targets) and _do_what_it_does(mon, number, targets)
	if out:
		if frame.worked and not frame.shown:
			show_move(number, row)
		moves_used[-1]["worked"] = true if frame.worked else moves_used[-1]["worked"]
		if frame.worked and not mon.is_fainted() and has_move_flag(number, RECHARGE):
			mon.set_flag(STAYS_RECHARGING)
		out = frame.worked
		_tell_carried_out(ON_MOVE_EXECUTE_EFFECTIVE if out else ON_MOVE_EXECUTE_NO_EFFECT, mon, number)
	elif frame.worked:
		show_move(number, row)
	_tell_carried_out(ON_MOVE_EXECUTE_END, mon, number)
	check_fainted(mon)
	return out


func _aim_animation(mon: Gen5Battler, targets: MonSet) -> void: ## `BattleMoveEffectState_SetTargets`.
	frame.anim_from = place_of(mon.id)
	frame.anim_to = place_of(targets.mons[0].id) if targets.most == 1 and not targets.mons.is_empty() else NOWHERE
	frame.worked = false
	frame.shown = false


func _tell_carried_out(moment: int, mon: Gen5Battler, number: int) -> void:
	var event := Gen5BattleEvent.of(mon.id)
	event.move = number
	_tell_apart(moment, event)


func _pick_out(mon: Gen5Battler, number: int, targets: MonSet) -> bool: ## Whom it does reach.
	_drop_away(mon, number, targets)
	if targets.is_spent():
		if not frame.fail_shown:
			say_failed()
		return false
	frame.worth = {}
	var quality: int = move(number).quality
	if quality != OHKO:
		_drop_hidden(mon, targets, number)
	if quality in DAMAGING or quality == OHKO or ask(ON_CHECK_TYPE_IMMUNITY_ENABLED, Gen5BattleEvent.by(mon.id, NOBODY, number)) != 0:
		_drop_immune(mon, targets)
	_drop_unaffected(mon, targets)
	if quality != OHKO:
		_drop_missed(mon, targets)
	_drop_covered(mon, number, targets)
	if targets.is_spent():
		_tell_carried_out(ON_MOVE_EXECUTE_NO_EFFECT, mon, number)
		return false
	return true


func _drop_away(mon: Gen5Battler, number: int, targets: MonSet) -> void:
	targets.drop_fainted()
	for target: Gen5Battler in targets.mons.duplicate():
		if is_beyond(mon, target, number):
			targets.mons.erase(target)
			_say_avoided(target)
			frame.fail_shown = true
	if targets.most == 1 and not targets.mons.is_empty() and targets.mons[0] == mon and frame.act.target != TO_USER:
		if mon.has_turn_flag(TURN_SHIFTED) or move(number).quality in DAMAGING:
			targets.mons.clear()


func _drop_covered(mon: Gen5Battler, number: int, targets: MonSet) -> void: ## By a substitute, from what does no damage.
	var quality: int = move(number).quality
	if targets.is_spent() or quality in DAMAGING or quality == OHKO or has_move_flag(number, BYPASS_SUBSTITUTE):
		return
	targets.mons = targets.mons.filter(func(target: Gen5Battler) -> bool: return target == mon or target.substitute == 0)
	if targets.is_spent():
		say_failed()


func _say_avoided(target: Gen5Battler) -> void:
	say([SET, AVOIDED, target.id])


func _drop_hidden(mon: Gen5Battler, targets: MonSet, number: int) -> void:
	for target: Gen5Battler in targets.mons.duplicate():
		if not is_sure_between(mon, target) and avoids_hidden(mon, target, number):
			targets.mons.erase(target)
			_say_avoided(target)


func _drop_immune(mon: Gen5Battler, targets: MonSet) -> void:
	for target: Gen5Battler in targets.mons.duplicate():
		var worth: int = effectiveness_of(mon, target, frame.act, true)
		frame.worth[target.id] = worth
		if worth == IMMUNE:
			targets.mons.erase(target)
			count_worth(mon.id, target.id, worth)
			if mon.id < PARTY_SIZE:
				tally(Count.NO_EFFECT)


func _drop_unaffected(mon: Gen5Battler, targets: MonSet) -> void: ## `ServerControl_RemoveNoEffectTargets`.
	for moment: int in [ON_CHECK_NO_EFFECT_1, ON_CHECK_NO_EFFECT_2, ON_CHECK_PROTECT_BREAK, ON_CHECK_NO_EFFECT_3]:
		if moment == ON_CHECK_PROTECT_BREAK and not has_move_flag(frame.act.move, PROTECT):
			continue
		for target: Gen5Battler in targets.mons.duplicate():
			if moment == ON_CHECK_NO_EFFECT_1 and is_sure_between(mon, target):
				continue
			if _is_shielded(mon, target) if moment == ON_CHECK_PROTECT_BREAK else has_no_effect(mon, target, moment):
				targets.mons.erase(target)


func _is_shielded(mon: Gen5Battler, target: Gen5Battler) -> bool:
	if not target.has_turn_flag(TURN_PROTECTED) or ask(ON_CHECK_PROTECT_BREAK, Gen5BattleEvent.by(mon.id, NOBODY)) != 0:
		return false
	say([SET, PROTECTED, target.id])
	return true


func has_no_effect(mon: Gen5Battler, target: Gen5Battler, moment: int) -> bool: ## `ServerControl_CheckNoEffect`.
	var event: Gen5BattleEvent = _by_move(mon, frame.act)
	event.defender = target.id
	event.reflected = int(frame.act.reflected)
	event.effectiveness = frame.worth.get(target.id, NORMAL_DAMAGE)
	var before: int = open()
	tell(moment, event)
	if event.no_effect != 0:
		if not event.text.is_empty():
			say(event.text)
		elif outcome() == 0 and event.flag == 0:
			_say_no_effect(target)
	close(before)
	return event.no_effect != 0


func _drop_missed(mon: Gen5Battler, targets: MonSet) -> void:
	if targets.most == 1 and not targets.mons.is_empty() and targets.mons[0] == mon:
		return
	for target: Gen5Battler in targets.mons.duplicate():
		if ask(ON_SKIP_ACCURACY_CHECK, Gen5BattleEvent.by(mon.id, target.id, frame.act.move)) == 0 and not hits(mon, target, frame.act):
			targets.mons.erase(target)
			_say_avoided(target)


func _charge(mon: Gen5Battler, targets: MonSet, number: int) -> Array: ## `[whether the move goes on, what became of it otherwise]`.
	if not mon.has(CHARGING):
		var first: int = targets.mons[0].id if not targets.mons.is_empty() else NOBODY
		if ask(ON_CHECK_CHARGE_FAIL, Gen5BattleEvent.by(mon.id, first), &"fail") != 0:
			say_failed()
			return [false, false]
		if ask(ON_CHECK_CHARGE_SKIP, Gen5BattleEvent.by(mon.id, NOBODY, number)) == 0:
			if _start_charging(mon, targets, number):
				mon.set_condition(CHARGING, Gen5Condition.turns(2, number))
			return [false, true]
		if not _start_charging(mon, targets, number):
			return [false, false]
		_tell_apart(ON_CHARGE_SKIP_FIXED, Gen5BattleEvent.by(mon.id, NOBODY))
	frame.anim_index = 1
	var event := Gen5BattleEvent.by(mon.id, NOBODY)
	event.targets.assign(targets.mons.map(func(target: Gen5Battler) -> int: return target.id))
	_tell_apart(ON_CHARGE_RELEASE, event)
	mon.set_turn_flag(TURN_CHARGED)
	stop_charging(mon)
	return [event.fail == 0, false]


func _start_charging(mon: Gen5Battler, targets: MonSet, number: int) -> bool:
	var event := Gen5BattleEvent.by(mon.id, NOBODY)
	event.targets.assign(targets.mons.map(func(target: Gen5Battler) -> int: return target.id))
	if event.targets.is_empty():
		event.targets = [NOBODY]
	_tell_apart(ON_CHARGE_START, event)
	if event.fail != 0:
		if event.explained == 0:
			say_failed()
		return false
	put("animation", {
		"move": number, "attacker": place_held(mon.id), "index": 0,
		"defender": frame.target_place if targets.mons.is_empty() else place_of(targets.mons[0].id),
	})
	_tell_apart(ON_CHARGE_START_FIXED, Gen5BattleEvent.by(mon.id, NOBODY))
	if mon.is_hidden():
		show_visible(mon, false)
	if event.flag != 0 and event.targets[0] != NOBODY:
		show_visible(mons[event.targets[0]], false)
	return true


func take_up(mon: int, target: int) -> Array: ## Sky Drop: `[whether it has it, whether something said why not]`.
	var taken: Gen5Battler = mons[target]
	if taken.is_fainted() or taken.substitute != 0 or taken.is_hidden():
		return [false, false]
	if taken.has_turn_flag(TURN_PROTECTED):
		say([SET, PROTECTED, target])
		return [false, true]
	mons[mon].set_flag(STAYS_FLYING)
	taken.set_flag(STAYS_FLYING)
	mons[mon].counters[CARRIED] = target + 1
	add_condition(taken, mon, SKY_DROP, Gen5Condition.with_mon(mon), false)
	return [true, false]


func _do_what_it_does(mon: Gen5Battler, number: int, targets: MonSet) -> bool:
	var quality: int = move(number).quality
	match quality:
		STAT_CHANGE, INFLICT, INFLICT_STAT_CHANGE:
			_change(mon, number, targets, quality)
		OHKO:
			_knock_out(mon, targets)
		FORCE_SWITCH:
			_blow_away(mon, targets)
		HEAL:
			_heal_by_move(number, targets)
		FIELD_MOVE:
			_change_field(mon, number)
		SIDE_MOVE, SPECIAL_MOVE:
			_do_its_own(mon, number, targets)
		_:
			strike(frame.act, mon, targets, frame.worth)
	return true


func _change(mon: Gen5Battler, number: int, targets: MonSet, quality: int) -> void:
	var spec: Gen5MoveSpec = move(number)
	var value: int = made_condition(spec, mon) if quality == INFLICT_STAT_CHANGE else 0
	var worked: bool = false
	for target: Gen5Battler in targets.mons.duplicate():
		if quality != INFLICT:
			worked = change_by_move(number, mon, target, true) or worked
		else:
			value = made_condition(spec, mon)
		if quality != STAT_CHANGE:
			worked = afflict_by_move(mon, target, spec.condition, value, true) or worked
	frame.worked = frame.worked or worked
	if quality == INFLICT and not worked and not frame.fail_shown:
		say_failed()


func _knock_out(mon: Gen5Battler, targets: MonSet) -> void: ## `ServerControl_OHKO`.
	for target: Gen5Battler in targets.mons.duplicate():
		if target.is_fainted():
			continue
		if not is_sure_between(mon, target) and avoids_hidden(mon, target, frame.act.move) or is_beyond(mon, target, frame.act.move):
			_say_avoided(target)
			continue
		if mon.level < target.level or int(frame.worth.get(target.id, NORMAL_DAMAGE)) == IMMUNE:
			say([SET, UNAFFECTED, target.id])
			continue
		var before: int = open()
		if knocks_out(mon, target, frame.act.move):
			_strike_down(mon, target, targets)
		elif outcome() == 0:
			_say_avoided(target)
		close(before)


func _strike_down(mon: Gen5Battler, target: Gen5Battler, targets: MonSet) -> void:
	var blow := Blow.new()
	blow.target = target
	blow.effectiveness = frame.worth.get(target.id, NORMAL_DAMAGE)
	blow.on_substitute = target.substitute != 0
	blow.damage = target.substitute if blow.on_substitute else target.hp
	frame.worked = true
	if blow.on_substitute:
		put("knock_out", {"battler": place_held(target.id), "number": target.id})
		break_substitute(target)
	else:
		blow.hang_on = endures(mon, target, true, target.hp)
		if blow.hang_on != 0:
			blow.damage = target.hp - 1
		var place: int = place_of(mon.id)
		target.lose_hp(blow.damage)
		show_hit([target] as Array[Gen5Battler], _strength(blow.effectiveness), frame.act.move)
		if blow.hang_on != 0:
			hang_on(target, blow.hang_on)
		else:
			put("knock_out", {"battler": place_held(target.id), "number": target.id})
			say([STD, 0x61])
		target.take_hit({"attacker": mon.id, "position": place, "move": frame.act.move, "type": frame.act.type, "damage": blow.damage})
	if blow.on_substitute or blow.hang_on != 0:
		targets.add_damage(target, blow.damage, blow.on_substitute)
	_react(frame.act, mon, blow)
	if blow.on_substitute or blow.hang_on != 0:
		tell_struck(frame.act, mon)
	check_fainted(target)


static func _strength(effectiveness: int) -> int:
	return HARD_HIT if effectiveness > NORMAL_DAMAGE else WEAK_HIT if effectiveness < NORMAL_DAMAGE else 1


func _blow_away(mon: Gen5Battler, targets: MonSet) -> void:
	for target: Gen5Battler in targets.mons.duplicate():
		var driven: Array = drive_away(mon, target, 0)
		if driven[0]:
			frame.worked = true
		elif not driven[1]:
			say_failed()


func _heal_by_move(number: int, targets: MonSet) -> void:
	for target: Gen5Battler in targets.mons.duplicate():
		if not cannot_heal(target):
			if gain_hp(target, healed_by(target, number)):
				frame.worked = true
				say([SET, 0x183, target.id])
		elif target.is_full():
			say([SET, 0x37D, target.id])


func _change_field(mon: Gen5Battler, number: int) -> void:
	var worked: bool = false
	if WEATHERS.has(number):
		worked = weather_from_move(mon, WEATHERS[number])
	else:
		var before: int = open()
		tell(ON_FIELD_EFFECT_MOVE, Gen5BattleEvent.by(mon.id, NOBODY, number))
		worked = outcome() == 2
		close(before)
	if worked:
		frame.worked = true
	else:
		say_failed()


func _do_its_own(mon: Gen5Battler, number: int, targets: MonSet) -> void: ## `ServerControl_UncategorizedMove`.
	if targets.is_spent():
		return
	if number == Move.SKILL_SWAP:
		swap_abilities(mon, targets.mons[0])
		return
	if number == Move.SUBSTITUTE:
		if make_substitute(mon):
			frame.worked = true
			frame.shown = true
		return
	var event := Gen5BattleEvent.by(mon.id, NOBODY, number)
	event.targets.assign(targets.mons.map(func(target: Gen5Battler) -> int: return target.id))
	event.flag = 1
	var before: int = open()
	tell(ON_UNCATEGORIZED_MOVE if targets.most != 0 else ON_UNCATEGORIZED_MOVE_NO_TARGET, event)
	if outcome() == 2:
		frame.worked = true
	elif event.flag != 0 and not frame.fail_shown:
		say_failed()
	close(before)


func strike_later(by: int, target: int, number: int) -> bool: ## `BattleHandler_DelayMoveDamage`: Future Sight lands.
	var mon: Gen5Battler = mons[by]
	var outer: Frame = frame
	frame = Frame.new()
	frame.act = act_of(number, mon)
	var targets := MonSet.new()
	if not mons[target].is_fainted():
		targets.add(mons[target])
	targets.aimed = 1
	var worked: bool = not targets.is_spent()
	if not worked:
		say_failed()
	else:
		_drop_hidden(mon, targets, number)
		_drop_immune(mon, targets)
		_drop_unaffected(mon, targets)
		_drop_missed(mon, targets)
		worked = not targets.is_spent()
	if worked:
		_aim_animation(mon, targets)
		frame.anim_index = 1
		strike(frame.act, mon, targets, frame.worth, true)
		worked = frame.worked
	frame = outer
	return done(worked)


func say_must_rest(mon: Gen5Battler) -> void:
	say([SET, RECHARGING, mon.id])
