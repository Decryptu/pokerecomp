class_name Gen3ItemEffect
extends RefCounted # `PokemonUseItemEffects` on a party row. The battle-only bits of a `gItemEffect_*` are read by the battle from [method row].

const FIRST_ITEM: int = 13 # ITEM_POTION.
const ARGUMENTS: int = 6
const LEVEL_UP: int = 0x40
const REVIVE: int = 0x40
const EVOLUTION_STONE: int = 0x80
const EV_LIMIT: int = 100 # `EV_ITEM_RAISE_LIMIT`.
const PP_UP: int = 0x20
const PP_MAX: int = 0x10
const HEAL_FULL: int = 0xFF
const HEAL_HALF: int = 0xFE
const HEAL_LEVEL_UP: int = 0xFD
const CURES: Dictionary = {0x20: Gen3Mon.SLEEP_MASK, 0x10: Gen3Mon.POISON | Gen3Mon.TOXIC | Gen3Mon.TOXIC_COUNTER, 0x08: Gen3Mon.BURN,
	0x04: Gen3Mon.FREEZE, 0x02: Gen3Mon.PARALYSIS}
const HP_EV_STATS: Array[int] = [0, 1] # `sGetMonDataEVConstants` in the two bytes' bit order.
const OTHER_EV_STATS: Array[int] = [2, 3, 5, 4]
const FRIENDSHIP_FLOORS: Array[int] = [0, 100, 200, 256]

var _data: GameData
var _mon: Dictionary = {}
var _row := PackedByteArray()
var _at: int = ARGUMENTS
var _slot: int = 0
var _worked: bool = false
var _friendship_only: bool = false
var _full: bool = false


static func row(data: GameData, item: int) -> PackedByteArray: # The item's ten bytes, empty when `gItemEffectTable` has none.
	var effects: PackedByteArray = data.gen3_assets(&"mon").bytes("item_effects")
	var at: int = (item - FIRST_ITEM) * Gen3MonAssets.EFFECT_BYTES
	if item < FIRST_ITEM or at + Gen3MonAssets.EFFECT_BYTES > effects.size():
		return PackedByteArray()
	var out: PackedByteArray = effects.slice(at, at + Gen3MonAssets.EFFECT_BYTES)
	return out if out.count(0) != out.size() else PackedByteArray()


static func use(data: GameData, mon: Dictionary, item: int, slot: int = 0, map_section: int = -1, level_up_hp: int = 0, worked: bool = false) -> bool: # False where nothing would change. [param slot] is the move a PP item was aimed at, and [param worked] whether a battler already gained by it. A stone answers through [method Gen3Mon.item_evolution].
	var effect := Gen3ItemEffect.new()
	effect._data = data
	effect._mon = mon
	effect._row = row(data, item)
	effect._slot = slot
	effect._worked = worked
	return not effect._row.is_empty() and effect._apply(map_section, level_up_hp)


static func needs_move(data: GameData, item: int) -> bool: # `GetItemEffectType`'s ITEM_EFFECT_PP_UP, PP_MAX and HEAL_PP on one move.
	var effect: PackedByteArray = row(data, item)
	return not effect.is_empty() and (effect[4] & (PP_UP | 0x10) != 0 or effect[5] & PP_MAX != 0)


static func revives(data: GameData, item: int) -> bool:
	var effect: PackedByteArray = row(data, item)
	return not effect.is_empty() and effect[4] & REVIVE != 0


