class_name Gen3SceneAssets
extends RefCounted # What the scenes outside the field share, by [Gen3Assets]' `scene` section, and the string reader their own providers use.

const STRING_LIMIT: int = 0x800
const TABLE: Dictionary = {
	"keypad_icons": [0x34, 0, 0, 0x1EA73C, 0x1EA718, 0x2E9D5C],
	"keypad_tiles": [0x800, 0, 0, 0x1EA770, 0x1EA74C, 0x2E9D90],
}


static func strings(rom: RomFile, game: int, rows: Dictionary, put: Callable) -> String: # Each row is one offset per [constant Gen3Assets.GAMES]; the run keeps its EOS.
	for name: String in rows:
		var at: int = int(rows[name][game])
		if at == 0:
			continue
		var size: int = Gen3Text.span(rom.id, rom.bytes(), at, STRING_LIMIT)
		if size <= 0:
			return "%s is not text at 0x%X." % [name, at]
		put.call(name, rom.slice(at, size), at)
	return ""
