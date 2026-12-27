class_name Gen5PlaceRules
extends Gen5BattleIds

## The rules of what is set on a side, on the field or on one place (`btl_side.c`, `btl_field.c`,
## `btl_pos.c`). A side's are told of the side, a place's of the place, in the stead of a Pokémon.

enum { WISH, LUNAR_DANCE, HEALING_WISH, FUTURE_SIGHT, BATON } ## Effects of a place.

const EFFECT_SEA_OF_FIRE: int = 0x28E
const EFFECT_LUNAR_DANCE: int = 0x280
const EFFECT_HEALING_WISH: int = 0x27F
const ROCK_DIVISORS: Array[int] = [32, 32, 16, 8, 4, 2] ## By effectiveness.
const SPIKE_DIVISORS: Array[int] = [8, 8, 6, 4] ## By layers.
const WATER_SPORT_RATIO: int = 0x548

static var _sides: Dictionary = {
	REFLECT: {ON_CALCULATION_DAMAGE: _screen.bind(PHYSICAL)}, LIGHT_SCREEN: {ON_CALCULATION_DAMAGE: _screen.bind(SPECIAL)},
	SAFEGUARD: {ON_MOVE_CONDITION_CHECK_FAIL: _safeguard, ON_ADD_CONDITION_FAILED: _safeguard_says},
	MIST: {ON_CHECK_STAT_CHANGE: _mist, ON_STAT_CHANGE_FAILED: _mist_says},
	TAILWIND: {ON_CALCULATION_SPEED: _speed.bind(X2)}, SWAMP: {ON_CALCULATION_SPEED: _speed.bind(0x400)},
	LUCKY_CHANT: {ON_CHECK_CRITICAL: _lucky_chant}, STEALTH_ROCK: {ON_MEMBER_IN: _stealth_rock}, SPIKES: {ON_MEMBER_IN: _spikes},
	TOXIC_SPIKES: {ON_MEMBER_IN: _toxic_spikes}, WIDE_GUARD: {ON_CHECK_NO_EFFECT_2: _wide_guard}, QUICK_GUARD: {ON_CHECK_NO_EFFECT_2: _quick_guard},
	RAINBOW: {ON_CHECK_MOVE_ADD_CONDITION: _rainbow, ON_STAT_CHANGE_CHANCE: _rainbow, ON_GET_FLINCH_CHANCE: _rainbow_flinch},
	SEA_OF_FIRE: {ON_TURN_CHECK_BEGIN: _sea_of_fire},
}
static var _fields: Dictionary = {
	TRICK_ROOM: {ON_CALCULATION_SPEED: _trick_room}, GRAVITY: {ON_GET_MOVE_ACCURACY: _gravity, ON_CHECK_TYPE_EFFECTIVENESS: _gravity_ground},
	WATER_SPORT: {ON_MOVE_POWER: _sport.bind(Type.FIRE)}, MUD_SPORT: {ON_MOVE_POWER: _sport.bind(Type.ELECTRIC)},
	WONDER_ROOM: {ON_DECIDE_DEFENSE_STAT: _wonder_room},
}
static var _places: Dictionary = {
	WISH: {ON_TURN_CHECK_BEGIN: _wish}, LUNAR_DANCE: {ON_MEMBER_IN: _lunar_dance, ON_AFTER_MOVE: _lunar_dance},
	HEALING_WISH: {ON_MEMBER_IN: _healing_wish, ON_AFTER_MOVE: _healing_wish}, FUTURE_SIGHT: {ON_TURN_CHECK_BEGIN: _future_sight},
	BATON: {ON_MEMBER_IN: _baton},
}


static func of_side(effect: int) -> Dictionary:
	return _sides.get(effect, {})


static func of_field(effect: int) -> Dictionary:
	return _fields.get(effect, {})


static func of_place(effect: int) -> Dictionary:
	return _places.get(effect, {})


static func _screen(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook, category: int) -> void:
	if b.side_of(e.defender) == side and e.category == category and e.critical == 0:
		e.scale(X0_5 if b.style in [SINGLE, ROTATION] else 0xA8F)


static func _safeguard(b: Gen5Battle, e: Gen5BattleEvent, side: int, hook: Gen5BattleHook) -> void:
	if b.side_of(e.defender) == side and e.defender != e.attacker and (e.condition < 6 or e.condition in [CONFUSION, YAWN]):
		hook.work[0] = int(e.claim(&"fail"))


