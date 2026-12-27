class_name Gen5MovePlaces
extends Gen5BattleIds

## The moves that act on a side, on the field, on a place or on who stands where: screens, hazards, rooms,
## wishes, what comes back and what changes the order (`hand_waza.c`).

const SIDES: Dictionary = { ## The effect, its turns (0 for good), whether on the foe's side, and what is said.
	Move.REFLECT: [REFLECT, 5, false, 0x7C], Move.LIGHT_SCREEN: [LIGHT_SCREEN, 5, false, 0x80], Move.SAFEGUARD: [SAFEGUARD, 5, false, 0x84],
	Move.MIST: [MIST, 5, false, 0x88], Move.TAILWIND: [TAILWIND, 4, false, 0x8C], Move.LUCKY_CHANT: [LUCKY_CHANT, 5, false, 0x90],
	Move.SPIKES: [SPIKES, 0, true, 0x94], Move.TOXIC_SPIKES: [TOXIC_SPIKES, 0, true, 0x98], Move.STEALTH_ROCK: [STEALTH_ROCK, 0, true, 0x9C],
	Move.WIDE_GUARD: [WIDE_GUARD, 1, false, 0xA0], Move.QUICK_GUARD: [QUICK_GUARD, 1, false, 0xA2],
}
const BLOWN_AWAY: Array[int] = [REFLECT, LIGHT_SCREEN, SAFEGUARD, MIST, SPIKES, TOXIC_SPIKES, STEALTH_ROCK] ## By Defog.
const SCREENS: Array[int] = [REFLECT, LIGHT_SCREEN]
const ROOM_TURNS: int = 5
const DELAY: int = 2 ## Turns before Future Sight strikes.
const U_TURN_EFFECT: int = 0x283
const VOLT_SWITCH_EFFECT: int = 0x284

static var rules: Dictionary = _made()


static func _made() -> Dictionary:
	var out: Dictionary = {
		Move.TRICK_ROOM: {ON_FIELD_EFFECT_MOVE: _room.bind(TRICK_ROOM)}, Move.WONDER_ROOM: {ON_FIELD_EFFECT_MOVE: _room.bind(WONDER_ROOM)},
		Move.MAGIC_ROOM: {ON_FIELD_EFFECT_MOVE: _room.bind(MAGIC_ROOM)}, Move.GRAVITY: {ON_FIELD_EFFECT_MOVE: _gravity},
		Move.WATER_SPORT: {ON_FIELD_EFFECT_MOVE: _sport.bind(WATER_SPORT, 0x72)}, Move.MUD_SPORT: {ON_FIELD_EFFECT_MOVE: _sport.bind(MUD_SPORT, 0x73)},
		Move.HAZE: {ON_FIELD_EFFECT_MOVE: _haze}, Move.IMPRISON: {ON_UNCATEGORIZED_MOVE: _imprison}, Move.CAMOUFLAGE: {ON_UNCATEGORIZED_MOVE: _camouflage},
		Move.DEFOG: {ON_UNCATEGORIZED_MOVE: _defog}, Move.PERISH_SONG: {ON_MOVE_EXECUTE_EFFECTIVE: _perish_song},
		Move.BRICK_BREAK: {ON_FIXED_DAMAGE: _through_screens, ON_CALCULATION_DAMAGE_END: _screens_count_again, ON_DAMAGE_DETERMINE: _brick_break},
		Move.AROMATHERAPY: Gen5MoveWaits.beyond_reach().merged({ON_UNCATEGORIZED_MOVE_NO_TARGET: _cures_all.bind(0x70)}),
		Move.HEAL_BELL: Gen5MoveWaits.beyond_reach().merged({ON_UNCATEGORIZED_MOVE_NO_TARGET: _cures_all.bind(0x6F)}),
		Move.WISH: {ON_UNCATEGORIZED_MOVE: _wish}, Move.LUNAR_DANCE: {ON_UNCATEGORIZED_MOVE: _gives_way.bind(Gen5PlaceRules.LUNAR_DANCE)},
		Move.HEALING_WISH: {ON_UNCATEGORIZED_MOVE: _gives_way.bind(Gen5PlaceRules.HEALING_WISH)},
		Move.FUTURE_SIGHT: {ON_CHECK_DELAY_MOVE: _foresees, ON_DELAY_MOVE_DECIDE: _foresees_says.bind(0x432)},
		Move.DOOM_DESIRE: {ON_CHECK_DELAY_MOVE: _foresees, ON_DELAY_MOVE_DECIDE: _foresees_says.bind(0x435)},
		Move.U_TURN: {ON_DAMAGE_END_5: _turns_back.bind(U_TURN_EFFECT)}, Move.VOLT_SWITCH: {ON_DAMAGE_END_5: _turns_back.bind(VOLT_SWITCH_EFFECT)},
		Move.BATON_PASS: {ON_UNCATEGORIZED_MOVE: _baton_pass},
		Move.TELEPORT: {ON_CHECK_MOVE_FAIL_LATE: _teleport_fails, ON_UNCATEGORIZED_MOVE: _teleport, ON_ESCAPE_MESSAGE: _teleport_says},
		Move.AFTER_YOU: {ON_UNCATEGORIZED_MOVE: _after_you}, Move.QUASH: {ON_UNCATEGORIZED_MOVE: _quash}, Move.ALLY_SWITCH: {ON_UNCATEGORIZED_MOVE: _ally_switch},
	}
	for move: int in SIDES:
		out[move] = {ON_UNCATEGORIZED_MOVE_NO_TARGET: _sets_side}
	for move: int in [Move.WIDE_GUARD, Move.QUICK_GUARD]:
		(out[move] as Dictionary).merge(Gen5MoveWaits.shielding())
	return out


