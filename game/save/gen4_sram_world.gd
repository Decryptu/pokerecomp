class_name Gen4SramWorld
extends RefCounted
## A cartridge save's entries as [method Gen4State.to_dict]'s row, read out of the image or written over it. The
## entries' places are those of `SaveData.pageInfo` in the running games; what the row has no name for stays.

const ENTRIES: Dictionary = {
	&"diamond": {"system": 0, "player": 0x60, "party": 0x90, "bag": 0x624, "vars": 0xD9C, "place": 0x1238, "poketch": 0x114C, "dex": 0x12DC, "misc": 0x1E84, "objects": 0x25D4, "case": 0x58E4, "journal": 0x5480, "groups": 0x5374, "television": 0x74E0, "poffins": 0x5050, "seals": 0x6058, "clips": 0x43B4, "records": 0x5F08, "mailbox": 0x4BEC, "words": 0xC0E0, "daycare": 0x141C, "underground": 0x39D8, "wild": 0x72D0, "ribbons": 0x72C0, "geonet": 0x96D4, "frontier": 0x65BC, "chatot": 0x61CC, "friends": 0x8F10, "rankings": 0x806C},
	&"platinum": {"system": 0, "player": 0x64, "party": 0x98, "bag": 0x630, "vars": 0xDAC, "place": 0x1280, "poketch": 0x1160, "dex": 0x1328, "misc": 0x20C4, "objects": 0x2858, "case": 0x5B88, "journal": 0x5720, "groups": 0x5610, "television": 0x8180, "poffins": 0x52E8, "seals": 0x6374, "clips": 0x4644, "records": 0x61B0, "mailbox": 0x4E80, "words": 0xCEB0, "daycare": 0x1654, "underground": 0x3C60, "wild": 0x7F24, "ribbons": 0x7F10, "geonet": 0xA4C0, "frontier": 0x68E0, "chatot": 0x64EC, "friends": 0x9BF8, "rankings": 0x8D50},
	&"heartgold": {"system": 0, "player": 0x60, "party": 0x90, "bag": 0x644, "vars": 0xDE4, "place": 0x1234, "dex": 0x12B8, "misc": 0x2064, "objects": 0x2348, "case": 0x4518, "groups": 0x440C, "seals": 0x4D00, "clips": 0x3770, "records": 0x4B3C, "mailbox": 0x3FA8, "words": 0xBA78, "daycare": 0x15FC, "wild": 0x68A4, "ribbons": 0x6890, "geonet": 0x8D40, "gear": 0xBAE0, "safari": 0xC13C, "apricorns": 0xE558, "frontier": 0x5264, "chatot": 0x4E74, "athletics": 0xD9D4, "statues": 0xBA4C, "guests": 0xE714, "album": 0xC73C, "friends": 0x847C, "rankings": 0x75D8},
}
const NAME_LENGTH: int = 8
const TABLET_LENGTH: int = 11 ## Shaymin's, behind the rival's.
const PLAYER: Dictionary = {"trainer_id": [0x14, 4], "money": [0x18, 4], "gender": [0x1C, 1], "coins": [0x24, 2]}
const OPTIONS: Dictionary = {"text_speed": [0, 4], "sound": [4, 2], "battle_style": [6, 1], "battle_scene": [7, 1], "button_mode": [8, 2], "frame": [10, 5]}
const BADGES_AT: int = 0x1E
const LOOK: Dictionary = {"appearance": [0x1F, 1]}
const KANTO_BADGES_AT: int = 0x23
const TIME_AT: int = 0x26
const MOST_HOURS: int = 999
const RIVAL_AT: Dictionary = {&"diamond": 0x724, &"platinum": 0x724, &"heartgold": 0x270}
const VARS: Dictionary = {&"diamond": 0x120, &"platinum": 0x120, &"heartgold": 0x170}
const FLAG_BYTES: int = 0x16C
const BAG_ORDER: Array[int] = [
	Gen4Bag.Pocket.ITEMS, Gen4Bag.Pocket.KEY_ITEMS, Gen4Bag.Pocket.MACHINES, Gen4Bag.Pocket.MAIL,
	Gen4Bag.Pocket.MEDICINE, Gen4Bag.Pocket.BERRIES, Gen4Bag.Pocket.BALLS, Gen4Bag.Pocket.BATTLE,
]

