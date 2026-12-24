extends GutTest # A flash image spelled from save.c rather than read out of [Gen3SramImage].

const SECTOR: int = 0x1000
const SHORT: Dictionary = {RomRegistry.RUBY: [0x890, 0xC40, 0x7D0], RomRegistry.FIRERED: [0xF24, 0xEE8, 0x7D0], RomRegistry.EMERALD: [0xF2C, 0xF08, 0x7D0]} # Bytes of the three blocks' last sectors.

const KEY: int = 0x2FEF1711 # Emerald's `encryptionKey`.


func _seal(raw: PackedByteArray, at: int, id: int, counter: int, game: StringName) -> void:
	var length: int = {0: SHORT[game][0], 4: SHORT[game][1], 13: SHORT[game][2]}.get(id, 0xF80)
	var sum: int = 0
	for word: int in length / 4:
		sum = sum + raw.decode_u32(at + word * 4) & 0xFFFFFFFF
	raw.encode_u16(at + 0xFF4, id)
	raw.encode_u16(at + 0xFF6, (sum >> 16) + sum & 0xFFFF)
	raw.encode_u32(at + 0xFF8, 0x08012025)
	raw.encode_u32(at + 0xFFC, counter)


func _image(game: StringName, counters: Array, turn: int = 3) -> PackedByteArray: # A slot a counter, its sectors [param turn] places round; a negative one is no save.
	var raw := PackedByteArray()
	raw.resize(0x20000)
	for slot: int in 2:
		for id: int in 14 if counters[slot] >= 0 else 0:
			var at: int = (slot * 14 + (id + turn) % 14) * SECTOR
			raw[at] = slot + 1
			if id == 0 and game != RomRegistry.RUBY:
				raw.encode_u32(at + 0xAC, KEY if game == RomRegistry.EMERALD else 1)
				raw[at + 0xEE1] = 0xFF
			_seal(raw, at, id, counters[slot], game)
	return raw


func test_the_later_of_two_sound_saves_is_the_game() -> void:
	for row: Array in [[[6, 7], 1], [[8, 7], 0], [[0, 0xFFFFFFFF], 0], [[0xFFFFFFFE, 0xFFFFFFFF], 1], [[-1, 7], 1], [[6, -1], 0]]:
		var image := Gen3SramImage.new(_image(RomRegistry.EMERALD, row[0]), &"emerald")
		assert_eq([image.refusal, image.slot], ["", row[1]], str(row[0]))
		assert_eq(image.blocks.map(func(block: PackedByteArray) -> int: return block[0]), [row[1] + 1, row[1] + 1, row[1] + 1])
	var torn: PackedByteArray = _image(RomRegistry.EMERALD, [6, 7])
	torn[(14 + 9) * SECTOR + 40] ^= 1
	assert_eq(Gen3SramImage.new(torn, &"emerald").slot, 0, "One bad sector gives the older save back.")
	assert_ne(Gen3SramImage.new(_image(RomRegistry.EMERALD, [-1, -1]), &"emerald").refusal, "")
	assert_ne(Gen3SramImage.new(torn.slice(0, 0x10000), &"emerald").refusal, "")


func test_another_games_save_is_named_whatever_its_checksums_say() -> void:
	for of: StringName in SHORT:
		for on: StringName in SHORT:
			var refusal: String = Gen3SramImage.new(_image(of, [6, 7]), on).refusal
			assert_eq(refusal, "" if of == on else "it is a save from %s" % Gen3SramImage.OWNERS[of], "%s on %s" % [of, on])
	var towered: PackedByteArray = _image(RomRegistry.RUBY, [6, -1])
	towered.encode_u32(3 * SECTOR + 0xAC, 0xFFD3BBC7) # A name in the Battle Tower's record, where the others keep their mark.
	_seal(towered, 3 * SECTOR, 0, 6, RomRegistry.RUBY)
	assert_eq(Gen3SramImage.new(towered, &"ruby").refusal, "")


