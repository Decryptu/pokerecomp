class_name Gen5Musical
extends RefCounted
## What the Pokémon Musical remembers (`save_data_musical.c`), in `state.extra.musical`: `{props, fresh: [prop], worn: [[place,
## prop, turn]], photo, gifts: [[kind, prop or -1]], kinds: [4 counts], shows, wins, last, total, program}`. A prop is a number, the
## places are `MUSICAL_POKEMON_DRAW_EQUIP`: ears 0 and 1, head, face, brow, body, waist, and hands 7 and 8.

enum Kind { COOL, CUTE, ELEGANT, UNIQUE, NONE }

const RECORD: String = "musical"
const PROPS: int = 100
const PLACES: int = 9
const MOST_WORN: int = 8
const SEATS: int = 10 ## Of an audience with a gift.
const LIMIT: int = 0xFFFF
const FIRST_PROPS: Array[int] = [0x30, 0x46, 0x53, 0x4B, 0, 1, 0xA, 0x1C, 8, 0x3B, 0x3F, 0x42, 0x10, 0x59, 0x4C]
const TABLE: int = 101 ## The member of `musical_item` after the pictures.
const ROW: int = 12
const PROP_KIND: int = 9
const SHAPESHIFTERS: Array[int] = [641, 642, 645, 646, 647] ## Tornadus, Thundurus, Landorus, Kyurem and Keldeo have no costume of their other shape.
const EVEN: int = 8 ## Of the audience's words: no kind above the others, and all the same.
const BALANCED: int = 9
const STYLES: int = 4

var record: Dictionary
var _table: PackedByteArray


func _init(files: Gen4Files, state: Gen4State) -> void:
	_table = files.unpacked(&"musical_item", TABLE)
	record = state.extra.get_or_add(RECORD, {})
	if record.is_empty():
		record.merge(fresh())


static func fresh() -> Dictionary:
	return {"props": FIRST_PROPS.duplicate(), "fresh": FIRST_PROPS.duplicate(), "worn": [], "photo": {}, "gifts": _no_gifts(), "kinds": [0, 0, 0, 0],
			"shows": 0, "wins": 0, "last": 0, "total": 0, "program": 0}


static func _no_gifts() -> Array:
	return range(SEATS).map(func(_seat: int) -> Array: return [Kind.NONE, -1])


static func may_join(mon: Dictionary) -> bool:
	return not bool(mon.get("egg", false)) and not (int(mon.species) in SHAPESHIFTERS and int(mon.get("form", 0)) != 0)


func kind_of(prop: int) -> int:
	return _table[prop * ROW + PROP_KIND]


func has(prop: int) -> bool:
	return record.props.any(func(own: Variant) -> bool: return int(own) == prop)


func add(prop: int) -> void:
	if prop < PROPS and not has(prop):
		record.props.append(prop)
		record.fresh.append(prop)


func wear(worn: Array) -> void: ## What the dressing room's page answers.
	record["worn"] = worn.slice(0, MOST_WORN)


func count(key: String, more: int = 1) -> void:
	record[key] = mini(int(record[key]) + more, LIMIT)


func number_of(kind: int) -> int: ## Of props of a kind worn at the last show.
	return int(record.kinds[kind])


## The kind with the most props at the last show: the first of several, or none for a tie.
func most(tied: bool) -> int:
	var best: int = range(Kind.NONE).reduce(func(found: int, kind: int) -> int: return kind if number_of(kind) > number_of(found) else found, 0)
	var alike: int = range(Kind.NONE).filter(func(kind: int) -> bool: return number_of(kind) == number_of(best)).size()
	return Kind.NONE if number_of(best) == 0 or alike > 1 and not tied else best


func least() -> int:
	return range(Kind.NONE).reduce(func(found: int, kind: int) -> int: return kind if number_of(kind) <= number_of(found) else found, 0)


func second() -> int: ## None when it is as many as the most or shared.
	var first: int = most(true)
	if first == Kind.NONE:
		return first
	var others: Array = range(Kind.NONE).filter(func(kind: int) -> bool: return kind != first)
	var best: int = others.map(number_of).max()
	var alike: Array = others.filter(func(kind: int) -> bool: return number_of(kind) == best)
	return alike[0] if best > 0 and alike.size() == 1 else Kind.NONE


## The three words of `musical_words` with which somebody in the hall sums a costume up, from its strongest kind.
func summary() -> Array[int]:
	var order: Array = range(Kind.NONE)
	order.sort_custom(func(one: int, other: int) -> bool: return number_of(one) > number_of(other) or number_of(one) == number_of(other) and one < other)
	var counts: Array = order.map(number_of)
	var out: Array[int] = [order[0] + STYLES, order[1] + STYLES, order[3] + STYLES]
	if counts[0] == counts[2]:
		out[0] = BALANCED
		out[1] = EVEN
	elif counts[1] == counts[2]:
		out[1] = EVEN
	if counts[1] == counts[3]:
		out[2] = order[1] + STYLES
	elif counts[2] == counts[3]:
		out[2] = order[2] + STYLES
	return out
