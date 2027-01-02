class_name Gen3SramWorld
extends RefCounted # A cartridge save's three blocks against [Gen3SaveState]'s row, either way: the trainer, what they carry, their Pokémon and the field they stand in. [Gen3SramRecords] has the rest.

const EPOCH: int = 946684800 # 2000-01-01, which the cartridge's clock counts as day 1.
const PLACES: Dictionary = { # Offsets in `SaveBlock1` where the three layouts part; a missing name is something the game has not.
	&"ruby": {"party": 0x234, "money": 0x490, "pc": 0x498, "bag": [0x560, 0x600, 0x640, 0x740, 0x5B0], "pokeblocks": 0x7F8, "seen": [0x938, 0x3A8C], "blender": 0x96C, "rematches": 0x978, "objects": 0x9E0,
		"templates": 0xC20, "flags": [0x1220, 288], "vars": 0x1340, "stats": [0x1540, 50], "trees": 0x1608, "base": 0x1A08, "room": 0x2688, "decor": 0x26A0, "phrases": 0x2B1C, "mail": 0x2B4C,
		"trendy": 0x2D8C, "trends": 0x2DD4, "winners": 0x2DFC, "daycare": 0x2F9C, "roamer": 0x3144},
	&"firered": {"party": 0x34, "money": 0x290, "pc": 0x298, "bag": [0x310, 0x3B8, 0x430, 0x464, 0x54C], "seen": [0x5F8, 0x3A18], "rematches": 0x638, "objects": 0x6A0, "templates": 0x8E0,
		"flags": [0xEE0, 288], "vars": 0x1000, "stats": [0x1200, 64], "quest_log": [0x1300, 0x2CA0], "phrases": 0x2CA0, "mail": 0x2CD0, "trendy": 0x2F10, "daycare": 0x2F80, "roamer": 0x30D0,
		"rival": 0x3A4C, "fame": 0x3A54, "route5": 0x3C98, "races": 0x3D34},
	&"emerald": {"party": 0x234, "money": 0x490, "pc": 0x498, "bag": [0x560, 0x650, 0x690, 0x790, 0x5D8], "pokeblocks": 0x848, "seen": [0x988, 0x3B24], "blender": 0x9BC, "rematches": 0x9C8, "objects": 0xA30,
		"templates": 0xC70, "flags": [0x1270, 300], "vars": 0x139C, "stats": [0x159C, 64], "trees": 0x169C, "base": 0x1A9C, "room": 0x271C, "decor": 0x2734, "phrases": 0x2BB0, "mail": 0x2BE0,
		"trendy": 0x2E20, "trends": 0x2E68, "winners": 0x2E90, "daycare": 0x3030, "roamer": 0x31DC, "races": 0x3D64, "hill_times": 0x3718, "walda": 0x3D70},
}
const KEYS: Dictionary = {&"firered": 0xF20, &"emerald": 0xAC} # `encryptionKey` in `SaveBlock2`; Ruby hides nothing.
const DEX: int = 0x18
const DEX_COUNT: int = 386
const DEX_OWNED: int = 0x28
const DEX_SEEN: int = 0x5C
const NATIONAL_MAGIC: Dictionary = {&"ruby": [0x1A, 0xDA], &"firered": [0x1B, 0xB9], &"emerald": [0x1A, 0xDA]} # `nationalMagic`, beside the flag and the var that say it too.
const VARS: int = 256
const TIME_OFFSET: int = 0x98 # `localTimeOffset`, then `lastBerryTreeUpdate`.
const BERRY_TIME: int = 0xA0
const CONTINUE_ELSEWHERE: int = 1 # `CONTINUE_GAME_WARP`.
const WARP_BYTES: int = 8
const PLACES_OF_WARPS: Dictionary = {"location": 0x4, "dynamic": 0x14, "escape": 0x24}
const VIEW: Dictionary = {&"ruby": 0x34, &"firered": 0x898, &"emerald": 0x34} # `mapView`, FireRed's in `SaveBlock2`.
const VIEW_CELLS: int = Gen3FieldCamera.VIEW_WIDTH * Gen3FieldCamera.VIEW_HEIGHT
const OBJECTS: int = 16
const OBJECT_BYTES: int = 36
const NOTHING: int = 0xFF
const TEMPLATES: int = 64
const TEMPLATE_BYTES: int = 24
const ROM: int = 0x08000000
const MON_BYTES: int = Gen3SramMons.PARTY_BYTES
const LETTERS: int = 6 # The party's slots in `mail`, before the PC's.
const BOX_NAMES: int = 0x8344
const BOX_NAME_BYTES: int = Gen3Storage.NAME_LENGTH + 1
const BOX_PAPERS: int = 0x83C2
const BOARDER: Vector3i = Vector3i(0x8C, 0x50, 0x88) # `struct DaycareMon`: its size, then where its letter and its steps are.
const RUBY_BOARDER: Vector3i = Vector3i(0x50, 0xA0, 0x110)