func test_a_game_exported_over_an_image_comes_back_and_the_older_save_makes_room() -> void:
	for game: StringName in SHORT:
		var screen: Gen3FieldScreen = Gen3FieldFixture.stand(game)
		var events: Gen3EventData = screen.host.objects.events
		events.bag = Gen3Bag.new(screen.data, events)
		events.bag.money = 54321
		events.bag.add(Gen3MenuFixture.POTION, 3)
		events.player_name = "MAY"
		events.trainer_id = 0x12345678
		events.party.assign([Gen3MenuFixture.mon("PAL", {"personality": 0x89ABCDEF, "ot_id": 0x12345678, "ot_name": "MAY", "ivs": [31, 0, 7, 8, 9, 10], "moves": [33, 45], "pp": [35, 12], "pp_ups": [0, 0], "fateful": true})])
		events.flag_set(0x820)
		events.var_set(0x4050, 7)
		events.set_caught(25)
		var save := Gen2SaveData.new()
		save.game_id = game
		save.rom_sha1 = RomRegistry.sha1_for(game)
		save.slot = 0
		Gen3SaveState.store_in(save, JSON.parse_string(JSON.stringify(Gen3SaveState.capture(screen))))
		var base: PackedByteArray = _image(game, [6, 5])
		var out: Dictionary = Gen3SramAdapter.export_bytes(save, base, screen.data)
		assert_true(out["ok"], out["message"])
		if not out["ok"]:
			continue
		var raw: PackedByteArray = out["raw"]
		assert_eq([raw.slice(0, 14 * SECTOR), raw.decode_u32(14 * SECTOR + 0xFFC)], [base.slice(0, 14 * SECTOR), 7], "The save it followed is untouched.")
		var back: Dictionary = Gen3SramAdapter.import_bytes(game, save.rom_sha1, 0, raw, screen.data)
		assert_true(back["ok"], back["message"])
		if not back["ok"]:
			continue
		var played: Gen3EventData = Gen3SaveState.restore(screen.data, back["save"].gen3).host.objects.events
		assert_eq([played.bag.money, played.bag.has(Gen3MenuFixture.POTION, 3), played.player_name, played.trainer_id], [54321, true, "MAY", 0x12345678], game)
		assert_eq([played.flag_get(0x820), played.var_get(0x4050), played.dex_caught.has(25)], [true, 7, true], game)
		for field: String in ["species", "nickname", "personality", "ot_id", "ivs", "moves", "pp", "exp", "level", "fateful"]:
			assert_eq(played.party[0][field], events.party[0][field], "%s's %s" % [game, field])


func test_trainer_hills_times_are_the_only_ones_in_the_clear() -> void:
	var screen: Gen3FieldScreen = Gen3FieldFixture.stand(RomRegistry.EMERALD)
	screen.host.objects.events.bag = Gen3Bag.new(screen.data, screen.host.objects.events)
	screen.host.objects.events.trainer_tower = {"challenge": 0, "record_2": {"timer": 0, "best": 1234, "cleared": 0, "set": 0, "prize": false, "checked": false, "met_owner": false, "lost": false}}
	var save := Gen2SaveData.new()
	save.game_id = RomRegistry.EMERALD
	save.rom_sha1 = RomRegistry.sha1_for(RomRegistry.EMERALD)
	save.slot = 0
	Gen3SaveState.store_in(save, JSON.parse_string(JSON.stringify(Gen3SaveState.capture(screen))))
	var out: Dictionary = Gen3SramAdapter.export_bytes(save, _image(RomRegistry.EMERALD, [6, 5]), screen.data)
	assert_true(out["ok"], out["message"])
	assert_eq(Gen3SramImage.new(out.get("raw", PackedByteArray()), &"emerald").blocks[1].decode_u32(0x3718 + 2 * 4), 1234)
