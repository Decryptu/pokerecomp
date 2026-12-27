class_name Gen5BattleBlows
extends Gen5BattleSwitch

## What a damaging move does to each Pokémon it reaches, blow by blow (`ServerControl_DamageMove`).

const SPREAD: int = 0xC00
const EFFECT_MULTI_HIT: int = 0x27E ## In the stead of the scene.
const EFFECT_MULTI_HIT_END: int = 0x291
const SUPER_TEXTS: Array[int] = [0, 6, 9, 0xC] ## By how many it names.
const WEAK_TEXTS: Array[int] = [0, 0xF, 0x12, 0x15]
const HARD_HIT: int = 2
const WEAK_HIT: int = 3
const THROUGH: int = 0x317 ## A substitute took it.
const EVERY_STAT: int = 8 ## Ancient Power's, nothing until its rule makes it [constant ALL_STAGES].
const BY_RULE: int = 0xFFFF ## A condition the move's rule decides.


class Blow:
	var target: Gen5Battler
	var damage: int = 0
	var effectiveness: int = NORMAL_DAMAGE
	var critical: bool = false
	var hang_on: int = 0
	var on_substitute: bool = false


func strike(act: Act, mon: Gen5Battler, targets: MonSet, worth: Dictionary, delayed: bool = false) -> void:
	_tell_apart(ON_DAMAGE_PROCESS_START, _by_move(mon, act))
	var damaged: MonSet = frame.damaged
	damaged.clear()
	frame.hits_done = 0
	frame.hit_effectiveness = NORMAL_DAMAGE
	var count: Array = hit_count(mon, act.move)
	frame.many = not count.is_empty()
	_heal_instead(mon, act, targets)
	var damage: int = 0
	var row: int = -1
	if not targets.mons.is_empty():
		if frame.many and targets.most == 1:
			damage = _strike_often(act, mon, targets, worth, count)
		else:
			var totals: Array[int] = [0]
			row = _strike_all(act, mon, targets, worth, totals)
			damage = totals[0]
		_recoil(mon, act.move, damage)
	_after_blows(act, mon, damaged, delayed)
	if row >= 0:
		if not frame.worked:
			frame.worked = true
			frame.shown = true
		show_move(act.move, row)


func _by_move(mon: Gen5Battler, act: Act) -> Gen5BattleEvent:
	var out := Gen5BattleEvent.by(mon.id, NOBODY, act.move)
	out.type = act.type
	return out


func show_move(number: int, at: int) -> void: ## `ServerControl_PutMoveAnimation`.
	fill(at, "animation", {
		"move": frame.anim_move if frame.anim_move != 0 else number, "attacker": frame.anim_from, "defender": frame.anim_to, "index": frame.anim_index,
	})
	frame.anim_index = 0
	frame.shown = true


func _heal_instead(mon: Gen5Battler, act: Act, targets: MonSet) -> void:
	for target: Gen5Battler in targets.mons.duplicate():
		var event := Gen5BattleEvent.by(mon.id, target.id)
		event.type = act.type
		if ask(ON_CHECK_DAMAGE_TO_RECOVER, event) != 0:
			frame.worked = true
			_tell_apart(ON_APPLY_DAMAGE_TO_RECOVER, Gen5BattleEvent.by(mon.id, target.id))
			targets.mons.erase(target)


func _strike_all(act: Act, mon: Gen5Battler, targets: MonSet, worth: Dictionary, totals: Array[int]) -> int: ## Where its animation goes.
	var spread: int = X1 if targets.most == 1 else SPREAD
	var many: bool = targets.mons.size() > 1
	var groups: Array = [[], []]
	for target: Gen5Battler in targets.mons:
		(groups[int(not are_allies(mon.id, target.id))] as Array).append(target)
	var blows: Array = groups.map(func(group: Array) -> Array: return _blows(act, mon, group, worth, spread))
	var row: int = reserve()
	for group: Array in blows:
		var taken: int = _land(act, mon, group, many)
		totals[0] += taken
		if taken != 0 and mon.id < PARTY_SIZE and group == blows[0]:
			tally(Count.ALLIES_HIT)
	return row


func _strike_often(act: Act, mon: Gen5Battler, targets: MonSet, worth: Dictionary, count: Array) -> int:
	var target: Gen5Battler = targets.mons[0]
	var out: int = 0
	var landed: int = 0
	struck = target.id
	for hit: int in count[0]:
		var asleep: bool = mon.status() == SLEEP
		frame.worked = true
		frame.shown = true
		put("animation", {"move": act.move, "attacker": frame.anim_from, "defender": frame.anim_to, "index": 0, "hit": hit, "hits": count[0]})
		out += _land(act, mon, _blows(act, mon, [target], worth, X1), false)
		landed += 1
		if target.is_fainted() or mon.is_fainted():
			break
		item_reaction(target, REACT_HP)
		if mon.status() == SLEEP and not asleep or count[1] and not hits(mon, target, act):
			break
	if landed != 0:
		_say_strength(frame.hit_effectiveness)
		say([STD, 0x20, landed])
	if target.is_fainted():
		say([SET, 0, target.id])
	put("hits_over", {"battler": frame.anim_from, "hits": landed})
	struck = NOBODY
	return out


