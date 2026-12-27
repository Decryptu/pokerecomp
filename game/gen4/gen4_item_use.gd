class_name Gen4ItemUse
extends RefCounted

## What an item does when it is used from the bag, or by the button it is registered to
## (`item_use_functions.c`, HeartGold's `field_use_item.c`). The field says where the player stands and
## does what the row [method use] gives it says.

enum Refusal { NOT_NOW = -1, NONE = 0, CANNOT_DISMOUNT = 1, WITH_SOMEONE = 2, NOT_HERE = 3 } ## `ItemUseCheckResult`: Rowan's (or Oak's) words, or a line of the bag's own.

const BANKS: Dictionary = {&"diamond": 7, &"platinum": 7, &"heartgold": 10} ## The bag's texts.
const WORDS: Dictionary = {&"diamond": [199, 36], &"platinum": [213, 36], &"heartgold": [40, 37]} ## Bank and entry of "There's a time and place for everything!"
const LINES: Dictionary = { ## Entries of the bag's bank; HeartGold's in the second place.
	Refusal.CANNOT_DISMOUNT: [56, 57], Refusal.WITH_SOMEONE: [111, 118], Refusal.NOT_HERE: [112, 119],
}
const KINDS: Array[StringName] = [ ## `ITEM_USE_FUNC_*`, an item's `type`.
	&"message", &"medicine", &"town_map", &"explorer_kit", &"bicycle", &"journal", &"machine", &"read_mail", &"berry", &"poffin_case", &"pal_pad", &"poke_radar",
	&"water", &"mulch", &"honey", &"vs_seeker", &"old_rod", &"good_rod", &"super_rod", &"message", &"stone", &"escape_rope", &"azure_flute", &"vs_recorder", &"gracidea",
]
const HEARTGOLD_KINDS: Array[StringName] = [
	&"message", &"medicine", &"none", &"none", &"bicycle", &"none", &"machine", &"read_mail", &"berry", &"none", &"pal_pad", &"none",
	&"none", &"none", &"honey", &"none", &"old_rod", &"good_rod", &"super_rod", &"message", &"stone", &"escape_rope", &"none", &"apricorn_box", &"berry_pots",
	&"unown_report", &"dowsing_machine", &"gb_sounds", &"gracidea", &"vs_recorder",
]
const BAG_ONLY: Array[StringName] = [&"none", &"medicine", &"machine", &"read_mail", &"berry", &"mulch", &"honey", &"stone", &"escape_rope"] ## Without a function for the button.
const RODS: Array[StringName] = [&"old_rod", &"good_rod", &"super_rod"]
const SCRIPTS: Dictionary = {&"berry": 2801, &"water": 2802, &"mulch": 2803, &"vs_seeker": 8950, &"azure_flute": 2039}
const SPENT: Array[StringName] = [&"honey", &"escape_rope"]
const CAVE: int = 3 ## `MAP_TYPE_CAVE`, a header's `type`.
const NO_DIGGING: int = 0x2D ## `TILE_BEHAVIOR_FORBIDS_EXPLORATION_KIT`
const ALPH_SCRIPT: int = 3 ## Of either chamber's own scripts.
const POINT_CARD: int = 432
const SEAL_CASE: int = 434
const FASHION_CASE: int = 435
const COIN_CASE: int = 444
const WATER_STONE: int = 84
const COUNTERS: Dictionary = { ## `Bag_Text_*Message`, Sinnoh's entry and HeartGold's.
	0: [99, 102], POINT_CARD: [97, 100], SEAL_CASE: [92, 95], FASHION_CASE: [93, 96], COIN_CASE: [57, 58],
}
const GB_SOUNDS_ON: int = 104
const GB_SOUNDS_OFF: int = 105


static func bag_texts(data: GameData) -> PackedStringArray:
	return data.gen4_text(BANKS[Gen4Layout.family(data.id)])


static func kind(data: GameData, item: int) -> StringName:
	var kinds: Array[StringName] = HEARTGOLD_KINDS if Gen4Layout.family(data.id) == &"heartgold" else KINDS
	var type: int = int(data.item(item).get("type", 0))
	return kinds[type] if type < kinds.size() else &"none"


