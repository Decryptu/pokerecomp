class_name Gen4MonItems
extends RefCounted

## `item_use_pokemon.c`: what an item does to a party Pokémon outside its hands: medicines, vitamins,
## Rare Candies, PP items. [method params] is `ItemPartyParam`, which the battle reads too.

const FLAGS: Array[StringName] = [ ## The single bits of the first two and of the sixth to eighth bytes, in order.
	&"heal_sleep", &"heal_poison", &"heal_burn", &"heal_freeze", &"heal_paralysis", &"heal_confusion", &"heal_attract", &"guard_spec",
	&"revive", &"revive_all", &"level_up", &"evolve",
]
const LATE_FLAGS: Array[StringName] = [
	&"pp_up", &"pp_max", &"pp_restore", &"pp_restore_all", &"hp_restore", &"give_hp", &"give_attack", &"give_defense", &"give_speed", &"give_sp_attack", &"give_sp_defense",
	&"give_friendship_low", &"give_friendship_med", &"give_friendship_high",
]
const UNLIMITED: int = 11 ## Before the friendship's Generation 5 has another: a feather's effort does not stop where a vitamin's does.
const EVS: Array[StringName] = [&"hp", &"attack", &"defense", &"speed", &"sp_attack", &"sp_defense"]
const STATUS_BITS: Dictionary = {&"heal_sleep": 7, &"heal_poison": 0xF88, &"heal_burn": 0x10, &"heal_freeze": 0x20, &"heal_paralysis": 0x40}
const FULL_HP: int = 255
const HALF_HP: int = 254
const QUARTER_HP: int = 253
const FULL_PP: int = 127
const VITAMIN_LIMIT: int = 100
const PP_UP_REQUIREMENT: int = 5 ## Sketch takes no PP Up.
const MAX_PP_UPS: int = 3

static var _params: Dictionary = {}


static func params(data: GameData, item: int) -> Dictionary: ## The item's effects by name, empty for one no Pokémon takes.
	var row: Dictionary = data.item(item) if item != 0 else {}
	var hex: String = String(row.get("use", ""))
	if int(row.get("party_use", 0)) != 1 or hex.length() < 36:
		return {}
	var key: String = "%d %s" % [data.generation, hex]
	if not _params.has(key):
		_params[key] = _parse(hex.hex_decode(), data.generation == RomRegistry.GEN5)
	return _params[key]


static func _parse(use: PackedByteArray, unova: bool) -> Dictionary:
	var out: Dictionary = {}
	for bit: int in FLAGS.size():
		out[FLAGS[bit]] = use.decode_u16(0) >> bit & 1 != 0
	out[&"attack_stages"] = use[1] >> 4
	out[&"defense_stages"] = use[2] & 0xF
	out[&"sp_attack_stages"] = use[2] >> 4
	out[&"sp_defense_stages"] = use[3] & 0xF
	out[&"speed_stages"] = use[3] >> 4
	out[&"accuracy_stages"] = use[4] & 0xF
	out[&"critical_stages"] = use[4] >> 4 & 3
	var late: int = use[4] >> 6 | use[5] << 2 | use[6] << 10
	for bit: int in LATE_FLAGS.size():
		out[LATE_FLAGS[bit]] = late >> (bit + int(unova and bit >= UNLIMITED)) & 1 != 0
	out[&"unlimited"] = unova and late >> UNLIMITED & 1 != 0
	out[&"lowers_any"] = unova
	for stat: int in EVS.size():
		out[StringName("%s_evs" % EVS[stat])] = use.decode_s8(7 + stat)
	out[&"hp_restored"] = use[13]
	out[&"pp_restored"] = use[14]
	out[&"friendship_low"] = use.decode_s8(15)
	out[&"friendship_med"] = use.decode_s8(16)
	out[&"friendship_high"] = use.decode_s8(17)
	return out


static func healed_hp(amount: int, most: int) -> int: ## `RestorePokemonHP`'s codes for the whole, a half and a quarter.
	match amount:
		_ when most == 1: return 1
		FULL_HP: return most
		HALF_HP: return most / 2
		QUARTER_HP: return most / 4
	return amount