func _blows(act: Act, mon: Gen5Battler, targets: Array, worth: Dictionary, spread: int) -> Array: ## `ServerControl_CalculationDamageList`.
	return targets.map(func(target: Gen5Battler) -> Blow:
		var out := Blow.new()
		out.target = target
		out.critical = is_critical(mon, target, act.move)
		out.effectiveness = worth.get(target.id, NORMAL_DAMAGE)
		var damage: Array = damage_of(mon, target, act, out.effectiveness, spread, out.critical)
		out.damage = damage[0]
		if damage[1]:
			out.critical = false
			out.effectiveness = NORMAL_DAMAGE
		out.on_substitute = target.substitute != 0
		if not out.on_substitute:
			out.damage = mini(out.damage, target.hp)
			out.hang_on = endures(mon, target, true, out.damage)
			if out.hang_on != 0:
				out.damage = target.hp - 1
		count_worth(mon.id, target.id, out.effectiveness)
		return out)


func count_worth(mon: int, target: int, worth: int) -> void:
	if are_allies(mon, target) or worth == NORMAL_DAMAGE or mon / PARTY_SIZE != 0 and target / PARTY_SIZE != 0:
		return
	if mon < PARTY_SIZE and worth > NORMAL_DAMAGE:
		tally(Count.STRONG_BLOWS)
	worths[(0 if mon / PARTY_SIZE == 0 else 3) + (0 if worth == IMMUNE else 1 if worth > NORMAL_DAMAGE else 2)] += 1


func _land(act: Act, mon: Gen5Battler, blows: Array, many: bool) -> int: ## `ServerControl_DamageList`: how much it took in all.
	if blows.is_empty():
		return 0
	var total: int = blows.reduce(func(sum: int, blow: Blow) -> int: return sum + blow.damage, 0)
	for blow: Blow in blows:
		if blow.on_substitute and blow.target.substitute != 0:
			var taken: int = _hit_substitute(act, mon, blow)
			frame.damaged.add_damage(blow.target, taken, true)
			total -= blow.damage - taken
	if frame.hits_done == 0:
		for blow: Blow in blows:
			var event: Gen5BattleEvent = _by_move(mon, act)
			event.defender = blow.target.id
			_tell_apart(ON_DAMAGE_DETERMINE, event)
	frame.hits_done += 1
	var hit: Array = blows.filter(func(blow: Blow) -> bool: return not blow.on_substitute)
	if not hit.is_empty():
		_hit(act, mon, hit, many)
	var event: Gen5BattleEvent = _by_move(mon, act)
	event.damage = total
	_tell_apart(ON_AFTER_DAMAGE, event)
	return total


func _hit(act: Act, mon: Gen5Battler, blows: Array, many: bool) -> void:
	var event := Gen5BattleEvent.by(mon.id, NOBODY)
	event.targets.assign(blows.map(func(blow: Blow) -> int: return blow.target.id))
	_tell_apart(ON_BEFORE_DAMAGE_DISPLAY, event)
	_show_hit(act, blows, many)
	var place: int = place_of(mon.id)
	for blow: Blow in blows:
		frame.damaged.add_damage(blow.target, blow.damage, false)
		blow.target.take_hit({"attacker": mon.id, "position": place, "move": act.move, "type": act.type, "damage": blow.damage})
		blow.target.set_turn_flag(TURN_HURT)
	for blow: Blow in blows:
		if blow.hang_on != 0:
			hang_on(blow.target, blow.hang_on)
	for blow: Blow in blows:
		flinch_at(blow.target, flinch_chance(mon, act.move))
		_drain_blow(act, mon, blow)
		_side_effect(act, mon, blow)
		_react(act, mon, blow)
	for blow: Blow in blows:
		check_fainted(blow.target)
	check_fainted(mon)


