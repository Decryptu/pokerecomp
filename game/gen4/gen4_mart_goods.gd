class_name Gen4MartGoods
extends RefCounted

## What one clerk sells, for how much, and what a purchase does to the save. Besides the bag, `state.extra` has `seals` and `apricorns` (counts by
## number), `underground.goods` (the decorations in the PC), `battle_points`, `athlete_points`, and what the Pokéathlon Dome gave already:
## `athlete_prizes`, today's places in the list, and `data_cards`, both from 0.

enum Kind { ITEMS, POINTS, DECORATIONS, SEALS, ATHLETE, DATA_CARDS, MOVES } ## The last is [Gen5MartGoods]'s.
enum Refusal { NONE, TOO_POOR, SOLD_TODAY, ALREADY_OWNED }
enum Spent { MONEY, PREMIER_BALLS, POINTS }
const KINDS: Dictionary[String, Kind] = {
	"items": Kind.ITEMS, "battle_points": Kind.POINTS, "goods": Kind.DECORATIONS, "seals": Kind.SEALS, "athlete": Kind.ATHLETE, "data_cards": Kind.DATA_CARDS,
}
const POKE_BALLS_SOLD: int = 0x9A ## `FLAG_WATCHED_CATCHING_TUTORIAL`, before which Johto sells none.
const GOODS_DESCRIBED: int = 138 ## The entry before the first decoration's description.
const GOOD: int = 28 ## Bytes of a row.
const SEAL: int = 10
const MOST_GOODS: int = 200
const MOST_APRICORNS: int = 99
const FIRST_APRICORN: int = 485
const LAST_APRICORN: int = 491
const FIRST_CARD: int = 505
const POKE_BALL: int = 4
const PREMIER_BALL: int = 12
const FOR_PREMIER: int = 10
const MOST_BOUGHT: int = 99
const RECORDS: Dictionary[StringName, Array] = {&"diamond": [34, 49], &"platinum": [35, 50], &"heartgold": [36, 51]}

var data: GameData
var state: Gen4State
var kind: Kind
var items: Array[int] = []
var bought: int = 0 ## 0, 1, or 2 for more than one thing, for the Journal.
var turns: int = 0 ## Purchases talked through, which is how Veilstone's store knows a regular.
var _prices: Dictionary = {}
var _family: StringName


## [param what] is one of [constant KINDS] and [param stock] the clerk's list, where the Pokéathlon Dome's two have each thing's price after it.
func _init(game_data: GameData, game_state: Gen4State, what: String, stock: Array[int]) -> void:
	data = game_data
	state = game_state
	kind = KINDS[what]
	_family = Gen4Layout.family(data.id)
	if for_athletes():
		for at: int in range(0, stock.size() - 1, 2):
			items.append(stock[at])
			_prices[stock[at]] = stock[at + 1]
		return
	items = stock.duplicate()
	if kind == Kind.ITEMS:
		_add_mods()
	if kind == Kind.ITEMS and _family == &"heartgold" and not state.flag(POKE_BALLS_SOLD):
		items.erase(POKE_BALL)
	if kind == Kind.POINTS:
		var table: PackedByteArray = Gen4Tables.of(data.gen4_files(), &"mart_battle_points")
		for at: int in range(0, table.size(), 4):
			_prices[table.decode_u16(at)] = table.decode_u16(at + 2)


func _add_mods() -> void: ## [method Gen2ModHost.mart_entries], below the clerk's own.
	var host: Gen2ModHost = Gen2ModHost.instance()
	for row: Dictionary in host.mart_entries({"items": items, "map_group": 0, "map_number": int(state.place.get("map", -1)), "mart_id": -1}) if host != null else []:
		items.append(int(row["item"]))
		if row.has("price"):
			_prices[int(row["item"])] = int(row["price"])


# What is written about a thing.


func price(item: int) -> int:
	match kind:
		Kind.ITEMS: return int(_prices.get(item, data.item(item).get("price", 0)))
		Kind.DECORATIONS: return Gen4Tables.of(data.gen4_files(), &"goods").decode_s32(item * GOOD + 16)
		Kind.SEALS: return _seals().decode_u16(item * SEAL + 6)
	return int(_prices.get(item, 0))


func name_of(item: int, count: int = 1) -> String:
	match kind:
		Kind.DECORATIONS: return data.gen4_names(&"goods")[item]
		Kind.SEALS: return data.gen4_names(&"seals" if count == 1 else &"seals_plural")[_seals()[item * SEAL + 2]]
	return Gen4BagRules.name_of(data, item, count)


func description(item: int) -> String:
	match kind:
		Kind.DECORATIONS: return data.gen4_names(&"goods")[GOODS_DESCRIBED + item]
		Kind.SEALS: return data.gen4_names(&"seal_descriptions")[_seals()[item * SEAL + 8]]
	return String(data.item(item).get("description", ""))