## `Pokemon_CheckItemEffects`: whether [param item] would do anything to [param mon]; [param slot] is the move a PP item is for.
static func can_use(data: GameData, mon: Dictionary, item: int, slot: int = 0) -> bool:
	var does: Dictionary = params(data, item)
	if does.is_empty():
		return false
	if STATUS_BITS.keys().any(func(cure: StringName) -> bool: return does[cure] and int(mon["status"]) & int(STATUS_BITS[cure]) != 0):
		return true
	var hp: int = int(mon["hp"])
	if (does[&"revive"] or does[&"revive_all"]) and not does[&"level_up"]:
		if hp == 0:
			return true
	elif does[&"hp_restore"] and hp != 0 and hp < Gen4Mon.max_hp(mon):
		return true
	if does[&"level_up"] and int(mon["level"]) < Gen4Mon.MAX_LEVEL or does[&"evolve"] and Gen4Mon.item_evolution(data, mon, item) != 0:
		return true
	return _would_fill(data, mon, does, slot) or _would_train(mon, does)


static func _would_fill(data: GameData, mon: Dictionary, does: Dictionary, slot: int) -> bool: ## Its PP.
	if (does[&"pp_up"] or does[&"pp_max"]) and _takes_pp_up(data, mon, slot) or does[&"pp_restore"] and _lacks_pp(data, mon, slot):
		return true
	return does[&"pp_restore_all"] and range((mon["moves"] as Array).size()).any(func(place: int) -> bool: return _lacks_pp(data, mon, place))


static func _would_train(mon: Dictionary, does: Dictionary) -> bool:
	for stat: int in EVS.size():
		if not does[StringName("give_%s" % EVS[stat])] or stat == 0 and int(mon["species"]) == Gen4Mon.SHEDINJA:
			continue
		var change: int = does[StringName("%s_evs" % EVS[stat])]
		var now: int = int(mon["evs"][stat])
		if change > 0 and now < _limit(does, change) and Gen4Mon.ev_total(mon) < Gen4Mon.MAX_TOTAL_EVS or change < 0 and (now > 0 or _would_befriend(mon, does)):
			return true
	return false


static func _limit(does: Dictionary, change: int) -> int: ## Of one stat's effort; Sinnoh's berries bring down to a vitamin's all that is over.
	return Gen4Mon.MAX_STAT_EVS if does[&"unlimited"] or change < 0 and does[&"lowers_any"] else VITAMIN_LIMIT


static func _tier(mon: Dictionary) -> String:
	return "low" if int(mon["friendship"]) < 100 else ("med" if int(mon["friendship"]) < 200 else "high")


static func _would_befriend(mon: Dictionary, does: Dictionary) -> bool:
	return int(mon["friendship"]) < Gen4Mon.MAX_FRIENDSHIP and does[StringName("give_friendship_" + _tier(mon))] and int(does[StringName("friendship_" + _tier(mon))]) > 0


static func _lacks_pp(data: GameData, mon: Dictionary, slot: int) -> bool:
	return slot < (mon["moves"] as Array).size() and int(mon["pp"][slot]) < Gen4Mon.slot_max_pp(data, mon, slot)


static func _takes_pp_up(data: GameData, mon: Dictionary, slot: int) -> bool:
	return slot < (mon["moves"] as Array).size() and int(mon["pp_ups"][slot]) < MAX_PP_UPS and Gen4Mon.max_pp(data, int(mon["moves"][slot]), 0) >= PP_UP_REQUIREMENT


