class_name Gen5SramRecords
extends RefCounted
## What a Generation 5 save counts and dates: records, badges, surveys, gifts given once, countries and the Entree Forest.

const WORDS: int = 71
const RECORDS: int = 167
const RECORDS_SIZE: int = 0x1DC
const SIGNATURE: int = 0x600
const CARD: Dictionary = {"nature": [0x600, 2]}
const BLINKS_AT: int = 0x603
const BADGE_DAYS_AT: int = 0x604
const STARTED_AT: int = 0x34
const COMPLETED_AT: int = 0x3C
const UNION_LOOK_AT: int = 0x20
const LOOK_SEEN_AT: int = 0x602
const HOME: Dictionary = {"country": [0x1C, 1], "region": [0x1D, 1]}
const COUNTRIES_AT: int = 0x320
const COUNTRIES: int = 256
const REGIONS_AT: int = 0x348
const COUNTRY_BYTES: int = 16
const OWN_REGION: int = 3
const OPINIONS: Dictionary = {"hobby": [0x346, 1], "rating": [0x347, 1]}
const ASKED: Dictionary = {"rank": [0x44, 1], "question": [0x46, 1]} ## Four bytes further in the sequels, as all that follows.
const ANSWERS_AT: int = 0x47
const COUNTS_AT: int = 0x4A
const SINCE_AT: int = 0x50
const GIFTS_AT: int = 0xB8
const GIFTS: int = 8
const QUESTIONS: int = 30
const ANSWERS: int = 150
const OWN_AT: int = 0xD2
const TOTALS_AT: int = 0xDC
const REPLIES_AT: int = 0x154
const FOREST_SIZE: int = 0x84C
const FOREST_SLOTS: int = 530
const COMER: Array[Vector2i] = [Vector2i(0, 11), Vector2i(23, 6), Vector2i(21, 2), Vector2i(11, 10), Vector2i(29, 3)] ## As [Gen5Forest] lists them.

var _parts: Gen5SramParts
var _writing: bool


func _init(parts: Gen5SramParts) -> void:
	_parts = parts
	_writing = parts.writing


func run(row: Dictionary) -> void:
	var extra: Dictionary = row["extra"]
	_counts(extra)
	_card(extra)
	_badge_days(extra)
	_gifts(extra, int(row["trainer_id"]))
	_unity(extra)
	_survey(extra)
	_forest(extra)