var hall: PackedByteArray
var _data: GameData
var _image: Gen3SramImage
var _engine: StringName
var _at: Dictionary
var _first: Gen3SramBlock # `gSaveBlock2`.
var _second: Gen3SramBlock # `gSaveBlock1`.
var _boxes: Gen3SramBlock
var _writing: bool
var _refusal: String = ""


func _init(data: GameData, image: Gen3SramImage, writing: bool) -> void:
	_data = data
	_image = image
	_writing = writing
	_engine = Gen3FieldInput.ENGINES[data.id]
	_at = PLACES[_engine]
	var key: int = image.blocks[0].decode_u32(KEYS[_engine]) if KEYS.has(_engine) else 0
	_first = Gen3SramBlock.new(data, image.blocks[0], writing, key)
	_second = Gen3SramBlock.new(data, image.blocks[1], writing, key)
	_boxes = Gen3SramBlock.new(data, image.blocks[2], writing)


func run(row: Dictionary) -> String: # What stands in the way, or nothing.
	var events: Dictionary = row["events"]
	_trainer(events)
	_clock(events)
	_dex(events)
	_items(events)
	_switches(events)
	_party(events)
	_storage(events)
	if _at.has("trees"):
		_trees(events)
	var records := Gen3SramRecords.new(_data, _engine, _at, _first, _second)
	records.run(events)
	hall = records.hall(events, _image.hall_of_fame())
	_daycare(events)
	_field(row["field"], events)
	if _writing:
		if _at.has("quest_log"):
			for at: int in range(_at["quest_log"][0], _at["quest_log"][1]):
				_second.bytes[at] = 0 # `gSaveBlock1Ptr->questLog` would tell another game's last hours.
		_image.blocks = [_first.bytes, _second.bytes, _boxes.bytes]
	return _refusal


func _trainer(events: Dictionary) -> void:
	_first.text(events, "player_name", 0, 8)
	_first.number(events, "gender", 8)
	_first.number(events, "trainer_id", 0xA, 4)
	var time: Dictionary = events.get_or_add("play_time", {})
	_first.number(time, "hours", 0xE, 2)
	_first.number(time, "minutes", 0x10)
	_first.number(time, "seconds", 0x11)
	_first.number(time, "frames", 0x12)
	var options: Dictionary = events.get("options", {}).duplicate()
	options["still"] = not bool(options.get("scene", true))
	_first.number(options, "button_mode", 0x13)
	_first.bits(options, "text_speed", 0x14, 0, 3, 2)
	_first.bits(options, "frame", 0x14, 3, 5, 2)
	_first.switch(options, "stereo", 0x14, 8, 2)
	_first.bits(options, "style", 0x14, 9, 1, 2)
	_first.switch(options, "still", 0x14, 10, 2)
	options["scene"] = not options["still"]
	options.erase("still")
	events["options"] = options
	if _at.has("rival"):
		_second.text(events, "rival_name", _at["rival"], 8)


func _clock(events: Dictionary) -> void:
	if _engine == &"firered":
		return
	var zero: int = EPOCH - Gen3Clock.DAY
	if _writing:
		_put_time(TIME_OFFSET, int(events["clock_offset"]) - zero if int(events["clock_offset"]) != 0 else 0)
		_put_time(BERRY_TIME, int(events["berry_minute"]) * 60)
	else:
		events["clock_offset"] = zero + _time(TIME_OFFSET)
		events["berry_minute"] = floori(_time(BERRY_TIME) / 60.0)


func _time(at: int) -> int: # `struct Time` in seconds; every part has a sign.
	var bytes: PackedByteArray = _first.bytes
	return bytes.decode_s16(at) * Gen3Clock.DAY + bytes.decode_s8(at + 2) * 3600 + bytes.decode_s8(at + 3) * 60 + bytes.decode_s8(at + 4)


