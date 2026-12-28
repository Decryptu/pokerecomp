extends RefCounted

## Generation 4's records, maps, scripts, pictures, sounds and texts. The record digests were taken from caches
## that agree with every field of pret's data files; the sweeps follow each reference from one table to another.

const RECORDS: Array[String] = ["species", "moves", "items", "abilities", "matchups", "trainers", "world_maps"]
const DIGESTS: Dictionary = { ## By game and table.
	&"diamond": {
		"species": "e5a0ebb649100c8511aec8c8984d2ccbd88edb6d",
		"moves": "a780e55bb79c9ab16fb03425a4b3b19521dbebc8",
		"items": "d4a564331208164d7c88cb67a44cbc7feeeda32f",
		"abilities": "d6ab5a1c4f1711ec9ebcdc3d887739c8e68a5943",
		"matchups": "5b6af835d192aed208e1a0b6a71f27661ca68029",
		"trainers": "6fe68e2fa76ef29a7133c47265d3e16ce4ecf4b6",
		"world_maps": "80f12bad65e5a5d9e7d26a6e38d2c46b54e900a4",
		"texts": "eac0fce52ddfa3a1d28040811cef111155976743",
	},
	&"pearl": {
		"species": "19af98344b13e7a56d35c4e242ef04dfb7774f52",
		"moves": "a780e55bb79c9ab16fb03425a4b3b19521dbebc8",
		"items": "d4a564331208164d7c88cb67a44cbc7feeeda32f",
		"abilities": "d6ab5a1c4f1711ec9ebcdc3d887739c8e68a5943",
		"matchups": "5b6af835d192aed208e1a0b6a71f27661ca68029",
		"trainers": "6fe68e2fa76ef29a7133c47265d3e16ce4ecf4b6",
		"world_maps": "876301a51c6fd18eede0848da22cc145be896214",
		"texts": "eac0fce52ddfa3a1d28040811cef111155976743",
	},
	&"platinum": {
		"species": "ede03af29535d232ea4789c347b3fa2ef4f90f93",
		"moves": "bdedf7085304083a1976022ff493cafc9bf0f4ca",
		"items": "cbeba078cb10e48ddb55130d7df17dc0edfd8d94",
		"abilities": "d6ab5a1c4f1711ec9ebcdc3d887739c8e68a5943",
		"matchups": "5b6af835d192aed208e1a0b6a71f27661ca68029",
		"trainers": "356f3795d2902bf5462f7324b395bbbe01f131b0",
		"world_maps": "eb08677a55fab1c730d1fe0c9d4afcde972b934d",
		"texts": "2f97027a2fedfc0eb8b4a13a1faa87fcb970b8d1",
	},
	&"heartgold": {
		"species": "a2c9adaccc613f42d20e9072f54670cf78abd6fa",
		"moves": "e619e16e00aeba0f74c73520595203593c859c43",
		"items": "3e27032df5dba9c0be49c5e46cdd48da5a8bf6e8",
		"abilities": "3ad6273119d36317f36949fcd3649f66092f9a0f",
		"matchups": "5b6af835d192aed208e1a0b6a71f27661ca68029",
		"trainers": "05e9b8980af381c16b91c21eecd01c5e511d1c9e",
		"world_maps": "54f1c0d233df3a703f5a6df1d151c2746267af10",
		"texts": "0eee5d4029a0c7e2ee498082d14c5f3f5d1efcd1",
	},
	&"soulsilver": {
		"species": "812445d4d74028f7cb11b382cc70534443820dcd",
		"moves": "e619e16e00aeba0f74c73520595203593c859c43",
		"items": "3e27032df5dba9c0be49c5e46cdd48da5a8bf6e8",
		"abilities": "3ad6273119d36317f36949fcd3649f66092f9a0f",
		"matchups": "5b6af835d192aed208e1a0b6a71f27661ca68029",
		"trainers": "05e9b8980af381c16b91c21eecd01c5e511d1c9e",
		"world_maps": "54f1c0d233df3a703f5a6df1d151c2746267af10",
		"texts": "0eee5d4029a0c7e2ee498082d14c5f3f5d1efcd1",
	},
}
const HOMES: Dictionary = {&"diamond": 411, &"platinum": 411, &"heartgold": 60} ## The town a new game starts in, whose first door is walked through.
const WALK_FRAMES: int = 200
const RESTS: int = 40 ## Frames before the first step.
const GENDERS: Dictionary = {0: [0], 254: [1], 255: [0]} ## By a ratio that leaves no choice.
const STOPS: Array[String] = ["end", "return", "return_common_script", "go_to"]

