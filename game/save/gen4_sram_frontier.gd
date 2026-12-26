class_name Gen4SramFrontier
extends RefCounted
## The Battle Frontier's part of a cartridge save, as [Gen4FrontierTower]'s memory names it: the streaks, a Battle
## Tower round that rests, and the Battle Points. Diamond has no streaks here: they are among its counters.

const PLACES: Dictionary[StringName, Array] = {&"diamond": [0, 0, 0x3C], &"platinum": [112, 0x8E0, 0x954], &"heartgold": [112, 0x8E0, 0x954]} ## How many streaks come first, `BattleTowerSave`, `WifiBattleTowerRecord`.
const FRIENDS_AT: int = 224 ## `BattleFrontierStats.wfcStats`, 64 bytes for each friend of the Pal Pad.
const FRIENDS: int = Gen4Friends.MOST * Gen4Friends.STAT_COUNT * 2
const RECORD: Dictionary = {"seed": [4, 4], "flags": [8, 2]}
const TROPHIES: Array[Vector2i] = [Vector2i(13, 14), Vector2i(0, 2), Vector2i(1, 3)] ## Bits of the flags: given, and offered when the PC was full.
const TROPHY_BITS: int = 0x600F
const ROOMS_AT: int = 10
const ROOMS: int = 6
const RUN: Dictionary = {"next": [2, 1], "seed": [40, 4]}
const HEAD: Dictionary = {"spares": [0, 1], "rests": [1, 1], "mode": [2, 3], "partner": [5, 3]}
const SLOTS_AT: int = 8
const SLOTS: int = 4
const NO_SLOT: int = 0xFF
const TRAINERS_AT: int = 12
const TRAINERS: int = 14
const NOBODY: int = 0xFFFF
const PARTNER_AT: int = 44
const MULTI: int = Gen4FrontierTower.Mode.MULTI

var _block: Gen4SramBlock
var _at: int
var _places: Array
var _halls: Gen4SramHalls ## Null in Diamond and Pearl.


func _init(block: Gen4SramBlock, entries: Dictionary, family: StringName, map: int) -> void:
	_block = block
	_at = entries["frontier"]
	_places = PLACES[family]
	if Gen4SramHalls.HALLS.has(family):
		_halls = Gen4SramHalls.new(block, _at, int(_places[1]), family, map)


func run(extra: Dictionary) -> String:
	if _block.writing and not extra.has("frontier") and not extra.has("battle_points"):
		return ""
	var memory: Dictionary = extra.get_or_add("frontier", {})
	if _places[0] > 0:
		_list(memory, "stats", _at, _places[0])
		_friends(memory, _at + FRIENDS_AT)
	_record(memory, _at + int(_places[2]))
	_block.fields(extra, {"battle_points": [_places[2], 2]}, _at)
	if _halls == null or not _halls.inside():
		_tower(memory, _at + int(_places[1]))
	if _halls != null:
		_halls.run(memory)
	return ""


func _list(memory: Dictionary, name: String, at: int, count: int) -> void:
	if not _block.writing:
		memory[name] = range(count).map(func(index: int) -> int: return _block.peek(at + index * 2, 2))
		return
	var row: Array = memory.get(name, [])
	for index: int in mini(row.size(), count):
		_block.put(at + index * 2, 2, int(row[index]))


func _friends(memory: Dictionary, at: int) -> void: ## Once anybody has one.
	var kept: PackedByteArray = _block.bytes.slice(at, at + FRIENDS)
	if not _block.writing:
		if kept.count(0) < FRIENDS:
			memory[Gen4Friends.STATS] = Marshalls.raw_to_base64(kept)
	elif memory.has(Gen4Friends.STATS):
		kept = Marshalls.base64_to_raw(String(memory[Gen4Friends.STATS]))
		for index: int in mini(kept.size(), FRIENDS):
			_block.bytes[at + index] = kept[index]


func _record(memory: Dictionary, at: int) -> void:
	_list(memory, "rooms", at + ROOMS_AT, ROOMS)
	if not _block.writing:
		_block.fields(memory, RECORD, at)
		var flags: int = memory["flags"]
		for index: int in TROPHIES.size():
			memory["trophies"] = int(memory.get("trophies", 0)) | (flags >> TROPHIES[index].x & 1) << index
			memory["trophies_tried"] = int(memory.get("trophies_tried", 0)) | (flags >> TROPHIES[index].y & 1) << index
		memory["flags"] = flags & ~TROPHY_BITS
		return
	var packed: int = int(memory.get("flags", 0)) & ~TROPHY_BITS
	for index: int in TROPHIES.size():
		packed |= (int(memory.get("trophies", 0)) >> index & 1) << TROPHIES[index].x | (int(memory.get("trophies_tried", 0)) >> index & 1) << TROPHIES[index].y
	_block.fields(memory.merged({"flags": packed}, true), RECORD, at)


func _tower(memory: Dictionary, at: int) -> void:
	var round_now: Dictionary = memory.get("tower", {})
	var head: Dictionary = {"spares": 0, "rests": int(round_now.get("kept", false)), "mode": int(round_now.get("mode", 0)), "partner": int(round_now.get("partner", 0))}
	if _block.writing:
		if head["rests"] == 1:
			_put(round_now, head, at)
		else:
			_block.put(at, 1, _block.peek(at, 1) & ~Gen4SramHalls.EVERY_REST)
		return
	_block.packed(head, HEAD, at)
	if head["rests"] == 0:
		return
	var slots: Array = range(SLOTS).map(func(slot: int) -> int: return _block.peek(at + SLOTS_AT + slot, 1)).filter(func(slot: int) -> bool: return slot != NO_SLOT)
	var trainers: Array = range(TRAINERS).map(func(index: int) -> int: return _block.peek(at + TRAINERS_AT + index * 2, 2)).filter(func(who: int) -> bool: return who != NOBODY)
	memory["tower"] = {"mode": head["mode"], "partner": head["partner"], "slots": slots, "trainers": trainers, "partners": [], "won": 0, "tycoon": 0, "ribbon": false, "kept": true}
	_block.fields(memory["tower"], RUN, at)
	if head["mode"] == MULTI:
		var here: int = at + PARTNER_AT
		memory["tower"]["met"] = {"trainer_id": _block.peek(here, 4), "sets": [_block.peek(here + 4, 2), _block.peek(here + 6, 2)], "spares": head["spares"] == 1,
			"personalities": [_block.peek(here + 8, 4), _block.peek(here + 12, 4)]}


func _put(round_now: Dictionary, head: Dictionary, at: int) -> void:
	var partners: Array = round_now.get("partners", [])
	if head["mode"] == MULTI and int(head["partner"]) < partners.size():
		var partner: Dictionary = partners[int(head["partner"])]
		head["spares"] = int(partner["spares"])
		_block.put(at + PARTNER_AT, 4, int(partner["party"][0]["ot_id"]))
		for index: int in 2:
			_block.put(at + PARTNER_AT + 4 + index * 2, 2, int(partner["sets"][index]))
			_block.put(at + PARTNER_AT + 8 + index * 4, 4, int(partner["party"][index]["personality"]))
	_block.packed(head, HEAD, at)
	_block.fields(round_now, RUN, at)
	for slot: int in SLOTS:
		_block.put(at + SLOTS_AT + slot, 1, int(round_now["slots"][slot]) if slot < round_now["slots"].size() else NO_SLOT)
	for index: int in TRAINERS:
		_block.put(at + TRAINERS_AT + index * 2, 2, int(round_now["trainers"][index]) if index < round_now["trainers"].size() else NOBODY)
