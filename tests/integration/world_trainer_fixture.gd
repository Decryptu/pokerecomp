extends RefCounted

## A small cache assembled in the same files the importer writes. It keeps the
## scene integration test independent of a user cartridge while preserving the
## real GameData, world API, script runner and battle overlay boundaries.

const BattleFixture := preload("res://tests/unit/battle_fixture.gd")
## Longer than any box the fixture prints takes to reach its end.
const PRINT_FRAME_CAP: int = 2000
const MENU_FADE_FRAME_CAP: int = 200

const GAME_ID: StringName = &"worldtrainer"
const SHA1: String = "0123456789abcdef"
const BANK: int = 48
const MAP_GROUP: int = 1
const MAP_NUMBER: int = 1
## The door either map warps through, each the other's destination 1. Both sit
## away from everything else the fixture stages, since a warp tile is also a
## forced step.
const WARP_CELL := Vector2i(10, 8)
const HOME_WARP_CELL := Vector2i(6, 4)

const MAP_WIDTH_BLOCKS: int = 6
const MAP_HEIGHT_BLOCKS: int = 5
## The fixture's copyright strip, shorter than either cartridge's so a page test
## can name every tile in it.
const COPYRIGHT_TILES: int = 4
const MAP_WIDTH_CELLS: int = MAP_WIDTH_BLOCKS * 2
const MAP_HEIGHT_CELLS: int = MAP_HEIGHT_BLOCKS * 2
const TRAINER_SCRIPT: int = 0x6100
const TUTORIAL_SCRIPT: int = 0x6110
const SEEN_TEXT: int = 0x6FF0
const WIN_TEXT: int = 0x7000
const LOSS_TEXT: int = 0x7010
const TRAINER_FLAG: int = 8
## The fixture's two region maps, each a flat fill of one `TownMapGFX` tile so a
## page test can tell which was drawn. Both are even, so `TownMapPals` gives
## them the earth palette.
const TOWN_MAP_JOHTO_TILE: int = 0x02
const TOWN_MAP_KANTO_TILE: int = 0x04
const TOWN_MAP_EARTH: int = 1
const TOWN_MAP_MOUNTAIN: int = 2
## `<BSP>`, which `TownMap_ConvertLineBreakCharacters` rewrites as `<LF>`.
const TOWN_MAP_BREAK_CODE: int = 0x1F
## The landmark each of the fixture's two maps reports, so `FindNest` has one map
## per region to walk. The second is a Kanto number on a Johto map, which no
## cartridge does and every region-split test needs.
const MAP_LANDMARK: int = 1
const HOME_MAP_LANDMARK: int = 47
## The middle of the nest icon landmark 1 takes, which is its own stored point
## less the four `.nestloop` subtracts from both coordinates.
const NEST_ICON_PIXEL: Vector2i = Vector2i(138, 98)
## `OakRatings`' own thresholds (data/events/pokedex_ratings.asm), and a first
## sfx id the rest count up from so a row's sound identifies it.
const OAK_THRESHOLDS: Array[int] = [
	9, 19, 34, 49, 64, 79, 94, 109, 124, 139, 154, 169, 184, 199, 214, 229,
	239, 248, 255,
]
const OAK_FIRST_SFX: int = 40
## The fixture's `CreditsStringsPointers`: two names, the copyright and the
## heading, which is the smallest table `ParseCredits`' two branches both need.
const CREDITS_NAME_A: int = 0
const CREDITS_NAME_B: int = 1
const CREDITS_COPYRIGHT: int = 2
const CREDITS_STAFF: int = 3
const CREDITS_STRING_COUNT: int = 4
## The banner strip is filled so a tile's index is the block it belongs to,
## modulo the four an index can hold, which is how a page test says which frame
## is on screen.
const CREDITS_BLOCK_INDEXES: int = 4
## The fixture ships one trainer class, numbered 1, holding one trainer.
const TRAINER_CLASS: int = 1
const TRAINER_SPECIES: int = 16
const TRAINER_SPRITE: int = 1
## The decoration table's own length here, which is one past the second ornament
## rather than the cartridge's fifty-three.
const DECORATION_ROWS: int = 34
## [id, action, event flag, block or sprite] per row the fixture fills. The ids
## and the actions are the source's; the flags are `EVENT_DECO_*` and the last
## column is a block for the first four categories and a sprite for the rest.
const DECORATION_FIXTURE: Array[Array] = [
	[1, 2, 0, 0], [2, 1, 676, 0x1B],
	[6, 4, 0, 0], [7, 3, 680, 0x08],
	[11, 6, 0, 0], [12, 5, 684, 0x20],
	[15, 8, 0, 0], [16, 7, 687, 0x1F],
	[20, 10, 0, 0], [21, 9, 691, 0x5C],
	[25, 12, 0, 0], [26, 11, 719, 0x33],
	[29, 14, 0, 0], [30, 13, 695, 0x8E], [31, 13, 696, 0x34],
	[32, 13, 717, 0x5E], [33, 13, 718, 0x5F],
]
## The two the fixture's own tests reach for by name.
const DECO_FEATHERY_BED: int = 2
const DECO_PIKACHU_DOLL: int = 30
const DECO_SURF_PIKACHU_DOLL: int = 31
const DECO_GOLD_TROPHY_DOLL: int = 32
const DECO_SILVER_TROPHY_DOLL: int = 33


## The files of each profile already written, so only a run's first test pays for
## encoding them.
static var _built: Dictionary = {}


## Every caller but the Gold/Silver profile tests uses the default id, so the
## existing Crystal-profile fixture directory and manifest are unchanged.
static func directory(game_id: StringName = GAME_ID) -> String:
	return RomCache.directory_for(game_id, SHA1)


static func build(game_id: StringName = GAME_ID) -> GameData:
	var cache_directory: String = directory(game_id)
	if not _built.has(game_id):
		_write_cache(game_id, cache_directory)
		_built[game_id] = _read_files(cache_directory)
		return GameData.open_directory(cache_directory)
	RomCache.clear(cache_directory)
	RomCache.prepare(cache_directory)
	var files: Dictionary = _built[game_id]
	for path: String in files:
		FileAccess.open(path, FileAccess.WRITE).store_buffer(files[path])
	return GameData.open_directory(cache_directory)


static func _read_files(from: String) -> Dictionary:
	var files: Dictionary = {}
	for file: String in DirAccess.get_files_at(from):
		files[from.path_join(file)] = FileAccess.get_file_as_bytes(from.path_join(file))
	for child: String in DirAccess.get_directories_at(from):
		files.merge(_read_files(from.path_join(child)))
	return files


static func _write_cache(game_id: StringName, cache_directory: String) -> void:
	var base: GameData = BattleFixture.build(cache_directory)
	assert(base != null)

	var manifest: Dictionary = RomCache.read_manifest(cache_directory)
	# GameData.id, and therefore Gen2WorldScriptRunner's command profile, comes
	# straight from this field, so the trainer script bytes below must match it.
	var crystal_commands: bool = game_id != &"gold" and game_id != &"silver"
	_write_trainers(cache_directory)
	_write_world(cache_directory, crystal_commands)
	_write_overworld_graphics(cache_directory)
	_write_battle_graphics(cache_directory, manifest)
	_write_splash_graphics(cache_directory, manifest, game_id == RomRegistry.CRYSTAL)
	_write_menu_text(manifest)
	_write_battle_text(manifest)
	_write_name_rater_text(manifest)
	_write_move_deleter_text(manifest)
	_write_day_care_text(manifest)
	_write_pokecenter_pc(manifest)
	_write_decorations(manifest)
	_write_unown_words(manifest)
	_write_odd_eggs(manifest, crystal_commands)
	_write_unown_puzzle(cache_directory, manifest)
	_write_slots(cache_directory, manifest)
	_write_card_flip(cache_directory, manifest)
	_write_magnet_train(manifest)
	_write_credits(cache_directory, manifest, crystal_commands)
	_write_name_input_chars(cache_directory)
	_write_intro_text(cache_directory, crystal_commands)
	manifest["game_id"] = String(game_id)
	manifest["sha1"] = SHA1
	manifest["complete"] = true
	RomCache.write_json(RomCache.manifest_path(cache_directory), manifest)