## Whether the item can be used where the player is. [param place] has what the field knows of it, everything
## missing being false or 0: `partner` (someone walks along), `costume` (HeartGold's Rocket uniform), `cycling`, `surfing`,
## `locked` (the bike cannot be left: a gate's rule, Cycling Road, a bridge for bikes), `cycling_road`, `closed` (a Safari
## Game or Pal Park), `under` and `ahead` (behaviours of the player's square and the next), `water` (the next can be surfed
## on), `elevated` (on a bridge above it), `header` (the map's [Gen4MapHeader] record), `occupied` (an event lies on
## the player's square), `distortion` (the Distortion World), `patch` ([Array] of `&"empty"`, `&"berry"` and `&"mulch"` for the
## berry patch ahead), `flute` (the Azure Flute is heard here) and `alph` (`&"escape_rope"` or `&"water_stone"`, in the
## chamber that waits for it).
static func refusal(data: GameData, item: int, place: Dictionary) -> Refusal:
	var what: StringName = kind(data, item)
	match what:
		&"none":
			return Refusal.NOT_NOW
		&"bicycle":
			return _bicycle(place)
		&"explorer_kit":
			return _need(_can_dig(place))
		&"vs_seeker":
			return _need(_on_main_matrix(place))
		&"azure_flute":
			return _need(place.get("flute", false))
		&"mulch":
			return _need(&"mulch" in place.get("patch", []))
	if what not in RODS + [&"poke_radar", &"water", &"escape_rope"]:
		return Refusal.NONE
	if place.get("partner", false):
		return Refusal.WITH_SOMEONE
	if place.get("costume", false):
		return Refusal.NOT_HERE
	match what:
		&"poke_radar":
			return _need(not place.get("cycling", false) and int(place.get("under", 0)) == Gen4FieldTiles.TALL_GRASS)
		&"water":
			return _need(&"berry" in place.get("patch", []))
		&"escape_rope":
			return _need(place.get("alph", &"") == &"escape_rope" or int((place.get("header", {}) as Dictionary).get("type", 0)) == CAVE and _header(place, "escape_rope"))
	if place.get("distortion", false):
		return Refusal.NOT_HERE
	return _need(place.get("water", false) and not place.get("elevated", false))


static func _need(met: bool) -> Refusal:
	return Refusal.NONE if met else Refusal.NOT_NOW


static func _header(place: Dictionary, key: String) -> bool:
	return bool((place.get("header", {}) as Dictionary).get(key, false))


static func _on_main_matrix(place: Dictionary) -> bool: ## `MapHeader_IsOnMainMatrix`
	return int((place.get("header", {}) as Dictionary).get("matrix", -1)) == 0


static func _bicycle(place: Dictionary) -> Refusal:
	if place.get("partner", false):
		return Refusal.WITH_SOMEONE
	if place.get("costume", false):
		return Refusal.NOT_HERE
	if place.get("locked", false):
		return Refusal.CANNOT_DISMOUNT
	var under: int = place.get("under", 0)
	var rough: bool = under == Gen4FieldTiles.VERY_TALL_GRASS or Gen4FieldTiles.mud(under) or Gen4FieldTiles.grassy_mud(under)
	return _need(not rough and _header(place, "bike") and not place.get("surfing", false))


static func _can_dig(place: Dictionary) -> bool: ## `CanUseExplorerKit`
	var held_back: bool = ["cycling_road", "closed", "surfing", "occupied"].any(func(key: String) -> bool: return bool(place.get(key, false)))
	var under: int = place.get("under", 0)
	return _on_main_matrix(place) and int((place["header"] as Dictionary).get("label", 0)) != 0 and not held_back and not Gen4FieldTiles.bridge(under) and under != NO_DIGGING


static func refusal_text(data: GameData, state: Gen4State, why: Refusal) -> String: ## `BagContext_FormatErrorMessage`
	if LINES.has(why):
		return bag_texts(data)[LINES[why][_side(data)]]
	var words: Array = WORDS[Gen4Layout.family(data.id)]
	return Gen4Text.filled(data.gen4_text(words[0])[words[1]], {0: state.player_name})