func _put_time(at: int, seconds: int) -> void:
	var rest: int = posmod(seconds, Gen3Clock.DAY)
	_first.bytes.encode_s16(at, clampi((seconds - rest) / Gen3Clock.DAY, -0x8000, 0x7FFF))
	for part: int in 3:
		_first.bytes[at + 2 + part] = [rest / 3600, rest % 3600 / 60, rest % 60][part]


func _dex(events: Dictionary) -> void:
	var view: Dictionary = events.get_or_add("dex_view", {})
	_first.number(view, "order", DEX)
	_first.switch(view, "national", DEX + 1, 0)
	for look: int in 2:
		_first.number(view, Gen3EventData.DEX_LOOKS.values()[look], DEX + 4 + look * 4, 4)
	_first.flags(events.get_or_add("dex_caught", {}), DEX_OWNED, 1, DEX_COUNT)
	_first.flags(events.get_or_add("dex_seen", {}), DEX_SEEN, 1, DEX_COUNT)
	if not _writing:
		return
	for copy: int in _at["seen"]: # `GetSetPokedexFlag` doubts a Pokémon the copies disagree about.
		_second.flags(events["dex_seen"], copy, 1, DEX_COUNT)
	var magic: Array = NATIONAL_MAGIC[_engine]
	_first.bytes[magic[0]] = magic[1] if int(Gen3Dex.NATIONAL_FLAGS[_engine]) in (events["flags"] as Array) else 0


func _items(events: Dictionary) -> void:
	var bag: Dictionary = events.get_or_add("bag", {})
	_second.number(bag, "money", _at["money"], 4, _second.key)
	_second.number(bag, "coins", int(_at["money"]) + 4, 2, _second.key & 0xFFFF)
	_second.number(events, "registered_item", int(_at["money"]) + 6, 2)
	var pockets: Array = bag.get_or_add("pockets", [])
	var sizes: Array = Gen3Bag.POCKET_SLOTS[_data.id]
	for pocket: int in sizes.size():
		if not _writing:
			pockets.append([])
		_stacks(pockets[pocket], _at["bag"][pocket], sizes[pocket], _second.key & 0xFFFF)
	_stacks(bag.get_or_add("pc", []), _at["pc"], Gen3Bag.PC_SLOTS[_data.id], 0)


func _stacks(slots: Array, at: int, count: int, mask: int) -> void:
	for slot: int in count:
		var place: int = at + slot * 4
		if _writing:
			var stack: Array = slots[slot] if slot < slots.size() else [0, 0]
			_second.put(place, 2, stack[0])
			_second.put(place + 2, 2, int(stack[1]) ^ mask)
		else:
			var item: int = _second.peek(place, 2)
			slots.append([item, _second.peek(place + 2, 2) ^ mask if item != 0 else 0])


func _switches(events: Dictionary) -> void: # Flags, vars and `gameStats`.
	var flags: Dictionary = {}
	for id: int in events.get("flags", []):
		flags[id] = true
	_second.flags(flags, _at["flags"][0], 0, int(_at["flags"][1]) * 8)
	var vars: Dictionary = events.get_or_add("vars", {})
	var stats: Dictionary = events.get_or_add("stats", {})
	if _writing:
		for index: int in VARS:
			_second.put(int(_at["vars"]) + index * 2, 2, int(vars.get(Gen3EventData.VARS_START + index, 0)))
		for index: int in _at["stats"][1]:
			_second.put(int(_at["stats"][0]) + index * 4, 4, int(stats.get(index, 0)) ^ _second.key)
		return
	events["flags"] = flags.keys()
	for index: int in VARS:
		var value: int = _second.peek(int(_at["vars"]) + index * 2, 2)
		if value != 0:
			vars[Gen3EventData.VARS_START + index] = value
	for index: int in _at["stats"][1]:
		var count: int = _second.peek(int(_at["stats"][0]) + index * 4, 4) ^ _second.key
		if count != 0:
			stats[index] = count