## Two `OddEggs` rows with the real table's shape: a cumulative probability
## word, the 48-byte party-mon struct and the `dname` EGG behind it. Gold and
## Silver ship none, which is what the empty list stands for.
static func _write_odd_eggs(manifest: Dictionary, crystal: bool) -> void:
	if not crystal:
		manifest["odd_eggs"] = []
		return
	var rows: Array = []
	var probabilities: Array[int] = [0x7FFF, Gen2Layout.ODD_EGG_PROBABILITY_TOTAL]
	var species: Array[int] = [25, 133]
	for index: int in probabilities.size():
		var bytes: PackedByteArray = PackedByteArray()
		bytes.resize(Gen2Layout.NICKNAMED_MON_BYTES)
		bytes.fill(0)
		bytes[0] = species[index]
		bytes[31] = Gen2Layout.ODD_EGG_LEVEL
		## The struct carries its own experience, and a row whose level and
		## experience disagree is what `Gen2WorldTransaction` refuses.
		var experience: int = Gen2Layout.ODD_EGG_LEVEL ** 3
		bytes[8] = (experience >> 16) & 0xFF
		bytes[9] = (experience >> 8) & 0xFF
		bytes[10] = experience & 0xFF
		## `dname` pads the whole name field with the terminator behind the word.
		var nickname: PackedByteArray = Gen2Text.encode(Gen2Layout.ODD_EGG_NICKNAME)
		for step: int in Gen2SramAdapter.MON_NAME_LENGTH:
			bytes[Gen2SramAdapter.PARTYMON_SIZE + step] = nickname[step] \
				if step < nickname.size() else Gen2Text.TERMINATOR
		rows.append({"probability": probabilities[index], "bytes": Array(bytes)})
	manifest["odd_eggs"] = rows


## The four naming keyboards with the real block's shape and command rows, the
## letters generated. What is under a letter key decides nothing in
## `naming_screen.asm`; the command row and the row counts decide everything.
static func _write_name_input_chars(cache_directory: String) -> void:
	var tables: Array = []
	for table: int in Gen2Layout.NAME_INPUT_TABLE_ROWS.size():
		var first: int = Gen2Layout.NAME_INPUT_LOWER_A if table < 2 else Gen2Layout.NAME_INPUT_UPPER_A
		var rows: Array = []
		var count: int = Gen2Layout.NAME_INPUT_TABLE_ROWS[table]
		for row: int in count:
			if row == count - 1:
				rows.append(Array(
					Gen2Layout.NAME_INPUT_COMMAND_LOWER if table < 2
					else Gen2Layout.NAME_INPUT_COMMAND_UPPER
				))
				continue
			var codes: Array[int] = []
			for column: int in Gen2Layout.NAME_INPUT_COLUMNS:
				codes.append(first + row * Gen2Layout.NAME_INPUT_COLUMNS + column)
				if column < Gen2Layout.NAME_INPUT_COLUMNS - 1:
					codes.append(Gen2Text.SPACE)
			rows.append(codes)
		tables.append(rows)
	## `mail_input_chars.asm`'s two, appended the way the importer appends them:
	## ten columns two bytes apart, six rows, and the command row last.
	for table: int in Gen2Layout.MAIL_INPUT_TABLES:
		var first: int = Gen2Layout.MAIL_INPUT_UPPER_A if table == 0 \
			else Gen2Layout.MAIL_INPUT_LOWER_A
		var rows: Array = []
		for row: int in Gen2Layout.MAIL_INPUT_TABLE_ROWS:
			if row == Gen2Layout.MAIL_INPUT_TABLE_ROWS - 1:
				rows.append(Array(
					Gen2Layout.MAIL_INPUT_COMMAND_UPPER if table == 0
					else Gen2Layout.MAIL_INPUT_COMMAND_LOWER
				))
				continue
			var codes: Array[int] = []
			for column: int in Gen2Layout.MAIL_INPUT_COLUMNS:
				codes.append(first + row * Gen2Layout.MAIL_INPUT_COLUMNS + column)
				if column < Gen2Layout.MAIL_INPUT_COLUMNS - 1:
					codes.append(Gen2Text.SPACE)
			rows.append(codes)
		tables.append(rows)
	RomCache.write_json(RomCache.name_input_chars_path(cache_directory), tables)


## The intro's own texts, synthetic. Every rule that reads them cares only that
## a text is there and how many pages it wraps to, so the words are stand-ins.
## The gender text is Crystal only, the way `init_gender.asm` is: a Gold or
## Silver fixture leaves the key out and the gender screen refuses to open.
static func _write_intro_text(cache_directory: String, crystal: bool) -> void:
	var text: Dictionary = {
		"oak_1": "Oak one.\n\nOak one page two.",
		"oak_2": "Oak two.",
		"oak_4": "Oak four.",
		"oak_5": "Oak five.",
		"oak_6": "Oak six.",
		"oak_7": "<PLAYER>, oak seven.",
	}
	if crystal:
		text["gender"] = "Are you a boy?\nOr are you a girl?"
	RomCache.write_json(RomCache.intro_text_path(cache_directory), text)


static func _write_trainers(cache_directory: String) -> void:
	RomCache.write_json(RomCache.trainers_path(cache_directory), [{
		"number": 1,
		"name": "LEADER",
		"palette": [0x1234, 0x5678],
		"dvs": Gen2BattleMon.PERFECT_DVS,
		"attributes": {
			"item1": 0,
			"item2": 0,
			"base_reward": 25,
			"ai_move_weights": 0,
			"ai_item_switch": 0,
		},
		"trainers": [{
			"name": "RIVAL",
			"type": Gen2Layout.TRAINER_MON_ITEM_MOVES,
			"party": [{
				"level": 5,
				"species": TRAINER_SPECIES,
				"item": 0,
				"moves": [BattleFixture.TACKLE, 0, 0, 0],
			}],
		}],
	}])


