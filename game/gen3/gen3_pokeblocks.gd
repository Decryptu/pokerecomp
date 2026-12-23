class_name Gen3Pokeblocks
extends RefCounted # `gSaveBlock1Ptr->pokeblocks`: the case's forty slots over [member Gen3EventData.pokeblocks], each `struct Pokeblock` as `[color, spicy, dry, sweet, bitter, sour, feel]`.

const SLOTS: int = 40
const COLOR: int = 0
const FIRST_FLAVOR: int = 1 # Spicy, dry, sweet, bitter and sour, which condition a Pokémon's cool, beauty, cute, smart and tough.
const FLAVORS: int = 5
const FEEL: int = 6
const NONE: Array[int] = [0, 0, 0, 0, 0, 0, 0]
const SHOWN_FEEL: int = 99
const SHEEN: int = 5 # Where a Pokémon's `contest` keeps it, past the five conditions.
const FULL: int = 255 # A condition's and the sheen's most.
const FAVORITE_AMOUNT: int = 20 # `sFavoritePokeblocksTable`'s single flavor and feel; its colors are 1 to 5 in the flavors' order.

var slots: Array # The save's own array; a slot past its end is empty.
var _assets: Gen3Assets
var _game: StringName


func _init(data: GameData, events: Gen3EventData) -> void:
	slots = events.pokeblocks
	_assets = data.gen3_assets(&"pokeblock")
	_game = data.id


func at(slot: int) -> Array:
	return slots[slot] if slot >= 0 and slot < slots.size() else NONE


func filled(slot: int) -> bool:
	return int(at(slot)[COLOR]) != 0


func count() -> int:
	return range(slots.size()).filter(filled).size()


func first_free() -> int: # `GetFirstFreePokeblockSlot`, -1 for a full case.
	for slot: int in SLOTS:
		if not filled(slot):
			return slot
	return -1


func add(block: Array) -> bool: # `AddPokeblock`.
	var slot: int = first_free()
	if slot >= 0:
		_put(slot, block)
	return slot >= 0


func clear(slot: int) -> bool: # `TryClearPokeblock`: the slot stays empty until the case is next opened.
	if not filled(slot):
		return false
	_put(slot, NONE)
	return true


func compact() -> void: # `CompactPokeblockSlots`, whose trades keep the order.
	slots.assign(slots.filter(func(block: Array) -> bool: return int(block[COLOR]) != 0))


func swap(from: int, to: int) -> void: # Ruby and Sapphire's.
	var held: Array = at(from)
	_put(from, at(to))
	_put(to, held)


func move(from: int, to: int) -> void: # `SwapPokeblockMenuItems`: Emerald drops the block in front of [param to]'s.
	if from == to or not filled(from):
		return
	var held: Array = slots.pop_at(from)
	slots.insert(to - 1 if to > from else to, held)


func _put(slot: int, block: Array) -> void:
	while slots.size() <= slot:
		slots.append(NONE.duplicate())
	slots[slot] = block.duplicate()


static func level(block: Array) -> int: # `GetHighestPokeblocksFlavorLevel`.
	return int(block.slice(FIRST_FLAVOR, FIRST_FLAVOR + FLAVORS).max())


static func feel(block: Array) -> int: # `GetPokeblocksFeel`.
	return mini(int(block[FEEL]), SHOWN_FEEL)


func gain(nature: int, block: Array) -> int: # `PokeblockGetGain`: above 0 a Pokémon of that nature likes it, below 0 it does not.
	var tastes: PackedByteArray = _assets.bytes("tastes")
	var total: int = 0
	for flavor: int in FLAVORS if tastes.size() >= (nature + 1) * FLAVORS else 0:
		total += int(block[FIRST_FLAVOR + flavor]) * tastes.decode_s8(nature * FLAVORS + flavor)
	return total


func likes(nature: int, flavor: int) -> int: # That nature's -1, 0 or 1 for one flavor.
	var single: Array[int] = NONE.duplicate()
	single[FIRST_FLAVOR + flavor] = 1
	return gain(nature, single)


func feed(mon: Dictionary, block: Array) -> Array[int]: # `AddPokeblockToConditions`: how far each condition went; a flavor its nature minds counts a tenth more or less.
	var changes: Array[int] = [0, 0, 0, 0, 0]
	var contest: Array = mon["contest"]
	if int(contest[SHEEN]) == FULL:
		return changes
	var nature: int = Gen3Mon.nature(mon)
	var way: int = signi(gain(nature, block))
	for flavor: int in FLAVORS:
		var amount: int = int(block[FIRST_FLAVOR + flavor])
		if way != 0 and likes(nature, flavor) == way:
			amount += way * ((amount + 5) / 10)
		var before: int = int(contest[flavor])
		contest[flavor] = clampi(before + amount, 0, FULL)
		changes[flavor] = int(contest[flavor]) - before
	contest[SHEEN] = mini(int(contest[SHEEN]) + int(block[FEEL]), FULL)
	return changes


func favorite(nature: int) -> int: # `CopyMonFavoritePokeblockName`'s color, 0 for a nature with no favorite.
	for flavor: int in FLAVORS:
		if likes(nature, flavor) * FAVORITE_AMOUNT > 0:
			return flavor + 1
	return 0


func title(color: int) -> String: # `gPokeblockNames`.
	var bytes: PackedByteArray = _assets.bytes("name_%d" % (color - 1))
	return Gen3Text.decode_fixed(_game, bytes, 0, bytes.size())
