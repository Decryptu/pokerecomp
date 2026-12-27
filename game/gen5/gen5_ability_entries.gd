class_name Gen5AbilityEntries
extends Gen5BattleIds

## The abilities that act as their holder comes in, when the weather turns, and as a turn or a stay ends
## (`hand_tokusei.c`).

const CHERRIM: int = 421
const CASTFORM: int = 351
const DARMANITAN: int = 555
const CASTFORMS: Dictionary = {SUN: 1, RAIN: 2, HAIL: 3} ## Its form by weather.
const RETALIATIONS: Array[int] = [Move.COUNTER, Move.MIRROR_COAT, Move.METAL_BURST]
const ZEN_TEXTS: Array[int] = [0xBA, 0xB9]
const MOODS: int = 7 ## Stats that Moody may change.
const MOST_PAIRS: int = 0x54

static var rules: Dictionary = {
	Ability.INTIMIDATE: {ON_MEMBER_IN: _intimidate, ON_CHANGE_ABILITY_AFTER: _intimidate},
	Ability.DOWNLOAD: {ON_MEMBER_IN: _download, ON_CHANGE_ABILITY_AFTER: _download},
	Ability.FOREWARN: {ON_MEMBER_IN: _forewarn, ON_CHANGE_ABILITY_AFTER: _forewarn},
	Ability.ANTICIPATION: {ON_MEMBER_IN: _anticipation, ON_CHANGE_ABILITY_AFTER: _anticipation},
	Ability.FRISK: {ON_MEMBER_IN: _frisk, ON_CHANGE_ABILITY_AFTER: _frisk}, Ability.TRACE: {ON_MEMBER_IN: _trace},
	Ability.IMPOSTER: {ON_MEMBER_IN: _imposter},
	Ability.PRESSURE: {ON_MEMBER_IN: _pressure_enters, ON_CHANGE_ABILITY_AFTER: _pressure_enters, ON_CALCULATION_PP_DECREMENT: _pressure},
	Ability.DRIZZLE: _bringer(RAIN), Ability.DROUGHT: _bringer(SUN), Ability.SAND_STREAM: _bringer(SANDSTORM), Ability.SNOW_WARNING: _bringer(HAIL),
	Ability.AIR_LOCK: {ON_MEMBER_IN: _air_lock, ON_GET_WEATHER: _no_weather}, Ability.CLOUD_NINE: {ON_MEMBER_IN: _air_lock, ON_GET_WEATHER: _no_weather},
	Ability.FLOWER_GIFT: {
		ON_MEMBER_IN_COMPLETE: _blossoms, ON_ROTATION_IN: _blossoms, ON_CHANGE_ABILITY_AFTER: _blossoms_own, ON_AFTER_WEATHER_CHANGE: _blossom_turns,
		ON_GASTRO_ACID_CONFIRMED: _closes_own, ON_NOTIFY_AIR_LOCK: _closes, ON_ACTION_END: _blossom_turns, ON_TURN_CHECK_DONE: _blossom_turns,
		ON_CHANGE_ABILITY_BEFORE: _closes_for_another, ON_ATTACK_POWER: _flower_power, ON_TARGET_DEFENSE: _flower_defense,
	},
	Ability.FORECAST: {
		ON_MEMBER_IN_COMPLETE: _forecast, ON_ROTATION_IN: _forecast, ON_CHANGE_ABILITY_AFTER: _forecast_own, ON_CHANGE_ABILITY_BEFORE: _clears_for_another,
		ON_GASTRO_ACID_CONFIRMED: _clears_own, ON_NOTIFY_AIR_LOCK: _clears, ON_ACTION_END: _forecast_turns, ON_TURN_CHECK_DONE: _forecast_turns,
		ON_AFTER_WEATHER_CHANGE: _forecast_turns,
	},
	Ability.ZEN_MODE: {ON_TURN_CHECK_DONE: _zen_mode, ON_GASTRO_ACID_CONFIRMED: _zen_ends, ON_CHANGE_ABILITY_BEFORE: _zen_ends},
	Ability.ICE_BODY: {ON_CHECK_WEATHER_DAMAGE: _thrives_in.bind(HAIL)}, Ability.RAIN_DISH: {ON_CHECK_WEATHER_DAMAGE: _thrives_in.bind(RAIN)},
	Ability.HYDRATION: {ON_TURN_CHECK_BEGIN: _hydration}, Ability.SHED_SKIN: {ON_TURN_CHECK_BEGIN: _shed_skin}, Ability.HEALER: {ON_TURN_CHECK_BEGIN: _healer},
	Ability.POISON_HEAL: {ON_CONDITION_DAMAGE: _poison_heal}, Ability.SPEED_BOOST: {ON_TURN_CHECK_END: _speed_boost},
	Ability.MOODY: {ON_TURN_CHECK_END: _moody}, Ability.BAD_DREAMS: {ON_TURN_CHECK_END: _bad_dreams}, Ability.PICKUP: {ON_TURN_CHECK_END: _pickup},
	Ability.HARVEST: {ON_TURN_CHECK_END: _harvest}, Ability.NATURAL_CURE: {ON_SWITCH_OUT: _natural_cure}, Ability.REGENERATOR: {ON_SWITCH_OUT: _regenerator},
}


