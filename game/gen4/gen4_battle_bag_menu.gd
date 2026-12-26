class_name Gen4BattleBagMenu
extends Gen4BattleChoice

## The player's bag in battle (`Task_PlayerShowBagMenu`): an item works as soon as it is picked, before
## anybody moves; only balls and what lets one flee wait for the turn.

const BALLS: int = 1 ## `battle_usage`: how the bag uses an item.
const DOLLS: int = 3
const X_ITEMS: int = 2 ## `battle_pocket`, a bit for each pocket of the battle bag.
const FOR_POKEMON: int = 4 | 8 | 16
const HEAL_SOUND: int = 1516 ## `SEQ_SE_DP_KAIFUKU`, all there is when animations are off.
const ITEM_PAUSE: int = 30
const FLUTES: Array[int] = [65, 66, 67] ## Never used up.
const RAISED: Dictionary[int, int] = {ITEM_X_ATTACK: 1, ITEM_X_DEFENSE: 2, ITEM_X_SPEED: 3, ITEM_X_SPECIAL: 4, ITEM_X_SP_DEF: 5, ITEM_X_ACCURACY: 6}
const CURED: Dictionary[StringName, int] = {
	&"heal_sleep": 1210, &"heal_poison": 1207, &"heal_burn": 1209, &"heal_freeze": 1211, &"heal_paralysis": 1208, &"heal_confusion": 1212, &"heal_attract": 1213,
}


func _select_item(battler: int) -> void:
	var given: Dictionary = _ask({"kind": "item", "battler": battler, "can_cancel": true, "order": _party_order(battler)})
	if given.is_empty():
		return
	var item: int = int(given.get("item", 0))
	if item == 0:
		mons[battler].select_state = Pick.COMMAND
		return
	var refusal: String = _use_from_bag(battler, item, int(given.get("party", mons[battler].party_slot)), int(given.get("slot", 0)))
	if refusal != "":
		_emit("refused", {"battler": battler, "item": item, "reason": refusal})
		return
	mons[battler].actions[ACTION_TEMP_VALUE] = item
	_choose(battler, CONTROL_ITEM)


func _use_from_bag(battler: int, item: int, slot: int, move: int) -> String: ## Why the bag says no, or nothing.
	var row: Dictionary = data.item(item)
	var pockets: int = int(row.get("battle_pocket", 0))
	if int(row.get("battle_usage", 0)) == BALLS or pockets & 1 != 0:
		return _ball_refusal()
	if pockets & FOR_POKEMON != 0:
		return _use_on_party(battler, item, slot, move)
	if pockets & X_ITEMS == 0:
		return "no_use"
	var doll: bool = int(row.get("battle_usage", 0)) == DOLLS
	if mons[battler].fx.embargo_turns != 0 and item != ITEM_GUARD_SPEC and not doll:
		return "embargo"
	if _use_bag_item(battler, mons[battler].party_slot, 0, item):
		_spend(item)
		if not doll:
			_show_battle_item(battler, item)
		return ""
	if not doll:
		return "no_use"
	if battle_type & BATTLE_TYPE_TRAINER != 0:
		return "not_now"
	_spend(item)
	return ""


## What [method answer] would refuse [param item] with, or "" when it would work: the bag and the party ask before they answer.
func refusal_of(battler: int, item: int, slot: int = NO_SLOT, move: int = 0) -> String:
	var row: Dictionary = data.item(item)
	var pockets: int = int(row.get("battle_pocket", 0))
	if int(row.get("battle_usage", 0)) == BALLS or pockets & 1 != 0:
		return _ball_refusal()
	var params: Dictionary = Gen4MonItems.params(data, item)
	if pockets & FOR_POKEMON != 0:
		var out: int = _standing_as(battler, slot)
		if out >= 0 and mons[out].fx.embargo_turns != 0:
			return "embargo"
		return "" if _would_treat(_party_mon(battler, slot), move, params) or out >= 0 and _would_calm(mons[out], params) else "no_effect"
	if int(row.get("battle_usage", 0)) == DOLLS:
		return "not_now" if battle_type & BATTLE_TYPE_TRAINER != 0 else ""
	if mons[battler].fx.embargo_turns != 0 and item != ITEM_GUARD_SPEC:
		return "embargo"
	return "" if pockets & X_ITEMS != 0 and _would_strengthen(battler, params) else "no_use"


func _would_treat(mon: Dictionary, move: int, params: Dictionary) -> bool:
	if mon.is_empty() or not _is_mon(mon) or params.is_empty():
		return false
	var hp: int = int(mon["hp"])
	var moves: Array = [move] if params[&"pp_restore"] else range((mon["moves"] as Array).size()) if params[&"pp_restore_all"] else []
	return params[&"hp_restore"] and params[&"revive"] == (hp == 0) and hp != Gen4Mon.max_hp(mon) \
			or Gen4MonItems.STATUS_BITS.keys().any(func(cure: StringName) -> bool: return params[cure] and int(mon["status"]) & int(Gen4MonItems.STATUS_BITS[cure]) != 0) \
			or moves.any(func(place: int) -> bool: return place < (mon["moves"] as Array).size() and int(mon["pp"][place]) < Gen4Mon.slot_max_pp(data, mon, place))


