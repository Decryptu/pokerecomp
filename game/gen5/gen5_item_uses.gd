class_name Gen5ItemUses
extends Gen5BattleIds

## The held items that do something at a given moment, most of them once (`hand_item.c`). An item is used by
## [method Gen5BattleGear.use_item], which tells it so and then takes it away if it is eaten.

const HELD_ITEM_EFFECT: int = 0x25F
const RED_CARD_EFFECT: int = 0x28C
const RESTORED: int = 0x38C
const RESTORED_A_LITTLE: int = 0x392
const LEPPA_PP: int = 10
const ALREADY_HALF: int = 2 ## A berry that waits for half of the HP.
const NEARLY_FIRST: int = 4
const SURE_FOR: int = 0x78
const RAN_SOUND: int = 1386

static var rules: Dictionary = _made()


static func _made() -> Dictionary:
	var out: Dictionary = {
		Item.CHERI_BERRY: _healer(PARALYSIS), Item.CHESTO_BERRY: _healer(SLEEP), Item.RAWST_BERRY: _healer(BURN), Item.ASPEAR_BERRY: _healer(FREEZE),
		Item.PERSIM_BERRY: _healer(CONFUSION), Item.PECHA_BERRY: _healer(POISON), Item.LUM_BERRY: _healer(Gen5BattleChanges.ANY_OR_CONFUSION),
		Item.LEPPA_BERRY: {
			ON_MOVE_SEQUENCE_END: _leppa_after_move, ON_CHECK_ITEM_REACTION: _leppa_reacts, ON_MEMBER_IN: _leppa, ON_ITEM_SET_FIXED: _leppa,
			ON_DECREMENT_PP: _leppa_wanted, ON_USE_ITEM: _leppa_used, ON_USE_TEMP_ITEM: _leppa_used,
		},
		Item.ORAN_BERRY: _restorer(_restores_points), Item.BERRY_JUICE: _restorer(_restores_points), Item.SITRUS_BERRY: _restorer(_restores_share),
		Item.LANSAT_BERRY: _pinch(_lansat), Item.STARF_BERRY: _pinch(_starf), Item.MICLE_BERRY: _pinch(_micle),
		Item.ENIGMA_BERRY: {ON_DAMAGE_REACTION: _enigma, ON_USE_ITEM: _enigma_used},
		Item.CUSTAP_BERRY: {ON_CHECK_SPECIAL_PRIORITY: _custap, ON_USE_ITEM: _went_first},
		Item.QUICK_CLAW: {ON_CHECK_SPECIAL_PRIORITY: _quick_claw, ON_USE_ITEM: _went_first},
		Item.JABOCA_BERRY: {ON_DAMAGE_REACTION: _avenges.bind(PHYSICAL), ON_USE_ITEM: _avenged},
		Item.ROWAP_BERRY: {ON_DAMAGE_REACTION: _avenges.bind(SPECIAL), ON_USE_ITEM: _avenged},
		Item.WHITE_HERB: {
			ON_MEMBER_IN_COMPLETE: _white_herb, ON_ACTION_END: _white_herb_after, ON_ROTATION_IN: _white_herb, ON_TURN_CHECK_END: _white_herb_own,
			ON_USE_ITEM: _white_herb_used, ON_USE_TEMP_ITEM: _white_herb_used,
		},
		Item.MENTAL_HERB: {ON_CHECK_ITEM_REACTION: _mental_herb, ON_MEMBER_IN: _mental_herb, ON_USE_ITEM: _mental_herb_used, ON_USE_TEMP_ITEM: _mental_herb_used},
		Item.FOCUS_SASH: {ON_CHECK_ENDURE: _focus_sash, ON_ENDURE_USED: _focus_sash_used},
		Item.FOCUS_BAND: {ON_CHECK_ENDURE: _focus_band, ON_ENDURE_USED: _focus_band_held, ON_USE_ITEM: _focus_band_used},
		Item.SHELL_BELL: {ON_DAMAGE_END_4: _shell_bell},
		Item.POWER_HERB: {ON_CHECK_CHARGE_SKIP: _power_herb, ON_CHARGE_SKIP_FIXED: _power_herb_skips, ON_USE_ITEM: _power_herb_used},
		Item.LEFTOVERS: {ON_TURN_CHECK_BEGIN: _leftovers, ON_USE_ITEM: _leftovers_used}, Item.BLACK_SLUDGE: {ON_TURN_CHECK_BEGIN: _black_sludge},
		Item.STICKY_BARB: {ON_DAMAGE_REACTION: _sticky_barb, ON_TURN_CHECK_END: _sticky_barb_hurts}, Item.DESTINY_KNOT: {ON_MOVE_STATUS_CONFIRMED: _destiny_knot},
		Item.TOXIC_ORB: {ON_TURN_CHECK_END: _orb.bind(POISON, 0xF0), ON_USE_TEMP_ITEM: _thrown_orb.bind(POISON)},
		Item.FLAME_ORB: {ON_TURN_CHECK_END: _orb.bind(BURN, 0x102), ON_USE_TEMP_ITEM: _thrown_orb.bind(BURN)},
		Item.SMOKE_BALL: {ON_CHECK_SURE_ESCAPE: _smoke_ball, ON_ESCAPE_MESSAGE: _smoke_ball_says},
		Item.AMULET_COIN: {ON_MEMBER_IN: _amulet_coin, ON_ROTATION_IN: _amulet_coin_turned},
		Item.LUCK_INCENSE: {ON_MEMBER_IN: _amulet_coin, ON_ROTATION_IN: _amulet_coin_turned}, Item.ROCKY_HELMET: {ON_DAMAGE_REACTION: _rocky_helmet},
		Item.AIR_BALLOON: {ON_MEMBER_IN: _balloon, ON_CHECK_FLOATING: _balloon_floats, ON_DAMAGE_REACTION: _balloon_pops}, Item.RED_CARD: {ON_DAMAGE_END_2: _red_card},
		Item.EJECT_BUTTON: {ON_DAMAGE_END_2: _eject_button, ON_USE_ITEM: _eject_button_used},
		Item.ABSORB_BULB: {ON_DAMAGE_REACTION: _soaks.bind(Type.WATER, SP_ATTACK_STAGE), ON_USE_ITEM: _raises.bind(SP_ATTACK_STAGE, 1)},
		Item.CELL_BATTERY: {ON_DAMAGE_REACTION: _soaks.bind(Type.ELECTRIC, ATTACK_STAGE), ON_USE_ITEM: _raises.bind(ATTACK_STAGE, 1)},
	}
	for flavor: int in 5: ## Spicy, dry, sweet, bitter, sour.
		out[Item.FIGY_BERRY + flavor] = _restorer(_restores_with_taste.bind(flavor))
	var stats: Dictionary = {
		Item.LIECHI_BERRY: ATTACK_STAGE, Item.GANLON_BERRY: DEFENSE_STAGE, Item.SALAC_BERRY: SPEED_STAGE, Item.PETAYA_BERRY: SP_ATTACK_STAGE,
		Item.APICOT_BERRY: SP_DEFENSE_STAGE,
	}
	for number: int in stats:
		out[number] = _pinch(_raises.bind(stats[number], 1))
	out[Item.MICLE_BERRY][ON_ACTION_END] = _pinch_after
	for pair: Array in _by_type():
		out[pair[0]] = {ON_CALCULATION_DAMAGE: _softens.bind(pair[2]), ON_BEFORE_DAMAGE_DISPLAY: _softened}
		out[pair[1]] = {ON_DAMAGE_PROCESS_START: _gem.bind(pair[2]), ON_MOVE_POWER: _gem_power.bind(pair[2]), ON_DAMAGE_PROCESS_END: _gem_spent}
	return out


