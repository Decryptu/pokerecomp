class_name Gen4Tables
extends RefCounted

## The constant tables that live in code rather than in a cartridge file. The import copies each
## into the pack as `table/<name>`. A row is `[module, RAM address, bytes, first word]`: the word
## is what [method verify] finds there on the right dump. Platinum, HeartGold and SoulSilver
## addresses are pret's `xmap` symbols; Diamond and Pearl have none and hold the same bytes.

const PREFIX: String = "table/"

const ROWS: Dictionary = {
	&"map_headers": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020EEDBC, 13416, 0x00000000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020EEDBC, 13416, 0x00000000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020E601C, 14232, 0x00000000],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020F6BE0, 12960, 0x000F00FF],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020F6BE0, 12960, 0x000F00FF],
	},
	&"item_archives": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F85B4, 3720, 0x02BB0000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F85B4, 3720, 0x02BB0000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F0CC4, 3744, 0x02C30000],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x02100194, 4296, 0x03190000],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x02100194, 4296, 0x03190000],
	},
	&"tmhm_moves": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F84EC, 200, 0x01510108],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F84EC, 200, 0x01510108],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F0BFC, 200, 0x01510108],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x021000CC, 200, 0x01510108],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x021000CC, 200, 0x01510108],
	},
	&"type_chart": {
		RomRegistry.DIAMOND: [11, 0x0225E378, 336, 0x00050500],
		RomRegistry.PEARL: [11, 0x0225E378, 336, 0x00050500],
		RomRegistry.PLATINUM: [16, 0x0226ECD4, 336, 0x00050500],
		RomRegistry.HEARTGOLD: [12, 0x0226CC7C, 336, 0x00050500],
		RomRegistry.SOULSILVER: [12, 0x0226CC7C, 336, 0x00050500],
	},
	&"spinda_spots": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020ECC10, 594, 0x211F211E],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020ECC10, 594, 0x211F211E],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020E4D90, 594, 0x211F211E],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020F59C8, 594, 0x211F211E],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020F59C8, 594, 0x211F211E],
	},
	&"icon_palettes": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F8074, 533, 0x01010100],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F8074, 533, 0x01010100],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F0780, 540, 0x01010100],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FFC10, 544, 0x01010100],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FFC10, 544, 0x01010100],
	},
	&"trainer_class_genders": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F8010, 105, 0x01000100],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F8010, 105, 0x01000100],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F0714, 105, 0x01000100],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FFB90, 128, 0x01000100],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FFB90, 128, 0x01000100],
	},
}


static func has(id: StringName, name: StringName) -> bool:
	return ROWS.has(name) and (ROWS[name] as Dictionary).has(id)


static func read(rom: NdsRom, name: StringName) -> PackedByteArray:
	var row: Array = ROWS[name][rom.rom.id]
	return rom.at(int(row[0]), int(row[1]), int(row[2]))


## The first table that is not where its row says, or "".
static func verify(rom: NdsRom) -> String:
	for name: StringName in ROWS:
		if not has(rom.rom.id, name):
			continue
		var bytes: PackedByteArray = read(rom, name)
		bytes.resize(maxi(bytes.size(), 4))
		if bytes.decode_u32(0) != int(ROWS[name][rom.rom.id][3]):
			return String(name)
	return ""
