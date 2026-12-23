class_name Gen3MailAssets
extends RefCounted # The twelve letters' pictures and text colours, by [Gen3Assets].

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"rows": [0xF0, 0x3E5650, 0x3E56AC, 0x3EEA38, 0x3EE874, 0x59F2B8],
}
const DESIGNS: int = 12
const ROW_BYTES: int = 20 # Palette, tiles, map, their size, ink and shadow.
const COLORS_AT: int = 16
const PALETTE_BYTES: int = 0x20


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	var table: int = int(TABLE["rows"][game + 1])
	for design: int in DESIGNS:
		var row: int = table + design * ROW_BYTES
		for part: Array in [["palette", 0, PALETTE_BYTES], ["tiles", 1, LZ], ["map", 2, LZ]]:
			var run: PackedByteArray = Gen3Assets.pointed(rom, row, part[1], part[2])
			if run.is_empty():
				return "The %s of mail %d is not where its row says." % [part[0], design]
			put.call("%s_%d" % [part[0], design], run, row)
	return ""
