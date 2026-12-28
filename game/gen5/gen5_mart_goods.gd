class_name Gen5MartGoods
extends Gen4MartGoods
## What a counter of Unova sells: items for money, items and machines for Battle Points, and the sequels' four tutors, who teach for shards.
## A counter's number says which; the plain ones have a list each, and Black/White's are in the game's code.

enum Counter { FIRST_SPECIAL = 0xEF, LAST_SPECIAL = 0xF2, NACRENE = 0xF3, HUMILAU, LENTIMAS, DRIFTVEIL, FIRST_CITY = 0xF7, LAST_CITY = 0xFB, POINT_MACHINES = 0xFD, POINTS, BADGES }
enum Result { NOBODY, CANNOT_LEARN, CAN_LEARN }
const PLAIN: int = 6 ## The first list of a counter that is none of those.
const BY_BADGES: Array[int] = [0, 1, 1, 2, 2, 3, 3, 4, 5]
const CITY_LISTS: int = 32
const SPECIAL_LISTS: int = 56
const LEVELS: Array[int] = [0, 2, 4, 6, 8, 10]
const POINT_ROW: int = 8
const TUTOR_ROW: int = 12 ## `{move: u16, price: u32, its row in the list: u16}`
const TUTORS: Dictionary[Counter, Array] = { ## First row, rows, the shard they want and whose word of a species' they read.
	Counter.HUMILAU: [0, 13, 74, 3], Counter.DRIFTVEIL: [13, 15, 72, 1], Counter.NACRENE: [28, 15, 75, 4], Counter.LENTIMAS: [43, 17, 73, 2],
}
const COUNTED: Dictionary[Spent, int] = {Spent.MONEY: 22, Spent.PREMIER_BALLS: 31, Spent.POINTS: 34} ## Records.
const PURCHASES: int = 21

var shard: int = 0 ## What a tutor takes.
var _dear: bool = false ## No Pass Power makes it cheaper.
var _word: int = 0
var _bits: Dictionary[int, int] = {} ## By move.
var _powers: Gen5PassPowers


func _init(game_data: GameData, game_state: Gen5State, counter: int, powers: Gen5PassPowers) -> void:
	super(game_data, game_state, "items", _stock(game_data, game_state, counter))
	_powers = powers
	_family = Gen5Layout.family(data.id)
	if TUTORS.has(counter) and _family == Gen5Layout.SECOND:
		kind = Kind.MOVES
		shard = TUTORS[counter][2]
		_word = TUTORS[counter][3]
		_lay_moves(Gen5Tables.of(data.gen4_files(), &"shop_tutors"), TUTORS[counter][0] * TUTOR_ROW, TUTORS[counter][1])
	elif _family == Gen5Layout.FIRST and counter >= Counter.FIRST_CITY and counter <= Counter.LAST_CITY:
		_dear = true
		for row: Vector2i in Gen5City.new(data, state).goods(counter - Counter.FIRST_CITY):
			items.append(row.x)
			_prices[row.x] = row.y
	elif counter == Counter.POINTS or counter == Counter.POINT_MACHINES:
		kind = Kind.POINTS
		_lay_points(Gen5Tables.of(data.gen4_files(), &"shop_points" if counter == Counter.POINTS else &"shop_point_machines"))


func _lay_points(rows: PackedByteArray) -> void:
	items.clear()
	for at: int in range(0, rows.size(), POINT_ROW):
		items.append(rows.decode_u16(at))
		_prices[items[-1]] = rows.decode_u32(at + 4)


func _lay_moves(rows: PackedByteArray, from: int, amount: int) -> void:
	items.resize(amount)
	for at: int in range(from, from + amount * TUTOR_ROW, TUTOR_ROW):
		var move: int = rows.decode_u16(at)
		items[rows.decode_u16(at + 8)] = move
		_prices[move] = rows.decode_u32(at + 4)
		_bits[move] = (at - from) / TUTOR_ROW