static func _by_type() -> Array[Array]: ## The berry that softens a type's blows, the gem that hardens them.
	return [
		[Item.OCCA_BERRY, Item.FIRE_GEM, Type.FIRE], [Item.PASSHO_BERRY, Item.WATER_GEM, Type.WATER], [Item.WACAN_BERRY, Item.ELECTRIC_GEM, Type.ELECTRIC],
		[Item.RINDO_BERRY, Item.GRASS_GEM, Type.GRASS], [Item.YACHE_BERRY, Item.ICE_GEM, Type.ICE], [Item.CHOPLE_BERRY, Item.FIGHTING_GEM, Type.FIGHTING],
		[Item.KEBIA_BERRY, Item.POISON_GEM, Type.POISON], [Item.SHUCA_BERRY, Item.GROUND_GEM, Type.GROUND], [Item.COBA_BERRY, Item.FLYING_GEM, Type.FLYING],
		[Item.PAYAPA_BERRY, Item.PSYCHIC_GEM, Type.PSYCHIC], [Item.TANGA_BERRY, Item.BUG_GEM, Type.BUG], [Item.CHARTI_BERRY, Item.ROCK_GEM, Type.ROCK],
		[Item.KASIB_BERRY, Item.GHOST_GEM, Type.GHOST], [Item.HABAN_BERRY, Item.DRAGON_GEM, Type.DRAGON], [Item.COLBUR_BERRY, Item.DARK_GEM, Type.DARK],
		[Item.BABIRI_BERRY, Item.STEEL_GEM, Type.STEEL], [Item.CHILAN_BERRY, Item.NORMAL_GEM, Type.NORMAL],
	]


