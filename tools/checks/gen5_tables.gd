extends "res://tools/checks/gen4_tables.gd"

## The same of Generation 5. The digests were taken from caches whose battles, wild Pokémon, maps and screens were compared with the cartridges.

const UNOVA: Dictionary = { ## By game and table.
	&"black": {
		"species": "f3d37ec5e6808c54e639a52194d5d05479b92ffd",
		"moves": "a84ad8de73ef9758f37a1656cafd2246b46ea4ca",
		"items": "7c60ef9a91e217d6b8b80f382c90257f556f7e7e",
		"abilities": "60a8d5d0c2d8575cc85c53429a5c3ebf004ff7e5",
		"matchups": "d597260a75ff1750d0957e1bd17bbb508aa066cb",
		"trainers": "652fbcfdf42081f515b46fd95ec8662729346402",
		"world_maps": "52e5509c7e2cb26d113514245bd41d824430975e",
		"texts": "580daea2804152e2e7a5e7291c5e6c2c045b39dd",
	},
	&"white": {
		"species": "f3d37ec5e6808c54e639a52194d5d05479b92ffd",
		"moves": "a84ad8de73ef9758f37a1656cafd2246b46ea4ca",
		"items": "7c60ef9a91e217d6b8b80f382c90257f556f7e7e",
		"abilities": "60a8d5d0c2d8575cc85c53429a5c3ebf004ff7e5",
		"matchups": "d597260a75ff1750d0957e1bd17bbb508aa066cb",
		"trainers": "652fbcfdf42081f515b46fd95ec8662729346402",
		"world_maps": "52e5509c7e2cb26d113514245bd41d824430975e",
		"texts": "580daea2804152e2e7a5e7291c5e6c2c045b39dd",
	},
	&"black2": {
		"species": "55159050af926e430f977aa2b458d95a07d5d043",
		"moves": "5454ab551fc581f5ed5739307e7454674e1c5a01",
		"items": "28f6c86a7d258a73136568fed764ba65168d0048",
		"abilities": "60a8d5d0c2d8575cc85c53429a5c3ebf004ff7e5",
		"matchups": "d597260a75ff1750d0957e1bd17bbb508aa066cb",
		"trainers": "eca3c590bbd745a8918ad43d228b0cfd0aab3c1a",
		"world_maps": "7e554d8dc4e37eb994aff6ad39be05cf6dc388c2",
		"texts": "ce80a9bc82d961863aa9d014175e9a6b430b3bb6",
	},
	&"white2": {
		"species": "55159050af926e430f977aa2b458d95a07d5d043",
		"moves": "5454ab551fc581f5ed5739307e7454674e1c5a01",
		"items": "28f6c86a7d258a73136568fed764ba65168d0048",
		"abilities": "60a8d5d0c2d8575cc85c53429a5c3ebf004ff7e5",
		"matchups": "d597260a75ff1750d0957e1bd17bbb508aa066cb",
		"trainers": "eca3c590bbd745a8918ad43d228b0cfd0aab3c1a",
		"world_maps": "7e554d8dc4e37eb994aff6ad39be05cf6dc388c2",
		"texts": "ce80a9bc82d961863aa9d014175e9a6b430b3bb6",
	},
}
const DOORS: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(389, 1), Gen5Layout.SECOND: Vector2i(427, 5)} ## Of the first towns: zone and warp.
const ENDS: Array[String] = ["end", "return", "jump", "end_script"]
const LEADS: Array[String] = ["call", "jump", "jump_if", "call_if"] ## To other commands.
const MOST_FRAMES: int = 900


func run(r: RefCounted) -> void:
	_r = r
	_own = "gen5_"
	_digests = UNOVA
	r.each_game_of(RomRegistry.GEN5, _one_game)


func _one_game() -> void:
	_files = _r.data.gen4_files()
	_records()
	_texts()
	_maps()
	_scripts()
	_pictures()
	_sounds()
	_door_walk()


func _banks() -> Array:
	return super() + range(GameData.GEN5_SCRIPT_TEXTS, GameData.GEN5_SCRIPT_TEXTS + _files.count(&"scr_msg"))


func _maps() -> void:
	var data: GameData = _r.data
	var count: Dictionary = {"people": 0, "warps": 0, "triggers": 0, "signs": 0, "slots": 0}
	var archive := NdsSoundArchive.new(_files.member)
	var places: Array[Gen5Events] = []
	for zone: int in data.map_count():
		places.append(_places(zone))
	for zone: int in data.map_count():
		var header: Dictionary = data.world_map_header(0, zone)
		for part: Array in [["matrix", &"map_matrix"], ["scripts", &"scr_seq"], ["init_scripts", &"scr_seq"], ["messages", &"scr_msg"], ["events", &"zone_event"]]:
			_r.check(int(header[part[0]]) < _files.count(part[1]), "zone %d has no %s %d." % [zone, part[0], header[part[0]]])
		for song: int in header["music"]:
			_r.check(song == 0 or archive.has_sequence(song), "zone %d has no song %d." % [zone, song])
		var here: Gen5Events = places[zone]
		for kind: String in ["people", "triggers", "signs"]:
			var rows: Array = here.get(kind)
			count[kind] += rows.size()
			for index: int in rows.size():
				_follow(zone, header, int(rows[index]["script"]), "%d of its %s" % [index, kind])
		count["warps"] += here.warps.size()
		for warp: Dictionary in here.warps:
			if Gen5Events.leads(warp):
				_r.check(int(warp["zone"]) < places.size() and int(warp["warp"]) < places[int(warp["zone"])].warps.size(),
					"zone %d leads to warp %d of %d." % [zone, warp["warp"], warp["zone"]])
		count["slots"] += _living(zone)
	_r.note("%d zones, %s" % [data.map_count(), ", ".join(count.keys().map(func(kind: String) -> String: return "%d %s" % [count[kind], kind]))])