func _party(events: Dictionary) -> void:
	var party: Array = events.get_or_add("party", [])
	var at: int = int(_at["party"]) + 4
	for slot: int in Gen3Mon.PARTY_SIZE:
		var letter: int = int(_at["mail"]) + slot * Gen3SramMons.MAIL_BYTES
		if _writing:
			var mon: Dictionary = party[slot] if slot < party.size() else {}
			Gen3SramMons.write_party(_data, _second.bytes, at + slot * MON_BYTES, mon, slot if mon.has("mail") else Gen3SramMons.NO_MAIL)
			Gen3SramMons.letter(_second, mon.get("mail", _no_letter()), letter)
		elif slot < mini(_second.peek(_at["party"], 1), Gen3Mon.PARTY_SIZE):
			var mon: Dictionary = _checked(Gen3SramMons.read_party(_data, _second.bytes, at + slot * MON_BYTES))
			var mail: int = _second.bytes[at + slot * MON_BYTES + 0x55]
			if mail < LETTERS and not mon.is_empty() and Gen3PartyView.is_mail(int(mon["item"])):
				mon["mail"] = {}
				Gen3SramMons.letter(_second, mon["mail"], int(_at["mail"]) + mail * Gen3SramMons.MAIL_BYTES)
			if not mon.is_empty():
				party.append(mon)
	if _writing:
		_second.bytes[_at["party"]] = party.size()
	var mailbox: Array = events.get_or_add("mailbox", [])
	for slot: int in Gen3Mailbox.SLOTS:
		var row: Dictionary = mailbox[slot] if slot < mailbox.size() else (_no_letter() if _writing else {})
		Gen3SramMons.letter(_second, row, int(_at["mail"]) + (LETTERS + slot) * Gen3SramMons.MAIL_BYTES)
		if not _writing and int(row["item"]) != 0:
			mailbox.append(row)


static func _no_letter() -> Dictionary: # `ClearMailStruct`.
	return Gen3Mailbox.letter(0, "", 0, 1)


func _checked(mon: Dictionary) -> Dictionary: # A Pokémon that can be kept, or what the whole import fails on.
	if mon.has("refusal"):
		_refusal = mon["refusal"]
		return {}
	return mon


func _storage(events: Dictionary) -> void:
	var storage: Dictionary = events.get("storage", Gen3Storage.new().to_row())
	events["storage"] = storage
	_boxes.number(storage, "current", 0)
	for box: int in Gen3Storage.BOXES:
		var heading: Dictionary = {"name": storage["names"][box], "paper": storage["wallpapers"][box]}
		_boxes.text(heading, "name", BOX_NAMES + box * BOX_NAME_BYTES, BOX_NAME_BYTES)
		_boxes.number(heading, "paper", BOX_PAPERS + box)
		storage["names"][box] = heading["name"]
		storage["wallpapers"][box] = heading["paper"]
		for slot: int in Gen3Storage.SLOTS:
			var at: int = 4 + (box * Gen3Storage.SLOTS + slot) * Gen3SramMons.BOX_BYTES
			if _writing:
				Gen3SramMons.write_box(_data, _boxes.bytes, at, storage["boxes"][box][slot])
			else:
				storage["boxes"][box][slot] = _checked(Gen3SramMons.read_box(_data, _boxes.bytes, at))


func _trees(events: Dictionary) -> void: # Eight bytes each here, of which the last two pad.
	var records := PackedByteArray()
	if _writing:
		records = Marshalls.base64_to_raw(String(events.get("berries", "")))
	records.resize(Gen3BerryTrees.COUNT * Gen3BerryTrees.RECORD_SIZE)
	for index: int in records.size():
		var at: int = int(_at["trees"]) + index / Gen3BerryTrees.RECORD_SIZE * 8 + index % Gen3BerryTrees.RECORD_SIZE
		if _writing:
			_second.bytes[at] = records[index]
		else:
			records[index] = _second.bytes[at]
	events["berries"] = Marshalls.raw_to_base64(records)


func _daycare(events: Dictionary) -> void:
	var at: int = _at["daycare"]
	var ruby: bool = _engine == &"ruby"
	var row: Dictionary = events.get("daycare", Gen3Daycare.empty())
	events["daycare"] = row
	for slot: int in Gen3Daycare.SLOTS:
		if ruby:
			row["mons"][slot] = _boarder(row["mons"][slot], at + slot * RUBY_BOARDER.x, at + RUBY_BOARDER.y + slot * 0x38, at + RUBY_BOARDER.z + slot * 4)
		else:
			row["mons"][slot] = _boarder(row["mons"][slot], at + slot * BOARDER.x, at + slot * BOARDER.x + BOARDER.y, at + slot * BOARDER.x + BOARDER.z)
	_second.number(row, "personality", at + 0x118, 2 if ruby else 4)
	_second.number(row, "step_counter", at + (0x11A if ruby else 0x11C))
	if _at.has("route5"):
		var lone: int = _at["route5"]
		row["route5"] = _boarder(row.get("route5", {}), lone, lone + BOARDER.y, lone + BOARDER.z)


