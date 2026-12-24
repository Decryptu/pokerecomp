class_name Gen3TeachyTvAssets
extends RefCounted # `teachy_tv.c`'s television set and the Poké Dude's teams, which only FireRed and LeafGreen have, by [Gen3Assets]' `teachy_tv` section.

const TABLE: Dictionary = {
	"tiles": [Gen3Assets.LZ, 0, 0, 0xE86240, 0xE862C0, 0],
	"screen": [Gen3Assets.LZ, 0, 0, 0xE86BE8, 0xE86C68, 0],
	"title": [Gen3Assets.LZ, 0, 0, 0xE86D6C, 0xE86DEC, 0],
	"palette": [Gen3Assets.LZ, 0, 0, 0xE86F98, 0xE87018, 0],
	"end_card": [0x20, 0, 0, 0x4795F0, 0x478EDC, 0],
	"grass": [0x90, 0, 0, 0x479628, 0x478F14, 0],
	"party_0": [0x30, 0, 0, 0x479260, 0x478B4C, 0],
	"party_1": [0x30, 0, 0, 0x479290, 0x478B7C, 0],
	"party_2": [0x40, 0, 0, 0x4792C0, 0x478BAC, 0],
	"party_3": [0x30, 0, 0, 0x479300, 0x478BEC, 0],
}
const PARTY_BYTES: int = 16 # `struct PokedudeBattlePartyInfo`: side, level, species, four moves, nature, gender and two bytes of padding; a side of 0xFF ends a team.