func _places(zone: int) -> Gen5Events:
	return Gen5Events.parse(_files.member(&"zone_event", int(_r.data.world_map_header(0, zone)["events"])))


func _follow(map: int, header: Dictionary, script: int, whose: String) -> void:
	if script == 0 or script == 0xFFFF:
		return
	var place: PackedInt32Array = Gen5Script.located(_files, script, header)
	_r.check(place[2] < NdsScript.entries(_files.member(&"scr_seq", place[0])).size(), "zone %d: %s wants script %d." % [map, whose, script])


func _living(zone: int) -> int:
	var slots: int = 0
	for season: int in Gen5EncounterTables.variants(_r.data, zone):
		for method: StringName in Gen5EncounterTables.KINDS:
			for slot: Dictionary in Gen5EncounterTables.row(_r.data, method, zone, season).get("slots", []):
				slots += 1
				_r.check(slot["species"] <= Gen5AudioCries.LAST_KNOWN and slot["min_level"] >= 1 and slot["min_level"] <= slot["max_level"] and slot["max_level"] <= 100,
					"zone %d, %s: species %d at %d to %d." % [zone, method, slot["species"], slot["min_level"], slot["max_level"]])
	return slots


func _scripts() -> void:
	var commands: int = 0
	var seen_files: Dictionary = {}
	for zone: int in _r.data.map_count():
		var header: Dictionary = _r.data.world_map_header(0, zone)
		if not seen_files.has(int(header["scripts"])):
			seen_files[int(header["scripts"])] = true
			commands += _read_through(int(header["scripts"]), Gen5Script.of(Gen5Layout.family(_r.data.id), zone))
	_r.note("%d script commands" % commands)


func _read_through(member: int, decoder: Gen5Script) -> int: ## Every command that can be reached has a name and all its operands.
	var bytes: PackedByteArray = _files.member(&"scr_seq", member)
	var pending: Array = Array(NdsScript.entries(bytes))
	var seen: Dictionary = {}
	var values := PackedInt32Array()
	while not pending.is_empty():
		var at: int = pending.pop_back()
		while not seen.has(at):
			seen[at] = true
			var opcode: int = bytes.decode_u16(at) if at >= 0 and at + 2 <= bytes.size() else decoder.names.size()
			var next: int = decoder.operands(bytes, at + 2, opcode, values) if opcode < decoder.names.size() and decoder.names[opcode] != "" else -1
			if not _r.check(next >= 0, "script member %d has no command at %d." % [member, at]):
				break
			if decoder.names[opcode] in LEADS:
				pending.append(values[-1])
			if decoder.names[opcode] in ENDS:
				break
			at = next
	return seen.size()


func _pictures() -> void:
	for species: int in range(1, Gen5AudioCries.LAST_KNOWN + 1):
		for gender: int in GENDERS.get(int(_r.data.species(species)["gender_ratio"]), [0, 1]):
			for back: bool in [false, true]:
				_r.check(Gen5Pics.rig_of(_r.data, species, gender, back) != null, "species %d has no picture." % species)
		_r.check(Gen5Pics.icon(_r.data, species) != null, "species %d has no icon." % species)


func _sounds() -> void:
	super()
	var archive := NdsSoundArchive.new(_files.member)
	for species: int in range(1, Gen5AudioCries.LAST_KNOWN + 1):
		_r.check(not archive.wave_bytes(Gen5AudioCries.wave_of(Gen5Layout.family(_r.data.id), species, 0)).is_empty(), "species %d has no cry." % species)


func _door_walk() -> void:
	var at: Vector2i = DOORS[Gen5Layout.family(_r.data.id)]
	var door: Dictionary = _places(at.x).warps[at.y]
	var state := Gen5State.new(_r.data.id)
	state.place = {"map": at.x, "x": door["x"], "y": door["y"], "z": int(door["z"]) + 1, "facing": Gen4Object.Way.NORTH}
	var game := Gen5Game.new(_r.data, state)
	game.enter_field()
	var pad := Gen4Pad.new()
	var field: Gen5Field = (game.page() as Gen5FieldPage).field
	for frame: int in MOST_FRAMES:
		if field.zone == int(door["zone"]):
			break
		var held: Array[int] = []
		if game.page() is Gen5FieldPage and (game.page() as Gen5FieldPage).stands_free():
			held.append(PokeButton.UP)
		game.step(pad.step(held, held, Gen4Pad.NO_TOUCH))
	_r.check(field.zone == int(door["zone"]), "The door walk ended in zone %d, not %d." % [field.zone, door["zone"]])
	game.close()