const WORDS_LENGTH: Dictionary = {&"platinum": 12, &"heartgold": 8} ## Of the words' record before its own checksum; Diamond keeps none.
const RANKINGS_LENGTH: Dictionary = {&"platinum": Gen4Rankings.SIZE + 4, &"heartgold": Gen4Rankings.SIZE}
const TELEVISION: Dictionary = {&"diamond": Gen4Television.HALL_AT, &"platinum": Gen4Television.SIZE}
const SPECIAL_RIBBONS: int = 14 ## The descriptions that came with ribbons given away.
const HERE: int = 0
const PLACES: Dictionary = { ## `FieldOverworldState`; HeartGold's `dynamicWarp` is the others' `special`, and its `specialSpawn` their `exit`.
	"entrance": 0x14, "previous": 0x28, "special": 0x3C, "exit": 0x50,
}
const BLACKOUT_AT: int = 0x68
const SONG_AT: int = 0x64 ## One of the map's own, until it is left.
const SKY: Dictionary = {"weather": [0x66, 2], "camera": [0x6A, 1]}
const FEET: Dictionary = { ## `PlayerData`, as [method Gen4FieldPlayer.to_dict] names it; HeartGold has a lock for the shoes and no gears.
	&"diamond": {"gear": [0x8C, 2], "shoes": [0x8E, 2], "ride": [0x90, 4]}, &"platinum": {"gear": [0x8C, 2], "shoes": [0x8E, 2], "ride": [0x90, 4]},
	&"heartgold": {"shoes": [0x6C, 2], "shoes_lock": [0x6E, 2], "ride": [0x70, 4]},
}
const OBJECT: int = 0x50 ## `MapObjectSave`
const OBJECTS: int = 64
const PLAYER_ID: int = 0xFF
const WAY_DOWN := Vector2i(55, 40) ## Into the Distortion World from Spear Pillar: its other floors have no ground for who does not come by their lifts.

var block: Gen4SramBlock
var data: GameData
var family: StringName
var entries: Dictionary
var _stirred: bool = false ## The flags or variables written are not the ones the saved people were left with.


func _init(game: GameData, bytes: PackedByteArray, write: bool) -> void:
	data = game
	family = Gen4Layout.family(game.id)
	entries = ENTRIES[family]
	block = Gen4SramBlock.new(game, bytes, write)


func run(row: Dictionary) -> String: ## What stands in the way, or nothing.
	_player(row)
	var refusal: String = _bag(row)
	if refusal != "":
		return refusal
	var extra: Dictionary = row.get_or_add("extra", {})
	_flags(row)
	_place(row, extra.get_or_add("field", {}))
	Gen4SramDex.new(block, entries["dex"], family).run(row, extra)
	Gen4SramRecords.new(block, entries, family).run(extra)
	block.fields(extra, LOOK, entries["player"])
	_mailbox(extra)
	block.numbers(extra, "special_ribbons", entries["ribbons"], SPECIAL_RIBBONS)
	_words(extra, "greetings", 0, Gen4Words.FOREIGN)
	_words(extra, "tough_words", 4, Gen4Words.TOUGH_WORDS)
	if entries.has("poketch"):
		Gen4SramPoketch.new(block, entries["poketch"], family).run(extra)
	if entries.has("journal"):
		_raw(extra, Gen4Journal.KEY, "journal", Gen4Journal.SIZE)
		_television(extra)
	_raw(extra, Gen4RecordGroups.KEY, "groups", Gen4RecordGroups.SIZE * Gen4RecordGroups.Entry.size())
	_friends(extra)
	_chatot(extra)
	_rankings(extra)
	Gen4SramSayings.new(block, entries, family).run(extra)
	if entries.has("guests"):
		_guests(extra)
	Gen4SramFinery.new(block, entries).run(extra)
	Gen4SramGeonet.new(block, entries["geonet"], family).run(extra)
	if entries.has("underground"):
		Gen4SramUnderground.new(block, entries["underground"]).run(extra)
	return ""


