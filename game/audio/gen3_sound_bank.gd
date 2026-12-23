class_name Gen3SoundBank
extends RefCounted # The cartridge's songs, voices and cries as [Gen3SoundEngine] reads them. An address is an offset into `sound`.

const OLD_UNOWN_B: int = 252 # SPECIES_OLD_UNOWN_B to SPECIES_OLD_UNOWN_Z, 276, are the dummied-out slots.
const TREECKO: int = 277

var sound := PackedByteArray()
var base: int = Gen3Layout.ROM_BASE # The cartridge pointer to `sound`'s first byte.
var cries := PackedByteArray()
var reverse_cries := PackedByteArray()
var fanfares: Dictionary = {} # `sFanfares`: song id to frames.
var first_fanfare: int = 0

var _songs := PackedByteArray()
var _players := PackedByteArray()
var _cry_ids := PackedByteArray()


static func open(assets: Gen3Assets) -> Gen3SoundBank:
	var out := Gen3SoundBank.new()
	out.sound = assets.bytes("sound")
	out.base = Gen3Layout.ROM_BASE + assets.base("sound")
	out.cries = assets.bytes("cries")
	out.reverse_cries = assets.bytes("reverse_cries")
	out._songs = assets.bytes("songs")
	out._players = assets.bytes("players")
	out._cry_ids = assets.bytes("cry_ids")
	var fanfare_rows: PackedByteArray = assets.bytes("fanfares")
	for row: int in range(0, fanfare_rows.size(), 4):
		out.fanfares[fanfare_rows.decode_u16(row)] = fanfare_rows.decode_u16(row + 2)
	out.first_fanfare = fanfare_rows.decode_u16(0) if not fanfare_rows.is_empty() else 0
	return out


func song_count() -> int:
	return _songs.size() / Gen3AudioAssets.SONG_BYTES


func song_header(id: int) -> int: # -1 for a number the table does not have.
	return address(_songs.decode_u32(id * Gen3AudioAssets.SONG_BYTES)) if id >= 0 and id < song_count() else -1


func song_player(id: int) -> int:
	return _songs[id * Gen3AudioAssets.SONG_BYTES + 4]


func player_tracks(player: int) -> int:
	return _players[player * Gen3AudioAssets.PLAYER_BYTES + 8]


func player_keeps_priority(player: int) -> bool: # `unk_A`: a song of a lower priority does not replace a running one.
	return _players.decode_u16(player * Gen3AudioAssets.PLAYER_BYTES + 10) != 0


func player_count() -> int:
	return _players.size() / Gen3AudioAssets.PLAYER_BYTES


func address(pointer: int) -> int:
	var at: int = pointer - base
	return at if at >= 0 and at < sound.size() else -1


func has_cry(cry: int) -> bool:
	return cry >= 0 and (cry + 1) * Gen3AudioAssets.VOICE_BYTES <= mini(cries.size(), reverse_cries.size())


func cry_id(internal_species: int) -> int: # `SpeciesToCryId`, handed the species less one.
	if internal_species < OLD_UNOWN_B:
		return internal_species - 1
	var row: int = (internal_species - TREECKO) * 2
	return _cry_ids.decode_u16(row) if row >= 0 and row < _cry_ids.size() else Gen3Layout.UNOWN_SPECIES - 1
