class_name Gen5BattleChanges
extends Gen5BattleMath

## What happens to a Pokémon in battle: its HP, ailments and stats, its fainting. The methods that end with
## [method done] are the orders a rule can give (`BattleHandler_*`); they say what became of them, and so
## does [method outcome] once several were given.

const USED: int = 1 ## The lowest bits of [member state]; an item's number is above them.
const WORKED: int = 2
const WENT_WELL: int = 4
const ITEM_BITS: int = 3
const AT_ONCE: int = 100 ## A flinch nobody rolls for.
const REACT_ANY: int = 0 ## Why a held item is looked at: at all, HP gone down, PP, an ailment.
const REACT_HP: int = 1
const REACT_PP: int = 2
const REACT_AILMENT: int = 3
const AILMENTS: int = 6 ## The first condition that is not one.
const ANY_OR_CONFUSION: int = 0x25 ## What [method cure] can be asked for, after [constant ANY_STATUS].
const MENTAL: int = 0x26
const OVER: int = 2 ## An ailment that takes the place of another, itself included.
const PROTECT_COUNTER: int = 3 ## The counter of what protects in a row.
const CARRIED: int = 4 ## The counter that says whom Sky Drop has taken up, plus one.
const EFFECT_AILMENTS: Dictionary = {
	POISON: 0x257, BURN: 0x258, PARALYSIS: 0x25A, FREEZE: 0x259, SLEEP: 0x256, CONFUSION: 0x25B, ATTRACT: 0x25C, CURSE: 0x273, NIGHTMARE: 0x274,
}
const EFFECT_HEAL: int = 0x263
const ADDED_TEXTS: Dictionary = {
	BURN: 0xFF, PARALYSIS: 0x111, FREEZE: 0x120, SLEEP: 0x132, CONFUSION: 0x159, ATTRACT: 0x147, NIGHTMARE: 0x141, TAUNT: 0x238, TORMENT: 0x241,
	YAWN: 0x29B, LEECH_SEED: 0x25F, FORESIGHT: 0x171, INGRAIN: 0x2E0, EMBARGO: 0x2D7, DISABLE: 0x250, HEAL_BLOCK: 0x371, POISON: 0xEA,
}
const BADLY_POISONED: int = 0xED
const ALREADY_TEXTS: Dictionary = {POISON: 0xF9, BURN: 0x10B, PARALYSIS: 0x11A, SLEEP: 0x13B, FREEZE: 0x129, CONFUSION: 0x162, HEAL_BLOCK: 0x18}
const HURT_TEXTS: Dictionary = {POISON: 0xF3, BURN: 0x105, NIGHTMARE: 0x144, CURSE: 0x42F}
const FAILED: Array = [STD, 0x47]
const NO_EFFECT: int = 0xD2
const ENDURED: int = 1

enum { CAN_ADD, ALREADY, IMMUNE_TYPE, KEPT_AWAY } ## Of [method _cannot_add].


class Frame: ## What one action works on; one that cuts in has its own (`BattleFlowWorkFrame`).
	var targets := MonSet.new()
	var damaged := MonSet.new()
	var act: Act
	var worth: Dictionary = {} ## How effective it is on each.
	var chosen: Act ## As it was before another move took over.
	var anim_move: int = 0 ## Shown in the move's stead.
	var anim_from: int = NOWHERE
	var anim_to: int = NOWHERE
	var anim_index: int = 0
	var worked: bool = false ## Something came of the move.
	var shown: bool = false
	var target_place: int = NOWHERE
	var once: bool = false
	var fail_shown: bool = false
	var stolen: Array = [] ## Whoever took the move over, `[thief, its place]`.
	var reflected: Array = [] ## Whoever sends it back, `[mon, whom, place]`.
	var hits_done: int = 0
	var hit_effectiveness: int = NORMAL_DAMAGE
	var many: bool = false ## It strikes several times.


var state: int = 0
var frame := Frame.new()
var serial: int = 0
var paid: int = 0 ## How many of this turn's fainted have given their experience.
var struck: int = NOBODY ## Whom a move is striking several times.
var block_shown: bool = false ## Heal Block spoke up.

var _down: Dictionary = {} ## Who is known to have fainted.


func open(with_item: int = 0) -> int: ## Orders from here on answer for themselves, until [method close].
	var before: int = state
	state = with_item << ITEM_BITS
	return before


