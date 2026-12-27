class_name Gen4BagRules
extends RefCounted

## What the bag lets the player do with an item, apart from how either region draws it: the choices of
## its menu, what is used up in the bag itself, the buttons items are registered to, and their price.

enum Mode { FIELD, GIVE, SELL, GARDEN, BERRY, BERRY_LINK } ## Of [Gen4BagPage] and [Gen4HeartGoldBagPage], who say what each is.

const POCKETS: Dictionary = { ## Shown by each mode, in their order.
	Mode.GARDEN: [Gen4Bag.Pocket.ITEMS, Gen4Bag.Pocket.BERRIES], Mode.BERRY: [Gen4Bag.Pocket.BERRIES], Mode.BERRY_LINK: [Gen4Bag.Pocket.BERRIES],
}
const ALL_POCKETS: Array = [
	Gen4Bag.Pocket.ITEMS, Gen4Bag.Pocket.MEDICINE, Gen4Bag.Pocket.BALLS, Gen4Bag.Pocket.MACHINES, Gen4Bag.Pocket.BERRIES, Gen4Bag.Pocket.MAIL, Gen4Bag.Pocket.BATTLE,
	Gen4Bag.Pocket.KEY_ITEMS,
]
const FIRST_HM: int = 420
const FIRST_BERRY: int = 149
const BICYCLE: int = 450
const POFFIN_CASE: int = 449
const GB_SOUNDS: int = 502
const BLACK_FLUTE: int = 68
const WHITE_FLUTE: int = 69
const REPELS: Array[int] = [76, 77, 79]
const APRICORN_BALLS: Array[int] = [492, 500] ## The first and the last, with the Sport and the Park Ball: no Pokémon holds them.
const MULCHES: Array[int] = [95, 98]
const MOST_SOLD: int = 99
const FLUTES: Dictionary = {BLACK_FLUTE: 1, WHITE_FLUTE: 2} ## What the field's `flute` becomes.
const LINES: Dictionary = {&"repel": [61, 62], &"lingers": [62, 63], WHITE_FLUTE: [63, 64], BLACK_FLUTE: [64, 65]} ## Entries of the bag's texts, Sinnoh's and HeartGold's.


static func is_heartgold(data: GameData) -> bool:
	return Gen4Layout.family(data.id) == &"heartgold"


static func is_hidden_machine(item: int) -> bool:
	return item >= FIRST_HM and item < Gen4Records.FIRST_TM + Gen4Records.TMHM_COUNT


static func machine_move(data: GameData, item: int) -> int:
	return data.tmhm_move(item - Gen4Records.FIRST_TM + 1)


static func can_part_with(data: GameData, item: int) -> bool: ## `ITEM_PARAM_PREVENT_TOSS`
	return int(data.item(item).get("importance", 0)) == 0


static func can_hold(data: GameData, item: int) -> bool: ## Also `ItemIdIsNotJohtoBall`
	return can_part_with(data, item) and (item < APRICORN_BALLS[0] or item > APRICORN_BALLS[1])


static func price(data: GameData, item: int) -> int: ## What a mart pays for one; 0 for what it will not buy.
	return int(data.item(item).get("price", 0)) / 2 if can_part_with(data, item) else 0


static func refusal(data: GameData, item: int, how: Dictionary) -> Gen4ItemUse.Refusal: ## [param how] is the page's.
	return how["use"].call(item) if how.has("use") else Gen4ItemUse.refusal(data, item, how.get("place", {}))


static func planting(how: Dictionary) -> bool: ## Whether a soft patch lies ahead: berries go there, and not to a Pokémon.
	return &"empty" in (how.get("place", {}) as Dictionary).get("patch", [])


static func wants_party(data: GameData, item: int, how: Dictionary) -> bool:
	return not Gen4ItemUse.party_how(data, item).is_empty() and not (planting(how) and Gen4ItemUse.kind(data, item) == &"berry")


## The choices of an item's menu, in the order the cartridge lists them. [param how] is the page's: `limited` in the
## rooms of the Union Room and the Colosseum, and `place`, of which `cycling` and `patch` count.
static func actions(data: GameData, state: Gen4State, item: int, mode: Mode, how: Dictionary = {}) -> Array[StringName]:
	var pocket: int = Gen4Bag.pocket_of(data, item)
	if mode == Mode.BERRY or mode == Mode.BERRY_LINK:
		return [&"confirm", &"tag", &"cancel"]
	var out: Array[StringName] = []
	if pocket == Gen4Bag.Pocket.BERRIES:
		out.append(&"tag")
	if how.get("limited", false):
		if pocket == Gen4Bag.Pocket.MAIL:
			out.append(&"check")
	elif int(data.item(item).get("type", 0)) != 0:
		out.append(_verb(state, item, pocket, how))
	if can_part_with(data, item):
		out.append(&"give")
		if pocket != Gen4Bag.Pocket.MACHINES:
			out.append(&"trash")
	if int(data.item(item).get("registrability", 0)) != 0:
		out.append(&"deselect" if item in state.registered else &"register")
	out.append(&"cancel")
	return out


