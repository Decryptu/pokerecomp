class_name Gen4UndergroundTrade
extends RefCounted
## What one of the Underground's merchants deals in (`underground/vendors.c`). All of it is drawn from the number of the
## day, so that the goods and what they cost stay the same until tomorrow.

enum Kind { GOODS, TRAPS, TREASURES }
enum Done { WELL, WRONG_SPHERE, TOO_SMALL, NO_ROOM }

const POCKETS: Dictionary[Kind, String] = {Kind.GOODS: "bag", Kind.TRAPS: "traps", Kind.TREASURES: "treasures"}
const PRICES: Dictionary[Kind, Array] = {Kind.GOODS: [&"goods", 28, 11], Kind.TRAPS: [&"trap_prices", 3, 0], Kind.TREASURES: [&"treasure_prices", 3, 0]} ## The table, its bytes a row, and where in it the sphere's type and its two sizes are.
const NATIONAL: int = 24 ## In a decoration's row: only once the National Pokédex is there.
const VENDOR: int = 6
const ON_SHOW: int = 5
const ANY: int = 6 ## The type that stands for one drawn at random.
const DRILL: int = 33 ## The Digger Drill, always the first of the traps.

var kind: Kind = Kind.GOODS
var stock: Array[Vector3i] = [] ## The thing, then the type and size of the sphere it costs; empty for treasures.
var _number: int = 0 ## Among the merchants.
var _own: Gen4Underground
var _prices: PackedByteArray


static func open(files: Gen4Files, own: Gen4Underground, at: Vector2i, national: bool) -> Gen4UndergroundTrade: ## [param at] is the merchant's square.
	var rows: PackedByteArray = Gen4Tables.of(files, &"underground_vendors")
	var number: int = 0
	for index: int in rows.size() / VENDOR:
		if rows.decode_u16(index * VENDOR + 2) == at.x and rows.decode_u16(index * VENDOR + 4) == at.y:
			number = index
	var of_kind: Kind = rows.decode_u16(number * VENDOR) as Kind
	return Gen4UndergroundTrade.new(own, number, of_kind, Gen4Tables.of(files, PRICES[of_kind][0]), national)


func _init(own: Gen4Underground, number: int, of_kind: Kind, prices: PackedByteArray, national: bool) -> void: ## `UndergroundVendors_InitTrapsVendorInventory`, `UndergroundVendors_InitGoodsVendorInventory`
	_own = own
	_number = number
	kind = of_kind
	_prices = prices
	if kind == Kind.TREASURES:
		return
	var random := Gen4SdkRandom.new(_own.random_seed() + _number, true)
	while stock.size() < ON_SHOW:
		var thing: int = DRILL if kind == Kind.TRAPS and stock.is_empty() else random.below(_prices.size() / int(PRICES[kind][1]) - 1) + 1
		if stock.any(func(there: Vector3i) -> bool: return there.x == thing) or _asked(thing).x == 0 or not national and _needs_national(thing):
			continue
		var price: Vector2i = _draw(thing, random)
		stock.append(Vector3i(thing, price.x, price.y))


func _needs_national(thing: int) -> bool:
	return kind == Kind.GOODS and _prices[thing * int(PRICES[kind][1]) + NATIONAL] != 0


func _asked(thing: int) -> Vector3i: ## A type, 0 for none, and the smallest and the largest size.
	var at: int = thing * int(PRICES[kind][1]) + int(PRICES[kind][2])
	return Vector3i(_prices[at], _prices[at + 1], _prices[at + 2])


func _draw(thing: int, random: Gen4SdkRandom) -> Vector2i:
	var asked: Vector3i = _asked(thing)
	var type: int = random.below(Gen4Underground.SPHERES) + 1 if asked.x == ANY else asked.x
	return Vector2i(type, random.below(asked.z - asked.y) + asked.y)


func offer(thing: int) -> Vector2i: ## The sphere's type and size that the merchant gives for it; type 0 when it wants none. `UndergroundVendors_PrintItemDescriptionAndSellPrice`
	if _asked(thing).x == 0:
		return Vector2i.ZERO
	var out: Vector2i = _draw(thing, Gen4SdkRandom.new(_own.random_seed() + _number + thing, true))
	return out if kind == Kind.TREASURES else Vector2i(out.x, out.y / 2)


func buy(row: int, sphere: int) -> Done: ## [param sphere] is its place in the pocket. `UndergroundVendors_TryBuyItem`
	var spheres: Array = _own.list("spheres")
	if int(spheres[sphere][0]) != stock[row].y:
		return Done.WRONG_SPHERE
	if int(spheres[sphere][1]) < stock[row].z:
		return Done.TOO_SMALL
	if not _own.has_room(POCKETS[kind]):
		return Done.NO_ROOM
	_own.list(POCKETS[kind]).append(stock[row].x)
	spheres.remove_at(sphere)
	return Done.WELL


func sell(slot: int) -> Done: ## `UndergroundVendors_TrySellItem`
	var pocket: Array = _own.list(POCKETS[kind])
	var sphere: Vector2i = offer(int(pocket[slot]))
	if not _own.take_sphere(sphere.x, sphere.y):
		return Done.NO_ROOM
	pocket.remove_at(slot)
	return Done.WELL
