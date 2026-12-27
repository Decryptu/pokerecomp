class_name Gen5MusicalShow
extends RefCounted
## One show of the Pokémon Musical (`musical_program.c`, `musical_event.c`): the player's Pokémon and three of the program's six
## performers in a drawn order, the points of the four kinds of prop, and what the audience gives. A performer is `{species, form, sex,
## shiny, personality, name, owner, look, worn: [[place, prop, turn]], liked: [place], use, points, kinds: [4]}`.

const FIVES: int = 5
const NPC: int = 12
const NPC_ROW: int = 44
const NPCS: int = 6
const WORN: int = 12
const NO_PROP: int = 0x1FE
const STAGE: int = 4
const GIFT_TOTALS: Array[int] = [12000, 8000, 5500, 3500, 2000, 1000, 500, 250, 100, 0] ## For ten gifts down to one.
const GIFTS: int = 40 ## Props of a list of [Gen5Tables]' `musical_gifts`.
const SHUFFLES: int = 10

var program: int
var title: String
var points: Array[int] = [0, 0, 0, 0]
var each: Array[int] = [0, 0, 0, 0] ## What one prop of a kind is worth.
var order: Array = range(STAGE) ## The places on the stage of the player and of the three others.
var performers: Array[Dictionary] = [{}, {}, {}, {}] ## By place.
var ranking: Array = range(STAGE) ## Places, from the best.

var _musical: Gen5Musical
var _below: Callable
var _data: PackedByteArray
var _gifts: Array ## What the program may give.


func _init(files: Gen4Files, musical: Gen5Musical, below: Callable) -> void:
	_musical = musical
	_below = below
	program = int(musical.record.program)
	var archive := &"musical_program" if program == 0 else StringName("musical_program_%d" % program)
	_data = files.unpacked(archive, 0)
	title = Gen5Text.bank(files.unpacked(archive, 1))[0]
	_gifts = Array(Gen5Tables.of(files, &"musical_gifts").slice(_data[6] * GIFTS, (_data[6] + 1) * GIFTS))
	_share_points()
	for _round: int in SHUFFLES:
		_shuffle(order)


func _shuffle(list: Array) -> void:
	for index: int in list.size():
		var other: int = _below.call(list.size())
		var held: Variant = list[index]
		list[index] = list[other]
		list[other] = held


func _share_points() -> void:
	for kind: int in points.size():
		points[kind] = _data[1 + kind]
	var left: int = _data[5] / FIVES
	while left > 0:
		var more: int = mini(_below.call(3) + 1, left)
		points[_below.call(points.size())] += more * FIVES
		left -= more


func own_place() -> int:
	return order[0]


func entry_at(place: int) -> int: ## 0 for the player.
	return order.find(place)


func cast(own: Dictionary, names: PackedStringArray, owners: PackedStringArray) -> void:
	performers[own_place()] = own
	var free: Array = range(NPCS).filter(func(npc: int) -> bool: return _data.decode_u16(NPC + npc * NPC_ROW + 8) <= int(_musical.record.total))
	if free.size() < STAGE - 1:
		free = range(STAGE - 1)
	for _round: int in 5:
		_shuffle(free)
	for entry: int in range(1, STAGE):
		var row: PackedByteArray = _data.slice(NPC + int(free[entry - 1]) * NPC_ROW, NPC + (int(free[entry - 1]) + 1) * NPC_ROW)
		performers[order[entry]] = _npc(row, names[row[3]], owners[row[3]])


func _npc(row: PackedByteArray, name: String, owner: String) -> Dictionary:
	var worn: Array = []
	for at: int in range(WORN, NPC_ROW, 4):
		if row.decode_u16(at) < NO_PROP:
			worn.append([row[at + 2], row.decode_u16(at), 0])
	return {"species": row.decode_u16(0), "form": 0, "sex": row[5], "shiny": false, "personality": row[2] | row[3] << 8 | row[4] << 16 | row[5] << 24,
		"name": name, "owner": owner, "look": row[2], "worn": worn, "liked": [], "use": row.decode_u16(6), "points": 0, "kinds": [0, 0, 0, 0]}


func judge() -> void: ## Each kind's points are shared among the props of that kind on the stage.
	var counts: Array = performers.map(func(one: Dictionary) -> Array: return _count(one))
	for kind: int in points.size():
		var total: int = counts.reduce(func(sum: int, own: Array) -> int: return sum + int(own[kind]), 0)
		each[kind] = points[kind] / maxi(total, 1)
	for place: int in STAGE:
		for kind: int in points.size():
			performers[place]["kinds"][kind] = each[kind] * int(counts[place][kind])
		performers[place]["points"] = performers[place]["kinds"].reduce(func(sum: int, more: int) -> int: return sum + more, 0)


func _count(one: Dictionary) -> Array:
	var out: Array = [0, 0, 0, 0]
	for worn: Array in one.worn:
		out[_musical.kind_of(int(worn[1]))] += 1
	return out


func like(places: Array) -> void: ## For each performer, where they wore a prop that caught the audience's eye.
	for place: int in mini(places.size(), STAGE):
		var one: Dictionary = performers[place]
		one["liked"] = places[place]
		for worn: Array in one.worn:
			if one["liked"].any(func(where: Variant) -> bool: return int(where) == int(worn[0])):
				one["points"] += each[_musical.kind_of(int(worn[1]))]


func rank() -> void:
	ranking.sort_custom(func(one: int, other: int) -> bool: return points_at(one) > points_at(other) or points_at(one) == points_at(other) and one < other)


func points_at(place: int) -> int:
	return mini(int(performers[place].get("points", 0)), 0xFF)


func top_kind() -> int: ## Of the program.
	return points.find(points.max())


func best_kind(place: int) -> int:
	var own: Array = performers[place].get("kinds", [0, 0, 0, 0])
	return own.find(own.max()) if own.count(own.max()) == 1 else int(Gen5Musical.Kind.NONE)


func photo(date: Dictionary) -> Dictionary:
	var best: int = points_at(ranking[0])
	return {"program": _data[0], "title": title, "date": [date.year, date.month, date.day], "own": own_place(), "performers": performers.duplicate(true),
		"tops": range(STAGE).filter(func(place: int) -> bool: return points_at(place) == best)}


func finish() -> bool: ## Whether the player's was the best.
	_give()
	var own: int = points_at(own_place())
	var won: bool = own != 0 and own == points_at(ranking[0])
	_musical.count("shows")
	if won:
		_musical.count("wins")
	_musical.count("total", own)
	_musical.record["last"] = own
	_musical.record["kinds"] = _count(performers[own_place()])
	return won


func _give() -> void:
	var own: int = points_at(own_place())
	var total: int = int(_musical.record.total) + own
	var many: int = GIFT_TOTALS.size() - GIFT_TOTALS.find_custom(func(least: int) -> bool: return least <= total)
	var props: Array = _gifts.filter(func(prop: int) -> bool: return not _musical.has(prop))
	var seats: Array = range(Gen5Musical.SEATS)
	_shuffle(seats)
	var gifts: Array = Gen5Musical._no_gifts()
	for seat: int in seats.slice(0, many):
		gifts[seat] = [top_kind(), -1]
		if _below.call(100) < own and not props.is_empty():
			gifts[seat][1] = props.pop_at(_below.call(props.size()))
	_musical.record["gifts"] = gifts
