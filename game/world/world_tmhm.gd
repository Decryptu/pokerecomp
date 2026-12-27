class_name Gen2WorldTMHM
extends RefCounted

## Tables and gates for teaching a TM or HM (engine/items/tmhm.asm): the pocket's
## USE runs AskTeachTMHM, ChooseMonToLearnTMHM, then TeachTMHM. This class owns
## the first and the checks the third makes; `Gen2WorldPartyHost.teach_tm_hm`
## owns the transaction.

## constants/item_constants.asm. ITEM_C3 and ITEM_DC sit inside the TM01 to HM07
## run as dummies, so a TM's number comes from Gen2Layout.tmhm_number_for_item().
const ITEM_TM01: int = Gen2Layout.ITEM_TM01
const ITEM_HM01: int = Gen2Layout.ITEM_HM01
## `cp TM01` needs no ceiling on hardware; a mod item numbers from
## Gen2ContentOverlay.FIRST_MOD_NUMBER, 256, and would read as an HM without one.
const ITEM_BYTE_MAX: int = Gen2Layout.ITEM_BYTE_MAX


## AskTeachTMHM's first test, `cp TM01`. Generation 1 numbers the two runs the
## other way up, five HMs at $C4 with the fifty TMs above them.
static func is_tm_hm(item: int, generation: int = RomRegistry.GEN2) -> bool:
	if generation == RomRegistry.GEN1:
		return Gen1Layout.machine_number(item) > 0
	return item >= ITEM_TM01 and item <= ITEM_BYTE_MAX


## IsHM, which TeachTMHM asks before ConsumeTM: an HM is never used up.
static func is_hm(item: int, generation: int) -> bool:
	if generation == RomRegistry.GEN1:
		return Gen1Layout.is_hm_item(item)
	return item >= ITEM_HM01 and item <= ITEM_BYTE_MAX


## GetTMHMNumber: the one-based `TMHMMoves` row [param item] names, or 0. The one
## place either generation's numbering is turned into a row.
static func number_for_item(data: GameData, item: int) -> int:
	if data == null:
		return 0
	if data.generation == RomRegistry.GEN1:
		return Gen1Layout.machine_number(item)
	return Gen2Layout.tmhm_number_for_item(item, data.tmhm_moves().size())


## GetNumberedTMHM, the inverse of [method number_for_item].
static func item_for_number(data: GameData, number: int) -> int:
	if data == null or number < 1:
		return 0
	if data.generation == RomRegistry.GEN1:
		return Gen1Layout.machine_item(number)
	return Gen2Layout.item_for_tmhm_number(number, data.tmhm_moves().size())


## KnowsHMMove, whose `HMMoveArray` is the HM machines' own moves. The
## Generation 1 Day-Care is its only caller.
static func knows_hm_move(data: GameData, moves: Array) -> bool:
	if data == null:
		return false
	for slot: Variant in moves:
		var number: int = data.tmhm_number_for_move(int(slot))
		if number > 0 and is_hm(item_for_number(data, number), data.generation):
			return true
	return false


## GetTMHMItemMove: the move [param item] teaches, or 0 when it is not a TM/HM
## this cartridge carries.
static func move_for_item(data: GameData, item: int) -> int:
	return data.tmhm_move(number_for_item(data, item)) if data != null else 0


## CanLearnTMHMMove: the species' own flag bit for the TM/HM that teaches
## [param move]; a move no machine teaches is `.end`'s c = 0.
static func can_learn(data: GameData, species: int, move: int) -> bool:
	if data == null:
		return false
	var number: int = data.tmhm_number_for_move(move)
	if number < 1:
		return false
	## `BaseStats` keeps seven bytes for Generation 1's 55 machines and eight for
	## Crystal's 57, so the run's own length is the bound.
	var row: Dictionary = data.species(species)
	if move in row.get("teachable", []):
		return true
	var flags: Array = row.get("tmhm", [])
	var index: int = number - 1
	if (index >> 3) >= flags.size():
		return false
	# SmallFarFlagAction with d = 0: byte index >> 3, then bit index & 7 counted
	# from the *low* bit, since it shifts 1 left that many times.
	var byte: int = int(flags[index >> 3])
	return (byte & (1 << (index & 7))) != 0


## KnowsMove (engine/pokemon/knows_move.asm), asked after compatibility and
## before LearnMove over all four slots.
static func knows_move(moves: Array, move: int) -> bool:
	return moves.has(move)


## LearnMove's own first step: the first empty move slot, or -1 when all four are
## taken and the source would open ForgetMove instead.
static func first_empty_slot(moves: Array) -> int:
	for slot: int in moves.size():
		if int(moves[slot]) == 0:
			return slot
	return -1


## AskTeachTMHM's two texts, BootedTMText/BootedHMText then ContainedMoveText,
## as one prompt before the yes/no.
static func teach_prompt(data: GameData, item: int) -> Dictionary:
	var move: int = move_for_item(data, item)
	if move <= 0:
		return {"ok": false, "reason": &"not_a_tm_hm", "item": item}
	var move_name: String = String(data.move(move).get("name", "MOVE"))
	var hm: bool = is_hm(item, data.generation)
	## `AskTeachTMHM`'s two `PrintText`s: `_BootedTMText`'s `prompt`, then
	## `_ContainedMoveText`; pokered's `ItemUseTMHM` ends each sentence in "!".
	var stop: String = "!" if data.generation == RomRegistry.GEN1 else "."
	return {
		"ok": true,
		"item": item,
		"move": move,
		"move_name": move_name,
		"hm": hm,
		"text": "Booted up %s%s%sIt contained\n%s%s%sTeach %s\nto a #MON?" % [
			"an HM" if hm else "a TM", stop, Gen2TextStream.PROMPT_BREAK,
			move_name, stop, Gen2TextStream.PAGE_BREAK, move_name,
		],
	}


## `_TMHMNotCompatibleText` (data/text/common_2.asm), which `TeachTMHM` and
## `CheckCanLearnMoveTutorMove` both print when `CanLearnTMHMMove` says no;
## `_MonCannotLearnMachineMoveText` on Generation 1.
static func not_compatible_text(
	mon_name: String, move_name: String, generation: int = RomRegistry.GEN2
) -> String:
	if generation == RomRegistry.GEN1:
		return "%s is not\ncompatible with\ue001%s.\ue000It can't learn\n%s." % [
			mon_name, move_name, move_name,
		]
	return "%s is not compatible with %s. It can't learn %s." % [
		move_name, mon_name, move_name,
	]


## `_KnowsMoveText` (data/text/common_3.asm), printed by `KnowsMove` itself, so
## every caller that reaches it shows this line; `_AlreadyKnowsText` on Generation 1.
static func knows_move_text(
	mon_name: String, move_name: String, generation: int = RomRegistry.GEN2
) -> String:
	if generation == RomRegistry.GEN1:
		return "%s knows\n%s!" % [mon_name, move_name]
	return "%s knows %s." % [mon_name, move_name]
