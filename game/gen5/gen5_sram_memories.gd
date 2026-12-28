class_name Gen5SramMemories
extends RefCounted
## The Memory Link of a sequel's save, in the one block that a new journey leaves as it is (`save_data_outside.c`).

const AT: int = 0x7E800
const MAGIC: int = 0xA10F49AE
const COUNT_AT: int = 4
const SUM_AT: int = 8
const HEADER: int = 12
const SIZE: int = 0x214
const LINK_AT: int = 0x38 ## Behind the keys of a card without a journey.
const PLAYERS: int = 3
const PLAYER: int = 0x18
const PLAYER_FIELDS: Dictionary = {"id": [0, 4], "gender": [0x14, 1]}
const NAME_AT: int = 4
const NAME: int = 8
const VERSION_AT: int = 0x15
const LINKED_AT: int = 0x16
const FIELDS: Dictionary = {"flags": [0x48, 2], "total": [0x70, 2], "shows": [0x72, 2]}
const VARS_AT: int = 0x4A
const PROPS_AT: int = 0x50
const TEAM_AT: int = 0x74

var _parts: Gen5SramParts


func _init(parts: Gen5SramParts) -> void:
	_parts = parts


func run(extra: Dictionary) -> void:
	var bytes: PackedByteArray = _parts.outside(AT, HEADER + SIZE)
	var sound: bool = bytes.decode_u32(0) == MAGIC and bytes.decode_u16(SUM_AT) == NdsSramImage.crc(bytes.slice(HEADER), SIZE)
	var held: Dictionary = Gen5MemoryLink.nothing()
	if sound:
		_move(held, Gen5SramBlock.new(_parts.data, bytes.slice(HEADER + LINK_AT), false))
	var empty: bool = held == Gen5MemoryLink.nothing()
	if not _parts.writing:
		if not empty:
			extra[Gen5MemoryLink.RECORD] = held
		return
	var kept: Dictionary = extra.get(Gen5MemoryLink.RECORD, Gen5MemoryLink.nothing())
	if Gen3Mon.integers(kept) == held:
		return
	var block := Gen5SramBlock.new(_parts.data, PackedByteArray(), true)
	block.bytes.resize(SIZE - LINK_AT)
	_move(kept, block)
	var keys: PackedByteArray = bytes.slice(HEADER, HEADER + LINK_AT) if sound else _parts.block("keys").raw(Gen5SramHalls.KEYS_AT, LINK_AT)
	bytes = bytes.slice(0, HEADER) + keys + block.bytes
	bytes.encode_u32(0, MAGIC)
	bytes.encode_u32(COUNT_AT, bytes.decode_u32(COUNT_AT) + 1 if sound else 1)
	bytes.encode_u16(SUM_AT, NdsSramImage.crc(bytes.slice(HEADER), SIZE))
	_parts.put_outside(AT, bytes)


func _move(link: Dictionary, block: Gen5SramBlock) -> void:
	block.fields(link, FIELDS, 0)
	block.numbers(link, "vars", VARS_AT, Gen5MemoryLink.VARS.size(), 2)
	block.marks(link, "props", PROPS_AT, Gen5Musical.PROPS)
	for part: int in PLAYERS:
		_player(link["players"][part], block, part * PLAYER)
	for place: int in Gen5SramTown.MEMBERS:
		var at: int = TEAM_AT + place * Gen5SramTown.MEMBER
		if not block.writing and block.peek(at, 2) != 0:
			link["team"].append({})
		if place < link["team"].size():
			Gen5SramTown.member(block, link["team"][place], at)


static func _player(player: Dictionary, block: Gen5SramBlock, at: int) -> void: ## Left empty for nobody.
	if player.is_empty() if block.writing else block.bytes[at + LINKED_AT] == 0:
		return
	block.fields(player, PLAYER_FIELDS, at)
	block.text(player, "name", at + NAME_AT, NAME)
	if block.writing:
		block.put(at + VERSION_AT, 1, Gen5ScriptProgress.VERSIONS[StringName(player["game"])])
		block.put(at + LINKED_AT, 1, 1)
	else:
		player["game"] = String(Gen5ScriptProgress.VERSIONS.find_key(block.bytes[at + VERSION_AT]))