func _show_hit(act: Act, blows: Array, many: bool) -> void:
	var targets: Array[Gen5Battler] = []
	for blow: Blow in blows:
		targets.append(blow.target)
		blow.target.lose_hp(blow.damage)
	var strong: Array = blows.filter(func(blow: Blow) -> bool: return blow.effectiveness > NORMAL_DAMAGE)
	var weak: Array = blows.filter(func(blow: Blow) -> bool: return blow.effectiveness < NORMAL_DAMAGE)
	show_hit(targets, HARD_HIT if not strong.is_empty() else WEAK_HIT if not weak.is_empty() else 1, act.move)
	if frame.many:
		if frame.hit_effectiveness == NORMAL_DAMAGE:
			frame.hit_effectiveness = (blows[0] as Blow).effectiveness
	else:
		_say_effectiveness(strong, weak, many)
	_say_critical(blows, many)


func _say_effectiveness(strong: Array, weak: Array, many: bool) -> void:
	if not many:
		_say_strength(DOUBLE if not strong.is_empty() else HALF if not weak.is_empty() else NORMAL_DAMAGE)
		return
	for pair: Array in [[strong, SUPER_TEXTS], [weak, WEAK_TEXTS]]:
		if not (pair[0] as Array).is_empty():
			var named: Array = (pair[0] as Array).map(func(blow: Blow) -> int: return blow.target.id)
			if named.size() < (pair[1] as Array).size():
				say([SET, pair[1][named.size()]] + named)


func _say_strength(effectiveness: int) -> void:
	if effectiveness != NORMAL_DAMAGE:
		say([STD, 0x4E if effectiveness > NORMAL_DAMAGE else 0x4F])


func _say_critical(blows: Array, many: bool) -> void:
	for blow: Blow in blows:
		if blow.critical:
			say([SET, 0x180, blow.target.id] if many else [STD, 0x51])


func _hit_substitute(act: Act, mon: Gen5Battler, blow: Blow) -> int:
	put("substitute_hit", {
		"battler": place_held(blow.target.id), "number": blow.target.id, "move": act.move,
		"strength": HARD_HIT if blow.effectiveness > NORMAL_DAMAGE else WEAK_HIT if blow.effectiveness < NORMAL_DAMAGE else 1,
	})
	say([SET, THROUGH, blow.target.id])
	_say_strength(blow.effectiveness)
	_say_critical([blow], false)
	var taken: int = blow.target.hurt_substitute(blow.damage)
	if blow.target.substitute == 0:
		break_substitute(blow.target)
	var through := Blow.new()
	through.target = blow.target
	through.damage = taken
	through.effectiveness = blow.effectiveness
	through.critical = blow.critical
	through.on_substitute = true
	_drain_blow(act, mon, through)
	_side_effect(act, mon, through)
	_react(act, mon, through)
	return taken


func _drain_blow(act: Act, mon: Gen5Battler, blow: Blow) -> void:
	var spec: Gen5MoveSpec = move(act.move)
	if spec.quality == DAMAGE_DRAIN and _drain(mon, blow.target.id, percent(blow.damage, spec.drain)):
		say([SET, 0x383, blow.target.id])


func _side_effect(act: Act, mon: Gen5Battler, blow: Blow) -> void: ## `ServerControl_DamageAdditionalEffect`.
	match move(act.move).quality:
		DAMAGE_USER_STATS:
			_maybe_change_stats(act, mon, mon)
		DAMAGE_LOWER_STATS:
			if not blow.on_substitute:
				_maybe_change_stats(act, mon, blow.target)
		DAMAGE_INFLICT:
			if not blow.on_substitute:
				_maybe_afflict(act.move, mon, blow.target)


func _maybe_change_stats(act: Act, mon: Gen5Battler, target: Gen5Battler) -> void:
	if target.is_fainted():
		return
	var event := Gen5BattleEvent.by(mon.id, target.id, act.move)
	event.chance = move(act.move).change_chance
	tell(ON_STAT_CHANGE_CHANCE, event)
	if event.fail == 0 and random.below(100) < event.chance:
		change_by_move(act.move, mon, target, false)


func change_by_move(number: int, mon: Gen5Battler, target: Gen5Battler, shows: bool) -> bool: ## `ServerControl_ApplyMoveStatChanges`.
	var out: bool = false
	var options: Dictionary = {"serial": next_serial(), "shows": shows}
	for change: Array in move(number).changes:
		var event := Gen5BattleEvent.by(mon.id, target.id)
		event.stat = change[0]
		event.amount = change[1]
		event.ratio = 1
		tell(ON_MOVE_STAT_CHANGE_VALUE, event)
		if event.stat in [0, EVERY_STAT]:
			continue
		var amount: int = event.amount * maxi(1, event.ratio)
		var changed: bool = false
		for stat: int in range(ATTACK_STAGE, ACCURACY_STAGE) if event.stat == ALL_STAGES else [event.stat]:
			changed = shift_stat(mon.id, target, stat, amount, mon.id, options) or changed
		if changed:
			var applied := Gen5BattleEvent.by(target.id, NOBODY, number)
			applied.stat = event.stat
			applied.amount = amount
			_tell_apart(ON_MOVE_STAT_CHANGE_APPLIED, applied)
			out = true
	return out