static func _stock(data: GameData, state: Gen5State, counter: int) -> Array[int]:
	var lists: Array = _lists(data.id, counter)
	if lists.is_empty():
		return []
	var level: int = 0
	if counter == Counter.BADGES:
		level = BY_BADGES[state.badge_count()]
	elif lists.size() > 1:
		var feats: Dictionary = state.extra.get("feats", {})
		level = LEVELS.rfind_custom(func(from: int) -> bool: return int(feats.get("white_power" if counter >= Counter.FIRST_CITY else "black_power", 0)) >= from)
	var out: Array[int] = _list(data.gen4_files(), data.id, lists[level])
	var site: Dictionary = data.gen4_site(Gen2WorldCatalog.KIND_SHOP, counter)
	if not site.is_empty(): # As mods leave it.
		var usual: Array[int] = shelf(data.gen4_files(), data.id, counter)
		out.assign(out.map(func(item: int) -> int: return int(site["items"][usual.find(item)]["item"])))
	return out


static func _lists(id: StringName, counter: int) -> Array: ## Those a counter has in turn, none for one that sells otherwise.
	if counter == Counter.BADGES:
		return range(PLAIN)
	if TUTORS.has(counter) or counter == Counter.POINTS or counter == Counter.POINT_MACHINES:
		return []
	if Gen5Layout.family(id) == Gen5Layout.FIRST or counter < Counter.FIRST_SPECIAL:
		return [counter + PLAIN]
	var first: int = CITY_LISTS + (counter - Counter.FIRST_CITY) * LEVELS.size() if counter >= Counter.FIRST_CITY else SPECIAL_LISTS + (counter - Counter.FIRST_SPECIAL) * LEVELS.size()
	return range(first, first + LEVELS.size())


static func shelf(files: Gen4Files, id: StringName, counter: int) -> Array[int]: ## Whatever a counter ever has.
	var out: Array[int] = []
	for list: int in _lists(id, counter):
		for item: int in _list(files, id, list):
			if not out.has(item):
				out.append(item)
	return out


static func _list(files: Gen4Files, id: StringName, list: int) -> Array[int]:
	var bytes: PackedByteArray
	var amount: int
	var from: int = 0
	if Gen5Layout.family(id) == Gen5Layout.SECOND:
		bytes = files.member(&"shop_items", list)
		amount = files.member(&"shop_item_counts")[list]
	else:
		var places: PackedInt32Array = Gen5Tables.of(files, &"shop_lists").to_int32_array()
		bytes = Gen5Tables.of(files, &"shop_stock")
		if list >= places.size(): # Black City's people sell their own.
			return []
		amount = Gen5Tables.of(files, &"shop_counts")[list]
		from = places[list] - places[0]
	var out: Array[int] = []
	for index: int in amount:
		out.append(bytes.decode_u16(from + index * 2))
	return out


func price(item: int) -> int:
	return _powers.share(Gen5PassPowers.Effect.BARGAIN, super(item)) if kind == Kind.ITEMS and not _dear else super(item)


func name_of(item: int, count: int = 1) -> String:
	return Gen4Records.move_name(data, item) if kind == Kind.MOVES else super(item, count)


func description(item: int) -> String:
	return String(data.move(item).get("description", "")) if kind == Kind.MOVES else super(item)


func move_of(item: int) -> int:
	return Gen5Bag.machine_move(data, item) if kind != Kind.MOVES else 0


func pictured() -> bool:
	return kind != Kind.MOVES


func balance() -> int:
	return Gen4Bag.count(data, state, shard) if kind == Kind.MOVES else super()


func pupils(move: int) -> Array[int]: ## Whose places in the party a tutor can teach it to.
	var out: Array[int] = []
	for place: int in state.party.size():
		var mon: Dictionary = state.party[place]
		if not mon.get("egg", false) and Gen5Mon.is_taught(data, mon, _word, _bits[move], move):
			out.append(place)
	return out


func _tell(_item: int, _amount: int) -> void:
	Gen5Counts.add(_family, state, PURCHASES)


func _record(what: Spent, amount: int = 1) -> void:
	Gen5Counts.add(_family, state, COUNTED[what], amount)
