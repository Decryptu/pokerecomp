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
	&"trainer_sexes": { ## Of each trainer class; the sequels keep it in [&"trainer_looks"].
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209FF1C, 105, 0x01000100],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209FF34, 105, 0x01000100],
	},
	&"trainer_looks": { ## `TRAINER_CLASS_RESOURCES`: a class's picture, its sex, and the song of its eyes.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092394, 944, 0x045A0000],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020923C0, 944, 0x045A0000],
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
}


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return NdsCodeTables.of(files, name)
