class_name Gen5BattleBag
extends Gen5BattleExp

## The bag in a battle (`UseBagItem` of `server_flow_sub.c`): medicines, X items, balls and what gets one away.

const BALL: int = 4 ## An item's type.
const ESCAPE: int = 3 ## Its use in battle.
const EFFECT_ITEM: int = 0x25E
const EFFECT_ITEM_UNSEEN: int = 0x292
const EFFECT_ITEM_DONE: int = 0x236
const EFFECT_LAUNCHER: int = 0x282
const CURES: Array = [ ## An item's parameters in the order they are tried.
	[&"heal_sleep", SLEEP], [&"heal_poison", POISON], [&"heal_burn", BURN], [&"heal_freeze", FREEZE], [&"heal_paralysis", PARALYSIS],
	[&"heal_confusion", CONFUSION],
]
const RAISES: Array = [
	[&"attack_stages", ATTACK_STAGE], [&"defense_stages", DEFENSE_STAGE], [&"sp_attack_stages", SP_ATTACK_STAGE], [&"sp_defense_stages", SP_DEFENSE_STAGE],
	[&"speed_stages", SPEED_STAGE], [&"accuracy_stages", ACCURACY_STAGE],
]
const ANYWHERE: Array[StringName] = [ ## What works on one that waits.
	&"heal_sleep", &"heal_poison", &"heal_burn", &"heal_freeze", &"heal_paralysis", &"heal_confusion", &"heal_attract", &"revive", &"pp_restore",
	&"pp_restore_all",
	&"hp_restore",
]
const MIST_TURNS: int = 5
const DARK_GRASS: Array = [[600, 0x1000], [450, 0xE66], [300, 0xCCD], [150, 0xB33], [30, 0x800], [-1, 0x4CD]] ## By how many species were caught.
const CRITICAL_CAPTURE: Array = [[600, 0x2800], [450, 0x2000], [300, 0x1800], [150, 0x1000], [30, 0x800], [-1, 0]]
const DARK_GROUNDS: Array[int] = [4, 5] ## Backgrounds as dark as night at any hour.
const TERRAIN_WATER: int = 6
const HIGHEST: int = 255 << 12
const SHAKES: int = 3
const CAUGHT_TUNE: int = 1304 ## `SEQ_ME_POKEGET`.


## [param user]'s client uses [param number] on its party's [param slot], a PP item on its [param place]th move; true when it lets them leave.
func use_bag_item(user: Gen5Battler, number: int, slot: int, place: int) -> bool:
	var client: Client = client_of(user.id)
	var row: Dictionary = item(number)
	if not has_launcher():
		say([STD, 0x21, client.id, number])
		if int(row["type"]) == BALL:
			_throw(user, number)
			return false
		if int(row["battle_usage"]) == ESCAPE:
			_spend(client, number)
			return true
	else:
		say([STD, 0x24, client.id, client.party[slot].id, number])
		if client.id == 0:
			tally(Count.LAUNCHED)
	if slot in range(client.party.size()):
		_treat(client, client.party[slot], number, place)
	return false


func _spend(client: Client, number: int) -> void:
	if client.id == 0:
		(results["items_used"] as Array).append(number)
		put("bag", {"item": number, "change": -1})


func _reaches(client: Client, mon: Gen5Battler, does: Dictionary) -> bool:
	if is_out(mon.id) and client_place(client.id, client.party.find(mon)) != NOWHERE:
		return true
	return ANYWHERE.any(func(name: StringName) -> bool: return bool(does.get(name, false)))


func _treat(client: Client, mon: Gen5Battler, number: int, place: int) -> void:
	var does: Dictionary = Gen4MonItems.params(data, number)
	var launched: bool = has_launcher()
	if not launched and not _reaches(client, mon, does):
		say([STD, 0xC4])
		return
	if launched and is_out(mon.id):
		show_effect(EFFECT_LAUNCHER, place_of(mon.id))
	var at: int = reserve()
	var before: int = open()
	var urged: int = _urge(mon, number) if launched else -1
	var worked: bool = _apply(mon, does, place) if urged < 0 else urged != 0
	if worked and urged != 2:
		fill(at, "effect", {"effect": EFFECT_ITEM if is_out(mon.id) else EFFECT_ITEM_UNSEEN, "from": place_of(mon.id), "to": NOWHERE})
		if not launched:
			_spend(client, number)
			_befriend(mon, does)
	elif not worked:
		say([STD, 0x44])
	close(before)
	show_effect(EFFECT_ITEM_DONE)


