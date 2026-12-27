class_name Gen4SramRecorder
extends RefCounted
## What a cartridge keeps for the Vs. Recorder (`MiscSaveBlock`, `unk_0202F1D4.c`): its colour, the player's
## favourite Pokémon, and four battles, the first their own. A battle is read to be seen here ([Gen4BattleVideo]); its
## bytes stay as they are until it is deleted here, or another takes its place.

const SETTINGS_AT: Dictionary[StringName, int] = {&"platinum": 0x74A, &"heartgold": 0x298}
const FAVORITE: Dictionary = {"species": [0, 16], "form": [16, 7], "egg": [23, 1]} ## Shift and width.
const COLOUR := Vector2i(1, 4)
const COLOUR_AT: int = 3
const SLOTS: int = 4
const FIRST: int = 2 ## `EXTRA_SAVE_TABLE_ENTRY_MY_RECORDINGS`
const WHO_AT: int = 4
const WHO: Dictionary = {"gender": [0x14, 1], "month": [0x15, 1], "appearance": [0x16, 1], "country": [0x17, 1], "region": [0x18, 1], "species": [0x1C, 2]}
const EGG_AT: int = 0x1B
const FREE_WORDS_AT: int = 0x1E
const WORDS_AT: int = 0x20
const WORDS: int = 40
const TITLE_AT: int = 0x84
const TEAM: int = 12
const FORMS_AT: int = 0x18
const TITLE: Dictionary = {"streak": [0x24, 2], "kind": [0x26, 1]}
const NUMBER_AT: int = 0x58
const MARK_AT: int = 0x48
const MARK: int = 0xE281
const SUM_AT: int = 0x60
const SUMMED: int = 0x58
const MOST_KINDS: int = 33
const SPECIES: int = 494
const MOST: int = 9999

var _chunks: Gen4SramExtra
var _block: Gen4SramBlock
var _at: int


func _init(chunks: Gen4SramExtra, block: Gen4SramBlock, misc_at: int, family: StringName) -> void:
	_chunks = chunks
	_block = block
	_at = misc_at + SETTINGS_AT[family]


func run(extra: Dictionary) -> void: ## What [param extra] has no name for stays as it is.
	var favorite: Dictionary = extra.get("favorite", {}) if _block.writing else {}
	if not _block.writing or not favorite.is_empty():
		for name: String in FAVORITE:
			_block.bits(favorite, name, _at, FAVORITE[name][0], FAVORITE[name][1])
	if not _block.writing and int(favorite["species"]) > 0:
		extra["favorite"] = favorite.merged({"egg": int(favorite["egg"]) != 0}, true)
	var kept: Dictionary = extra.get("recorder", {}) if _block.writing else extra.get_or_add("recorder", {})
	if not _block.writing or kept.has(Gen4Recorder.COLOUR):
		_block.bits(kept, Gen4Recorder.COLOUR, _at + COLOUR_AT, COLOUR.x, COLOUR.y, 1)
	if _block.writing:
		_put_videos(kept)
	else:
		kept[Gen4Recorder.VIDEOS] = _videos()


# --- The battles ------------------------------------------------------------------------------------------------

func _videos() -> Dictionary: ## By slot, as [Gen4Recorder] has them.
	var out: Dictionary = {}
	for slot: int in SLOTS:
		var raw: PackedByteArray = _chunks.current(FIRST + slot)
		if _sound(raw):
			out[slot] = _video(Gen4SramBlock.new(_block.data, raw, false), slot != Gen4Recorder.OWN)
			var battle: Gen4BattleRecording = Gen4BattleVideo.read(_block.data, raw)
			if battle != null:
				out[slot][Gen4Recorder.CARTRIDGE] = battle.packed()
	return out


func _put_videos(kept: Dictionary) -> void: ## `ov62_022342CC`: a battle is deleted by losing its keys. One that was fought here has no form in which to go there.
	var videos: Dictionary = kept.get(Gen4Recorder.VIDEOS, {})
	for slot: int in SLOTS if kept.has(Gen4Recorder.VIDEOS) else 0:
		var stays: bool = videos.has(slot) and not (videos[slot] as Dictionary).has(Gen4Recorder.BATTLE)
		if not stays and _sound(_chunks.current(FIRST + slot)):
			_chunks.forget(FIRST + slot)


static func _sound(raw: PackedByteArray) -> bool: ## `sub_0202F794`
	return not raw.is_empty() and raw.decode_u16(TITLE_AT + MARK_AT) == MARK and raw.decode_u16(TITLE_AT + SUM_AT) == Gen4SramImage.crc(raw.slice(TITLE_AT, TITLE_AT + SUMMED), SUMMED)


static func _video(block: Gen4SramBlock, signed: bool) -> Dictionary: ## [param signed] with the one who sent it, for all but the player's own.
	var out: Dictionary = {}
	block.fields(out, TITLE, TITLE_AT)
	out["number"] = block.bytes.decode_s64(TITLE_AT + NUMBER_AT)
	out["streak"] = mini(out["streak"], MOST)
	out["kind"] = out["kind"] if out["kind"] < MOST_KINDS else 0
	out["team"] = range(TEAM).map(func(index: int) -> Array: return [_species(block.peek(TITLE_AT + index * 2, 2)), block.peek(TITLE_AT + FORMS_AT + index, 1)])
	if not signed:
		return out
	block.text(out, "name", WHO_AT, 8)
	block.fields(out, WHO, WHO_AT)
	out["species"] = _species(out["species"])
	out["egg"] = block.peek(WHO_AT + EGG_AT, 1) & 1 != 0
	out["form"] = block.peek(WHO_AT + EGG_AT, 1) >> 1
	if block.peek(WHO_AT + FREE_WORDS_AT, 1) != 0:
		out["words"] = Gen4Text.decode(block.bytes.slice(WHO_AT + WORDS_AT, WHO_AT + WORDS_AT + WORDS * 2))
	else:
		out["greeting"] = block.bytes.slice(WHO_AT + WORDS_AT, WHO_AT + WORDS_AT + Gen4Sentence.SIZE).hex_encode()
	return out


static func _species(number: int) -> int:
	return number if number < SPECIES else 0
