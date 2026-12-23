class_name Gen3AudioAssets
extends RefCounted # The m4a sound data, by [Gen3Assets]' `audio` section. `sound` is one run because the linker lays the voicegroups, samples and songs end to end; pointers inside it stay the cartridge's.

const CRY_COUNT: int = 388
const VOICE_BYTES: int = 12 # `struct ToneData`.
const SONG_BYTES: int = 8 # `struct Song`.
const PLAYER_BYTES: int = 12 # `struct MusicPlayer`.
const WAVE_HEADER: int = 16 # `struct WaveData` before its samples.
const TRACK_MAX: int = 16 # MAX_MUSICPLAYER_TRACKS.
const CRY_TYPE: int = 0x20 # The `cry` macro's TONEDATA_TYPE_CMP, and with 0x10 `cry_reverse`'s.
const CRY_REVERSE_TYPE: int = 0x30

const TABLE: Dictionary = {
	"sound": [[0x280AA0, 0x280AA0, 0x272218, 0x272218, 0x32D34C], 0x42FC9C, 0x42FCFC, 0x489CEC, 0x4895D8, 0x675D04],
	"songs": [[468 * SONG_BYTES, 468 * SONG_BYTES, 347 * SONG_BYTES, 347 * SONG_BYTES, 610 * SONG_BYTES], 0x4554A0, 0x455500, 0x4A332C, 0x4A2C18, 0x6B49F0],
	"players": [4 * PLAYER_BYTES, 0x455470, 0x4554D0, 0x4A32FC, 0x4A2BE8, 0x6B49C0],
	"cries": [CRY_COUNT * VOICE_BYTES, 0x4525A4, 0x452604, 0x48C974, 0x48C260, 0x69DCF4],
	"reverse_cries": [CRY_COUNT * VOICE_BYTES, 0x4537D4, 0x453834, 0x48DBA4, 0x48D490, 0x69EF24],
	"cry_ids": [0x10E, 0x1FDE82, 0x1FDE12, 0x253A44, 0x253A20, 0x31F61C],
	"fanfares": [[0x30, 0x30, 0x38, 0x38, 0x48], 0x37DF0C, 0x37DE9C, 0x3ACA00, 0x3AC9E0, 0x5248BC],
}


static func extra(rom: RomFile, game: int, _put: Callable) -> String: # Adds nothing: it proves every song and cry lies inside `sound`.
	var first: int = int(TABLE["sound"][game + 1])
	var last: int = first + int(TABLE["sound"][0][game])
	var songs: int = int(TABLE["songs"][game + 1])
	for id: int in int(TABLE["songs"][0][game]) / SONG_BYTES:
		if not _song_is_inside(rom, songs + id * SONG_BYTES, first, last):
			return "gSongTable row %d is not a song." % id
	for table: Array in [["cries", CRY_TYPE], ["reverse_cries", CRY_REVERSE_TYPE]]:
		for cry: int in CRY_COUNT:
			if not _cry_is_inside(rom, int(TABLE[table[0]][game + 1]) + cry * VOICE_BYTES, int(table[1]), first, last):
				return "%s row %d is not a cry." % [table[0], cry]
	return ""


static func _song_is_inside(rom: RomFile, row: int, first: int, last: int) -> bool:
	var header: int = Gen3Layout.rom_offset(rom.u32le(row))
	if header < first or header + 4 > last or rom.u8(row + 4) > 3 or rom.u8(header) > TRACK_MAX:
		return false
	for part: int in rom.u8(header) + 1 if rom.u8(header) > 0 else 0:
		var at: int = Gen3Layout.rom_offset(rom.u32le(header + 4 + part * 4))
		if at < first or at >= last:
			return false
	return true


static func _cry_is_inside(rom: RomFile, voice: int, type: int, first: int, last: int) -> bool:
	var wave: int = Gen3Layout.rom_offset(rom.u32le(voice + 4))
	return rom.u8(voice) == type and wave >= first and wave + WAVE_HEADER < last and rom.u16le(wave) == 1 \
		and wave + WAVE_HEADER + (rom.u32le(wave + 12) + 63) / 64 * 33 <= last
