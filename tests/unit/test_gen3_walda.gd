extends GutTest

const Heard := Gen3Walda.Heard
const TRAINER: int = 0x12345678
const SKY: int = 0x5E27
const DAWN: int = 0x1A3C


func _phrase(trainer: int, icon: int, pattern: int, key: int) -> String: # What `TryCalculateWallpaper` reads, written backwards.
	var bytes: Array[int] = [SKY & 0xFF, SKY >> 8, DAWN & 0xFF, DAWN >> 8, icon, pattern]
	bytes.append(bytes[0] ^ bytes[2] ^ bytes[4] ^ trainer >> 8 & 0xFF)
	bytes.append(bytes[1] ^ bytes[3] ^ bytes[5] ^ trainer & 0xFF)
	var bits: Array = _bits(bytes.map(func(value: int) -> int: return value ^ (key >> 4) * 0x11), 8)
	var turn: int = 64 - (key & 0xF)
	bits = bits.slice(turn) + bits.slice(0, turn) + _bits([key], 8)
	bits = bits.slice(72 - Gen3Walda.TURN) + bits.slice(0, 72 - Gen3Walda.TURN)
	bits += bits.slice(0, 3)
	var out: String = ""
	for at: int in Gen3Walda.LENGTH:
		out += Gen3Walda.LETTERS[bits.slice(at * 5, at * 5 + 5).reduce(func(value: int, bit: int) -> int: return value << 1 | bit, 0)]
	return out


func _bits(values: Array, width: int) -> Array:
	var out: Array = []
	for value: int in values:
		for bit: int in range(width - 1, -1, -1):
			out.append(value >> bit & 1)
	return out


func _father(events: Gen3EventData) -> Gen3Walda:
	var host: Gen3ScriptHost = Gen3FieldFixture.stand(RomRegistry.EMERALD, events).host
	return Gen3Walda.new(host.services, host.avatar)


func test_a_phrase_spells_its_wallpaper_for_one_trainer_only() -> void:
	for key: int in [0, 0x0F, 0x5B, 0xF0, 0xFF]:
		var phrase: String = _phrase(TRAINER, 12, 9, key)
		assert_eq(Gen3Walda.spelled(phrase, TRAINER), {"pattern": 9, "icon": 12, "colors": [SKY, DAWN]}, phrase)
		assert_eq(Gen3Walda.spelled(phrase, TRAINER + 1), {}, "someone else's number")
	var liked: String = _phrase(TRAINER, 12, 9, 0x5B)
	assert_eq(Gen3Walda.spelled(liked.left(-1), TRAINER), {}, "a letter short")
	assert_eq(Gen3Walda.spelled("A" + liked.right(-1), TRAINER), {}, "no phrase has a vowel")


func test_the_father_keeps_the_last_phrase_he_was_told() -> void:
	var events := Gen3EventData.new(RomRegistry.EMERALD)
	assert_eq(Gen3Walda.hear(events, "", "BOO!"), Heard.NOTHING)
	assert_eq(events.walda["phrase"], "BOO!", "he thinks of his own")
	assert_eq(Gen3Walda.hear(events, "", "BOO!"), Heard.SAME)
	assert_eq(Gen3Walda.hear(events, "BOO!", "BOO!"), Heard.SAME)
	assert_eq(Gen3Walda.hear(events, "GAGA", "BOO!"), Heard.NEW)
	assert_eq(events.walda["phrase"], "GAGA")


func test_her_laugh_unlocks_a_wallpaper_and_her_silence_locks_it_again() -> void:
	var events := Gen3EventData.new(RomRegistry.EMERALD)
	events.trainer_id = TRAINER
	var father: Gen3Walda = _father(events)
	assert_eq(father.run("TryBufferWaldaPhrase"), 0)
	Gen3Walda.hear(events, _phrase(TRAINER, 12, 9, 0x5B), "")
	assert_eq(father.run("TryBufferWaldaPhrase"), 1)
	assert_eq(father.services.strings[0], events.walda["phrase"])
	assert_eq(father.run("TryGetWallpaperWithWaldaPhrase"), 1)
	assert_eq([events.walda["liked"], events.walda["pattern"], events.walda["icon"]], [true, 9, 12])
	Gen3Walda.hear(events, _phrase(TRAINER, Gen3Walda.ICONS, Gen3Walda.PATTERNS, 0x5B), "")
	assert_eq(father.run("TryGetWallpaperWithWaldaPhrase"), 1)
	assert_eq([events.walda["pattern"], events.walda["icon"]], [9, 12], "past either table the last one stays")
	Gen3Walda.hear(events, "HELLO", "")
	assert_eq(father.run("TryGetWallpaperWithWaldaPhrase"), 0)
	assert_false(events.walda["liked"])


func test_only_emerald_has_the_family() -> void:
	var host: Gen3ScriptHost = Gen3FieldFixture.stand(RomRegistry.RUBY).host
	assert_eq(Gen3Walda.new(host.services, host.avatar).rows(), {})
