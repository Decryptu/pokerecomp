class_name Gen5MoveWaits
extends Gen5BattleIds

## The moves that go on after they are used: what protects, what waits for a blow, what lasts several turns,
## what draws or sends back other moves, and the pledges (`hand_waza.c`). A rule stays with its Pokémon, once
## its move is over, as long as [constant Gen5BattleState.KEPT] says so in its memory.

enum { BIDE_STARTS, BIDE_STORES, BIDE_RELEASES, BIDE_ENDS }

const SHIELDS: Array[int] = [Move.PROTECT, Move.DETECT, Move.ENDURE, Move.WIDE_GUARD, Move.QUICK_GUARD]
const SHIELD_ODDS: Array[int] = [1, 2, 4, 8, 16, 32, 64, 128, 0, 0] ## One in how many, by how many in a row came before.
const FEINT: int = 0x20E
const SHADOW_FORCE: int = 0x208
const ROLLS: int = 5
const FOCUS_EFFECT: int = 0x272
const RISES: Dictionary = { ## The flag of whoever is away, and what is said.
	Move.FLY: [STAYS_FLYING, 0x211], Move.BOUNCE: [STAYS_FLYING, 0x220], Move.DIVE: [STAYS_DIVING, 0x217], Move.DIG: [STAYS_DIGGING, 0x21A],
	Move.SHADOW_FORCE: [STAYS_VANISHED, 0x21D], Move.RAZOR_WIND: [0, 0x223], Move.SKY_ATTACK: [0, 0x226], Move.SOLAR_BEAM: [0, 0x229],
	Move.FREEZE_SHOCK: [0, 0x35F], Move.ICE_BURN: [0, 0x362],
}
const PLEDGES: Array[Dictionary] = [ ## Which two, the type and the animation they take, what it leaves, its message and effect, and whether on the foe's side.
	{"moves": [Move.WATER_PLEDGE, Move.FIRE_PLEDGE], "type": Type.WATER, "as": Move.WATER_PLEDGE, "side": RAINBOW, "text": 0xA4, "effect": 0x28D, "foes": false},
	{"moves": [Move.GRASS_PLEDGE, Move.FIRE_PLEDGE], "type": Type.FIRE, "as": Move.FIRE_PLEDGE, "side": SEA_OF_FIRE, "text": 0xA8, "effect": 0x28E, "foes": true},
	{"moves": [Move.WATER_PLEDGE, Move.GRASS_PLEDGE], "type": Type.GRASS, "as": Move.GRASS_PLEDGE, "side": SWAMP, "text": 0xAC, "effect": 0x28F, "foes": true},
]

static var rules: Dictionary = _made()