func _maybe_afflict(number: int, mon: Gen5Battler, target: Gen5Battler) -> void:
	var spec: Gen5MoveSpec = move(number)
	var event := Gen5BattleEvent.by(mon.id, target.id, number)
	event.param = made_condition(spec, mon)
	event.condition = spec.condition
	event.chance = spec.chance
	tell(ON_CHECK_MOVE_ADD_CONDITION, event)
	if event.fail != 0 or event.condition in [HEALTHY, BY_RULE] or random.below(100) >= event.chance or target.is_fainted():
		return
	afflict_by_move(mon, target, event.condition, event.param, false)


func afflict_by_move(mon: Gen5Battler, target: Gen5Battler, condition: int, value: int, shows: bool) -> bool: ## `ServerControl_MoveConditionCore`.
	var event := Gen5BattleEvent.by(mon.id, target.id)
	if condition == BY_RULE:
		event.condition = HEALTHY
		tell(ON_DECIDE_SPECIAL_MOVE_CONDITION, event)
		condition = event.condition
		if condition in [HEALTHY, BY_RULE]:
			return false
	else:
		event.condition = condition
		tell(ON_ADD_MOVE_CONDITION_STRING, event)
	var text: Array = event.text
	event = Gen5BattleEvent.by(mon.id, target.id)
	event.condition = condition
	event.param = value
	value = ask(ON_MOVE_CONDITION_CONTINUE, event, &"param")
	if is_kept_from(target, mon.id, condition, 0, shows):
		return false
	add_condition(target, mon.id, condition, value, text.is_empty())
	say(text)
	return true


func _react(act: Act, mon: Gen5Battler, blow: Blow) -> void: ## `ServerControl_DamageReaction`.
	var event := Gen5BattleEvent.by(mon.id, blow.target.id, act.move)
	event.original_move = act.original
	event.effectiveness = blow.effectiveness
	event.type = act.type
	event.category = act.category
	event.damage = blow.damage
	event.critical = int(blow.critical)
	event.substitute = int(blow.on_substitute)
	var before: int = open()
	for moment: int in [ON_DAMAGE_REACTION_PRE, ON_DAMAGE_REACTION, ON_DAMAGE_REACTION_POST]:
		tell(moment, event)
	close(before)


func _recoil(mon: Gen5Battler, number: int, damage: int) -> void:
	if mon.is_fainted():
		return
	var lost: Array = recoil_of(mon, number, damage)
	if lost[0] != 0 and (lost[1] or can_be_hurt(mon, lost[0])):
		lose_hp(mon, lost[0], [SET, 0x17A, mon.id])


func _after_blows(act: Act, mon: Gen5Battler, damaged: MonSet, delayed: bool) -> void: ## `ServerControl_DamageProcessEnd`.
	if act.type == Type.FIRE:
		for target: Gen5Battler in damaged.mons:
			if target.status() == FREEZE and target.substitute == 0:
				wake(target, FREEZE, true)
	var before: int = open()
	for step: Array in [[ON_DAMAGE_END_3, false], [ON_DAMAGE_END_2, true], [ON_DAMAGE_END_4, false]]:
		_tell_damaged(act, mon, damaged, delayed, step[0], step[1])
	for target: Gen5Battler in damaged.mons.duplicate():
		item_reaction(target, REACT_HP)
	for step: Array in [[ON_DAMAGE_END_5, false], [ON_DAMAGE_END_6, true]]:
		_tell_damaged(act, mon, damaged, delayed, step[0], step[1])
	tell_struck(act, mon, delayed)
	close(before)


func tell_struck(act: Act, mon: Gen5Battler, delayed: bool = false) -> void:
	var event := Gen5BattleEvent.by(mon.id, NOBODY, act.move)
	event.delayed = int(delayed)
	tell(ON_DAMAGE_PROCESS_END, event)


func _tell_damaged(act: Act, mon: Gen5Battler, damaged: MonSet, delayed: bool, moment: int, in_the_flesh: bool) -> void:
	var event: Gen5BattleEvent = _by_move(mon, act)
	event.delayed = int(delayed)
	var from: Dictionary = damaged.hurt if in_the_flesh else damaged.lost
	for target: Gen5Battler in damaged.mons:
		if from.has(target.id):
			event.targets.append(target.id)
			event.damage += int(from[target.id])
	if event.targets.is_empty():
		return
	tell(ON_DAMAGE_END_1, event)
	if event.skip == 0:
		tell(moment, event)
