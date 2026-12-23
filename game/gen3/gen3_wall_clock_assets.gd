class_name Gen3WallClockAssets
extends RefCounted # Provider `wall_clock`: wallclock.c's face, hands and AM/PM plates, for Ruby, Sapphire and Emerald.

const LZ: int = Gen3Assets.LZ
const TABLE: Dictionary = {
	"face_tiles": [LZ, 0xE8F1B8, 0xE8F1B8, 0, 0, 0xDCC05C],
	"face_set": [LZ, 0xE954B0, 0xE954B0, 0, 0, 0xDCC648],
	"face_view": [LZ, 0xE95774, 0xE95774, 0, 0, 0xDCC908],
	"palette_0": [0x20, 0xE8F804, 0xE8F804, 0, 0, 0xDCC01C],
	"palette_1": [0x20, 0xE8F824, 0xE8F824, 0, 0, 0xDCC03C],
	"hands": [LZ, 0x3F7830, 0x3F788C, 0, 0, 0x5B1F58],
	"hand_offsets": [0x2D0, 0x3F7B74, 0x3F7BD0, 0, 0, 0x5B22D0],
	"label_palette": [8, 0, 0, 0, 0, 0x5B21D4],
}
