class_name Gen5TrainerWords
extends RefCounted
## What a trainer says before, during and after a battle: `trtbl` pairs a trainer and an occasion with a row of the bank, in the order of the rows, and
## `trtblofs` tells where a trainer's pairs start.

enum When { BEFORE, LOST, AFTER, DOUBLE_BEFORE, DOUBLE_LOST, DOUBLE_AFTER, DOUBLE_ALONE, UNUSED, WON }

const PAIR: int = 4
const TOWER: int = 0x500 ## From here on, the trainers of the Black Tower and the White Treehollow.
const TOWER_BANKS: Dictionary[When, StringName] = {When.BEFORE: &"tower_greetings", When.LOST: &"tower_defeats"}


static func of(id: StringName, files: Gen4Files, trainer: int, when: int) -> String: ## Empty for a trainer without words for it.
	if trainer >= TOWER:
		return Gen5Records.texts(id, files, TOWER_BANKS[when])[trainer - TOWER] if TOWER_BANKS.has(when) else ""
	var starts: PackedByteArray = files.member(&"trtblofs", 0)
	if trainer * 2 + 2 > starts.size():
		return ""
	var pairs: PackedByteArray = files.member(&"trtbl", 0)
	for at: int in range(starts.decode_u16(trainer * 2), pairs.size() - PAIR + 1, PAIR):
		if pairs.decode_u16(at) == trainer and pairs.decode_u16(at + 2) == when:
			@warning_ignore("integer_division")
			return Gen5Records.texts(id, files, &"trainer_messages")[at / PAIR]
	return ""