func _boarder(row: Dictionary, at: int, mail: int, steps: int) -> Dictionary:
	if not _writing:
		var mon: Dictionary = _checked(Gen3SramMons.read_box(_data, _second.bytes, at))
		if mon.is_empty():
			return {}
		if Gen3PartyView.is_mail(int(mon["item"])):
			mon["mail"] = {}
			Gen3SramMons.letter(_second, mon["mail"], mail)
		return {"mon": mon, "steps": _second.peek(steps, 4)}
	var kept: Dictionary = row.get("mon", {})
	Gen3SramMons.write_box(_data, _second.bytes, at, kept)
	Gen3SramMons.letter(_second, kept.get("mail", _no_letter()), mail)
	if kept.has("mail"):
		_second.text(kept, "ot_name", mail + Gen3SramMons.MAIL_BYTES, 8)
		_second.text(kept, "nickname", mail + Gen3SramMons.MAIL_BYTES + 8, 11)
	_second.put(steps, 4, int(row.get("steps", 0)))
	return row


func _field(field: Dictionary, events: Dictionary) -> void:
	_second.number(events, "saved_music", 0x2C, 2)
	_second.number(events, "weather", 0x2E)
	_second.number(events, "weather_cycle_stage", 0x2F)
	_second.number(events, "flash_level", 0x30)
	_warp(events, "last_heal_location", 0x1C)
	_second.number(field, "layout", 0x32, 2)
	if not _writing and _first.peek(9, 1) & CONTINUE_ELSEWHERE != 0 or _writing and not (events.get("continue_warp", {}) as Dictionary).is_empty():
		_warp(events, "continue_warp", 0xC)
	if _writing:
		_first.bytes[9] = _first.bytes[9] & ~CONTINUE_ELSEWHERE | int(not (events.get("continue_warp", {}) as Dictionary).is_empty())
	var warps: Dictionary = field.get_or_add("warps", {})
	for name: String in PLACES_OF_WARPS:
		_warp(warps, name, PLACES_OF_WARPS[name])
	if _writing:
		for name: String in ["map", "at"]:
			for index: int in 2:
				_second.put(4 + index if name == "map" else index * 2, 1 if name == "map" else 2, int(field[name][index]))
	else:
		warps["last"] = (warps["location"] as Dictionary).duplicate()
		field["map"] = [_second.bytes[4], _second.bytes[5]]
		field["at"] = [_second.bytes.decode_s16(0), _second.bytes.decode_s16(2)]
	_view(field)
	_objects(field, events)
	_templates(field)


func _warp(row: Dictionary, name: String, at: int) -> void: # `struct WarpData`; zeros are no place.
	var bytes: PackedByteArray = _second.bytes
	var warp: Dictionary = row.get(name, {})
	if not _writing:
		row[name] = {} if bytes.slice(at, at + WARP_BYTES).count(0) == WARP_BYTES else {
			"group": bytes.decode_s8(at), "number": bytes.decode_s8(at + 1), "warp_id": bytes.decode_s8(at + 2),
			"x": bytes.decode_s16(at + 4), "y": bytes.decode_s16(at + 6),
		}
		return
	for index: int in 3:
		bytes[at + index] = int(warp.get(["group", "number", "warp_id"][index], 0)) & 0xFF
	bytes.encode_s16(at + 4, int(warp.get("x", 0)))
	bytes.encode_s16(at + 6, int(warp.get("y", 0)))
	_second.bytes = bytes


func _view(field: Dictionary) -> void:
	var block: Gen3SramBlock = _first if _engine == &"firered" else _second
	if _writing and (field.get("view", []) as Array).size() != VIEW_CELLS:
		field = {"view": range(VIEW_CELLS).map(func(_cell: int) -> int: return 0)}
	block.numbers(field, "view", VIEW[_engine], VIEW_CELLS, 2)
	if not _writing and (field["view"] as Array).count(0) == VIEW_CELLS: # `SavedMapViewIsEmpty`.
		field["view"] = []


func _objects(field: Dictionary, events: Dictionary) -> void:
	var people: Array = field.get_or_add("people", [])
	if _writing:
		var shown: Array = [field["player"]] + people.slice(0, OBJECTS - 1)
		for slot: int in OBJECTS:
			_put_object(shown[slot] if slot < shown.size() else {}, slot)
		return
	for slot: int in OBJECTS:
		var at: int = int(_at["objects"]) + slot * OBJECT_BYTES
		var row: Dictionary = {}
		_object(row, at)
		if _second.bytes[at] & 1 == 0:
			continue
		if _second.bytes[at + 2] & 1 != 0:
			field["player"] = row
		else:
			people.append(row)
	if not field.has("player"):
		_refusal = "the player stands nowhere in the cartridge save"
		return
	field["flags"] = Gen3PlayerAvatar.flag_of_graphics(_data.id, int(events["gender"]), int(field["player"]["graphics_id"]))