func _befriend(mon: Gen5Battler, does: Dictionary) -> void:
	var now: int = int(mon.record["friendship"])
	var change: int = int(does.get([&"friendship_low", &"friendship_med", &"friendship_high"][int(now >= 100) + int(now >= 200)], 0))
	if change != 0:
		Gen5Mon.change_friendship(data, mon.record, change, _here(), int(setup.get("friendship_power", 0)))


func _apply(mon: Gen5Battler, does: Dictionary, place: int) -> bool:
	var cured: bool = _cure_with(mon, does)
	var stronger: bool = _strengthen(mon, does)
	return _restore(mon, does, place) or cured or stronger


func _cure_with(mon: Gen5Battler, does: Dictionary) -> bool:
	var out: bool = false
	if mon.is_fainted():
		return out
	for row: Array in CURES:
		if bool(does.get(row[0], false)) and mon.has(row[1]):
			out = cure([mon.id], row[1]) or out
	if bool(does.get(&"heal_attract", false)) and not is_out(mon.id):
		for condition: int in lists.of(&"mental_herb"):
			out = mon.has(condition) and cure([mon.id], condition) or out
	return out


func _strengthen(mon: Gen5Battler, does: Dictionary) -> bool:
	var out: bool = false
	if bool(does.get(&"guard_spec", false)) and add_side(mon.id, side_of(mon.id), MIST, Gen5Condition.turns(MIST_TURNS)):
		out = announce([STD, 0x88, side_of(mon.id)])
	for row: Array in RAISES:
		out = _raise(mon, row[1], int(does.get(row[0], 0))) or out
	if int(does.get(&"critical_stages", 0)) != 0:
		out = _sharpen(mon, int(does[&"critical_stages"])) or out
	return out


func _restore(mon: Gen5Battler, does: Dictionary, place: int) -> bool:
	var out: bool = false
	if bool(does.get(&"revive", false)) and mon.is_fainted():
		revived.append(mon.id)
		out = revive(mon.id, _amount(mon, does), [SET, 3, mon.id])
	if bool(does.get(&"pp_restore", false)):
		out = _refill(mon, place, int(does[&"pp_restored"]), true) or out
	if bool(does.get(&"pp_restore_all", false)):
		out = _refill_all(mon, int(does[&"pp_restored"])) or out
	if bool(does.get(&"hp_restore", false)) and not mon.is_full() and not mon.is_fainted():
		heal(mon.id, _amount(mon, does), [SET, 0x183, mon.id], NOBODY, true)
		out = true
	return out


func _amount(mon: Gen5Battler, does: Dictionary) -> int:
	return maxi(1, Gen4MonItems.healed_hp(int(does[&"hp_restored"]), mon.max_hp))


func _raise(mon: Gen5Battler, stat: int, change: int) -> bool:
	if change == 0 or not is_out(mon.id) or mon.is_fainted() or not mon.can_change(stat, change):
		return false
	change_stat(mon.id, [mon.id], stat, change, {"shows": true})
	return true


func _sharpen(mon: Gen5Battler, stages: int) -> bool:
	var out: bool = not mon.has_flag(STAYS_FOCUSED)
	mon.set_flag(STAYS_FOCUSED)
	if stages > 1 and mon.add_critical(stages - 1):
		out = true
	return out and announce([SET, 0x411, mon.id])


func _refill(mon: Gen5Battler, slot: int, amount: int, says: bool) -> bool:
	if slot not in range(4) or mon.known[slot].id == 0:
		return false
	var known: Gen5Battler.Slot = mon.known[slot]
	var lacks: int = known.most - known.pp
	if amount != Gen4MonItems.FULL_PP or not says:
		lacks = mini(lacks, amount)
	return lacks > 0 and restore_pp(mon.id, slot, lacks, [SET, 0x186, mon.id, known.id] if says else [], false, true)


func _refill_all(mon: Gen5Battler, amount: int) -> bool:
	var out: bool = false
	for slot: int in 4:
		out = _refill(mon, slot, amount, false) or out
	return out and announce([SET, 0x189, mon.id])


func _urge(mon: Gen5Battler, number: int) -> int: ## The Wonder Launcher's own: -1 for another item, 0 when nothing came of it, 2 for no show.
	if number not in [Item.ITEM_URGE, Item.ABILITY_URGE, Item.ITEM_DROP, Item.RESET_URGE]:
		return -1
	if mon.is_hidden():
		return 0
	match number:
		Item.ITEM_URGE:
			return 0 if lists.has(&"reactive_items", mon.item) else int(eat_item(mon))
		Item.ABILITY_URGE:
			var before: int = open()
			if mon.ability != Ability.IMPOSTER:
				tell(ON_MEMBER_IN, Gen5BattleEvent.of(mon.id), OF_ABILITY)
			var out: int = outcome()
			close(before)
			return int(out == 2)
		Item.ITEM_DROP:
			var held: int = mon.item
			return int(held != 0 and set_item(mon.id, mon.id, 0, [SET, 0xE1, mon.id, held]))
	reset_stages([mon.id])
	return int(announce([SET, 0xE4, mon.id]))


