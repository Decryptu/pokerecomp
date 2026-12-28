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
	&"zone_swaps": { ## White's zones for Black's, each with the one it takes the place of first.
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A72C8, 8, 0x01A80000],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0209A388, 12, 0x01A80000],
	},
	&"map_types": { ## 72 bytes a row: the side of a block, then how many are drawn around the player and by which rule.
		RomRegistry.BLACK: [21, 0x021D3700, 1512, 0x00200000],
		RomRegistry.WHITE: [21, 0x021D3718, 1512, 0x00200000],
		RomRegistry.BLACK2: [36, 0x021CA01C, 2088, 0x00200000],
		RomRegistry.WHITE2: [36, 0x021CA050, 2088, 0x00200000],
	},
	&"terrain_slopes": { ## `MAP_HEIGHT_SLOPE_TABLE`: the normals of the ground, three 4.12 numbers each.
		RomRegistry.BLACK: [21, 0x021DB9A0, 1968, 0x0FFE0000],
		RomRegistry.WHITE: [21, 0x021DB9B8, 1968, 0x0FFE0000],
		RomRegistry.BLACK2: [36, 0x021D2A04, 1896, 0x0FFE0000],
		RomRegistry.WHITE2: [36, 0x021D2A38, 1896, 0x0FFE0000],
	},
	&"terrain_offsets": { ## `MAP_HEIGHT_OFFSET_TABLE`: how far its planes lie from the middle of a block.
		RomRegistry.BLACK: [21, 0x021DC158, 5256, 0x00000000],
		RomRegistry.WHITE: [21, 0x021DC170, 5256, 0x00000000],
		RomRegistry.BLACK2: [36, 0x021D3174, 5140, 0xFFFE0021],
		RomRegistry.WHITE2: [36, 0x021D31A8, 5140, 0xFFFE0021],
	},
	&"zone_rails": { ## Two bytes for each zone with rails: its number, and in the five upper bits its place in `rail_headers`.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209E026, 40, 0x58F9001C],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209E03E, 40, 0x58F9001C],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x020900E8, 56, 0x88F9081C],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02090114, 56, 0x88F9081C],
	},
	&"zone_camera_areas": { ## The same for `camera_areas`.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209DFC8, 10, 0x21A2003E],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209DFE0, 10, 0x21A2003E],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x020900AC, 18, 0x214631A2],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020900D8, 18, 0x214631A2],
	},
	&"hidden_items": { ## 10 bytes each, in the order of their scripts: a flag, whether it is outdoors, whether it comes back, the zone and the square.
		RomRegistry.BLACK: [10, 0x02171534, 1770, 0x00010000],
		RomRegistry.WHITE: [10, 0x02171554, 1770, 0x00010000],
		RomRegistry.BLACK2: [12, 0x0216CE44, 2130, 0x00010000],
		RomRegistry.WHITE2: [12, 0x0216CE84, 2130, 0x00010000],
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
	&"swarms": { ## 8 bytes each: a zone, a species, its form, its lowest and highest level.
		RomRegistry.BLACK: [21, 0x021D8DE8, 136, 0x0053013D],
		RomRegistry.WHITE: [21, 0x021D8E00, 136, 0x0053013D],
		RomRegistry.BLACK2: [36, 0x021D01FC, 152, 0x0053013D],
		RomRegistry.WHITE2: [36, 0x021D0230, 152, 0x0053013D],
	},
	&"n_mons": { ## N's old friends, 8 bytes each: a zone and how many from it, a species, a level, a nature, a sex and an ability.
		RomRegistry.BLACK2: [36, 0x021D018C, 112, 0x01FD413F],
		RomRegistry.WHITE2: [36, 0x021D01C0, 112, 0x01FD413F],
	},
	&"grotto_entrances": { ## 16 bytes each: a zone and the square before a Hidden Grotto.
		RomRegistry.BLACK2: [12, 0x0216DE58, 320, 0x000001BD],
		RomRegistry.WHITE2: [12, 0x0216DE98, 320, 0x000001BD],
	},
	&"square_terrains": { ## Pairs of a class of square and the ground of a battle there.
		RomRegistry.BLACK: [21, 0x021D8EA0, 74, 0x02020400],
		RomRegistry.WHITE: [21, 0x021D8EB8, 74, 0x02020400],
		RomRegistry.BLACK2: [36, 0x021D0324, 80, 0x02020400],
		RomRegistry.WHITE2: [36, 0x021D0358, 80, 0x02020400],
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
	&"castelia_doors": { ## The wall that each of ten plates belongs to.
		RomRegistry.BLACK: [38, 0x021F4632, 10, 0x01010000],
		RomRegistry.WHITE: [38, 0x021F4652, 10, 0x01010000],
	},
	&"castelia_places": { ## Seven doors, eight switches and ten plates.
		RomRegistry.BLACK: [38, 0x021F4694, 300, 0x00208000],
		RomRegistry.WHITE: [38, 0x021F46B4, 300, 0x00208000],
	},
	&"castelia_switch_plates": { ## The two plates that a switch lights.
		RomRegistry.BLACK: [37, 0x021F3840, 16, 0xFF01FF00],
		RomRegistry.WHITE: [37, 0x021F3860, 16, 0xFF01FF00],
	},
	&"striaton_places": { ## Three curtains, room for six more, then nine buttons.
		RomRegistry.BLACK: [42, 0x021F3A68, 216, 0x000C8000],
		RomRegistry.WHITE: [42, 0x021F3A88, 216, 0x000C8000],
	},
	&"coaster": { ## Nimbasa's rides: a path's two stops, its curve's member, the squares one boards at, the cars' places, and a path's frames at its stops.
		RomRegistry.BLACK: [39, 0x021F4C28, 400, 0x02010001],
		RomRegistry.WHITE: [39, 0x021F4C48, 400, 0x02010001],
		RomRegistry.BLACK2: [102, 0x021F01F8, 400, 0x02010001],
		RomRegistry.WHITE2: [102, 0x021F0238, 400, 0x02010001],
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
	&"ribbons": { ## By ribbon: what it is in a Pokémon, its picture and row of colours, name, description and class.
		RomRegistry.BLACK: [131, 0x021DC2F8, 1280, 0x00000061],
		RomRegistry.WHITE: [131, 0x021DC318, 1280, 0x00000061],
		RomRegistry.BLACK2: [207, 0x021BB184, 1280, 0x00000061],
		RomRegistry.WHITE2: [207, 0x021BB1C4, 1280, 0x00000061],
	},
	&"driftveil_mine": { ## The mine of Black and White's Driftveil Gym: six lifts' squares and two heights, then eight floors' squares and height.
		RomRegistry.BLACK: [43, 0x021F4480, 304, 0x00000012],
		RomRegistry.WHITE: [43, 0x021F44A0, 304, 0x00000012],
	},
	&"cannon_flights": { ## The cannons of Black and White's Mistralton Gym: where each shoots, four ways: the curve, the square and the view.
		RomRegistry.BLACK: [41, 0x021F4320, 800, 0x00000009],
		RomRegistry.WHITE: [41, 0x021F4340, 800, 0x00000009],
	},
	&"cannon_views": { ## Their fourteen views, pitch, yaw and frames, then where the ten stand.
		RomRegistry.BLACK: [41, 0x021F4198, 232, 0x0BB81770],
		RomRegistry.WHITE: [41, 0x021F41B8, 232, 0x0BB81770],
	},
	&"mistralton_grid": { ## What each square of the sequels' Mistralton Gym is, 23 to a row.
		RomRegistry.BLACK2: [94, 0x021F05A4, 4692, 0x00000000],
		RomRegistry.WHITE2: [94, 0x021F05E4, 4692, 0x00000000],
	},
	&"tower_people": { ## The look of a facility trainer of each class.
		RomRegistry.BLACK: [10, 0x0217208C, 212, 0x000B0002],
		RomRegistry.WHITE: [10, 0x021720AC, 212, 0x000B0002],
		RomRegistry.BLACK2: [12, 0x0216D9B4, 212, 0x000B0002],
		RomRegistry.WHITE2: [12, 0x0216D9F4, 212, 0x000B0002],
	},
	&"subway_points": { ## By line, normal and super, the Battle Points of each train beaten.
		RomRegistry.BLACK: [21, 0x021DACDC, 70, 0x00030303],
		RomRegistry.WHITE: [21, 0x021DACF4, 70, 0x00030303],
		RomRegistry.BLACK2: [33, 0x0217C570, 70, 0x00030303],
		RomRegistry.WHITE2: [33, 0x0217C5B0, 70, 0x00030303],
	},
	&"subway_pools": { ## First and last trainer by train: of the last car, 2 normal ones, of the others, 3 normal and 4 super ones, then the last car's 4.
		RomRegistry.BLACK: [21, 0x021DB3D0, 52, 0x00450032],
		RomRegistry.WHITE: [21, 0x021DB3E8, 52, 0x00450032],
		RomRegistry.BLACK2: [33, 0x0217C5BC, 52, 0x00450032],
		RomRegistry.WHITE2: [33, 0x0217C5FC, 52, 0x00450032],
	},
	&"subway_stages": { ## After how many trains passengers of each kind come.
		RomRegistry.BLACK: [21, 0x021DADF8, 88, 0x00000001],
		RomRegistry.WHITE: [21, 0x021DAE10, 88, 0x00000001],
		RomRegistry.BLACK2: [50, 0x021E70DC, 88, 0x00000001],
		RomRegistry.WHITE2: [50, 0x021E711C, 88, 0x00000001],
	},
	&"subway_passengers": { ## Look, kind of stage from 1, x, 0, z, message, the one after a gift, item.
		RomRegistry.BLACK: [21, 0x021DAEBC, 1280, 0x0001000B],
		RomRegistry.WHITE: [21, 0x021DAED4, 1280, 0x0001000B],
		RomRegistry.BLACK2: [50, 0x021E71A0, 1280, 0x0001000B],
		RomRegistry.WHITE2: [50, 0x021E71E0, 1280, 0x0001000B],
	},
	&"icirrus_places": { ## Icirrus: where three switches and what each moves stand.
		RomRegistry.BLACK: [45, 0x021F3B80, 72, 0x00128000],
		RomRegistry.WHITE: [45, 0x021F3BA0, 72, 0x00128000],
		RomRegistry.BLACK2: [98, 0x021EF140, 72, 0x00128000],
		RomRegistry.WHITE2: [98, 0x021EF180, 72, 0x00128000],
	},
	&"opelucid_dragons": { ## The dragons of Black and White's Opelucid Gym: levers, bodies, the tail, how each turns from a pose to another, plus 5, and buttons.
		RomRegistry.BLACK: [46, 0x021F4170, 220, 0x000C8000],
		RomRegistry.WHITE: [46, 0x021F4190, 220, 0x000C8000],
	},
	&"opelucid_lines": { ## The rails over each dragon in each pose, the first two being the ones that lead on.
		RomRegistry.BLACK: [46, 0x021F4430, 288, 0x00000020],
		RomRegistry.WHITE: [46, 0x021F4450, 288, 0x00000020],
	},
	&"castelia_tubes": { ## Castelia's tubes in the sequels: the curve, the way and the voice, what they are, from where and to where.
		RomRegistry.BLACK2: [91, 0x021EF91C, 144, 0x10001000],
		RomRegistry.WHITE2: [91, 0x021EF95C, 144, 0x10001000],
	},
	&"tournaments": { ## The sequels' cups: name (u16), record, category, kind, archives of teams, Battle Points by style.
		RomRegistry.BLACK2: [36, 0x021D4920, 150, 0x02110004],
		RomRegistry.WHITE2: [36, 0x021D4954, 150, 0x02110004],
	},
	&"tournament_lines": { ## First words of each of 78 trainers, usual and with rental Pokémon.
		RomRegistry.BLACK2: [134, 0x021F0CCC, 312, 0x02700000],
		RomRegistry.WHITE2: [134, 0x021F0D0C, 312, 0x02700000],
	},
	&"films": { ## The scenes of [Gen5DemoScene], with the pointers between their parts.
		RomRegistry.BLACK: [203, 0x021BFCF8, 16032, 0x0066001B],
		RomRegistry.WHITE: [203, 0x021BFD38, 16032, 0x0066001B],
		RomRegistry.BLACK2: [293, 0x021A3F38, 29432, 0x00130017],
		RomRegistry.WHITE2: [293, 0x021A3FB8, 29432, 0x00130017],
	},
	&"actor_motions": { ## The animations of people's pictures ([Gen5ActorMotions]), their sets after them.
		RomRegistry.BLACK: [21, 0x021D6540, 30768, 0x021D6650],
		RomRegistry.WHITE: [21, 0x021D6558, 30776, 0x021D6668],
		RomRegistry.BLACK2: [36, 0x021CD0F0, 8680, 0x021CE104],
		RomRegistry.WHITE2: [36, 0x021CD124, 8680, 0x021CE138],
	},
	&"tower_manners": { ## Who waits in the Black Tower and the White Treehollow, 24 bytes each: how they move and watch, and their words about the boss.
		RomRegistry.BLACK2: [127, 0x021F35B0, 504, 0x00010002],
		RomRegistry.WHITE2: [127, 0x021F35F0, 504, 0x00010002],
	},
	&"tower_rooms": { ## Its 19 kinds of room: how many wait there, and who and where.
		RomRegistry.BLACK2: [127, 0x021F3F78, 1064, 0x00000100],
		RomRegistry.WHITE2: [127, 0x021F3FB8, 1064, 0x00000100],
	},
	&"tower_room_counts": { ## How many of each kind a floor has, by city, area and floor.
		RomRegistry.BLACK2: [127, 0x021F37A8, 2000, 0x02000202],
		RomRegistry.WHITE2: [127, 0x021F37E8, 2000, 0x02000202],
	},
	&"tower_challengers": { ## First and last area, version and kind of its 640 trainers.
		RomRegistry.BLACK2: [127, 0x021F43A0, 2560, 0x00160000],
		RomRegistry.WHITE2: [127, 0x021F43E0, 2560, 0x00160000],
	},
	&"tower_shares": { ## How many of each of 30 kinds a floor has, by city and area, the White one first.
		RomRegistry.BLACK2: [127, 0x021F2DB8, 600, 0x00010200],
		RomRegistry.WHITE2: [127, 0x021F2DF8, 600, 0x00010200],
	},
	&"tower_talkers": { ## What a trainer tells of by their look, and their way of speaking.
		RomRegistry.BLACK2: [127, 0x021F2CC8, 240, 0x00000018],
		RomRegistry.WHITE2: [127, 0x021F2D08, 240, 0x00000018],
	},
	&"tower_first_trainers": { ## Who waits on the first visits.
		RomRegistry.BLACK2: [127, 0x021F23FC, 512, 0x02710038],
		RomRegistry.WHITE2: [127, 0x021F243C, 512, 0x02710038],
	},
	&"tower_first_floors": { ## How those are laid out.
		RomRegistry.BLACK2: [127, 0x021F25FC, 1536, 0x00000013],
		RomRegistry.WHITE2: [127, 0x021F263C, 1536, 0x00000013],
	},
	&"tower_masters": { ## By city and area, the White one first: the master's trainer number and their look.
		RomRegistry.BLACK2: [61, 0x021E6180, 176, 0x000000B7],
		RomRegistry.WHITE2: [61, 0x021E61C0, 176, 0x000000B7],
	},
	&"cutin_lists": { ## Of [Gen5CutIn]: what each scene lets hear and when the screens fade, and the tables of pointers to them.
		RomRegistry.BLACK: [21, 0x021DA140, 1716, 0xFFFFFFFF],
		RomRegistry.WHITE: [21, 0x021DA158, 1716, 0xFFFFFFFF],
		RomRegistry.BLACK2: [36, 0x021D1784, 1932, 0xFFFFFFFF],
		RomRegistry.WHITE2: [36, 0x021D17B8, 1932, 0xFFFFFFFF],
	},
	&"cutin_battles": { ## Of [Gen5CutInCast]: which scene comes before which battle, and who is in it.
		RomRegistry.BLACK: [74, 0x021F54F0, 520, 0x0000000D],
		RomRegistry.WHITE: [74, 0x021F5510, 520, 0x0000000D],
		RomRegistry.BLACK2: [147, 0x021F5C70, 324, 0x0000000D],
		RomRegistry.WHITE2: [147, 0x021F5CB0, 324, 0x0000000D],
	},
	&"opelucid_curves": { ## Opelucid's Gym: `{file, from, to}`, the frames of a path that go by in a move,
		RomRegistry.BLACK2: [99, 0x021EFE7C, 384, 0x00000000],
		RomRegistry.WHITE2: [99, 0x021EFEBC, 384, 0x00000000],
	},
	&"opelucid_moves": { ## the paths of everybody that a move carries, by floor, side and way,
		RomRegistry.BLACK2: [99, 0x021EFFFC, 1152, 0x00000000],
		RomRegistry.WHITE2: [99, 0x021F003C, 1152, 0x00000000],
	},
	&"opelucid_plates": { ## `{x, z, width, depth, height}` of the floors on the dragons,
		RomRegistry.BLACK2: [99, 0x021EFCC0, 96, 0x03031710],
		RomRegistry.WHITE2: [99, 0x021EFD00, 96, 0x03031710],
	},
	&"opelucid_fog": { ## and how thick the fog is.
		RomRegistry.BLACK2: [99, 0x021EFC14, 32, 0x0C080400],
		RomRegistry.WHITE2: [99, 0x021EFC54, 32, 0x0C080400],
	},
	&"pickup": { ## Its nine chances, Honey Gather's ten from the tenth byte, eleven rare things and eighteen others.
		RomRegistry.BLACK: [92, 0x021B9D44, 78, 0x3C32281E],
		RomRegistry.WHITE: [92, 0x021B9D64, 78, 0x3C32281E],
		RomRegistry.BLACK2: [166, 0x0219D650, 78, 0x3C32281E],
		RomRegistry.WHITE2: [166, 0x0219D690, 78, 0x3C32281E],
	},
	&"burmy_cloaks": { ## Pairs of a battle's ground and a form.
		RomRegistry.BLACK: [10, 0x02172554, 140, 0x00010000],
		RomRegistry.WHITE: [10, 0x02172574, 140, 0x00010000],
		RomRegistry.BLACK2: [12, 0x0216DC90, 140, 0x00010000],
		RomRegistry.WHITE2: [12, 0x0216DCD0, 140, 0x00010000],
	},
	&"ai_absorbers": { ## Four types, each with up to four abilities a trainer calls in against it.
		RomRegistry.BLACK: [93, 0x021EFFC2, 40, 0x000B000A],
		RomRegistry.WHITE: [93, 0x021EFFE2, 40, 0x000B000A],
		RomRegistry.BLACK2: [167, 0x021D6F1C, 40, 0x000B000A],
		RomRegistry.WHITE2: [167, 0x021D6F5C, 40, 0x000B000A],
	},
	&"ai_item_parties": { ## The most Pokémon a trainer may have to use each of its items.
		RomRegistry.BLACK: [93, 0x021EFF74, 4, 0x01020406],
		RomRegistry.WHITE: [93, 0x021EFF94, 4, 0x01020406],
		RomRegistry.BLACK2: [167, 0x021D6EB0, 4, 0x01020406],
		RomRegistry.WHITE2: [167, 0x021D6EF0, 4, 0x01020406],
	},
	&"humilau_rides": { ## Humilau's Gym: `{x, z, way, how far}` a platform goes that waits before that square.
		RomRegistry.BLACK2: [101, 0x021F05C0, 148, 0x03030A05],
		RomRegistry.WHITE2: [101, 0x021F0600, 148, 0x03030A05],
	},
	&"chargestone_stones_195": { ## Chargestone Cave: `{x, height, z}` of the floating stones of its second,
		RomRegistry.BLACK: [51, 0x021F3F64, 144, 0x0000000F],
		RomRegistry.WHITE: [51, 0x021F3F84, 144, 0x0000000F],
		RomRegistry.BLACK2: [107, 0x021EF508, 144, 0x0000000F],
		RomRegistry.WHITE2: [107, 0x021EF548, 144, 0x0000000F],
	},
	&"chargestone_stones_196": { ## third
		RomRegistry.BLACK: [51, 0x021F3E20, 60, 0x0000002B],
		RomRegistry.WHITE: [51, 0x021F3E40, 60, 0x0000002B],
		RomRegistry.BLACK2: [107, 0x021EF3C4, 60, 0x0000002B],
		RomRegistry.WHITE2: [107, 0x021EF404, 60, 0x0000002B],
	},
	&"chargestone_stones_197": { ## and fourth floor,
		RomRegistry.BLACK: [51, 0x021F3DD8, 36, 0x00000009],
		RomRegistry.WHITE: [51, 0x021F3DF8, 36, 0x00000009],
		RomRegistry.BLACK2: [107, 0x021EF37C, 36, 0x00000009],
		RomRegistry.WHITE2: [107, 0x021EF3BC, 36, 0x00000009],
	},
	&"chargestone_lights_195": { ## and of the lights that shake off their dust there.
		RomRegistry.BLACK: [51, 0x021F3FF4, 168, 0x00000008],
		RomRegistry.WHITE: [51, 0x021F4014, 168, 0x00000008],
		RomRegistry.BLACK2: [107, 0x021EF598, 168, 0x00000008],
		RomRegistry.WHITE2: [107, 0x021EF5D8, 168, 0x00000008],
	},
	&"chargestone_lights_196": {
		RomRegistry.BLACK: [51, 0x021F3E5C, 132, 0x00000036],
		RomRegistry.WHITE: [51, 0x021F3E7C, 132, 0x00000036],
		RomRegistry.BLACK2: [107, 0x021EF400, 132, 0x00000036],
		RomRegistry.WHITE2: [107, 0x021EF440, 132, 0x00000036],
	},
	&"chargestone_lights_197": {
		RomRegistry.BLACK: [51, 0x021F3EE0, 132, 0x00000008],
		RomRegistry.WHITE: [51, 0x021F3F00, 132, 0x00000008],
		RomRegistry.BLACK2: [107, 0x021EF484, 132, 0x00000008],
		RomRegistry.WHITE2: [107, 0x021EF4C4, 132, 0x00000008],
	},
	&"boat_guests": { ## Of [Gen5Boat]: five couples, each cabin's side and door, the trainers (in the sequels those before the League too), those alone.
		RomRegistry.BLACK: [36, 0x021F3A98, 520, 0x00000034],
		RomRegistry.WHITE: [36, 0x021F3AB8, 520, 0x00000034],
		RomRegistry.BLACK2: [89, 0x021EF070, 680, 0x00000034],
		RomRegistry.WHITE2: [89, 0x021EF0B0, 680, 0x00000034],
	},
	&"musical_gifts": { ## `sProgramGiftProps`: seven lists of forty props of the Musical.
		RomRegistry.BLACK: [10, 0x0216FF28, 280, 0x214B1A19],
		RomRegistry.WHITE: [10, 0x0216FF48, 280, 0x214B1A19],
		RomRegistry.BLACK2: [12, 0x0216AE1C, 280, 0x214B1A19],
		RomRegistry.WHITE2: [12, 0x0216AE5C, 280, 0x214B1A19],
	},
	&"flake_sway": { ## How far a flake of snow goes to the side, step by step.
		RomRegistry.BLACK: [25, 0x021EF790, 337, 0x00000000],
		RomRegistry.WHITE: [25, 0x021EF7B0, 337, 0x00000000],
		RomRegistry.BLACK2: [75, 0x021EA110, 337, 0x00000000],
		RomRegistry.WHITE2: [75, 0x021EA150, 337, 0x00000000],
	},
	&"entralink_flags": { ## The places of the Entralink, each with the flag of having been there.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209FFF4, 100, 0x09B50121],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A000C, 100, 0x09B50121],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x020927B0, 100, 0x09AD0121],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020927DC, 100, 0x09AD0121],
	},
	&"film_openings": { ## The audience for each level of a star, the posters, then `sMovieUnlocks`: how each film opens, and the film or level asked for.
		RomRegistry.BLACK2: [23, 0x0216F838, 164, 0x00000005],
		RomRegistry.WHITE2: [23, 0x0216F878, 164, 0x00000005],
	},
	&"film_people": { ## From `sDirectorObjCodes` on: the directors' looks, the fans' gifts, and the look of each class of an actor.
		RomRegistry.BLACK2: [62, 0x021E6868, 218, 0x0053001C],
		RomRegistry.WHITE2: [62, 0x021E68A8, 218, 0x0053001C],
	},
	&"film_series": { ## The poster of each film, then thirteen series of films with their medals.
		RomRegistry.BLACK2: [62, 0x021E69B4, 122, 0x010B0B00],
		RomRegistry.WHITE2: [62, 0x021E69F4, 122, 0x010B0B00],
	},
	&"item_scenes": { ## `FIELD_EFFECT_SCRIPT_ENTRIES`: an item, and the number of the scene that shows it.
		RomRegistry.BLACK: [21, 0x021DAAE0, 68, 0x00000268],
		RomRegistry.WHITE: [21, 0x021DAAF8, 68, 0x00000268],
		RomRegistry.BLACK2: [36, 0x021D22D0, 124, 0x00000268],
		RomRegistry.WHITE2: [36, 0x021D2304, 124, 0x00000268],
	},
	&"frigate_bridges": { ## `sPanelPlacements` and `sIndicatorPlacements`: `{VecFx32 at, int turn}` of the bridges' halves that slide, then of those that do not
		RomRegistry.BLACK2: [117, 0x021EFFE4, 544, 0x00088000],
		RomRegistry.WHITE2: [117, 0x021F0010, 544, 0x00088000],
	},
	&"frigate_floors": { ## `sAreasOn`, then `sAreasOff`: `{u8 x, z, width, depth}` of what each of the 16 that slide leaves to walk on
		RomRegistry.BLACK2: [117, 0x021EFE1C, 128, 0x02012908],
		RomRegistry.WHITE2: [117, 0x021EFE48, 128, 0x02012908],
	},
	&"avenue_places": { ## Where a shop's keeper stands, by its look: `x, z, facing, 0`.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092DCC, 384, 0x00030002],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092DF8, 384, 0x00030002],
	},
	&"avenue_signs": { ## And its sign.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092D0C, 192, 0x00020000],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092D38, 192, 0x00020000],
	},
	&"avenue_office": { ## Where each assistant stands.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092CEC, 32, 0x0005000D],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092D18, 32, 0x0005000D],
	},
	&"avenue_kinds": { ## Seven orders of the kinds of shop, by a trainer's number.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092CA0, 49, 0x04070200],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092CCC, 49, 0x04070200],
	},
	&"union_looks": { ## The looks a player may have among others: `look`, then two bytes, `class, class name`.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209FB18, 64, 0x0202000B],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209FB30, 64, 0x0202000B],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02091DB4, 64, 0x0202000B],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02091DE0, 64, 0x0202000B],
	},
	&"rail_landings": { ## `ZONES_WITH_RAILS`: where one flies to or dives to a place on a rail.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209E010, 22, 0x00F9001C],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209E028, 22, 0x00F9001C],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x020900D0, 24, 0x00F9001C],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020900FC, 24, 0x00F9001C],
	},
	&"launcher_items": { ## The Wonder Launcher's, each with its cost.
		RomRegistry.BLACK: [NdsRom.ARM9, 0x020A03C8, 184, 0x00010265],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x020A03E0, 184, 0x00010265],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02092B3C, 184, 0x00010265],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02092B68, 184, 0x00010265],
	},
	&"funfest_people": { ## Of the missions: who has which task, how many there are, and what they want, sell, give and fight with.
		RomRegistry.BLACK2: [25, 0x0216FFFC, 820, 0x00000049],
		RomRegistry.WHITE2: [25, 0x0217003C, 820, 0x00000049],
	},
	&"funfest_sparkles": { ## How many there are by pattern and draw, then seventeen lists of items with their chances.
		RomRegistry.BLACK2: [24, 0x0216FB98, 464, 0x00000000],
		RomRegistry.WHITE2: [24, 0x0216FBD8, 464, 0x00000000],
	},
	&"funfest_grottoes": { ## The species and form of each variant.
		RomRegistry.BLACK2: [26, 0x0216FA50, 108, 0x00000001],
		RomRegistry.WHITE2: [26, 0x0216FA90, 108, 0x00000001],
	},
	&"funfest_twins": { ## Zones, each with the one whose draws it shares.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x0209A350, 40, 0x02270146],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0209A390, 40, 0x02270146],
	},
	&"grotto_mission_levels": {
		RomRegistry.BLACK2: [36, 0x021D48E0, 20, 0x1E19190F],
		RomRegistry.WHITE2: [36, 0x021D4914, 20, 0x1E19190F],
	},
	&"survey_questions": { ## See [Gen5Survey].
		RomRegistry.BLACK: [10, 0x021723BC, 329, 0xFFFF0001],
		RomRegistry.WHITE: [10, 0x021723DC, 329, 0xFFFF0001],
		RomRegistry.BLACK2: [12, 0x0216DAD0, 329, 0xFFFF0001],
		RomRegistry.WHITE2: [12, 0x0216DB10, 329, 0xFFFF0001],
	},
	&"survey_answers": {
		RomRegistry.BLACK: [10, 0x021721BC, 510, 0x00000201],
		RomRegistry.WHITE: [10, 0x021721DC, 510, 0x00000201],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x0208FB58, 510, 0x00000201],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0208FB84, 510, 0x00000201],
	},
	&"key_words": { ## What the sequels' Key System is hidden with: 2 cities, 3 difficulties, 3 chambers, 5 keys won and the 5 that work.
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x0208F9F8, 72, 0x00034525],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x0208FA24, 72, 0x00034525],
	},
	&"boulders": { ## Those that a save can keep where they fell: a zone, a number there and a place in the list.
		RomRegistry.BLACK: [10, 0x02172A70, 208, 0x0002013F],
		RomRegistry.WHITE: [10, 0x02172A90, 208, 0x0002013F],
		RomRegistry.BLACK2: [12, 0x0216E3B0, 520, 0x0000013F],
		RomRegistry.WHITE2: [12, 0x0216E3F0, 520, 0x0000013F],
	},
	&"one_time_keys": { ## Of the gifts that are given once: what the player's number is crossed with.
		RomRegistry.BLACK: [10, 0x02172508, 32, 0x0132B4E5],
		RomRegistry.WHITE: [10, 0x02172528, 32, 0x0132B4E5],
		RomRegistry.BLACK2: [12, 0x0216DC1C, 32, 0x0132B4E5],
		RomRegistry.WHITE2: [12, 0x0216DC5C, 32, 0x0132B4E5],
	},
	&"ruins_steps": { ## Under the sea: how many, and the script that plays then.
		RomRegistry.BLACK: [21, 0x021DD6BC, 20, 0x28DD0000],
		RomRegistry.WHITE: [21, 0x021DD6D4, 20, 0x28DD0000],
		RomRegistry.BLACK2: [33, 0x0217C520, 20, 0x28E70000],
		RomRegistry.WHITE2: [33, 0x0217C560, 20, 0x28E70000],
	},
	&"word_counts": { ## See [Gen5Words].
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209F792, 26, 0x0230028C],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209F7AA, 26, 0x0230028C],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x020919A6, 26, 0x0230028C],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x020919D2, 26, 0x0230028C],
	},
	&"word_lists": { ## The words of each group and of each letter, with pointers to them; see [Gen5WordLists].
		RomRegistry.BLACK: [110, 0x021C184C, 7608, 0x08070301],
		RomRegistry.WHITE: [110, 0x021C186C, 7608, 0x08070301],
		RomRegistry.BLACK2: [185, 0x021A512C, 7608, 0x08070301],
		RomRegistry.WHITE2: [185, 0x021A516C, 7608, 0x08070301],
	},
	&"medal_flags": { ## See [Gen5MedalRally].
		RomRegistry.BLACK2: [65, 0x021E66BC, 400, 0x000009BD],
		RomRegistry.WHITE2: [65, 0x021E66FC, 400, 0x000009BD],
	},
	&"geonet_countries": { ## In the order they are listed in, in words here and in bytes later; see [Gen5Geonet].
		RomRegistry.BLACK: [219, 0x02185F7C, 520, 0x00000001],
		RomRegistry.WHITE: [219, 0x02185F9C, 520, 0x00000001],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02091C4C, 130, 0x06030201],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02091C78, 130, 0x06030201],
	},
	&"geonet_regions": {
		RomRegistry.BLACK: [NdsRom.ARM9, 0x0209F8A0, 632, 0x05020301],
		RomRegistry.WHITE: [NdsRom.ARM9, 0x0209F8B8, 632, 0x05020301],
		RomRegistry.BLACK2: [NdsRom.ARM9, 0x02091AB8, 764, 0x05020301],
		RomRegistry.WHITE2: [NdsRom.ARM9, 0x02091AE4, 764, 0x05020301],
	},
	&"gear_lights": { ## How bright the C-Gear's lamps are, step by step: coming on, blinking, blinking twice.
		RomRegistry.BLACK: [29, 0x021F3204, 175, 0x0A080400],
		RomRegistry.WHITE: [29, 0x021F3224, 175, 0x0A080400],
		RomRegistry.BLACK2: [79, 0x021ED830, 126, 0x0A080400],
		RomRegistry.WHITE2: [79, 0x021ED870, 126, 0x0A080400],
	},
	&"gear_tiles": { ## The order in which the C-Gear's tiles come up, then that of their flashes before: `tick, column, row, pace`.
		RomRegistry.BLACK: [29, 0x021F3410, 268, 0x02000000],
		RomRegistry.WHITE: [29, 0x021F3430, 268, 0x02000000],
	},
	&"gear_places": { ## Where the C-Gear's marks can be put: `x, y, panel`.
		RomRegistry.BLACK2: [79, 0x021ED9B4, 126, 0x28046010],
		RomRegistry.WHITE2: [79, 0x021ED9F4, 126, 0x28046010],
	},
	&"place_flags": { ## Of the town map: `flag, zone, place`, the flag of having been there.
		RomRegistry.BLACK2: [36, 0x021D49B8, 342, 0x01AB09B8],
		RomRegistry.WHITE2: [36, 0x021D49EC, 342, 0x01AB09B8],
	},
	&"slot_odds": { ## See [method Gen5Wild.odds_of].
		RomRegistry.BLACK2: [36, 0x021D0134, 88, 0x04051E3C],
		RomRegistry.WHITE2: [36, 0x021D0168, 88, 0x04051E3C],
	},
	&"film_cut_ins": { ## Of [method Gen5Shoot.cut_in]: 12 bits of a film's number, 10 of a scene's and 10 of after which endings, for each member of `pokewood_cutin_script`.
		RomRegistry.BLACK2: [167, 0x021DAB80, 740, 0x00001001],
		RomRegistry.WHITE2: [167, 0x021DABC0, 740, 0x00001001],
	},
}


static func of(files: Gen4Files, name: StringName) -> PackedByteArray: ## An imported table.
	return NdsCodeTables.of(files, name)