static func _sets_side(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker != mon:
		return
	var made: Array = SIDES[hook.id]
	var side: int = 1 - b.side_of(mon) if made[2] else b.side_of(mon)
	var value: int = Gen5Condition.turns(made[1]) if made[1] != 0 else Gen5Condition.permanent()
	if b.add_side(mon, side, made[0], value, [b.STD, made[3], side]) and made[0] in [WIDE_GUARD, QUICK_GUARD]:
		Gen5MoveWaits.count_shield(b, mon)


static func _room(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, room: int) -> void: ## Used again, it goes.
	if e.attacker != mon:
		return
	if b.has_field(room):
		b.remove_field(room)
		return
	var text: Array = [b.SET, 0x359, mon]
	if room != TRICK_ROOM:
		text = [b.STD, 0xB2 if room == WONDER_ROOM else 0xB4]
	b.add_field(room, Gen5Condition.turns(ROOM_TURNS), text)


static func _gravity(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and not b.has_field(GRAVITY):
		b.add_field(GRAVITY, Gen5Condition.turns(ROOM_TURNS), [b.STD, 0x75])
		b.bring_down_all()


static func _sport(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, sport: int, text: int) -> void:
	if e.attacker == mon:
		b.add_field(sport, Gen5Condition.with_mon(mon), [b.STD, text])


static func _haze(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.reset_stages(b.standing(Gen5BattleState.EVERYONE, b.place_held(mon)))
		b.announce([b.STD, 0x65])


static func _imprison(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.add_field(IMPRISON, Gen5Condition.with_mon(mon), [b.SET, 0x24A, mon], true)


static func _type_of(terrain: int) -> int:
	match terrain:
		1, 2, 3, 8, 9, 15, 17:
			return Type.GROUND
		10, 19:
			return Type.ROCK
		0, 5:
			return Type.GRASS
		6, 11, 12:
			return Type.WATER
		7, 13:
			return Type.ICE
	return Type.NORMAL


static func _camouflage(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var type: int = _type_of(b.terrain)
	if e.attacker == mon and b.mons[mon].current_types() != [type, type]:
		b.change_type(mon, [type, type])


static func _defog(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		if b.mons[e.targets[0]].substitute == 0:
			b.change_stat(mon, [e.targets[0]], EVASION_STAGE, -1, {"shows": true})
		b.remove_sides(b.side_of(e.targets[0]), BLOWN_AWAY)


static func _perish_song(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.announce([b.STD, 0x77])


static func _through_screens(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.silence_with(hook, func(_b: Gen5Battle, _own: Gen5BattleHook, other: Gen5BattleHook, _moment: int) -> bool:
			return other.factor == OF_SIDE and other.id in SCREENS)


static func _screens_count_again(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.stop_silencing(hook)


static func _brick_break(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon and b.remove_sides(b.side_of(e.defender), SCREENS):
		b.set_anim_index(1)


static func _cures_all(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, text: int) -> void: ## Those in reserve and an ally's too.
	if e.attacker != mon:
		return
	b.announce([b.STD, text])
	var ill: Array[int] = []
	for client: int in [mon / PARTY_SIZE, b.ally_client(mon / PARTY_SIZE)]:
		if client != -1:
			for other: Gen5Battler in b.clients[client].party:
				if other.status() != HEALTHY:
					ill.append(other.id)
	if not ill.is_empty():
		b.cure(ill, b.ANY_STATUS)


static func _wish(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.add_place(mon, b.place_held(mon), Gen5PlaceRules.WISH)


static func _gives_way(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, effect: int) -> void:
	if e.attacker == mon and b.has_reserve(mon):
		b.add_place(mon, b.place_held(mon), effect)
		b.faint_now(mon)


static func facing(b: Gen5Battle, mon: int, aimed: int) -> int: ## Where it was aimed, or the first place across.
	return aimed if aimed != NOWHERE else 1 - (b.place_held(mon) & 1)


static func _foresees(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.claim(&"flag"):
		b.add_place(mon, facing(b, mon, e.position), Gen5PlaceRules.FUTURE_SIGHT, [b.turn + DELAY, hook.id])


static func _foresees_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, text: int) -> void:
	if e.attacker == mon:
		b.announce([b.SET, text, mon])


static func _may_leave(b: Gen5Battle, mon: int) -> bool: ## Once in an action.
	if not b.has_reserve(mon) or b.frame.once:
		return false
	b.frame.once = true
	return true


static func _turns_back(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, effect: int) -> void:
	if e.attacker != mon or not _may_leave(b, mon):
		return
	var place: int = b.place_held(mon)
	if b.go_back(mon, [b.SET, 0x302, mon, mon / PARTY_SIZE], [], false):
		b.show_at(effect, place)


static func _baton_pass(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or not _may_leave(b, mon):
		return
	if b.add_place(mon, b.place_held(mon), Gen5PlaceRules.BATON, [mon]) and b.flag_stay(mon, STAYS_BATON_PASS):
		b.go_back(mon, [], [], true)


static func _teleport_fails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	if b.type != WILD or b.style != SINGLE or own.has(BIND) or own.has(MEAN_LOOK):
		e.claim(&"cause", b.NO_REASON)


static func _teleport(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		hook.again = true
		b.quit(mon)


static func _teleport_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.claim(&"flag"):
		b.announce([b.SET, 0x2FF, mon])


static func _after_you(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.act_next(e.targets[0], [b.SET, 0x46E, e.targets[0]])


static func _quash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		b.act_last(e.targets[0], [b.SET, 0x46B, e.targets[0]])


static func _ally_switch(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker != mon or b.style not in [DOUBLES, TRIPLE]:
		return
	var place: int = b.place_held(mon)
	var is_alone: bool = b.style == DOUBLES and b.ally_client(mon / PARTY_SIZE) != -1
	if is_alone or b.style == TRIPLE and place / 2 == 1:
		return
	var other: int = b.holder_id((place & 1) + 2 * (b.FRONT[b.style] - 1 - place / 2))
	if other != NOBODY:
		b.change_places(mon, other, [b.SET, 0x471, mon, other])