func _apply(map_section: int, level_up_hp: int) -> bool:
	if _row[3] & LEVEL_UP != 0 and int(_mon["level"]) < Gen3Mon.MAX_LEVEL:
		_mon["exp"] = maxi(int(_mon["exp"]), Gen3Mon.exp_for_level(_data, int(_mon["species"]), int(_mon["level"]) + 1))
		Gen3Mon.calculate_stats(_data, _mon)
		_worked = true
	for bit: int in CURES:
		if _row[3] & bit != 0 and int(_mon["status"]) & int(CURES[bit]) != 0:
			_mon["status"] = int(_mon["status"]) & ~int(CURES[bit])
			_worked = true
	if _row[4] & PP_UP != 0:
		_raise_pp(1)
	_change_evs(_row[4], HP_EV_STATS)
	if _full:
		return false
	if _row[4] & 0x04 != 0:
		_heal_hp(level_up_hp)
	if _row[4] & 0x08 != 0:
		_heal_pp()
	_change_evs(_row[5], OTHER_EV_STATS)
	if _full:
		return false
	if _row[5] & PP_MAX != 0:
		_raise_pp(3)
	_change_friendship(map_section)
	return _worked


func _next() -> int:
	_at += 1
	return _row[_at - 1] if _at <= _row.size() else 0


func _change_evs(bits: int, stats: Array[int]) -> void: # A stat already at the item's limit leaves its argument unread, as the cartridge does.
	for index: int in stats.size():
		if bits >> index & 1 == 0 or _full:
			continue
		var stat: int = stats[index]
		var change: int = _row[_at] if _row[_at] < 128 else _row[_at] - 256
		var value: int = int(_mon["evs"][stat])
		if change > 0:
			var total: int = Gen3Mon.ev_total(_mon)
			if total >= Gen3Mon.MAX_TOTAL_EVS:
				_full = true
				return
			if value >= EV_LIMIT:
				continue
			value += mini(mini(change, EV_LIMIT - value), Gen3Mon.MAX_TOTAL_EVS - total)
		elif value == 0:
			_friendship_only = true
			_at += 1
			continue
		else:
			value = maxi(value + change, 0)
		_mon["evs"][stat] = value
		Gen3Mon.calculate_stats(_data, _mon)
		_at += 1
		_worked = true


func _heal_hp(level_up_hp: int) -> void:
	var hp: int = int(_mon["hp"])
	var most: int = Gen3Mon.max_hp(_mon)
	var amount: int = _next()
	if (_row[4] & REVIVE != 0) != (hp == 0) or hp == most:
		return
	match amount:
		HEAL_FULL: amount = most
		HEAL_HALF: amount = maxi(most / 2, 1)
		HEAL_LEVEL_UP: amount = level_up_hp
	_mon["hp"] = mini(hp + amount, most)
	_worked = true


func _heal_pp() -> void:
	var one: bool = _row[4] & 0x10 != 0
	var amount: int = _next()
	for slot: int in (_mon["moves"] as Array).size():
		var most: int = Gen3Mon.slot_max_pp(_data, _mon, slot)
		if (not one or slot == _slot) and int(_mon["pp"][slot]) != most:
			_mon["pp"][slot] = mini(int(_mon["pp"][slot]) + amount, most)
			_worked = true


func _raise_pp(ups: int) -> void: # PP Up and PP Max refuse a move with under five PP.
	if _slot >= (_mon["moves"] as Array).size():
		return
	var before: int = Gen3Mon.slot_max_pp(_data, _mon, _slot)
	if int(_mon["pp_ups"][_slot]) >= 3 or before < 5:
		return
	_mon["pp_ups"][_slot] = mini(int(_mon["pp_ups"][_slot]) + ups, 3)
	_mon["pp"][_slot] = int(_mon["pp"][_slot]) + Gen3Mon.slot_max_pp(_data, _mon, _slot) - before
	_worked = true


func _change_friendship(map_section: int) -> void: # `UPDATE_FRIENDSHIP_FROM_ITEM`, by which third the friendship began in.
	var friendship: int = int(_mon["friendship"])
	for third: int in 3:
		if _row[5] & (0x20 << third) == 0:
			continue
		var change: int = _next()
		if (_worked or _friendship_only) and friendship >= FRIENDSHIP_FLOORS[third] and friendship < FRIENDSHIP_FLOORS[third + 1]:
			Gen3Mon.change_friendship(_data, _mon, change if change < 128 else change - 256, map_section)
			_worked = true
