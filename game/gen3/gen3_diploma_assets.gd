class_name Gen3DiplomaAssets
extends RefCounted # Provider `diploma`: diploma.c's paper, whose map holds the regional one and beside it the National one.

const LZ: int = Gen3Assets.LZ
const TABLE: Dictionary = {
	"tiles": [LZ, 0x40D2A4, 0x40D304, 0x414830, 0x41466C, 0x5E7804],
	"map": [LZ, 0x40CB68, 0x40CBC8, 0x415558, 0x415394, 0x5E70C8],
	"palette": [0x40, 0x40CB28, 0x40CB88, 0x4159C4, 0x415800, 0x5E7088],
}