## `Pokemon_ApplyItemEffects`: does it, and says whether anything changed. Evolving is the caller's, with [method Gen4Mon.item_evolution].
static func use(data: GameData, mon: Dictionary, item: int, slot: int = 0, location: int = 0, befriend: Callable = Gen4Mon.change_friendship) -> bool:
	var does: Dictionary = params(data, item)
	if does.is_empty():
		return false
	var applied: bool = _cure(mon, does)
	var most: int = Gen4Mon.max_hp(mon)
	var fainted: bool = int(mon["hp"]) == 0
	if does[&"hp_restore"] and int(mon["hp"]) < most:
		mon["hp"] = mini(int(mon["hp"]) + healed_hp(does[&"hp_restored"], most), most)
		applied = true
	if does[&"level_up"] and int(mon["level"]) < Gen4Mon.MAX_LEVEL:
		mon["exp"] = maxi(int(mon["exp"]), Gen4Mon.exp_for_level(data, int(mon["species"]), int(mon["level"]) + 1))
		Gen4Mon.calculate_stats(data, mon)
		if fainted:
			mon["hp"] = maxi(Gen4Mon.max_hp(mon) - most, 1)
		applied = true
	applied = _give_pp(data, mon, does, slot) or applied
	var trains: bool = _train(data, mon, does)
	if not applied and not trains and _promises(does):
		return false
	if does[StringName("give_friendship_" + _tier(mon))]:
		var moved: bool = befriend.call(data, mon, does[StringName("friendship_" + _tier(mon))], location)
		return applied or trains or moved
	return applied or trains


static func _promises(does: Dictionary) -> bool: ## Whether it is for something else than friendship, which then does not grow alone.
	for name: StringName in STATUS_BITS.keys() + [&"hp_restore", &"level_up", &"evolve", &"pp_up", &"pp_max", &"pp_restore", &"pp_restore_all"]:
		if does[name]:
			return true
	return EVS.any(func(stat: StringName) -> bool: return does[StringName("give_%s" % stat)] and int(does[StringName("%s_evs" % stat)]) > 0)


static func _cure(mon: Dictionary, does: Dictionary) -> bool:
	var before: int = int(mon["status"])
	for cure: StringName in STATUS_BITS:
		if does[cure]:
			mon["status"] = int(mon["status"]) & ~int(STATUS_BITS[cure])
	return int(mon["status"]) != before


static func _give_pp(data: GameData, mon: Dictionary, does: Dictionary, slot: int) -> bool:
	var applied: bool = false
	if (does[&"pp_up"] or does[&"pp_max"]) and _takes_pp_up(data, mon, slot):
		var before: int = Gen4Mon.slot_max_pp(data, mon, slot)
		mon["pp_ups"][slot] = MAX_PP_UPS if does[&"pp_max"] and not does[&"pp_up"] else int(mon["pp_ups"][slot]) + 1
		mon["pp"][slot] = int(mon["pp"][slot]) + Gen4Mon.slot_max_pp(data, mon, slot) - before
		applied = true
	for place: int in (mon["moves"] as Array).size():
		if (does[&"pp_restore"] and place == slot or does[&"pp_restore_all"] and not does[&"pp_restore"]) and _lacks_pp(data, mon, place):
			var most: int = Gen4Mon.slot_max_pp(data, mon, place)
			mon["pp"][place] = most if int(does[&"pp_restored"]) == FULL_PP else mini(int(mon["pp"][place]) + int(does[&"pp_restored"]), most)
			applied = true
	return applied


static func _train(data: GameData, mon: Dictionary, does: Dictionary) -> bool: ## `CalculateEVUpdate`.
	var applied: bool = false
	for stat: int in EVS.size():
		if not does[StringName("give_%s" % EVS[stat])] or stat == 0 and int(mon["species"]) == Gen4Mon.SHEDINJA:
			continue
		var change: int = does[StringName("%s_evs" % EVS[stat])]
		var now: int = int(mon["evs"][stat])
		var others: int = Gen4Mon.ev_total(mon) - now
		if now == 0 and change < 0 or change > 0 and (now >= _limit(does, change) or now + others >= Gen4Mon.MAX_TOTAL_EVS):
			continue
		mon["evs"][stat] = mini(clampi(now + change, 0, _limit(does, change)), Gen4Mon.MAX_TOTAL_EVS - others)
		Gen4Mon.calculate_stats(data, mon)
		applied = true
	return applied