## HeartGold's four buttons, `&""` for one that is missing (`BagApp_PrepareContextMenu`).
static func buttons(data: GameData, state: Gen4State, item: int, mode: Mode, how: Dictionary = {}) -> Array[StringName]:
	var pocket: int = Gen4Bag.pocket_of(data, item)
	var out: Array[StringName] = [&"", &"", &"", &""]
	if mode == Mode.GARDEN:
		out[0] = &"use" if for_pots(data, item) else &""
		return out
	if how.get("limited", false):
		out[0] = &"check" if pocket == Gen4Bag.Pocket.MAIL else &""
	elif int(data.item(item).get("type", 0)) != 0:
		out[0] = _verb(state, item, pocket, how)
	if can_part_with(data, item) and pocket != Gen4Bag.Pocket.MACHINES:
		out[1] = &"trash"
	if int(data.item(item).get("registrability", 0)) != 0:
		out[1] = &"deselect" if item in state.registered else &"register"
	if can_hold(data, item):
		out[2] = &"give"
	if pocket not in [Gen4Bag.Pocket.MACHINES, Gen4Bag.Pocket.BERRIES]:
		out[3] = &"move"
	return out


static func for_pots(data: GameData, item: int) -> bool: ## `IsBerryOrMulch`
	return Gen4Bag.pocket_of(data, item) == Gen4Bag.Pocket.BERRIES or item >= MULCHES[0] and item <= MULCHES[1]


static func _verb(state: Gen4State, item: int, pocket: int, how: Dictionary) -> StringName:
	if item == BICYCLE and (how.get("place", {}) as Dictionary).get("cycling", false):
		return &"walk"
	if pocket == Gen4Bag.Pocket.MAIL:
		return &"check"
	if item == POFFIN_CASE:
		return &"open"
	if pocket == Gen4Bag.Pocket.BERRIES and planting(how):
		return &"plant"
	return &"stop" if item == GB_SOUNDS and bool(state.extra.get("gb_sounds", false)) else &"use"


static func register(data: GameData, state: Gen4State, item: int) -> bool: ## `Bag_RegisterItem`: Sinnoh's one button changes hands, HeartGold's two have to be free.
	if not is_heartgold(data):
		state.registered[0] = item
		return true
	var free: int = state.registered.find(0)
	if free >= 0:
		state.registered[free] = item
	return free >= 0


static func deselect(state: Gen4State, item: int) -> void: ## `Bag_UnregisterItem`: the second moves up.
	state.registered.erase(item)
	while state.registered.size() < 2:
		state.registered.append(0)


static func change(pad: Gen4Pad, amount: int, most: int) -> int: ## `sub_0208C15C`: one up or down goes round, ten left or right stops at the ends.
	if pad.again(PokeButton.UP):
		return amount + 1 if amount < most else 1
	if pad.again(PokeButton.DOWN):
		return amount - 1 if amount > 1 else most
	if pad.again(PokeButton.LEFT):
		return maxi(amount - 10, 1)
	if pad.again(PokeButton.RIGHT):
		return mini(amount + 10, most)
	return amount


static func add(amount: int, most: int, by: int) -> int: ## `addWrapped`: a touched arrow goes on from the other end once it has stopped at one.
	if amount == (most if by > 0 else 1):
		return 1 if by > 0 else most
	return clampi(amount + by, 1, most)


static func move_item(pocket: Array, from: int, to: int) -> void: ## `Item_MoveInPocket`: to before the one at [param to].
	var row: Variant = pocket.pop_at(from)
	pocket.insert(to - 1 if to > from else to, row)


## `UseItemInBag`: Repels and flutes work without leaving the bag. Answers `{text, spent}` and maybe a `sound`, or
## nothing for other items. Both go into the field's own memory, `state.extra.field`: the steps a `repel` has left, and
## the `flute` last played, 0 for none.
static func use_here(data: GameData, state: Gen4State, item: int) -> Dictionary:
	if is_heartgold(data) and item == GB_SOUNDS:
		return {"text": Gen4ItemUse.use(data, state, item)["text"], "spent": false}
	if not FLUTES.has(item) and item not in REPELS:
		return {}
	var field: Dictionary = state.extra.get_or_add("field", {})
	var out: Dictionary = {"spent": false}
	var line: Variant = item
	if FLUTES.has(item):
		field["flute"] = FLUTES[item]
	elif int(field.get("repel", 0)) > 0:
		line = &"lingers"
	else:
		field["repel"] = int(data.item(item)["hold_effect_parameter"])
		field["repel_item"] = item
		line = &"repel"
		out = {"spent": true, "sound": &"SEQ_SE_DP_CARD2"}
	var entry: int = LINES[line][1 if is_heartgold(data) else 0]
	out["text"] = Gen4Text.filled(Gen4ItemUse.bag_texts(data)[entry], {0: state.player_name, 1: String(data.item(item)["name"])})
	return out


static func sell(data: GameData, state: Gen4State, item: int, count: int) -> void:
	if Gen4Bag.remove(data, state, item, count):
		state.money = mini(state.money + price(data, item) * count, Gen4State.MAX_MONEY)


static func name_of(data: GameData, item: int, count: int = 1) -> String:
	return Gen4Records.item_text(data, item, &"item_names" if count == 1 else &"item_names_plural")
