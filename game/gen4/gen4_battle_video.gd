class_name Gen4BattleVideo
extends RefCounted

## A battle as the cartridge keeps it for the Vs. Recorder (`UnkStruct_0202F298`), read into a [Gen4BattleRecording]. Both
## engines draw alike from the same value, so the same battle comes of it. One between consoles is not read: its far side
## was somebody else's to answer.

const AT: int = 0xE8 ## Of the whole recording, behind whose it is and its title.
const SIZE: int = 0x1C64
const MARK_AT: int = 0x1C62
const MARK: int = 0xE281
const NUMBERS: Dictionary = { ## `UnkStruct_0202FAA8`
	"type": 0, "trainer_a": 0xC, "trainer_b": 0x14, "background": 0xE8, "terrain": 0xEC, "map_header": 0xF4, "time": 0xF8, "evolution_place": 0xFC,
	"weather": 0x10C, "status": 0x124, "safari_balls": 0x128, "ruleset": 0x12C,
}
const PARTNER_AT: int = 0x10
const RANDOM_AT: int = 0x130
const CHATTER_AT: int = 0x14C
const TRAINERS_AT: int = 0x18
const TRAINER: int = 0x34
const TAPS_AT: int = 0x150
const TAPS: int = 0x400
const PARTIES_AT: int = 0x1150
const PARTY: int = 0x2A4
const MON: int = 0x70
const PLAYER_AT: int = 0x1BE0
const OPTIONS_AT: int = 0x1C60
const FRAMES: int = 20
const ANY_TRAINER: int = 10000 ## `trainerID` of one with words of their own.


static func read(data: GameData, whole: PackedByteArray) -> Gen4BattleRecording: ## Null for one that is broken, or that cannot be played.
	var bytes: PackedByteArray = whole.slice(AT, AT + SIZE + 2)
	if bytes.size() < SIZE + 2:
		return null
	var sum: int = bytes.decode_u16(SIZE)
	Gen4MonCodec.crypt(bytes, 0, SIZE, sum + ((sum ^ 0xFFFF) << 16))
	if bytes.decode_u16(MARK_AT) != MARK or Gen4SramImage.crc(bytes, SIZE) != sum or bytes.decode_u32(0) & Gen4BattleIds.BATTLE_TYPE_LINK != 0:
		return null
	return plain(data, bytes)


static func plain(data: GameData, bytes: PackedByteArray) -> Gen4BattleRecording:
	var block := Gen4SramBlock.new(data, bytes, false)
	var out := Gen4BattleRecording.new()
	for name: String in NUMBERS:
		out.setup[name] = block.peek(NUMBERS[name], 4)
	var parties: Array = range(Gen4BattleState.BATTLERS).map(func(seat: int) -> Array: return _party(block, PARTIES_AT + seat * PARTY))
	var trainers: Dictionary = {}
	for seat: int in range(1, Gen4BattleState.BATTLERS):
		trainers[seat] = _trainer(data, block, seat)
	out.setup.merge({"player": parties[0], "enemy": parties[1], "enemy_b": parties[3], "trainers": trainers, "chatter": block.peek(CHATTER_AT, 1),
		"partner": {"trainer": block.peek(PARTNER_AT, 4), "party": parties[2]}, "options": {"frame": (block.peek(OPTIONS_AT, 2) >> 10 & 0x1F) % FRAMES}, "game": data.id})
	block.text(out.setup, "player_name", PLAYER_AT, 8)
	block.fields(out.setup, {"ot_id": [0x10, 4], "player_gender": [0x18, 1], "language": [0x19, 1], "badges": [0x1A, 1]}, PLAYER_AT)
	out.random = block.peek(RANDOM_AT, 4)
	for seat: int in Gen4BattleState.BATTLERS:
		out.taps.append(bytes.slice(TAPS_AT + seat * TAPS, TAPS_AT + (seat + 1) * TAPS))
	return out


static func _trainer(data: GameData, block: Gen4SramBlock, seat: int) -> Dictionary:
	var at: int = TRAINERS_AT + seat * TRAINER
	var number: int = block.peek(8 + seat * 4, 4)
	var out: Dictionary = {"class": block.peek(at + 1, 1), "ai_flags": block.peek(at + 0xC, 4), "items": range(4).map(func(slot: int) -> int: return block.peek(at + 4 + slot * 2, 2))}
	var classes: PackedStringArray = Gen4Records.texts(data.id, data.gen4_files(), &"trainer_classes")
	out["class_name"] = classes[int(out["class"])] if int(out["class"]) < classes.size() else ""
	block.text(out, "name", at + 0x14, 8)
	var lines: PackedStringArray = data.gen4_text(Gen4FrontierHall.LINES[Gen4Layout.family(data.id)])
	for which: int in 2:
		var line: int = number * 3 + 1 + which
		out[["won", "lost"][which]] = lines[line] if number != ANY_TRAINER and line < lines.size() else Gen4Sentence.read(block.bytes, at + 0x24 + which * Gen4Sentence.SIZE).text(data)
	return out


static func _party(block: Gen4SramBlock, at: int) -> Array:
	return range(mini(block.peek(at + 2, 2), Gen4State.MOST_PARTY)).map(func(slot: int) -> Dictionary: return _mon(block, at + 4 + slot * MON))


static func _mon(block: Gen4SramBlock, at: int) -> Dictionary: ## `UnkStruct_02078B40`: what a battle needs of a Pokémon.
	var out: Dictionary = {
		"ability_num": 0, "ot_gender": 0, "contest": [0, 0, 0, 0, 0, 0], "met_location": 0, "met_level": 0, "met_game": "", "egg_location": 0, "met_date": [0, 0, 0],
		"egg_date": [0, 0, 0], "met_terrain": 0, "pokerus": 0, "markings": 0, "ribbons": {}, "capsule": 0, "seals": [], "leaves": 0, "mood": 0, "ball_hgss": 0,
	}
	block.fields(out, {"personality": [0, 4], "species": [6, 2], "item": [8, 2], "ot_id": [0xC, 4], "exp": [0x10, 4], "friendship": [0x14, 1], "ability": [0x15, 1],
		"ball": [0x58, 1], "language": [0x59, 1], "status": [0x5C, 4], "level": [0x60, 1], "hp": [0x62, 2]}, at)
	block.numbers(out, "evs", at + 0x16, 6)
	block.numbers(out, "stats", at + 0x64, 6, 2)
	block.text(out, "nickname", at + 0x32, Gen4MonCodec.NAME_LENGTH)
	block.text(out, "ot_name", at + 0x48, Gen4MonCodec.TRAINER_NAME_LENGTH)
	var word: int = block.peek(at + 0x2C, 4)
	var look: int = block.peek(at + 0x30, 1)
	out.merge({"ivs": range(6).map(func(stat: int) -> int: return word >> stat * 5 & 31), "egg": word >> 30 & 1 != 0, "fateful": look & 1 != 0, "gender": look >> 1 & 3,
		"form": look >> 3, "moves": [], "pp": [], "pp_ups": []})
	for slot: int in 4:
		if block.peek(at + 0x1C + slot * 2, 2) != 0:
			out["moves"].append(block.peek(at + 0x1C + slot * 2, 2))
			out["pp"].append(block.peek(at + 0x24 + slot, 1))
			out["pp_ups"].append(block.peek(at + 0x28 + slot, 1))
	return out
