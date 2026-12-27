class_name Gen5Boat
extends RefCounted
## A cruise of the Royal Unova (`pleasure_boat.c`): who is in its fifteen cabins, and its clock. The day of the week says how many
## trainers there are; two cabins hold a couple with a long story, and the others somebody alone. [member record] is
## `{rooms: [[guest, look, trainer, word, second word, beaten]], clock, bells, rung, moored}`, empty before the cruise.

enum Guest { TRAINER, ALONE, COUPLE }
enum Told { STARBOARD, PORT, OTHER_DOORS, BLUE_DOORS, TRAINERS, BEATEN }
enum Room { GUEST = 5, LOOK = 4, TRAINER = 6, WORD = 7, BEATEN = 8 } ## As the scripts number them.

const TRAINERS: Array[int] = [7, 4, 3, 4, 5, 4, 6] ## From Sunday.
const ROOMS: int = 15
const COUPLES: int = 2
const FIRST_ROOM: int = 9 ## One of the six from here has a trainer, and so has one of the other side.
const BELL: int = 1350 ## Frames between two of them; the fourth ends the cruise.
const BELLS: int = 4
const STEP: int = 30
const GUEST_ROW: int = 12 ## Bytes of [Gen5Tables]' `boat_guests`.
const TRAINER_ROW: int = 16
const SIDES_AT: int = 60
const TRAINERS_AT: int = 180
const TRAINER_KINDS: int = 10
const COLUMNS: Dictionary[Room, int] = {Room.GUEST: 0, Room.LOOK: 1, Room.TRAINER: 2, Room.WORD: 3, Room.BEATEN: 5}

var record: Dictionary
var _table: PackedByteArray
var _dice: Gen3Random


func _init(kept: Dictionary, table: PackedByteArray, dice: Gen3Random) -> void:
	record = kept
	_table = table
	_dice = dice


func sailing() -> bool:
	return not record.is_empty()


func set_sail(weekday: int, champion: bool) -> void: ## In the sequels others are aboard before the League is won.
	var count: int = TRAINERS[weekday]
	var order: Array[int] = _order()
	var trainers: Array[int] = _some(TRAINER_KINDS, count)
	var couples: Array[int] = _some(SIDES_AT / GUEST_ROW, COUPLES)
	var alone: Array[int] = _some(ROOMS, ROOMS - count - COUPLES)
	var alone_at: int = _table.size() - ROOMS * GUEST_ROW
	var trainers_at: int = TRAINERS_AT if champion else alone_at - TRAINER_KINDS * TRAINER_ROW
	var rooms: Array = []
	rooms.resize(ROOMS)
	for index: int in count:
		rooms[order[index]] = _guest(Guest.TRAINER, trainers_at + trainers[index] * TRAINER_ROW)
	for index: int in COUPLES:
		rooms[order[count + index]] = _guest(Guest.COUPLE, couples[index] * GUEST_ROW)
	for index: int in alone.size():
		rooms[order[count + COUPLES + index]] = _guest(Guest.ALONE, alone_at + alone[index] * GUEST_ROW)
	record.merge({"rooms": rooms, "clock": 0, "bells": 0, "rung": false, "moored": false}, true)


func _guest(kind: Guest, at: int) -> Array:
	var fights: bool = kind == Guest.TRAINER
	var words: int = at + 4 + 4 * int(fights)
	return [kind, _table.decode_u32(at), _table.decode_u32(at + 4) if fights else 0, _table.decode_u32(words), _table.decode_u32(words + 4), 0]


func tell(what: Told) -> int:
	var fighters: Array = range(ROOMS).filter(func(index: int) -> bool: return room(index, Room.GUEST) == Guest.TRAINER)
	match what:
		Told.STARBOARD, Told.PORT:
			return fighters.filter(func(index: int) -> bool: return _side(index) == what - Told.STARBOARD).size()
		Told.OTHER_DOORS, Told.BLUE_DOORS:
			return fighters.filter(func(index: int) -> bool: return _door(index) == what - Told.OTHER_DOORS).size()
		Told.BEATEN:
			return fighters.filter(func(index: int) -> bool: return room(index, Room.BEATEN) != 0).size()
	return fighters.size()


func room(index: int, what: Room, word: int = 0) -> int:
	return int(record.rooms[index][COLUMNS[what] + word])


func beat(index: int) -> void:
	record.rooms[index][COLUMNS[Room.BEATEN]] = 1


func tick() -> bool: ## A frame of walking about: whether the cruise is over.
	if record.moored:
		return false
	record.clock += 1
	if record.clock >= BELLS * BELL and record.bells >= BELLS:
		return true
	record.rung = record.rung or int(record.clock) % BELL == 0
	return false


func bell() -> bool: ## Whether it rings now.
	if record.moored or not record.rung:
		return false
	record.rung = false
	record.bells += 1
	return true


func pass_time(steps: int, waits: bool) -> void: ## Somebody talks that long. [param waits]: the next bell will still ring.
	var time: int = steps * STEP
	if int(record.clock) % BELL + time < BELL:
		record.clock += time
		return
	record.clock = (int(record.bells) + 1) * BELL - int(waits)
	record.bells += int(not waits)


func look_out(frame: int) -> void: ## From the observation deck, until that frame.
	record.clock = frame
	record.bells = maxi(record.bells, frame / BELL)


func moor() -> void:
	record.moored = true


func _order() -> Array[int]: ## Which cabins fill first.
	var left: Array[int] = []
	left.assign(range(ROOMS))
	var first: int = FIRST_ROOM + _dice.below(ROOMS - FIRST_ROOM)
	var others: Array[int] = left.filter(func(index: int) -> bool: return _side(index) != _side(first))
	var out: Array[int] = [first, others[_dice.below(others.size())]]
	for index: int in out:
		_take(left, left.find(index))
	while not left.is_empty():
		out.append(_take(left, _dice.below(left.size())))
	return out


func _some(count: int, wanted: int) -> Array[int]:
	var left: Array[int] = []
	left.assign(range(count))
	var out: Array[int] = []
	for index: int in wanted:
		out.append(_take(left, _dice.below(left.size())))
	return out


static func _take(from: Array[int], index: int) -> int: ## The last takes its place.
	var out: int = from[index]
	from[index] = from[-1]
	from.pop_back()
	return out


func _side(index: int) -> int:
	return _table.decode_u32(SIDES_AT + index * 8)


func _door(index: int) -> int:
	return _table.decode_u32(SIDES_AT + index * 8 + 4)