func _counts(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("records")
	var plain: Gen5SramBlock = block.opened(RECORDS_SIZE, 4)
	var kept: Dictionary = extra.get_or_add(Gen5Counts.KEY, {})
	for id: int in RECORDS:
		var size: int = 4 if id < WORDS else 2
		var at: int = id * 4 if id < WORDS else WORDS * 4 + (id - WORDS) * 2
		if _writing:
			plain.put(at, size, int(kept.get(str(id), 0)))
		elif plain.peek(at, size) != 0:
			kept[str(id)] = plain.peek(at, size)
	if _writing:
		block.hide(plain, 4)


func _card(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("signature")
	var kept: Dictionary = extra.get_or_add(Gen5TrainerCard.KEPT, {})
	block.drawing(kept, "signature", 0, SIGNATURE)
	block.fields(kept, CARD, 0)
	block.truth(kept, "blinks", BLINKS_AT)
	_parts.block("date").day(extra, "started", STARTED_AT, 3)
	_parts.block("date").day(extra, "completed", COMPLETED_AT, 5)


func _badge_days(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("signature")
	var kept: Dictionary = extra.get_or_add("badge_dates", {})
	for badge: int in Gen5SramJourney.GYMS:
		var at: int = BADGE_DAYS_AT + badge * 4
		if not _writing and block.bytes[at + 1] != 0:
			kept[str(badge)] = [block.bytes[at] + 2000, block.bytes[at + 1], block.bytes[at + 2]]
		elif _writing and kept.has(str(badge)):
			block.put(at, 4, int(kept[str(badge)][0]) % 100 | int(kept[str(badge)][1]) << 8 | int(kept[str(badge)][2]) << 16)
	block.truth(extra, "look_seen", LOOK_SEEN_AT)
	_parts.block("trainer").fields(extra, {"look": [UNION_LOOK_AT, 1]}, 0)


func _gifts(extra: Dictionary, owner: int) -> void:
	var block: Gen5SramBlock = _parts.block("misc")
	var keys: PackedByteArray = Gen5Tables.of(_parts.data.gen4_files(), &"one_time_keys")
	var given: Dictionary = extra.get_or_add("one_time", {})
	for gift: int in mini(GIFTS, keys.size() / 4):
		var at: int = GIFTS_AT + _parts.shift() + gift * 4
		if _writing and given.has(str(gift)):
			block.put(at, 4, keys.decode_u32(gift * 4) ^ owner)
		elif not _writing and block.peek(at, 4) == keys.decode_u32(gift * 4) ^ owner:
			given[str(gift)] = true


func _unity(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("unity")
	var trainer: Gen5SramBlock = _parts.block("trainer")
	var kept: Dictionary = extra.get_or_add("unity", {})
	block.fields(kept, OPINIONS, 0)
	var moved: bool = _writing and HOME.keys().any(func(name: String) -> bool: return int(kept.get(name, 0)) != trainer.peek(HOME[name][0], 1))
	trainer.fields(kept, HOME, 0)
	block.marks(kept, "countries", COUNTRIES_AT, COUNTRIES)
	if not _writing:
		kept["seen"] = _seen(block)
	elif moved and int(kept.get("country", 0)) != 0:
		var region: int = int(kept.get("region", 0))
		block.bits({"own": OWN_REGION}, "own", REGIONS_AT + (int(kept["country"]) - 1) * COUNTRY_BYTES + region / 4, region % 4 * 2, 2, 1)


func _seen(block: Gen5SramBlock) -> Array: ## The rows of [Gen4Geonet], two bits for each region.
	var out: Array = []
	for at: int in (COUNTRIES - 1) * COUNTRY_BYTES:
		var four: int = block.peek(REGIONS_AT + at, 1)
		for region: int in 4 if four != 0 else 0:
			if four >> region * 2 & 3 != 0:
				out.append([at / COUNTRY_BYTES + 1, at % COUNTRY_BYTES * 4 + region, four >> region * 2 & 3])
	return out


func _survey(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("misc")
	var shift: int = _parts.shift()
	var kept: Dictionary = extra.get_or_add(Gen5Survey.RECORD, {})
	block.fields(kept, ASKED, shift)
	block.numbers(kept, "answers", ANSWERS_AT + shift, 3)
	block.numbers(kept, "counts", COUNTS_AT + shift, 3, 2)
	if not _writing:
		var since: int = block.large(SINCE_AT + shift)
		kept["since"] = since + Gen4Migration.EPOCH if since != 0 else 0
	elif kept.has("since"):
		block.put_large(SINCE_AT + shift, int(kept["since"]) - Gen4Migration.EPOCH if int(kept["since"]) != 0 else 0)
	_replies(kept)


func _replies(kept: Dictionary) -> void: ## The player's own are in as many bits as each question needs; everyone else's never change here.
	var block: Gen5SramBlock = _parts.block("survey")
	var lines: PackedByteArray = Gen5Tables.of(_parts.data.gen4_files(), &"survey_answers")
	var own: Dictionary = kept.get_or_add("own", {})
	var bit: int = 0
	for question: int in lines.size() / Gen5Survey.ANSWER_ROW:
		var first: int = lines[question * Gen5Survey.ANSWER_ROW] - 1
		var many: int = (int(lines[(question + 1) * Gen5Survey.ANSWER_ROW]) - 1 if question < QUESTIONS - 1 else ANSWERS) - first
		if not _writing:
			_total(block, kept, question, Vector2i(first, many))
		if question == QUESTIONS - 1:
			return
		var width: int = 0
		while 1 << width <= many:
			width += 1
		_own(block, own, question, Vector2i(bit, width))
		bit += width


func _own(block: Gen5SramBlock, own: Dictionary, question: int, bits: Vector2i) -> void:
	var one: Dictionary = {}
	if _writing:
		one["answer"] = own.get(str(question), 0)
	block.bits(one, "answer", OWN_AT + (bits.x >> 3), bits.x & 7, bits.y, 2)
	if not _writing and one["answer"] != 0:
		own[str(question)] = one["answer"]


static func _total(block: Gen5SramBlock, kept: Dictionary, question: int, answers: Vector2i) -> void:
	var many: int = block.peek(question * 2, 2) + block.peek(TOTALS_AT + question * 4, 4)
	if many == 0:
		return
	(kept.get_or_add("asked", {}) as Dictionary)[str(question)] = many
	(kept.get_or_add("replies", {}) as Dictionary)[str(question)] = range(answers.x, answers.x + answers.y).map(func(answer: int) -> int:
		return block.peek(QUESTIONS * 2 + answer, 1) + block.peek(REPLIES_AT + answer * 2, 2))


func _forest(extra: Dictionary) -> void:
	var block: Gen5SramBlock = _parts.block("entree")
	var plain: Gen5SramBlock = block.opened(FOREST_SIZE)
	var kept: Dictionary = extra.get_or_add("entree", {"mons": {}, "depth": 0, "clearing": 0, "area": Gen5Forest.FIRST})
	plain.fields(kept, {"clearing": [FOREST_SLOTS * 4, 1], "depth": [FOREST_SLOTS * 4 + 1, 1]}, 0)
	for slot: int in FOREST_SLOTS:
		var one: Array = (kept["mons"] as Dictionary).get(str(slot), [])
		if _writing:
			var word: int = 0
			for part: int in one.size():
				word |= int(one[part]) << COMER[part].x
			plain.put(slot * 4, 4, word)
		elif plain.peek(slot * 4, 4) != 0:
			var held: int = plain.peek(slot * 4, 4)
			kept["mons"][str(slot)] = COMER.map(func(part: Vector2i) -> int: return held >> part.x & (1 << part.y) - 1)
	if _writing:
		block.hide(plain)