var _r: RefCounted
var _files: Gen4Files
var _decoder: Gen4Script
var _own: String = "gen4_" ## What begins the names of the digests,
var _digests: Dictionary = DIGESTS


func run(r: RefCounted) -> void:
	_r = r
	r.each_game_of(RomRegistry.GEN4, _one_game)


func _one_game() -> void:
	_files = _r.data.gen4_files()
	_decoder = Gen4Script.of(Gen4Layout.family(_r.data.id))
	_records()
	_texts()
	_maps()
	_scripts()
	_pictures()
	_sounds()
	_door_walk()


func _records() -> void:
	var directory: String = RomCache.directory_for(_r.data.id, RomRegistry.sha1_for(_r.data.id))
	for index: int in RECORDS.size():
		var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [directory, RECORDS[index]]))
		if not _r.check(rows != null, "%s.json is missing." % RECORDS[index]):
			continue
		var lines := PackedStringArray()
		for row: Variant in rows if rows is Array else (rows as Dictionary).values():
			lines.append(_told(row))
		_agree(RECORDS[index], lines)


func _agree(table: String, lines: PackedStringArray) -> void:
	_r.digest_matches(_own + table, lines, _digests.get(_r.data.id, {}).get(table, ""))


static func _told(value: Variant) -> String: ## The same words whatever way the engine writes a number.
	match typeof(value):
		TYPE_FLOAT, TYPE_INT: return str(int(value))
		TYPE_ARRAY: return "[%s]" % ",".join(PackedStringArray((value as Array).map(_told)))
		TYPE_DICTIONARY: return "{%s}" % ",".join(PackedStringArray((value as Dictionary).keys().map(func(key: Variant) -> String: return "%s:%s" % [key, _told(value[key])])))
	return str(value)


func _texts() -> void:
	var lines := PackedStringArray()
	for bank: int in _banks():
		lines.append("|".join(_r.data.gen4_text(bank)).sha1_text())
	_agree("texts", lines)


func _banks() -> Array:
	return range(_files.count(&"msg"))


func _maps() -> void:
	var data: GameData = _r.data
	var count: Dictionary = {"objects": 0, "warps": 0, "triggers": 0, "slots": 0}
	var archive := NdsSoundArchive.new(_files.member)
	var doors: Dictionary = {}
	for map: int in data.map_count():
		doors[map] = _events(map)
	for map: int in data.map_count():
		var header: Dictionary = data.world_map_header(0, map)
		for part: Array in [["matrix", &"map_matrix"], ["scripts", &"scr_seq"], ["init_scripts", &"scr_seq"], ["messages", &"msg"], ["events", &"zone_event"]]:
			_r.check(int(header[part[0]]) < _files.count(part[1]), "map %d has no %s %d." % [map, part[0], header[part[0]]])
		for song: String in ["day_music", "night_music"]:
			_r.check(int(header[song]) == 0 or archive.has_sequence(int(header[song])), "map %d has no %s %d." % [map, song, header[song]])
		var events: Gen4Events = doors[map]
		for object: Dictionary in events.objects:
			_follow(map, header, int(object["script"]), "object %d" % object["id"])
		for trigger: Dictionary in events.triggers:
			_follow(map, header, int(trigger["script"]), "a trigger")
		for warp: Dictionary in events.warps:
			if int(warp["warp"]) != Gen4FieldPlaces.DYNAMIC:
				_r.check(doors.has(int(warp["map"])) and int(warp["warp"]) < (doors[int(warp["map"])] as Gen4Events).warps.size(), "map %d leads to warp %d of %d." % [map, warp["warp"], warp["map"]])
		count["objects"] += events.objects.size()
		count["warps"] += events.warps.size()
		count["triggers"] += events.triggers.size()
		count["slots"] += _wild(map)
	_r.note("%d maps, %d objects, %d warps, %d triggers, %d wild slots" % [data.map_count(), count["objects"], count["warps"], count["triggers"], count["slots"]])


func _events(map: int) -> Gen4Events:
	var header: Dictionary = _r.data.world_map_header(0, map)
	return Gen4Events.parse(_files.member(&"zone_event", int(header["events"])), _files.member(&"scr_seq", int(header["init_scripts"])))


func _follow(map: int, header: Dictionary, script: int, whose: String) -> void:
	if script == 0 or script == 0xFFFF:
		return
	var place: PackedInt32Array = _decoder.located(script, header)
	_r.check(place[2] < Gen4Script.entries(_files.member(&"scr_seq", place[0])).size(), "map %d: %s wants script %d." % [map, whose, script])