func move_of(item: int) -> int: ## What a machine teaches, 0 for anything else. Diamond's clerks have no word about it.
	return Gen4BagRules.machine_move(data, item) if in_bag() and _family != &"diamond" else 0


func pictured() -> bool: ## Whether the screen has a thing's icon.
	return kind != Kind.DECORATIONS and kind != Kind.SEALS


func in_bag() -> bool:
	return kind == Kind.ITEMS or kind == Kind.POINTS


func for_athletes() -> bool: ## Who pay with Athlete Points, for one thing at a time.
	return kind == Kind.ATHLETE or kind == Kind.DATA_CARDS


func _seals() -> PackedByteArray:
	return Gen4Tables.of(data.gen4_files(), &"seal_types")


# Buying.


func balance() -> int:
	if kind == Kind.POINTS:
		return int(state.extra.get("battle_points", 0))
	return int(state.extra.get("athlete_points", 0)) if for_athletes() else state.money


func refusal(place: int) -> Refusal: ## [param place] is the thing's in [member items].
	if kind == Kind.ATHLETE and place in state.extra.get("athlete_prizes", []):
		return Refusal.SOLD_TODAY
	if kind == Kind.DATA_CARDS and items[place] - FIRST_CARD in state.extra.get("data_cards", []):
		return Refusal.ALREADY_OWNED
	return Refusal.TOO_POOR if balance() < price(items[place]) else Refusal.NONE


func most(item: int) -> int: ## As many as can be paid for.
	return mini(balance() / maxi(price(item), 1), MOST_BOUGHT)


func held(item: int) -> int:
	match kind:
		Kind.DECORATIONS: return 0
		Kind.SEALS: return Gen4Seals.owned(state, item)
	return _count("apricorns", item - FIRST_APRICORN) if is_apricorn(item) else Gen4Bag.count(data, state, item)


func fits(item: int, amount: int = 1) -> bool:
	match kind:
		Kind.DECORATIONS: return _decorations().size() < MOST_GOODS
		Kind.SEALS: return Gen4Seals.fits(state, item, amount)
	return held(item) < MOST_APRICORNS if is_apricorn(item) else Gen4Bag.can_add(data, state, item, amount)


func buy(place: int, amount: int = 1) -> void:
	var item: int = items[place]
	match kind:
		Kind.DECORATIONS: _decorations().append(item)
		Kind.SEALS: Gen4Seals.give(state, item, amount)
		Kind.DATA_CARDS: (state.extra.get_or_add("data_cards", []) as Array).append(item - FIRST_CARD)
		_:
			if is_apricorn(item):
				_add("apricorns", item - FIRST_APRICORN, amount)
			else:
				Gen4Bag.add(data, state, item, amount)
				_tell(item, amount)
	if kind == Kind.ATHLETE:
		(state.extra.get_or_add("athlete_prizes", []) as Array).append(place)
	_pay(price(item) * amount)
	bought = 2 if amount > 1 else mini(bought + 1, 2)


func _tell(item: int, amount: int) -> void:
	if kind == Kind.ITEMS:
		Gen4TelevisionNews.bought(state, item, amount)


func _record(what: Spent, amount: int = 1) -> void:
	Gen4FieldRecords.add(state, Gen4FieldRecords.POINTS_SPENT[_family] if what == Spent.POINTS else RECORDS[_family][what], amount)


func _pay(cost: int) -> void:
	if kind == Kind.POINTS:
		state.extra["battle_points"] = balance() - cost
	elif for_athletes():
		state.extra["athlete_points"] = balance() - cost
	else:
		state.money -= cost
	_record(Spent.POINTS if kind == Kind.POINTS else Spent.MONEY, cost) # Athlete Points count as money.


func finish(item: int, amount: int) -> bool: ## The end of a purchase, [param amount] being 0 when there was no room. True when ten Poké Balls brought a Premier Ball.
	turns += 1
	if not in_bag() or item != POKE_BALL or amount < FOR_PREMIER or not Gen4Bag.add(data, state, PREMIER_BALL):
		return false
	_record(Spent.PREMIER_BALLS)
	return true


func is_apricorn(item: int) -> bool:
	return _family == &"heartgold" and item >= FIRST_APRICORN and item <= LAST_APRICORN


func _decorations() -> Array:
	return state.extra.get_or_add("underground", {}).get_or_add("goods", [])


func _count(owned: String, number: int) -> int:
	return int((state.extra.get(owned, {}) as Dictionary).get(number, 0))


func _add(owned: String, number: int, amount: int) -> void:
	state.extra.get_or_add(owned, {})[number] = _count(owned, number) + amount
