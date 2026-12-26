class_name Gen4Poffins
extends RefCounted

## The Poffins a player keeps (`poffin.c`), the oldest first: rows of `type`, five `flavors` and `smoothness`.

enum Type { RICH = 25, OVERRIPE, FOUL, MILD, NONE = 30 } ## The first 25 are five times the strongest flavour and the next.
const KEY: String = "poffins"
const MOST: int = 100
const FLAVORS: int = 5
const STRONG: int = 50
const MOST_LEVEL: int = 99
const FOUL_FLAVORS: int = 3
const FOUL_TASTE: int = 2
const NAMES: Dictionary = {&"diamond": 414, &"platinum": 465}


static func of(state: Gen4State) -> Array:
	return state.extra.get_or_add(KEY, [])


static func add(state: Gen4State, poffin: Dictionary, count: int = 1) -> bool: ## Whether they all fitted.
	for turn: int in count:
		if of(state).size() >= MOST:
			return false
		of(state).append(poffin.duplicate(true))
	return true


static func make(flavors: Array, smoothness: int, random: Gen3Random, foul: bool = false) -> Dictionary: ## `Poffin_MakePoffin`
	var tasted: Array = range(FLAVORS).filter(func(flavor: int) -> bool: return int(flavors[flavor]) > 0)
	if foul or tasted.is_empty():
		return {"type": Type.FOUL, "flavors": _foul_flavors(random), "smoothness": smoothness}
	var type: int = Type.OVERRIPE
	if tasted.size() == 3:
		type = Type.RICH
	elif tasted.size() < 3:
		if int(flavors[tasted[0]]) < int(flavors[tasted[-1]]):
			tasted.reverse()
		type = tasted[0] * FLAVORS + tasted[-1]
	if flavors.max() >= STRONG:
		type = Type.MILD
	return {"type": type, "flavors": flavors.duplicate(), "smoothness": smoothness}


static func _foul_flavors(random: Gen3Random) -> Array:
	var out: Array = [0, 0, 0, 0, 0]
	while out.count(FOUL_TASTE) < FOUL_FLAVORS:
		out[random.next() % FLAVORS] = FOUL_TASTE
	return out


static func level(poffin: Dictionary) -> int: ## `Poffin_CalcLevel`
	var strongest: int = int(poffin["type"]) / FLAVORS
	return mini(int(poffin["flavors"][strongest] if strongest < FLAVORS else poffin["flavors"].max()), MOST_LEVEL)


static func liking(poffin: Dictionary, personality: int) -> int: ## `PoffinCase_GetPoffinPreference`: 1 when a Pokémon likes it, -1 when it does not.
	var taste: int = 0
	for flavor: int in FLAVORS:
		taste += int(poffin["flavors"][flavor]) * Gen4Mon.flavor_affinity(personality, flavor)
	return signi(taste)


static func attributes(poffin: Dictionary) -> Array: ## What [method Gen4SummaryRules.feed] takes.
	return poffin["flavors"] + [poffin["smoothness"]]


static func title(data: GameData, type: int) -> String:
	return data.gen4_text(NAMES[Gen4Layout.family(data.id)])[type]
