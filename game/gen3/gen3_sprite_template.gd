class_name Gen3SpriteTemplate
extends RefCounted # `struct SpriteTemplate` read out of a dump into a plain Dictionary, its animation tables followed.

const BYTES: int = 24
const TABLE_LIMIT: int = 24 # A pointer table's length is stored nowhere: reading stops at the first word that is no pointer.
const COMMAND_LIMIT: int = 64
const SIZES: Array = [ # `sSpriteDimensions` by OAM shape and size, in pixels.
	[Vector2i(8, 8), Vector2i(16, 16), Vector2i(32, 32), Vector2i(64, 64)],
	[Vector2i(16, 8), Vector2i(32, 8), Vector2i(32, 16), Vector2i(64, 32)],
	[Vector2i(8, 16), Vector2i(8, 32), Vector2i(16, 32), Vector2i(32, 64)],
]


static func read(rom: RomFile, at: int) -> Dictionary: # Empty where [param at] holds no template.
	if at < 0 or not rom.in_bounds(at, BYTES):
		return {}
	var oam: int = Gen3Layout.rom_offset(rom.u32le(at + 4))
	if oam < 0 or not rom.in_bounds(oam, 8):
		return {}
	var out: Dictionary = {"tile_tag": rom.u16le(at), "palette_tag": rom.u16le(at + 2), "anims": anims(rom, Gen3Layout.rom_offset(rom.u32le(at + 8))),
		"affine": affine(rom, Gen3Layout.rom_offset(rom.u32le(at + 16))), "callback": Gen3Layout.rom_offset(rom.u32le(at + 20) & ~1)}
	out.merge(oam_fields(rom.u32le(oam), rom.u16le(oam + 4)))
	return out


static func oam_fields(low: int, high: int) -> Dictionary: # `struct OamData`: attributes 0 and 1 in [param low], 2 in [param high].
	return {"affine_mode": low >> 8 & 3, "blend": low >> 10 & 3, "mosaic": low >> 12 & 1, "shape": low >> 14 & 3, "h_flip": low >> 28 & 1, "v_flip": low >> 29 & 1,
		"size": low >> 30 & 3, "tile": high & 0x3FF, "priority": high >> 10 & 3}


static func anims(rom: RomFile, table: int) -> Array: # [Gen3SpriteAnim]'s command words.
	return _table(rom, table, func(at: int) -> Array:
		var out: Array = []
		while out.size() < COMMAND_LIMIT and rom.in_bounds(at, 4):
			var word: int = rom.u32le(at)
			out.append(word)
			if word & 0xFFFF == Gen3SpriteAnim.END or word & 0xFFFF == Gen3SpriteAnim.JUMP:
				break
			at += 4
		return out)


static func affine(rom: RomFile, table: int) -> Array: # [Gen3AffineAnim]'s rows.
	return _table(rom, table, func(at: int) -> Array: return affine_sequence(rom, at))


static func affine_sequence(rom: RomFile, at: int) -> Array:
	var out: Array = []
	while out.size() < COMMAND_LIMIT and rom.in_bounds(at, 8):
		var kind: int = rom.s16le(at)
		if kind in [Gen3AffineAnim.LOOP, Gen3AffineAnim.JUMP, Gen3AffineAnim.END]:
			out.append([kind, rom.s16le(at + 2)])
		else:
			out.append([kind, rom.s16le(at + 2), rom.s8(at + 4), rom.u8(at + 5)])
		if kind == Gen3AffineAnim.END or kind == Gen3AffineAnim.JUMP:
			break
		at += 8
	return out


static func _table(rom: RomFile, table: int, sequence: Callable) -> Array:
	var out: Array = []
	while table >= 0 and out.size() < TABLE_LIMIT and rom.in_bounds(table + out.size() * 4, 4):
		var at: int = Gen3Layout.rom_offset(rom.u32le(table + out.size() * 4))
		if at < 0 or at & 3 != 0:
			break
		out.append(sequence.call(at))
	return out