static func _foes(b: Gen5Battle, mon: int) -> Array[int]: ## Everyone against it, however far.
	var out: Array[int] = []
	for other: Gen5Battler in b.fighters():
		if not b.are_allies(mon, other.id):
			out.append(other.id)
	return out


static func _intimidate(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var foes: Array[int] = b.standing(b.NEAR_FOES, b.place_of(mon))
	if e.mon == mon and not foes.is_empty():
		b.pop(mon, true)
		b.change_stat(mon, foes, ATTACK_STAGE, -1, {"shows": true})
		b.pop(mon, false)


static func _download(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var foes: Array[int] = _foes(b, mon)
	if e.mon != mon or foes.is_empty():
		return
	var gap: int = 0
	for foe: int in foes:
		gap += b.mons[foe].stat(DEFENSE) - b.mons[foe].stat(SP_DEFENSE)
	b.change_stat(mon, [mon], SP_ATTACK_STAGE if gap >= 0 else ATTACK_STAGE, 1, {"popup": mon})


static func _threat(b: Gen5Battle, number: int) -> int: ## How strong Forewarn takes a move for.
	var spec: Gen5MoveSpec = b.move(number)
	if spec.category == STATUS or spec.power != 1:
		return spec.power if spec.category != STATUS else 1
	if spec.quality == OHKO:
		return 150
	return 120 if number in RETALIATIONS else 80


static func _forewarn(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var best: int = 0
	var found: Array = []
	for foe: int in _foes(b, mon):
		for slot: int in b.mons[foe].move_count:
			var number: int = b.mons[foe].slots[slot].id
			var worth: int = _threat(b, number)
			if worth > best:
				found.clear()
				best = worth
			if worth == best:
				found.append([foe, number])
	if not found.is_empty():
		b.announce([b.SET, 0x1B1] + found[b.roll(found.size())], mon)


static func _anticipation(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and _foes(b, mon).any(func(foe: int) -> bool: return _frightens(b, b.mons[foe], b.mons[mon])):
		b.announce([b.SET, 0x1B4, mon], mon)


static func _frightens(b: Gen5Battle, foe: Gen5Battler, own: Gen5Battler) -> bool:
	for slot: int in foe.move_count:
		var spec: Gen5MoveSpec = b.move(foe.slots[slot].id)
		if spec.quality == OHKO or spec.power != 0 and b.type_worth(spec.type, own.current_types()) > NORMAL_DAMAGE:
			return true
	return false


static func _frisk(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var held: Array = _foes(b, mon).map(func(foe: int) -> int: return b.mons[foe].item).filter(func(item: int) -> bool: return item != 0)
	if not held.is_empty():
		b.announce([b.SET, 0x1B7, mon, held[b.roll(held.size())]], mon)


static func _trace(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void: ## It waits for someone it can copy.
	var target: int = NOBODY
	if e.mon == mon:
		var able: Array = b.standing(b.NEAR_FOES, b.place_of(mon)).filter(func(foe: int) -> bool: return b.lists.can_be_copied(b.mons[foe].ability))
		if able.is_empty():
			hook.work[0] = 1
		else:
			target = able[0 if able.size() == 1 else b.roll(able.size())]
	elif not b.are_allies(e.mon, mon) and hook.work[0] == 1 and b.is_out(e.mon):
		var near: bool = b.style != TRIPLE or e.mon in b.standing(b.NEAR_FOES, b.place_of(mon))
		if near and b.lists.can_be_copied(b.mons[e.mon].ability):
			target = e.mon
	if target != NOBODY:
		var ability: int = b.mons[target].ability
		b.set_ability(mon, ability, [b.SET, 0x17D, target, ability], mon)


static func _imposter(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon or b.mons[mon].is_fainted():
		return
	var target: int = b.holder_id(b.facing(b.place_held(mon)))
	if target != NOBODY and not b.mons[target].is_fainted():
		b.transform(mon, target, [b.SET, 0x284, mon, target], mon)


static func _pressure_enters(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.announce([b.SET, 0x1E7, mon], mon)


static func _pressure(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if not b.are_allies(e.attacker, mon) and (mon in e.targets or b.move(e.move).quality == FIELD_MOVE or b.lists.has(&"pressure", e.move)):
		e.amount += 1


static func _bringer(weather: int) -> Dictionary:
	return {ON_MEMBER_IN: _brings.bind(weather), ON_CHANGE_ABILITY_AFTER: _brings.bind(weather)}


static func _brings(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, weather: int) -> void:
	if e.mon == mon:
		b.change_weather(weather, b.FOR_GOOD, [], mon)


static func _air_lock(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.hold_weather([b.STD, 0x5E], mon)


static func _no_weather(_b: Gen5Battle, e: Gen5BattleEvent, _mon: int, _hook: Gen5BattleHook) -> void:
	e.claim(&"fail")


static func _takes_form(b: Gen5Battle, mon: int, species: int, form: int, pops: bool) -> void:
	if b.mons[mon].species == species and b.mons[mon].form != form:
		b.change_form(mon, form, [b.SET, 0xDE, mon], mon if pops else NOBODY)


static func _blossoms(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if b.mons[mon].species == CHERRIM:
		_takes_form(b, mon, CHERRIM, int(b.weather_now() == SUN), true)
		hook.work[0] = 1


static func _blossoms_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_blossoms(b, e, mon, hook)


static func _blossom_turns(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		_blossoms(b, e, mon, hook)


static func _closes(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		_takes_form(b, mon, CHERRIM, 0, false)


static func _closes_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_closes(b, e, mon, hook)


static func _closes_for_another(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.new_ability != hook.id:
		_closes(b, e, mon, hook)


static func _is_lit(b: Gen5Battle, mon: int, whom: int) -> bool:
	return b.mons[mon].species == CHERRIM and b.weather_now() == SUN and b.are_allies(mon, whom)


static func _flower_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.move(e.move).category == PHYSICAL and _is_lit(b, mon, e.attacker):
		e.scale(X1_5)


static func _flower_defense(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.category == SPECIAL and _is_lit(b, mon, e.defender):
		e.scale(X1_5)


static func _forecast(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	_takes_form(b, mon, CASTFORM, CASTFORMS.get(b.weather_now(), 0), true)
	hook.work[0] = 1


static func _forecast_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_forecast(b, e, mon, hook)


static func _forecast_turns(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		_forecast(b, e, mon, hook)


static func _clears(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0:
		_takes_form(b, mon, CASTFORM, 0, false)


static func _clears_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_takes_form(b, mon, CASTFORM, 0, false)


static func _clears_for_another(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.new_ability != hook.id:
		_takes_form(b, mon, CASTFORM, 0, false)


static func _zen_mode(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var own: Gen5Battler = b.mons[mon]
	var form: int = int(own.hp <= own.max_hp / 2)
	if own.species == DARMANITAN and own.form != form:
		b.change_form(mon, form, [b.STD, ZEN_TEXTS[form]], mon)


static func _zen_ends(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].species == DARMANITAN:
		b.change_form(mon, 0, [b.STD, ZEN_TEXTS[0]])


static func _thrives_in(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, weather: int) -> void:
	if e.weather == weather and e.mon == mon:
		b.heal(mon, b.mons[mon].part_of_hp(16), [], mon)
		e.claim(&"fail")


static func _hydration(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].status() != 0 and b.weather_now() == RAIN:
		b.pop(mon, true)
		b.cure([mon], ANY_STATUS)
		b.pop(mon, false)


static func _shed_skin(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].status() != 0 and b.roll_percent(33):
		b.cure([mon], ANY_STATUS, mon)


static func _healer(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	for ally: int in b.standing(b.NEAR_ALLIES, b.place_held(mon)):
		if ally != mon and b.mons[ally].status() != 0 and b.roll_percent(30):
			b.cure([ally], ANY_STATUS, mon)


static func _poison_heal(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.condition == POISON:
		e.damage = 0
		b.heal(mon, b.mons[mon].part_of_hp(8), [], mon)


static func _speed_boost(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].has_flag(STAYS_ACTED):
		b.change_stat(mon, [mon], SPEED_STAGE, 1, {"popup": mon})


static func _moody(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var picked: Array[int] = _mood(b, b.mons[mon])
	b.pop(mon, true)
	if picked[0] != 0:
		b.change_stat(mon, [mon], picked[0], 2)
	if picked[1] != 0:
		b.change_stat(mon, [mon], picked[1], -1)
	b.pop(mon, false)


static func _mood(b: Gen5Battle, own: Gen5Battler) -> Array[int]: ## The stat that goes up, the one that goes down.
	var ups: Array = range(1, MOODS + 1).filter(func(stat: int) -> bool: return own.can_change(stat, 1))
	var downs: Array = range(1, MOODS + 1).filter(func(stat: int) -> bool: return own.can_change(stat, -1))
	if ups.is_empty():
		return [0, downs[b.roll(downs.size())] if not downs.is_empty() else 0]
	if downs.is_empty():
		return [ups[b.roll(ups.size())], 0]
	var pairs: Array = []
	for up: int in ups:
		for down: int in downs:
			if up != down:
				pairs.append([up, down])
	return Array(pairs[b.roll(mini(pairs.size(), MOST_PAIRS))], TYPE_INT, &"", null)


static func _bad_dreams(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var asleep: Array = b.standing(b.NEAR_FOES, b.place_of(mon)).filter(func(foe: int) -> bool: return b.mons[foe].has(SLEEP))
	if asleep.is_empty():
		return
	b.pop(mon, true)
	for foe: int in asleep:
		b.hurt(foe, b.mons[foe].part_of_hp(8), [b.SET, 0x1E4, foe])
	b.pop(mon, false)


static func _pickup(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon or b.mons[mon].item != 0:
		return
	var near: Array = b.standing(b.NEAR_OTHERS, b.place_of(mon)).filter(func(other: int) -> bool:
		return b.mons[other].has_turn_flag(TURN_ITEM_USED) and b.mons[other].used_item != 0)
	if not near.is_empty():
		var other: int = near[b.roll(near.size())]
		var found: int = b.mons[other].used_item
		b.set_item(mon, mon, found, [b.SET, 0x1EA, mon, found], mon, [other])


static func _harvest(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon or b.mons[mon].item != 0 or not b.is_berry(b.mons[mon].used_item):
		return
	if b.weather_now() == SUN or b.roll_percent(50):
		var berry: int = b.mons[mon].used_item
		b.set_item(mon, mon, berry, [b.SET, 0x1DB, mon, berry], mon, [mon])


static func _natural_cure(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.mons[mon].status() != 0:
		b.wake(b.mons[mon], 0, false)


static func _regenerator(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var own: Gen5Battler = b.mons[mon]
	if e.mon == mon and not own.is_fainted() and not own.is_full():
		b.change_hp({mon: mini(own.part_of_hp(3), own.max_hp - own.hp)}, false, false)
