class_name Gen5BattleGear
extends Gen5BattleChanges

## What a Pokémon in battle holds, what it is, and what weighs on the places, the sides and the field. The
## methods that end with [method done] are orders a rule can give, as in [Gen5BattleChanges].

const MOVE_WEATHER_TURNS: int = 5
const WEATHER_EFFECTS: Array[int] = [0x26B, 0x26B, 0x268, 0x269, 0x26A]
const WEATHER_TEXTS: Array[int] = [0x54, 0x54, 0x55, 0x57, 0x56]
const CONSUMED_BY_USE: StringName = &"consumable"
const SIDE_MOST: Dictionary = {SPIKES: 3, TOXIC_SPIKES: 2} ## Layers; others have one.
const SIDE_END: Dictionary = { ## What is said when each ends, for the player's side.
	REFLECT: 0x7E, LIGHT_SCREEN: 0x82, SAFEGUARD: 0x86, MIST: 0x8A, TAILWIND: 0x8E, LUCKY_CHANT: 0x92, SPIKES: 0x96, TOXIC_SPIKES: 0x9A,
	STEALTH_ROCK: 0x9E, RAINBOW: 0xA6, SEA_OF_FIRE: 0xAA, SWAMP: 0xAE,
}
const FIELD_END: Dictionary = {TRICK_ROOM: 0x74, GRAVITY: 0x76, WONDER_ROOM: 0xB3, MAGIC_ROOM: 0xB5}
const BROUGHT_DOWN: int = 0x43B


func change_item(mon: Gen5Battler, to: int, eaten: bool) -> void: ## `ServerControl_ChangeHeldItem`.
	var had: int = mon.item
	var event := Gen5BattleEvent.of(mon.id)
	event.item = to
	_tell_apart(ON_ITEM_SET_DECIDE, event)
	if to == 0:
		mon.set_flag(STAYS_ITEM_LOST)
	remove_item(mon)
	mon.item = to
	if to != 0:
		add_item(mon)
	_tell_apart(ON_ITEM_SET_FIXED, Gen5BattleEvent.of(mon.id))
	if eaten:
		mon.consume_item(had)
		mon.set_turn_flag(TURN_ITEM_USED)


func eat_item(mon: Gen5Battler) -> bool: ## `ServerControl_UseHeldItem`: whether what it holds did anything.
	var number: int = mon.item
	if not is_out(mon.id):
		return false
	var outer: int = open()
	var event := Gen5BattleEvent.of(mon.id)
	event.item = number
	var out: bool = ask(ON_CHECK_HELD_ITEM_FAIL, event, &"fail") == 0
	if out:
		var row: int = reserve()
		var before: int = open(number)
		tell(ON_USE_ITEM, Gen5BattleEvent.of(mon.id))
		out = outcome() == 2
		close(before)
		if out:
			fill(row, "item_used", _item_row(mon, number))
			if item(number).get(CONSUMED_BY_USE, false):
				change_item(mon, 0, true)
	close(outer)
	return out


func _item_row(mon: Gen5Battler, number: int) -> Dictionary:
	return {"battler": place_held(mon.id), "number": mon.id, "item": number}


func show_item_used(mon: int) -> bool:
	if not is_out(mon):
		return done(false)
	show_item(mons[mon])
	return done(true)


