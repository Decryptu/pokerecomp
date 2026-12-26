class_name Gen4SramSayings
extends RefCounted
## The [Gen4Sentence]s of the player's own that a cartridge keeps: what is said on coming into the Union Room, and the
## Battle Tower's four. HeartGold's greeting is read with the rest of Johto's.

const GREETING_AT: Dictionary[StringName, int] = {&"platinum": 0x754} ## Of `misc`.
const TOWER_AT: Dictionary[StringName, int] = {&"diamond": 0x1A4, &"platinum": 0xABC, &"heartgold": 0xABC} ## Of the frontier's.

var _block: Gen4SramBlock
var _entries: Dictionary
var _family: StringName


func _init(block: Gen4SramBlock, entries: Dictionary, family: StringName) -> void:
	_block = block
	_entries = entries
	_family = family


func run(extra: Dictionary) -> void:
	if GREETING_AT.has(_family):
		_said(extra, "battle_greeting", int(_entries["misc"]) + GREETING_AT[_family], 1)
	_said(extra, Gen4TowerSayings.KEY, int(_entries["frontier"]) + TOWER_AT[_family], Gen4TowerSayings.COUNT)


func _said(extra: Dictionary, name: String, at: int, count: int) -> void:
	if not _block.writing:
		extra[name] = _block.bytes.slice(at, at + count * Gen4Sentence.SIZE).hex_encode()
	elif extra.has(name):
		var kept: PackedByteArray = String(extra[name]).hex_decode()
		for index: int in kept.size():
			_block.bytes[at + index] = kept[index]