func _player(row: Dictionary) -> void:
	var at: int = entries["player"]
	block.packed(row.get_or_add("options", {}), OPTIONS, at)
	block.text(row, "player_name", at + 4, NAME_LENGTH)
	var rival: int = int(entries["misc"]) + int(RIVAL_AT[family])
	block.text(row, "rival_name", rival, NAME_LENGTH)
	if family != &"heartgold":
		block.text(row.get_or_add("extra", {}), "tablet", rival + 2 * NAME_LENGTH, TABLET_LENGTH)
	block.fields(row, PLAYER, at)
	var kanto: int = KANTO_BADGES_AT if family == &"heartgold" else 0
	if block.writing:
		var badges: int = int(row["badges"])
		block.put(at + BADGES_AT, 1, badges)
		if kanto > 0:
			block.put(at + kanto, 1, badges >> 8)
		var seconds: int = mini(int(row["play_seconds"]), (MOST_HOURS + 1) * 3600 - 1)
		block.put(at + TIME_AT, 2, seconds / 3600)
		block.put(at + TIME_AT + 2, 1, seconds / 60 % 60)
		block.put(at + TIME_AT + 3, 1, seconds % 60)
		return
	row["badges"] = block.peek(at + BADGES_AT, 1) | (block.peek(at + kanto, 1) << 8 if kanto > 0 else 0)
	row["play_seconds"] = block.peek(at + TIME_AT, 2) * 3600 + block.peek(at + TIME_AT + 2, 1) * 60 + block.peek(at + TIME_AT + 3, 1)


func _bag(row: Dictionary) -> String:
	var at: int = entries["bag"]
	var pockets: Array = row.get("bag", [])
	if not block.writing:
		pockets = range(Gen4State.POCKETS).map(func(_pocket: int) -> Array: return [])
	for pocket: int in BAG_ORDER:
		var size: int = Gen4Bag.size_of(data, pocket)
		var slots: Array = pockets[pocket] if pocket < pockets.size() else []
		if slots.size() > size:
			return "pocket %d of the bag holds more than a cartridge's" % (pocket + 1)
		pocket_at(block, at, size, slots)
		at += size * 4
	row["bag"] = pockets
	block.numbers(row, "registered", at, 2, 2)
	return ""


static func pocket_at(of: Gen4SramBlock, at: int, size: int, slots: Array) -> void: ## `{item, count}` in each of [param size] places.
	for slot: int in size:
		var here: int = at + slot * 4
		if of.writing:
			of.put(here, 2, int(slots[slot][0]) if slot < slots.size() else 0)
			of.put(here + 2, 2, int(slots[slot][1]) if slot < slots.size() else 0)
		elif of.peek(here, 2) != 0 and of.peek(here + 2, 2) != 0:
			slots.append([of.peek(here, 2), of.peek(here + 2, 2)])


func _mailbox(extra: Dictionary) -> void:
	var letters: Array = extra.get("mailbox", []) if block.writing else []
	for slot: int in Gen4Mail.SLOTS:
		var at: int = int(entries["mailbox"]) + slot * Gen4Mail.SIZE
		if not block.writing:
			letters.append(Gen4Mail.keep(data.id, block.bytes.slice(at, at + Gen4Mail.SIZE)))
		elif slot < letters.size():
			var raw: PackedByteArray = Gen4Mail.raw_of(data.id, String(letters[slot]))
			for index: int in raw.size():
				block.bytes[at + index] = raw[index]
	if not block.writing:
		extra["mailbox"] = letters


func _raw(extra: Dictionary, key: String, entry: String, size: int) -> void: ## What stays as the cartridge has it.
	_raw_at(extra, key, entries[entry], size)


func _raw_at(extra: Dictionary, key: String, at: int, size: int) -> void:
	if not block.writing:
		extra[key] = Marshalls.raw_to_base64(block.bytes.slice(at, at + size))
	elif extra.has(key):
		var kept: PackedByteArray = Marshalls.base64_to_raw(String(extra[key]))
		for index: int in mini(kept.size(), size):
			block.bytes[at + index] = kept[index]


func _friends(extra: Dictionary) -> void: ## `WiFiList`, once there is something in it. The player's account is the cartridge's own.
	var at: int = entries["friends"]
	var size: int = Gen4Friends.length(family)
	if not block.writing:
		if Gen4Friends.is_used(block.bytes.slice(at, at + size)):
			_raw(extra, Gen4Friends.KEY, "friends", size)
	elif extra.has(Gen4Friends.KEY):
		var account: PackedByteArray = block.bytes.slice(at, at + Gen4Friends.USER)
		_raw(extra, Gen4Friends.KEY, "friends", size)
		for index: int in account.size():
			block.bytes[at + index] = account[index]


