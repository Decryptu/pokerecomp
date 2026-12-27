class_name Gen4Television
extends RefCounted
## What Sinnoh's television remembers (`unk_0202E2CC.c`): the player's own doings that are worth a programme, those of
## players met, and how far the quarter of an hour on the air has come. It stays in the cartridge's own bytes, under
## `state.extra.television`, so that what other players left there is shown as well. Johto has none.

enum Kind { NONE, INTERVIEWS, SIGHTINGS, RECORDS, SINNOH_NOW, VARIETY } ## `TV_PROGRAM_TYPE_*`
enum Status { FINISHED, FINISH, BEGIN, CONTINUE } ## `TV_BROADCAST_STATUS_*`

const KEY: String = "television"
const SIZE: int = 0xBC8
const PLAYED: int = 4 ## Segments of one programme, from the first byte on.
const LEFT_AT: int = 4 ## Minutes until the next one.
const OVER_AT: int = 8
const SLOT: int = 15 ## Minutes.
const OWN: int = 4
const OWN_AT: Dictionary[int, int] = {Kind.SIGHTINGS: 0x0C, Kind.RECORDS: 0xCC, Kind.INTERVIEWS: 0x18C}
const OTHERS_AT: Dictionary[int, Vector2i] = {Kind.SIGHTINGS: Vector2i(0x24C, 16), Kind.RECORDS: Vector2i(0x6CC, 8), Kind.INTERVIEWS: Vector2i(0x90C, 8)} ## And how many.
const RECORD: int = 48 ## `TVSegmentInstance`: the segment's number, how often it was shown, the day, and what happened.
const TIMES_AT: int = 1
const DAY_AT: int = 4
const BODY_AT: int = 8
const BODY: int = 40
const EPISODE: int = 72 ## `TVWifiEpisode`: who it was, then the same.
const EPISODE_RECORD_AT: int = 24
const STALE: int = 3 ## Shown so often, a segment makes room.
const SHARED: Dictionary[int, Array] = { ## What a player met may tell, to Platinum and to the first two.
	Kind.SIGHTINGS: [[1, 2, 3, 4, 6, 7, 8, 10, 13, 15, 16, 18, 19, 20, 21, 22, 23, 25, 26], [1, 2, 3, 4, 6, 10, 13, 15, 17, 18, 19, 20, 21, 22, 23]],
	Kind.RECORDS: [[1, 3, 4, 5, 8, 9, 10, 11], [1, 3, 4, 6, 8, 9]],
	Kind.INTERVIEWS: [[2, 4, 6, 7, 9, 10, 11, 13, 14, 15, 16, 17, 18, 19], [2, 4, 6, 7, 9, 10, 11, 13]],
}
const OTHERS: int = 0x80 ## Added to the number of another player's.

const CONTEST_AT: int = 0xB4C ## What the reporters ask about; the first byte of each says that there is something to ask.
const AMITY_AT: int = 0xB56
const POFFIN_AT: int = 0xB7A
const TOWER_AT: int = 0xB7C
const SAFARI_AT: int = 0xB80
const HALL_AT: int = 0xB88 ## From here on Platinum's alone.
const PARTNER_AT: int = 0xBA6
const POINTS_AT: int = 0xBBC
const TRADES_AT: int = 0xBC4

var state: Gen4State
var bytes: PackedByteArray


func _init(game_state: Gen4State) -> void:
	state = game_state
	bytes = Marshalls.base64_to_raw(String(state.extra.get(KEY, "")))
	bytes.resize(SIZE)


func keep() -> void:
	state.extra[KEY] = Marshalls.raw_to_base64(bytes)


# --- The quarter of an hour ------------------------------------------------------------------------------------

func pass_minutes(count: int, minute: int) -> void: ## `TVBroadcast_UpdateProgramTimeSlot`
	var left: int = bytes.decode_s32(LEFT_AT)
	if left > count:
		bytes.encode_s32(LEFT_AT, left - count)
	else:
		bytes.encode_s32(LEFT_AT, SLOT - minute % SLOT)
		bytes[OVER_AT] = 0
		_blank(0, PLAYED)
	keep()


func finish() -> void:
	bytes[OVER_AT] = 1
	keep()


func played_count() -> int:
	return PLAYED - bytes.slice(0, PLAYED).count(0)


func has_played(number: int) -> bool:
	return number in bytes.slice(0, PLAYED)


func status() -> Status: ## `TVBroadcast_GetPendingBroadcastType`
	if bytes[OVER_AT] == 1:
		return Status.FINISHED
	match played_count():
		0:
			return Status.BEGIN
		PLAYED:
			return Status.FINISH
	return Status.CONTINUE


func play(number: int) -> void: ## `TVBroadcast_SetPlayedSegment`
	var free: int = bytes.slice(0, PLAYED).find(0)
	if free >= 0:
		bytes[free] = number
	keep()


# --- What was seen of the player ---------------------------------------------------------------------------------

func tell(kind: Kind, segment: int, body: PackedByteArray, date: Array = Gen4Journal.today()) -> bool: ## `TVBroadcast_SaveSegmentData`; whether there was room. [param date] is `[year from 2000, month, day, weekday]`.
	var at: int = _room(kind, segment)
	if at < 0:
		return false
	_blank(at, RECORD)
	bytes[at] = segment
	bytes.encode_u32(at + DAY_AT, int(date[0]) << 24 | int(date[1]) << 16 | int(date[2]) << 8 | int(date[3]))
	put(at + BODY_AT, body.slice(0, BODY))
	keep()
	return true