static func _write_world(cache_directory: String, crystal_commands: bool = true) -> void:
	var blocks: Array = []
	blocks.resize(MAP_WIDTH_BLOCKS * MAP_HEIGHT_BLOCKS)
	blocks.fill(0)
	var collision: Array = []
	collision.resize(MAP_WIDTH_CELLS * MAP_HEIGHT_CELLS)
	collision.fill(0)
	collision[7 * MAP_WIDTH_CELLS + 8] = 0x29
	## A door on the far corner, and its pair on the home map: a warp is the one
	## thing a step can owe that the screen spends frames on, and
	## `CheckWarpCollision` needs a warp tile under the `warp_event` for it.
	collision[WARP_CELL.y * MAP_WIDTH_CELLS + WARP_CELL.x] = Gen2WorldCollision.COLL_DOOR

	var objects: Array = [{
		"sprite": TRAINER_SPRITE,
		"x": 5,
		"y": 3,
		"movement": Gen2WorldObject.MOVEMENT_FIXED_DOWN,
		"x_radius": 0,
		"y_radius": 0,
		"hour_1": -1,
		"hour_2": -1,
		"palette": 0,
		"object_type": Gen2WorldObject.OBJECTTYPE_TRAINER,
		"sight_range": 3,
		"script": TRAINER_SCRIPT,
		"event_flag": TRAINER_FLAG,
		"trainer": {
			"event_flag": TRAINER_FLAG,
			"trainer_group": 1,
			"trainer_id": 1,
			"seen_text": {"bank": BANK, "address": SEEN_TEXT},
			"win_text": {"bank": BANK, "address": WIN_TEXT},
			"loss_text": {"bank": BANK, "address": LOSS_TEXT},
			"after_script": 0,
		},
	}]
	var map: Dictionary = {
		"group": MAP_GROUP,
		"number": MAP_NUMBER,
		"location": MAP_LANDMARK,
		"tileset": 0,
		"environment": 0,
		"fish_group": 1,
		"music": 0,
		"width_blocks": MAP_WIDTH_BLOCKS,
		"height_blocks": MAP_HEIGHT_BLOCKS,
		"blocks": blocks,
		"collision": collision,
		"collision_width": MAP_WIDTH_CELLS,
		"collision_height": MAP_HEIGHT_CELLS,
		"scripts": {"bank": BANK, "callbacks": []},
		"events": {
			"bank": BANK,
			"coord_events": [{"scene": 0, "x": 4, "y": 5, "script": TUTORIAL_SCRIPT}],
			"objects": objects,
			"warps": [{
				"x": WARP_CELL.x, "y": WARP_CELL.y, "destination": 1,
				"map_group": Gen2WorldSpawn.NEW_BARK_GROUP,
				"map_number": Gen2WorldSpawn.PLAYERS_HOUSE_2F,
			}],
		},
	}
	var home_map: Dictionary = map.duplicate(true)
	home_map["group"] = Gen2WorldSpawn.NEW_BARK_GROUP
	home_map["number"] = Gen2WorldSpawn.PLAYERS_HOUSE_2F
	home_map["location"] = HOME_MAP_LANDMARK
	home_map["fish_group"] = 0
	home_map["width_blocks"] = 4
	home_map["height_blocks"] = 3
	var home_blocks: Array = []
	home_blocks.resize(12)
	home_blocks.fill(0)
	home_map["blocks"] = home_blocks
	var home_collision: Array = []
	home_collision.resize(8 * 6)
	home_collision.fill(0)
	home_map["collision"] = home_collision
	home_map["collision_width"] = 8
	home_map["collision_height"] = 6
	home_collision[HOME_WARP_CELL.y * 8 + HOME_WARP_CELL.x] = Gen2WorldCollision.COLL_DOOR
	home_map["events"] = {"bank": BANK, "objects": [], "warps": [{
		"x": HOME_WARP_CELL.x, "y": HOME_WARP_CELL.y, "destination": 1,
		"map_group": MAP_GROUP, "map_number": MAP_NUMBER,
	}]}
	RomCache.write_json(RomCache.world_maps_path(cache_directory), [map, home_map])
	var grass_slots: Array = []
	for _slot: int in Gen2Layout.WILD_GRASS_SLOT_COUNT:
		grass_slots.append({"level": 5, "species": TRAINER_SPECIES})
	var grass_times: Array = [grass_slots.duplicate(true), grass_slots.duplicate(true), grass_slots.duplicate(true)]
	var home_key: String = "%d:%d" % [
		Gen2WorldSpawn.NEW_BARK_GROUP, Gen2WorldSpawn.PLAYERS_HOUSE_2F,
	]
	RomCache.write_json(RomCache.world_encounters_path(cache_directory), {
		"grass": {"1:1": {
			"map": "1:1", "region": "johto", "rates": [255, 255, 255], "slots": grass_times,
		}},
		## One water row in the other region, which is what `FindNest`'s two
		## walks are told apart by. Its rate is zero, so nothing surfs into it.
		"water": {home_key: {
			"map": home_key, "region": "kanto", "rate": 0,
			"slots": [{"level": 5, "species": TRAINER_SPECIES}],
		}},
		"fishing": {
			"groups": [{
				"chance": 255,
				"rods": [[{"threshold": 255, "species": TRAINER_SPECIES, "level": 5}], [], []],
			}],
			"time_groups": [],
		},
	})

	# These two scripts are stored at the object's/coord event's own address,
	# separate from the synthesized SeenByTrainerScript sequence the runner
	# builds for the initial sight-triggered phase. Their raw bytes must still
	# match the requested profile.
	var raw: Callable = func(source_opcode: int) -> int:
		return Gen2WorldScript.raw_opcode(source_opcode, crystal_commands)
	var script: Array = [
		raw.call(0x5D), 1, 0, # loadtrainer
		raw.call(0x63), WIN_TEXT & 0xFF, WIN_TEXT >> 8, LOSS_TEXT & 0xFF, LOSS_TEXT >> 8, # winlosstext
		raw.call(0x5E), # startbattle
		Gen2WorldScript.SETEVENT, TRAINER_FLAG & 0xFF, TRAINER_FLAG >> 8,
		raw.call(0x5F), # reloadmapafterbattle
		raw.call(0x90), # end
	]
	var tutorial_script: Array = [
		raw.call(0x5C), TRAINER_SPECIES, 5, # loadwildmon
		raw.call(0x60), 3, # catchtutorial
		raw.call(0x90), # end
	]
	RomCache.write_json(RomCache.world_scripts_path(cache_directory), {
		Gen2WorldScript.pointer_key(BANK, TRAINER_SCRIPT): script,
		Gen2WorldScript.pointer_key(BANK, TUTORIAL_SCRIPT): tutorial_script,
	})
	RomCache.write_json(RomCache.world_text_path(cache_directory), {
		Gen2WorldScript.pointer_key(BANK, SEEN_TEXT): _text("RIVAL noticed you."),
		Gen2WorldScript.pointer_key(BANK, WIN_TEXT): _text("YOU WON."),
		Gen2WorldScript.pointer_key(BANK, LOSS_TEXT): _text("YOU LOST."),
	})
	RomCache.write_json(RomCache.world_standard_scripts_path(cache_directory), {})
	RomCache.write_json(RomCache.world_movements_path(cache_directory), {})

	var meta: Array = []
	for tile: int in Gen2Layout.MAP_BLOCK_TILE_WIDTH * Gen2Layout.MAP_BLOCK_TILE_WIDTH:
		meta.append(tile)
	var palette_map: Array = []
	palette_map.resize((Gen2Layout.TILESET_TILE_COUNT + 1) / 2)
	palette_map.fill(0)
	RomCache.write_json(RomCache.world_tilesets_path(cache_directory), [{
		"number": 0,
		"block_count": 1,
		"tile_count": Gen2Layout.TILESET_TILE_COUNT,
		"meta": meta,
		"collision": [],
		"palette_map": palette_map,
		"animation_commands": [],
	}])
	var palettes: Array = []
	for _group: int in 42:
		palettes.append([0x7FFF, 0x421F, 0x2108, 0])
	RomCache.write_json(RomCache.world_palettes_path(cache_directory), palettes)
	RomCache.write_json(RomCache.world_animation_assets_path(cache_directory), {})


static func _write_overworld_graphics(cache_directory: String) -> void:
	RomCache.write_json(RomCache.overworld_sprites_path(cache_directory), [{
		"number": TRAINER_SPRITE,
		"address": 0x4000,
		"bank": BANK,
		"bytes": 64,
		"tiles": 4,
		"type": Gen2WorldSprite.TYPE_STILL,
		"palette": 0,
	}])
	var palettes: Array = []
	for _group: int in Gen2Layout.OVERWORLD_SPRITE_PALETTE_GROUP_COUNT:
		palettes.append([0x7FFF, 0x421F, 0x2108, 0])
	RomCache.write_json(RomCache.overworld_sprite_palettes_path(cache_directory), palettes)

	var tiles: PackedByteArray = PackedByteArray()
	tiles.resize(Gen2Layout.TILESET_TILE_COUNT * PokeTiles.TILE_PIXELS)
	tiles.fill(1)
	RomCache.write_indices(RomCache.world_tile_path(cache_directory, 0), tiles)

	var sprite: PackedByteArray = PackedByteArray()
	sprite.resize(4 * PokeTiles.TILE_PIXELS)
	sprite.fill(1)
	RomCache.write_indices(RomCache.overworld_sprite_path(cache_directory, TRAINER_SPRITE), sprite)

	## `MonMenuIcons`, one row per species: every one of them icon 1, which is
	## all anything drawing a party icon or a visible encounter needs here.
	var menu_icons: PackedByteArray = PackedByteArray()
	menu_icons.resize(Gen2Layout.SPECIES_COUNT)
	menu_icons.fill(1)
	RomCache.write_indices(RomCache.mon_menu_icons_path(cache_directory), menu_icons)
	var icon: PackedByteArray = PackedByteArray()
	icon.resize(8 * PokeTiles.TILE_PIXELS)
	icon.fill(1)
	RomCache.write_indices(RomCache.overworld_icon_path(cache_directory, 1), icon)


## `engine/events/name_rater.asm`'s ten boxes, shortened but keeping the two
## things the routine reads: which ending each is, and the `wStringBuffer1`
## markers `_NameRaterPerfectNameText` carries twice.
static func _write_name_rater_text(manifest: Dictionary) -> void:
	manifest["name_rater_text"] = {
		"hello": "Hello, hello!",
		"which_mon": "Which POKéMON?",
		"better_name": "Hm… <RAM_D073>…\nA decent name.",
		"what_name": "What name, then?",
		"finished": "That's a better\nname than before!",
		"come_again": "OK, then. Come\nagain sometime.",
		"perfect_name": "Hm… <RAM_D073>?\nTreat <RAM_D073>\nwith loving care.",
		"egg": "Whoa… That's just\nan EGG.",
		"same_name": "But this new name\nis much better!",
		"named": "This POKéMON is\nnow named <RAM_D073>.",
	}


