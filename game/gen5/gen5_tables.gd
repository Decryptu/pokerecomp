class_name Gen5Tables
extends RefCounted

## Generation 5's rows of [NdsCodeTables].

const ROWS: Dictionary = {
	&"tmhm_moves": { ## The moves of TM01 to TM92, HM01 to HM06, then TM93 to TM95.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209EAA0, 202, 0x015101D4],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209EAB8, 202, 0x015101D4],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02090C84, 202, 0x015101D4],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02090CB0, 202, 0x015101D4],
	},
	&"item_icons": { ## An item's picture and palette in `item_icon`.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209EB6C, 2508, 0x03EA03E9],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209EB84, 2508, 0x03EA03E9],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02090D50, 2556, 0x03FE03FD],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02090D7C, 2556, 0x03FE03FD],
	},
	&"type_chart": { ## A row for each attacking type, 2 for half and 8 for double.
		RomRegistry.BLACK: [93, 0x021F047C, 289, 0x04040404],
		RomRegistry.WHITE: [93, 0x021F049C, 289, 0x04040404],
		RomRegistry.BLACK2: [167, 0x021D7500, 289, 0x04040404],
		RomRegistry.WHITE2: [167, 0x021D7540, 289, 0x04040404],
	},
	&"battle_lists": { ## The lists of [Gen5BattleLists].
		RomRegistry.BLACK: [95, 0x0689E200, 844, 0x000F0006],
		RomRegistry.WHITE: [95, 0x0689E200, 844, 0x000F0006],
		RomRegistry.BLACK2: [169, 0x0689E388, 844, 0x000F0006],
		RomRegistry.WHITE2: [169, 0x0689E388, 844, 0x000F0006],
	},
	&"script_ranges": { ## The shared scripts: first and last number, `scr_seq` member, 3 for `scr_msg`, bank; highest first.
		RomRegistry.BLACK: [10, 0x021701A8, 460, 0x291C2918],
		RomRegistry.WHITE: [10, 0x021701C8, 460, 0x291C2918],
		RomRegistry.BLACK2: [12, 0x0216AF98, 600, 0x2AA22A85],
		RomRegistry.WHITE2: [12, 0x0216AFD8, 600, 0x2AA22A85],
	},
	&"season_hours": { ## By season, the hours morning, day, evening, night and midnight start at.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209DF10, 20, 0x14110A05],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209DF28, 20, 0x14110A05],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x0208FF84, 20, 0x14110A05],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0208FFB0, 20, 0x14110A05],
	},
	&"friendship_changes": { ## `sFriendshipDeltas`: a reason's three changes, below 100, below 200 and beyond.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209E45C, 24, 0x00030405],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209E474, 24, 0x00030405],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02090534, 24, 0x00030405],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02090560, 24, 0x00030405],
	},
	&"evolution_zones": { ## Of the ice rock, of the moss rock, then three of the magnetic field.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x020A7320, 10, 0x009B00CB],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A7340, 10, 0x009B00CB],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x0209A3E4, 10, 0x009B00CB],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0209A424, 10, 0x009B00CB],
	},
	&"icon_palettes": { ## A byte for each icon, the female's row in its high half.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209E474, 808, 0x11111100],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209E48C, 808, 0x11111100],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x0209054C, 848, 0x11111100],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02090578, 848, 0x11111100],
	},
	&"spinda_spots": { ## The third, second, first and fourth, each a row of places that ends with 0xFFFF.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x020A0064, 468, 0x190F190E],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A007C, 468, 0x190F190E],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092820, 468, 0x190F190E],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0209284C, 468, 0x190F190E],
	},
	&"trainer_pictures": { ## A class' picture: a byte, or in the sequels that, its sex and its music when it sees the player.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x020A023C, 106, 0x03020100],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A0254, 106, 0x03020100],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092394, 944, 0x045A0000],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020923C0, 944, 0x045A0000],
	},
	&"refuges": { ## Where one flies or wakes after a defeat, 20 bytes each: a flag, two bits, a zone, a square, then the town it belongs to twice.
		RomRegistry.BLACK: [10, 0x02170FEC, 340, 0x000309B0],
		RomRegistry.WHITE: [10, 0x0217100C, 340, 0x000309B0],
		RomRegistry.BLACK2: [12, 0x0216C33C, 1640, 0x000209A8],
		RomRegistry.WHITE2: [12, 0x0216C37C, 1640, 0x000209A8],
	},
	&"trainer_music": { ## Pairs of a class and what is heard when it sees the player.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x020A75A8, 272, 0x045A0002],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A75C8, 272, 0x045A0002],
	},
	&"trainer_groups": { ## Classes of their own: in 7 bits, a group in 4 and a pedestal in 5, or in the sequels a byte each.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209FEE4, 56, 0x88A68825],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209FEFC, 56, 0x88A68825],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x020922BC, 87, 0x74140073],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020922E8, 87, 0x74140073],
	},
	&"trainer_songs": { ## The battle music of each group, then a byte for each of those classes: the effect a battle opens with.
		RomRegistry.BLACK: [21, 0x021DB7E0, 50, 0x046D046D],
		RomRegistry.WHITE: [21, 0x021DB7F8, 50, 0x046D046D],
		RomRegistry.BLACK2: [36, 0x021D28E4, 57, 0x046F046C],
		RomRegistry.WHITE2: [36, 0x021D2918, 57, 0x046F046C],
	},
	&"trainer_sexes": {
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209FF1C, 106, 0x01000100],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209FF34, 106, 0x01000100],
	},
	&"habitat_pages": { ## Of the Habitat List: its number in the texts, the zone, the member and a byte.
		RomRegistry.BLACK2: [36, 0x021D49B8, 342, 0x01AB09B8],
		RomRegistry.WHITE2: [36, 0x021D49EC, 342, 0x01AB09B8],
	},
	&"trainer_backs": { ## The classes with a back of their own, and which.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092314, 128, 0x00000000],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092340, 128, 0x00000000],
	},
	&"driftveil_pads": {
		RomRegistry.BLACK2: [96, 0x021EFF98, 656, 0x00000000],
		RomRegistry.WHITE2: [96, 0x021EFFD8, 656, 0x00000000],
	},
	&"shop_counts": {
		RomRegistry.BLACK: [21, 0x021D95DE, 26, 0x110E0B02],
		RomRegistry.WHITE: [21, 0x021D95F6, 26, 0x110E0B02],
	},
	&"shop_lists": {
		RomRegistry.BLACK: [21, 0x021DE1A8, 104, 0x021D9438],
		RomRegistry.WHITE: [21, 0x021DE1C8, 104, 0x021D9450],
	},
	&"shop_stock": {
		RomRegistry.BLACK: [21, 0x021D9438, 680, 0x00110004],
		RomRegistry.WHITE: [21, 0x021D9450, 680, 0x00110004],
	},
	&"shop_points": {
		RomRegistry.BLACK: [21, 0x021D97A0, 304, 0x0000002E],
		RomRegistry.WHITE: [21, 0x021D97B8, 304, 0x0000002E],
		RomRegistry.BLACK2: [36, 0x021D0E08, 336, 0x0000002E],
		RomRegistry.WHITE2: [36, 0x021D0E3C, 336, 0x0000002E],
	},
	&"shop_point_machines": {
		RomRegistry.BLACK: [21, 0x021D9750, 80, 0x0000015E],
		RomRegistry.WHITE: [21, 0x021D9768, 80, 0x0000015E],
		RomRegistry.BLACK2: [36, 0x021D0AA8, 144, 0x00000158],
		RomRegistry.WHITE2: [36, 0x021D0ADC, 144, 0x00000158],
	},
	&"shop_tutors": {
		RomRegistry.BLACK2: [36, 0x021D0B38, 720, 0x00000014],
		RomRegistry.WHITE2: [36, 0x021D0B6C, 720, 0x00000014],
	},
}


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return NdsCodeTables.of(files, name)
