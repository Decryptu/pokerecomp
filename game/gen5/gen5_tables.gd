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
}


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return NdsCodeTables.of(files, name)
