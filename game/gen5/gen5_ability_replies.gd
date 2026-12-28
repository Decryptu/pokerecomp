class_name Gen5AbilityReplies
extends Gen5BattleIds

## The abilities that answer a blow, or what one has done to them (`hand_tokusei.c`).

const FLINCHED: int = 6 ## The reason a move failed.
const DISABLE_TURNS: int = 4

static var rules: Dictionary = {
	Ability.STEADFAST: {ON_MOVE_EXECUTE_FAIL: _steadfast}, Ability.SIMPLE: {ON_STAT_CHANGE_VALUE: _simple},
	Ability.CONTRARY: {ON_STAT_CHANGE_VALUE: _contrary}, Ability.DEFIANT: {ON_STAT_CHANGE_APPLIED: _defiant},
	Ability.ANGER_POINT: {ON_DAMAGE_REACTION: _anger_point}, Ability.POISON_POINT: {ON_DAMAGE_REACTION: _by_touch.bind(POISON)},
	Ability.STATIC: {ON_DAMAGE_REACTION: _by_touch.bind(PARALYSIS)}, Ability.FLAME_BODY: {ON_DAMAGE_REACTION: _by_touch.bind(BURN)},
	Ability.EFFECT_SPORE: {ON_DAMAGE_REACTION: _effect_spore}, Ability.CUTE_CHARM: {ON_DAMAGE_REACTION: _cute_charm},
	Ability.POISON_TOUCH: {ON_DAMAGE_REACTION: _poison_touch}, Ability.ROUGH_SKIN: {ON_DAMAGE_REACTION: _rough_skin},
	Ability.IRON_BARBS: {ON_DAMAGE_REACTION: _rough_skin}, Ability.AFTERMATH: {ON_DAMAGE_REACTION: _aftermath},
	Ability.COLOR_CHANGE: {ON_DAMAGE_END_2: _color_change}, Ability.SYNCHRONIZE: {ON_CONDITION_CONFIRMED: _synchronize},
	Ability.CURSED_BODY: {ON_DAMAGE_REACTION: _cursed_body}, Ability.WEAK_ARMOR: {ON_DAMAGE_REACTION: _weak_armor},
	Ability.JUSTIFIED: {ON_DAMAGE_REACTION: _grows_by.bind([Type.DARK], ATTACK_STAGE)},
	Ability.RATTLED: {ON_DAMAGE_REACTION: _grows_by.bind([Type.DARK, Type.BUG, Type.GHOST], SPEED_STAGE)}, Ability.MUMMY: {ON_DAMAGE_REACTION: _mummy},
	Ability.ILLUSION: {ON_DAMAGE_REACTION: _illusion_struck, ON_GASTRO_ACID_CONFIRMED: _illusion_ends, ON_CHANGE_ABILITY_BEFORE: _illusion_lost},
	Ability.MOXIE: {ON_DAMAGE_END_2: _moxie}, Ability.PICKPOCKET: {ON_DAMAGE_END_6: _pickpocket},
}


static func _is_struck(e: Gen5BattleEvent, mon: int) -> bool: ## In the flesh.
	return e.defender == mon and e.substitute == 0


static func _is_touched(b: Gen5Battle, e: Gen5BattleEvent, mon: int) -> bool:
	return _is_struck(e, mon) and b.has_move_flag(e.move, CONTACT)


