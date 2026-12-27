class_name Gen4Tables
extends RefCounted

## The constant tables that live in code rather than in a cartridge file. The import copies each
## into the pack as `table/<name>`. A row is `[module, RAM address, bytes, first word]`: the word
## is what [method verify] finds there on the right dump. Platinum, HeartGold and SoulSilver
## addresses are pret's `xmap` symbols; Diamond and Pearl have none and hold the same bytes.

const PREFIX: String = "table/"

const ROWS: Dictionary = {
	&"tower_pools": { ## The Battle Tower's four spare items, then the first and last trainer of eight rounds, and again for a round's seventh.
		RomRegistry.DIAMOND: [6, 0x02250C68, 72, 0x009D00D5],
		RomRegistry.PEARL: [6, 0x02250C74, 72, 0x009D00D5],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EBD50, 72, 0x009D00D5],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FBFA4, 72, 0x009D00D5],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FBFA4, 72, 0x009D00D5],
	},
	&"place_pictures": { ## `sMapPreviewGraphicData`, as [Gen4PlacePicture] reads it.
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x0210FAE8, 1500, 0x0000007B],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x0210FAE8, 1500, 0x0000007B],
	},
	&"trainer_house": { ## The Trainer House's host: three sentences and his `TrainerHouseSet`.
		RomRegistry.HEARTGOLD: [25, 0x02259D84, 408, 0xFF040300],
		RomRegistry.SOULSILVER: [25, 0x02259D84, 408, 0xFF040300],
	},
	&"tower_people": { ## A trainer class and its people's picture, 63 times.
		RomRegistry.DIAMOND: [6, 0x02250CDA, 252, 0x008D005A],
		RomRegistry.PEARL: [6, 0x02250CE6, 252, 0x008D005A],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EBD98, 252, 0x008D005A],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FBFEC, 252, 0x008D005A],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FBFEC, 252, 0x008D005A],
	},
	&"hall_trainers": { ## The Battle Hall's trainer classes: four for each square of its grid, then eight for each rank.
		RomRegistry.PLATINUM: [104, 0x0224038C, 304, 0x00150014],
		RomRegistry.HEARTGOLD: [80, 0x0223C608, 304, 0x00150014],
		RomRegistry.SOULSILVER: [80, 0x0223C608, 304, 0x00150014],
	},
	&"hall_milestones": { ## What the Battle Hall's record keeper pays: `{wins of all species, points}`.
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EC078, 376, 0x0000000A],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FC22C, 376, 0x0000000A],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FC22C, 376, 0x0000000A],
	},
	&"castle_items": { ## What the Battle Castle rents besides Berries: 27 items, then their prices in Castle Points.
		RomRegistry.PLATINUM: [107, 0x02249F84, 108, 0x00D900DD],
		RomRegistry.HEARTGOLD: [83, 0x02247EE0, 108, 0x00D900DD],
		RomRegistry.SOULSILVER: [83, 0x02247EE0, 108, 0x00D900DD],
	},
	&"castle_berries": { ## The same of its 32 Berries.
		RomRegistry.PLATINUM: [107, 0x0224A02C, 128, 0x00960095],
		RomRegistry.HEARTGOLD: [83, 0x02247F88, 128, 0x00960095],
		RomRegistry.SOULSILVER: [83, 0x02247F88, 128, 0x00960095],
	},
	&"arcade_prizes": { ## What the Battle Arcade hands out by the round's height, where its battle room shows each side's Pokémon, and the tiles, map and colours of each event's screen, see [Gen4FrontierArcade].
		RomRegistry.PLATINUM: [104, 0x0223FB08, 370, 0x00960095],
		RomRegistry.HEARTGOLD: [80, 0x0223BEA8, 370, 0x00960095],
		RomRegistry.SOULSILVER: [80, 0x0223BEA8, 370, 0x00960095],
	},
	&"arcade_board": { ## How its roulette is filled.
		RomRegistry.PLATINUM: [108, 0x0224367C, 188, 0x050A1015],
		RomRegistry.HEARTGOLD: [84, 0x0223F900, 188, 0x050A1015],
		RomRegistry.SOULSILVER: [84, 0x0223F900, 188, 0x050A1015],
	},
	&"factory_pools": { ## The Battle Factory's and the Castle's trainers of eight rounds, then ten rows each of the rentals at level 100, both sides' at 50, and the trainers' at 100: `{trainers below, first set, last set, ivs, may be bettered}`.
		RomRegistry.PLATINUM: [104, 0x022401FC, 304, 0x00630000],
		RomRegistry.HEARTGOLD: [80, 0x0223C478, 304, 0x00630000],
		RomRegistry.SOULSILVER: [80, 0x0223C478, 304, 0x00630000],
	},
	&"frontier_scenes": { ## Seventeen rooms, 40 bytes each, see [Gen4FrontierRoom].
		RomRegistry.PLATINUM: [104, 0x0223F394, 680, 0x00000000],
		RomRegistry.HEARTGOLD: [80, 0x0223B724, 680, 0x00000000],
		RomRegistry.SOULSILVER: [80, 0x0223B724, 680, 0x00000000],
	},
	&"voltorb_flip": { ## Its boards and how likely each is, see [Gen4VoltorbFlip].
		RomRegistry.HEARTGOLD: [122, 0x021E964C, 960, 0x33010306],
		RomRegistry.SOULSILVER: [122, 0x021E964C, 960, 0x33010306],
	},
	&"alph_puzzles": { ## The four boards of the Ruins of Alph, see [Gen4AlphPuzzle].
		RomRegistry.HEARTGOLD: [110, 0x021E6EC4, 144, 0x00000000],
		RomRegistry.SOULSILVER: [110, 0x021E6EC4, 144, 0x00000000],
	},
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
	&"ball_effects": { ## By ball: `[particle file, emitters]`, then `[file, the emitter it leaves out, emitters]` for a capture, then the ball's four `batt_obj` members.
		RomRegistry.DIAMOND: [8, 0x0222D208, 720, 0x00000001],
		RomRegistry.PEARL: [8, 0x0222D208, 720, 0x00000001],
		RomRegistry.PLATINUM: [12, 0x0223AD70, 720, 0x00000001],
		RomRegistry.HEARTGOLD: [7, 0x0223738C, 1008, 0x00000001],
		RomRegistry.SOULSILVER: [7, 0x0223738C, 1008, 0x00000001],
	},
	&"trainer_ai": { ## `gTrainerAITable`. Platinum's `tr_ai_seq` is Diamond's, left over.
		RomRegistry.PLATINUM: [14, 0x022248A4, 42428, 0x00000020],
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
	&"berry_pictures": {
		RomRegistry.DIAMOND: [5, 0x021F9194, 768, 0x00001001],
		RomRegistry.PEARL: [5, 0x021F9194, 768, 0x00001001],
		RomRegistry.PLATINUM: [5, 0x021FB67C, 768, 0x00001001],
	},
	&"object_renderers": {
		RomRegistry.DIAMOND: [5, 0x021F9494, 1544, 0x00000000],
		RomRegistry.PEARL: [5, 0x021F9494, 1544, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FB97C, 2072, 0x00000000],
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
	&"roamer_neighbours": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F74D4, 348, 0x00010002],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F74D4, 348, 0x00010002],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EFBB8, 348, 0x00010002],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FE55C, 574, 0x00010002],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FE55C, 574, 0x00010002],
	},
	&"roamer_routes": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F7460, 116, 0x00000156],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F7460, 116, 0x00000156],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EFB44, 116, 0x00000156],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FE4B8, 164, 0x00000021],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FE4B8, 164, 0x00000021],
	},
	&"swarm_maps": {
		RomRegistry.DIAMOND: [6, 0x02251340, 112, 0x00000156],
		RomRegistry.PEARL: [6, 0x0225134C, 112, 0x00000156],
		RomRegistry.PLATINUM: [6, 0x02249090, 88, 0x00000156],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x02108F4C, 80, 0x00000009],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x02108F4C, 80, 0x00000009],
	},
	&"egg_moves": {
		RomRegistry.DIAMOND: [5, 0x021F7B48, 3820, 0x00714E21],
		RomRegistry.PEARL: [5, 0x021F7B48, 3820, 0x00714E21],
		RomRegistry.PLATINUM: [5, 0x021F9FA2, 3820, 0x00714E21],
	},
	&"boulder_holes": {
		RomRegistry.HEARTGOLD: [1, 0x02206A14, 40, 0x000B00ED],
		RomRegistry.SOULSILVER: [1, 0x02206A14, 40, 0x000B00ED],
	},
	&"mart_common": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F4218, 76, 0x00010004],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F4218, 76, 0x00010004],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EBAFC, 76, 0x00010004],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FBF22, 76, 0x00010004],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FBF22, 76, 0x00010004],
	},
	&"mart_lists": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F40A0, 376, 0x000B008E],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F40A0, 376, 0x000B008E],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EB978, 388, 0x000E0092],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FBA54, 1230, 0x000E0092],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FBA54, 1230, 0x000E0092],
	},
	&"mart_specialties": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x02105E10, 76, 0x020F40A6],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x02105E18, 76, 0x020F40A6],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x02100B1C, 80, 0x020EB978],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x0210FA3C, 120, 0x020FBA54],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x0210FA3C, 120, 0x020FBA54],
	},
	&"mart_decor": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x02105DEC, 8, 0x020F410C],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x02105DF4, 8, 0x020F410C],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x02100AF8, 8, 0x020EB9F0],
	},
	&"mart_seals": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x02105DF4, 28, 0x020F4192],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x02105DFC, 28, 0x020F4192],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x02100B00, 28, 0x020EBA76],
	},
	&"mart_corner_right": { ## The Battle Frontier's Exchange Service Corner, each clerk's list.
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EABB8, 32, 0x0190014D],
	},
	&"mart_corner_left": {
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EAC20, 54, 0x0031002E],
	},
	&"mart_battle_points": { ## Item and price, 41 times.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F433E, 164, 0x0001002E],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F433E, 164, 0x0001002E],
		RomRegistry.PLATINUM: [7, 0x0224F3F8, 164, 0x0001002E],
	},
	&"mart_athlete": { ## Pointers into `mart_lists`, by weekday, then again with the National Pokédex.
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x0210FA04, 56, 0x020FBC82],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x0210FA04, 56, 0x020FBC82],
	},
	&"mart_data_cards": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x0210F9D4, 20, 0x020FBCBA],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x0210F9D4, 20, 0x020FBCBA],
	},
	&"seal_types": { ## `sealTypeValues`: ten bytes a seal, its price at 6 and its description's number at 8.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020FCAE8, 810, 0x250000B8],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020FCAE8, 810, 0x250000B8],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F64D0, 810, 0x250000B8],
	},
	&"geonet": { ## The regions' numbers in lists, a record for each list, then the countries', as [Gen4Geonet] reads them.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020FD728, 877, 0x05020301],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020FD728, 877, 0x05020301],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F6E10, 877, 0x05020301],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x021065D4, 877, 0x05020301],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x021065D4, 877, 0x05020301],
	},
	&"mining_objects": { ## The shapes of what lies in the Underground's walls, then `sMiningObjects`, as [Gen4Mining] reads them.
		RomRegistry.DIAMOND: [18, 0x02250870, 2404, 0x78786F78],
		RomRegistry.PEARL: [18, 0x02250870, 2404, 0x78786F78],
		RomRegistry.PLATINUM: [23, 0x02256BF0, 2404, 0x78786F78],
	},
	&"treasure_items": { ## `sMiningItems`: the item each treasure of the Underground is in the bag.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x02105C74, 98, 0x006F006E],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x02105C7C, 98, 0x006F006E],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x02100920, 98, 0x006F006E],
	},
	&"treasure_prices": { ## `sTreasurePrices`: the sphere's type, its smallest and its largest size, three bytes for each thing dug up.
		RomRegistry.DIAMOND: [18, 0x02250694, 180, 0x00000000],
		RomRegistry.PEARL: [18, 0x02250694, 180, 0x00000000],
		RomRegistry.PLATINUM: [23, 0x02256A00, 180, 0x00000000],
	},
	&"trap_prices": { ## `sTrapPrices`, the same for each trap.
		RomRegistry.DIAMOND: [18, 0x02250748, 102, 0x04000000],
		RomRegistry.PEARL: [18, 0x02250748, 102, 0x04000000],
		RomRegistry.PLATINUM: [23, 0x02256AB4, 102, 0x04000000],
	},
	&"underground_vendors": { ## `sUndergroundVendors`: three halfwords each, what it deals in and its square; see [Gen4UndergroundTrade].
		RomRegistry.DIAMOND: [18, 0x022512A0, 120, 0x00480000],
		RomRegistry.PEARL: [18, 0x022512A0, 120, 0x00480000],
		RomRegistry.PLATINUM: [23, 0x02257674, 120, 0x00480000],
	},
	&"goods": { ## `sGoodData`: 28 bytes a decoration of the Underground, its price at 16.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F48CC, 3892, 0x00000000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F48CC, 3892, 0x00000000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EC598, 3892, 0x00000000],
	},
	&"fossils": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F450C, 28, 0x008E0067],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F450C, 28, 0x008E0067],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EBFFC, 28, 0x008E0067],
		RomRegistry.HEARTGOLD: [21, 0x022599F0, 28, 0x008E0067],
		RomRegistry.SOULSILVER: [21, 0x022599F0, 28, 0x008E0067],
	},
	&"corner_prizes": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F4528, 76, 0x03E800FB],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F4528, 76, 0x03E800FB],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EC018, 76, 0x03E800FB],
	},
	&"tutor_moves": {
		RomRegistry.PLATINUM: [5, 0x02200CE4, 456, 0x04020123],
		RomRegistry.HEARTGOLD: [1, 0x022093E0, 208, 0x00280123],
		RomRegistry.SOULSILVER: [1, 0x022093E0, 208, 0x00280123],
	},
	&"tutor_learnsets": {
		RomRegistry.PLATINUM: [5, 0x02200EAC, 2525, 0x08102006],
	},
	&"amity_gifts": {
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EBF64, 32, 0x00AF00B0],
	},
	&"amity_finds": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F4494, 120, 0x00050000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F4494, 120, 0x00050000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EBF84, 120, 0x00050000],
	},
	&"honey_trees": {
		RomRegistry.DIAMOND: [5, 0x021FC650, 84, 0x0000015B],
		RomRegistry.PEARL: [5, 0x021FC650, 84, 0x0000015B],
		RomRegistry.PLATINUM: [5, 0x021FF5B4, 84, 0x0000015B],
	},
	&"rematches": {
		RomRegistry.DIAMOND: [5, 0x021F691C, 2880, 0x000E000E],
		RomRegistry.PEARL: [5, 0x021F691C, 2880, 0x000E000E],
		RomRegistry.PLATINUM: [5, 0x021F8E48, 2880, 0x000E000E],
	},
	&"footprints": {
		RomRegistry.DIAMOND: [5, 0x021FCA00, 1976, 0x00000000],
		RomRegistry.PEARL: [5, 0x021FCA00, 1976, 0x00000000],
		RomRegistry.PLATINUM: [5, 0x021FFA54, 1976, 0x00000000],
	},
	&"safari_views": { ## How far off and around what point the camera shows each object of the Safari Zone.
		RomRegistry.HEARTGOLD: [108, 0x021EA9E4, 192, 0x00000115],
		RomRegistry.SOULSILVER: [108, 0x021EA9E4, 192, 0x00000115],
	},
	&"tree_apricorns": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020F6784, 31, 0x04020507],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020F6784, 31, 0x04020507],
	},
	&"smash_items_alph": {
		RomRegistry.HEARTGOLD: [1, 0x02209604, 16, 0x004A0048],
		RomRegistry.SOULSILVER: [1, 0x02209604, 16, 0x004B0049],
	},
	&"smash_items": {
		RomRegistry.HEARTGOLD: [1, 0x02209614, 16, 0x001C0027],
		RomRegistry.SOULSILVER: [1, 0x02209614, 16, 0x001C0027],
	},
	&"smash_items_cliff": {
		RomRegistry.HEARTGOLD: [1, 0x02209624, 16, 0x00580027],
		RomRegistry.SOULSILVER: [1, 0x02209624, 16, 0x00580027],
	},
	&"phone_texts": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x0210847C, 150, 0x02CC0298],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x0210847C, 150, 0x02CC0298],
	},
	&"follower_forms": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FE8D4, 986, 0x00000000],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FE8D4, 986, 0x00000000],
	},
	&"follower_females": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FECAE, 986, 0x00000000],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FECAE, 986, 0x00000000],
	},
	&"athlete_pictures": { ## The map picture of each of the hundred opponents of the Pokéathlon.
		RomRegistry.HEARTGOLD: [96, 0x0221AA20, 200, 0x013F0140],
		RomRegistry.SOULSILVER: [96, 0x0221AA20, 200, 0x013F0140],
	},
	&"athletic_lamps": { ## Where Lamp Jump's lamps are, in tiles of both screens.
		RomRegistry.HEARTGOLD: [96, 0x0221C21C, 116, 0x00080010],
		RomRegistry.SOULSILVER: [96, 0x0221C21C, 116, 0x00080010],
	},
	&"athletic_hurdles": { ## How high Hurdle Dash's jumps are, step by step, by stars: up, then down.
		RomRegistry.HEARTGOLD: [96, 0x0221C55C, 90, 0xFCFCFCFC],
		RomRegistry.SOULSILVER: [96, 0x0221C55C, 90, 0xFCFCFCFC],
	},
	&"athletic_balls": { ## How fast Goal Roll's balls are, step by step, by stars: after a dash, then after a walk.
		RomRegistry.HEARTGOLD: [96, 0x0221D514, 300, 0x05060707],
		RomRegistry.SOULSILVER: [96, 0x0221D514, 300, 0x05060707],
	},
	&"athletic_circles": { ## Circle Push's fifteen arrangements, each four times a kind and a place.
		RomRegistry.HEARTGOLD: [96, 0x0221BE14, 480, 0x00000003],
		RomRegistry.SOULSILVER: [96, 0x0221BE14, 480, 0x00000003],
	},
	&"athletic_discs": { ## Where Disc Catch's twelve Pokémon stand, team by team.
		RomRegistry.HEARTGOLD: [96, 0x0221CFBC, 48, 0x00280028],
		RomRegistry.SOULSILVER: [96, 0x0221CFBC, 48, 0x00280028],
	},
	&"follower_models": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FF088, 988, 0x00000000],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FF088, 988, 0x00000000],
	},
	&"battle_songs": {
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F457C, 124, 0x045D000C],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F457C, 124, 0x045D000C],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EC208, 140, 0x045D000C],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FC40A, 180, 0x045E000C],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FC40A, 180, 0x045E000C],
	},
	&"battle_classes": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FC3CA, 64, 0x04430042],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FC3CA, 64, 0x04430042],
	},
	&"battle_species": {
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FC3B4, 22, 0x5CF458F3],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FC3B4, 22, 0x5CF458F3],
	},
	&"performance_members": { ## `sPokeathlonPerformanceArcIdxs`: by species, the member of `performance` with how its first form does in the Pokéathlon.
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FF7B4, 988, 0x00000000],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FF7B4, 988, 0x00000000],
	},
	&"performance_natures": { ## `sPokeathlonPerformanceNatureMods`: five signed bytes a nature.
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x020FF6B6, 125, 0x0000000A],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x020FF6B6, 125, 0x0000000A],
	},
	&"ribbons": { ## `sRibbonDataTable`: 12 bytes each, the Pokémon data asked for, picture, palette, name and description.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020FB788, 960, 0x00000062],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020FB788, 960, 0x00000062],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F51AC, 960, 0x00000062],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x02105028, 960, 0x00000062],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x02105028, 960, 0x00000062],
	},
	&"contest_effects": { ## `sContestEffects`: 26 bytes each, the third half word being the appeal.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020FBC68, 624, 0x00000000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020FBC68, 624, 0x00000000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F568C, 624, 0x00000000],
	},
	&"contest_voltage": { ## `Unk_ov17_022539C8`: a signed byte for each kind of contest and type of move.
		RomRegistry.DIAMOND: [12, 0x022454E4, 25, 0xF6F6000A],
		RomRegistry.PEARL: [12, 0x022454E4, 25, 0xF6F6000A],
		RomRegistry.PLATINUM: [17, 0x022539C8, 25, 0xF6F6000A],
	},
	&"contest_hints": { ## `Unk_ov17_02253C30`: what the opponents weigh in the acting round, as [Gen4ContestActingAi] reads it.
		RomRegistry.DIAMOND: [12, 0x0224574C, 1980, 0x01F01401],
		RomRegistry.PEARL: [12, 0x0224574C, 1980, 0x01F01401],
		RomRegistry.PLATINUM: [17, 0x02253C30, 1980, 0x01F01401],
	},
	&"contest_songs": { ## `Unk_ov17_02253084`: the dances' songs, as [Gen4ContestDance] reads them.
		RomRegistry.DIAMOND: [12, 0x02244BE8, 24, 0x00780499],
		RomRegistry.PEARL: [12, 0x02244BE8, 24, 0x00780499],
		RomRegistry.PLATINUM: [17, 0x02253084, 84, 0x00780499],
	},
	&"contest_dances": { ## `Unk_ov17_0225312C`: by rank and kind of contest, the song and its metre, a word each.
		RomRegistry.PLATINUM: [17, 0x0225312C, 160, 0x00000000],
	},
	&"contest_step_tints": { ## `Unk_ov17_022546DC`: the colour each way gives the dance's stage and how much of it, a half word each.
		RomRegistry.DIAMOND: [12, 0x0224620C, 24, 0x00000000],
		RomRegistry.PEARL: [12, 0x0224620C, 24, 0x00000000],
		RomRegistry.PLATINUM: [17, 0x022546DC, 24, 0x00000000],
	},
	&"contest_sparks": { ## `Unk_ov17_02254938`: where along the timeline a step's particles are, by half beat.
		RomRegistry.DIAMOND: [12, 0x0224637C, 132, 0xFFFF8A08],
		RomRegistry.PEARL: [12, 0x0224637C, 132, 0xFFFF8A08],
		RomRegistry.PLATINUM: [17, 0x02254938, 132, 0xFFFF8A08],
	},
	&"contest_sparks_in_three": { ## `Unk_ov17_022548D4`: the same for measures of twelve beats.
		RomRegistry.PLATINUM: [17, 0x022548D4, 100, 0xFFFF9104],
	},
	&"contest_button_colours": { ## The colours of a move's button, 16 for each type: tough, cute, smart, cool, beauty.
		RomRegistry.DIAMOND: [12, 0x02244FD4, 160, 0x7FFF75CD],
		RomRegistry.PEARL: [12, 0x02244FD4, 160, 0x7FFF75CD],
		RomRegistry.PLATINUM: [17, 0x022534B8, 160, 0x7FFF75CD],
	},
	&"bag_cameras": { ## `sCameraAnchors`: for either player the bag's first view and one for each pocket, 16 bytes each: three angles, distance and height.
		RomRegistry.HEARTGOLD: [15, 0x02200790, 288, 0x1420E982],
		RomRegistry.SOULSILVER: [15, 0x02200790, 288, 0x1420E982],
	},
	&"town_map_flights": { ## `sFlyLocations`: for every town on the map its map, its flag, a byte each for shape and colour, a half for the special ones and where it is drawn.
		RomRegistry.DIAMOND: [66, 0x021D990C, 400, 0x0000019B],
		RomRegistry.PEARL: [66, 0x021D990C, 400, 0x0000019B],
		RomRegistry.PLATINUM: [80, 0x021D31D8, 400, 0x0000019B],
	},
	&"gear_places": { ## `sLocationSpecs`: for each place of the Pokégear's map its map, where it is and how large, what is said of it, its picture and its blocks lit up.
		RomRegistry.HEARTGOLD: [101, 0x021F7372, 1600, 0x02130209],
		RomRegistry.SOULSILVER: [101, 0x021F7372, 1600, 0x02130209],
	},
	&"gear_flights": { ## `gMapFlypointParams`: for each place to fly to the maps that name it and are flown to, its flag, where it is, and its blocks before it was seen.
		RomRegistry.HEARTGOLD: [101, 0x021F79B4, 378, 0x00310031],
		RomRegistry.SOULSILVER: [101, 0x021F79B4, 378, 0x00310031],
	},
	&"phone_calls": { ## `gPhoneCallScriptDef`: for each thing said on the phone its line for a boy and a girl, a half of what it changes (4 bits) with a number, and another half for that.
		RomRegistry.HEARTGOLD: [101, 0x021F8B7C, 2736, 0x00000000],
		RomRegistry.SOULSILVER: [101, 0x021F8B7C, 2736, 0x00000000],
	},
	&"phone_greetings": { ## `sGreetingMsgIDs`: rows of 12 lines of bank 640, called and calling, by the time of day, for a boy and a girl.
		RomRegistry.HEARTGOLD: [101, 0x021F962C, 96, 0x03020100],
		RomRegistry.SOULSILVER: [101, 0x021F962C, 96, 0x03020100],
	},
	&"phone_chances": { ## `sGenericPhoneCallHeaders`: 16 rows of 6 bytes for each contact, eight called and eight calling: when, how likely, how it is told and which of `phone_calls`.
		RomRegistry.HEARTGOLD: [101, 0x021F968C, 7200, 0x00006400],
		RomRegistry.SOULSILVER: [101, 0x021F968C, 7200, 0x00006400],
	},
	&"phone_routes": { ## `ov101_021F86CC`: the maps the childhood friend has something to say about.
		RomRegistry.HEARTGOLD: [101, 0x021F86CC, 146, 0x000A0009],
		RomRegistry.SOULSILVER: [101, 0x021F86CC, 146, 0x000A0009],
	},
	&"phone_places": { ## `ov101_021F8760`: how far the player must be for each of them.
		RomRegistry.HEARTGOLD: [101, 0x021F8760, 73, 0x03030303],
		RomRegistry.SOULSILVER: [101, 0x021F8760, 73, 0x03030303],
	},
	&"phone_rematches": { ## `sTrainerRematchSets`: rows of six trainers, whom the phone book names first and then each time stronger.
		RomRegistry.HEARTGOLD: [26, 0x02259ACC, 768, 0x019E019E],
		RomRegistry.SOULSILVER: [26, 0x02259ACC, 768, 0x019E019E],
	},
	&"mother_gifts": { ## `sGiftBerryTable`: 17 rows of a berry from the first on, how many and the price; from 52 on `sGiftNormalTable`: 9 rows of an item, the savings it takes and the price.
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x02108340, 106, 0x24640523],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x02108340, 106, 0x24640523],
	},
	&"healthbox_parts": { ## `sHealthBoxPartsBitmap`: tiles of 32 bytes.
		RomRegistry.DIAMOND: [11, 0x0225ECE8, 2240, 0x4444441F],
		RomRegistry.PEARL: [11, 0x0225ECE8, 2240, 0x4444441F],
		RomRegistry.PLATINUM: [16, 0x0226F6AC, 2496, 0xFFFFFFFF],
		RomRegistry.HEARTGOLD: [12, 0x0226D6E0, 2496, 0xEEEEEEE3],
		RomRegistry.SOULSILVER: [12, 0x0226D6E0, 2496, 0xEEEEEEE3],
	},
	&"move_type_colours": { ## `sMovePaletteTable`: sixteen colours for Normal, for no type, then for the others from the last back to the second.
		RomRegistry.DIAMOND: [8, 0x0222A760, 608, 0x7FFF75CD],
		RomRegistry.PEARL: [8, 0x0222A760, 608, 0x7FFF75CD],
		RomRegistry.PLATINUM: [11, 0x0221F94C, 608, 0x7FFF75CD],
		RomRegistry.HEARTGOLD: [6, 0x0221BB4C, 608, 0x7FFF75CD],
		RomRegistry.SOULSILVER: [6, 0x0221BB4C, 608, 0x7FFF75CD],
	},
	&"battle_backdrops": { ## `sBackgroundColors`: for each background a colour by day, evening and night, a word each.
		RomRegistry.DIAMOND: [11, 0x0225DB88, 276, 0x00007B51],
		RomRegistry.PEARL: [11, 0x0225DB88, 276, 0x00007B51],
		RomRegistry.PLATINUM: [16, 0x0226E44C, 276, 0x00007B51],
		RomRegistry.HEARTGOLD: [12, 0x0226C1C8, 276, 0x00007B51],
		RomRegistry.SOULSILVER: [12, 0x0226C1C8, 276, 0x00007B51],
	},
	&"battler_points": { ## Where each `BATTLER_TYPE_*` stands for particles: 12 kinds of place, in perspective and flat, a VecFx32 each.
		RomRegistry.DIAMOND: [8, 0x0222C6F8, 2304, 0xFFFFDA70],
		RomRegistry.PEARL: [8, 0x0222C6F8, 2304, 0xFFFFDA70],
		RomRegistry.PLATINUM: [12, 0x0223A260, 2304, 0xFFFFDA70],
		RomRegistry.HEARTGOLD: [7, 0x0223687C, 2304, 0xFFFFDA70],
		RomRegistry.SOULSILVER: [7, 0x0223687C, 2304, 0xFFFFDA70],
	},
	&"emitter_axes": { ## `EmitterAxisConfigs` 2, 3, 6, 4, 1, 5, 7 and 8: a VecFx32 for each start and end `BATTLER_TYPE_*`.
		RomRegistry.DIAMOND: [8, 0x0222B484, 3456, 0x00000000],
		RomRegistry.PEARL: [8, 0x0222B484, 3456, 0x00000000],
		RomRegistry.PLATINUM: [12, 0x02238FEC, 3456, 0x00000000],
		RomRegistry.HEARTGOLD: [7, 0x02235620, 3456, 0x00000000],
		RomRegistry.SOULSILVER: [7, 0x02235620, 3456, 0x00000000],
	},
	&"move_backdrops": { ## `sBgNarcIndices`: characters, colours, and the map for the player's, the foe's and a contest's move.
		RomRegistry.DIAMOND: [8, 0x0222ADC0, 1160, 0x00000035],
		RomRegistry.PEARL: [8, 0x0222ADC0, 1160, 0x00000035],
		RomRegistry.PLATINUM: [12, 0x02238928, 1160, 0x00000041],
		RomRegistry.HEARTGOLD: [7, 0x02234F48, 1180, 0x0000003B],
		RomRegistry.SOULSILVER: [7, 0x02234F48, 1180, 0x0000003B],
	},
	&"stat_pictures": { ## `sStatChangeNarcMemberTable`: characters, colours and the map, twice, of what rises or falls over a battler: up, down, healed, metal.
		RomRegistry.DIAMOND: [8, 0x0222C670, 64, 0x00000030],
		RomRegistry.PEARL: [8, 0x0222C670, 64, 0x00000030],
		RomRegistry.PLATINUM: [12, 0x0223A1D8, 64, 0x0000003C],
		RomRegistry.HEARTGOLD: [7, 0x0223680C, 64, 0x00000036],
		RomRegistry.SOULSILVER: [7, 0x0223680C, 64, 0x00000036],
	},
	&"nature_motions": { ## Which of three ways a back picture moves (`sub_02014C3C`); later games keep one a species.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020ED64C, 25, 0x00000200],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020ED64C, 25, 0x00000200],
	},
	&"storage_grids": { ## Of the touch screen's eleven arrangements in the PC's boxes: where the pen presses and where the hand goes, and `ov14_021F8B10`, which pairs them by address.
		RomRegistry.HEARTGOLD: [14, 0x021F8614, 3404, 0x351E4F38],
		RomRegistry.SOULSILVER: [14, 0x021F8614, 3404, 0x351E4F38],
	},
	&"dex_fields": { ## The maps the Pokédex's lists of areas are about, by their numbers in `zukan_enc`: under the open sky, then in caves, then all of them by the alphabet.
		RomRegistry.HEARTGOLD: [18, 0x021F9954, 140, 0x003CFFFF],
		RomRegistry.SOULSILVER: [18, 0x021F9950, 140, 0x003CFFFF],
	},
	&"dex_caves": {
		RomRegistry.HEARTGOLD: [18, 0x021F98D8, 52, 0x009BFFFF],
		RomRegistry.SOULSILVER: [18, 0x021F98D4, 52, 0x009BFFFF],
	},
	&"dex_alphabet": {
		RomRegistry.HEARTGOLD: [18, 0x021F99E0, 568, 0x00000009],
		RomRegistry.SOULSILVER: [18, 0x021F99DC, 568, 0x00000009],
	},
	&"eterna_clock_walls": { ## Of Platinum's flower clock, 13 by 13 squares for each of its five states.
		RomRegistry.PLATINUM: [8, 0x0224CCE8, 845, 0x01010101],
	},
	&"eterna_fountain_walls": { ## The row of its fountains, 21 squares for each.
		RomRegistry.PLATINUM: [8, 0x0224CA5C, 105, 0x01010101],
	},
	&"canalave_walls": { ## Its four floors, 32 by 32 squares each.
		RomRegistry.DIAMOND: [6, 0x0224FC00, 4096, 0x01010101],
		RomRegistry.PEARL: [6, 0x0224FC0C, 4096, 0x01010101],
		RomRegistry.PLATINUM: [8, 0x0224D035, 4096, 0x01010101],
	},
	&"canalave_paths": { ## Its 24 platforms, 16 bytes each: the model, where each end is, the two floors.
		RomRegistry.DIAMOND: [6, 0x0224FA80, 384, 0x00000129],
		RomRegistry.PEARL: [6, 0x0224FA8C, 384, 0x00000129],
		RomRegistry.PLATINUM: [8, 0x0224CB68, 384, 0x00000129],
	},
	&"sunyshore_gears_1": { ## Eight bytes a gear.
		RomRegistry.DIAMOND: [6, 0x0224F7BC, 24, 0x000001CB],
		RomRegistry.PEARL: [6, 0x0224F7C8, 24, 0x000001CB],
		RomRegistry.PLATINUM: [8, 0x0224C788, 24, 0x000001CB],
	},
	&"sunyshore_gears_2": {
		RomRegistry.DIAMOND: [6, 0x0224F7D4, 48, 0x000001CB],
		RomRegistry.PEARL: [6, 0x0224F7E0, 48, 0x000001CB],
		RomRegistry.PLATINUM: [8, 0x0224C874, 48, 0x000001CB],
	},
	&"sunyshore_gears_3": {
		RomRegistry.DIAMOND: [6, 0x0224F978, 104, 0x000001CD],
		RomRegistry.PEARL: [6, 0x0224F984, 104, 0x000001CD],
		RomRegistry.PLATINUM: [8, 0x0224C9F4, 104, 0x000001CD],
	},
	&"sunyshore_walls_1": { ## Rectangles of four bytes that some turn of the gears shuts.
		RomRegistry.DIAMOND: [6, 0x0224F804, 48, 0x01020801],
		RomRegistry.PEARL: [6, 0x0224F810, 48, 0x01020801],
		RomRegistry.PLATINUM: [8, 0x0224C8A4, 48, 0x01020801],
	},
	&"sunyshore_walls_2": {
		RomRegistry.DIAMOND: [6, 0x0224F870, 72, 0x01020804],
		RomRegistry.PEARL: [6, 0x0224F87C, 72, 0x01020804],
		RomRegistry.PLATINUM: [8, 0x0224C954, 72, 0x01020804],
	},
	&"sunyshore_walls_3": {
		RomRegistry.DIAMOND: [6, 0x0224F9E0, 160, 0x01020804],
		RomRegistry.PEARL: [6, 0x0224F9EC, 160, 0x01020804],
		RomRegistry.PLATINUM: [8, 0x0224CAC5, 160, 0x01020804],
	},
	&"veilstone_tiles": { ## How a punching bag moves over each square.
		RomRegistry.PLATINUM: [8, 0x0224E33C, 1024, 0x01010101],
	},
	&"veilstone_bags": {
		RomRegistry.PLATINUM: [8, 0x0224C90C, 72, 0x00000003],
	},
	&"veilstone_stacks": {
		RomRegistry.PLATINUM: [8, 0x0224C99C, 88, 0x00000003],
	},
	&"veilstone_blocks": { ## Diamond's twelve that slide, eight bytes each: the model, the row, the two columns.
		RomRegistry.DIAMOND: [6, 0x0224F8B8, 96, 0x00000124],
		RomRegistry.PEARL: [6, 0x0224F8C4, 96, 0x00000124],
	},
	&"veilstone_block_walls": { ## For each column two stretches of its row, a square and a length.
		RomRegistry.DIAMOND: [6, 0x0224F918, 96, 0x010C0209],
		RomRegistry.PEARL: [6, 0x0224F924, 96, 0x010C0209],
	},
	&"veilstone_pushes": { ## Where one stands to push: the square, whether to the west, the block.
		RomRegistry.DIAMOND: [6, 0x0224F834, 56, 0x0B01140C],
		RomRegistry.PEARL: [6, 0x0224F840, 56, 0x0B01140C],
	},
	&"hearthome_beams": { ## Of the lights carried there: six sizes, then six places from the bearer, for each way.
		RomRegistry.PLATINUM: [5, 0x022007C0, 576, 0x00000C00],
	},
	&"hearthome_clues_1": { ## 0 where the clue may lie.
		RomRegistry.PLATINUM: [8, 0x0224E0A8, 120, 0x01010101],
	},
	&"hearthome_clues_2": {
		RomRegistry.PLATINUM: [8, 0x0224E120, 540, 0x01010100],
	},
	&"distortion": { ## The constants of overlay 9, which point at each other: [Gen4FieldPuzzleDistortionData].
		RomRegistry.PLATINUM: [9, 0x02251210, 10940, 0x00000018],
	},
	&"villa_furniture": { ## `sVillaFurnitures`, 24 bytes a piece: [Gen4FieldPuzzleVilla].
		RomRegistry.PLATINUM: [5, 0x0220192C, 552, 0x00010000],
	},
	&"platform_lifts": { ## `sPerMapPlatformLiftConfiguration`, 24 bytes a lift.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F7D70, 216, 0x00010000],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F7D70, 216, 0x00010000],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F03F4, 216, 0x00010000],
	},
	&"sunyshore_shut_1": { ## Four lists of walls, a word apart or more, by how far the gears have turned.
		RomRegistry.DIAMOND: [6, 0x0224F724, 30, 0x07060300],
		RomRegistry.PEARL: [6, 0x0224F730, 30, 0x07060300],
		RomRegistry.PLATINUM: [8, 0x0224C6D8, 30, 0x07040302],
	},
	&"sunyshore_shut_2": {
		RomRegistry.DIAMOND: [6, 0x0224F744, 47, 0x06050300],
		RomRegistry.PEARL: [6, 0x0224F750, 47, 0x06050300],
		RomRegistry.PLATINUM: [8, 0x0224E038, 47, 0x05040100],
	},
	&"sunyshore_shut_3": {
		RomRegistry.DIAMOND: [6, 0x02250C00, 62, 0x09050400],
		RomRegistry.PEARL: [6, 0x02250C0C, 62, 0x09050400],
		RomRegistry.PLATINUM: [8, 0x0224E068, 62, 0x0B070602],
	},
	&"berry_patches": {
		RomRegistry.DIAMOND: [52, 0x021D76F8, 472, 0x0001009B],
		RomRegistry.PEARL: [52, 0x021D76F8, 472, 0x0001009B],
		RomRegistry.PLATINUM: [57, 0x021D0FA0, 472, 0x0001009B],
	},
	&"television_commercials": { ## What each waits for, a byte.
		RomRegistry.DIAMOND: [6, 0x02252338, 29, 0x00000000],
		RomRegistry.PEARL: [6, 0x02252338, 29, 0x00000000],
		RomRegistry.PLATINUM: [6, 0x02249878, 35, 0x00000000],
	},
	&"television_patches": { ## By patch of Berries, a town on the way there and the map.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F79EE, 472, 0x01AA0002],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F79EE, 472, 0x01AA0002],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F0074, 472, 0x01AA0002],
	},
	&"television_weather": { ## The maps whose weather is reported.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x02105FBC, 10, 0x01750173],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x02105FC4, 10, 0x01750173],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x02100BA4, 10, 0x01750173],
	},
	&"television_matchups": { ## 110 times a move's type, a Pokémon's and what comes of it.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020F78A4, 330, 0x00010500],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020F78A4, 330, 0x00010500],
	},
	&"television_ribbons": { ## The ribbons that are counted, by what a Pokémon's data calls them.
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020EFDDC, 78, 0x00190066],
	},
	&"poketch_dot_art": { ## What the dot artist shows before anything is drawn: 20 rows of 24 dots, 1 to 4.
		RomRegistry.DIAMOND: [26, 0x02254DF0, 480, 0x01010101],
		RomRegistry.PEARL: [26, 0x02254DF0, 480, 0x01010101],
		RomRegistry.PLATINUM: [31, 0x02256770, 480, 0x01010101],
	},
	&"poketch_map_places": { ## Where the watch's maps show a roamer: a map, then x and y on the screen.
		RomRegistry.DIAMOND: [20, 0x022547C2, 116, 0x962F0156],
		RomRegistry.PEARL: [20, 0x022547C2, 116, 0x962F0156],
		RomRegistry.PLATINUM: [25, 0x0225612E, 116, 0x962F0156],
	},
	&"poketch_berry_places": { ## A square of the watch's map for each berry patch.
		RomRegistry.DIAMOND: [43, 0x022550B4, 236, 0x14051405],
		RomRegistry.PEARL: [43, 0x022550B4, 236, 0x14051405],
		RomRegistry.PLATINUM: [48, 0x02256A38, 236, 0x14051405],
	},
	&"safari_sets": { ## The six areas of the Safari Zone, for each last digit of a new game's number.
		RomRegistry.HEARTGOLD: [-1, 0x020F6888, 60, 0x05010700],
		RomRegistry.SOULSILVER: [-1, 0x020F6888, 60, 0x05010700],
	},
	&"spinarak_rails": { ## Azalea Gym: rails of the carts, then a list of them for each station and the stations' squares; its pointers are addresses in the overlay.
		RomRegistry.HEARTGOLD: [4, 0x0225735C, 680, 0x00100009],
		RomRegistry.SOULSILVER: [4, 0x0225735C, 680, 0x00100009],
	},
	&"platform_turns": { ## Blackthorn Gym: how far a platform turns before it hits what stands on each square around it.
		RomRegistry.HEARTGOLD: [4, 0x02257614, 76, 0x2E1E1440],
		RomRegistry.SOULSILVER: [4, 0x02257614, 76, 0x2E1E1440],
	},
	&"invisible_walls": { ## Fuchsia Gym: squares, the piece of wall seen there, and which others it hides.
		RomRegistry.HEARTGOLD: [4, 0x0225766C, 1200, 0x00000004],
		RomRegistry.SOULSILVER: [4, 0x0225766C, 1200, 0x00000004],
	},
	&"ending_strings": { ## `sEndCreditStringProps`: the lines of the credits.
		RomRegistry.DIAMOND: [84, 0x021DA764, 1290, 0x00000000],
		RomRegistry.PEARL: [84, 0x021DA764, 1290, 0x00000001],
		RomRegistry.PLATINUM: [99, 0x021D4CE4, 1422, 0x00000000],
	},
	&"credits_pages": { ## `sPageTimings`: when each page of names is shown and for how long.
		RomRegistry.HEARTGOLD: [76, 0x021E6FE8, 172, 0x00690000],
		RomRegistry.SOULSILVER: [76, 0x021E6FE8, 172, 0x00690000],
	},
	&"credits_files": { ## `sCutsceneSpriteGfxFileIds`: colours, characters, cells and sequences of each actor.
		RomRegistry.HEARTGOLD: [76, 0x021E7094, 672, 0x00000096],
		RomRegistry.SOULSILVER: [76, 0x021E7094, 672, 0x00000096],
	},
	&"credits_lines": { ## `sCreditMsgLines`: page, place and text of each line.
		RomRegistry.HEARTGOLD: [76, 0x021E7334, 2008, 0x46000000],
		RomRegistry.SOULSILVER: [76, 0x021E7334, 2008, 0x46000000],
	},
	&"credits_scenes": { ## `sCutscenes`: who plays, and from when.
		RomRegistry.HEARTGOLD: [76, 0x021E7B0C, 3200, 0x01000404],
		RomRegistry.SOULSILVER: [76, 0x021E7B0C, 3200, 0x01000404],
	},
	&"pillar_lights": { ## `Unk_ov6_02248F30`: how the day goes dark at the Spear Pillar, three `AreaLightTemplate`.
		RomRegistry.DIAMOND: [6, 0x0224F248, 144, 0x00000008],
		RomRegistry.PEARL: [6, 0x0224F254, 144, 0x00000008],
	},
	&"creation_scene": { ## `ov106_021E70E0`: the commands of Arceus's scene, as [Gen4HeartGoldCreationPage] reads them.
		RomRegistry.HEARTGOLD: [106, 0x021E70E0, 5460, 0x0000000C],
		RomRegistry.SOULSILVER: [106, 0x021E70E0, 5460, 0x0000000C],
	},
	&"flower_shop": { ## `sAccessoryShop_ItemLists`: what Floaroma's Flower Shop gives for Berries.
		RomRegistry.DIAMOND: [6, 0x02252080, 264, 0x00000032],
		RomRegistry.PEARL: [6, 0x0225208C, 264, 0x00000032],
		RomRegistry.PLATINUM: [7, 0x0224F1B4, 264, 0x00000032],
	},
	&"stall_accessories": { ## `ov02_02253D54`: what the man in Goldenrod's tunnel sells for the Fashion Case.
		RomRegistry.HEARTGOLD: [2, 0x02253D54, 39, 0x3A39382F],
		RomRegistry.SOULSILVER: [2, 0x02253D54, 39, 0x3A39382F],
	},
	&"easy_chat_words": { ## The words to choose from, by group and by letter, as [Gen4Words] reads them; its pointers count from where the block starts.
		RomRegistry.DIAMOND: [NdsRom.ARM9, 0x020FDA98, 6242, 0xFFFF0508],
		RomRegistry.PEARL: [NdsRom.ARM9, 0x020FDA98, 6242, 0xFFFF0508],
		RomRegistry.PLATINUM: [NdsRom.ARM9, 0x020F7180, 6242, 0xFFFF0508],
		RomRegistry.HEARTGOLD: [NdsRom.ARM9, 0x02106944, 6242, 0xFFFF0508],
		RomRegistry.SOULSILVER: [NdsRom.ARM9, 0x02106944, 6242, 0xFFFF0508],
	},
	&"slot_machine": {
		RomRegistry.DIAMOND: [85, 0x021DFC34, 2412, 0x00000050],
		RomRegistry.PEARL: [85, 0x021DFC34, 2412, 0x00000050],
		RomRegistry.PLATINUM: [101, 0x021D94D8, 2412, 0x00000050],
	},
	&"slot_lights": {
		RomRegistry.DIAMOND: [85, 0x021DF094, 1312, 0x00000020],
		RomRegistry.PEARL: [85, 0x021DF094, 1312, 0x00000020],
		RomRegistry.PLATINUM: [101, 0x021D8938, 1312, 0x00000020],
	},
}


static func has(id: StringName, name: StringName) -> bool:
	return ROWS.has(name) and (ROWS[name] as Dictionary).has(id)


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return files.member(StringName(PREFIX + String(name)))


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