static func _made() -> Dictionary:
	var shield: Dictionary = shielding()
	var out: Dictionary = {
		Move.PROTECT: shield.merged({ON_UNCATEGORIZED_MOVE: _protect}), Move.DETECT: shield.merged({ON_UNCATEGORIZED_MOVE: _protect}),
		Move.ENDURE: shield.merged({ON_UNCATEGORIZED_MOVE: _endure, ON_CHECK_ENDURE: _endures, ON_TURN_CHECK_BEGIN: _ends}),
		Move.FEINT: {ON_CHECK_PROTECT_BREAK: _breaks, ON_DAMAGE_DETERMINE: _feint, ON_CALLED_MOVE: _breaks_side},
		Move.FOLLOW_ME: _following(), Move.RAGE_POWDER: _following(),
		Move.CHARGE: {ON_MOVE_EXECUTE_START: _charge, ON_MOVE_SEQUENCE_START: _charge_starts, ON_MOVE_POWER: _charge_power, ON_MOVE_SEQUENCE_END: _charge_ends},
		Move.RAGE: {ON_MOVE_EXECUTE_START: _rage, ON_DAMAGE_REACTION: _rage_builds, ON_ACTION_START: _rage_ends},
		Move.THRASH: _thrashing(), Move.PETAL_DANCE: _thrashing(), Move.OUTRAGE: _thrashing(),
		Move.UPROAR: {
			ON_DAMAGE_DETERMINE: _uproar, ON_MOVE_SEQUENCE_END: _uproar_stops, ON_TURN_CHECK_END: _uproar_goes_on,
			ON_MOVE_CONDITION_CHECK_FAIL: _uproar_wakes, ON_CHECK_SLEEP_PREVENTED: _uproar_forbids,
		},
		Move.ROLLOUT: _rolling(), Move.ICE_BALL: _rolling(),
		Move.BIDE: {
			ON_MOVE_EXECUTE_START: _bide, ON_SET_MOVE_MESSAGE: _bide_says, ON_CHECK_MOVE_FAIL_LATE: _bide_fails, ON_DECIDE_MOVE_TARGET: _bide_aims,
			ON_FIXED_DAMAGE: _bide_gives_back, ON_MOVE_EXECUTE_FAIL: _bide_is_lost, ON_DAMAGE_REACTION: _bide_stores,
		},
		Move.MAGIC_COAT: {
			ON_CHECK_MOVE_FAIL_LATE: _magic_coat_fails, ON_UNCATEGORIZED_MOVE: _magic_coat, ON_CHECK_NO_EFFECT_3: Gen5AbilityGuards.bounces_move,
			ON_REFLECT_MOVE: _magic_coat_says, ON_TURN_CHECK_BEGIN: _ends,
		},
		Move.SNATCH: {ON_UNCATEGORIZED_MOVE: _snatch, ON_CHECK_MOVE_STEAL: _snatches, ON_STEAL_MOVE: _snatched, ON_TURN_CHECK_BEGIN: _ends},
		Move.HELPING_HAND: beyond_reach().merged({ON_UNCATEGORIZED_MOVE: _helps, ON_MOVE_POWER: _helped, ON_TURN_CHECK_BEGIN: _ends}),
		Move.DESTINY_BOND: {ON_UNCATEGORIZED_MOVE: _stays_ready.bind(0x272), ON_ACTION_START: _ends, ON_DAMAGE_REACTION_POST: _destiny_bond},
		Move.GRUDGE: {ON_UNCATEGORIZED_MOVE: _stays_ready.bind(0x278), ON_ACTION_START: _ends, ON_DAMAGE_REACTION: _grudge},
		Move.FOCUS_PUNCH: {ON_BEFORE_FIGHT: _focus_punch},
		Move.SKULL_BASH: {ON_CHARGE_START_FIXED: _skull_bash}, Move.SNORE: _while_asleep(), Move.SUCKER_PUNCH: {ON_CHECK_NO_EFFECT_2: _sucker_punch},
		Move.PURSUIT: {ON_INTERRUPT_SWITCH: _pursues, ON_CHECK_ALWAYS_HIT: _pursuit_hits, ON_MOVE_BASE_POWER: _pursuit_power},
		Move.FAKE_OUT: {ON_CHECK_MOVE_FAIL_LATE: _fake_out}, Move.LAST_RESORT: {ON_CHECK_MOVE_FAIL_LATE: _last_resort},
		Move.STRUGGLE: {ON_CALL_MOVE: _struggle, ON_GET_MOVE_PARAM: _struggle_untyped, ON_CALCULATION_RECOIL: _struggle_recoil},
		Move.SKY_DROP: {
			ON_CHECK_CHARGE_FAIL: _not_an_ally, ON_CHARGE_START: _takes_up, ON_CHARGE_RELEASE: _lets_go, ON_BAIT_MOVE_TARGET: _keeps_hold,
			ON_CHECK_MOVE_FAIL_LATE: _holds_nobody, ON_CHECK_NO_EFFECT_2: _not_a_bird,
		},
	}
	for move: int in RISES:
		out[move] = {ON_CHARGE_START: _rises}
	(out[Move.SHADOW_FORCE] as Dictionary).merge({ON_CHECK_PROTECT_BREAK: _breaks, ON_DAMAGE_PROCESS_START: _breaks_side, ON_DAMAGE_END_3: _shadow_force})
	(out[Move.SOLAR_BEAM] as Dictionary).merge({ON_CHECK_CHARGE_SKIP: _in_the_sun, ON_MOVE_POWER: _weak_light})
	for move: int in Gen5BattleMoves.PLEDGES:
		out[move] = {
			ON_REWRITE_MOVE_TYPE: _pledge, ON_CALLED_MOVE: _pledge_says, ON_CHECK_SAME_TYPE_BONUS: _pledge_bonus, ON_MOVE_BASE_POWER: _pledge_power,
			ON_MOVE_EXECUTE_START: _pledge_shows, ON_DAMAGE_END_4: _pledge_leaves,
		}
	return out