static func _safeguard_says(b: Gen5Battle, e: Gen5BattleEvent, _side: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		b.announce([b.SET, 0x347, e.defender])
		hook.work[0] = 0


static func _mist(b: Gen5Battle, e: Gen5BattleEvent, side: int, hook: Gen5BattleHook) -> void:
	if b.side_of(e.mon) == side and e.amount < 0 and e.mon != e.attacker:
		hook.work[0] = int(e.claim(&"fail"))


static func _mist_says(b: Gen5Battle, e: Gen5BattleEvent, _side: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] == 0:
		return
	if e.serial == 0 or hook.work[1] != e.serial:
		b.announce([b.SET, 0x34A, e.mon])
		hook.work[1] = e.serial
	hook.work[0] = 0


static func _speed(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook, ratio: int) -> void:
	if b.side_of(e.mon) == side:
		e.scale(ratio)


static func _lucky_chant(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.defender) == side:
		e.claim(&"fail")


static func _stealth_rock(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.mon) != side:
		return
	var mon: Gen5Battler = b.mons[e.mon]
	var own: Array = mon.current_types()
	var worth: int = b.chart(Type.ROCK, own[0])
	if own[0] != own[1]:
		worth = b.both(worth, b.chart(Type.ROCK, own[1]))
	b.hurt(e.mon, mon.part_of_hp(ROCK_DIVISORS[worth]), [b.SET, 0x356, e.mon])


static func _spikes(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.mon) == side and not b.is_floating(b.mons[e.mon], true):
		b.hurt(e.mon, b.mons[e.mon].part_of_hp(SPIKE_DIVISORS[b.side_layers(side, SPIKES)]), [b.SET, 0x353, e.mon])


static func _toxic_spikes(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.mon) != side or b.is_floating(b.mons[e.mon], true):
		return
	if b.mons[e.mon].is_type(Type.POISON):
		b.remove_sides(side, [TOXIC_SPIKES])
	else:
		b.afflict(0, e.mon, POISON, Gen5Condition.toxic() if b.side_layers(side, TOXIC_SPIKES) > 1 else Gen5Condition.permanent())


static func _wide_guard(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	var spec: Gen5MoveSpec = b.move(e.move)
	if b.side_of(e.defender) == side and spec.power != 0 and spec.target in [TO_ALL_ADJACENT, TO_ADJACENT_FOES] and e.claim(&"no_effect"):
		e.text = [b.SET, 0x31D, e.defender]


static func _quick_guard(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.defender) == side and e.defender != e.attacker and b.move(e.move).priority >= 1 and e.claim(&"no_effect"):
		e.text = [b.SET, 0x320, e.defender]


static func _rainbow(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.attacker) == side:
		e.chance *= 2


static func _rainbow_flinch(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if b.side_of(e.attacker) == side:
		e.claim(&"critical")


static func _sea_of_fire(b: Gen5Battle, e: Gen5BattleEvent, side: int, _hook: Gen5BattleHook) -> void:
	if e.mon == NOBODY or not b.is_out(e.mon) or b.is_over() or b.side_of(e.mon) != side or b.mons[e.mon].is_type(Type.FIRE):
		return
	b.show_at(EFFECT_SEA_OF_FIRE, b.place_held(e.mon))
	b.hurt(e.mon, b.mons[e.mon].part_of_hp(8), [b.SET, 0x484, e.mon])


static func _trick_room(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, _hook: Gen5BattleHook) -> void:
	e.trick_room = 1


static func _gravity(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, _hook: Gen5BattleHook) -> void:
	e.scale(0x1AB8)


static func _gravity_ground(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, _hook: Gen5BattleHook) -> void:
	if e.type == Type.GROUND:
		e.claim(&"ignored")


static func _sport(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, _hook: Gen5BattleHook, type: int) -> void:
	if e.type == type:
		e.scale(WATER_SPORT_RATIO)


static func _wonder_room(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, _hook: Gen5BattleHook) -> void:
	e.swaps += 1


static func _wish(b: Gen5Battle, e: Gen5BattleEvent, place: int, hook: Gen5BattleHook) -> void:
	if e.mon != NOBODY or b.is_over():
		return
	if hook.work[0] == 0:
		hook.work[0] = 1
		hook.work[1] = b.turn
		return
	if b.turn <= hook.work[1]:
		return
	var target: int = b.holder_id(place)
	if target != NOBODY and not b.mons[target].is_full():
		b.heal(target, b.mons[hook.work[6]].part_of_hp(2), [b.SET, 0x2BC, hook.work[6]])
	b.remove_hook(hook)


static func _lunar_dance(b: Gen5Battle, e: Gen5BattleEvent, place: int, hook: Gen5BattleHook) -> void:
	_restore(b, e.mon, place, hook, true)


static func _healing_wish(b: Gen5Battle, e: Gen5BattleEvent, place: int, hook: Gen5BattleHook) -> void:
	_restore(b, e.mon, place, hook, false)


static func _restore(b: Gen5Battle, number: int, place: int, hook: Gen5BattleHook, with_pp: bool) -> void:
	if place != b.place_held(number):
		return
	var mon: Gen5Battler = b.mons[number]
	var worn: Array = range(mon.move_count).filter(func(slot: int) -> bool: return with_pp and mon.slots[slot].pp < mon.slots[slot].most)
	if not mon.is_full() or mon.status() != 0 or not worn.is_empty():
		b.show_at(EFFECT_LUNAR_DANCE if with_pp else EFFECT_HEALING_WISH, place, NOWHERE, [b.SET, 0x2B6 if with_pp else 0x2B9, number])
		if not mon.is_full():
			b.heal(number, mon.max_hp - mon.hp)
		if mon.status() != 0:
			b.cure([number], ANY_STATUS)
		for slot: int in worn:
			b.restore_pp(number, slot, mon.slots[slot].most - mon.slots[slot].pp)
	b.remove_hook(hook)


static func _future_sight(b: Gen5Battle, e: Gen5BattleEvent, place: int, hook: Gen5BattleHook) -> void: ## [member Gen5BattleHook.work]: the turn, then the move.
	if e.mon != NOBODY or b.is_over() or b.turn < hook.work[0]:
		return
	var target: int = b.holder_id(place)
	if target != NOBODY and target != hook.work[6] and not b.mons[target].is_fainted():
		b.announce([b.SET, 0x438, target, hook.work[1]])
		b.strike_later(hook.work[6], target, hook.work[1])
	b.remove_hook(hook)


static func _baton(b: Gen5Battle, e: Gen5BattleEvent, place: int, hook: Gen5BattleHook) -> void:
	if e.mon == b.holder_id(place):
		b.baton_pass(hook.work[0], e.mon)
		b.remove_hook(hook)
