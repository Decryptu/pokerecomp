class_name Gen5BattleThink
extends Gen5BattleAi

## What those the player does not lead order: an item, a change, a turn of the three, or the move and
## the target [Gen5BattleAi] rates best (`client.c`, `ai_trainer_ai.c`).

const AI_ROAMS: int = 0x800 ## The flags of wild Pokémon; a trainer has their own.
const AI_WILD_PAIR: int = 0x80
const NO_POWER: int = 60 ## What a move is worth whose power is not a true one.

var _reserved_slots: Array[int] = [] ## Whom the others of this client already call.


func think(client: Client) -> Array[Action]:
	var out: Array[Action] = []
	client_random = client.dice
	_reserved_slots = []
	for slot: int in client.cover:
		if slot < client.party.size():
			out.append_array(_think_for(client, client.party[slot]))
	return out


func ai_flags_of(client: Client) -> int:
	if type == WILD:
		return AI_ROAMS if bool(setup.get("roaming", false)) else AI_WILD_PAIR if style == DOUBLES else 0
	return int(client.trainer.get("ai_flags", 0))


func _think_for(client: Client, mon: Gen5Battler) -> Array[Action]:
	var forced: Action = forced_act(mon)
	if forced != null:
		return [forced]
	var chosen: int = _item_for(client, mon)
	if chosen != 0:
		var act: Action = order_of(mon, ACT_ITEM)
		act.item = chosen
		act.slot = client.party.find(mon)
		return [act]
	var next: int = _change_from(client, mon) if type != WILD else -1
	if next >= 0:
		_reserved_slots.append(next)
		return [change_for(mon, client.id, client.party.find(mon), next)]
	if style != ROTATION:
		return [_move_for(client, mon)]
	return _turn_or_stay(client, mon)


func _turn_or_stay(client: Client, front: Gen5Battler) -> Array[Action]: ## Any of the three that stands, by chance.
	var sides: Array[int] = [1]
	for turned: int in [2, 3]:
		if ROTATION_IN[turned] < client.party.size() and not client.party[ROTATION_IN[turned]].is_fainted():
			sides.append(turned)
	var side: int = sides[client_random.below(sides.size())]
	if side == 1:
		return [_move_for(client, front)]
	var turning: Action = order_of(front, ACT_ROTATE)
	turning.slot = side
	return [turning, _move_for(client, client.party[ROTATION_IN[side]])]


func _move_for(client: Client, mon: Gen5Battler) -> Action:
	if mon.has(MOVE_LOCK):
		var number: int = mon.condition_param(MOVE_LOCK)
		client.dice.value = random.value # The console keeps the battle's there meanwhile.
		return fight(mon, number, foreseen_place(mon, number))
	var usable: Array[int] = selectable_slots(mon)
	if usable.is_empty():
		return struggle(mon)
	ai_own = mon
	ai_from = place_held(mon.id)
	ai_flees = false
	ai_turn_random = script_random.below(256)
	var picked: Array[int] = _pick_against(ai_flags_of(client), usable) if style in [SINGLE, ROTATION] else _pick_among(ai_flags_of(client), usable)
	if picked[0] == FLEES:
		return order_of(mon, ACT_ESCAPE)
	return fight(mon, mon.slots[picked[0]].id, picked[1])


func _pick_against(flags: int, usable: Array[int]) -> Array[int]: ## `[slot, target]` against the one in front, or any of a rotation's three.
	_look_at(ai_from ^ 1)
	if style == ROTATION:
		var foes: Array = range(PLACES).filter(func(at: int) -> bool: return at & 1 != ai_from & 1 and holder(at) != null and not holder(at).is_fainted())
		_look_at(foes[script_random.below(foes.size())])
	ai_score(flags, usable)
	return [FLEES if ai_flees else _best_slot(), ai_to if style == SINGLE else 0]


func _look_at(place: int) -> void:
	ai_to = place
	ai_foe = holder(place)


func _best_slot() -> int: ## One of those that share the best score.
	var most: int = ai_scores.slice(0, maxi(1, ai_own.move_count)).max()
	var best: Array = range(ai_own.move_count).filter(func(slot: int) -> bool: return ai_scores[slot] == most)
	return best[script_random.below(best.size())]


func _pick_among(flags: int, usable: Array[int]) -> Array[int]: ## An ally only for its own good.
	var picks: Array[int] = []
	var most: Array[int] = []
	for place: int in place_clients.size():
		picks.append(0)
		most.append(-1)
		_look_at(place)
		if ai_foe == null or place == ai_from or ai_foe.is_fainted():
			continue
		ai_score(flags, usable)
		picks[place] = _best_slot()
		most[place] = ai_scores[picks[place]]
		if place & 1 == ai_from & 1 and most[place] < 100:
			most[place] = -1
	var top: int = most.max()
	var best: Array = range(most.size()).filter(func(place: int) -> bool: return most[place] == top)
	var target: int = best[script_random.below(best.size())]
	return [picks[target], _aimed_at(target, ai_own.slots[picks[target]].id)]