## `engine/events/move_deleter.asm`'s eight, shortened the same way: which
## ending each is, and the one `wStringBuffer1` marker `_AskDeleteMoveText`
## carries.
static func _write_move_deleter_text(manifest: Dictionary) -> void:
	manifest["move_deleter_text"] = {
		"knows_one": "That POKéMON knows\nonly one move.",
		"ask_delete": "Oh, make it forget\n<RAM_D073>?",
		"forgot": "Done! Your POKéMON\nforgot the move.",
		"egg": "An EGG doesn't\nknow any moves!",
		"come_again": "No? Come visit me\nagain.",
		"which_move": "Which move should\nit forget, then?",
		"intro": "Um… I'm the MOVE\nDELETER.",
		"which_mon": "Which POKéMON?",
	}


## The Day-Care's thirty-three, shortened to the two things the routines read:
## which of them waits for a press, and the markers `_IllRaiseYourMonText`,
## `_YourMonHasGrownText` and `_GotBackMonText` carry.
static func _write_day_care_text(manifest: Dictionary) -> void:
	var texts: Dictionary = {
		"man_intro": "I'm the DAY-CARE
MAN.",
		"man_intro_egg": "Do you know about
EGGS?",
		"lady_intro": "I'm the DAY-CARE
LADY.",
		"lady_intro_egg": "Do you know about
EGGS?",
		"which_one": "What should I
raise for you?",
		"only_one_mon": "But you have just
one POKéMON.",
		"cant_accept_egg": "I can't accept an
EGG.",
		"remove_mail": "Remove MAIL before
you come see me.",
		"last_healthy_mon": "What will you
battle with?",
		"ill_raise": "OK. I'll raise
your <RAM_D073>.",
		"come_back_later": "Come back for it
later.",
		"are_we_geniuses": "Want to see your
<RAM_D073>?",
		"has_grown": "Grown by <NUM_D074>.
It costs ¥<NUM_D075>.",
		"perfect_heres_your_mon": "Perfect! Here's
your POKéMON.",
		"got_back": "<PLAYER> got back
<RAM_D073>.",
		"back_already": "Back already? It
needs more time.",
		"have_no_room": "You have no room
for it.",
		"not_enough_money": "You don't have
enough money.",
		"oh_fine_then": "Oh, fine then.",
		"come_again": "Come again.",
		"not_yet": "Not yet…",
		"found_an_egg": "Your POKéMON had
an EGG! You want it?",
		"received_egg": "<PLAYER> received
the EGG!",
		"take_good_care": "Take good care of
it.",
		"ill_keep_it": "Well then, I'll
keep it. Thanks!",
		"no_room_for_egg": "You have no room
in your party.",
		"left_with_lady": "It's <RAM_DEF6> that
was left with the
DAY-CARE LADY.",
		"left_with_man": "It's <RAM_DEF6> that
was left with the
DAY-CARE MAN.",
		"brimming_with_energy": "It's brimming with
energy.",
		"no_interest": "It has no interest
in <RAM_D073>.",
		"appears_to_care": "It appears to care
for <RAM_D073>.",
		"friendly": "It's friendly with
<RAM_D073>.",
		"shows_interest": "It shows interest
in <RAM_D073>.",
	}
	manifest["day_care_text"] = texts


## The start menu's nine descriptions and the pack's five texts, as the cartridge
## words them. The two toss texts keep [Gen2TextStream]'s markers, since what
## fills them is only known while the box is up.
static func _write_menu_text(manifest: Dictionary) -> void:
	manifest["menu_text"] = {
		"descriptions": {
			"pokedex": "POKéMON\ndatabase",
			"pokemon": "Party PKMN\nstatus",
			"pack": "Contains\nitems",
			"pokegear": "Trainer's\nkey device",
			"player": "Your own\nstatus",
			"save": "Save your\nprogress",
			"option": "Change\nsettings",
			"exit": "Close this\nmenu",
			"quit": "Quit and\nbe judged.",
		},
		"oak_no_time": "OAK: <PLAYER>!\nThis isn't the\ntime to use that!",
		"no_mon": "You don't have a\nPOKéMON!",
		"toss_ask": "Throw away how\nmany?",
		"toss_ask_quantity": "Throw away <NUM_D009>\n<RAM_CF7E>(S)?",
		"toss_threw": "Threw away\n<RAM_CF7E>(S).",
		"blue_card": "You now have\n<NUM_DC4B> points.",
		"sent_trophy_home": "There was a trophy\ninside!\ue000<RAM_D47D> sent the\ntrophy home.",
	}


## The `data/text/battle.asm` texts these tests read, as the importer leaves
## them: markers for the names and buffers, and the source's own breaks.
static func _write_battle_text(manifest: Dictionary) -> void:
	var scroll: String = Gen2TextStream.SCROLL_BREAK
	manifest["battle_text"] = {
		"AttackMissedText": "<USER>'s\nattack missed!",
		"CriticalHitText": "A critical hit!",
		"SuperEffectiveText": "It's super-\neffective!",
		"NotVeryEffectiveText": "It's not very\neffective…",
		"RecoilText": "<USER>'s\nhit with recoil!",
		"IsConfusedText": "<USER>\nis confused!",
		"HurtItselfText": "It hurt itself in\nits confusion!",
		"ButItFailedText": "But it failed!",
		"BattleText_MonFainted": "<RAM_D073>\nfainted!",
		"BattleText_MonHasNoMovesLeft": "<RAM_C621>\nhas no moves left!",
		"BattleText_TheresNoPPLeftForThisMove": "There's no PP left\nfor this move!",
		"BattleText_TheMoveIsDisabled": "The move is\nDISABLED!",
		"BattleText_EnemyMonFainted": "Enemy <RAM_C616>\nfainted!",
		"BattleText_StringBuffer1GrewToLevel": "<RAM_D073> grew to\nlevel <NUM_D143>!",
		"BattleText_GotAwaySafely": "Got away safely!",
		"BattleText_UserFledUsingAStringBuffer1": "<USER>\nfled using a" + scroll + "<RAM_D073>!",
		"BattleText_TheresNoEscapeFromTrainerBattle":
			"No! There's no\nrunning from a" + scroll + "trainer battle!",
		"BattleText_CantEscape": "Can't escape!",
		"BattleText_CantEscape2": "Can't escape!",
		"BattleText_WildFled": "Wild <RAM_C616>\nfled!",
		"BattleText_EnemyWasDefeated": "<ENEMY>\nwas defeated!",
		"BattleText_EnemySentOut": "<ENEMY>\nsent out" + scroll + "<RAM_C616>!",
	}


## `PokemonCenterPC`'s two row runs, its `.WhichPC` lists and the six texts the
## routine prints, as the cartridge words them.
## One word per Unown form, each opening on its own letter the way
## `UnownWords`' do, so a test can tell which form the dex is showing.
static func _write_unown_words(manifest: Dictionary) -> void:
	var words: Array = []
	for form: int in Gen2Layout.UNOWN_FORMS:
		words.append("%sWORD" % char("A".unicode_at(0) + form))
	manifest["unown_words"] = words


## `_UnownPuzzle`'s seven strips and its one palette. Nothing here is the
## cartridge's picture: what the screen needs from the cache is a strip of the
## right length per name, since the doubling and the borders are arithmetic over
## whatever is in them. Each strip is filled with a different index so a tile
## drawn from the wrong one is visible rather than merely different.
static func _write_unown_puzzle(cache_directory: String, manifest: Dictionary) -> void:
	var sheets: Dictionary = manifest.get("tiles", {})
	var rows: Array = [["tile_borders", Gen2Layout.UNOWN_PUZZLE_BORDER_TILES]]
	rows.append(["cursor", 4])
	rows.append(["start_cancel", 19])
	var side: int = Gen2Layout.UNOWN_PUZZLE_PICTURE_TILES
	for name: String in Gen2Layout.UNOWN_PUZZLE_PICTURES:
		rows.append([name, side * side])
	var fill: int = 0
	for row: Array in rows:
		var key: String = "unown_puzzle_%s" % String(row[0])
		var tile_count: int = int(row[1])
		var indices: PackedByteArray = PackedByteArray()
		indices.resize(tile_count * PokeTiles.TILE_PIXELS)
		indices.fill(fill % 4)
		fill += 1
		RomCache.write_indices(RomCache.tile_path(cache_directory, key), indices)
		sheets[key] = {
			"width": tile_count * PokeTiles.TILE_WIDTH,
			"height": PokeTiles.TILE_HEIGHT,
			"tiles": tile_count,
			"first_code": 0,
			"bits": 2,
		}
	manifest["tiles"] = sheets
	## PREDEFPAL_UNOWN_PUZZLE as the cartridge stores it.
	manifest["unown_puzzle"] = {"palette": [0x7FFF, 0x2E98, 0x2DB2, 0x0000]}


