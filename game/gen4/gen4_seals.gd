class_name Gen4Seals
extends RefCounted

## The Seal Case and its twelve Ball Capsules (`ball_seal_info.c`). `state.extra.seals` counts what lies in the
## case, by number from 1. `state.extra.capsules` has the bytes of each capsule, as a Pokémon's `seals` are: eight
## places of a kind, 0 for none, and where it sits on the touch screen while the capsule is edited.

const KEY: String = "seals"
const CAPSULES_KEY: String = "capsules"
const KINDS: int = 80
const CAPSULES: int = 12
const PLACES: int = 8
const SEAL: int = 3 ## Bytes of a place.
const MOST: int = 99 ## Of a kind, those on capsules among them.
const TYPES: StringName = &"seal_types"
const TYPE_ROW: int = 10
const FIRST_PICTURE: int = 39 ## HeartGold's, whose stars come in pairs the wrong way round.
const STARS := Vector2i(7, 12)
const SWAPPED: Dictionary = {17: 4, 18: 4, 19: 4, 20: 4, 21: -4, 22: -4, 23: -4, 24: -4} ## Smoke and electricity: how much further their particles are.


static func capsules(state: Gen4State) -> Array:
	var all: Array = state.extra.get_or_add(CAPSULES_KEY, [])
	while all.size() < CAPSULES:
		all.append(bare())
	return all


static func bare() -> Array:
	var out: Array = []
	out.resize(PLACES * SEAL)
	out.fill(0)
	return out


static func is_bare(capsule: Array) -> bool:
	return listed(capsule).is_empty()


static func listed(capsule: Array) -> Array: ## `[kind, x, y]` of each seal on it, as a battle has them.
	return range(capsule.size() / SEAL).map(func(place: int) -> Array: return capsule.slice(place * SEAL, (place + 1) * SEAL)).filter(func(seal: Array) -> bool: return int(seal[0]) != 0)


static func in_case(state: Gen4State, seal: int) -> int:
	return int((state.extra.get(KEY, {}) as Dictionary).get(seal, 0))


static func in_use(state: Gen4State, seal: int) -> int:
	var out: int = 0
	for capsule: Array in state.extra.get(CAPSULES_KEY, []):
		for place: int in PLACES:
			out += int(int(capsule[place * SEAL]) == seal)
	return out


static func owned(state: Gen4State, seal: int) -> int: ## `SealCase_CountSealOccurrenceAnywhere`
	return in_case(state, seal) + in_use(state, seal)


static func kinds(state: Gen4State) -> Array: ## Those one has any of.
	return range(1, KINDS + 1).filter(func(seal: int) -> bool: return owned(state, seal) > 0)


static func kinds_with(state: Gen4State, capsule: Array) -> Array: ## Diamond and Pearl list those of the case and of the capsule at hand.
	return kinds(state).filter(func(seal: int) -> bool: return in_case(state, seal) > 0 or listed(capsule).any(func(row: Array) -> bool: return int(row[0]) == seal))


static func total(state: Gen4State) -> int:
	return range(1, KINDS + 1).reduce(func(sum: int, seal: int) -> int: return sum + owned(state, seal), 0)


static func put(state: Gen4State, seal: int, count: int) -> void: ## So many in the case.
	var case: Dictionary = state.extra.get_or_add(KEY, {})
	if count <= 0:
		case.erase(seal)
	else:
		case[seal] = count


static func fits(state: Gen4State, seal: int, amount: int) -> bool:
	return in_case(state, seal) + amount >= 0 if amount < 0 else owned(state, seal) + amount <= MOST


static func give(state: Gen4State, seal: int, amount: int = 1) -> bool: ## `GiveOrTakeSeal`: all of them or none.
	if not fits(state, seal, amount):
		return false
	put(state, seal, in_case(state, seal) + amount)
	return true


static func put_back(state: Gen4State, seal: int) -> void: ## `GiveOrTakeSeal2`, of one that has left its capsule.
	put(state, seal, mini(in_case(state, seal) + 1, MOST))


static func wearer(state: Gen4State, index: int) -> int: ## The place in the party of the Pokémon with that capsule, or -1.
	return state.party.rfind_custom(func(mon: Dictionary) -> bool: return int(mon.get("capsule", 0)) == index + 1)


static func dress(state: Gen4State, slot: int, index: int) -> void: ## With a copy, which stays as it is until the capsule is edited again.
	state.party[slot]["capsule"] = index + 1
	state.party[slot]["seals"] = (capsules(state)[index] as Array).duplicate()


static func undress(state: Gen4State, index: int) -> void: ## The Pokémon keeps the seals it can no longer show, as on a cartridge.
	var slot: int = wearer(state, index)
	if slot >= 0:
		state.party[slot]["capsule"] = 0


static func swap(state: Gen4State, one: int, other: int) -> void:
	var wearers: Array[int] = [wearer(state, one), wearer(state, other)]
	if wearers[0] >= 0:
		state.party[wearers[0]]["capsule"] = other + 1
	if wearers[1] >= 0:
		state.party[wearers[1]]["capsule"] = one + 1
	var all: Array = capsules(state)
	var kept: Array = all[one]
	all[one] = all[other]
	all[other] = kept


static func picture(files: Gen4Files, seal: int) -> int: ## The member of `cb_data` with its characters.
	var types: PackedByteArray = Gen4Tables.of(files, TYPES)
	if not types.is_empty():
		return types.decode_u16(seal * TYPE_ROW)
	var star: int = seal - STARS.x
	return FIRST_PICTURE + seal + (1 - star % 2 * 2 if star >= 0 and seal <= STARS.y else 0)


static func title(data: GameData, seal: int) -> String:
	return data.gen4_names(&"seals")[title_entry(data, seal)]


static func title_entry(data: GameData, seal: int) -> int: ## `CapsuleMenu_GetSealNameIndex`
	var types: PackedByteArray = Gen4Tables.of(data.gen4_files(), TYPES)
	return seal if types.is_empty() else types[seal * TYPE_ROW + 2]


static func burst(seal: int) -> int: ## How far its particles are from the first seal's, that being 1.
	return seal + int(SWAPPED.get(seal, 0))
