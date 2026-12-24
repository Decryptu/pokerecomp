class_name Gen3BattleTowerAssets
extends RefCounted # battle_tower.c's tables and Emerald's frontier_util.c, by [Gen3Assets]' `battle_tower` section. FireRed keeps the Pokémon without a tower.

const CLASS_COUNT: Array[int] = [77, 77, 0, 0, 82]
const TRAINER_BYTES: int = 24
const FRONTIER_TRAINER_BYTES: int = 52
const FRONTIER_TRAINERS: int = 300
const MON_BYTES: int = 16
const TENT_TRAINERS: int = 30
const TENTS: Array[String] = ["slateport", "verdanturf", "fallarbor"] # Each with `trainers`, `mons`, `mon_sets` and `prizes` of its own.
const SET_END: int = 0xFFFF
const PARTNER_TEXTS: Array[int] = [0x5DD500, 50, 5] # `sPartnerTrainerTextTables`: a class and a pointer to its five lines each.
const TABLE: Dictionary = {
	"trainers": [[100 * TRAINER_BYTES, 100 * TRAINER_BYTES, 0, 0, FRONTIER_TRAINERS * FRONTIER_TRAINER_BYTES], 0x402F1C, 0x402F78, 0, 0, 0x5D5ACC],
	"mons_50": [300 * MON_BYTES, 0x4038FC, 0x403958, 0, 0, 0],
	"mons_100": [300 * MON_BYTES, 0x404BBC, 0x404C18, 0, 0, 0],
	"mons": [882 * MON_BYTES, 0, 0, 0, 0, 0x5D97BC],
	"items": [63 * 2, 0x40387C, 0x4038D8, 0, 0, 0x5CECB0],
	"male_classes": [30, 0x405E7C, 0x405ED8, 0, 0, 0x5DCEDC],
	"female_classes": [20, 0x405E9A, 0x405EF6, 0, 0, 0x5DCEFA],
	"male_people": [30, 0x405EAE, 0x405F0A, 0, 0, 0x5DCF0E],
	"female_people": [20, 0x405ECC, 0x405F28, 0, 0, 0x5DCF2C],
	"banned": [10 * 2, 0x405EE0, 0x405F3C, 0, 0, 0x611C9A],
	"short_prizes": [6 * 2, 0x405EF6, 0x405F52, 0, 0, 0],
	"long_prizes": [9 * 2, 0x405F02, 0x405F5E, 0, 0, 0],
	"class_pictures": [CLASS_COUNT, 0x1FDDE8, 0x1FDD78, 0, 0, 0x31F578],
	"class_numbers": [CLASS_COUNT, 0x1FDE35, 0x1FDDC5, 0, 0, 0x31F5CA],
	"ranges": [2 * 8 * 4, 0, 0, 0, 0, 0x5DF9FA], # The first and last trainer by challenge, then for a challenge's last battle.
	"brain_mons": [7 * 2 * 3 * 20, 0, 0, 0, 0, 0x61156C],
	"brain_streaks": [7 * 4, 0, 0, 0, 0, 0x611550], # Silver, gold, every so many after, and what the battle being fought adds.
	"brain_trainers": [7 * 2, 0, 0, 0, 0, 0x611D30],
	"brain_people": [7 * 2, 0, 0, 0, 0, 0x611C8C],
	"slateport_trainers": [TENT_TRAINERS * FRONTIER_TRAINER_BYTES, 0, 0, 0, 0, 0x5DDA14],
	"slateport_mons": [70 * MON_BYTES, 0, 0, 0, 0, 0x5DE02C],
	"slateport_prizes": [2, 0, 0, 0, 0, 0x616120],
	"verdanturf_trainers": [TENT_TRAINERS * FRONTIER_TRAINER_BYTES, 0, 0, 0, 0, 0x5DE610],
	"verdanturf_mons": [45 * MON_BYTES, 0, 0, 0, 0, 0x5DEC28],
	"verdanturf_prizes": [2, 0, 0, 0, 0, 0x6160D4],
	"fallarbor_trainers": [TENT_TRAINERS * FRONTIER_TRAINER_BYTES, 0, 0, 0, 0, 0x5DF084],
	"fallarbor_mons": [45 * MON_BYTES, 0, 0, 0, 0, 0x5DF69C],
	"fallarbor_prizes": [2, 0, 0, 0, 0, 0x6160F4],
	"early_prizes": [6 * 2, 0, 0, 0, 0, 0x60DE78], # The Palace's; the Arena's own lists hold the same.
	"late_prizes": [9 * 2, 0, 0, 0, 0, 0x60DE84],
	"rental_ranges": [2 * 8 * 4, 0, 0, 0, 0, 0x612194], # The first and last Pokémon by challenge, at level 50 and then above.
	"factory_ivs": [9 * 2, 0, 0, 0, 0, 0x612184], # By challenge, for its last battle too; the ninth row is what lies behind the table.
	"style_moves": [157 * 2, 0, 0, 0, 0, 0x611FC8], # Seven lists, each to its 0.
	"pike_wild_slots": [4 * 0x38, 0, 0, 0, 0, 0x553934], # By streak: twelve rows of a map's own kind, a rate and a pointer.
	"pike_wild_mons": [0xA0 + 4 * 3 * 12, 0, 0, 0, 0, 0x6121D4], # By level mode, whose four pointers follow its rows, streak and species: how far below the challenge, and four moves.
	"pike_people": [25 * 8, 0, 0, 0, 0, 0x61231C], # Who stands in a room, and what they say early, midway and late.
	"pike_speeches": [42 * 12, 0, 0, 0, 0, 0x6123E4],
	"pike_hints": [9, 0, 0, 0, 0, 0x61266C], # By room.
	"pike_healed": [6 * 3, 0, 0, 0, 0, 0x612675], # How many the Queen's attendant heals, by the room hinted at and the one chosen.
	"pyramid_floors": [16 * 16, 0, 0, 0, 0, 0x613650], # Each kind of floor: items, trainers, where each are set, the odds to run and eight squares to lay it with.
	"pyramid_floor_odds": [34 * 2, 0, 0, 0, 0, 0x613750], # A roll up to, and the kind.
	"pyramid_floor_starts": [7, 0, 0, 0, 0, 0x613794], # Where each floor's odds begin.
	"pyramid_borders": [16 * 4, 0, 0, 0, 0, 0x613F46], # The squares beside each one, padded with 0xFF.
	"pyramid_items": [2 * 20 * 10 * 2, 0, 0, 0, 0, 0x61379C], # By level mode and round.
	"pyramid_item_odds": [7 * 9 * 2, 0, 0, 0, 0, 0x613ABC], # By floor: a roll up to, and which of the round's.
	"pyramid_pickup_odds": [10, 0, 0, 0, 0, 0x613F86],
	"pyramid_songs": [54 * 4, 0, 0, 0, 0, 0x613B44], # A trainer's class and the song they come up with.
	"pyramid_speakers": [50 * 2, 0, 0, 0, 0, 0x613C1C], # A facility class and which of six ways it speaks.
	"pyramid_hint_kinds": [8, 0, 0, 0, 0, 0x613ED8], # What each trainer tells once beaten.
	"pyramid_wild_mons": [2 * 0x7D0, 0, 0, 0, 0, 0x6126B0], # By level mode, whose twenty pointers follow its rows, round and slot.
	"pyramid_wild_slots": [7 * 0x38, 0, 0, 0, 0, 0x55370C], # By floor, as `pike_wild_slots`.
	"pyramid_colors": [7 * 0x20, 0, 0, 0, 0, 0xD856C8], # The floor's own palette on each.
	"dome_moves": [355 * 16, 0, 0, 0, 0, 0x60B358], # Each move's points towards sixteen ways to fight.
	"dome_styles": [31 * 16, 0, 0, 0, 0, 0x60C988], # The points a style takes.
	"apprentices": [Gen3Apprentice.COUNT * Gen3Apprentice.ROW_BYTES, 0, 0, 0, 0, 0x610970],
	"apprentice_moves": [355, 0, 0, 0, 0, 0x611370], # Which they may ask about.
	"apprentice_questions": [10, 0, 0, 0, 0, 0x6114D3],
	"first_apprentices": [8, 0, 0, 0, 0, 0x611548], # One of whom comes first of all.
	"apprentice_streaks": [10, 0, 0, 0, 0, 0x5DF9EC], # The wins after which one fights, by how much they asked.
	"points": [30 * 7 * 4, 0, 0, 0, 0, 0x6118B4], # By challenge, facility and mode.
}


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if TABLE["class_numbers"][game + 1] == 0:
		return ""
	var names := PackedByteArray()
	var first: int = int(Gen3Layout.for_id(rom.id)["trainer_class_names"])
	for index: int in CLASS_COUNT[game]:
		var number: int = rom.u8(int(TABLE["class_numbers"][game + 1]) + index)
		names.append_array(rom.slice(first + number * Gen3Layout.TRAINER_CLASS_NAME_SIZE, Gen3Layout.TRAINER_CLASS_NAME_SIZE))
	put.call("class_names", names, first)
	return _frontier(rom, int(TABLE["trainers"][game + 1]), put) if TABLE["mons"][game + 1] != 0 else ""