## `_SlotMachine`'s three strips, its three reels, its tilemap and its sixteen
## palettes. The strips are not the cartridge's picture: what the screen needs
## from the cache is a run of the right length per name, since every symbol is
## addressed by tile number. The reels *are* the cartridge's, because the rules
## read them.
## `MagnetTrainBGTiles` and `MagnetTrainTilemap`, whose codes only have to be
## tiles of the tileset's first graphics block, which is what the check on the
## real cartridges reads them as.
static func _write_magnet_train(manifest: Dictionary) -> void:
	var bg: Array = []
	for cell: int in Gen2Layout.MAGNET_TRAIN_BG_BYTES:
		bg.append(cell % Gen2Layout.TILESET_BLOCK_TILES)
	var fg: Array = []
	for cell: int in Gen2Layout.MAGNET_TRAIN_FG_BYTES:
		fg.append((cell + 1) % Gen2Layout.TILESET_BLOCK_TILES)
	manifest["magnet_train"] = {"bg": bg, "fg": fg}


static func _write_slots(cache_directory: String, manifest: Dictionary) -> void:
	var sheets: Dictionary = manifest.get("tiles", {})
	var fill: int = 1
	for row: Array in Gen2Layout.SLOTS_SECTION:
		if String(row[1]) != "lz":
			continue
		var name: String = String(row[0])
		var tile_count: int = int(row[2])
		var indices: PackedByteArray = PackedByteArray()
		indices.resize(tile_count * PokeTiles.TILE_PIXELS)
		indices.fill(fill % 4)
		fill += 1
		RomCache.write_indices(RomCache.tile_path(cache_directory, name), indices)
		sheets[name] = {
			"width": tile_count * PokeTiles.TILE_WIDTH,
			"height": PokeTiles.TILE_HEIGHT,
			"tiles": tile_count,
			"first_code": 0,
			"bits": 2,
		}
	manifest["tiles"] = sheets
	var tilemap: Array = []
	for cell: int in Gen2Layout.SLOTS_TILEMAP_BYTES:
		tilemap.append(cell % 0x25)
	var palettes: Array = []
	for slot: int in Gen2Layout.SLOTS_PALETTES * Gen2Layout.PREDEF_PALETTE_COLORS:
		palettes.append([0x7FFF, 0x2E98, 0x2DB2, 0x0000][slot % 4])
	manifest["slots"] = {
		"reels": SLOT_REELS, "tilemap": tilemap, "palettes": palettes,
	}
	manifest["slots_text"] = {
		"bet_how_many": "Bet how many\ncoins?", "start": "Start!",
		"not_enough_coins": "Not enough\ncoins.",
		"ran_out_of_coins": "Darn… Ran out of\ncoins…",
		"play_again": "Play again?", "lined_up": "lined up!\nWon <RAM_D086> coins!",
		"darn": "Darn!",
	}


## `_CardFlip`'s five strips, its board and its nine palettes, written the way
## the slot machine's are: the strips are runs of the right length rather than
## the cartridge's picture, and the board is the cartridge's own tilemap shape,
## since the lamp column is what the screen writes into.
static func _write_card_flip(cache_directory: String, manifest: Dictionary) -> void:
	var sheets: Dictionary = manifest.get("tiles", {})
	var fill: int = 1
	for row: Array in Gen2Layout.CARD_FLIP_SECTION:
		var name: String = String(row[0])
		var tile_count: int = int(row[2])
		var indices: PackedByteArray = PackedByteArray()
		indices.resize(tile_count * PokeTiles.TILE_PIXELS)
		indices.fill(fill % 4)
		fill += 1
		RomCache.write_indices(RomCache.tile_path(cache_directory, name), indices)
		sheets[name] = {
			"width": tile_count * PokeTiles.TILE_WIDTH,
			"height": PokeTiles.TILE_HEIGHT,
			"tiles": tile_count,
			"first_code": 0,
			"bits": 2,
		}
	manifest["tiles"] = sheets
	var board: Array = []
	for row: int in Gen2Layout.CARD_FLIP_TILEMAP_ROWS:
		for column: int in Gen2Layout.CARD_FLIP_TILEMAP_COLUMNS:
			board.append(
				Gen2Layout.CARD_FLIP_LIGHT_OFF_TILE if column == 0 else column + row
			)
	var palettes: Array = []
	for slot: int in Gen2Layout.CARD_FLIP_PALETTES * Gen2Layout.PREDEF_PALETTE_COLORS:
		palettes.append([0x7FFF, 0x2E98, 0x2DB2, 0x0000][slot % 4])
	manifest["card_flip"] = {"tilemap": board, "palettes": palettes}
	manifest["card_flip_text"] = {
		"play_with_three_coins": "Play with three\ncoins?",
		"not_enough_coins": "Not enough coins…",
		"choose_a_card": "Choose a card.",
		"place_your_bet": "Place your bet.",
		"play_again": "Want to play\nagain?",
		"shuffled": "The cards have\nbeen shuffled.",
		"yeah": "Yeah!", "darn": "Darn…",
	}


## `Reel1Tilemap`, `Reel2Tilemap` and `Reel3Tilemap`, which are the rules' own
## data rather than art and so are the cartridge's bytes here.
const SLOT_REELS: Array = [
	[
		0x00, 0x08, 0x14, 0x0C, 0x10, 0x00, 0x08, 0x14, 0x0C, 0x10,
		0x04, 0x08, 0x14, 0x0C, 0x10, 0x00, 0x08, 0x14,
	],
	[
		0x00, 0x0C, 0x08, 0x10, 0x14, 0x04, 0x0C, 0x08, 0x10, 0x14,
		0x04, 0x0C, 0x08, 0x10, 0x14, 0x00, 0x0C, 0x08,
	],
	[
		0x00, 0x0C, 0x08, 0x10, 0x14, 0x0C, 0x08, 0x10, 0x14, 0x0C,
		0x04, 0x08, 0x10, 0x14, 0x0C, 0x00, 0x0C, 0x08,
	],
]


## `DecorationAttributes` in the shape a real cache carries: the seven category
## headers at the ids the source gives them, one decoration behind each, and the
## ornament category's second member, since two on one category is what
## `DecoAction_AskWhichSide` and the CANCEL row's own cut-off need. The names are
## the fixture's own.
static func _write_decorations(manifest: Dictionary) -> void:
	var attributes: Array = []
	var names: Array = []
	for deco: int in DECORATION_ROWS:
		attributes.append({"type": 1, "name": deco, "action": 0, "flag": 0, "sprite": 0})
		names.append("DECO%d" % deco)
	for row: Array in DECORATION_FIXTURE:
		attributes[int(row[0])] = {
			"type": 1, "name": int(row[0]), "action": int(row[1]),
			"flag": int(row[2]), "sprite": int(row[3]),
		}
	## `DecorationIDs`, the `DECOFLAG_*` order. The fixture's set-up rows come
	## first, in id order, and the two trophy dolls sit at the source's own 43 and
	## 44 so the trophy boxes reach them; the run between is the CANCEL row, which
	## is what an index no fixture decoration answers gives on a cartridge too.
	var ids: Array = []
	for _index: int in Gen2Layout.DECORATION_ID_COUNT:
		ids.append(0)
	var flag_index: int = 0
	for row: Array in DECORATION_FIXTURE:
		var deco: int = int(row[0])
		if deco == DECO_GOLD_TROPHY_DOLL or deco == DECO_SILVER_TROPHY_DOLL:
			continue
		var pair: Variant = Gen2WorldDecoration.ACTIONS.get(int(row[1]), null)
		if pair is Array and bool((pair as Array)[1]):
			ids[flag_index] = deco
			flag_index += 1
	ids[Gen2WorldDecoration.DECOFLAG_GOLD_TROPHY_DOLL] = DECO_GOLD_TROPHY_DOLL
	ids[Gen2WorldDecoration.DECOFLAG_SILVER_TROPHY_DOLL] = DECO_SILVER_TROPHY_DOLL
	manifest["decorations"] = {"attributes": attributes, "names": names, "ids": ids}


