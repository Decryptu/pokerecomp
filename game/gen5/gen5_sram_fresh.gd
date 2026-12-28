class_name Gen5SramFresh
extends RefCounted
## A Generation 5 save as a new game has it, for a journey begun here that goes over somebody else's: what neither knows of stays.

const ID_AT: int = 0x14
const SENTENCES: String = "000001008f05ffff01000000d205ffff02000000cd05ffff030000006706ffff02000d007305ffff"
const NO_WORDS: String = "ffff"
const BOTH: Dictionary[String, Array] = { ## By block, what is not zero: `[where, what, how often, how far apart]`.
	"trainer": [[0x1C, "0000"]], "unity": [], "signature": [], "date": [], "first_team": [], "musical": [[0x1B0, "0a", 8, 6], [0x1E0, "04", 10, 4]], "wild": [],
	"subway_play": [], "subway": [[3, "01"]], "survey": [[0x281, "081d"]], "met": [], "dex": [[0, "fecaefbe"]],
	"words": [[0, "02"], [0xC, NO_WORDS + NO_WORDS, 20, 8]],
}
const OWN: Dictionary[StringName, Dictionary] = {
	Gen5Layout.FIRST: {
		"city": [[0, "01"]], "boulders": [[0, NO_WORDS, 180, 2]], "misc": [[0x20, NO_WORDS], [0x32, NO_WORDS], [0x47, "ffffff"]], "shortcuts": [[0, "19", 26, 1]],
		"greetings": [[0, SENTENCES]], "trial_house": [],
	},
	Gen5Layout.SECOND: {
		"city": [[0, "01"]], "boulders": [[0, "ff7f", 240, 2]], "misc": [[0x24, NO_WORDS], [0x36, NO_WORDS], [0x4B, "ffffff"]], "c_gear": [[0, SENTENCES]],
		"entralink": [[0x1A0, "303030"]], "tower": [], "trial_house": [[0x9E, "ff00", 3, 2]], "traded": [], "medals": [[0x3FC, "ff"]], "keys": [],
		"funfest": [[3, "80", 55, 4]], "studio": [[0, "01"], [0x18, "01"], [0x28, "f1d8ffff", 40, 0x14], [0x34A, "01"]],
	},
}
const KEPT: Dictionary[String, int] = {"trainer": 0x30, "date": 0x34, "entralink": 6, "c_gear": 0x28, "keys": 0x5C} ## The settings and seeds before, or behind for the last two.


static func fill(row: Dictionary, image: Gen5SramImage, data: GameData) -> void:
	if image.blocks[image.place("trainer")].decode_u32(ID_AT) == int(row["trainer_id"]):
		return
	var parts := Gen5SramParts.new(image, data, true)
	var beginnings: Dictionary = BOTH.merged(OWN[parts.family])
	for name: String in beginnings:
		_clear(parts.block(name), KEPT.get(name, 0), beginnings[name], name in ["c_gear", "keys"])
	if parts.later:
		Gen5SramAvenue.new(parts).clear(data.gen4_text(Gen5Records.bank_number(data.id, &"locations")))
	parts.close()
	var begun := Gen5State.new(data.id)
	begun.extra = row["extra"]
	if not row["extra"].has(Gen5Musical.RECORD):
		row["extra"][Gen5Musical.RECORD] = Gen5Musical.fresh()
	if not parts.later and not row["extra"].has(Gen5City.RECORD):
		Gen5City.new(data, begun)
	row["extra"].get_or_add("mailbox", range(Gen4Mail.SLOTS).map(func(_slot: int) -> String: return ""))
	row["extra"]["storage"] = {"current": 0, "wallpapers": [], "unlocked": 0, "open": Gen5State.BOXES_AT_ONCE}.merged(row["extra"].get("storage", {}), true)
	row["extra"]["storage"]["names"] = Gen5Storage.called(data, begun)


static func _clear(block: Gen5SramBlock, border: int, beginnings: Array, is_before: bool) -> void:
	for at: int in range(0 if is_before else border, border if is_before else block.bytes.size()):
		block.bytes[at] = 0
	for one: Array in beginnings:
		for turn: int in (one[2] if one.size() > 2 else 1):
			block.put_raw(int(one[0]) + turn * int(one[3] if one.size() > 3 else 0), String(one[1]).hex_decode())