func _aimed_at(target: int, number: int) -> int:
	if move(number).target == TO_USER_OR_ALLY and target & 1 == 0:
		target = ai_from
	return (target & 1) + 2 if holder(target) != null and is_beyond(ai_own, holder(target), number) else target


func _item_for(client: Client, mon: Gen5Battler) -> int: ## `AICheckItemUse`: the more Pokémon it has, the fewer of its items it dares to use.
	if client.items.is_empty() or mon.has(EMBARGO):
		return 0
	var parties: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"ai_item_parties")
	for index: int in client.items.size():
		if parties[index] < client.party.size():
			return 0
		var number: int = client.items[index]
		if number != 0 and _is_wanted(Gen4MonItems.params(data, number), mon):
			client.items[index] = 0
			return number
	return 0


func _is_wanted(does: Dictionary, mon: Gen5Battler) -> bool:
	if bool(does.get(&"hp_restore", false)):
		return mon.hp <= mon.max_hp / 4
	if int(does.get(&"critical_stages", 0)) != 0 and mon.critical_stage() == 0:
		return true
	return Gen5BattleBag.RAISES.any(func(row: Array) -> bool: return int(does.get(row[0], 0)) != 0 and mon.can_change(row[1], 1)) \
		or Gen5BattleBag.CURES.any(func(row: Array) -> bool: return bool(does.get(row[0], false)) and mon.has(row[1])) \
		or bool(does.get(&"heal_attract", false)) and mon.has(ATTRACT)


func _any_foe(place: int) -> Gen5Battler: ## Within reach of [param place].
	var foes: Array[int] = standing(NEAR_FOES, place)
	return mons[foes[client_random.below(foes.size())]] if not foes.is_empty() else null


## `AISwitchChecks`: the slot to call in for [param mon], or -1. Of two reasons, the first it has decides.
func _change_from(client: Client, mon: Gen5Battler) -> int:
	if not why_no_switch(mon).is_empty() or able_count(client.id) <= client.cover:
		return -1
	var foe: Gen5Battler = _any_foe(place_held(mon.id))
	if foe == null:
		return -1
	foe = seen_as(foe)
	if _is_doomed(mon) or _faces_wonder_guard(client, mon, foe) or _does_nothing(client, mon, foe) or _is_locked_in_vain(client, mon, foe):
		return _best_reserve(client, foe)
	var next: int = _absorber(client, mon, foe)
	if next < 0 and mon.active_ability() == Ability.NATURAL_CURE and (mon.has(SLEEP) or mon.has(FREEZE)) and mon.hp_ratio() >= 50 << 12:
		if mon.last_hit(1).is_empty():
			return _best_reserve(client, foe) if client_random.below(2) == 0 else _better_against(client, mon, foe)
		next = _resisting(client, int(mon.last_hit(1)["type"]))
	return next if next >= 0 else _better_against(client, mon, foe)


func _is_doomed(mon: Gen5Battler) -> bool:
	return mon.has(PERISH_SONG) and mon.counts[PERISH_SONG] + 1 == Gen5Condition.turns_of(mon.conditions[PERISH_SONG])


func _faces_wonder_guard(client: Client, mon: Gen5Battler, foe: Gen5Battler) -> bool:
	return style == SINGLE and foe.active_ability() == Ability.WONDER_GUARD and not _has_move_worth(mon, foe, DOUBLE) and _bench_has_worth(client, foe, DOUBLE) \
		and client_random.below(3) < 2


func _would_leave(client: Client, foe: Gen5Battler) -> bool: ## Two times in three for a weak point, one in two for a plain hit.
	if _bench_has_worth(client, foe, DOUBLE):
		return client_random.below(3) < 2
	return _bench_has_worth(client, foe, NORMAL_DAMAGE) and client_random.below(2) == 0


func _does_nothing(client: Client, mon: Gen5Battler, foe: Gen5Battler) -> bool:
	var blows: int = 0
	for slot: int in mon.move_count:
		var spec: Gen5MoveSpec = move(mon.slots[slot].id)
		if spec.category != STATUS:
			if type_worth(spec.type, foe.current_types()) != IMMUNE:
				return false
			blows += 1
	return blows >= 2 and _would_leave(client, foe)


func _is_locked_in_vain(client: Client, mon: Gen5Battler, foe: Gen5Battler) -> bool:
	var number: int = mon.condition_param(CHOICE_LOCK) if mon.has(CHOICE_LOCK) else 0
	if number == 0:
		return false
	if move(number).category == STATUS:
		return client_random.below(2) == 0
	return type_worth(move(number).type, foe.current_types()) == IMMUNE and _would_leave(client, foe)