static func _write_pokecenter_pc(manifest: Dictionary) -> void:
	manifest["pokecenter_pc"] = {
		"rows": {
			"players_pc": "<PLAYER>'s PC", "bills_pc": "BILL's PC",
			"oaks_pc": "PROF.OAK's PC", "hall_of_fame": "HALL OF FAME",
			"turn_off": "TURN OFF",
		},
		"lists": [[1, 0, 4], [1, 0, 2, 4], [1, 0, 2, 3, 4]],
		"players_rows": {
			"withdraw_item": "WITHDRAW ITEM", "deposit_item": "DEPOSIT ITEM",
			"toss_item": "TOSS ITEM", "mail_box": "MAIL BOX",
			"decoration": "DECORATION", "turn_off": "TURN OFF",
			"log_off": "LOG OFF",
		},
		"players_lists": [[0, 1, 2, 3, 5], [0, 1, 2, 3, 4, 6]],
		"texts": {
			"cant_use": "Bzzzzt! You must\nhave a #MON to\nuse this!",
			"players_turn_on": "<PLAYER> turned on\nthe PC.",
			"ask_what_do": "What do you want\nto do?",
			"how_many_withdraw": "How many do you\nwant to withdraw?",
			"withdrew": "Withdrew <NUM_D10C>\n<RAM_D086>(S).",
			"no_room_withdraw": "There's no room\nfor more items.",
			"no_items": "No items here!",
			"how_many_deposit": "How many do you\nwant to deposit?",
			"deposited": "Deposited <NUM_D10C>\n<RAM_D086>(S).",
			"no_room_deposit": "There's no room to\nstore items.",
			"turn_on": "<PLAYER> turned on\nthe PC.",
			"whose": "Access whose PC?",
			"bills_pc": "BILL's PC\naccessed.",
			"players_pc": "Accessed own PC.",
			"oaks_pc": "PROF.OAK's PC\naccessed.",
			"closed": "…\nLink closed…",
		},
	}


## A short `CreditsScript` reaching every command, its four strings, the four
## scene palettes and `Credits_LoadBorderGFX.Frames`. The two profiles differ the
## way the cartridges do: Crystal gives a scene three palettes and sixteen banner
## blocks, Gold and Silver one palette and thirteen.
static func _write_credits(
	cache_directory: String, manifest: Dictionary, crystal: bool
) -> void:
	var frames: Array = []
	if crystal:
		for block: int in Gen2Layout.CREDITS_SCENES * Gen2Layout.CREDITS_SCENE_FRAMES:
			frames.append(block)
	else:
		for scene: int in Gen2Layout.CREDITS_SCENES - 1:
			frames.append_array([scene * 3, scene * 3 + 1, scene * 3, scene * 3 + 2])
		frames.append_array([9, 10, 11, 12])
	## `GetCreditsPalette.UpdatePals` copies 24 bytes on Crystal and 8 twice on
	## the other two, which is three palettes against one.
	var scene_palettes: int = 3 if crystal else 1
	var palettes: Array = []
	for colour: int in Gen2Layout.CREDITS_SCENES * scene_palettes \
		* Gen2Layout.CREDITS_PALETTE_COLORS:
		palettes.append(0x0400 * (colour % 4) + colour)
	manifest["credits"] = {
		"script": [
			Gen2Layout.CREDITS_CLEAR,
			CREDITS_STAFF, 1,
			Gen2Layout.CREDITS_WAIT, 2,
			Gen2Layout.CREDITS_MUSIC,
			Gen2Layout.CREDITS_WAIT2, 1,
			Gen2Layout.CREDITS_WAIT, 1,
			Gen2Layout.CREDITS_SCENE, 1,
			CREDITS_NAME_A, 0,
			CREDITS_NAME_B, 2,
			Gen2Layout.CREDITS_WAIT, 2,
			CREDITS_COPYRIGHT, 1,
			Gen2Layout.CREDITS_WAIT, 1,
			Gen2Layout.CREDITS_THEEND,
			Gen2Layout.CREDITS_WAIT, 1,
			Gen2Layout.CREDITS_END,
		],
		"strings": [
			[0x80, 0x81, 0x82],
			[0x83, 0x84],
			## The copyright is the one string drawn out of `CopyrightGFX` and
			## the one printed from column 2.
			[
				Gen2Layout.COPYRIGHT_FIRST_CODE, Gen2Layout.COPYRIGHT_FIRST_CODE + 1,
				Gen2Credits.CODE_NEXT_LINE,
				Gen2Layout.COPYRIGHT_FIRST_CODE + 2,
			],
			## `#` and a `<NEXT>`, which are the two things `PlaceString` does
			## that placing a code does not.
			[Gen2Credits.CODE_POKE, 0x85, Gen2Credits.CODE_NEXT_LINE, 0x86],
		],
		"staff": CREDITS_STAFF,
		"copyright": CREDITS_COPYRIGHT,
		"scene_palettes": scene_palettes,
		"palettes": palettes,
		"frames": frames,
	}
	var sheets: Dictionary = manifest.get("tiles", {})
	var blocks: int = int(frames.max()) + 1
	for entry: Array in [
		["credits_border", Gen2Layout.CREDITS_BORDER_TILES, Gen2Layout.CREDITS_BORDER_FIRST_CODE],
		["credits_the_end", Gen2Layout.CREDITS_THE_END_TILES, Gen2Layout.CREDITS_THE_END_FIRST_CODE],
		["credits_mons", blocks * Gen2Layout.CREDITS_MON_FRAME_TILES, 0],
	]:
		var count: int = int(entry[1])
		var indices := PackedByteArray()
		indices.resize(count * PokeTiles.TILE_PIXELS)
		for tile: int in count:
			@warning_ignore("integer_division")
			var block: int = tile / Gen2Layout.CREDITS_MON_FRAME_TILES
			var index: int = block % CREDITS_BLOCK_INDEXES if entry[0] == "credits_mons" else 2
			for pixel: int in PokeTiles.TILE_PIXELS:
				## The strips are strips, so a tile's pixels are a column of the
				## row rather than a run of it.
				var y: int = pixel / PokeTiles.TILE_WIDTH
				indices[y * count * PokeTiles.TILE_WIDTH
					+ tile * PokeTiles.TILE_WIDTH + pixel % PokeTiles.TILE_WIDTH] = index
		RomCache.write_indices(RomCache.tile_path(cache_directory, String(entry[0])), indices)
		sheets[String(entry[0])] = {
			"width": count * PokeTiles.TILE_WIDTH,
			"height": PokeTiles.TILE_HEIGHT,
			"tiles": count,
			"first_code": int(entry[2]),
			"bits": 2,
		}
	manifest["tiles"] = sheets


## `GameFreakLogoGFX` and whichever object sheet the profile carries, as flat
## fills: what a page test checks is which tile lands where, not what is in it.
## The words below name the strip's own first tiles, so the ink index matters and
## the picture does not.
static func _write_splash_graphics(
	cache_directory: String, manifest: Dictionary, crystal: bool
) -> void:
	var sheets: Dictionary = manifest.get("tiles", {})
	## The 1bpp logo carries `PokeTiles.INK`, since that is the only index a 1bpp
	## graphic ever decodes to. The object sheets carry the Ditto fade's own
	## colour, which is the one both profiles' sprites are mostly drawn in and
	## the one `GameFreakLogo_Transform` moves.
	var counts: Dictionary = {
		"game_freak_logo": [Gen2Layout.PRESENTS_GFX_TILES, PokeTiles.INK],
	}
	if crystal:
		counts["game_freak_ditto"] = [
			Gen2Layout.PRESENTS_DITTO_TILES, Gen2Layout.PRESENTS_DITTO_FADE_COLOR,
		]
	else:
		counts["game_freak_stars"] = [
			Gen2Layout.PRESENTS_STARS_TILES, Gen2Layout.PRESENTS_DITTO_FADE_COLOR,
		]
	for name: String in counts:
		var tile_count: int = int(counts[name][0])
		var indices: PackedByteArray = PackedByteArray()
		indices.resize(tile_count * PokeTiles.TILE_PIXELS)
		indices.fill(int(counts[name][1]))
		RomCache.write_indices(RomCache.tile_path(cache_directory, name), indices)
		sheets[name] = {
			"width": tile_count * PokeTiles.TILE_WIDTH,
			"height": PokeTiles.TILE_HEIGHT,
			"tiles": tile_count,
			"first_code": 0,
			"bits": 1 if name == "game_freak_logo" else 2,
		}
	manifest["tiles"] = sheets
	## PREDEFPAL_GAMEFREAK_LOGO_OB, and on Crystal `gfx/splash/ditto.pal` with the
	## sixteen-step fade, all as the cartridge stores them.
	var palettes: Dictionary = {"object": [0x7FFF, 0x7FFF, 0x03D9, 0x03D9]}
	if crystal:
		palettes["ditto"] = [0x7FFF, 0x016D, 0x7197, 0x0000]
		var fade: Array = []
		for step: int in Gen2Layout.PRESENTS_DITTO_FADE_COLORS:
			fade.append(0x7197 - step)
		palettes["ditto_fade"] = fade
	manifest["presents_palettes"] = palettes