static func _leave(b: Gen5Battle, mon: int, hook: Gen5BattleHook) -> void:
	b.remove_move(b.mons[mon], hook.id, true)


static func _ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.remove_hook(hook)


static func _keeps(b: Gen5Battle, hook: Gen5BattleHook, on: bool = true) -> void:
	hook.work[b.KEPT] = int(on)


static func shielding() -> Dictionary: ## What all that protects shares.
	return {ON_MOVE_SEQUENCE_START: _shield_starts, ON_CHECK_MOVE_FAIL_LATE: _shield_fails, ON_MOVE_EXECUTE_FAIL: _shield_lost}


static func count_shield(b: Gen5Battle, mon: int) -> void:
	b.set_counter(mon, b.PROTECT_COUNTER, b.mons[mon].counters[b.PROTECT_COUNTER] + 1)


static func _shield_starts(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[mon].last_move not in SHIELDS:
		b.set_counter(mon, b.PROTECT_COUNTER, 0)


static func _shield_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var before: int = b.mons[mon].counters[b.PROTECT_COUNTER]
	if before != 0 and b.roll(SHIELD_ODDS[mini(before, SHIELD_ODDS.size() - 1)]) != 0 or b.is_last(mon):
		e.claim(&"cause", b.NO_REASON)


static func _shield_lost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.set_counter(mon, b.PROTECT_COUNTER, 0)
		b.remove_hook(hook)


static func _protect(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.flag_turn(mon, TURN_PROTECTED)
		count_shield(b, mon)
		b.announce([b.SET, 0x205, mon])


static func _endure(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.announce([b.SET, 0x1FF, mon])
		_keeps(b, hook)
		count_shield(b, mon)


static func _endures(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon and hook.work[b.KEPT] != 0 and e.flag != 0:
		e.claim(&"endure", b.ENDURED)


static func _breaks(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"flag")


static func _breaks_side(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	var side: int = 1 - b.side_of(mon)
	if e.attacker == mon and (b.has_side(side, WIDE_GUARD) or b.has_side(side, QUICK_GUARD)):
		b.remove_sides(side, [WIDE_GUARD, QUICK_GUARD])
		hook.work[0] = 1


static func _feint(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and (b.mons[e.defender].has_turn_flag(TURN_PROTECTED) or hook.work[0] != 0):
		b.flag_turn(e.defender, TURN_PROTECTED, false)
		b.announce([b.SET, FEINT, e.defender])


static func _shadow_force(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.targets[0]].has_turn_flag(TURN_PROTECTED):
		b.flag_turn(e.targets[0], TURN_PROTECTED, false)
		b.announce([b.SET, SHADOW_FORCE, e.targets[0]])


static func _is_one_to_one(b: Gen5Battle) -> bool:
	return b.style in [SINGLE, ROTATION]


static func _following() -> Dictionary:
	return {
		ON_CHECK_MOVE_FAIL_LATE: _nobody_follows, ON_UNCATEGORIZED_MOVE: _stays_ready.bind(0x29E), ON_BAIT_MOVE_TARGET: _draws,
		ON_TURN_CHECK_BEGIN: _stops_drawing,
	}


static func _nobody_follows(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.cause == b.WORKS and _is_one_to_one(b):
		e.claim(&"cause", b.NO_REASON)


static func _stays_ready(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, text: int) -> void:
	if e.attacker == mon:
		b.announce([b.SET, text, mon])
		_keeps(b, hook)


static func _draws(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if _is_one_to_one(b) or b.are_allies(mon, e.attacker) or e.move == Move.SKY_DROP or b.mons[mon].has(SKY_DROP) or b.leaving:
		return
	if not b.is_beyond(b.mons[e.attacker], b.mons[mon], e.move):
		e.claim(&"defender", mon)


static func _stops_drawing(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	_leave(b, mon, hook)


static func _charge(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## 1 the turn it is used, 2 from the move after on.
	if e.mon == mon and e.move == hook.id:
		b.announce([b.SET, 0x298, mon])
		e.claim(&"result", 1)
		_keeps(b, hook)
		hook.work[0] = 1


static func _charge_starts(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.move != hook.id:
		hook.work[0] = 2


static func _charge_power(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] == 2 and e.type == Type.ELECTRIC:
		e.scale(X2)


static func _charge_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] == 2:
		b.remove_hook(hook)


static func _rage(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.move == hook.id:
		_keeps(b, hook)
	elif e.mon == mon:
		_leave(b, mon, hook)


static func _rage_builds(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.substitute == 0 and not b.mons[mon].is_fainted():
		b.change_stat(mon, [mon], ATTACK_STAGE, 1, {"quiet": true}, [b.SET, 0x214, mon])


static func _rage_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[b.KEPT] != 0:
		_leave(b, mon, hook)


static func _locks(b: Gen5Battle, mon: int, hook: Gen5BattleHook, turns: int) -> void:
	b.afflict(mon, mon, MOVE_LOCK, Gen5Condition.turns(turns, hook.id))


static func _thrashing() -> Dictionary: ## Its memory: the turns left.
	return {ON_MOVE_EXECUTE_START: _thrash, ON_MOVE_SEQUENCE_END: _thrash_tires, ON_TURN_CHECK_END: _thrash_sleeps}


static func _thrash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and not b.mons[mon].has(MOVE_LOCK) and hook.work[b.KEPT] == 0:
		hook.work[0] = b.roll(2) + 2
		_locks(b, mon, hook, hook.work[0])
		_keeps(b, hook)


static func _thrash_tires(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon or hook.work[b.KEPT] == 0:
		return
	hook.work[0] = maxi(0, hook.work[0] - 1)
	if e.flag == 0:
		b.cure([mon], MOVE_LOCK)
	if hook.work[0] == 0:
		b.afflict(mon, mon, CONFUSION, b.usual_condition(CONFUSION, mon), {"quiet": true}, [b.SET, 0x168, mon])
	if e.flag == 0 or hook.work[0] == 0:
		_leave(b, mon, hook)


static func _thrash_sleeps(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].has(SLEEP):
		b.cure([mon], MOVE_LOCK)
		_leave(b, mon, hook)


static func _uproar(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.mons[mon].has(MOVE_LOCK) or hook.work[b.KEPT] != 0:
		return
	_locks(b, mon, hook, 3)
	b.announce([b.SET, 0x2BF, mon])
	for other: int in b.standing(Gen5BattleState.EVERYONE, b.place_of(mon)):
		if b.mons[other].has(SLEEP):
			b.cure([other], SLEEP, NOBODY, [b.SET, 0x2C2, other])
	_keeps(b, hook)


static func _uproar_stops(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.flag == 0:
		b.cure([mon], MOVE_LOCK)


static func _uproar_goes_on(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon or hook.work[b.KEPT] == 0 or b.mons[mon].is_fainted():
		return
	if b.mons[mon].has(MOVE_LOCK):
		b.announce([b.SET, 0x2CB, mon])
	else:
		b.announce([b.SET, 0x2CE, mon])
		_leave(b, mon, hook)


static func _uproar_wakes(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[b.KEPT] != 0 and e.condition == SLEEP and e.claim(&"fail"):
		b.announce([b.SET, 0x2C8 if e.defender == mon else 0x2C5, e.defender])


static func _uproar_forbids(b: Gen5Battle, e: Gen5BattleEvent, _mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[b.KEPT] != 0:
		e.claim(&"fail")


static func _rolling() -> Dictionary: ## Its memory: the times it has struck.
	return {
		ON_MOVE_EXECUTE_START: _rolls, ON_MOVE_EXECUTE_FAIL: _roll_misses, ON_MOVE_EXECUTE_NO_EFFECT: _roll_misses, ON_MOVE_SEQUENCE_END: _roll_ends,
		ON_MOVE_BASE_POWER: _roll_power,
	}


static func _rolls(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	var own: Gen5Battler = b.mons[mon]
	if e.mon == mon and not own.has(MOVE_LOCK) and not own.has(SLEEP) and hook.work[b.KEPT] == 0:
		_locks(b, mon, hook, ROLLS)
		hook.work[0] = 0
		_keeps(b, hook)


static func _stops_rolling(b: Gen5Battle, mon: int, hook: Gen5BattleHook) -> void:
	b.cure([mon], MOVE_LOCK)
	_keeps(b, hook, false)
	_leave(b, mon, hook)


static func _roll_misses(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_stops_rolling(b, mon, hook)


static func _roll_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.flag == 0:
		_stops_rolling(b, mon, hook)


static func _roll_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	e.claim(&"power", e.power << hook.work[0] + int(b.mons[mon].has_flag(STAYS_CURLED)))
	hook.work[0] += 1
	if hook.work[0] >= ROLLS:
		_leave(b, mon, hook)


static func _bide(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## Its memory: how far it is, what it has taken, from whom.
	if e.mon != mon:
		return
	match hook.work[0]:
		BIDE_STARTS:
			b.afflict(mon, mon, MOVE_LOCK, Gen5Condition.permanent(0, hook.id))
			e.claim(&"result", 2)
			_keeps(b, hook)
			hook.work[0] = BIDE_STORES
			hook.work[1] = 0
		BIDE_STORES:
			e.claim(&"result", 2)
			hook.work[0] = BIDE_RELEASES
		_:
			b.frame.anim_index = 1
			_bide_is_over(b, mon, hook)


static func _bide_is_over(b: Gen5Battle, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[b.KEPT] != 0:
		b.cure([mon], MOVE_LOCK)
		_keeps(b, hook, false)


static func _bide_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] in [BIDE_STORES, BIDE_RELEASES]:
		e.text = [b.SET, 0x2E9 if hook.work[0] == BIDE_STORES else 0x2EC, mon]
		e.claim(&"flag")


static func _bide_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] >= BIDE_RELEASES:
		if hook.work[1] == 0 or hook.work[2] == NOBODY:
			e.claim(&"cause", b.NO_REASON)
		hook.work[0] = BIDE_ENDS


static func _bide_aims(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] >= BIDE_RELEASES:
		hook.work[2] = _bide_target(b, mon)
		e.claim(&"defender", hook.work[2])


static func _bide_target(b: Gen5Battle, mon: int) -> int: ## The last to have hurt it in three turns, or any foe once that one is gone.
	for turns_ago: int in 3:
		var hit: Dictionary = b.mons[mon].last_hit(turns_ago)
		if hit.is_empty():
			continue
		if b.place_of(hit["attacker"]) != NOWHERE:
			return hit["attacker"]
		var foes: Array[int] = b.standing(Gen5BattleState.NEAR_FOES, b.place_held(mon))
		return NOBODY if foes.is_empty() else foes[b.roll(foes.size())]
	return NOBODY


static func _bide_stores(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.substitute == 0 and hook.work[b.KEPT] != 0:
		hook.work[1] += e.damage


static func _bide_gives_back(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] >= BIDE_RELEASES:
		e.fixed = hook.work[1] * 2
		hook.work[0] = BIDE_ENDS


static func _bide_is_lost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_bide_is_over(b, mon, hook)


static func _magic_coat_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		Gen5AbilityGuards.bounces_side_move(b, e, mon, hook)
	elif b.is_last(mon):
		e.claim(&"cause", b.NO_REASON)


static func _magic_coat(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[b.KEPT] == 0:
		b.announce([b.SET, 0x2F9, mon])
		_keeps(b, hook)


static func _magic_coat_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.claim(&"flag"):
		Gen5AbilityGuards.says_bounced(b, e, mon)


static func _snatch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.is_last(mon):
		b.announce([b.SET, 0x2EF, mon])
		_keeps(b, hook)


static func _snatches(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon and b.has_move_flag(e.move, SNATCHABLE) and not b.mons[mon].has(SKY_DROP) and e.claim(&"mon", mon):
		e.defender = mon
		hook.work[0] = 1


static func _snatched(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		b.announce([b.SET, 0x2F2, mon, e.attacker])
		b.remove_hook(hook)


static func beyond_reach() -> Dictionary: ## It reaches whoever it is for wherever they are.
	return {ON_SKIP_ACCURACY_CHECK: _breaks, ON_CHECK_SEMI_INVULN_AVOID: _finds_ally}


static func _finds_ally(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"avoided", 0)


static func _helps(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.FRONT[b.style] < 2:
		return
	var target: Gen5Battler = b.mons[e.targets[0]]
	if not target.is_fainted() and not target.has_turn_flag(TURN_ACTED):
		b.announce([b.SET, 0x414, mon, target.id])
		hook.work[0] = target.id + 1
		hook.factor = OF_NOTHING


static func _helped(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == hook.work[0] - 1:
		e.scale(X1_5)


static func _destiny_bond(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender != mon or not b.mons[mon].is_fainted():
		return
	if not b.lists.has(&"delayed", e.move) and not b.are_allies(mon, e.attacker) and not b.mons[e.attacker].is_fainted():
		hook.factor = OF_NOTHING
		b.faint_now(mon, [], true)
		b.faint_now(e.attacker, [b.SET, 0x275, mon])
	b.remove_hook(hook)


static func _grudge(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender != mon or b.lists.has(&"delayed", e.move) or not b.mons[mon].is_fainted():
		return
	var slot: int = b.mons[e.attacker].slot_of(e.original_move)
	if slot != NO_SLOT:
		b.spend_pp(e.attacker, slot, b.mons[e.attacker].pp_of(slot), [b.SET, 0x27B, e.attacker, e.original_move], true)
	b.remove_hook(hook)


static func _focus_punch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.flag_turn(mon, TURN_FOCUSING)
		if not b.mons[mon].is_hidden():
			b.show_at(FOCUS_EFFECT, b.place_held(mon))
		b.announce([b.SET, 0x268, mon])


static func _rises(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		if RISES[hook.id][0] != 0:
			b.flag_stay(mon, RISES[hook.id][0])
		b.announce([b.SET, RISES[hook.id][1], mon])


static func _in_the_sun(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() == SUN:
		e.claim(&"flag")


static func _weak_light(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.weather_now() in [RAIN, HAIL, SANDSTORM]:
		e.scale(X0_5)


static func _skull_bash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.announce([b.SET, 0x22C, mon])
		b.change_stat(mon, [mon], DEFENSE_STAGE, 1, {"shows": true})


static func _while_asleep() -> Dictionary:
	return {ON_CAN_USE_MOVE_ASLEEP: sleeps_on, ON_CHECK_MOVE_FAIL_LATE: only_asleep}


static func sleeps_on(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void: ## Snore and Sleep Talk.
	if e.mon == mon and e.cause == b.ASLEEP:
		e.claim(&"fail")


static func only_asleep(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	if e.cause == b.ASLEEP:
		e.claim(&"cause", b.WORKS)
	elif not b.mons[mon].has(SLEEP):
		e.claim(&"cause", b.NO_REASON)


static func planned(b: Gen5Battle, mon: int) -> int: ## The damaging move it is still to use this turn, or 0.
	var act: Gen5BattleOrder.Action = b.pending(mon) if not b.mons[mon].has_turn_flag(TURN_FOUGHT) else null
	return act.move if act != null and act.kind == Gen5BattleOrder.ACT_FIGHT and act.move != 0 and b.move(act.move).power != 0 else 0


static func _sucker_punch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and planned(b, e.defender) == 0 and e.claim(&"no_effect"):
		e.text = [b.STD, 0x47]


static func _pursues(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var target: int = e.targets[0]
	if b.pending(mon) != null and not b.are_allies(target, mon) and not b.is_beyond(b.mons[mon], b.mons[target], Move.PURSUIT):
		b.pursuers.append(mon)


static func _pursuit_hits(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.leaving:
		e.claim(&"flag")


static func _pursuit_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.leaving:
		e.claim(&"power", e.power * 2)


static func _fake_out(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].has_flag(STAYS_ACTED):
		e.claim(&"cause", b.NO_REASON)


static func _last_resort(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var others: Array = own.slots.slice(0, own.move_count).filter(func(slot: Gen5Battler.Slot) -> bool: return slot.id != hook.id)
	if not own.knows(hook.id) or own.move_count < 2 or not others.all(func(slot: Gen5Battler.Slot) -> bool: return slot.used):
		e.claim(&"cause", b.NO_REASON)


static func _struggle(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.announce([b.SET, 0x344, mon])


static func _struggle_untyped(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.claim(&"ignored")


static func _struggle_recoil(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.claim(&"flag")


static func _not_an_ally(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.defender != NOBODY and b.are_allies(mon, e.defender):
		e.claim(&"fail")


static func _takes_up(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: int = e.targets[0]
	var taken: Array = b.take_up(mon, target) if target != NOBODY else [false, false]
	if not taken[0]:
		e.claim(&"fail")
		if taken[1]:
			e.claim(&"explained")
	elif e.claim(&"flag"):
		b.announce([b.SET, 0x45E, mon, target])


static func _lets_go(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var target: int = b.carried_by(b.mons[mon])
	if target == NOBODY or b.place_of(target) == NOWHERE:
		e.claim(&"fail")
	b.let_go(b.mons[mon], false)


static func _keeps_hold(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not _is_one_to_one(b) and b.carried_by(b.mons[mon]) != NOBODY:
		e.claim(&"defender", b.carried_by(b.mons[mon]))


static func _holds_nobody(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var target: int = b.carried_by(b.mons[mon]) if e.mon == mon else NOBODY
	if target != NOBODY and not b.is_out(target):
		e.claim(&"cause", b.NO_REASON)


static func _not_a_bird(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.mons[e.defender].is_type(Type.FLYING):
		e.claim(&"no_effect")


static func _pledge(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## Its memory: one more than which of [constant PLEDGES].
	if e.attacker != mon or b.mons[mon].pledge.is_empty():
		return
	for index: int in PLEDGES.size():
		if b.mons[mon].pledge[1] != hook.id and hook.id in PLEDGES[index]["moves"] and b.mons[mon].pledge[1] in PLEDGES[index]["moves"]:
			hook.work[0] = index + 1
			e.claim(&"type", PLEDGES[index]["type"])


static func _pledge_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] != 0:
		b.announce([b.STD, 0xBB])


static func _pledge_bonus(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		e.claim(&"flag")


static func _pledge_power(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] != 0:
		e.claim(&"power", 150)


static func _pledge_shows(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		e.claim(&"anim_move", PLEDGES[hook.work[0] - 1]["as"])


static func _pledge_leaves(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon or hook.work[0] == 0:
		return
	var made: Dictionary = PLEDGES[hook.work[0] - 1]
	var whom: int = e.targets[0] if made["foes"] else mon
	if whom == NOBODY:
		return
	b.add_side(mon, b.side_of(whom), made["side"], Gen5Condition.turns(4), [b.STD, made["text"], b.side_of(whom)])
	if b.place_of(whom) != NOWHERE:
		b.show_at(made["effect"], b.place_of(whom))
