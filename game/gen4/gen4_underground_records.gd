class_name Gen4UndergroundRecords
extends RefCounted
## The two tables of numbers that the Underground shows, the player's own and that of the flags taken
## (`underground/records.c`): lines of `[text, x, y]` for the row `underground_record`.

const COUNTED: Array[String] = ["score", "people_met", "gifts_given", "flags_captured", "spheres_dug", "fossils_dug", "traps_hit"] ## In the order of the entries from FIRST on.
const FLAGS: Array[int] = [1, 3, 10, 50] ## Taken, for each better one of one's own.
const FLAGS_KEPT: int = 5

enum Line { NAME = 0, FLAG, ID, NAME_VALUE = 4, ID_VALUE, FIRST, VALUE = 13, PLAIN_FLAG = 20 }
enum Taken { BASE = 12, COUNT, COUNT_VALUE, LAST, FLAG_OF, ID, NONE = 51, NO_ID }

const LEFT: int = 2
const TOP: int = 1
const ID_AT: int = 132
const NUMBER_AT: int = 148
const NAME_AT: int = 57
const FLAG_AT: int = 17
const ROWS_AT: int = 39
const ROW: int = 16
const WIDE_ROW: int = 17
const TAKEN_NUMBER_AT: int = 102


static func flag(own: Gen4Underground) -> int: ## `UndergroundRecord_GetFlagRank`
	var taken: int = own.counted("flags_captured")
	return FLAGS.filter(func(count: int) -> bool: return taken >= count).size()


static func keep_score(data: GameData, own: Gen4Underground) -> void:
	own.kept.get_or_add("record", {})["score"] = mini(Gen4FieldRecords.value(own.state, Gen4FieldRecords.SCORE[Gen4Layout.family(data.id)]), Gen4Underground.MOST_COUNTED)


static func card(data: GameData, own: Gen4Underground) -> Array: ## `UndergroundRecords_DrawTrainerCase`
	var bank: Gen4Underground.Text = Gen4Underground.Text.RECORDS
	var trainer: Gen4State = own.state
	keep_score(data, own)
	var out: Array = [
		[Gen4Underground.text(data, bank, Line.NAME), LEFT, TOP], [Gen4Underground.text(data, bank, Line.FLAG), LEFT, FLAG_AT],
		[Gen4Underground.text(data, bank, Line.ID), ID_AT, TOP], [Gen4Underground.text(data, bank, Line.ID_VALUE, {6: "%05d" % (trainer.trainer_id & 0xFFFF)}), NUMBER_AT, TOP],
		[Gen4Underground.text(data, bank, Line.NAME_VALUE, {0: trainer.player_name}), NAME_AT, TOP],
		[Gen4Underground.text(data, bank, Line.PLAIN_FLAG + flag(own)), NAME_AT, FLAG_AT],
	]
	for index: int in COUNTED.size():
		out.append([Gen4Underground.text(data, bank, Line.FIRST + index), LEFT, ROWS_AT + ROW * index])
		out.append([Gen4Underground.text(data, bank, Line.VALUE, {6: Gen4SummaryText.padded(own.counted(COUNTED[index]), 6)}), NUMBER_AT, ROWS_AT + ROW * index])
	return out


static func taken(data: GameData, own: Gen4Underground) -> Array: ## `UndergroundRecords_DrawCheckFlagsScreen`
	var bank: Gen4Underground.Text = Gen4Underground.Text.PC
	var out: Array = [
		[Gen4Underground.text(data, bank, Taken.BASE, {1: own.state.player_name}), LEFT, TOP],
		[Gen4Underground.text(data, bank, Taken.COUNT), LEFT, TOP + WIDE_ROW],
		[Gen4Underground.text(data, bank, Taken.COUNT_VALUE, {6: Gen4SummaryText.padded(own.counted("flags_captured"), 6)}), TAKEN_NUMBER_AT, TOP + WIDE_ROW],
		[Gen4Underground.text(data, bank, Taken.LAST), LEFT, TOP + WIDE_ROW * 3],
	]
	var owners: Array = own.list("flag_owners") ## The last first, `{"name", "id"}`; only another cartridge's save brings any.
	for index: int in FLAGS_KEPT:
		var y: int = TOP + WIDE_ROW * (4 + index)
		var owner: Dictionary = owners[index] if index < owners.size() else {}
		out.append([Gen4Underground.text(data, bank, Taken.NONE if owner.is_empty() else Taken.FLAG_OF, {0: owner.get("name", "")}), LEFT, y])
		out.append([Gen4Underground.text(data, bank, Taken.NO_ID if owner.is_empty() else Taken.ID, {5: "%05d" % (int(owner.get("id", 0)) & 0xFFFF)}), TAKEN_NUMBER_AT, y])
	return out
