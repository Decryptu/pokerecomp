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
	&"trainer_sexes": {
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209FF1C, 106, 0x01000100],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209FF34, 106, 0x01000100],
	},
	&"trainer_backs": { ## The classes with a back of their own, and which.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092314, 128, 0x00000000],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092340, 128, 0x00000000],
	},
}


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return NdsCodeTables.of(files, name)