func _wild(map: int) -> int:
	var slots: int = 0
	for method: StringName in Gen2ContentOverlay.ENCOUNTER_METHODS:
		for slot: Dictionary in Gen4EncounterTables.row(_r.data, method, map).get("slots", []):
			slots += 1
			_r.check(slot["species"] <= Gen4Records.LAST_SPECIES and slot["min_level"] >= 1 and slot["min_level"] <= slot["max_level"] and slot["max_level"] <= 100,
				"map %d, %s: species %d at %d to %d." % [map, method, slot["species"], slot["min_level"], slot["max_level"]])
	return slots


func _scripts() -> void: ## Every command that can be reached has a name and all its operands.
	var commands: int = 0
	var members: Dictionary = {}
	for shared: Array in Gen4Script.RANGES[_decoder.family]:
		members[int(shared[1])] = true
	for map: int in _r.data.map_count():
		members[int(_r.data.world_map_header(0, map)["scripts"])] = true
	for member: int in members:
		var bytes: PackedByteArray = _files.member(&"scr_seq", member)
		var pending: Array = Array(Gen4Script.entries(bytes))
		var seen: Dictionary = {}
		var values := PackedInt32Array()
		while not pending.is_empty():
			var at: int = pending.pop_back()
			while not seen.has(at):
				seen[at] = true
				var opcode: int = bytes.decode_u16(at) if at >= 0 and at + 2 <= bytes.size() else _decoder.names.size()
				var next: int = _decoder.operands(bytes, at + 2, opcode, values) if opcode < _decoder.names.size() else -1
				if not _r.check(next >= 0, "script member %d has no command at %d." % [member, at]):
					break
				commands += 1
				var name: String = _decoder.names[opcode]
				var kinds: String = _decoder.kinds(opcode, values[0] if not values.is_empty() else 0)
				if name != "apply_movement" and kinds.contains("o"):
					pending.append(values[kinds.find("o")])
				if name in STOPS:
					break
				at = next
	_r.note("%d script commands" % commands)


func _pictures() -> void:
	for species: int in range(1, Gen4Records.LAST_SPECIES + 1):
		var ratio: int = int(_r.data.species(species)["gender_ratio"])
		for gender: int in GENDERS.get(ratio, [0, 1]):
			for face: int in [Gen4Pics.Face.FRONT, Gen4Pics.Face.BACK]:
				for shiny: bool in [false, true]:
					var where: Array = Gen4Pics.members(_r.data, species, gender, face, shiny)
					_r.check(_files.member(where[0], where[1]).size() > 0 and _files.member(where[0], where[2]).size() > 0, "species %d has no picture %s." % [species, where])
		_r.check(Gen4Pics.icon_number(species) < _files.count(&"poke_icon"), "species %d has no icon." % species)


func _sounds() -> void:
	var archive := NdsSoundArchive.new(_files.member)
	var count: int = 0
	for id: int in archive.sequence_count():
		if archive.has_sequence(id):
			count += 1
			_r.check(archive.sequence(id).size() > 0 and archive.bank(id) != null, "sequence %d is empty." % id)
	_r.note("%d sequences" % count)


func _door_walk() -> void: ## Up into the first door of the first town, and out on the mat with the controls returned.
	var home: int = HOMES[Gen4Layout.family(_r.data.id)]
	var door: Dictionary = _events(home).warps[0]
	var state := Gen4State.new(_r.data.id)
	state.place = Gen4FieldPlaces.place(home, Gen4FieldPlaces.NO_WARP, int(door["x"]), int(door["z"]) + 1, Gen4Object.Way.NORTH)
	var game := Gen4Game.new(_r.data, state)
	game.enter_field()
	var pad := Gen4Pad.new()
	for frame: int in WALK_FRAMES:
		var held: Array[int] = []
		var pressed: Array[int] = []
		if frame >= RESTS and frame < RESTS + 20:
			held.append(PokeButton.UP)
		if frame == RESTS:
			pressed.append(PokeButton.UP)
		game.step(pad.step(held, pressed, Gen4Pad.NO_TOUCH))
	var field: Gen4Field = (game.page() as Gen4FieldPage).field
	_r.check(field.map == int(door["map"]), "The door walk ended on map %d, not %d." % [field.map, door["map"]])
	_r.check(field.idle(), "The door walk kept the controls.")
	game.close()