func _would_calm(who: Gen4Battler, params: Dictionary) -> bool:
	return params[&"heal_confusion"] and who.volatile & VOLATILE_CONDITION_CONFUSION != 0 or params[&"heal_attract"] and who.volatile & VOLATILE_CONDITION_ATTRACT != 0


func _would_strengthen(battler: int, params: Dictionary) -> bool:
	var who: Gen4Battler = mons[battler]
	return not params.is_empty() and (params[&"guard_spec"] and sides[_side(battler)].mist_turns == 0 \
			or int(params[&"critical_stages"]) != 0 and who.volatile & VOLATILE_CONDITION_FOCUS_ENERGY == 0 \
			or BAG_STAGES.keys().any(func(key: StringName) -> bool: return int(params[key]) != 0 and who.stages[BAG_STAGES[key]] < Gen4Battler.MAX_STAGE))


func _ball_refusal() -> String:
	if battle_type & BATTLE_TYPE_TRAINER != 0:
		return ""
	if mons[1].hp != 0 and battler_count > 3 and mons[3].hp != 0:
		return "two_foes"
	var foe: Gen4Battler = mons[1] if mons[1].hp != 0 or battler_count < 4 else mons[3]
	if foe.effects & MOVE_EFFECT_SEMI_INVULNERABLE != 0:
		return "hidden"
	if family != &"diamond" and foe.volatile & VOLATILE_CONDITION_SUBSTITUTE != 0:
		return "substitute"
	return "full" if bool(setup.get("storage_full", false)) and _party(0).size() >= PARTY_SIZE else ""


func _spend(item: int) -> void: ## `UseBagItem`
	if item in FLUTES:
		return
	_emit("bag", {"item": item, "change": -1})
	(results["items_used"] as Array).append(item)


func _use_on_party(battler: int, item: int, slot: int, move: int) -> String:
	var mon: Dictionary = _party_mon(battler, slot)
	if mon.is_empty() or not _is_mon(mon):
		return "no_effect"
	var out: int = _standing_as(battler, slot)
	if out >= 0 and mons[out].fx.embargo_turns != 0:
		return "embargo"
	var before: int = int(mon["hp"])
	if not _use_bag_item(battler, slot, move, item):
		return "no_effect"
	_spend(item)
	_show_medicine(out, item, int(mon["hp"]) - before)
	return ""


func _standing_as(battler: int, slot: int) -> int: ## The battler of this party that stands on the field as [param slot], or -1.
	for other: int in battler_count:
		if _seat(other) == _seat(battler) and mons[other].party_slot == slot and switching_mask & 1 << other == 0:
			return other
	return -1


func _show_battle_item(battler: int, item: int) -> void:
	_say(1206, TAG_ITEM, [item], ITEM_PAUSE)
	if not animations_on:
		_emit("sound", {"battler": battler, "id": HEAL_SOUND})
	elif item == ITEM_GUARD_SPEC:
		_animation(MOVE_MIST, 0, battler, battler)
	else:
		_animation(0, BATTLE_ANIMATION_BAG_ITEM, battler, battler)
		_sync()
		if item == ITEM_DIRE_HIT:
			_animation(MOVE_FOCUS_ENERGY, 0, battler, battler)
		else:
			_animation(0, BATTLE_ANIMATION_STAT_BOOST, battler, battler)
	_sync()
	if item == ITEM_GUARD_SPEC:
		_say(1204, TAG_NONE, [], ITEM_PAUSE)
	elif item == ITEM_DIRE_HIT:
		_say(1205, TAG_NICKNAME, [_nickname_tag(battler)], ITEM_PAUSE)
	else:
		_say(1203, TAG_NICKNAME_STAT, [_nickname_tag(battler), RAISED.get(item, 0)], ITEM_PAUSE)


func _show_medicine(battler: int, item: int, healed: int) -> void: ## Only for a Pokémon on the field; the party screen tells the rest.
	var params: Dictionary = Gen4MonItems.params(data, item)
	var heals_hp: bool = bool(params[&"hp_restore"])
	if battler < 0 or bool(params[&"revive"]) or not heals_hp and not CURED.keys().any(func(cure: StringName) -> bool: return bool(params[cure])):
		return
	_say(1206, TAG_ITEM, [item], ITEM_PAUSE)
	if animations_on:
		_animation(0, BATTLE_ANIMATION_BAG_ITEM, battler, battler)
		_sync()
		_animation(0, BATTLE_ANIMATION_RESTORE_HP, battler, battler)
	else:
		_emit("sound", {"battler": battler, "id": HEAL_SOUND})
	_sync()
	_emit("status", {"battler": battler, "condition": _condition_animation(battler)})
	if heals_hp:
		_show_hp(battler, mons[battler].hp)
		_sync()
		if healed != 0:
			_say(1214, TAG_NICKNAME_NUM, [_nickname_tag(battler), healed], ITEM_PAUSE)
		else:
			_say(1250, TAG_NICKNAME, [_nickname_tag(battler)], ITEM_PAUSE)
	else:
		var cures: Array = CURED.keys().filter(func(cure: StringName) -> bool: return bool(params[cure]))
		_say(CURED[cures[0]] if cures.size() == 1 else 1229, TAG_NICKNAME, [_nickname_tag(battler)], ITEM_PAUSE)