func close(before: int) -> void:
	state = before


func done(worked: bool) -> bool:
	state = state & ~WENT_WELL | USED | (WENT_WELL | WORKED if worked else 0)
	return worked


func went_well() -> bool: ## The last order did what it said, or there was none.
	return state & USED == 0 or state & WENT_WELL != 0


func outcome() -> int: ## 0 for no order, 1 when none worked, 2 otherwise.
	return 0 if state & USED == 0 else 2 if state & WORKED != 0 else 1


func _item_used() -> int:
	return state >> ITEM_BITS


func announce(text: Array, popup: int = NOBODY) -> bool: ## Says something, its ability shown for the time of it.
	_pop(popup, true)
	say(text)
	_pop(popup, false)
	return done(true)


func _pop(mon: int, on: bool) -> void:
	if mon != NOBODY:
		show_ability(mons[mon], on)


func pop(mon: int, on: bool) -> bool:
	if on and not is_out(mon):
		return done(false)
	_pop(mon, on)
	return done(true)


func flag_turn(mon: int, flag: int, on: bool = true) -> bool:
	if mons[mon].is_fainted():
		return done(false)
	mons[mon].set_turn_flag(flag, on)
	return done(true)


func flag_stay(mon: int, flag: int, on: bool = true) -> bool:
	if mons[mon].is_fainted():
		return done(false)
	mons[mon].set_flag(flag, on)
	return done(true)


func set_counter(mon: int, counter: int, value: int) -> bool:
	mons[mon].counters[counter] = value
	return done(true)


func say_failed() -> void:
	say(FAILED)


func _say_no_effect(target: Gen5Battler) -> void:
	say([SET, NO_EFFECT, target.id])


func _float_over(target: Gen5Battler) -> void:
	var before: int = open()
	tell(ON_FLOATING_IMMUNE, Gen5BattleEvent.of(target.id))
	if outcome() != 2:
		_say_no_effect(target)
	close(before)


func item_reaction(mon: Gen5Battler, reaction: int) -> void: ## Lets what it holds answer what has just happened.
	if mon.item == 0:
		return
	var event := Gen5BattleEvent.of(mon.id)
	event.reaction = reaction
	var before: int = open()
	tell(ON_CHECK_ITEM_REACTION, event)
	close(before)


func check_item(mon: int, reaction: int) -> bool:
	item_reaction(mons[mon], reaction)
	return done(true)


func can_be_hurt(mon: Gen5Battler, amount: int) -> bool: ## By anything but a blow.
	var event := Gen5BattleEvent.by(NOBODY, mon.id)
	event.damage = amount
	event.flag = 1
	return ask(ON_CHECK_SIMPLE_DAMAGE_ENABLED, event) != 0


func lose_hp(mon: Gen5Battler, amount: int, text: Array = []) -> void: ## `ServerControl_SimpleDamageCore`.
	if amount == 0:
		return
	mon.lose_hp(amount)
	show_hp(mon)
	mon.set_turn_flag(TURN_HURT)
	say(text)
	item_reaction(mon, REACT_HP)
	check_fainted(mon)


