class_name Gen3Walda
extends Gen3Specials # walda_phrase.c: what Rustboro's father says to make his daughter laugh, and the PC wallpaper a phrase made for the player's number spells. Only Emerald has them.

enum Heard { NEW, SAME, NOTHING } # `PHRASE_*`.

const ROWS: Dictionary = {"TryBufferWaldaPhrase": [&"_tell"], "DoWaldaNamingScreen": [&"screen", "DoWaldaNamingScreen"], "TryGetWallpaperWithWaldaPhrase": [&"_try"]}
const LETTERS: String = "BCDFGHJKLMNPQRSTVWZbcdfghjkmnpqs" # `sWaldaLettersTable`: five bits a letter.
const LETTER_BITS: int = 5
const LENGTH: int = 15 # `WALDA_PHRASE_LENGTH`.
const BITS: int = 9 * 8
const TURN: int = 21
const PATTERNS: int = 16
const ICONS: int = 30
const EMPTY: Dictionary = {"phrase": "", "liked": false, "pattern": 0, "icon": 0, "colors": [21 | 25 << 5 | 30 << 10, 6 | 12 << 5 | 24 << 10]} # `ResetWaldaWallpaper`.


func rows() -> Dictionary:
	return ROWS if engine == &"emerald" else {}


static func of(events: Gen3EventData) -> Dictionary: # `waldaPhrase`.
	events.walda.merge(EMPTY.duplicate(true))
	return events.walda


static func hear(events: Gen3EventData, said: String, silence: String) -> Heard: # `CB2_HandleGivenWaldaPhrase`; [param silence] is what he falls back on when he has never heard anything.
	var row: Dictionary = of(events)
	if said.is_empty() and String(row["phrase"]).is_empty():
		row["phrase"] = silence
		return Heard.NOTHING
	if said.is_empty() or said == row["phrase"]:
		return Heard.SAME
	row["phrase"] = said
	return Heard.NEW


static func spelled(phrase: String, trainer: int) -> Dictionary: # `TryCalculateWallpaper`: `pattern`, `icon` and `colors`, or nothing when Walda does not laugh.
	var bits: Array[int] = []
	for letter: String in phrase:
		var id: int = LETTERS.find(letter)
		if id < 0:
			return {}
		for bit: int in range(LETTER_BITS - 1, -1, -1):
			bits.append(id >> bit & 1)
	if phrase.length() != LENGTH or bits.slice(0, 3) != bits.slice(BITS):
		return {}
	bits = bits.slice(TURN, BITS) + bits.slice(0, TURN)
	var key: int = _byte(bits, 8)
	bits = bits.slice(key & 0xF, 64) + bits.slice(0, key & 0xF)
	var bytes: Array[int] = []
	for index: int in 8:
		bytes.append(_byte(bits, index) ^ (key >> 4) * 0x11)
	if bytes[6] != bytes[0] ^ bytes[2] ^ bytes[4] ^ trainer >> 8 & 0xFF or bytes[7] != bytes[1] ^ bytes[3] ^ bytes[5] ^ trainer & 0xFF:
		return {}
	return {"pattern": bytes[5], "icon": bytes[4], "colors": [bytes[0] | bytes[1] << 8, bytes[2] | bytes[3] << 8]}


static func _byte(bits: Array[int], index: int) -> int:
	return bits.slice(index * 8, index * 8 + 8).reduce(func(value: int, bit: int) -> int: return value << 1 | bit, 0)


func _tell() -> int:
	var phrase: String = of(events)["phrase"]
	if not phrase.is_empty():
		services.strings[0] = phrase
	return int(not phrase.is_empty())


func _try() -> int:
	var row: Dictionary = of(events)
	var found: Dictionary = spelled(row["phrase"], events.trainer_id)
	row["liked"] = not found.is_empty()
	if not found.is_empty():
		row["colors"] = found["colors"]
		row["pattern"] = found["pattern"] if int(found["pattern"]) < PATTERNS else row["pattern"]
		row["icon"] = found["icon"] if int(found["icon"]) < ICONS else row["icon"]
	result(int(row["liked"]))
	return int(row["liked"])