static func _side(data: GameData) -> int:
	return 1 if Gen4Layout.family(data.id) == &"heartgold" else 0


static func counter_text(data: GameData, state: Gen4State, item: int) -> String: ## `BagContext_FormatUsageMessage`: what a case or a card says of itself, empty for other items. No item at all explains the button.
	if not COUNTERS.has(item):
		return ""
	var first: int = {
		POINT_CARD: int(state.extra.get("battle_points", 0)), COIN_CASE: state.coins, SEAL_CASE: Gen4Seals.total(state), FASHION_CASE: _total(state, "accessories"),
	}.get(item, 0)
	return Gen4Text.filled(bag_texts(data)[COUNTERS[item][_side(data)]], {0: str(first), 1: str((state.extra.get("backdrops", {}) as Dictionary).size())})


static func _total(state: Gen4State, what: String) -> int: ## `state.extra` counts them by number.
	return (state.extra.get(what, {}) as Dictionary).values().reduce(func(sum: int, count: Variant) -> int: return sum + int(count), 0)


## What follows from using it, or with [param button] from the button it is registered to. The Honey and the Escape Rope
## have left the bag by then; what a script or a Pokémon uses up, they take. A row has the `item` and an `action`:
## `nothing`, `message` (`text`), `party` ([Gen4PartyPage] with its `how`), `script` (with `values` as its parameters),
## `fish` (`rod`, 0 to 2), `bicycle` (on or off), `honey` (as Sweet Scent), `escape_rope`, `poke_radar`, `gb_sounds` (`on` and
## `text`), or a screen: `town_map`, `journal`, `poffin_case`, `pal_pad`, `vs_recorder`, `apricorn_box`, `berry_pots`,
## `unown_report`, `read_mail`, `explorer_kit`, `dowsing_machine`.
static func use(data: GameData, state: Gen4State, item: int, place: Dictionary = {}, button: bool = false) -> Dictionary:
	var what: StringName = kind(data, item)
	if button and what in BAG_ONLY:
		return {"action": &"nothing", "item": item}
	var why: Refusal = refusal(data, item, place)
	if why != Refusal.NONE:
		return {"action": &"message", "item": item, "text": refusal_text(data, state, why)}
	var out: Dictionary = _row(data, state, item, what, place)
	out["item"] = item
	if out["action"] in SPENT:
		Gen4Bag.remove(data, state, item)
	return out


static func party_how(data: GameData, item: int) -> Dictionary: ## For [Gen4PartyPage], which the bag opens itself; empty for what needs no Pokémon.
	match kind(data, item):
		&"medicine", &"berry", &"stone", &"gracidea":
			return {"mode": Gen4PartyPage.Mode.USE, "item": item}
		&"machine":
			return {"mode": Gen4PartyPage.Mode.TEACH, "item": item, "move": Gen4BagRules.machine_move(data, item)}
	return {}


static func _row(data: GameData, state: Gen4State, item: int, what: StringName, place: Dictionary) -> Dictionary:
	var chamber: StringName = place.get("alph", &"")
	if chamber == &"escape_rope" and what == chamber or chamber == &"water_stone" and item == WATER_STONE:
		return {"action": &"script", "script": ALPH_SCRIPT, "values": [item]}
	if what in RODS:
		return {"action": &"fish", "rod": RODS.find(what)}
	if SCRIPTS.has(what) and (what != &"berry" or &"empty" in place.get("patch", [])):
		return {"action": &"script", "script": SCRIPTS[what], "values": [item]}
	match what:
		&"medicine", &"berry", &"stone", &"gracidea", &"machine":
			return {"action": &"party", "how": party_how(data, item)}
		&"message":
			return {"action": &"message", "text": counter_text(data, state, item)}
		&"gb_sounds":
			var on: bool = not bool(state.extra.get("gb_sounds", false))
			state.extra["gb_sounds"] = on
			return {"action": what, "on": on, "text": bag_texts(data)[GB_SOUNDS_ON if on else GB_SOUNDS_OFF]}
	return {"action": what}