static func _write_battle_graphics(cache_directory: String, manifest: Dictionary) -> void:
	var sheets: Dictionary = {}
	var sheet_tiles: Dictionary = {
		"exp_bar": [Gen2Layout.EXP_BAR_TILES, 2],
		"battle_font": [Gen2Layout.BATTLE_FONT_TILES, 1],
		## `_LoadFontsExtra1`'s strip, on an index of its own so a code the
		## battle strip also owns says which of the two it was drawn from.
		"font_extra": [Gen2Layout.FONT_EXTRA_TILES, 2],
		"enemy_hud": [Gen2Layout.ENEMY_HUD_TILES, 2],
		"player_hud": [Gen2Layout.PLAYER_HUD_TILES, 3],
		"font": [Gen2Layout.FONT_TILES, 3],
		## A different index from the font's, so a glyph written over the box's
		## own border (`ScrollingMenu_UpdateDisplay`'s two arrows) is visible as
		## something other than the frame it replaces.
		"frames": [Gen2Layout.FRAME_COUNT * Gen2Layout.FRAME_TILES, 2],
		## The trainer card's own sheets. Flat fills like the rest of these: the
		## card's layout is what a test checks, and real artwork would say
		## nothing about it.
		"card_status": [Gen2Layout.CARD_STATUS_TILES, 1],
		"card_leaders": [Gen2Layout.CARD_LEADER_TILES, 2],
		"card_badges": [Gen2Layout.CARD_BADGE_TILES, 3],
		"card_frame": [Gen2Layout.CARD_FRAME_TILES, 1],
		"card_pic_male": [Gen2Layout.CARD_PIC_TILES, 2],
		"card_pic_female": [Gen2Layout.CARD_PIC_TILES, 3],
		"card_right_corner": [Gen2Layout.CARD_RIGHT_CORNER_TILES, 1],
		## LoadNamingScreenGFX's four. The cursor gets its own index so the
		## bracket can be told from the keyboard under it.
		"naming_border": [Gen2Layout.NAMING_BORDER_TILES, 1],
		"naming_cursor": [Gen2Layout.NAMING_CURSOR_TILES, 2],
		"naming_middle_line": [Gen2Layout.NAMING_MARKER_TILES, 1],
		"naming_under_line": [Gen2Layout.NAMING_MARKER_TILES, 1],
		## `LoadGenderScreenLightBlueTile`'s one tile, on the index the real one
		## carries, since the page reads the fill out of it rather than assuming.
		"gender_screen": [Gen2Layout.GENDER_SCREEN_TILES, Gen2Layout.GENDER_SCREEN_FILL_INDEX],
		## `DrawIntroPlayerPic`'s ChrisPic and KrisPic, which `HOF_LoadTrainerFrontpic`
		## loads as well. A different index each, so a capture says which was drawn.
		"intro_player_male": [Gen2Layout.INTRO_PLAYER_PIC_TILES, 2],
		"intro_player_female": [Gen2Layout.INTRO_PLAYER_PIC_TILES, 3],
		## `ShrinkPlayer`'s two pictures, flat fills like the rest: what a test
		## checks is when each is drawn, not what is in it.
		"shrink_1": [Gen2Layout.SHRINK_PIC_TILES, 2],
		"shrink_2": [Gen2Layout.SHRINK_PIC_TILES, 1],
		## `CopyrightGFX`, four tiles rather than the cartridge's twenty-nine:
		## the string below names those four, and what a test checks is where
		## each lands.
		"copyright": [COPYRIGHT_TILES, 3],
		## `Pokegear_LoadGFX`'s three sheets, at their real lengths so a page can
		## address every tile a region map or a card frame names.
		"town_map": [Gen2Layout.TOWN_MAP_TILES, 1],
		"pokegear": [Gen2Layout.POKEGEAR_TILES, 2],
		"pokegear_sprites": [Gen2Layout.POKEGEAR_SPRITE_TILES, 3],
		"dex_nest_icon": [Gen2Layout.DEX_NEST_ICON_TILES, 3],
		## `'▲'`, the single tile a scrolling menu draws its own arrow from.
		"up_arrow": [1, 3],
		"phone_icon": [1, 3],
		## `Pokedex_LoadGFX`'s two runs, `LoadQuestionMarkPic`'s pic, `UnownFont`
		## and the footprint grid, at
		## their real lengths so the dex page can address every tile a layout
		## names. Flat fills like the rest: what a test checks is where each
		## lands.
		"pokedex": [Gen2Layout.POKEDEX_TILES, 1],
		"pokedex_slowpoke": [Gen2Layout.POKEDEX_SLOWPOKE_TILES, 2],
		"pokedex_question_mark": [Gen2Layout.POKEDEX_QUESTION_MARK_TILES, 2],
		"unown_font": [Gen2Layout.UNOWN_FONT_TILES, 3],
		"footprints": [Gen2Layout.FOOTPRINT_SLOTS * Gen2Layout.FOOTPRINT_TILES, 1],
		## `gfx/mail.asm`'s one run and `_ComposeMailMessage.MailIcon`. The run
		## is at its real length so every `Load*MailGFX` program can address it;
		## a flat fill of ink is what makes each type's own tiles visible.
		"mail_gfx": [Gen2Layout.MAIL_GFX_TILES, PokeTiles.INK],
		"mail_icon": [Gen2Layout.MAIL_ICON_TILES, 2],
	}
	## The font, the frames and `FontExtra` are the sheets addressed by character
	## code rather than by slot, so each needs its real first code. A frames sheet
	## left on 0 draws nothing at all, since every box-drawing code is then past
	## the end of the strip.
	var first_codes: Dictionary = {
		"font": Gen2Layout.FONT_FIRST_CODE,
		"font_extra": Gen2Layout.FONT_EXTRA_FIRST_CODE,
		"frames": Gen2Layout.FRAME_FIRST_CODE,
		"copyright": Gen2Layout.COPYRIGHT_FIRST_CODE,
		"up_arrow": Gen2Text.UP_ARROW_CODE,
		"phone_icon": Gen2Text.PHONE_CODE,
	}
	for name: String in sheet_tiles:
		var tile_count: int = int(sheet_tiles[name][0])
		var indices: PackedByteArray = PackedByteArray()
		indices.resize(tile_count * PokeTiles.TILE_PIXELS)
		indices.fill(int(sheet_tiles[name][1]))
		RomCache.write_indices(RomCache.tile_path(cache_directory, name), indices)
		sheets[name] = {
			"width": tile_count * PokeTiles.TILE_WIDTH,
			"height": PokeTiles.TILE_HEIGHT,
			"tiles": tile_count,
			"first_code": int(first_codes.get(name, 0)),
			"bits": 1,
		}
	manifest["tiles"] = sheets
	manifest["card_palettes"] = {
		"background": [
			[0x7FFF, 0x0000], [0x001F, 0x0000], [0x03E0, 0x0000], [0x7C00, 0x0000],
			[0x7FE0, 0x0000], [0x03FF, 0x0000], [0x7C1F, 0x0000], [0x4210, 0x0000],
		],
		"badge": [0x7FFF, 0x5ABA, 0x49EF, 0x0000],
	}
	## `MailItems` and `LoadMailPalettes.MailPals`, at their real numbers: the
	## item number is what `MailGFXPointers` is walked with, so a stand-in there
	## would reach the wrong type.
	manifest["mail_items"] = Gen2MailPage.ITEM_NUMBERS.duplicate()
	var mail_palettes: Array = []
	for index: int in Gen2Layout.MAIL_PALETTE_COUNT:
		mail_palettes.append([0x7FFF, 0x2A9F + index, 0x195A, 0x0000])
	manifest["mail_palettes"] = mail_palettes
	## `_CGB_Pokedex`'s three: PREDEFPAL_POKEDEX and the two the screen loads
	## beside it (gfx/pokedex/question_mark.pal and cursor.pal).
	manifest["pokedex_palettes"] = {
		"interface": [0x7FFF, 0x2A9F, 0x195A, 0x0000],
		"question_mark": [0x2EB, 0x227, 0xCC6, 0x584],
		"cursor": [0x0000, 0x2EB, 0x227, 0x0000],
	}
	## `gfx/new_game/gender_screen.pal`'s own four colours.
	manifest["gender_screen_palette"] = [0x7FFF, 0x7FC9, 0x7D61, 0x0000]
	## `CopyrightString`'s shape: three `next`-separated rows of the strip's own
	## codes, and PREDEFPAL_GAMEFREAK_LOGO_BG, whose first colour is black.
	var copyright_string: Array = []
	for row: int in Gen2Layout.COPYRIGHT_STRING_ROWS:
		if row > 0:
			copyright_string.append(Gen2Layout.COPYRIGHT_STRING_NEXT)
		for index: int in COPYRIGHT_TILES:
			copyright_string.append(Gen2Layout.COPYRIGHT_FIRST_CODE + index)
	manifest["copyright_string"] = copyright_string
	manifest["copyright_palette"] = [0x0000, 0x2D68, 0x56B5, 0x7FFF]
	manifest["bar_palettes"] = {
		"hp_green": [0x02E0, 0x02E0],
		"hp_yellow": [0x02BF, 0x02BF],
		"hp_red": [0x001F, 0x001F],
		"exp": [0x7E24, 0x7E24],
	}
	manifest["town_map"] = _town_map()
	manifest["oak_ratings"] = _oak_ratings()

	manifest["atlases"] = BattleFixture.write_pic_atlases(cache_directory, 1)