func use_item(mon: int, unless_full: bool = false, even_down: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	if target.is_fainted() and not even_down or unless_full and target.is_full():
		return done(false)
	return done(eat_item(target))


func use_as_own(mon: int, number: int, by: int) -> bool: ## What Bug Bite or Fling makes of somebody's item.
	var target: Gen5Battler = mons[mon]
	if target.is_fainted():
		return done(false)
	var hook: Gen5BattleHook = add_item(target, number, true)
	if hook == null:
		return done(false)
	var row: int = reserve()
	var before: int = open()
	var event := Gen5BattleEvent.by(by, NOBODY)
	event.mon = mon
	tell(ON_USE_TEMP_ITEM, event, OF_ALL, true)
	if outcome() == 2:
		fill(row, "item_used", _item_row(target, number))
	close(before)
	remove_hook(hook)
	return done(true)


func consume_item(mon: int, text: Array = [], unseen: bool = false) -> bool:
	if not unseen:
		show_item(mons[mon])
		say(text)
	change_item(mons[mon], 0, true)
	return done(true)


func _keeps_item(mon: Gen5Battler, offered: int) -> bool:
	var event := Gen5BattleEvent.of(mon.id)
	event.item = offered
	var before: int = open()
	var out: bool = ask(ON_CHECK_ITEM_SET, event, &"fail") != 0
	close(before)
	if out:
		_tell_apart(ON_ITEM_SET_FAILED, Gen5BattleEvent.of(mon.id))
	return out


## Puts an item in somebody's hands, or nothing. [param forgets] are those whose last used item is forgotten.
func set_item(by: int, mon: int, number: int, text: Array = [], popup: int = NOBODY, forgets: Array = []) -> bool:
	var target: Gen5Battler = mons[mon]
	if by != mon and _keeps_item(target, number):
		return done(false)
	_pop(popup, true)
	say(text)
	change_item(target, number, false)
	_pop(popup, false)
	for other: int in forgets:
		mons[other].used_item = 0
	item_reaction(target, REACT_ANY)
	return done(true)


func swap_items(by: int, other: int, texts: Array, popup: int = NOBODY) -> bool:
	var first: Gen5Battler = mons[by]
	var second: Gen5Battler = mons[other]
	var first_item: int = first.item
	var second_item: int = second.item
	if _keeps_item(second, first_item):
		return done(false)
	_pop(popup, true)
	texts.map(say)
	_pop(popup, false)
	change_item(first, second_item, false)
	change_item(second, first_item, false)
	item_reaction(first, REACT_ANY)
	item_reaction(second, REACT_ANY)
	return done(true)


func set_ability(mon: int, to: int, text: Array = [], popup: int = NOBODY, by_force: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	var had: int = target.ability
	if had == Ability.MULTITYPE or target.is_fainted() or had == to and not by_force:
		return done(false)
	_pop(popup, true)
	put("ability_changed", {"battler": place_held(mon), "number": mon, "ability": to})
	say(text)
	_tell_ability(ON_CHANGE_ABILITY_BEFORE, mon, had, to)
	remove_ability(target)
	target.ability = to
	add_ability(target)
	reveal_ability(target)
	show_ability(target, false)
	if had != to:
		_tell_apart(ON_CHANGE_ABILITY_AFTER, Gen5BattleEvent.of(mon))
	_pop(popup, false)
	_after_losing(target, had)
	return done(true)


func _tell_ability(moment: int, mon: int, had: int, to: int) -> void:
	var event := Gen5BattleEvent.of(mon)
	event.old_ability = had
	event.new_ability = to
	_tell_apart(moment, event)


func _after_losing(mon: Gen5Battler, had: int) -> void: ## Items it kept from being used are so no more.
	if mon.has(GASTRO_ACID):
		return
	if had == Ability.KLUTZ:
		item_reaction(mon, REACT_ANY)
	elif had == Ability.UNNERVE:
		unnerve_over(mon)


func swap_abilities(first: Gen5Battler, second: Gen5Battler) -> bool: ## Skill Swap.
	var own: int = first.ability
	var other: int = second.ability
	if own == other or lists.has(&"skill_swap", own) or lists.has(&"skill_swap", other):
		say_failed()
		return false
	frame.worked = true
	put("abilities_swapped", {
		"battler": place_held(first.id), "number": first.id, "ability": other, "target": place_held(second.id), "target_number": second.id,
		"target_ability": own,
	})
	say([SET, 0x1FC, first.id])
	_tell_ability(ON_CHANGE_ABILITY_BEFORE, first.id, own, other)
	_tell_ability(ON_CHANGE_ABILITY_BEFORE, second.id, other, own)
	for mon: Gen5Battler in [first, second]:
		remove_ability(mon)
	first.ability = other
	second.ability = own
	if not are_allies(first.id, second.id):
		reveal_ability(first)
		reveal_ability(second)
	for mon: Gen5Battler in [first, second]:
		add_ability(mon)
	for mon: Gen5Battler in [first, second]:
		show_ability(mon, false)
	for mon: Gen5Battler in [first, second]:
		_tell_apart(ON_CHANGE_ABILITY_AFTER, Gen5BattleEvent.of(mon.id))
	_after_losing(first, own)
	_after_losing(second, other)
	return true


func change_type(mon: int, types: Array, quiet: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	if not is_out(mon) or target.is_fainted() or target.species == Gen5Mon.ARCEUS:
		return done(false)
	target.types = types.duplicate()
	if not quiet and types[0] == types[1]:
		say([SET, 0x380, mon, types[0]])
	return done(true)


func set_weight(mon: int, weight: int, text: Array = []) -> bool:
	mons[mon].weight = maxi(1, weight)
	say(text)
	return done(true)


func spend_pp(mon: int, slot: int, amount: int, text: Array = [], even_down: bool = false) -> bool:
	var target: Gen5Battler = mons[mon]
	if target.is_fainted() and not even_down or not use_pp(target, slot, amount):
		return done(false)
	say(text)
	var event := Gen5BattleEvent.of(mon)
	event.slot = slot
	if ask(ON_DECREMENT_PP, event) != 0:
		eat_item(target)
	return done(true)


func learn_for_now(mon: int, slot: int, number: int, most: int, for_good: bool = false) -> bool: ## Mimic, and Sketch for good.
	mons[mon].set_move(slot, number, most, for_good)
	return done(true)


func change_form(mon: int, to: int, text: Array = [], popup: int = NOBODY) -> bool:
	var target: Gen5Battler = mons[mon]
	if target.is_fainted() or target.transformed or target.form == to:
		return done(false)
	_pop(popup, true)
	target.change_form(to)
	put("form", {"battler": place_held(mon), "number": mon, "mon": look(target)})
	say(text)
	_pop(popup, false)
	return done(true)


func transform(mon: int, into: int, text: Array = [], popup: int = NOBODY) -> bool:
	var user: Gen5Battler = mons[mon]
	var target: Gen5Battler = mons[into]
	var had: int = user.ability
	if not user.disguise.is_empty() or not target.disguise.is_empty() or user.is_hidden() or not user.transform(target):
		return done(false)
	_pop(popup, true)
	remove_moves(user)
	remove_ability(user)
	add_ability(user)
	put("transform", {"battler": place_held(mon), "number": mon, "target": place_held(into), "mon": look(user)})
	say(text)
	_pop(popup, false)
	if had != user.active_ability():
		_tell_apart(ON_CHANGE_ABILITY_AFTER, Gen5BattleEvent.of(mon))
	return done(true)


func break_illusion(mon: int, text: Array = []) -> bool:
	var target: Gen5Battler = mons[mon]
	if not is_out(mon) or target.disguise.is_empty():
		return done(false)
	target.disguise = {}
	put("illusion_broken", {"battler": place_held(mon), "number": mon, "mon": look(target), "panel": panel(target)})
	say(text)
	return done(true)


func make_substitute(mon: Gen5Battler) -> bool:
	if mon.substitute != 0:
		say([SET, 0x314, mon.id])
		return false
	var cost: int = mon.part_of_hp(4)
	if mon.hp <= cost:
		say([STD, 0x7B])
		return false
	mon.lose_hp(cost)
	show_hp(mon)
	item_reaction(mon, REACT_HP)
	mon.set_substitute(cost)
	show_substitute(mon)
	say([SET, 0x311, mon.id])
	return true


func show_substitute(mon: Gen5Battler) -> void:
	put("substitute", {"battler": place_held(mon.id), "number": mon.id, "on": mon.substitute != 0})


func break_substitute(mon: Gen5Battler) -> void:
	say([SET, 0x31A, mon.id])
	mon.substitute = 0
	show_substitute(mon)


func can_change_weather(to: int, turns: int) -> bool:
	return to != weather or turns == FOR_GOOD and weather_turns != FOR_GOOD


func set_weather(to: int, turns: int) -> void:
	weather = to
	weather_turns = turns
	put("weather", {"weather": to, "effect": WEATHER_EFFECTS[to]})
	say([STD, WEATHER_TEXTS[to]])
	weather_changed(to)


func weather_changed(to: int) -> void:
	var event := Gen5BattleEvent.new()
	event.weather = to
	var before: int = open()
	tell(ON_WEATHER_CHANGE, event)
	if event.fail == 0:
		tell(ON_AFTER_WEATHER_CHANGE, event)
	close(before)


func weather_from_move(mon: Gen5Battler, to: int) -> bool:
	var event := Gen5BattleEvent.by(mon.id, NOBODY)
	event.weather = to
	var turns: int = MOVE_WEATHER_TURNS + ask(ON_MOVE_WEATHER_TURNS, event, &"turns")
	if not can_change_weather(to, turns):
		return false
	set_weather(to, turns)
	return true


func change_weather(to: int, turns: int, text: Array = [], popup: int = NOBODY) -> bool:
	if not can_change_weather(to, turns):
		return done(false)
	_pop(popup, true)
	set_weather(to, turns)
	say(text)
	_pop(popup, false)
	return done(true)


func hold_weather(text: Array, popup: int) -> bool: ## Cloud Nine and Air Lock.
	_pop(popup, true)
	say(text)
	_tell_apart(ON_NOTIFY_AIR_LOCK, Gen5BattleEvent.new())
	_pop(popup, false)
	return done(true)


func add_side(by: int, side: int, effect: int, value: int, text: Array = []) -> bool:
	var event := Gen5BattleEvent.of(by)
	event.side = side
	event.effect = effect
	event.param = value
	tell(ON_CHECK_SIDE_EFFECT_PARAM, event)
	var had: Effect = sides[side][effect]
	if had == null:
		var made := Effect.new()
		made.value = event.param
		made.hook = add_hook(OF_SIDE, effect, side, Gen5PlaceRules.of_side(effect), 2)
		sides[side][effect] = made
	elif had.layers < int(SIDE_MOST.get(effect, 1)):
		had.layers += 1
	else:
		return done(false)
	say(text)
	return done(true)


func _drop_side(side: int, effect: int) -> void:
	remove_hook((sides[side][effect] as Effect).hook)
	sides[side][effect] = null
	if SIDE_END.has(effect):
		say([STD, SIDE_END[effect], side])


func remove_sides(side: int, effects: Array) -> bool:
	var out: bool = false
	for effect: int in SIDE_EFFECTS:
		if effect in effects and has_side(side, effect):
			_drop_side(side, effect)
			out = true
	return done(out)


func pass_side_turns() -> void:
	for side: int in 2:
		for effect: int in SIDE_EFFECTS:
			var here: Effect = sides[side][effect]
			if here != null and Gen5Condition.kind(here.value) == Gen5Condition.TURNS:
				here.turns += 1
				if here.turns >= Gen5Condition.turns_of(here.value):
					_drop_side(side, effect)


func add_field(effect: int, value: int, text: Array = [], joins: bool = false) -> bool:
	var mon: int = Gen5Condition.mon_of(value)
	if not has_field(effect):
		var made := Effect.new()
		made.value = value
		if mon != NOBODY:
			made.mons.append(mon)
		field[effect] = made
		made.hook = add_hook(OF_FIELD, effect, 0, Gen5PlaceRules.of_field(effect), 3)
	elif joins and mon != NOBODY:
		if mon not in field[effect].mons:
			field[effect].mons.append(mon)
	else:
		return done(false)
	say(text)
	return done(true)


func _drop_field(effect: int) -> void:
	remove_hook(field[effect].hook)
	field[effect] = null
	if FIELD_END.has(effect):
		say([STD, FIELD_END[effect]])
	if effect == MAGIC_ROOM:
		for mon: Gen5Battler in by_speed():
			if mon.can_battle():
				item_reaction(mon, REACT_ANY)


func by_speed(whom: Array[Gen5Battler] = fighters()) -> Array[Gen5Battler]: ## The fastest first, equals in a random order.
	var out: Array[Gen5Battler] = whom.duplicate()
	var speeds: Dictionary = {}
	for mon: Gen5Battler in out:
		speeds[mon.id] = speed_of(mon, true)
	for index: int in out.size():
		for other: int in range(index + 1, out.size()):
			var mine: int = speeds[out[index].id]
			var its: int = speeds[out[other].id]
			if mine < its or mine == its and random.below(2) != 0:
				var held: Gen5Battler = out[index]
				out[index] = out[other]
				out[other] = held
	return out


func remove_field(effect: int) -> bool:
	if not has_field(effect):
		return done(false)
	_drop_field(effect)
	return done(true)


func pass_field_turns() -> void:
	for effect: int in range(TRICK_ROOM, FIELD_EFFECTS):
		if has_field(effect):
			var turns: int = Gen5Condition.turns_of(field[effect].value)
			field[effect].turns += 1
			if turns != 0 and field[effect].turns >= turns:
				_drop_field(effect)


func has_place(effect: int, place: int) -> bool:
	return hook_of(OF_POSITION, place, effect) != null


func add_place(by: int, place: int, effect: int, values: Array = []) -> bool: ## One of [Gen5PlaceRules]'s, such as a Wish that waits.
	if has_place(effect, place):
		return done(false)
	var hook: Gen5BattleHook = add_hook(OF_POSITION, effect, place, Gen5PlaceRules.of_place(effect), 1)
	for index: int in values.size():
		hook.work[index] = values[index]
	hook.work[KEPT] = by
	return done(true)


func bring_down_all() -> bool: ## Gravity takes hold.
	for number: int in standing(EVERYONE, 0):
		var mon: Gen5Battler = mons[number]
		var fell: bool = come_down(number, STAYS_FLYING)
		fell = is_lifted(mon) or fell
		for condition: int in [MAGNET_RISE, TELEKINESIS]:
			if mon.has(condition):
				end_condition(mon, condition)
				fell = true
		if fell:
			say([SET, BROUGHT_DOWN, number])
	return done(true)


func show_at(effect: int, from: int, to: int = NOWHERE, text: Array = []) -> bool:
	show_effect(effect, from, to)
	say(text)
	return done(true)


func baton_pass(from: int, to: int) -> bool:
	var source: Gen5Battler = mons[from]
	var target: Gen5Battler = mons[to]
	if source.has(GASTRO_ACID):
		tell(ON_GASTRO_ACID_CONFIRMED, Gen5BattleEvent.of(to), OF_ALL, true)
	target.take_baton(source)
	if target.substitute != 0:
		show_substitute(target)
	return done(true)


func set_anim_index(index: int) -> bool:
	frame.anim_index = index
	return done(true)


func show_move_anyway() -> bool: ## Though nothing came of it.
	frame.worked = true
	return done(true)
