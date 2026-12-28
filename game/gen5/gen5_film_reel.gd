class_name Gen5FilmReel
extends RefCounted

## The film that the cartridge brings along, for a first visit to Pokéstar Studios: a save's own record of one (`PokestarBlock`), as [Gen5Studio] keeps it.

const MEMBER: int = 41
const INFO: int = 0x34 ## Film, ending and choices.
const CHOICES: int = 20
const ACTIONS: int = 0x50
const PARTY: int = 0x1B8
const MON: int = 0x70
const EXTRA: int = 0x4A0
const SEVERAL: int = 1 ## Whoever acts in a turn, in the bits above the four that count them.
const FIGHT: int = 1


static func made(data: GameData) -> Dictionary:
	var block: PackedByteArray = data.gen4_files().member(&"pokewood_movie", MEMBER)
	var party: Array = range(block.decode_u16(PARTY + 2)).map(func(at: int) -> Dictionary: return _mon(data, block.slice(PARTY + 4 + at * MON)))
	var picks: Dictionary = {}
	for scene: int in CHOICES:
		picks[str(scene)] = block[INFO + 8 + scene]
	return {"film": block.decode_u32(INFO), "ending": block.decode_u32(INFO + 4), "picks": picks, "audience": block[EXTRA + 2],
		"own_cast": block[EXTRA + 3] != 0,
		"score": block.decode_u32(EXTRA + 12), "seen": false, "party": party,
		"recording": {"seed": "%x" % block.decode_s64(0), "answers": answers(block.slice(ACTIONS + 4, ACTIONS + 4 + block.decode_u32(ACTIONS)),
		_moves(party[0]))}}


static func _mon(data: GameData, row: PackedByteArray) -> Dictionary:
	var moves: Array = range(4).map(func(at: int) -> int: return row.decode_u16(28 + at * 2)).filter(func(move: int) -> bool: return move != 0)
	var ivs: int = row.decode_u32(44)
	var out: Dictionary = Gen5Mon.create(data, row.decode_u16(6), row[96], Gen5Random.new(), {"personality": row.decode_u32(0), "ot_id": row.decode_u32(12),
		"form": row[48] >> 3, "nature": row.decode_u16(4) >> 3 & 0xFF, "item": row.decode_u16(8), "moves": moves,
		"ivs": range(6).map(func(stat: int) -> int: return ivs >> stat * 5 & 31)})
	out.merge({"evs": Array(row.slice(22, 28)), "fame": row[97]}, true)
	Gen4Mon.refresh_stats(data, out)
	Gen4Mon.heal(data, out)
	return out


static func _moves(mon: Dictionary) -> Array:
	return mon["moves"]


static func answers(actions: PackedByteArray, moves: Array) -> Array: ## What the player chose, turn by turn (`BattleRecordReader_ReadActions`).
	var out: Array = []
	var at: int = 0
	while at < actions.size():
		var head: int = actions[at]
		at += 1
		if head >> 4 & 7 != SEVERAL:
			continue
		for index: int in head & 15:
			var who: int = actions[at]
			var action: int = actions.decode_u32(at + 1)
			at += 1 + (who & 31) * 4
			if who >> 5 == 0 and action & 15 == FIGHT:
				out.append_array([{"action": "fight"}, {"slot": moves.find(action >> 7 & 0xFFFF)}])
	return out
