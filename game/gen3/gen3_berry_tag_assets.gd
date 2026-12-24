class_name Gen3BerryTagAssets
extends RefCounted # Hoenn's berry tags: the sheet, every berry's picture and what `gBerries` says of it, by [Gen3Assets].

const LZ: int = 0 # [constant Gen3Assets.LZ].
const TABLE: Dictionary = {
	"tiles": [LZ, 0xE783FC, 0xE783FC, 0, 0, 0xD9BB44],
	"palette": [LZ, 0xE7883C, 0xE7883C, 0, 0, 0xD9BEF0],
	"paper_map": [LZ, 0xE788E4, 0xE788E4, 0, 0, 0xD9BF98],
	"cover_map": [LZ, 0xE78A84, 0xE78A84, 0, 0, 0xD9C13C],
	"circle": [LZ, 0xE78BB4, 0xE78BB4, 0, 0, 0xD9C24C],
	"text_palette": [0x20, 0, 0, 0, 0, 0x5EFD00],
	"berries": [0x4B4, 0x3CD2E8, 0x3CD344, 0, 0, 0x58A670],
}
const COUNT: int = 43
const ROW_BYTES: int = 0x1C # `struct Berry`.
const NAME_BYTES: int = 7
const FIRMNESS_AT: int = 7
const SIZE_AT: int = 8
const LINES_AT: int = 12 # Two pointers.
const FLAVORS_AT: int = 21
const LINE_LIMIT: int = 0x80
const PICTURES: Array[int] = [0x3C1E38, 0x3C1E94, 0, 0, 0x57FC94] # `CompressedTilesPal` rows.


static func extra(rom: RomFile, game: int, put: Callable) -> String:
	if PICTURES[game] == 0:
		return ""
	var berries: int = int(TABLE["berries"][game + 1])
	for berry: int in COUNT:
		for part: Array in [["picture", 0], ["colors", 1]]:
			var run: PackedByteArray = Gen3Assets.pointed(rom, PICTURES[game] + berry * 8, part[1], LZ)
			if run.is_empty():
				return "The %s of berry %d is not where its row says." % [part[0], berry]
			put.call("%s_%d" % [part[0], berry], run, PICTURES[game] + berry * 8)
		var text := PackedByteArray()
		for line: int in 2:
			var at: int = Gen3Layout.rom_offset(rom.u32le(berries + berry * ROW_BYTES + LINES_AT + line * 4))
			if at < 0:
				return "Berry %d has no words." % berry
			text.append_array(rom.slice(at, Gen3Text.span(rom.id, rom.bytes(), at, LINE_LIMIT)))
		put.call("lines_%d" % berry, text, berries + berry * ROW_BYTES)
	return ""
