class_name Gen4RecordGroups
extends RefCounted
## The groups of players (`record_mixed_rng.c`): whoever belongs to the same one has the same days, for its
## number is what each day's number is drawn from. They stay in the cartridge's own bytes, under `state.extra.groups`.

enum Entry { OWN, CURRENT, QUEUE_1, QUEUE_2, QUEUE_3, QUEUE_4 } ## `RECORD_MIXED_RNG_*`: the queue holds those of players met.

const KEY: String = "groups"
const SIZE: int = 44
const LETTERS: int = 8 ## Of either name, the end among them.
const LEADER_AT: int = 16
const GENDER_AT: int = 32
const LANGUAGE_AT: int = 33
const SEED_AT: int = 36
const NUMBER_AT: int = 40
const ENGLISH: int = 2

var bytes: PackedByteArray
var _state: Gen4State


func _init(state: Gen4State) -> void:
	_state = state
	if state.extra.has(KEY):
		bytes = Marshalls.base64_to_raw(String(state.extra[KEY]))
		return
	bytes.resize(SIZE * Entry.size())
	for entry: Entry in Entry.values() as Array[Entry]:
		Gen4Television.write_name(bytes, entry * SIZE, "", LETTERS)
		Gen4Television.write_name(bytes, entry * SIZE + LEADER_AT, "", LETTERS)
	_seed(Entry.CURRENT, randi())
	_keep()


static func number(state: Gen4State) -> int: ## `RecordMixedRNG_GetRand`: today's, by the group of now.
	return Gen4RecordGroups.new(state).bytes.decode_u32(SIZE * Entry.CURRENT + NUMBER_AT)


static func after(value: int) -> int: ## `ARNG_Next`
	return (value * 0x6C078965 + 1) & 0xFFFFFFFF


func _keep() -> void:
	_state.extra[KEY] = Marshalls.raw_to_base64(bytes)


func _seed(entry: Entry, seed: int) -> void:
	bytes.encode_u32(entry * SIZE + SEED_AT, seed)
	bytes.encode_u32(entry * SIZE + NUMBER_AT, after(seed))


func pass_days(days: int) -> void: ## `RecordMixedRNG_AdvanceEntries`
	for entry: int in Entry.size():
		var at: int = entry * SIZE + NUMBER_AT
		for day: int in days:
			bytes.encode_u32(at, after(bytes.decode_u32(at)))
	_keep()


func name_of(entry: int) -> String:
	return Gen4Television.name_in(bytes, entry * SIZE, LETTERS)


func leader_of(entry: int) -> String:
	return Gen4Television.name_in(bytes, entry * SIZE + LEADER_AT, LETTERS)


func exists(entry: int) -> bool: ## `RecordMixedRNG_IsEntryValid`
	return name_of(entry) != "" and leader_of(entry) != ""


func is_current(entry: int) -> bool: ## `RecordMixedRNG_IsEntryEqualToOverride`, whatever day it is there.
	return bytes.slice(entry * SIZE, entry * SIZE + NUMBER_AT) == bytes.slice(Entry.CURRENT * SIZE, Entry.CURRENT * SIZE + NUMBER_AT)


func others() -> int: ## Of those known, the ones the player is not in now.
	return range(Entry.size()).filter(func(entry: int) -> bool: return exists(entry) and not is_current(entry)).size()


func knows(group: String) -> bool: ## `RecordMixedRNG_DoesCollectionContainGroup`
	return group != "" and range(Entry.size()).any(func(entry: int) -> bool: return name_of(entry) == group)


func _entry(entry: int) -> PackedByteArray:
	return bytes.slice(entry * SIZE, (entry + 1) * SIZE)


func seed_of(entry: int) -> int:
	return bytes.decode_u32(entry * SIZE + SEED_AT)


func receive(from: Gen4RecordGroups) -> void: ## `ov59_021D2AC4`: the group another player is in now goes before those of the others met.
	var met: PackedByteArray = from._entry(Entry.CURRENT)
	var is_met: Callable = func(entry: int) -> bool: return _entry(entry).slice(0, NUMBER_AT) == met.slice(0, NUMBER_AT)
	if not from.exists(Entry.CURRENT) or is_met.call(Entry.OWN):
		return
	for entry: int in range(Entry.QUEUE_1, Entry.size()):
		if not is_met.call(entry):
			met.append_array(_entry(entry))
	bytes = bytes.slice(0, Entry.QUEUE_1 * SIZE) + met.slice(0, bytes.size() - Entry.QUEUE_1 * SIZE)
	_keep()


func rename(group: String) -> void: ## The one the player is about to found.
	Gen4Television.write_name(bytes, Entry.OWN * SIZE, group, LETTERS)
	_keep()


func join(entry: int) -> void:
	for index: int in SIZE:
		bytes[Entry.CURRENT * SIZE + index] = bytes[entry * SIZE + index]
	_keep()


func found() -> void: ## `GC_ACTION_MAKE_NEW_GROUP`
	Gen4Television.write_name(bytes, Entry.OWN * SIZE + LEADER_AT, _state.player_name, LETTERS)
	bytes[Entry.OWN * SIZE + GENDER_AT] = _state.gender
	bytes[Entry.OWN * SIZE + LANGUAGE_AT] = ENGLISH
	_seed(Entry.OWN, randi())
	join(Entry.OWN)