func _room(kind: Kind, segment: int) -> int:
	var first: int = OWN_AT[kind]
	var empty: int = -1
	var stale: int = -1
	for index: int in OWN:
		var at: int = first + index * RECORD
		var seen_often: bool = bytes[at + TIMES_AT] >= STALE
		if bytes[at] == segment:
			return at if seen_often else -1
		if bytes[at] == 0 and empty < 0:
			empty = at
		if seen_often and stale < 0:
			stale = at
	return empty if empty >= 0 else stale


func welcomes(segment: int) -> bool: ## `sub_0202E6B0`: whether a reporter still wants an interview of the kind.
	var numbers: Array = range(1, OWN + 1)
	var same: Array = numbers.filter(func(number: int) -> bool: return bytes[_record(Kind.INTERVIEWS, number)] == segment)
	if same.any(func(number: int) -> bool: return times(Kind.INTERVIEWS, number) == 0):
		return false
	if not same.is_empty():
		return same.any(func(number: int) -> bool: return times(Kind.INTERVIEWS, number) >= STALE)
	return numbers.any(func(number: int) -> bool: return bytes[_record(Kind.INTERVIEWS, number)] == 0 or times(Kind.INTERVIEWS, number) >= STALE)


func told(kind: Kind, segment: int, own: bool, before: bool) -> PackedInt32Array: ## `sub_0202E614`: the numbers of what there is of a segment, shown [param before] or not.
	var out := PackedInt32Array()
	if not OWN_AT.has(kind):
		return out
	for index: int in OWN if own else OTHERS_AT[kind].y:
		var number: int = index + 1 if own else index + 1 | OTHERS
		if bytes[_record(kind, number)] == segment and (times(kind, number) > 0) == before:
			out.append(number)
	return out


func _record(kind: Kind, number: int) -> int:
	if number & OTHERS == 0:
		return OWN_AT[kind] + (number - 1) * RECORD
	return _episode(kind, number) + EPISODE_RECORD_AT


func _episode(kind: Kind, number: int) -> int:
	return OTHERS_AT[kind].x + ((number & ~OTHERS) - 1) * EPISODE


func times(kind: Kind, number: int) -> int:
	return bytes[_record(kind, number) + TIMES_AT]


func count_showing(kind: Kind, number: int) -> void: ## `sub_0202E560`
	var at: int = _record(kind, number) + TIMES_AT
	if bytes[at] < STALE:
		bytes[at] += 1
	keep()


func segment_of(kind: Kind, number: int) -> int:
	return bytes[_record(kind, number)]


func body_of(kind: Kind, number: int) -> PackedByteArray:
	var at: int = _record(kind, number) + BODY_AT
	return bytes.slice(at, at + BODY)


func receive(from: Gen4Television) -> void: ## `ov59_021D2E60` and `sub_0202E2EC`: what the other player did, where there is room; what this one did is told now.
	var version: int = int(Gen4Layout.family(state.game) == &"diamond")
	for kind: int in OTHERS_AT:
		for number: int in range(1, OWN + 1):
			var at: int = _room_for_another(kind)
			if from.segment_of(kind, number) in SHARED[kind][version] and at >= 0:
				_blank(at, EPISODE)
				bytes.encode_u32(at, from.state.trainer_id)
				put(at + 4, PackedByteArray([from.state.gender, Gen4MonCodec.GAMES[from.state.game], Gen4RecordGroups.ENGLISH]))
				write_name(bytes, at + 8, from.state.player_name, 8)
				put(at + EPISODE_RECORD_AT, from.bytes.slice(from._record(kind, number), from._record(kind, number) + RECORD))
				bytes[at + EPISODE_RECORD_AT + TIMES_AT] = 0
		_blank(OWN_AT[kind], OWN * RECORD)
	_blank(0, PLAYED)
	bytes[OVER_AT] = 0
	keep()


func _room_for_another(kind: Kind) -> int:
	for free: Callable in [func(at: int) -> bool: return bytes[at] == 0, func(at: int) -> bool: return bytes[at + TIMES_AT] >= STALE]:
		for number: int in range(OTHERS + 1, OTHERS + OTHERS_AT[kind].y + 1):
			if free.call(_record(kind, number)):
				return _episode(kind, number)
	return -1


func who(kind: Kind, number: int) -> String: ## Whose doing it was.
	return state.player_name if number & OTHERS == 0 else name_in(bytes, _episode(kind, number) + 8, 8)


# --- Its bytes ---------------------------------------------------------------------------------------------------

func _blank(at: int, count: int) -> void:
	for index: int in count:
		bytes[at + index] = 0


func put(at: int, what: PackedByteArray) -> void:
	for index: int in what.size():
		bytes[at + index] = what[index]


func take(at: int, count: int) -> PackedByteArray: ## What a reporter asked about is settled with that.
	var out: PackedByteArray = bytes.slice(at, at + count)
	bytes[at] = 0
	keep()
	return out


static func name_in(from: PackedByteArray, at: int, letters: int) -> String:
	return Gen4Text.decode(from.slice(at, at + letters * 2))


static func write_name(to: PackedByteArray, at: int, name: String, letters: int) -> void:
	var codes: PackedByteArray = Gen4Text.encode(name)
	for index: int in letters:
		to.encode_u16(at + index * 2, codes.decode_u16(index * 2) if index * 2 < codes.size() and index < letters - 1 else Gen4Text.EOS)