static func _steadfast(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.cause == FLINCHED and e.mon == mon:
		b.change_stat(mon, [mon], SPEED_STAGE, 1, {"popup": mon})


static func _simple(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.amount *= 2


static func _contrary(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.amount = -e.amount


static func _defiant(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and not b.are_allies(mon, e.attacker) and e.amount < 0:
		b.change_stat(mon, [mon], ATTACK_STAGE, 2, {"popup": mon, "shows": true})


static func _anger_point(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not _is_struck(e, mon) or e.critical == 0:
		return
	var room: int = 2 * NEUTRAL - b.mons[mon].stat(ATTACK_STAGE)
	if room > 0:
		b.change_stat(mon, [mon], ATTACK_STAGE, room, {"popup": mon, "shows": true, "quiet": true}, [b.SET, 0x1E1, mon])


static func _by_touch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	_catches(b, e, mon, condition, b.usual_condition(condition, mon))


static func _catches(b: Gen5Battle, e: Gen5BattleEvent, mon: int, condition: int, value: int) -> void:
	if _is_touched(b, e, mon) and b.roll_percent(30):
		b.afflict(mon, e.attacker, condition, value, {"popup": mon})


static func _effect_spore(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if _is_struck(e, mon):
		var rolled: int = b.roll(30)
		var condition: int = POISON if rolled > 20 else PARALYSIS if rolled > 10 else SLEEP
		_catches(b, e, mon, condition, b.usual_condition(condition, mon))


static func _cute_charm(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not _is_struck(e, mon) or b.is_over():
		return
	if b.can_attract(b.mons[mon], b.mons[e.attacker]):
		_catches(b, e, mon, ATTRACT, b.usual_condition(ATTRACT, mon))


static func _poison_touch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or e.substitute != 0 or e.blocked != 0 or not b.has_move_flag(e.move, CONTACT) or not b.roll_percent(30):
		return
	b.afflict(mon, e.defender, POISON, b.usual_condition(POISON, mon), {"popup": mon}, [b.SET, 0x1D8, e.defender])


static func _rough_skin(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if _is_touched(b, e, mon) and not b.mons[e.attacker].is_fainted():
		b.hurt(e.attacker, b.mons[e.attacker].part_of_hp(8), [b.SET, 0x1AE, e.attacker], mon)


static func _aftermath(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and b.mons[mon].is_fainted() and b.has_move_flag(e.move, CONTACT):
		b.hurt(e.attacker, b.mons[e.attacker].part_of_hp(4), [b.SET, 0x192, e.attacker], mon, [], true)


static func _color_change(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var own: Gen5Battler = b.mons[mon]
	if mon not in e.targets or b.is_over() or own.is_fainted() or e.type == Type.NONE or own.is_type(e.type):
		return
	b.pop(mon, true)
	b.change_type(mon, [e.type, e.type])
	b.pop(mon, false)


static func _synchronize(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender != mon or e.condition not in [POISON, PARALYSIS, BURN] or e.attacker in [NOBODY, mon]:
		return
	var value: int = e.param if e.condition == POISON and Gen5Condition.is_toxic(e.param) else b.usual_condition(e.condition, mon)
	b.pop(mon, true)
	b.afflict(mon, e.attacker, e.condition, value, {"shows": true})
	b.pop(mon, false)


static func _cursed_body(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not _is_struck(e, mon) or b.is_over() or b.mons[e.attacker].has(DISABLE):
		return
	var number: int = e.original_move
	if number in [Move.NONE, Move.STRUGGLE] or b.lists.has(&"delayed", number) or not b.roll_percent(30):
		return
	var turns: int = DISABLE_TURNS + int(b.mons[e.attacker].has_turn_flag(TURN_ACTED))
	b.afflict(mon, e.attacker, DISABLE, Gen5Condition.turns(turns, number), {"popup": mon})


static func _weak_armor(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var own: Gen5Battler = b.mons[mon]
	if not _is_struck(e, mon) or e.category != PHYSICAL or own.is_fainted():
		return
	if own.can_change(DEFENSE_STAGE, -1) or own.can_change(SPEED_STAGE, 1):
		b.pop(mon, true)
		b.change_stat(mon, [mon], DEFENSE_STAGE, -1, {"shows": true})
		b.change_stat(mon, [mon], SPEED_STAGE, 1, {"shows": true})
		b.pop(mon, false)


static func _grows_by(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, types: Array, stat: int) -> void:
	if _is_struck(e, mon) and e.type in types:
		b.change_stat(mon, [mon], stat, 1, {"popup": mon})


static func _mummy(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not _is_touched(b, e, mon) or b.is_over() or b.mons[e.attacker].ability == Ability.MUMMY:
		return
	b.set_ability(e.attacker, Ability.MUMMY, [b.SET, 0x1CF, e.attacker], NOBODY if b.are_allies(mon, e.attacker) else mon)


static func _drops_disguise(b: Gen5Battle, mon: int) -> void:
	if not b.mons[mon].disguise.is_empty():
		b.break_illusion(mon, [b.SET, 0x1DE, mon])


static func _illusion_struck(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if _is_struck(e, mon):
		_drops_disguise(b, mon)


static func _illusion_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_drops_disguise(b, mon)


static func _illusion_lost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.new_ability != hook.id:
		_drops_disguise(b, mon)


static func _moxie(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	for target: int in e.targets:
		if b.mons[target].is_fainted():
			b.change_stat(mon, [mon], ATTACK_STAGE, 1, {"popup": mon})


static func _pickpocket(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if mon not in e.targets or b.cannot_trade(mon, e.attacker) or not b.has_move_flag(e.move, CONTACT):
		return
	var held: int = b.mons[e.attacker].item
	if b.mons[mon].item == 0 and held != 0:
		b.swap_items(mon, e.attacker, [[b.SET, 0x1CC, e.attacker, held]], mon)