func _throw(user: Gen5Battler, number: int) -> void: ## At the first foe that stands.
	var at: int = NOWHERE
	for place: int in expand(ALL_FOES, place_held(user.id)):
		if holder(place) != null and not holder(place).is_fainted():
			at = place
			break
	if at == NOWHERE:
		return
	if type != WILD:
		put("ball_throw", {"battler": at, "item": number, "shakes": 0, "caught": false, "critical": false, "blocked": true})
		say([STD, 0x43])
		return
	var target: Gen5Battler = holder(at)
	var row: Dictionary = _try_ball(target, number)
	row.merge({"battler": at, "item": number, "blocked": false, "new": bool(row["caught"]) and not has_caught(target.species)})
	put("ball_throw", row)
	if not bool(row["caught"]):
		say([STD, 0x3D + int(row["shakes"])])
	else:
		result = CAUGHT
		results["caught"] = target.record
		results["caught_slot"] = target.id % PARTY_SIZE
		results["caught_ball"] = number
		say_with_sound([STD, 0x41, target.id], CAUGHT_TUNE)
		put("music", {"id": WILD_VICTORY})
		if bool(row["new"]):
			say([STD, 0x42, target.id])
		if Gen2ModHost.awards_catch_experience() and gives_experience():
			next_steps([_share_out.bind(target)])
	_spend(clients[0], number)


func _try_ball(target: Gen5Battler, number: int) -> Dictionary: ## `CheckBallCapture`.
	if number == Item.MASTER_BALL:
		return {"shakes": SHAKES, "caught": true, "critical": false}
	var most: int = target.max_hp * 3
	var rate: int = most - target.hp * 2 << 12
	if bool(setup.get("dark_grass", false)):
		rate = fx_mul(rate, _by_caught(DARK_GRASS))
	rate *= int(Gen5Mon.record(data, target.species, target.form)["catch_rate"])
	rate = (fx_mul(rate, _ball_rate(target, number)) & 0xFFFFFFFF) / most
	match target.status():
		SLEEP, FREEZE:
			rate = fx_mul(rate, 0x2800)
		PARALYSIS, BURN, POISON:
			rate = fx_mul(rate, 0x1800)
	rate = rate * int(setup.get("capture_power", 100)) / 100
	var odds: int = _by_caught(CRITICAL_CAPTURE)
	var critical: bool = odds != 0 and roll(256) < fx_mul(mini(rate, HIGHEST), odds) / 6 >> 12
	var tries: int = 1 if critical else SHAKES
	if rate >= HIGHEST:
		return {"shakes": tries, "caught": true, "critical": critical}
	var under: int = fx_div(65536 << 12, fx_sqrt(fx_sqrt(fx_div(HIGHEST, rate)))) >> 12
	for shake: int in tries:
		if roll(65536) >= under:
			return {"shakes": shake, "caught": false, "critical": critical}
	return {"shakes": tries, "caught": true, "critical": critical}


func _by_caught(steps: Array) -> int:
	var count: int = (setup.get("caught", []) as Array).size()
	for step: Array in steps:
		if count > int(step[0]):
			return step[1]
	return 0


func _ball_rate(target: Gen5Battler, number: int) -> int:
	match number:
		Item.GREAT_BALL:
			return 0x1800
		Item.ULTRA_BALL:
			return 0x2000
		Item.NET_BALL:
			return 0x3000 if target.is_type(Type.WATER) or target.is_type(Type.BUG) else ONE
		Item.DIVE_BALL:
			return 0x3800 if bool(setup.get("fishing", false)) or terrain == TERRAIN_WATER else ONE
		Item.NEST_BALL:
			return (mini(41 - target.level, 40) << 12) / 10 if target.level < 30 else ONE
		Item.REPEAT_BALL:
			return 0x3000 if has_caught(target.species) else ONE
		Item.TIMER_BALL:
			return mini(turn * 0x4CD + ONE, 0x4000)
		Item.DUSK_BALL:
			return 0x3800 if _is_dark() else ONE
		Item.QUICK_BALL:
			return 0x5000 if turn == 0 else ONE
	return ONE


func _is_dark() -> bool:
	var ground: int = int(setup.get("background", 0))
	return ground in DARK_GROUNDS or bool(setup.get("night", false)) and lists.has(&"dusk_grounds", ground)