func _chatot(extra: Dictionary) -> void: ## `ChatotCry`, once there is one.
	var at: int = entries["chatot"]
	if block.writing:
		block.put(at, 4, int(extra.has(Gen4ChatotCry.KEY)))
	if block.peek(at, 4) != 0:
		_raw_at(extra, Gen4ChatotCry.KEY, at + 4, Gen4ChatotCry.SIZE)


func _guests(extra: Dictionary) -> void: ## `TrainerHouse`, once somebody is in it.
	var size: int = Gen4TrainerHouse.GUESTS * Gen4TrainerHouse.GUEST
	if block.writing or Gen4TrainerHouse.anybody(block.bytes.slice(entries["guests"], int(entries["guests"]) + size)):
		_raw(extra, Gen4TrainerHouse.KEY, "guests", size)


func _rankings(extra: Dictionary) -> void: ## Once somebody is in them. All but Diamond's have a checksum of their own.
	var at: int = entries["rankings"]
	if not block.writing and not Gen4Rankings.anybody(block.bytes.slice(at, at + Gen4Rankings.SIZE)):
		return
	_raw(extra, Gen4Rankings.KEY, "rankings", Gen4Rankings.SIZE)
	if block.writing and RANKINGS_LENGTH.has(family):
		var length: int = RANKINGS_LENGTH[family]
		block.put(at + length, 2, Gen4SramImage.crc(block.bytes.slice(at, at + length), length))


func _television(extra: Dictionary) -> void: ## `TVBroadcast`: Platinum's is longer, and has a checksum of its own.
	var size: int = TELEVISION[family]
	_raw(extra, Gen4Television.KEY, "television", size)
	if block.writing and family == &"platinum":
		var at: int = entries["television"]
		block.put(at + size + 4, 4, Gen4SramImage.crc(block.bytes.slice(at, at + size + 4), size + 4))


func _words(extra: Dictionary, name: String, at: int, count: int) -> void: ## `UnlockedEasyChatWords`: a bit for each word taught.
	at += int(entries["words"])
	if not block.writing:
		extra[name] = range(count).filter(func(word: int) -> bool: return block.peek(at, 4) >> word & 1 == 1)
	elif extra.has(name):
		var others: int = block.peek(at, 4) >> count << count
		block.put(at, 4, (extra[name] as Array).reduce(func(taught: int, word: Variant) -> int: return taught | 1 << int(word), others))
		var length: int = WORDS_LENGTH.get(family, 0)
		if length > 0:
			var record: int = entries["words"]
			block.put(record + length, 2, Gen4SramImage.crc(block.bytes.slice(record, record + length), length))


func _flags(row: Dictionary) -> void:
	var at: int = entries["vars"]
	var flags_at: int = at + int(VARS[family]) * 2
	var before: PackedByteArray = block.bytes.slice(at, flags_at + FLAG_BYTES)
	block.numbers(row, "vars", at, VARS[family], 2)
	if not block.writing:
		row["flags"] = Marshalls.raw_to_base64(block.bytes.slice(flags_at, flags_at + FLAG_BYTES))
		return
	var bits: PackedByteArray = Marshalls.base64_to_raw(String(row["flags"]))
	for index: int in mini(FLAG_BYTES, bits.size()):
		block.bytes[flags_at + index] = bits[index]
	_stirred = before != block.bytes.slice(at, flags_at + FLAG_BYTES)


func _place(row: Dictionary, field: Dictionary) -> void:
	var at: int = entries["place"]
	block.fields(field.get_or_add("player", {}), FEET[family], at)
	var places: Dictionary = field.get_or_add("places", {})
	block.fields(places, {"blackout": [BLACKOUT_AT, 2]}, at)
	for name: String in PLACES:
		if not block.writing:
			places[name] = _location(at + int(PLACES[name]))
		elif places.has(name):
			_put_location(at + int(PLACES[name]), places[name])
	if block.writing:
		_stand(row["place"], places, field)
		return
	var here: Dictionary = _location(at + HERE)
	if _club(): # What CONTINUE does with it.
		here = places["special"]
		_clear_club(row)
		var warps: Array[Dictionary] = _warps(here["map"])
		if int(here["warp"]) in range(warps.size()):
			here.merge({"x": warps[here["warp"]]["x"], "z": warps[here["warp"]]["z"]}, true)
	row["place"] = {"map": here["map"], "x": here["x"], "z": here["z"], "y": _height(here), "facing": here["way"]}