## Takes HP other than by a blow. [param effect] is `[animation, from, to]`; with [param only_in_sight] nothing
## happens to one out of reach.
func hurt(mon: int, amount: int, text: Array = [], popup: int = NOBODY, effect: Array = [], only_in_sight: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	if not is_out(mon) or target.is_fainted() or only_in_sight and target.is_hidden() or not can_be_hurt(target, amount):
		return done(false)
	_pop(popup, true)
	if not effect.is_empty():
		show_effect(effect[0], effect[1], effect[2])
	lose_hp(target, amount, text)
	_pop(popup, false)
	return done(true)


func change_hp(changes: Dictionary, shown: bool = true, reacts: bool = true) -> bool: ## A number to its points, for Pain Split and what a move costs.
	var out: bool = false
	for number: int in changes:
		var mon: Gen5Battler = mons[number]
		if not is_out(number) or mon.is_fainted():
			continue
		if changes[number] > 0:
			mon.gain_hp(changes[number])
		else:
			mon.lose_hp(-changes[number])
		if shown:
			show_hp(mon)
		if reacts:
			item_reaction(mon, REACT_HP)
		out = true
	return done(out)


static func cannot_heal(mon: Gen5Battler) -> bool:
	return not mon.can_battle() or mon.is_full()


func _is_blocked(mon: Gen5Battler, shows: bool) -> bool:
	if not mon.has(HEAL_BLOCK):
		return false
	if shows:
		say([SET, 0x377, mon.id])
		block_shown = true
	return true


func gain_hp(mon: Gen5Battler, amount: int, shows: bool = true) -> bool:
	if _is_blocked(mon, shows):
		return false
	_gain_hp(mon, amount)
	return true


func _gain_hp(mon: Gen5Battler, amount: int) -> void:
	if is_out(mon.id):
		show_effect(EFFECT_HEAL, place_of(mon.id))
	mon.gain_hp(amount)
	show_hp(mon)


func heal(mon: int, amount: int, text: Array = [], popup: int = NOBODY, by_force: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	if cannot_heal(target):
		return done(false)
	var used: int = _item_used()
	_pop(popup, true)
	var out: bool = by_force or not _is_blocked(target, true)
	if out:
		_gain_hp(target, amount)
		say(text if not text.is_empty() else [SET, 0x38C, mon, used] if used != 0 else [])
	_pop(popup, false)
	return done(out)


func _drain(mon: Gen5Battler, source: int, amount: int) -> bool:
	var before: int = open()
	var points: int = drained(mon, source, amount)
	var out: bool = points != 0 and not cannot_heal(mon) and gain_hp(mon, points)
	close(before)
	return out


func drain(mon: int, source: int, amount: int, text: Array = []) -> bool:
	if not is_out(mon) or mons[mon].is_fainted() or not _drain(mons[mon], source, amount):
		return done(false)
	say(text)
	return done(true)


func restore_pp(mon: int, slot: int, amount: int, text: Array = [], for_now: bool = false, even_down: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	var held: Gen5Battler.Slot = target.slots[slot] if for_now else target.known[slot]
	if not target.can_battle() and not even_down or held.pp >= held.most:
		return done(false)
	target.change_pp(slot, amount, not for_now)
	say(text)
	return done(true)


func use_pp(mon: Gen5Battler, slot: int, amount: int) -> bool:
	amount = mini(amount, mon.pp_of(slot))
	if amount == 0:
		return false
	mon.change_pp(slot, -amount)
	mon.use_slot(slot)
	return true


func cured_text(condition: int, value: int, mon: int, item_used: int) -> Array:
	if not lists.cure_texts.has(condition):
		return []
	var texts: Array = lists.cure_texts[condition]
	var out: Array = [SET, texts[1] if item_used != 0 and texts[1] >= 0 else texts[0], mon]
	if item_used != 0:
		out.append(item_used)
	if condition == BIND:
		out.append(Gen5Condition.param_of(value))
	elif condition == LEECH_SEED:
		out.append(Move.LEECH_SEED)
	return out


func end_condition(mon: Gen5Battler, condition: int) -> void: ## Without a word.
	if condition == HEALTHY:
		return
	mon.cure(condition)
	if condition < AILMENTS:
		show_status(mon)


func wake(mon: Gen5Battler, was: int, says: bool) -> void: ## `ServerControl_CureStatus`.
	mon.cure_status()
	show_status(mon)
	if says:
		say([SET, {SLEEP: 0x138, FREEZE: 0x126}.get(was, 0x156), mon.id])


func _asked_for(mon: Gen5Battler, condition: int) -> Array[int]: ## What of [param condition] it has.
	var out: Array[int] = []
	var wanted: Array = [condition]
	match condition:
		ANY_STATUS:
			wanted = [mon.status()]
		ANY_OR_CONFUSION:
			wanted = [mon.status(), CONFUSION]
		MENTAL:
			wanted = lists.of(&"mental_herb")
	for index: int in wanted:
		if index != HEALTHY and mon.has(index):
			out.append(index)
	return out


func suffers(mon: Gen5Battler, condition: int) -> bool: ## Whether [method cure] would find something.
	return not _asked_for(mon, condition).is_empty()


## Ends [param condition] for each of [param whom]; without a [param text], with the words of each condition.
func cure(whom: Array, condition: int, popup: int = NOBODY, text: Array = []) -> bool:
	var out: bool = false
	var used: int = _item_used()
	_pop(popup, true)
	for number: int in whom:
		var mon: Gen5Battler = mons[number]
		if not mon.can_battle():
			continue
		for index: int in _asked_for(mon, condition):
			out = true
			var was: int = mon.conditions[index]
			end_condition(mon, index)
			say(text if not text.is_empty() else cured_text(index, was, number, used))
			if index == EMBARGO:
				item_reaction(mon, REACT_ANY)
	_pop(popup, false)
	return done(out)


func _cannot_add(mon: Gen5Battler, condition: int, over: int) -> int:
	if mon.has(condition) and over != OVER:
		return ALREADY
	if condition < AILMENTS and mon.status() != 0 and over == 0 or condition == FREEZE and weather_now() == SUN:
		return KEPT_AWAY
	var immune: Array = {
		POISON: [Type.STEEL, Type.POISON], BURN: [Type.FIRE], FREEZE: [Type.ICE], LEECH_SEED: [Type.GRASS],
	}.get(condition, [])
	if immune.any(mon.is_type):
		return IMMUNE_TYPE
	if condition == YAWN and mon.status() != 0 or condition == GASTRO_ACID and mon.ability == Ability.MULTITYPE:
		return KEPT_AWAY
	return CAN_ADD


func _say_cannot_add(mon: Gen5Battler, why: int, condition: int) -> void:
	if why == ALREADY and condition == PERISH_SONG:
		return
	if why == IMMUNE_TYPE:
		_say_no_effect(mon)
	elif why == ALREADY and ALREADY_TEXTS.has(condition):
		say([SET, ALREADY_TEXTS[condition], mon.id])
	else:
		say_failed()
	frame.fail_shown = true


func is_kept_from(mon: Gen5Battler, by: int, condition: int, over: int, shows: bool) -> bool: ## `ServerControl_AddConditionCheckFail`.
	var why: int = _cannot_add(mon, condition, over)
	if why != CAN_ADD:
		if shows:
			_say_cannot_add(mon, why, condition)
		return true
	var event := Gen5BattleEvent.by(by, mon.id)
	event.condition = condition
	var before: int = open()
	var out: bool = ask(ON_MOVE_CONDITION_CHECK_FAIL, event, &"fail") != 0
	if out and shows:
		event = Gen5BattleEvent.by(by, mon.id)
		event.condition = condition
		tell(ON_ADD_CONDITION_FAILED, event)
		frame.fail_shown = true
	close(before)
	return out


func add_condition(mon: Gen5Battler, by: int, condition: int, value: int, usual_text: bool, reacts: bool = true, text: Array = []) -> void:
	mon.set_condition(condition, value)
	if condition < AILMENTS:
		show_status(mon)
	if EFFECT_AILMENTS.has(condition) and condition not in [CURSE, NIGHTMARE] and is_out(mon.id):
		show_effect(EFFECT_AILMENTS[condition], place_of(mon.id))
	say(_added_text(mon.id, condition, value) if usual_text else text)
	if condition == FREEZE and mon.species == Gen5Mon.SHAYMIN and mon.form == 1:
		_leave_the_sky(mon)
	var before: int = open()
	if condition < AILMENTS:
		_tell_added(ON_CONDITION_CONFIRMED, mon, by, condition, value)
	elif condition == GASTRO_ACID:
		tell(ON_GASTRO_ACID_CONFIRMED, Gen5BattleEvent.of(mon.id), OF_ALL, true)
		if mon.active_ability() == Ability.UNNERVE:
			unnerve_over(mon)
	else:
		_tell_added(ON_MOVE_STATUS_CONFIRMED, mon, by, condition, value)
	close(before)
	if reacts:
		item_reaction(mon, REACT_AILMENT)


func _tell_added(moment: int, mon: Gen5Battler, by: int, condition: int, value: int) -> void:
	var event := Gen5BattleEvent.by(by, mon.id)
	event.condition = condition
	event.param = value
	tell(moment, event)


func _added_text(mon: int, condition: int, value: int) -> Array:
	if not ADDED_TEXTS.has(condition):
		return []
	if condition == POISON and Gen5Condition.is_toxic(value):
		return [SET, BADLY_POISONED, mon]
	return [SET, ADDED_TEXTS[condition], mon] + ([Gen5Condition.param_of(value)] if condition == DISABLE else [])


func _leave_the_sky(mon: Gen5Battler) -> void:
	remove_ability(mon)
	mon.change_form(0)
	put("form", {"battler": place_held(mon.id), "number": mon.id, "mon": look(mon)})
	add_ability(mon)
	say([SET, 0xDE, mon.id])


func unnerve_over(mon: Gen5Battler) -> void: ## Its foes can eat again.
	for other: Gen5Battler in fighters():
		if not are_allies(mon.id, other.id):
			item_reaction(other, REACT_ANY)


## Gives a condition. [param options]: `over` replaces an ailment (2: itself too), `shows` says why it cannot be,
## `popup` is whose ability shows, `quiet` leaves the usual words out, `still` keeps held items from answering.
func afflict(by: int, mon: int, condition: int, value: int, options: Dictionary = {}, text: Array = []) -> bool:
	var target: Gen5Battler = mons[mon]
	if not is_out(mon) or target.is_fainted():
		return done(false)
	if is_kept_from(target, by, condition, int(options.get("over", 0)), options.get("shows", false)):
		return done(false)
	var popup: int = options.get("popup", NOBODY)
	_pop(popup, true)
	add_condition(target, by, condition, value, text.is_empty() and not options.get("quiet", false), not options.get("still", false), text)
	_pop(popup, false)
	return done(true)


func condition_damage(mon: Gen5Battler, condition: int, amount: int) -> void: ## At a turn's end.
	var event := Gen5BattleEvent.of(mon.id)
	event.condition = condition
	event.damage = amount
	var before: int = open()
	amount = ask(ON_CONDITION_DAMAGE, event, &"damage")
	if amount != 0 and can_be_hurt(mon, amount):
		show_effect(EFFECT_AILMENTS[condition], place_of(mon.id))
		lose_hp(mon, amount, [SET, HURT_TEXTS[condition], mon.id])
	close(before)


func next_serial() -> int:
	serial += 1
	return serial


## A stat goes up or down, unless something forbids it (`ServerControl_StatChangeCore`). [param source] is who
## may be blamed for it; [param with_item] words it as an item's doing.
func shift_stat(by: int, mon: Gen5Battler, stat: int, change: int, source: int, options: Dictionary) -> bool:
	var event := Gen5BattleEvent.by(source, NOBODY)
	event.mon = mon.id
	event.stat = stat
	event.amount = change
	change = ask(ON_STAT_CHANGE_VALUE, event, &"amount")
	var shows: bool = options.get("shows", false)
	if not mon.can_change(stat, change):
		if shows:
			say([SET, STAT_STUCK[0] if change > 0 else STAT_STUCK[1], mon.id, stat])
			frame.fail_shown = true
		return false
	if mon.substitute != 0 and by != mon.id:
		if shows:
			_say_no_effect(mon)
		return false
	event = _stat_event(by, mon, stat, change)
	event.serial = options.get("serial", 0)
	if ask(ON_CHECK_STAT_CHANGE, event, &"fail") != 0:
		if shows:
			var failed := Gen5BattleEvent.of(mon.id)
			failed.serial = options.get("serial", 0)
			_tell_apart(ON_STAT_CHANGE_FAILED, failed)
		return false
	_move_stage(mon, stat, change, options)
	_tell_apart(ON_STAT_CHANGE_APPLIED, _stat_event(by, mon, stat, change))
	return true


func _stat_event(by: int, mon: Gen5Battler, stat: int, change: int) -> Gen5BattleEvent:
	var out := Gen5BattleEvent.by(by, NOBODY)
	out.mon = mon.id
	out.stat = stat
	out.amount = change
	return out


func _tell_apart(moment: int, event: Gen5BattleEvent) -> void: ## Whatever orders it brings answer for themselves.
	var before: int = open()
	tell(moment, event)
	close(before)


func _move_stage(mon: Gen5Battler, stat: int, change: int, options: Dictionary) -> void:
	var moved: int = mon.change_stage(stat, change)
	put("stat", {"battler": place_held(mon.id), "number": mon.id, "stat": stat, "stages": moved if change > 0 else -moved})
	if change < 0:
		say([SET, STAT_MOVED[1], mon.id, stat, moved])
	elif not options.get("quiet", false):
		var used: int = options.get("item", 0)
		say([SET, RAISED_BY_ITEM, mon.id, used, stat, moved] if used != 0 else [SET, STAT_MOVED[0], mon.id, stat, moved])


## Changes a stat of each of [param whom]. [param options]: `popup`, `shows` for the words of a failure, `quiet`
## without the usual ones, `serial` of the move it goes with.
func change_stat(by: int, whom: Array, stat: int, change: int, options: Dictionary = {}, text: Array = []) -> bool:
	var popup: int = options.get("popup", NOBODY)
	var able: Array = whom.filter(func(mon: int) -> bool: return is_out(mon) and not mons[mon].is_fainted())
	if not able.any(func(mon: int) -> bool: return mons[mon].can_change(stat, change)):
		popup = NOBODY
	var with: Dictionary = options.duplicate()
	with["item"] = _item_used()
	_pop(popup, true)
	var out: bool = false
	for mon: int in able:
		if not mons[mon].is_fainted() and shift_stat(by, mons[mon], stat, change, NOBODY, with):
			say(text)
			out = true
	_pop(popup, false)
	return done(out)


func set_stages(mon: int, stages: Array) -> bool: ## From [constant ATTACK_STAGE] on.
	if not is_out(mon) or mons[mon].is_fainted():
		return done(false)
	for index: int in stages.size():
		mons[mon].stages[index + ATTACK_STAGE] = stages[index]
	return done(true)


func restore_stages(mon: int) -> bool: ## Those that were lowered.
	return done(not mons[mon].is_fainted() and mons[mon].restore_stats())


func reset_stages(whom: Array) -> bool:
	var out: bool = false
	for mon: int in whom:
		if not mons[mon].is_fainted():
			mons[mon].reset_stats()
			out = true
	return done(out)


func set_stats(mon: int, values: Dictionary, text: Array = []) -> bool: ## By number, from [constant ATTACK] on.
	if not is_out(mon):
		return done(false)
	for stat: int in values:
		mons[mon].set_raw(stat, values[stat])
	say(text)
	return done(true)


func flinch_at(mon: Gen5Battler, chance: int) -> bool:
	if mon.has_turn_flag(TURN_FOCUSING):
		mon.set_turn_flag(TURN_DISTRACTED)
		return true
	var event := Gen5BattleEvent.by(NOBODY, mon.id)
	event.chance = chance
	tell(ON_CHECK_FLINCH, event)
	if event.fail == 0 and event.chance != 0 and roll_percent(event.chance):
		mon.set_turn_flag(TURN_FLINCHED)
		return true
	if chance >= AT_ONCE:
		_tell_apart(ON_FLINCH_FAIL, Gen5BattleEvent.of(mon.id))
	return false


func flinch(mon: int, chance: int) -> bool:
	return done(flinch_at(mons[mon], chance))


func endures(attacker: Gen5Battler, target: Gen5Battler, by_blow: bool, damage: int) -> int: ## Why it hangs on by one point, or 0.
	if target.hp > damage:
		return 0
	var event := Gen5BattleEvent.by(attacker.id, target.id)
	event.flag = int(by_blow)
	event.damage = damage
	return ask(ON_CHECK_ENDURE, event, &"endure")


func hang_on(mon: Gen5Battler, why: int) -> void:
	if why == ENDURED:
		say([SET, 0x202, mon.id])
		return
	var event := Gen5BattleEvent.of(mon.id)
	event.endure = why
	_tell_apart(ON_ENDURE_USED, event)


func confusion_damage(mon: Gen5Battler) -> void:
	var damage: int = 40 * mon.stat(ATTACK) * (mon.level * 2 / 5 + 2) / maxi(1, mon.stat(DEFENSE)) / 50 + 2
	damage = maxi(1, damage * (100 - random.below(16)) / 100)
	var why: int = endures(mon, mon, false, damage)
	if why != 0:
		damage = mon.hp - 1
	put("confusion_hit", {"battler": place_held(mon.id), "number": mon.id})
	mon.lose_hp(damage)
	show_hp(mon)
	say([STD, 0x50, mon.id])
	if why != 0:
		hang_on(mon, why)


func check_fainted(mon: Gen5Battler) -> bool: ## `ServerControl_CheckFainted`: only once for each time it falls.
	if _down.has(mon.id) or not mon.is_fainted():
		return false
	_down[mon.id] = true
	(fainted[0] as Array).append(mon.id)
	if struck != mon.id and not (setup.get("silent_faints", false) and mon.id >= PARTY_SIZE):
		say([SET, 0, mon.id])
	put("faint", {"battler": place_held(mon.id), "number": mon.id})
	forget_ability(place_held(mon.id))
	shown_hp.erase(mon.id)
	break_ties(mon, false)
	mon.leave(true)
	if mon.id < PARTY_SIZE and type <= TRAINER:
		var gap: bool = mon.level + 30 <= _strongest_foe()
		befriend(mon, Gen5Mon.Friendship.BATTLE_FAINT_STRONG if gap else Gen5Mon.Friendship.BATTLE_FAINT)
	take_away(mon.id)
	return true


func _here() -> int:
	return int(setup.get("location", 0))


func _strongest_foe() -> int:
	var out: int = 1
	for mon: Gen5Battler in fighters(true):
		if side_of(mon.id) == 1 and is_out(mon.id):
			out = maxi(out, mon.level)
	return out


func rise_again(mon: int) -> void: ## It may fall once more.
	_down.erase(mon)


func faint_now(mon: int, text: Array = [], by_force: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	if not is_out(mon) or target.is_fainted() and not by_force:
		return done(false)
	say(text)
	target.hp = 0
	show_hp(target)
	check_fainted(target)
	return done(true)


func break_ties(mon: Gen5Battler, aside: bool) -> void: ## What lasted as long as it stood there; [param aside] for one a rotation takes from the front.
	tell(ON_BEFORE_FAINT, Gen5BattleEvent.of(mon.id))
	let_go(mon, false)
	if aside:
		put_to_sleep(mon.id, OF_ABILITY, true)
		put_to_sleep(mon.id, OF_ITEM, true)
	else:
		remove_ability(mon)
		remove_item(mon)
	remove_moves(mon)
	for other: Gen5Battler in fighters(true):
		other.cure_bonds(mon.id)
	for effect: int in FIELD_EFFECTS:
		if has_field(effect) and mon.id in field[effect].mons:
			field[effect].mons.erase(mon.id)
			if field[effect].mons.is_empty():
				remove_hook(field[effect].hook)
				field[effect] = null
	if not is_over() and mon.active_ability() == Ability.UNNERVE:
		unnerve_over(mon)


func carried_by(mon: Gen5Battler) -> int: ## Whom it holds in the air with Sky Drop.
	return mon.counters[CARRIED] - 1 if mon.counters[CARRIED] != 0 else NOBODY


func is_in_sky_drop(mon: Gen5Battler) -> bool:
	return mon.has(SKY_DROP) or carried_by(mon) != NOBODY


func let_go(mon: Gen5Battler, stays_up: bool) -> void:
	var held: int = carried_by(mon)
	if held == NOBODY:
		return
	var target: Gen5Battler = mons[held]
	if target.has(SKY_DROP):
		end_condition(target, SKY_DROP)
		target.set_flag(STAYS_FLYING, false)
		if is_out(held):
			show_visible(target, true)
			say([SET, 0x465, held])
	mon.counters[CARRIED] = 0
	if not stays_up and not mon.is_fainted():
		show_visible(mon, true)


func show_visible(mon: Gen5Battler, on: bool) -> void:
	put("visible", {"battler": place_held(mon.id), "number": mon.id, "on": on})


func come_down(mon: int, flag: int, text: Array = []) -> bool: ## Out of its two-turn move, which it will not finish.
	var target: Gen5Battler = mons[mon]
	if target.is_fainted() or not target.has_flag(flag):
		return done(false)
	target.set_flag(flag, false)
	target.cure(CHARGING)
	show_visible(target, true)
	_give_up_turn(mon)
	say(text)
	return done(true)


func _give_up_turn(_mon: int) -> void:
	pass


func befriend(mon: Gen5Battler, event: Gen5Mon.Friendship) -> void: ## With what a Pass Power adds to every step forward.
	var before: int = int(mon.record["friendship"])
	Gen5Mon.adjust_friendship(data, mon.record, event, _here(), random)
	if int(mon.record["friendship"]) > before:
		mon.record["friendship"] = mini(int(mon.record["friendship"]) + int(setup.get("friendship_power", 0)), Gen5Mon.MAX_FRIENDSHIP)