static func _worth(b: Gen5Battle, hook: Gen5BattleHook) -> int:
	return Gen5ItemBoosts.worth(b, hook)


static func _uses(b: Gen5Battle, mon: int, hook: Gen5BattleHook, unless_full: bool = false, even_down: bool = false) -> void:
	hook.again = true
	b.use_item(mon, unless_full, even_down)


static func _healer(condition: int) -> Dictionary:
	var reacts: Callable = _ails.bind(condition)
	return {
		ON_MEMBER_IN: reacts, ON_CHECK_ITEM_REACTION: reacts, ON_ACTION_END: reacts, ON_USE_ITEM: _cures.bind(condition), ON_USE_TEMP_ITEM: _cures.bind(condition),
	}


static func _ails(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, condition: int) -> void:
	if e.mon == mon and e.reaction in [b.REACT_ANY, b.REACT_AILMENT] and b.suffers(b.mons[mon], condition):
		_uses(b, mon, hook)


static func _cures(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	if e.mon == mon and b.suffers(b.mons[mon], condition):
		b.cure([mon], condition)


static func _mental_herb(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.suffers(b.mons[mon], b.MENTAL):
		_uses(b, mon, hook)


static func _mental_herb_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	_cures(b, e, mon, hook, b.MENTAL)


static func _spent_slot(own: Gen5Battler) -> int: ## Of the move it has just used, if no PP is left.
	var slot: int = own.slot_of(own.last_used)
	return slot if slot >= 0 and slot != NO_SLOT and own.pp_of(slot) == 0 else NO_SLOT


static func _empty_slot(own: Gen5Battler) -> int:
	for slot: int in own.move_count:
		if own.pp_of(slot) == 0:
			return slot
	return NO_SLOT


static func _leppa_after_move(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and _spent_slot(b.mons[mon]) != NO_SLOT:
		_uses(b, mon, hook)


static func _leppa_reacts(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.reaction in [b.REACT_ANY, b.REACT_PP]:
		_leppa(b, e, mon, hook)


static func _leppa(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and _empty_slot(b.mons[mon]) != NO_SLOT:
		_uses(b, mon, hook)


static func _leppa_wanted(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and _spent_slot(b.mons[mon]) != NO_SLOT:
		e.flag = 1


static func _leppa_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var own: Gen5Battler = b.mons[mon]
	var slot: int = _spent_slot(own)
	if slot == NO_SLOT:
		slot = _empty_slot(own)
	if slot == NO_SLOT and hook.work[b.KEPT] != 0:
		for index: int in own.move_count:
			if own.slots[index].pp < own.slots[index].most:
				slot = index
				break
	if slot != NO_SLOT:
		b.restore_pp(mon, slot, LEPPA_PP, [b.SET, 0x38F, mon, hook.id, own.slots[slot].id], true)


static func _restorer(used: Callable) -> Dictionary:
	return {
		ON_CHECK_ITEM_REACTION: _halved_reacts, ON_MEMBER_IN: _halved_enters, ON_ROTATION_IN: _halved, ON_USE_ITEM: used, ON_USE_TEMP_ITEM: used,
	}


static func is_low(own: Gen5Battler, divisor: int) -> bool:
	if own.active_ability() == Ability.GLUTTONY and divisor > ALREADY_HALF:
		divisor /= 2
	return own.max_hp > 1 and own.hp <= own.max_hp / maxi(1, divisor)


static func _halved_reacts(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.reaction in [b.REACT_ANY, b.REACT_HP]:
		_halved(b, e, mon, hook)


static func _halved_enters(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_halved(b, e, mon, hook)


static func _halved(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] == 0 and not b.mons[mon].has(HEAL_BLOCK) and is_low(b.mons[mon], ALREADY_HALF):
		_uses(b, mon, hook)


static func _restores_points(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.heal(mon, _worth(b, hook), [b.SET, RESTORED, mon, hook.id])


static func _restores_share(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.heal(mon, b.mons[mon].max_hp * _worth(b, hook) / 100, [b.SET, RESTORED, mon, hook.id])


static func _restores_with_taste(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, flavor: int) -> void:
	if e.mon != mon or hook.work[0] != 0:
		return
	var own: Gen5Battler = b.mons[mon]
	b.heal(mon, own.part_of_hp(_worth(b, hook)), [b.SET, RESTORED, mon, hook.id])
	if Gen5Mon.nature_effect(int(own.record.get("nature", 0)), Gen5Mon.FLAVOR_STATS[flavor]) < 0:
		b.afflict(mon, mon, CONFUSION, b.usual_condition(CONFUSION, mon))
	hook.work[0] = 1


static func _pinch(used: Callable) -> Dictionary:
	return {ON_CHECK_ITEM_REACTION: _pinch_reacts, ON_MEMBER_IN: _pinch_enters, ON_ROTATION_IN: _pinched, ON_USE_ITEM: used, ON_USE_TEMP_ITEM: used}


static func _pinch_reacts(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.reaction in [b.REACT_ANY, b.REACT_HP]:
		_pinched(b, e, mon, hook)


static func _pinch_enters(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_pinched(b, e, mon, hook)


static func _pinch_after(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and e.action != Gen5BattleOrder.ACT_ROTATE:
		_pinched(b, e, mon, hook)


static func _pinched(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if is_low(b.mons[mon], _worth(b, hook)):
		_uses(b, mon, hook)


static func _raises(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, stat: int, by: int) -> void:
	if e.mon == mon:
		b.change_stat(mon, [mon], stat, by)


static func _lansat(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and not b.mons[mon].has_flag(STAYS_FOCUSED):
		b.flag_stay(mon, STAYS_FOCUSED)
		b.announce([b.SET, 0x3E9, mon, hook.id])


static func _starf(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	var able: Array = range(ATTACK_STAGE, SPEED_STAGE + 1).filter(func(stat: int) -> bool: return b.mons[mon].can_change(stat, 1))
	if not able.is_empty():
		var stat: int = able[b.roll(able.size())]
		if e.mon == mon:
			b.change_stat(mon, [mon], stat, 2)


static func _micle(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.afflict(mon, mon, MICLE_BERRY, Gen5Condition.permanent(SURE_FOR), {}, [b.SET, 0x404, mon, hook.id])


static func _enigma(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.substitute == 0 and e.effectiveness > NORMAL_DAMAGE and not b.mons[mon].has(HEAL_BLOCK):
		_uses(b, mon, hook)


static func _enigma_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.heal(mon, b.mons[mon].part_of_hp(_worth(b, hook)))


static func _custap(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and is_low(b.mons[mon], NEARLY_FIRST) and e.claim(&"special_priority", 2):
		_uses(b, mon, hook)


static func _quick_claw(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.roll_percent(_worth(b, hook)) and e.claim(&"special_priority", 2):
		_uses(b, mon, hook)


static func _went_first(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.announce([b.SET, 0x401, mon, hook.id])


static func _avenges(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, category: int) -> void:
	if e.defender == mon and e.substitute == 0 and e.category == category and not b.lists.has(&"delayed", e.move):
		hook.work[0] = e.attacker + 1
		_uses(b, mon, hook, false, true)


static func _avenged(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	var foe: int = hook.work[0] - 1
	if e.mon == mon and foe >= 0 and not b.mons[foe].is_fainted():
		b.hurt(foe, b.mons[foe].part_of_hp(_worth(b, hook)), [b.SET, 0x407, foe, mon, hook.id])


static func _softens(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, type: int) -> void:
	if e.defender != mon or e.type != type or type != Type.NORMAL and e.effectiveness <= NORMAL_DAMAGE or b.mons[mon].substitute != 0:
		return
	e.scale(X0_5)
	if b.simulating == 0:
		hook.work[0] = 1


static func _softened(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if hook.work[0] != 0 and mon in e.targets:
		b.consume_item(mon, [b.SET, 0xDB, mon, hook.id])


static func _gem(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, type: int) -> void: ## [member Gen5BattleHook.work]: 1 while it shines, 2 after.
	if e.attacker != mon or e.type != type or b.move(e.move).power == 0 or b.lists.has(&"pledges", e.move) or b.simulating != 0:
		return
	if hook.factor != OF_NOTHING:
		hook.factor = OF_NOTHING
		b.consume_item(mon, [b.STD, 0xB6, hook.id, e.move])
		hook.work[0] = 1


static func _gem_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, type: int) -> void:
	if e.attacker == mon and e.type == type and (hook.work[0] == 1 or b.simulating != 0):
		e.scale(X1_5)


static func _gem_spent(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] == 1:
		hook.work[0] = 2


static func _white_herb(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if b.mons[mon].has_lowered_stats():
		_uses(b, mon, hook)


static func _white_herb_after(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.action != Gen5BattleOrder.ACT_ROTATE:
		_white_herb(b, e, mon, hook)


static func _white_herb_own(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_white_herb(b, e, mon, hook)


static func _white_herb_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.restore_stages(mon)
		b.announce([b.SET, 0x3F2, mon, hook.id])


static func _focus_sash(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		hook.work[0] = int(b.mons[mon].is_full() and e.claim(&"endure", 3))


static func _focus_sash_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		hook.work[0] = 0
		b.consume_item(mon, [b.SET, 0x3EF, mon, hook.id])


static func _focus_band(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		hook.work[0] = int(b.roll_percent(_worth(b, hook)) and e.claim(&"endure", 3))


static func _focus_band_held(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and hook.work[0] != 0:
		_uses(b, mon, hook)
		hook.work[0] = 0


static func _focus_band_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.announce([b.SET, 0x3EF, mon, hook.id])


static func _shell_bell(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.delayed == 0 and e.damage != 0:
		b.heal(mon, maxi(1, e.damage / _worth(b, hook)), [b.SET, RESTORED_A_LITTLE, mon, hook.id])


static func _power_herb(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and e.move != Move.SKY_DROP and e.claim(&"flag"):
		hook.work[0] = 1


static func _power_herb_skips(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.attacker == mon and hook.work[0] != 0:
		_uses(b, mon, hook)


static func _power_herb_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		b.announce([b.SET, 0x3FE, mon, hook.id])


static func _leftovers(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and not b.mons[mon].is_full():
		_uses(b, mon, hook, true)


static func _leftovers_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon and not b.mons[mon].is_full():
		b.heal(mon, b.mons[mon].part_of_hp(16), [b.SET, RESTORED_A_LITTLE, mon, hook.id])


static func _black_sludge(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon != mon or b.is_over():
		return
	if b.mons[mon].is_type(Type.POISON):
		b.heal(mon, b.mons[mon].part_of_hp(_worth(b, hook)), [b.SET, RESTORED_A_LITTLE, mon, hook.id])
	else:
		_hurts(b, mon, hook, 8)


static func _hurts(b: Gen5Battle, mon: int, hook: Gen5BattleHook, divisor: int) -> void:
	b.hurt(mon, b.mons[mon].part_of_hp(divisor), [b.SET, 0x40E, mon, hook.id], NOBODY, [HELD_ITEM_EFFECT, b.place_held(mon), NOWHERE])


static func _sticky_barb(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.substitute == 0 and b.has_move_flag(e.move, CONTACT) and b.mons[e.attacker].item == 0:
		b.swap_items(mon, e.attacker, [])


static func _sticky_barb_hurts(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_hurts(b, mon, hook, _worth(b, hook))


static func _destiny_knot(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.condition == ATTRACT and e.attacker != NOBODY:
		b.afflict(mon, e.attacker, ATTRACT, Gen5Condition.with_mon(mon), {}, [b.SET, 0x14A, e.attacker, hook.id])


static func _orb_value(b: Gen5Battle, mon: int, condition: int) -> int:
	return Gen5Condition.toxic() if condition == POISON else b.usual_condition(condition, mon)


static func _orb(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, condition: int, text: int) -> void:
	if e.mon == mon:
		b.afflict(mon, mon, condition, _orb_value(b, mon, condition), {}, [b.SET, text, mon, hook.id])


static func _thrown_orb(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, condition: int) -> void:
	if e.mon == mon:
		b.afflict(e.attacker, mon, condition, _orb_value(b, mon, condition))


static func _smoke_ball(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.are_allies(e.mon, mon):
		e.flag = 1


static func _smoke_ball_says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if b.are_allies(e.mon, mon) and e.claim(&"flag"):
		b.say_with_sound([b.SET, 0x3EC, mon, hook.id], RAN_SOUND)
		b.done(true)


static func _amulet_coin(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_amulet_coin_turned(b, e, mon, hook)


static func _amulet_coin_turned(b: Gen5Battle, _e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if b.type <= TRAINER and mon < PARTY_SIZE:
		b.money_doubled = true


static func _rocky_helmet(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if e.defender == mon and e.substitute == 0 and b.has_move_flag(e.move, CONTACT):
		b.hurt(e.attacker, b.mons[e.attacker].part_of_hp(_worth(b, hook)), [b.SET, 0x1A8, e.attacker])


static func _balloon(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and not b.has_field(GRAVITY):
		b.announce([b.SET, 0x198, mon])


static func _balloon_floats(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		e.flag = 1


static func _balloon_pops(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.defender == mon:
		b.set_item(mon, mon, 0, [b.SET, 0x19B, mon])


static func _red_card(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if mon in e.targets and b.is_out(e.attacker) and e.delayed == 0 and b.has_reserve(e.attacker) and not b.is_over():
		b.consume_item(mon, [b.SET, 0x1A1, mon, e.attacker])
		b.force_out(mon, e.attacker, RED_CARD_EFFECT, true)


static func _eject_button(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook) -> void:
	if mon not in e.targets or e.delayed != 0 or b.is_in_sky_drop(b.mons[mon]) or b.is_over() or b.leaving or not b.has_reserve(mon) or b.frame.once:
		return
	b.frame.once = true
	_uses(b, mon, hook)


static func _eject_button_used(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon and b.has_reserve(mon):
		b.announce([b.SET, 0x19E, mon])
		b.go_back(mon, [], [], false)


static func _soaks(b: Gen5Battle, e: Gen5BattleEvent, mon: int, hook: Gen5BattleHook, type: int, stat: int) -> void:
	if e.defender == mon and e.substitute == 0 and e.type == type and b.mons[mon].can_change(stat, 1):
		_uses(b, mon, hook)