## `OakRatings` and the four texts around it, at the real table's shape. The
## thresholds are the cartridge's own, since what a test checks is the band a
## caught count lands in; the texts are short stand-ins.
static func _oak_ratings() -> Dictionary:
	var rows: Array = []
	for index: int in Gen2Layout.OAK_RATING_COUNT:
		rows.append({
			"threshold": OAK_THRESHOLDS[index],
			"sfx": OAK_FIRST_SFX + index,
			"text": "RATING%02d" % (index + 1),
		})
	return {
		"ask": "RATE?",
		"level": "LEVEL:",
		"counts": "<RAM_D099> SEEN\n<RAM_D0AC> OWNED",
		"closed": "CLOSED.",
		"ratings": rows,
	}


## `JohtoMap`, `KantoMap`, `TownMapPals` and `Landmarks`, at their real shapes.
## The two region maps are flat fills of one tile each so a page test can tell
## which one was drawn, and each landmark is placed on its own cell so a cursor
## position is checkable; only the two named below carry real coordinates and a
## line break, which is what the name box is tested with.
static func _town_map() -> Dictionary:
	var johto: Array = []
	var kanto: Array = []
	for cell: int in Gen2Layout.TOWN_MAP_REGION_CELLS:
		johto.append(TOWN_MAP_JOHTO_TILE)
		kanto.append(TOWN_MAP_KANTO_TILE)
	var palette_map: Array = []
	for index: int in Gen2Layout.TOWN_MAP_PALETTE_MAP_BYTES:
		## Every even tile earth, every odd one mountain, so a tile's palette is
		## a function of its number and nothing else.
		palette_map.append((TOWN_MAP_MOUNTAIN << 4) | TOWN_MAP_EARTH)
	var palettes: Array = []
	var palettes_female: Array = []
	for slot: int in Gen2Layout.TOWN_MAP_PALETTES:
		for index: int in Gen2Layout.TOWN_MAP_PALETTE_COLORS:
			palettes.append(Gen2Layout.TOWN_MAP_PALETTE_FIRST_COLOR if index == 0 else slot)
			palettes_female.append(
				Gen2Layout.TOWN_MAP_PALETTE_FIRST_COLOR if index == 0 else slot + 0x100
			)
	var landmarks: Array = []
	for index: int in Gen2Layout.LANDMARK_COUNT:
		landmarks.append({"x": index, "y": index, "codes": _codes("SPECIAL")})
	landmarks[1] = {"x": 140, "y": 100, "codes": _codes("NEW BARK<BSP>TOWN")}
	landmarks[2] = {"x": 128, "y": 100, "codes": _codes("ROUTE 29")}
	## The three card tilemaps, each a flat fill of the Pokegear sheet's own
	## blank: a card test reads what the page draws over one, never the art.
	var cards: Dictionary = {}
	for card: String in Gen2Layout.POKEGEAR_CARD_ORDER:
		var cells: Array = []
		for cell: int in Gen2Layout.POKEGEAR_CARD_CELLS:
			cells.append(Gen2TownMapPage.CARD_BLANK_TILE)
		cards[card] = cells
	return {
		"johto": johto,
		"kanto": kanto,
		"palette_map": palette_map,
		"palettes": palettes,
		"palettes_female": palettes_female,
		"landmarks": landmarks,
		"cards": cards,
		"card_texts": {
			"ask_who": "WHOM TO CALL?", "press_button": "PRESS A BUTTON",
			"ask_delete": "DELETE THIS NUMBER?",
			"ellipse": "...", "out_of_service": "NO SERVICE HERE",
		},
	}


## A landmark name as `GetLandmarkName` copies it, with `<BSP>` written out.
static func _codes(name: String) -> Array:
	var out: Array = []
	for part: String in name.split("<BSP>"):
		if not out.is_empty():
			out.append(TOWN_MAP_BREAK_CODE)
		for code: int in Gen2Text.encode(part):
			out.append(code)
	return out


static func _text(text: String) -> Array:
	var out: Array = [Gen2WorldScript.TEXT_START]
	for byte: int in Gen2Text.encode(text):
		out.append(byte)
	out.append(Gen2WorldScript.TEXT_TERMINATOR)
	return out


## The frames of a `FadeToMenu` or a `CloseSubmenu` the world is inside, spent: the
## white a menu opens and closes behind, which no screen under it can skip.
static func settle_menu_fade(screen: Gen2WorldScreen) -> void:
	for _frame: int in MENU_FADE_FRAME_CAP:
		if not screen._menu_transition.active():
			return
		screen.advance_frame()


## The frames the screen is all white until the transition in flight is over.
static func white_frames(screen: Gen2WorldScreen) -> int:
	var white: int = 0
	for _frame: int in MENU_FADE_FRAME_CAP:
		if not screen._menu_transition.active():
			break
		white += 1 if screen._screen._white.visible else 0
		screen.advance_frame()
	return white


## A service host's `PrintText` spent to where it waits: the frames its letters,
## `Paragraph` and scrolls cost, and no press.
static func print_out(host: Gen2WorldServiceScreen) -> void:
	for _frame: int in PRINT_FRAME_CAP:
		if host._box == null or not host._box_up or not host._box.is_revealing():
			return
		host.advance_frame()


## The page standing in the host's message box once it has printed.
static func box_words(host: Gen2WorldServiceScreen) -> String:
	print_out(host)
	if host._box == null or not host._box_up:
		return host._summary
	return "\n".join(host._box.page_lines())


## A box printed out and answered with A.
static func press_through(host: Gen2WorldServiceScreen) -> void:
	print_out(host)
	host.handle_button(PokeButton.A)


## Holds DOWN for [param frames] of [member Gen2InputRuntime] repeat, pressing
## once through [param first], and answers the frames on which [param read]
## changed. A held-down list is the real thing: the runtime's clock, its gate and
## the screen's own repeat handling, with no frame spent but the ones counted.
static func hold_down(first: Callable, read: Callable, frames: int) -> Array[int]:
	var runtime: Gen2InputRuntime = Gen2InputRuntime.instance()
	## A stall left by an earlier press is spent before this one starts.
	for _frame: int in 30:
		runtime._advance_direction_repeat(Gen2InputRuntime.FRAME_SECONDS)
	var action: StringName = PokeButton.action(PokeButton.DOWN)
	Input.action_press(action)
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	runtime._input(down)
	first.call()
	var changed: Array[int] = []
	var at: Variant = read.call()
	for frame: int in frames:
		runtime._advance_direction_repeat(Gen2InputRuntime.FRAME_SECONDS)
		var now: Variant = read.call()
		if now != at:
			changed.append(frame + 1)
			at = now
	Input.action_release(action)
	runtime._advance_direction_repeat(Gen2InputRuntime.FRAME_SECONDS)
	return changed