func _absorber(client: Client, mon: Gen5Battler, foe: Gen5Battler) -> int: ## One whose ability makes nothing of what hit it last turn.
	if _has_move_worth(mon, foe, DOUBLE) and client_random.below(3) == 0:
		return -1
	var table: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"ai_absorbers")
	for hit: Dictionary in mon.hits[1]:
		for at: int in range(0, table.size(), 10):
			if table[at] != int(hit["type"]):
				continue
			for index: int in 4:
				var ability: int = table.decode_u16(at + 2 + index * 2)
				var slot: int = _reserve_with(client, func(other: Gen5Battler) -> bool: return not other.is_fainted() and other.active_ability() == ability)
				if ability != 0 and slot >= 0 and client_random.below(2) == 0:
					return slot
	return -1


func _resisting(client: Client, hit_type: int) -> int:
	return _reserve_with(client, func(other: Gen5Battler) -> bool: return other.can_battle() and type_worth(hit_type, other.current_types()) <= HALF)


## `FinalSwitchChecks`. The original adds the stages up with six for a plain one, so that only a Pokémon
## brought down to nothing in everything ever gets past the second line.
func _better_against(client: Client, mon: Gen5Battler, foe: Gen5Battler) -> int:
	if _has_move_worth(mon, foe, DOUBLE) and client_random.below(10) != 0:
		return -1
	if mon.stages.slice(ATTACK_STAGE, EVASION_STAGE + 1).reduce(func(sum: int, stage: int) -> int: return sum + stage) >= 4 or mon.last_hit(1).is_empty():
		return -1
	for slot: int in _reserves(client):
		var other: Gen5Battler = client.party[slot]
		if _has_move_worth(other, foe, DOUBLE):
			var worth: int = type_worth(int(mon.last_hit(1)["type"]), other.current_types())
			if worth < NORMAL_DAMAGE and client_random.below(2 if worth == IMMUNE else 3) == 0:
				return slot
	return -1


func _reserves(client: Client) -> Array: ## The slots nobody calls yet.
	return range(bench_start(client.id), client.party.size()).filter(func(slot: int) -> bool: return slot not in _reserved_slots)


func _reserve_with(client: Client, suits: Callable) -> int:
	for slot: int in _reserves(client):
		if suits.call(client.party[slot]):
			return slot
	return -1


func _bench_has_worth(client: Client, foe: Gen5Battler, least: int) -> bool:
	return _reserve_with(client, func(other: Gen5Battler) -> bool: return _has_move_worth(other, foe, least)) >= 0


func _has_move_worth(mon: Gen5Battler, foe: Gen5Battler, least: int) -> bool:
	if mon.is_fainted():
		return false
	for slot: int in mon.move_count:
		var spec: Gen5MoveSpec = move(mon.slots[slot].id)
		if mon.pp_of(slot) != 0 and spec.category != STATUS and type_worth(spec.type, foe.current_types()) >= least \
			and why_unselectable(mon, mon.slots[slot].id).is_empty():
			return true
	return false


func _best_reserve(client: Client, foe: Gen5Battler) -> int:
	for slot: int in _ranked(client, foe):
		if slot not in _reserved_slots:
			return slot
	return -1


## `PickBestMonToSwitchInto`: the slots of those who can come in, by the strongest move each has for
## [param foe]; they trade places in pairs as the original's do, which decides between equals.
func _ranked(client: Client, foe: Gen5Battler) -> Array[int]:
	var out: Array[int] = []
	out.assign(range(bench_start(client.id), client.party.size()).filter(func(slot: int) -> bool: return client.party[slot].can_battle()))
	if foe == null:
		return out
	var powers: Array = out.map(func(slot: int) -> int: return _power_against(client.party[slot], foe))
	for first: int in out.size():
		for second: int in range(first + 1, out.size()):
			if powers[first] < powers[second]:
				var kept: Array[int] = [powers[first], out[first]]
				powers[first] = powers[second]
				out[first] = out[second]
				powers[second] = kept[0]
				out[second] = kept[1]
	return out


func _power_against(mon: Gen5Battler, foe: Gen5Battler) -> int:
	var out: int = 0
	for slot: int in mon.move_count:
		var spec: Gen5MoveSpec = move(mon.slots[slot].id)
		if mon.pp_of(slot) != 0 and spec.category != STATUS:
			out = maxi(out, with_effectiveness(spec.power if spec.power >= 10 else NO_POWER, type_worth(spec.type, foe.current_types())))
	return out


func think_replacements(client: Client) -> Array[Action]:
	var out: Array[Action] = []
	client_random = client.dice
	var places_left: Array[int] = asked_places.filter(func(place: int) -> bool: return place_clients[place] == client.id)
	if places_left.is_empty():
		return out
	var able: int = able_count(client.id, bench_start(client.id))
	if style == ROTATION and (places_left.size() > able if able != 0 else client.party[0].is_fainted()):
		_turn_to_the_living(client, out)
		if not out.is_empty():
			return out
	var ranked: Array[int] = _ranked(client, _any_foe(places_left[0]) if able != 0 else null)
	for index: int in mini(places_left.size(), ranked.size()):
		var at: int = slot_at(places_left[index])
		out.append(change_for(client.party[at], client.id, at, ranked[index]))
	return out