static func _sets(rom: RomFile, trainers: int, count: int) -> PackedByteArray: # Each trainer's list of Pokémon with its end, or nothing where one has none.
	var sets := PackedByteArray()
	for number: int in count:
		var at: int = Gen3Layout.rom_offset(rom.u32le(trainers + number * FRONTIER_TRAINER_BYTES + 48))
		var length: int = 0
		while rom.in_bounds(at + length, 2) and rom.u16le(at + length) != SET_END:
			length += 2
		if not rom.in_bounds(at + length, 2):
			return PackedByteArray()
		sets.append_array(rom.slice(at, length + 2))
	return sets


static func _frontier(rom: RomFile, trainers: int, put: Callable) -> String: # The trainers' Pokémon, and what a partner says.
	var tables: Dictionary = {"mon_sets": [trainers, FRONTIER_TRAINERS]}
	for tent: String in TENTS:
		tables[tent + "_mon_sets"] = [int(TABLE[tent + "_trainers"][5]), TENT_TRAINERS]
	for name: String in tables:
		var sets: PackedByteArray = _sets(rom, tables[name][0], tables[name][1])
		if sets.is_empty():
			return "%s: a trainer's Pokémon have no end." % name
		put.call(name, sets, tables[name][0])
	var classes := PackedByteArray()
	var words := PackedByteArray()
	for row: int in PARTNER_TEXTS[1]:
		classes.append(rom.u8(PARTNER_TEXTS[0] + row * 8))
		var lines: int = Gen3Layout.rom_offset(rom.u32le(PARTNER_TEXTS[0] + row * 8 + 4))
		for line: int in PARTNER_TEXTS[2]:
			words.append_array(Gen3FieldAssets.read_text(rom, Gen3Layout.rom_offset(rom.u32le(lines + line * 4))))
	put.call("partner_classes", classes, PARTNER_TEXTS[0])
	put.call("partner_texts", words, PARTNER_TEXTS[0])
	return ""


static func mon_set(assets: Gen3Assets, number: int, tent: String = "") -> Array[int]: # A Frontier trainer's rows of `mons`, or of a [param tent]'s, given as its tables' prefix.
	var sets: PackedByteArray = assets.bytes(tent + "mon_sets")
	var at: int = 0
	for skipped: int in number:
		while sets.decode_u16(at) != SET_END:
			at += 2
		at += 2
	var out: Array[int] = []
	while sets.decode_u16(at) != SET_END:
		out.append(sets.decode_u16(at))
		at += 2
	return out