func _put_object(row: Dictionary, slot: int) -> void:
	var at: int = int(_at["objects"]) + slot * OBJECT_BYTES
	for index: int in OBJECT_BYTES:
		_second.bytes[at + index] = 0
	_second.bytes[at + 0x1C] = NOTHING
	if row.is_empty():
		for index: int in 3:
			_second.bytes[at + 8 + index] = NOTHING # `ClearObjectEvent`.
		return
	_object(row, at)
	var graphics: Dictionary = _data.world_object_graphics(int(row["graphics_id"]))
	_second.bytes[at] = 1
	_second.bytes[at + 1] |= int(bool(graphics.get("inanimate", false))) << 4 | int(slot == 0) << 7
	_second.bytes[at + 2] |= int(slot == 0)
	_cell(row, "current", at + 0x14)


func _object(row: Dictionary, at: int) -> void: # `struct ObjectEvent`.
	_second.switch(row, "facing_locked", at + 1, 1)
	_second.switch(row, "invisible", at + 1, 5)
	_second.switch(row, "disable_jump_landing_effect", at + 3, 1)
	_second.switch(row, "fixed_priority", at + 3, 2)
	_second.switch(row, "hide_reflection", at + 3, 3)
	for index: int in 6:
		_second.number(row, ["graphics_id", "movement_type", "trainer_type", "local_id", "map_number", "map_group"][index], at + 5 + index)
	_second.bits(row, "current_elevation", at + 0xB, 0, 4, 1)
	_second.bits(row, "previous_elevation", at + 0xB, 4, 4, 1)
	_cell(row, "initial", at + 0xC)
	_cell(row, "current", at + 0x10)
	_second.bits(row, "facing", at + 0x18, 0, 4, 1)
	_second.bits(row, "direction", at + 0x18, 4, 4, 1)
	var span: Array = row.get_or_add("movement_range", [0, 0])
	var width: Dictionary = {"x": span[0], "y": span[1]}
	_second.bits(width, "x", at + 0x19, 0, 4, 1)
	_second.bits(width, "y", at + 0x19, 4, 4, 1)
	row["movement_range"] = [width["x"], width["y"]]
	_second.number(row, "trainer_range", at + 0x1D)


func _cell(row: Dictionary, name: String, at: int) -> void: # `struct Coords16`.
	if _writing:
		_second.put(at, 2, int(row[name][0]))
		_second.put(at + 2, 2, int(row[name][1]))
	else:
		row[name] = [_second.bytes.decode_s16(at), _second.bytes.decode_s16(at + 2)]


func _templates(field: Dictionary) -> void: # The map's own people as the save moved them; `LoadSaveblockObjEventScripts` takes their scripts from the cartridge.
	var rows: Array = field.get("templates", [])
	if not _writing:
		rows = (_data.world_map_events(int(field["map"][0]), int(field["map"][1])).get("objects", []) as Array).duplicate(true)
		field["templates"] = rows
	for slot: int in TEMPLATES:
		var at: int = int(_at["templates"]) + slot * TEMPLATE_BYTES
		if slot < rows.size():
			_template(rows[slot], at)
		elif _writing:
			for index: int in TEMPLATE_BYTES:
				_second.bytes[at + index] = 0


func _template(row: Dictionary, at: int) -> void: # `struct ObjectEventTemplate`.
	_second.number(row, "local_id", at)
	_second.number(row, "graphics_id", at + 1)
	_second.number(row, "kind", at + 2)
	_second.signed(row, "x", at + 4, 2)
	_second.signed(row, "y", at + 6, 2)
	_second.number(row, "elevation", at + 8)
	_second.number(row, "movement_type", at + 9)
	_second.bits(row, "movement_range_x", at + 0xA, 0, 4, 1)
	_second.bits(row, "movement_range_y", at + 0xA, 4, 4, 1)
	_second.number(row, "trainer_type", at + 0xC, 2)
	_second.number(row, "trainer_sight_or_berry_tree_id", at + 0xE, 2)
	_second.number(row, "flag", at + 0x14, 2)
	if _writing:
		_second.put(at + 0x10, 4, ROM + int(row["script_offset"]) if int(row["script_offset"]) != 0 else 0)
