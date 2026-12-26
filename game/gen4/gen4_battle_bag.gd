class_name Gen4BattleBag
extends Gen4BattleVars

## `BattleSystem_UseBagItem`: what an item from the bag, or from a trainer's pocket, does to a Pokémon.

const BAG_STAGES: Dictionary = { ## `Gen4MonItems.params` to the stage an X item raises.
	&"attack_stages": BATTLE_STAT_ATTACK, &"defense_stages": BATTLE_STAT_DEFENSE, &"sp_attack_stages": BATTLE_STAT_SP_ATTACK,
	&"sp_defense_stages": BATTLE_STAT_SP_DEFENSE, &"speed_stages": BATTLE_STAT_SPEED, &"accuracy_stages": BATTLE_STAT_ACCURACY,
}
const MIST_TURNS: int = 5


func _use_bag_item(battler: int, slot: int, move: int, item: int) -> bool: ## Whether it did anything.
	var params: Dictionary = Gen4MonItems.params(data, item)
	if params.is_empty():
		return false
	var out: bool = mons[battler].party_slot == slot
	if battle_type == BATTLE_TYPE_TRAINER_DOUBLES or battle_type & BATTLE_TYPE_TAG != 0 and _side(battler) == 0:
		if mons[battler ^ 2].party_slot == slot:
			battler ^= 2
			out = true
	var mon: Dictionary = _party_mon(battler, slot)
	if mon.is_empty():
		return false
	var did: bool = _bag_cures(mon, mons[battler], out, params)
	did = _bag_battle_effects(battler, out, params) or did
	did = _bag_pp(mon, mons[battler], out, move, params) or did
	did = _bag_hp(mon, mons[battler], out, params) or did
	if did:
		_bag_friendship(mon, mons[battler], out, item, params)
	return did


func _bag_cures(mon: Dictionary, who: Gen4Battler, out: bool, params: Dictionary) -> bool:
	var did: bool = false
	for cure: StringName in Gen4MonItems.STATUS_BITS:
		var mask: int = Gen4MonItems.STATUS_BITS[cure]
		if not params[cure] or int(mon["status"]) & mask == 0:
			continue
		mon["status"] = int(mon["status"]) & ~mask
		if out:
			who.status &= ~mask
			if cure == &"heal_sleep":
				who.volatile &= ~VOLATILE_CONDITION_NIGHTMARE
		did = true
	for row: Array in [[&"heal_confusion", VOLATILE_CONDITION_CONFUSION], [&"heal_attract", VOLATILE_CONDITION_ATTRACT]]:
		if params[row[0]] and out and who.volatile & int(row[1]) != 0:
			who.volatile &= ~int(row[1])
			did = true
	return did


func _bag_battle_effects(battler: int, out: bool, params: Dictionary) -> bool: ## Guard Spec., the X items and Dire Hit.
	var did: bool = false
	var side: Gen4Battler.Side = sides[_side(battler)]
	var who: Gen4Battler = mons[battler]
	if params[&"guard_spec"] and side.mist_turns == 0:
		sides[_side(battler)].mask |= SIDE_CONDITION_MIST
		side.mist_turns = MIST_TURNS
		did = true
	if not out:
		return did
	for key: StringName in BAG_STAGES:
		if int(params[key]) != 0 and who.stages[BAG_STAGES[key]] < Gen4Battler.MAX_STAGE:
			who.stages[BAG_STAGES[key]] += 1
			did = true
	if int(params[&"critical_stages"]) != 0 and who.volatile & VOLATILE_CONDITION_FOCUS_ENERGY == 0:
		who.volatile |= VOLATILE_CONDITION_FOCUS_ENERGY
		did = true
	return did


func _bag_pp(mon: Dictionary, who: Gen4Battler, out: bool, move: int, params: Dictionary) -> bool:
	var slots: Array = []
	if params[&"pp_restore"]:
		slots = [move]
	elif params[&"pp_restore_all"]:
		slots = range((mon["moves"] as Array).size())
	var did: bool = false
	for slot: int in slots:
		var most: int = Gen4Mon.slot_max_pp(data, mon, slot) if slot < (mon["moves"] as Array).size() else 0
		if most == 0 or int(mon["pp"][slot]) == most:
			continue
		mon["pp"][slot] = mini(int(mon["pp"][slot]) + int(params[&"pp_restored"]), most)
		if out and who.volatile & VOLATILE_CONDITION_TRANSFORM == 0 and who.fx.mimicked_slots & 1 << slot == 0:
			_add_value(who, PARAM_CUR_PP_1 + slot, int(params[&"pp_restored"]))
		did = true
	return did


func _bag_hp(mon: Dictionary, who: Gen4Battler, out: bool, params: Dictionary) -> bool: ## A foe's HP waits for its script; the player's are added at once.
	var revives: bool = params[&"revive"]
	var hp: int = int(mon["hp"])
	var most: int = Gen4Mon.max_hp(mon)
	if not params[&"hp_restore"] or revives != (hp == 0) or hp == most:
		return false
	var gained: int = maxi(Gen4MonItems.healed_hp(int(params[&"hp_restored"]), most), 1)
	mon["hp"] = mini(hp + gained, most)
	if not revives:
		if _side(who.index) != 0:
			who.fx.item_recovery = gained
		elif out:
			_add_value(who, PARAM_CUR_HP, gained)
	return true


## The bonus for a friendship item is looked up on the item used, not on the one held, so it never comes.
func _bag_friendship(mon: Dictionary, who: Gen4Battler, out: bool, item: int, params: Dictionary) -> void:
	var now: int = int(mon["friendship"])
	var level: StringName = &"low" if now < 100 else &"med" if now < 200 else &"high"
	if not params[StringName("give_friendship_%s" % level)]:
		return
	var change: int = int(params[StringName("friendship_%s" % level)])
	if change > 0:
		change += int(int(mon.get("ball", 0)) == ITEM_LUXURY_BALL) + int(int(mon.get("egg_location", 0)) == map_header)
		if _hold_effect_of(item).x == HOLD_EFFECT_FRIENDSHIP_UP:
			change = change * 150 / 100
	mon["friendship"] = clampi(now + change, 0, Gen4Mon.MAX_FRIENDSHIP)
	if out and change != 0:
		_add_value(who, PARAM_FRIENDSHIP, change)
