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
	&"side_effect_scripts": { ## Which subscript each side effect of a move runs.
		RomRegistry.DIAMOND: [11, 0x0225E4C8, 580, 0x00000000],
		RomRegistry.PEARL: [11, 0x0225E4C8, 580, 0x00000000],
		RomRegistry.PLATINUM: [16, 0x0226EE24, 580, 0x00000000],
		RomRegistry.HEARTGOLD: [12, 0x0226CDCC, 580, 0x00000000],
		RomRegistry.SOULSILVER: [12, 0x0226CDCC, 580, 0x00000000],
	},
	&"pickup_items": { ## Items a Pokémon with Pickup finds, 9 for each ten levels, then the rare ones, 2 for each.
		RomRegistry.DIAMOND: [11, 0x0225DD24, 36, 0x00120011],
		RomRegistry.PEARL: [11, 0x0225DD24, 36, 0x00120011],
		RomRegistry.PLATINUM: [16, 0x0226E66C, 36, 0x00120011],
		RomRegistry.HEARTGOLD: [12, 0x0226C404, 36, 0x00120011],
		RomRegistry.SOULSILVER: [12, 0x0226C404, 36, 0x00120011],
	},
	&"pickup_rare_items": {
		RomRegistry.DIAMOND: [11, 0x0225DC48, 22, 0x005C0019],
		RomRegistry.PEARL: [11, 0x0225DC48, 22, 0x005C0019],
		RomRegistry.PLATINUM: [16, 0x0226E590, 22, 0x005C0019],
		RomRegistry.HEARTGOLD: [12, 0x0226C30C, 22, 0x005C0019],
		RomRegistry.SOULSILVER: [12, 0x0226C30C, 22, 0x005C0019],
	},
	&"trainer_prizes": { ## A byte for each trainer class; HeartGold lists pairs of a class and its prize.
		RomRegistry.DIAMOND: [11, 0x0225FF20, 98, 0x04040000],
		RomRegistry.PEARL: [11, 0x0225FF20, 98, 0x04040000],
		RomRegistry.PLATINUM: [16, 0x02270B20, 105, 0x04040000],
		RomRegistry.HEARTGOLD: [12, 0x0226C4C4, 516, 0x00000000],
		RomRegistry.SOULSILVER: [12, 0x0226C4C4, 516, 0x00000000],
	},
	&"trainer_ai": { ## `gTrainerAITable`, a file of its own on the other three.
		RomRegistry.HEARTGOLD: [10, 0x02220AAC, 42428, 0x00000020],
		RomRegistry.SOULSILVER: [10, 0x02220AAC, 42428, 0x00000020],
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
	&"gb_songs": { ## Sequence pairs, a song and its Game Boy version, for `GBSounds_GetGBSeqNoByDSSeqNo`.
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020F5730, 544, 0x04C203EC],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020F5730, 544, 0x04C203EC],
	},
	&"field_cameras": {
		RomRegistry.DIAMOND: [5, 0x021F6608, 384, 0x0029AEC1],
		RomRegistry.PEARL: [5, 0x021F6608, 384, 0x0029AEC1],
		RomRegistry.PLATINUM: [5, 0x021F8AE4, 408, 0x0029AEC1],
		RomRegistry.HEARTGOLD: [1, 0x02206478, 612, 0x0029AEC1],
		RomRegistry.SOULSILVER: [1, 0x02206478, 612, 0x0029AEC1],
	},
	&"object_sprites": {
		RomRegistry.DIAMOND: [5, 0x021FA0AC, 3008, 0x00000000],
		RomRegistry.PEARL: [5, 0x021FA0AC, 3008, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FC9B4, 3528, 0x00000000],
		RomRegistry.HEARTGOLD: [1, 0x022074A8, 5412, 0x00000001],
		RomRegistry.SOULSILVER: [1, 0x022074A8, 5412, 0x00000001],
	},
	&"object_details": {
		RomRegistry.DIAMOND: [5, 0x021F9A9C, 1552, 0x00000000],
		RomRegistry.PEARL: [5, 0x021F9A9C, 1552, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FC194, 2080, 0x00000000],
		RomRegistry.HEARTGOLD: [1, 0x02206D00, 20, 0x09110891],
		RomRegistry.SOULSILVER: [1, 0x02206D00, 20, 0x09110891],
	},
	&"object_kinds": {
		RomRegistry.DIAMOND: [5, 0x021FAC6C, 6016, 0x00000000],
		RomRegistry.PEARL: [5, 0x021FAC6C, 6016, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FD77C, 7056, 0x00000000],
		RomRegistry.HEARTGOLD: [1, 0x02207318, 192, 0x00000000],
		RomRegistry.SOULSILVER: [1, 0x02207318, 192, 0x00000000],
	},
	&"object_motions": {
		RomRegistry.DIAMOND: [5, 0x021F8D44, 828, 0x00000000],
		RomRegistry.PEARL: [5, 0x021F8D44, 828, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FB104, 876, 0x00000000],
		RomRegistry.HEARTGOLD: [1, 0x02206EA4, 936, 0x00000000],
		RomRegistry.SOULSILVER: [1, 0x02206EA4, 936, 0x00000000],
	},
	&"object_models": {
		RomRegistry.DIAMOND: [5, 0x021F9094, 80, 0x00000000],
		RomRegistry.PEARL: [5, 0x021F9094, 80, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FB484, 152, 0x00000000],
		RomRegistry.HEARTGOLD: [1, 0x02207294, 56, 0x010A0000],
		RomRegistry.SOULSILVER: [1, 0x02207294, 56, 0x010A0000],
	},
	&"object_sequences": {
		RomRegistry.DIAMOND: [5, 0x021F90E4, 176, 0x00000000],
		RomRegistry.PEARL: [5, 0x021F90E4, 176, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FB5BC, 192, 0x00000000],
		RomRegistry.HEARTGOLD: [1, 0x022072CC, 76, 0x01180000],
		RomRegistry.SOULSILVER: [1, 0x022072CC, 76, 0x01180000],
	},
	&"object_places": {
		RomRegistry.PLATINUM: [5, 0x021FB51C, 160, 0x0000005B],
		RomRegistry.HEARTGOLD: [1, 0x022073D8, 208, 0x000000B7],
		RomRegistry.SOULSILVER: [1, 0x022073D8, 208, 0x000000B7],
	},
	&"object_shades": {
		RomRegistry.DIAMOND: [6, 0x0225189C, 20, 0x0000E000],
		RomRegistry.PEARL: [6, 0x022518A8, 20, 0x0000E000],
		RomRegistry.PLATINUM: [5, 0x02200284, 20, 0x0000E000],
		RomRegistry.HEARTGOLD: [1, 0x02208EB4, 20, 0x0000E000],
		RomRegistry.SOULSILVER: [1, 0x02208EB4, 20, 0x0000E000],
	},
	&"object_shade_sizes": {
		RomRegistry.DIAMOND: [6, 0x0225190C, 60, 0x00001000],
		RomRegistry.PEARL: [6, 0x02251918, 60, 0x00001000],
		RomRegistry.PLATINUM: [5, 0x022002E4, 60, 0x00001000],
		RomRegistry.HEARTGOLD: [1, 0x02208F38, 60, 0x00001000],
		RomRegistry.SOULSILVER: [1, 0x02208F38, 60, 0x00001000],
	},
	&"object_effects": {
		RomRegistry.DIAMOND: [6, 0x02251A74, 24, 0x00000045],
		RomRegistry.PEARL: [6, 0x02251A80, 24, 0x00000045],
		RomRegistry.PLATINUM: [5, 0x02200230, 72, 0x0000005B],
		RomRegistry.HEARTGOLD: [1, 0x02208E30, 96, 0x000000B7],
		RomRegistry.SOULSILVER: [1, 0x02208E30, 96, 0x000000B7],
	},
	&"ground_pictures": { ## Diamond's eleven names of ground textures that move, then pointers to them.
		RomRegistry.DIAMOND: [5, 0x021FD228, 148, 0x00616573],
		RomRegistry.PEARL: [5, 0x021FD228, 148, 0x00616573],
	},
	&"tile_flags": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F5C14, 256, 0x02020000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F5C14, 256, 0x02020000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020ED8C4, 256, 0x02020000],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FCA74, 256, 0x02020000],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FCA74, 256, 0x02020000],
	},
	&"hidden_items": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F2DB4, 1832, 0x0001006F],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F2DB4, 1832, 0x0001006F],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EA378, 2056, 0x02010029],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FA558, 1848, 0x00010011],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FA558, 1848, 0x00010011],
	},
	&"naming_keys": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F9DDE, 646, 0x00E400E3],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F9DDE, 646, 0x00E400E3],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F258E, 646, 0x00E400E3],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x02101DF2, 646, 0x00E400E3],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x02101DF2, 646, 0x00E400E3],
	},
	&"spawns": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F2224, 320, 0x0008019E],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F2224, 320, 0x0008019E],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020E97B4, 320, 0x0008019E],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020F9E80, 540, 0x003F030B],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020F9E80, 540, 0x003F030B],
	},
	&"eye_music": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F4718, 316, 0x04500007],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F4718, 316, 0x04500007],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EC3E0, 316, 0x04500007],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FC61C, 264, 0x04540002],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FC61C, 264, 0x04540002],
	},
	&"yearly_weather": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F2364, 1830, 0x05060002],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F2364, 1830, 0x05060002],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020E98F4, 1830, 0x05060002],
	},
	&"music_overrides": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FE454, 78, 0x09930060],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FE454, 78, 0x09930060],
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
