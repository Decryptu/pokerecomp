class_name Gen5Shortcuts
extends RefCounted

## What the Y button's menu offers, in the player's own order: the key items that were registered, and
## the pages whose box is checked. They are kept by number in `state.extra.shortcuts`.

enum Kind {
	BICYCLE, TOWN_MAP, VS_RECORDER, PAL_PAD, SUPER_ROD, DOWSING_MACHINE, GRACIDEA, FUSING_SPLICERS, PARTING_SPLICERS, SUMMARY, SKILLS, RIBBONS, ITEMS, MEDICINE,
	MACHINES, BERRIES, KEY_ITEMS, FREE_SPACE, POKEDEX, POKEDEX_SEARCH, POKEDEX_ENTRY, POKEDEX_AREA, POKEDEX_VOICE, POKEDEX_FORMS, TRAINER_CARD, CARD_BACK, BADGES,
	OPTIONS, XTRANSCEIVER, MEDAL_BOX, PARTY, POKEDEX_AWARDS, HABITATS, REVEAL_GLASS, NONE = -1,
}
const OF_ITEMS: Dictionary[int, Kind] = {
	450: Kind.BICYCLE, 447: Kind.SUPER_ROD, 442: Kind.TOWN_MAP, 465: Kind.VS_RECORDER, 437: Kind.PAL_PAD, 471: Kind.DOWSING_MACHINE,
	466: Kind.GRACIDEA, 621: Kind.XTRANSCEIVER, 626: Kind.XTRANSCEIVER, 627: Kind.MEDAL_BOX, 628: Kind.FUSING_SPLICERS,
	629: Kind.PARTING_SPLICERS, 638: Kind.REVEAL_GLASS,
}
const LATER: Array[Kind] = [Kind.FUSING_SPLICERS, Kind.PARTING_SPLICERS, Kind.FREE_SPACE]
const FIRST_COUNT: int = 25


static func numbered(first_pair: bool) -> Array: ## The kinds in the order of a pair's own numbers.
	var all: Array = Kind.values().filter(func(kind: int) -> bool: return kind != Kind.NONE)
	return all.filter(func(kind: int) -> bool: return kind not in LATER).slice(0, FIRST_COUNT) if first_pair else all


static func listed(state: Gen4State) -> Array[int]:
	var out: Array[int] = []
	for shortcut: Variant in state.extra.get("shortcuts", []):
		out.append(int(shortcut))
	return out


static func has(state: Gen4State, shortcut: Kind) -> bool:
	return shortcut in listed(state)


static func put(state: Gen4State, shortcut: Kind, on: bool) -> void: ## A new one goes to the end.
	var now: Array[int] = listed(state)
	now.erase(shortcut)
	if on and shortcut != Kind.NONE:
		now.insert(listed(state).find(shortcut) if has(state, shortcut) else now.size(), shortcut)
	state.extra["shortcuts"] = now


static func of_item(item: int) -> Kind:
	return OF_ITEMS.get(item, Kind.NONE)


static func item_of(shortcut: Kind) -> int: ## 0 for a page.
	var found: Variant = OF_ITEMS.find_key(shortcut)
	return 0 if found == null else int(found)


static func move(state: Gen4State, from: int, to: int) -> void: ## By places in the list.
	var now: Array[int] = listed(state)
	now.insert(to, now.pop_at(from))
	state.extra["shortcuts"] = now


static func swap_splicers(state: Gen4State) -> void: ## The two are never owned together.
	var other: Dictionary[int, int] = {Kind.FUSING_SPLICERS: Kind.PARTING_SPLICERS, Kind.PARTING_SPLICERS: Kind.FUSING_SPLICERS}
	state.extra["shortcuts"] = listed(state).map(func(shortcut: int) -> int: return other.get(shortcut, shortcut))
