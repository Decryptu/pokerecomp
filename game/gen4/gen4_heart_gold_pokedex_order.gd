class_name Gen4HeartGoldPokedexOrder
extends Gen4PokedexOrder

## Johto's Pokédex and what it is searched for (`ov18_021F7ED4`): Sinnoh's lists, but by one letter alone,
## and between two heights, between two weights and by where a species lives as well.
## What a search finds stands after a blank first row, that of the search itself.

enum Asked { ORDER, LETTER, TYPE_1, TYPE_2, SHORTEST, TALLEST, LIGHTEST, HEAVIEST, AREA, BODY }
enum Member { STEPS = 0, AREAS = 1 }
const ANYTHING: Array[int] = [0, 26, 17, 17, 0, 152, 0, 152, 3, 14] ## By [enum Asked].
const LAST: int = 152 ## Of the steps a height and a weight are chosen by.
const RANGES: StringName = &"a/0/7/5" ## `zukan_hw_data`
const LETTER_LISTS: int = 18
const TYPE_LISTS: int = 62
const BODY_LISTS: Array[int] = [91, 87, 88, 89, 83, 82, 86, 79, 92, 85, 90, 81, 84, 80]
const HEIGHTS: int = 0 ## Members of [constant ARCHIVE].
const WEIGHTS: int = 1
const UNKNOWN: int = 2
const JOHTO: int = 1 ## Bits of where a species lives: Johto, Kanto and nowhere one knows of.
const NOT_JOHTO: int = 6

var wanted: Array[int] = ANYTHING.duplicate()
var _searching: bool = false
var _before: int = 0 ## The species one was at.


func search() -> bool: ## Whether anything was found; if not the list is as it was.
	_before = current()
	order = wanted[Asked.ORDER]
	_searching = true
	var found: bool = sort(true)
	_searching = false
	if found:
		species.push_front(0)
		at = 0
	order = Order.NUMBER
	return found


func close() -> void: ## The whole list again, at the same species.
	var last: int = current() if current() != 0 else _before
	sort()
	stand_on(last)


static func steps(files: Gen4Files) -> Array[Vector2i]: ## The height and the weight of each.
	var bytes: PackedByteArray = files.member(RANGES, Member.STEPS)
	var out: Array[Vector2i] = []
	for index: int in bytes.size() / 4:
		out.append(Vector2i(bytes.decode_u16(index * 4), bytes.decode_u16(index * 4 + 2)))
	return out


func _found(whole: PackedInt32Array) -> Array[int]:
	var out: Array[int] = super(whole)
	if not _searching:
		return out
	if wanted[Asked.LETTER] != ANYTHING[Asked.LETTER]:
		_keep(out, LETTER_LISTS + wanted[Asked.LETTER], false)
	for which: Asked in [Asked.TYPE_1, Asked.TYPE_2]:
		if wanted[which] != ANYTHING[which]:
			_keep(out, TYPE_LISTS + wanted[which], true)
	if wanted[Asked.BODY] != ANYTHING[Asked.BODY]:
		_keep(out, BODY_LISTS[wanted[Asked.BODY]], false)
	if wanted[Asked.AREA] != ANYTHING[Asked.AREA]:
		_keep_living(out)
	_keep_between(out, HEIGHTS, Asked.SHORTEST)
	_keep_between(out, WEIGHTS, Asked.LIGHTEST)
	return out


func _keep_living(list: Array[int]) -> void: ## Before Kanto is known, what lives there counts as unknown.
	var areas: PackedByteArray = data.gen4_files().member(RANGES, Member.AREAS)
	var here: int = 1 << wanted[Asked.AREA]
	var none: int = 0
	if wanted[Asked.AREA] == UNKNOWN and not Gen4PokedexRecords.is_national(state):
		here = NOT_JOHTO
		none = JOHTO
	list.assign(list.filter(func(each: int) -> bool: return each < areas.size() and areas[each] & here != 0 and areas[each] & none == 0))


func _keep_between(list: Array[int], number: int, least: int) -> void:
	if wanted[least] == 0 and wanted[least + 1] == LAST:
		return
	var between: Array[Vector2i] = steps(data.gen4_files())
	var low: int = between[wanted[least]][number]
	var high: int = between[wanted[least + 1]][number]
	var bytes: PackedByteArray = data.gen4_files().member(ARCHIVE, number)
	list.assign(list.filter(func(each: int) -> bool:
		var size: int = bytes.decode_s32(each * 4)
		return size >= low and size <= high and state.dex_caught.has(each)))
