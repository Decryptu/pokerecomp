class_name Gen4SramMigration
extends RefCounted
## `MigratedPokemon`: the six that wait in Pal Park, and which Game Boy Advance trainers sent some and when, as
## [Gen4Migration] keeps them. What says which console they came through is the cartridge's own and stays.

const AT: Dictionary[StringName, int] = {&"diamond": 0xBA28, &"platinum": 0xC7F0, &"heartgold": 0xB3C0}
const TRAINERS_AT: int = Gen4Migration.MONS * Gen4MonCodec.PARTY_SIZE
const TIMES_AT: int = TRAINERS_AT + Gen4Migration.TRAINERS * 4


static func run(block: Gen4SramBlock, mons: Gen4SramMons, family: StringName, extra: Dictionary) -> String: ## What stands in the way, or nothing.
	var at: int = AT[family]
	if block.writing:
		_write(block, mons, at, extra.get("migrants", []), extra.get("migrations", []))
		return ""
	var waiting: Array = []
	for slot: int in Gen4Migration.MONS:
		var mon: Variant = mons.boxed(block, at + slot * Gen4MonCodec.PARTY_SIZE, Gen4MonCodec.PARTY_SIZE)
		if mon == null:
			return Gen4SramMons.DAMAGED
		if not (mon as Dictionary).is_empty():
			waiting.append(mon)
	var senders: Array = []
	for row: int in Gen4Migration.TRAINERS:
		var trainer: int = block.peek(at + TRAINERS_AT + row * 4, 4)
		if trainer != 0:
			senders.append([trainer, block.peek(at + TIMES_AT + row * 8, 4)])
	for kept: Array in [["migrants", waiting], ["migrations", senders]]:
		if not (kept[1] as Array).is_empty():
			extra[kept[0]] = kept[1]
	return ""


static func _write(block: Gen4SramBlock, mons: Gen4SramMons, at: int, waiting: Array, senders: Array) -> void:
	for slot: int in Gen4Migration.MONS:
		mons.put_boxed(block, at + slot * Gen4MonCodec.PARTY_SIZE, waiting[slot] if slot < waiting.size() else {}, Gen4MonCodec.PARTY_SIZE)
	for row: int in Gen4Migration.TRAINERS:
		var sender: Array = senders[row] if row < senders.size() else [0, 0]
		block.put(at + TRAINERS_AT + row * 4, 4, int(sender[0]))
		block.put(at + TIMES_AT + row * 8, 4, int(sender[1]))
		block.put(at + TIMES_AT + row * 8 + 4, 4, 0)