func _location(at: int) -> Dictionary:
	return {"map": block.bytes.decode_s32(at), "warp": block.bytes.decode_s32(at + 4), "x": block.bytes.decode_s32(at + 8), "z": block.bytes.decode_s32(at + 12), "way": block.bytes.decode_s32(at + 16)}


func _put_location(at: int, place: Dictionary) -> void:
	var values: Array = ["map", "warp", "x", "z", "way"].map(func(key: String) -> int: return int(place.get(key, 0)))
	for index: int in values.size():
		block.bytes.encode_s32(at + index * 4, values[index])


func _height(here: Dictionary) -> int: ## The player's own object keeps it, in half squares.
	for index: int in OBJECTS:
		var at: int = int(entries["objects"]) + index * OBJECT
		if block.peek(at, 4) & 1 and block.peek(at + 8, 1) == PLAYER_ID and block.peek(at + 0x26, 2) == here["x"] and block.peek(at + 0x2A, 2) == here["z"]:
			return block.bytes.decode_s16(at + 0x28)
	return 0


func _club(on: bool = false) -> bool: ## Whether `FLAG_COMMUNICATION_CLUB_ACCESSIBLE` was set, which it is afterwards when [param on].
	var at: int = int(entries["vars"]) + int(VARS[family]) * 2 + (Gen4FieldFlags.CLUB >> 3)
	var was: bool = block.bytes[at] >> (Gen4FieldFlags.CLUB & 7) & 1 != 0
	if on:
		block.bytes[at] |= 1 << (Gen4FieldFlags.CLUB & 7)
	return was


func _clear_club(row: Dictionary) -> void:
	var bits: PackedByteArray = Marshalls.base64_to_raw(row["flags"])
	bits[Gen4FieldFlags.CLUB >> 3] &= ~(1 << (Gen4FieldFlags.CLUB & 7))
	row["flags"] = Marshalls.raw_to_base64(bits)


func _warps(map: int) -> Array[Dictionary]:
	var header: Dictionary = data.world_map_header(0, map)
	return Gen4Events.parse(data.gen4_files().member(&"zone_event", int(header.get("events", 0)))).warps


## CONTINUE brings back the people saved with the map, so they are kept only for the very game they were saved
## with. Any other enters its map afresh, as `FieldTask_LoadSavedGameMap` does at the `special` place under the
## flag of the Communication Club, unless [method Gen4SramPeople.matter]. On a map that is left for that place, the
## player stands in the way out instead and `entrance` holds it, for `FieldMapChange_SetNewLocation` to put back.
func _stand(place: Dictionary, places: Dictionary, field: Dictionary) -> void:
	var at: int = entries["place"]
	var here: Dictionary = {"map": int(place["map"]), "warp": Gen4FieldPlaces.NO_WARP, "x": int(place.get("x", 0)), "z": int(place.get("z", 0)), "way": int(place.get("facing", 0))}
	var was: Dictionary = _location(at + HERE)
	if not _stirred and [was["map"], was["x"], was["z"]] == [here["map"], here["x"], here["z"]]:
		return
	if Gen4FieldFeatures.is_distorted(family, here["map"]):
		here.merge({"map": Gen4FieldFeatures.DISTORTION[0], "x": WAY_DOWN.x, "z": WAY_DOWN.y, "way": Gen4Object.Way.SOUTH}, true)
	elif not _club() and Gen4SramPeople.matter(field):
		block.put(at + SONG_AT, 2, 0)
		block.fields(field, SKY, at)
		Gen4SramPeople.new(block, entries["objects"]).write(place, field["people"])
		_put_location(at + HERE, here)
		return
	_put_location(at + HERE, here)
	if _club(true) and places.has("special"): # A challenge that rests has said where it goes on.
		return
	var warps: Array[Dictionary] = _warps(here["map"])
	for index: int in warps.size():
		if int(warps[index]["warp"]) == Gen4FieldPlaces.DYNAMIC:
			here["warp"] = index
			_put_location(at + int(PLACES["entrance"]), places.get("special", was))
			break
	_put_location(at + int(PLACES["special"]), here)
