extends SceneTree

## Renders imported map blocks or the real field screen. `live help` prints [constant KIND_HELP].
##   Godot --headless --path . -s res://tools/preview_world.gd -- gold 1 1 /tmp/w.png
## GBA: game group map path [frames [x y [weather [held_action [avatar_flags [species]]]]]]; an action or banner
## starts 120 frames into the fade in, flags 8 surf. `emerald 0 34 /tmp/w.png 128 20 100 5 11` walks right in rain.
## DS, in a window: game 0 map path [steps [x z [way]]], such as `platinum 0 418 /tmp/w.png 30 180 850`.
##   Godot --path . -s res://tools/preview_world.gd -- crystal 26 2 /tmp/out.png \
##       live [kind] [x y] [WxH] [touch] [framed] [zoom=<n>] [view=<mod id>]

## Every `live` kind, what its two numbers mean and what it draws. Data rather than a comment, because `live
## help` prints it. A kind may also be any `preview_*` driver on the world screen without that prefix, which
## is driven twice when its name ends in `_use`, or one of [constant FIELD_ITEMS]' names, which is the pack's
## USE on that item.
const KIND_HELP: Dictionary = {
	&"gym_gates": "gate mask: Cinnabar Gym after its map-entry redraw (`red 0 166 ... gym_gates@17,6 0 0`)",
	&"effects": "cell: the emote, boulder dust, grass rustle and headbutt tree over the first visible object",
	&"battle_transition": "frames, index: DoBattleTransition over the map. 1 is the trainer branch; a Generation 1 cartridge reads BattleTransitions' own index, 0 the double circle, 2 the circle, 4 the horizontal stripes, 6 the vertical",
	&"battle": "frames, 0: the wild fight preview_battle_request starts, settled past its transition. 1 opens the bag over it, 2 plays the POKé FLUTE from it, 3 loses it, which on a Generation 1 cartridge is PlayerBlackedOutText2 under PAL_BLACK, 4 is the RESTLESS_SOUL with a SILPH SCOPE, that many frames into MarowakAnim (`red 0 144 ... battle 90 4`), and 5 is the battle menu with the lead poisoned and the wild asleep",
	&"battle_caught": "frames: the same fight against a species the dex already holds",
	&"safari": "frames, 0: the Safari game's own battle menu over a Safari Zone map. 1 draws PrintSafariZoneSteps' window on the START menu instead",
	&"catch_tutorial": "frames: the Dude's own fight, which answers itself, that many frames in. A Generation 1 cartridge throws the old man's ball, or Prof. Oak's with a second number of 1",
	&"catch_dex": "none: NewPokedexEntry's page, over the fight the catch that opened it is still in",
	&"cut": "cell: OWCutAnimation's two halves and the jump shadow; on a Generation 1 cartridge AnimCut's tree block below the player and its grass block above, two frames in",
	&"fly": "none: FlyFromAnim 80 frames in, with HideSprites' empty OAM behind it",
	&"celebi_shrine": "frames: CelebiShrineEvent's Celebi that many frames into its flight (`crystal 3 52 ... celebi_shrine@8,24 60 0`)",
	&"tile_anim": "frames: the map that many AnimateTileset frames in",
	&"unown_wall": "cell: DisplayUnownWords' box. Group 3 maps 23 to 26 say HO-OH, ESCAPE, WATER, LIGHT",
	&"mart_top": "cell in front of the counter: MartWelcomeText and MenuHeader_BuySell over the map",
	&"mart": "cell in front of the counter: BuyMenu",
	&"mart_sell": "cell in front of the counter: the SELL row (DepositSellPack)",
	&"pokepic": "cell: Script_pokepic's box over the map, holding Chikorita",
	&"sign": "frames: DisplayTextID's box, read by facing up from where the player stands. 0 spends the whole reveal, which is past a box owing no press",
	&"gift": "presses: a `GiveItem` row, faced up from the cell after the @. 0 is the offer's first page, 4 the receipt box a bag with room earns",
	&"cable_club": "presses: the Generation 1 receptionist with a partner on the cable, faced up from the cell after the @; one press is YES to the save and lands on LinkMenu's box, `-- red 0 41 <out.png> live cable_club@11,3 1 0`",
	&"cup_menu": "frames: Yellow's COLOSSEUM2 cup menu, reached from the receptionist the way `cable_club` is, `-- yellow 0 41 <out.png> live cup_menu@11,3 0 0`",
	&"link_room": "frames: a Generation 1 link room entered from its receptionist, the friend placed by the map's own script, `-- red 0 239 <out.png> live link_room@3,4 0 0`",
	&"script_menu": "presses, rows: the box a Generation 1 script draws for itself, faced up from the cell after the @. The bag holds all three drinks, so Celadon Mart Roof's little girl is `-- red 0 126 <out.png> live script_menu@5,6 2 0`",
	&"trainer": "presses, frames: TalkToTrainer on the map's first trainer, faced from the cell below. 0 the before-battle box, 1 the fight the press behind it opens; a second number stops that many frames into the transition instead",
	&"map_script": "frames, 0: RunMapScript's own state, stepped into by walking up out of the cell after the @. Route 22 Gate's guard is `-- red 0 193 <out.png> live map_script@4,3 300 0`",
	&"guide": "frames, 0: PewterGuys' walk, the museum guy talked to from the cell after the @ and answered NO, or the youngster's trigger stepped up onto from it. `-- red 0 2 <out.png> live guide@26,17 760 0` is the museum door and `guide@35,18 1000 0` the gym sign",
	&"lab_rival": "frames, 0: OaksLabRivalStartsExitScript with the rival beside the player at the cell after the @, counted from his first step. `-- red 0 40 <out.png> live lab_rival@5,6 20 0` has the player turned to watch him go",
	&"sight": "frames, 0: CheckFightingMapTrainers on the map's first trainer who sees, walked into from the far end of its own line. 40 stands in the shock bubble, 120 in the walk-up, 400 in the before-battle box",
	&"nurse": "presses: DisplayPokemonCenterDialogue_, talked to from below the counter. 0 the welcome, 1 the YES/NO, 2 the heal",
	&"vending": "presses, rows down: VendingMachineMenu, read by facing up from the cell below one. 0 the list, 1 the box the chosen row lands in",
	&"prizes": "presses, rows down: CeladonPrizeMenu, read the same way. 0 the list, 1 SoYouWantPrizeText's YES/NO, 2 the box YES lands in",
	&"trade": "presses: DoInGameTradeDialogue, faced up from the cell below the trader. 0 the offer and its YES/NO, 1 the party list YES opens",
	&"deal": "presses: the MAGIKARP salesman, faced right from the cell beside him with the money box DisplayTextBoxID drew over the map",
	&"ticket": "presses: Museum 1F's scientist, faced right from 11,4 with the fare exactly. 0 the offer, `2 1` the walk StartSimulatingJoypadStates makes of a refusal",
	&"coins": "presses: GameCornerClerk1Text, faced up from the cell below her with GameCornerDrawCoinBox's own box over the map. 0 the offer and its YES/NO, 1 the box YES lands in",
	&"card_key_door": "presses: PrintCardKeyText on a Silph Co. door, faced up from the cell below it with the CARD KEY owned. 0 CardKeySuccessText's first page, 1 its second, 2 the door those two presses opened",
	&"trade_animation": "frames, half: TradeAnimation over the map, that many frames into the half named",
	&"level_evolution": "frames: EvolveAfterBattle's screen that many frames in, each box pressed past as it lands",
	&"egg_hatch": "frames, species: OverworldHatchEgg on the lead carrying that species, that many frames in",
	&"whiteout": "presses, frames: Script_Whiteout. 0 the faint line, 1 the first page of _WhitedOutText, 3 the map woken on; a second number stops that many frames into .PlayPoisonSFX instead",
	&"elevator": "DOWN presses: the floor list bg_event 3's elevator opens, read from the cell below the panel. On a Generation 1 car it is DisplayElevatorFloorMenu's own list with WhichFloorText in the box under it",
	&"trainer_card": "badges, 0: StartMenu_TrainerInfo's card, with that many of wObtainedBadges' eight set",
	&"pokedex": "rows down, presses: StartMenu_Pokedex's own listing, then A on the row it left the cursor on",
	&"start_menu": "rows down, contest: SetUpMenuItems' list. A second number of 1 runs the Bug Catching Contest and 2 has something caught",
	&"pack": "presses, rows down: the bag opened off the start menu, seeded with one row of each shape. The rows are walked after the first press, so 0 4 scrolls the list, 1 0 is USE/TOSS, 2 1 the TOSS dial and 4 1 the box it ends in",
	&"mailbox": "rows down, A presses: the bedroom PC's MAILBOX",
	&"magnet_train": "frames, direction: special MagnetTrain, that many frames in. Direction 1 rides to Goldenrod",
	&"pet_actor": "cell: a mod's world actor one cell ahead, pressed with A so it wears a showemote heart",
	&"pet_actor_arc": "cell: the same actor mid-ledge, at the top of the arc its span names",
	&"warp": "warp tile: MapSetupScript_Door at its whitest, the frame the new map loads on",
	&"dungeon_fall": "frames: the step north onto a Generation 1 dungeon hole, then that many frames of LeaveMapThroughHoleAnim, the load and EnterMapAnim's spin (`red 0 192 ... dungeon_fall@17,7 140`)",
	&"warp_pad": "frames: the step north onto a warp pad, then that many frames of _LeaveMapAnim's rise and EnterMapAnim's fall (`red 0 208 ... warp_pad@23,12 4`)",
	&"escape_rope": "frames: ItemUseEscapeRope where the player stands, that many frames into _LeaveMapAnim's spin and the landing (`red 0 192 ... escape_rope@17,5 100`)",
	&"gen1_fly": "frames: Fly to Viridian from where the player stands, that many frames into the bird's flight out and in (`red 0 0 ... gen1_fly@5,5 80`)",
	&"ss_anne": "frames: VermilionDockSSAnneLeavesScript that many frames past the dock's load, walked off the ship's gangway with HM01 (`red 0 95 ... ss_anne@26,0 700`)",
	&"boulder_dust": "frames: AnimateBoulderDust that many frames in, the boulder above pushed up from the cell after the @ (`red 0 108 ... boulder_dust@5,16 6`)",
	&"spinner": "frames: LoadSpinnerArrowTiles that many frames into the ride the arrow above the cell after the @ starts (`red 0 45 ... spinner@19,12 40`)",
	&"cycling_road": "none: the walk east into Route 16's gate and back out onto ForcedBikeOrSurfMaps' own cell, with the Bicycle refused behind it (`red 0 27 ... cycling_road@16,10`)",
	&"field_move": "move, presses: one of `.outOfBattleMovePointers`' rows through the party submenu. Move 0 is CUT, faced up from the cell below the tree, 1 SURF, faced down from the cell above the water, 2 STRENGTH and 3 FLASH; 0 presses is the submenu, 1 the box the row writes and 2 what the acknowledge commits (`red 0 1 ... field_move@8,23 0 1`)",
	&"incoming_call": "frames, contact: Script_ReceivePhoneCall from that PhoneContacts row (4 is PROF.ELM, 15 YOUNGSTER JOEY, 37 BUENA on Crystal), that many frames in. 60 is the first ring's empty box, 30 its caller box, 260 the call's first page under it",
	&"dark_cave": "presses: the walk north into ROCK_TUNNEL_1F, which is the one map wMapPalOffset darkens, with Flash behind it. 0 the dark floor, 1 the submenu, 2 the box Flash writes, 3 the floor it lit (`red 0 21 ... dark_cave@8,18 0`)",
	&"poke_flute": "none: ItemUsePokeFlute over the map, on a cell Route12SnorlaxFluteCoords names (`red 0 23 ... poke_flute@11,62`)",
	&"script_fade": "special, frames: one of the five fade specials over the map",
	&"door": "door mat: .CheckWarp's carpet, standing on an interior door's mat",
	&"ice_slide": "direction, frames: DoPlayerMovement.CheckForced's run. Direction is down, up, left, right",
	&"ledge": "start cell: the ledge hop at the top of its arc, walking south until one allows it",
	&"pikachu": "steps, direction: Yellow's follower behind that many held steps, 0 down, 1 up, 2 left, 3 right, photographed one step's frames after the last lands (`yellow 0 0 <out.png> live pikachu@12,6 3 1`)",
	&"map_name_sign": "cell: InitMapNameSign's window, raised by walking west onto the neighbouring map",
	&"yes_no": "script, presses: Script_yesorno's box over the map's script",
	&"npc_trade": "cell below the trader: NPCTrade's own TRADE_DIALOG_INTRO with the YesNoBox over it",
	&"battle_tower": "A presses, DOWN presses: BattleTower1FReceptionistScript, talked to from the cell below her",
	&"name_rater": "presses: special NameRater. 0 is the introduction, 2 the last page with YES/NO, 4 the party list. On a Generation 1 cartridge, NameRatersHouseNameRaterText faced left from 6,3 on NAME_RATERS_HOUSE (`red 0 229 ... name_rater@6,3`)",
	&"move_deleter": "presses: special MoveDeletion, the same three stages",
	&"gift_nickname": "presses, species: GiveANickname_YesNo. 1 the question, 2 the WasSentToBillsPCText behind NO; add 1000 for the box branch",
	&"unown_printer": "slot, page: _UnownPrinter's browser. Slot 26 is the vacant one; page 1 is what A sends to a printer that is not there",
	&"diploma": "loop, page: _Diploma's page. 1 stands _PrintDiploma's connection error over it; page 2 needs a printer that answered",
	&"bills_pc": "rows down, A presses: _BillsPC's top menu and the lists behind it, or BillsPC_ on a Generation 1 cartridge. @d,0 is a second run of rows down, spent before the last press",
	&"players_pc": "rows down, A presses: the bedroom's item PC, or PlayerPC on a Generation 1 cartridge",
	&"pokemon_center_pc": "rows down, A presses: the Pokemon Center's machine, or ActivatePC on a Generation 1 cartridge",
	&"mom_bank": "wallet, balance, both in hundreds: Mom_WithdrawDepositMenuJoypad's dial. Add 1000 for the WITHDRAW header",
	&"move_tutor": "presses: special MoveTutor. 0 is ChooseMonToLearnTMHM's list, not a box",
	&"day_care": "presses, routine: 0 the man, 1 the lady, 2 the man outside, 3 and 4 the two signs, 5 the man with a Pokemon left three levels ago. On a Generation 1 cartridge, DaycareGentlemanText faced left from 3,3 on DAYCARE, the second number being wDayCareInUse",
	&"slot_machine": "frames, bet: special SlotMachine. Bet is 1 to 3, plus 4 for the lucky machine",
	&"surfing": "frames, hold: Yellow's SurfingPikachuMinigame that many frames in, RIGHT held from frame 400 for that many frames, `-- yellow 0 248 <out.png> live surfing 600 40`; a negative second number is a routine row reached first, `40 -4` the results screen",
	&"printer": "page, preview: Yellow's Game Boy Printer pages, 0 PrintDiploma, 1 PrintSurfingMinigameHighScore, 2 PrintFanClubPortrait; a second number of 1 is the high-score page held for a press",
	&"slots": "frames, bet: StartSlotMachine on a Generation 1 GAME_CORNER, faced right from the cell beside a machine with a COIN CASE and coins. YES, the bet, then A three times over that many frames",
	&"card_flip": "frames, coins in hundreds: special CardFlip",
	&"unown_puzzle": "frames, picture: special UnownPuzzle. 0 Kabuto, 1 Omanyte, 2 Aerodactyl, 3 Ho-Oh, 4 to 7 solved",
	&"visible_encounter": "cell: a shiny of the map's own table on the eligible cell nearest the player",
	&"visible_encounter_glow": "cell: the same population with ordinary DVs wearing an entry's glow",
	&"visible_encounter_walk": "cell: the same population halfway through the one step the host runs for it",
	&"field_moves_menu": "cell: the start menu's MOVES row and the HM list. Needs a registered field-move source",
	&"repel_renewal": "cell: the question a Repel running out asks. Needs a registered renewal provider",
	&"mod_notice": "badge: Gen2ModHost.request_notice's banner over the map, wearing that badge",
	&"mod_page": "badges won: START_ACTION_OPEN_MOD_PAGE's screen, listing the eight Johto badges",
	&"reset_question": "none: the reset chord's own question, asked once ever. Driven twice",
	&"launcher_question": "none: the HOME row's question, walked to off the list. Driven twice",
}


## `TrainerCard_JohtoBadgesOAM`'s eight, for the two mod-surface kinds: the only badge art the cartridge has.
const BADGE_NAMES: Array[String] = [
	"ZEPHYRBADGE", "HIVEBADGE", "PLAINBADGE", "FOGBADGE",
	"MINERALBADGE", "STORMBADGE", "GLACIERBADGE", "RISINGBADGE",
]

## `.forced_dpad`'s own order, which the first number indexes. Frames of UP held, which is one step and the
## landing behind it.
const MAP_SCRIPT_STEP_FRAMES: int = 24
const ICE_SLIDE_BUTTONS: Array[int] = [
	PokeButton.DOWN, PokeButton.UP, PokeButton.LEFT, PokeButton.RIGHT,
]

const WINDOW_SIZE := Vector2i(1152, 648)
## What the live mode actually opens in, which a phone-shaped argument replaces.
var _window: Vector2i = WINDOW_SIZE
## The renderer to photograph, empty for whichever one the installation last chose. Restored after the capture
## so a preview never changes that choice.
var _view: StringName = &""
## `bare`: the debug readout off, so the capture is the screen and nothing else.
var _bare: bool = false
## `hour=<n>`: the clock the map is drawn on, since an outdoor map's palette is `wTimeOfDay`'s and a capture
## diffed against a cartridge frame has to be on the same one. -1 leaves the scene's own.
var _hour: int = -1
var _restore_view: StringName = &""
## Longer than a step onto a warp tile and the fade behind it, for the `warp` kind, which drives to a frame
## rather than spending a count.
const WARP_FRAME_CAP: int = 120
## How long one of the two routines' boxes may take to finish printing, which is a text speed rather than a
## count this file knows.
const MON_SPECIAL_FRAME_CAP: int = 600
## The Day-Care's five routines, in the order the second number picks them.
const DAY_CARE_ROLES: Array[StringName] = [
	&"man", &"lady", &"outside", &"mon1", &"mon2", &"withdraw",
]


const OAKS_LAB_BYTE: int = 0
const OAKS_LAB_RIVAL_EXIT: int = 13
const OAKS_LAB_RIVAL: int = 0
const BATTLED_RIVAL_FLAG: int = 35
## `UpdateJumpPosition`'s highest `.y_offsets` entry, which is where the `ledge` kind photographs the hop.
const LEDGE_ARC_TOP: float = 12.0
## The `kind`s that are a pack USE rather than a staged sprite, and the item each one uses. Every one of them
## is driven through the pack's own key item pocket, so the picture is the screen's answer and not a staged
## state.
const FIELD_ITEMS: Dictionary = {
	&"field_item": Gen2WorldPack.ITEM_ITEMFINDER,
	&"bike": Gen2WorldPack.ITEM_BICYCLE,
	&"coin_case": Gen2WorldPack.ITEM_COIN_CASE,
	&"squirtbottle": Gen2WorldPack.ITEM_SQUIRTBOTTLE,
	&"card_key": Gen2WorldPack.ITEM_CARD_KEY,
	&"basement_key": Gen2WorldPack.ITEM_BASEMENT_KEY,
}
## The three of those Generation 1 ships, under its own numbering. A kind not named here is Crystal's alone
## and is refused rather than granting whatever item that number happens to be.
const GEN1_FIELD_ITEMS: Dictionary = {
	&"field_item": Gen1Layout.ITEM_ITEMFINDER,
	&"bike": Gen1Layout.ITEM_BICYCLE,
	&"coin_case": Gen1Layout.ITEM_COIN_CASE,
	&"poke_flute": Gen1Layout.ITEM_POKE_FLUTE,
}

## One row of each shape the bag draws, by generation: a stack that shows its count, two rows that show none,
## a machine, and enough rows that the list scrolls past the four `PrintListMenuEntries` prints.
const PACK_ROWS: Dictionary = {
	RomRegistry.GEN1: {
		0x14: 5, 0x0F: 2, 0x05: 1, 0x06: 1, 0x4C: 1, 0xC9: 1,
	},
	RomRegistry.GEN2: {
		Gen2WorldPartyHost.ITEM_POTION: 5, Gen2WorldPartyHost.ITEM_REPEL: 2,
		Gen2WorldPack.ITEM_BICYCLE: 1,
	},
}

## The three whose effect reads what the player is facing. Each is photographed from the cell below its own
## target, so one press turns without moving: the tree, the slot and the door all block their own cell.
const FACE_UP_FIRST: Array[StringName] = [
	&"squirtbottle", &"card_key", &"basement_key",
]

## `ElmsLabScript`'s left ball, which is the first `pokepic` a new game shows.
const POKEPIC_SPECIES: int = 152

## How a `kind` names one of [Gen2WorldScreen]'s own screenshot drivers, so every `preview_*` on it is
## reachable from here rather than from nothing.
const SCREEN_DRIVER: String = "preview_%s"

## `.HowMayIHelpYou` waits for nothing, so one press reaches the list; `DisplayPokemartDialogue` prints again
## behind the row, which this bounds.
const MART_PRESSES: int = 4
const MART_PRINT_FRAME_CAP: int = 600
## Frames spent between two presses of a driven menu, so the box a press opened owes nothing before the next
## one lands: nothing shortens a printing text.
const TEXT_SETTLE_FRAMES: int = 20

## Hardware frames spent after the sprites are staged. Two puts the grass rustle on its first facing and the
## boulder dust on its second, so every one is up and none is on the frame it was spawned. Two kinds are a
## moment inside an animation instead: Cut's tree stands three frames before it splits, and the waterfall
## climb runs four passes a cell, so 26 lands a few cells up.
const STAGED_FRAMES: int = 2
## `sign` spends the whole reveal: no press finishes a page early. How many boxes a battle menu is waited for
## behind.
const BATTLE_MENU_WAIT: int = 6
const STAGED_FRAMES_BY_KIND: Dictionary = {
	&"cut": 12, &"waterfall_use": 26, &"sign": BOX_REVEAL_FRAMES,
	&"card_key_door": BOX_REVEAL_FRAMES,
	&"gift": BOX_REVEAL_FRAMES,
	&"nurse": BOX_REVEAL_FRAMES, &"vending": BOX_REVEAL_FRAMES,
	&"prizes": BOX_REVEAL_FRAMES, &"trade": BOX_REVEAL_FRAMES,
	&"elevator": BOX_REVEAL_FRAMES, &"phone_call_use": BOX_REVEAL_FRAMES,
	&"coins": BOX_REVEAL_FRAMES, &"deal": BOX_REVEAL_FRAMES,
	&"ticket": BOX_REVEAL_FRAMES, &"day_care": BOX_REVEAL_FRAMES,
	&"name_rater": BOX_REVEAL_FRAMES,
	&"poke_flute": BOX_REVEAL_FRAMES, &"script_menu": BOX_REVEAL_FRAMES,
	&"cable_club": BOX_REVEAL_FRAMES,
}
## Enough for the longest box in the game to finish revealing.
const BOX_REVEAL_FRAMES: int = 120
const CUP_MENU_FRAME_CAP: int = 1200

const GBA_LIVE_CELL := Vector2i(5, 8)
const GBA_LIVE_SCALE: int = 3
const DS_SCREENS := Vector2i(256, 384)
const DS_LIVE_SCALE: int = 2
const DS_STEPS: int = 30
const PREVIEW_BATTLE_SPECIES: int = 16 ## `preview_battle_request`'s PIDGEY.
const SPLASH_MOVE: int = 150
const LOSS_PRESSES: int = 8
const PREVIEW_UNVEIL_LEVEL: int = 30
const LOSS_PP: int = 40
const LOSS_FRAMES: int = 6000

var _screen: Gen2WorldScreen = null
var _output_path: String = ""
var _frames: int = 0
var _kind: StringName = &"effects"
## The two numbers after the kind. Most kinds read them as the cell the player stands on; a few read them as
## their own arguments.
var _cell := Vector2i(-1, -1)
## `<kind>@x,y`: the cell for a kind whose own two numbers are not one, which is `battle_transition`.
## `battle_transition@5,7` photographs the animation with the player standing on that cell, which is how the
## grass over a sprite's legs is photographed with the transition already written over it.
var _kind_cell := Vector2i(-1, -1)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("Usage: preview_world.gd -- <game> <group> <map> <output.png> [live]")
		quit(1)
		return

	if PokeToolPath.refuses(args[3]):
		quit(2)
		return

	var data: GameData = GameData.open(StringName(args[0]))
	if args.size() >= 5 and args[4] == "live":
		if data == null:
			push_error("No cache for %s. Run tools/import_rom.gd first." % args[0])
			quit(1)
			return
		if data.generation == RomRegistry.GEN3:
			_open_gba_live(data, args)
			return
		if data.generation == RomRegistry.GEN4:
			_open_ds_live(data, args)
			return
		_output_path = args[3]
		if not _read_live_options(args):
			return
		_build_live(
			data, int(args[1]), int(args[2]),
			Vector2i(int(args[6]), int(args[7])) if args.size() >= 8 else Vector2i(-1, -1),
		)
		return
	if data != null and data.generation == RomRegistry.GEN3:
		_preview_gba(data, args)
		return
	if data != null and data.generation == RomRegistry.GEN4:
		_preview_ds(data, args)
		return
	var map: Gen2WorldMap = data.world_map(int(args[1]), int(args[2])) if data != null else null
	var tileset: Gen2WorldTileset = data.world_tileset(map.tileset) if map != null else null
	if data == null or map == null or tileset == null:
		push_error("The requested imported map is not available.")
		quit(1)
		return

	var image: Image = _render(data, map, tileset)
	var error: int = image.save_png(args[3])
	if error != OK:
		push_error("Could not write %s (error %d)." % [args[3], error])
		quit(1)
		return

	print("Wrote %s (%dx%d), tileset %d, %d warps, %d objects." % [
		args[3], image.get_width(), image.get_height(), map.tileset,
		(map.events.get("warps", []) as Array).size(),
		(map.events.get("objects", []) as Array).size(),
	])
	quit(0)


func _read_live_options(args: PackedStringArray) -> bool:
	var kind_arg: String = args[5] if args.size() >= 6 else "effects"
	if kind_arg == "help":
		for kind: StringName in KIND_HELP:
			print("%-24s %s" % [kind, KIND_HELP[kind]])
		quit(0)
		return false
	if kind_arg.contains("@"):
		var halves: PackedStringArray = kind_arg.split("@")
		kind_arg = halves[0]
		var at: PackedStringArray = halves[1].split(",")
		if at.size() == 2:
			_kind_cell = Vector2i(int(at[0]), int(at[1]))
	_kind = StringName(kind_arg)
	if args.size() >= 9:
		var shape: PackedStringArray = args[8].split("x")
		if shape.size() == 2:
			_window = Vector2i(int(shape[0]), int(shape[1]))
	for extra: String in args.slice(9):
		if extra == "touch":
			var options: Gen2Options = Gen2OptionsStore.current()
			options.touch_mode = Gen2Options.TOUCH_ALWAYS
			Gen2InputRuntime.instance().apply_options(options)
		elif extra == "framed":
			Gen2OptionsStore.current().screen_fill = false
		elif extra.begins_with("zoom="):
			Gen2OptionsStore.current().zoom_step = int(extra.trim_prefix("zoom="))
		elif extra.begins_with("view="):
			_view = StringName(extra.trim_prefix("view="))
		elif extra == "bare":
			_bare = true
		elif extra.begins_with("hour="):
			_hour = int(extra.trim_prefix("hour="))
	return true


func _build_live(data: GameData, group: int, number: int, cell: Vector2i) -> void:
	DisplayServer.window_set_size(_window)
	root.set_content_scale_size(_window)
	root.size = _window
	var packed: PackedScene = load("res://game/world/world_screen.tscn")
	_screen = packed.instantiate() as Gen2WorldScreen
	_screen.map_group = group
	_screen.map_number = number
	if _hour >= 0:
		_screen.hour = _hour
	_cell = cell
	## The transition reads them as a frame count and a branch rather than as a cell, so the player is left
	## where the map puts them.
	if _kind_cell.x >= 0:
		_screen.start_cell = _kind_cell
	elif cell.x >= 0 and _kind not in [
		&"battle_transition", &"level_evolution", &"egg_hatch", &"name_rater",
		&"move_deleter", &"move_tutor", &"day_care", &"unown_puzzle", &"slot_machine",
		&"card_flip", &"tile_anim", &"ice_slide", &"whiteout", &"gift_nickname",
		&"magnet_train", &"sight", &"incoming_call",
	]:
		_screen.start_cell = cell
	## Pinned so two captures of the same map are the same picture: the seed the screen resolves is what a
	## wandering NPC's own generator is built from.
	_screen.encounter_seed = 1
	_screen.set_data(data)
	root.add_child(_screen)
	current_scene = _screen
	## The screen counts hardware frames off wall-clock delta, so a capture that let it run would photograph a
	## different frame of each animation every time. It owns none of them here: the staged frames below are
	## spent by hand.
	_screen.set_process(false)


## Spends whatever one of the two routines' boxes still owes, plus the frame `advance_frame` reads it on:
## `PrintText` returning is what opens a `YesNoBox`. Three legal entrants at the level the room list opens on,
## so the driven receptionist reaches the level menu rather than the rules refusal.
func _stage_battle_tower_party() -> void:
	var save: Gen2SaveData = _screen.active_save()
	if save == null:
		save = Gen2SaveStore.create_development_save(_screen._data, 0)
		_screen.set_save(save)
	save.party = []
	for slot: int in Gen2BattleTower.PARTY_LENGTH:
		var mon: Gen2SaveMon = Gen2SaveBattleAdapter.from_battle_mon(
			Gen2BattleMon.create(_screen._data, 155 + slot * 3, 10, [33])
		)
		save.party.append(mon)
	_screen._refresh_party_summary()


## A party with something to heal: `HealParty` is a save transaction.
func _stage_hurt_party() -> void:
	var save: Gen2SaveData = _stage_party()
	if save == null:
		return
	for mon: Gen2SaveMon in save.party:
		mon.hp = 1
	_screen._refresh_party_summary()


## The save a list or a heal needs, made if the screen has none.
func _stage_party() -> Gen2SaveData:
	var save: Gen2SaveData = _screen.active_save()
	if save != null:
		return save
	save = Gen2SaveStore.create_development_save(_screen._data, 0)
	_screen.set_save(save)
	return save


func _settle_mon_special(host_property: String) -> void:
	for _frame: int in MON_SPECIAL_FRAME_CAP:
		var routine: Control = _screen.get(host_property)
		## The routine's last box is handed back to the map, which reveals it on its own clock, so a closed
		## host still owes the frames its ending text is printing. Photographing on the frame the host went
		## away shows an empty box.
		var box: Gen2TextBox = routine.get("_text_box") if routine != null \
			else _screen.get("_text_box") as Gen2TextBox
		if box == null or not box.is_revealing():
			break
		_screen.advance_frame()
	_screen.advance_frame()


## The kinds that drove themselves to the frame they want. Every other kind stages a sprite and then spends
## the frames it needs.
const SURFING_HOLD_FROM: int = 400
const SELF_DRIVEN_KINDS: Array[StringName] = [
	&"warp", &"door", &"map_name_sign", &"ledge", &"heal_machine", &"fly", &"pikachu",
	&"battle", &"battle_caught", &"battle_transition", &"level_evolution",
	&"safari",
	&"egg_hatch",
	&"catch_tutorial",
	&"name_rater", &"move_deleter", &"move_tutor", &"day_care",
	&"ice_slide", &"whiteout", &"view_cover", &"gift_nickname",
	&"catch_nickname", &"catch_dex", &"mom_bank", &"bills_pc", &"players_pc",
	&"pokemon_center_pc", &"start_menu", &"pokedex", &"trainer_card",
	&"mod_notice", &"mod_page", &"sight", &"map_script",
	&"reset_question", &"launcher_question", &"surfing", &"printer",
	&"dungeon_fall", &"warp_pad", &"escape_rope", &"gen1_fly", &"incoming_call",
]


## What stages each preview kind, as the driver that stages it. A kind the table does not name is a field
## item, one of the screen's own `preview_*` drivers, or an overworld effect sprite, in that order.
const STAGERS: Dictionary = {
	&"gym_gates": &"_stage_gym_gates",
	&"unown_wall": &"_stage_unown_wall",
	&"battle": &"_stage_battle",
	&"battle_caught": &"_stage_battle",
	&"safari": &"_stage_safari",
	&"catch_tutorial": &"_stage_catch_tutorial",
	&"battle_transition": &"_stage_battle_transition",
	&"script_fade": &"_stage_script_fade",
	&"level_evolution": &"_stage_level_evolution",
	&"egg_hatch": &"_stage_egg_hatch",
	&"trade_animation": &"_stage_trade_animation",
	&"magnet_train": &"_stage_magnet_train",
	&"gift_nickname": &"_stage_gift_nickname",
	&"whiteout": &"_stage_whiteout",
	&"unown_puzzle": &"_stage_unown_puzzle",
	&"slot_machine": &"_stage_slot_machine",
	&"surfing": &"_stage_surfing",
	&"printer": &"_stage_printer",
	&"slots": &"_stage_slots",
	&"tile_anim": &"_stage_tile_anim",
	&"card_flip": &"_stage_card_flip",
	&"day_care": &"_stage_day_care",
	&"name_rater": &"_stage_party_routine",
	&"move_deleter": &"_stage_party_routine",
	&"move_tutor": &"_stage_party_routine",
	&"battle_tower": &"_stage_battle_tower",
	&"yes_no": &"_stage_yes_no",
	&"npc_trade": &"_stage_npc_trade",
	&"mart_top": &"_stage_mart",
	&"mart": &"_stage_mart",
	&"mart_sell": &"_stage_mart",
	&"elevator": &"_stage_elevator",
	&"warp": &"_stage_warp",
	&"dungeon_fall": &"_stage_map_anim",
	&"warp_pad": &"_stage_map_anim",
	&"escape_rope": &"_stage_map_anim",
	&"gen1_fly": &"_stage_map_anim",
	&"ss_anne": &"_stage_ss_anne",
	&"boulder_dust": &"_stage_boulder_dust",
	&"spinner": &"_stage_spinner",
	&"cycling_road": &"_stage_cycling_road",
	&"field_move": &"_stage_field_move",
	&"dark_cave": &"_stage_dark_cave",
	&"incoming_call": &"_stage_incoming_call",
	&"door": &"_stage_door",
	&"ledge": &"_stage_ledge",
	&"pikachu": &"_stage_pikachu",
	&"ice_slide": &"_stage_ice_slide",
	&"map_name_sign": &"_stage_map_name_sign",
	&"mod_notice": &"_stage_mod_notice",
	&"mod_page": &"_stage_mod_page",
	&"pokepic": &"_stage_pokepic",
	&"sign": &"_stage_sign",
	&"gift": &"_stage_gift",
	&"script_menu": &"_stage_script_menu",
	&"cable_club": &"_stage_cable_club",
	&"cup_menu": &"_stage_cup_menu",
	&"link_room": &"_stage_link_room",
	&"trainer": &"_stage_trainer",
	&"sight": &"_stage_sight",
	&"map_script": &"_stage_map_script",
	&"lab_rival": &"_stage_lab_rival",
	&"guide": &"_stage_guide",
	&"nurse": &"_stage_nurse",
	&"vending": &"_stage_vending",
	&"prizes": &"_stage_prizes",
	&"trade": &"_stage_trade",
	&"deal": &"_stage_deal",
	&"ticket": &"_stage_ticket",
	&"coins": &"_stage_coins",
	&"card_key_door": &"_stage_card_key_door",
	&"unown_printer": &"_stage_unown_printer",
	&"diploma": &"_stage_diploma",
	&"start_menu": &"_stage_start_menu",
	&"pokedex": &"_stage_pokedex",
	&"trainer_card": &"_stage_trainer_card",
	&"pack": &"_stage_pack",
	&"bills_pc": &"_stage_pc",
	&"players_pc": &"_stage_pc",
	&"mailbox": &"_stage_pc",
	&"pokemon_center_pc": &"_stage_pc",
	&"mom_bank": &"_stage_mom_bank",
}


## The kinds `preview_effect_sprites` answers by name.
const EFFECT_SPRITE_KINDS: Array[StringName] = [&"cut", &"fly", &"heal_machine"]


## Puts the screen in the state the picture wants. Called once, on the frame the screen is ready.
func _stage_kind() -> void:
	if STAGERS.has(_kind):
		call(STAGERS[_kind])
		return
	if FIELD_ITEMS.has(_kind) or GEN1_FIELD_ITEMS.has(_kind):
		if _kind in FACE_UP_FIRST:
			_screen.move_up()
		_screen.preview_field_item(int(_field_item_number()))
		return
	if _screen.has_method(SCREEN_DRIVER % _kind):
		## The screen's own `preview_*` drivers, by their name without the prefix. A `*_use` driver is one
		## step per call, so it is called twice: the first opens the menu and the second answers it.
		_screen.call(SCREEN_DRIVER % _kind)
		if String(_kind).ends_with("_use") or String(_kind).ends_with("_question"):
			_screen.call(SCREEN_DRIVER % _kind)
			## The first number is A presses past the answer, the second frames of the pack's own clock after
			## them.
			for _press: int in maxi(_cell.x, 0):
				for _frame: int in TEXT_SETTLE_FRAMES:
					_screen.advance_frame()
				_screen.press_button(PokeButton.A)
			var host: Gen2StartMenuScreen = _screen.get("_start_menu_host")
			for _frame: int in maxi(_cell.y, 0):
				if host != null:
					host.advance_party_result()
		return
	## The fall-through stages a pile of debug sprites and an emote, which a bare capture does not want; the
	## three kinds named ahead of it are pictures of their own, and skipping those photographed an empty map.
	if _kind in EFFECT_SPRITE_KINDS or not _bare:
		_screen.preview_effect_sprites(_kind)


func _process(_delta: float) -> bool:
	if _screen == null:
		return false
	_frames += 1
	## Again, and after the screen is in the tree: a node whose script defines `_process` has its processing
	## turned back on when it is made ready, so the call in [method _build_live] alone leaves the screen
	## spending frames of its own beside the ones staged below.
	_screen.set_process(false)
	if _frames == 1:
		_choose_view()
	if _frames == 2:
		_stage_kind()
		## `bare` takes the readout off and nothing else: skipping these caught a staged box on the frame it
		## opened, which is an empty box.
		if _kind not in SELF_DRIVEN_KINDS:
			for _frame: int in _staged_frames():
				_screen.advance_frame()
	if _frames < 18:
		return false
	## The map and cell readout and the shortcut legend are scaffolding drawn over the screen, so a capture
	## meant for a pixel diff against a cartridge frame has to be taken without them.
	if _bare:
		_screen.hide_debug_readout()
	var image: Image = PokeToolPath.capture(root)
	if image == null:
		quit(1)
		return true
	var error: Error = image.save_png(_output_path)
	if error != OK:
		push_error("Could not write %s (error %d)" % [_output_path, error])
		quit(1)
		return true
	print("Wrote %s (%dx%d)" % [_output_path, image.get_width(), image.get_height()])
	_restore_selected_view()
	quit(0)
	return true


func _stage_gym_gates() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	for bit: int in 7:
		world.state.set_event_flag(0x2A8 + bit, (_cell.x & (1 << bit)) != 0)
	world.dispatch_callbacks()
	_screen._renderer.refresh()


func _stage_unown_wall() -> void:
	_screen.move_up()
	_screen.interact()
	## `writetext` is one page: the first press finishes the reveal the text speed is still spending, and the
	## second ends the page, which is what runs `special DisplayUnownWords` and puts the box up.
	_screen.press_button(PokeButton.A)
	_screen.press_button(PokeButton.A)


## Past the transition and into the fight it opens. `battle_caught` marks the species caught first and answers
## the appearance line, since the panel `DrawEnemyHUDBorder`'s ball rides on is only up past it.
func _stage_battle() -> void:
	var frames: int = maxi(_cell.x, STAGED_FRAMES)
	var caught: bool = _kind == &"battle_caught"
	if caught:
		_screen.world().state.set_species_caught(PREVIEW_BATTLE_SPECIES)
	var flute: bool = _cell.y == 2 and _generation() == RomRegistry.GEN1
	if flute:
		_screen.world().state.apply_changes(
			{}, {}, {"items": {Gen1Layout.ITEM_POKE_FLUTE: 1}}
		)
	if _cell.y == 4:
		_screen.world().state.apply_changes(
			{}, {}, {"items": {Gen1Layout.ITEM_SILPH_SCOPE: 1}}
		)
		_screen.preview_battle_request(Gen1Layout.RESTLESS_SOUL, PREVIEW_UNVEIL_LEVEL)
		_screen.settle_battle_transition()
		_unveil_ghost(frames)
		return
	_screen.preview_battle_request()
	_screen.settle_battle_transition()
	_screen.advance_frames(frames)
	for _press: int in (3 if caught else 0):
		_screen.press_button(PokeButton.A)
		_screen.advance_frames(frames)
	if _cell.y == 3:
		_lose_battle(frames)
	elif _cell.y == 5:
		_open_battle_bag(frames, false, false)
		_afflict_battlers(frames)
	elif _cell.y >= 1:
		_open_battle_bag(frames, flute)


func _afflict_battlers(frames: int) -> void:
	var host: Gen2BattleScreen = _screen.get("_battle_host")
	host._battle.player.status = Gen2Status.POISON
	host._battle.enemy.status = Gen2Status.MAX_SLEEP
	host._sync_hud_status()
	host._push_view()
	_screen.advance_frames(frames)


## Pressed up to `MarowakAnim` and that many frames into it.
func _unveil_ghost(frames: int) -> void:
	var host: Gen2BattleScreen = _screen.get("_battle_host")
	if host == null:
		return
	for _frame: int in LOSS_FRAMES:
		if not (host.get("_unveil") as Dictionary).is_empty():
			break
		if bool(host.battle_snapshot().get("awaits_press", false)):
			_screen.press_button(PokeButton.A)
		_screen.advance_frame()
	_screen.advance_frames(frames)


## The lead on one HP knowing SPLASH alone and the rest down, pressed on until the box says the party is out.
func _lose_battle(frames: int) -> void:
	var host: Gen2BattleScreen = _screen.get("_battle_host")
	if host == null:
		return
	for _press: int in LOSS_PRESSES:
		if StringName(host.get("_menu_stage")) == &"main":
			break
		_screen.press_button(PokeButton.A)
		_screen.advance_frames(frames)
	var party: Array = host._battle.party(Gen2Battle.PLAYER).mons
	for member: Gen2BattleMon in party:
		member.hp = 0
	(party[0] as Gen2BattleMon).hp = 1
	(party[0] as Gen2BattleMon).moves = [SPLASH_MOVE, 0, 0, 0]
	(party[0] as Gen2BattleMon).pp = [LOSS_PP, 0, 0, 0]
	for _frame: int in LOSS_FRAMES:
		var snapshot: Dictionary = host.battle_snapshot()
		if String(snapshot.get("message", "")).contains("out of"):
			break
		if bool(snapshot.get("awaits_press", false)) or StringName(host.get("_menu_stage")) != &"":
			_screen.press_button(PokeButton.A)
		_screen.advance_frame()
	_screen.advance_frames(maxi(_cell.x, STAGED_FRAMES))


## The Safari game with the fee already paid: its battle menu, or the window `PrintSafariZoneSteps` draws
## beside the START menu's list.
func _stage_safari() -> void:
	var world: Gen2WorldAPI = _screen.world()
	world.state.set_event_flag(Gen1Layout.IN_SAFARI_ZONE_EVENT, true)
	world.state.set_safari_balls(Gen1Layout.SAFARI_BALLS)
	world.state.set_safari_steps(Gen1Layout.SAFARI_STEPS)
	if _cell.y >= 1:
		_screen.preview_start_menu()
		return
	_screen.preview_battle_request()
	_screen.settle_battle_transition()
	_screen.advance_frames(maxi(_cell.x, STAGED_FRAMES))
	var host: Gen2BattleScreen = _screen.get("_battle_host")
	for _press: int in BATTLE_MENU_WAIT:
		if host == null or StringName(host.get("_menu_stage")) == &"main":
			break
		_screen.press_button(PokeButton.A)
		_screen.advance_frames(maxi(_cell.x, STAGED_FRAMES))


## `BattleMenu`'s ITEM row. The appearance line and the send-out in front of it each owe a press, so A is
## spent until there is a cursor, and only then is it moved one row down and used. [param flute] walks the
## list to the Poke Flute, granted before the fight so the row is there to reach, and uses it.
func _open_battle_bag(frames: int, flute: bool, open: bool = true) -> void:
	var host: Gen2BattleScreen = _screen.get("_battle_host")
	for _press: int in BATTLE_MENU_WAIT:
		if host == null or StringName(host.get("_menu_stage")) == &"main":
			break
		_screen.press_button(PokeButton.A)
		_screen.advance_frames(frames)
	if not open:
		return
	_screen.press_button(PokeButton.DOWN)
	_screen.advance_frame()
	_screen.press_button(PokeButton.A)
	_screen.advance_frames(frames)
	if not flute or host == null:
		return
	var rows: Array[int] = host.battle_pack_items()
	for _down: int in maxi(rows.find(Gen1Layout.ITEM_POKE_FLUTE), 0):
		_screen.press_button(PokeButton.DOWN)
		_screen.advance_frame()
	for _press: int in 2:  # The row, and then USE out of the box behind it.
		_screen.press_button(PokeButton.A)
		_screen.advance_frames(frames)


## `CatchTutorial`, played by `DudeAutoInputs` rather than by anybody. The first number is how many frames in
## to photograph: nothing here presses anything. A second number of 1 is Yellow's Prof. Oak.
func _stage_catch_tutorial() -> void:
	_screen.preview_catch_tutorial(_cell.y == 1)
	_screen.settle_battle_transition()
	if _generation() != RomRegistry.GEN1:
		_screen.advance_frames(maxi(_cell.x, STAGED_FRAMES))
		return
	## The tutor's boxes wait on the player, so A is pressed wherever one owes it.
	var host: Gen2BattleScreen = _screen.get("_battle_host")
	for _frame: int in maxi(_cell.x, STAGED_FRAMES):
		if host != null and bool(host.battle_snapshot().get("awaits_press", false)):
			_screen.press_button(PokeButton.A)
		_screen.advance_frame()


## `DoBattleTransition` over the map it runs on. The first of the two numbers is how many frames into it to
## photograph rather than a cell, since a transition is two hundred of them and every one is a different
## picture; the second is 1 for a trainer's, which is the branch that draws the Poke Ball and floods the map,
## and on a Generation 1 cartridge is `BattleTransitions`' own index: 0 the double circle, 2 the circle, 4 the
## horizontal stripes and 6 the vertical ones.
func _stage_battle_transition() -> void:
	_screen.preview_battle_transition(_cell.x, _cell.y)


## One of the five fade specials over the map it runs on. The first number is the special (46
## `FadeOutToWhite`, 47 `BattleTowerFade`, 48 `FadeOutToBlack`, 49 `FadeInFromWhite`, 50 `FadeInFromBlack`)
## and the second how many of its frames to spend before the picture, since each of the four rows is a
## different screen.
func _stage_script_fade() -> void:
	_screen.preview_script_fade(maxi(_cell.x, 0))
	for _frame: int in maxi(_cell.y, 0):
		_screen.advance_frame()


## `EvolveAfterBattle`'s own screen, which is a few hundred frames of picture. The first number is how far
## into it to photograph rather than a cell, the way `battle_transition`'s is; the box is pressed past on the
## frames it is waiting on, since neither `PrintText` nor `DelayFrames` shortens for a screenshot.
func _stage_level_evolution() -> void:
	_screen.preview_level_evolution()
	for _frame: int in maxi(_cell.x, 0):
		_screen.advance_frame()
		var evolving: Gen2EvolutionScreen = _screen.get("_evolution_host")
		if evolving == null:
			break
		if evolving.awaiting_press():
			_screen.press_button(PokeButton.A)


## `OverworldHatchEgg`, driven the same way and for the same reason: the sequence is five hundred frames, so
## the first number is how far into it to photograph and the second is the species inside the egg, 0 for the
## first the cache holds.
func _stage_trade_animation() -> void:
	_screen.preview_trade_animation(maxi(_cell.x, 0), maxi(_cell.y, 0))


func _stage_magnet_train() -> void:
	_screen.preview_magnet_train(maxi(_cell.x, 0), maxi(_cell.y, 0))


func _stage_egg_hatch() -> void:
	_screen.preview_egg_hatch(maxi(_cell.y, 0))
	for _frame: int in maxi(_cell.x, 0):
		_screen.advance_frame()
		var hatching: Gen2EggHatchScreen = _screen.get("_hatch_host")
		if hatching == null:
			break
		if hatching.awaiting_press():
			_screen.press_button(PokeButton.A)


## `GivePoke`'s own prompt. The presses are spent behind the frames the box owes, since nothing shortens a
## printing text; the second number's thousands digit is the box branch.
func _stage_gift_nickname() -> void:
	_screen.preview_gift_nickname(maxi(_cell.y, 0) % 1000, _cell.y >= 1000)
	_settle_mon_special("_nickname_host")
	for _press: int in maxi(_cell.x, 0):
		var prompt: Gen2NicknamePromptScreen = _screen.get("_nickname_host")
		if prompt == null:
			break
		## NO on the question, so the mode photographs the routine's own boxes; the keyboard behind YES has
		## `preview_naming_screen.gd`.
		_screen.press_button(
			PokeButton.B if prompt.question_ready() else PokeButton.A
		)
		_settle_mon_special("_nickname_host")


## `Script_Whiteout`, which no fixture cell reaches: the party is poisoned down to its last point and the pass
## `CountStep` owes spent. The first number is presses, so 0 is the faint line, 1 the first page of
## `_WhitedOutText` and 3 the map the player wakes up on. A second number stops that many frames into
## `.PlayPoisonSFX`'s own four instead, which is the flooded background.
func _stage_whiteout() -> void:
	_screen.preview_whiteout()
	if _cell.y > 0:
		_screen.advance_frames(_cell.y)
		return
	## Each press is given behind the frames its own page costs to reveal.
	for _press: int in maxi(_cell.x, 0) + 1:
		for _frame: int in 120:
			_screen.advance_frame()
		if _press < maxi(_cell.x, 0):
			_screen.press_button(PokeButton.A)


## `special UnownPuzzle`, which no fixture cell reaches. The first number is how many frames into the board to
## photograph and the second which picture: 0 Kabuto, 1 Omanyte, 2 Aerodactyl, 3 Ho-Oh. The empty cursor
## blinks off `hVBlankCounter`, so a frame with bit 4 clear shows no cursor. 4 to 7 are the same four pictures
## with the board walked into `.SolvedPuzzleConfiguration` through the screen's own presses.
func _stage_unown_puzzle() -> void:
	_screen.preview_unown_puzzle(
		maxi(_cell.y, 0) % Gen2Layout.UNOWN_PUZZLE_PICTURES.size(),
		maxi(_cell.y, 0) >= Gen2Layout.UNOWN_PUZZLE_PICTURES.size()
	)
	for _frame: int in maxi(_cell.x, 0):
		if _screen.get("_unown_puzzle_host") == null:
			break
		_screen.advance_frame()


## `special SlotMachine`, which no fixture cell reaches either. The first number is how many frames into the
## game to photograph and the second is the bet, 1 to 3, plus 4 for the lucky machine the Game Corner's own
## `random 6` picks one time in six.
func _stage_slot_machine() -> void:
	var slots_bet: int = maxi(_cell.y, 0) % 4
	_screen.preview_slot_machine(
		100, maxi(_cell.y, 0) >= 4, maxi(slots_bet, 1), maxi(_cell.x, 0)
	)


## A negative second number is a `RunSurfingMinigameRoutine` row to reach first.
func _stage_surfing() -> void:
	_screen.preview_surfing(
		maxi(_cell.x, 0), SURFING_HOLD_FROM if _cell.y > 0 else -1, maxi(_cell.y, 0),
		-_cell.y if _cell.y < 0 else -1
	)


func _stage_printer() -> void:
	_screen.preview_printer(
		Gen2DiplomaScreen.GEN1_PAGES[clampi(_cell.x, 0, Gen2DiplomaScreen.GEN1_PAGES.size() - 1)],
		_cell.y == 1
	)


## `StartSlotMachine` from the map: the row's own boxes and its YES, the emote `PromptUserToPlaySlots` raises,
## then the machine driven the way `preview_slot_machine` drives Crystal's.
func _stage_slots() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world != null:
		world.state.apply_changes({}, {}, {
			"coins": VENDING_MONEY, "items": {Gen1Layout.ITEM_COIN_CASE: 1},
		})
	_screen.press_button(PokeButton.RIGHT)
	for _frame: int in TEXT_SETTLE_FRAMES:
		_screen.advance_frame()
	_screen.interact()
	for _frame: int in BOX_REVEAL_FRAMES:
		_screen.advance_frame()
	_screen.press_button(PokeButton.A)
	for _frame: int in BOX_REVEAL_FRAMES:
		if _screen.get("_slot_machine_host") != null:
			break
		_screen.advance_frame()
	_screen.drive_slot_machine(maxi(_cell.y, 1), maxi(_cell.x, 0))


## `AnimateTileset` runs once a hardware frame, so any frame of a map's own water, flowers, lava or cave
## scroll is reachable by spending them: the first number is how many, and the cell goes in `tile_anim@x,y` as
## usual.
func _stage_tile_anim() -> void:
	for _spent: int in maxi(_cell.x, 0):
		_screen.advance_frame()


## `special CardFlip`, which no fixture cell reaches either. The first number is how many frames into the game
## to photograph and the second the balance in hundreds of coins, 0 meaning 100.
func _stage_card_flip() -> void:
	_screen.preview_card_flip(
		maxi(_cell.y, 0) * 100 if _cell.y > 0 else 100, maxi(_cell.x, 0)
	)


## The Day-Care's five, driven the way the two above are. The first number is how many presses into the
## routine to photograph and the second is which routine: 0 the man, 1 the lady, 2 the man outside, 3 and 4
## the two signs.
func _stage_day_care() -> void:
	if _screen._data != null and _screen._data.generation == RomRegistry.GEN1:
		_stage_gen1_day_care()
		return
	_screen.preview_day_care(DAY_CARE_ROLES[clampi(
		_cell.y, 0, DAY_CARE_ROLES.size() - 1
	)])
	_settle_mon_special("_day_care_host")
	for _press: int in maxi(_cell.x, 0):
		if _screen.get("_day_care_host") == null:
			break
		_screen.press_button(PokeButton.A)
		_settle_mon_special("_day_care_host")


## `special NameRater` and `special MoveDeletion`, neither of which any fixture cell reaches. The first number
## is how many presses into the routine to photograph: 2 is the introduction's last page with its YES/NO up, 4
## the party list, and so on. Presses are spent only once the box owes no frames, since nothing shortens a
## printing text.
func _stage_party_routine() -> void:
	if _kind == &"name_rater" and _screen._data != null \
		and _screen._data.generation == RomRegistry.GEN1:
		_stage_gen1_name_rater()
		return
	_screen.call(SCREEN_DRIVER % _kind)
	var host_property: String = "_%s_host" % _kind
	_settle_mon_special(host_property)
	for _press: int in maxi(_cell.x, 0):
		if _screen.get(host_property) == null:
			break
		_screen.press_button(PokeButton.A)
		_settle_mon_special(host_property)


## `BattleTower1FReceptionistScript` from the cell below her, which is where
## `Script_WalkToBattleTowerElevator` puts the player back. The first number is how many A presses to spend,
## walking the welcome box, the explanation question and the three-row menu; the second is how many DOWN
## presses on whichever menu is up. `_CheckForBattleTowerRules` refuses anything but three different species
## holding three different items, and the development save's party is not one.
func _stage_battle_tower() -> void:
	_stage_battle_tower_party()
	_face_and_interact(PokeButton.UP)
	for _frame: int in TEXT_SETTLE_FRAMES:
		_screen.advance_frame()
	for _press: int in maxi(_cell.x, 0):
		_screen.press_button(PokeButton.A)
		for _frame: int in TEXT_SETTLE_FRAMES:
			_screen.advance_frame()
	for _press: int in maxi(_cell.y, 0):
		_screen.press_button(PokeButton.DOWN)
		for _frame: int in TEXT_SETTLE_FRAMES:
			_screen.advance_frame()


## `Script_yesorno`'s own box: the NPC beside the player is talked to and each page answered until the choice
## the script ends on is up, which is what photographs `YesNoMenuHeader.MenuData`'s cursor. `crystal 26 3 ...
## yes_no 31 6` is Cherrygrove's guide.
func _stage_yes_no() -> void:
	_face_and_interact(PokeButton.RIGHT)
	for _press: int in WARP_FRAME_CAP:
		if StringName(_screen._world.pending_script_input().get(
			"command", &"")) == &"yesorno":
			break
		_screen.press_button(PokeButton.A)
		for _frame: int in 20:
			_screen.advance_frame()


## `NPCTrade` from the cell below the trader: TRADE_DIALOG_INTRO with the `YesNoBox` over it. `crystal 1 3 ...
## npc_trade 2 4` is Tim's own.
func _stage_npc_trade() -> void:
	_face_and_interact(PokeButton.UP)
	for _press: int in WARP_FRAME_CAP:
		if StringName(_screen._world.pending_script_input().get(
			"command", &"")) == &"trade":
			break
		_screen.press_button(PokeButton.A)
		for _frame: int in 20:
			_screen.advance_frame()


## The clerk behind the counter, talked to from the cell in front of him, so the shop is reached the way a
## player reaches it.
func _stage_mart() -> void:
	_face_and_interact(PokeButton.LEFT)
	_clear_mart_boxes()
	## `StandardMart`'s BUY/SELL/QUIT loop is what the welcome box hands the shop to. `mart` takes its BUY
	## row, `mart_sell` the one below.
	if _kind == &"mart_top":
		return
	if _kind == &"mart_sell":
		_screen.press_button(PokeButton.DOWN)
	_screen.press_button(PokeButton.A)
	_clear_mart_boxes()


## A tap from a standstill turns the player on the next pass, which A waits for.
func _face_and_interact(button: int) -> void:
	_screen.press_button(button)
	for _frame: int in TEXT_SETTLE_FRAMES:
		if _screen.world().player_facing == FACINGS[button]:
			break
		_screen.advance_frame()
	_screen.interact()


const FACINGS: Dictionary = {
	PokeButton.UP: Gen2WorldSprite.FACING_UP, PokeButton.DOWN: Gen2WorldSprite.FACING_DOWN,
	PokeButton.LEFT: Gen2WorldSprite.FACING_LEFT, PokeButton.RIGHT: Gen2WorldSprite.FACING_RIGHT,
}


func _clear_mart_boxes() -> void:
	for _press: int in MART_PRESSES:
		var host: Gen2WorldServiceScreen = _screen.get("_service_host")
		if host == null:
			return
		for _frame: int in MART_PRINT_FRAME_CAP:
			if not host._box_printing():
				break
			_screen.advance_frame()
		if StringName(host.get("_mart_stage")) != Gen2WorldServiceScreen.MART_MESSAGE:
			return
		_screen.press_button(PokeButton.A)


## The floor panel, read from the cell below it: `bg_event 3, 0`'s own `elevator` is what opens the floor
## list. The car has to know where it is standing first, which is what `warpmod` gives it, so the map's own
## script is left to run before the panel is read. The number is how many DOWN presses to spend on the list.
func _stage_elevator() -> void:
	var car: Gen2WorldAPI = _screen.get("_world")
	var door: Dictionary = (car.current_map.events.get("warps", []) as Array)[0]
	## `.FindCurrentFloor` matches the backup warp's map, which walking into the car through its own -1 door
	## is what writes. A preview opens the map instead of walking to it, so the floor the door names stands in
	## for the one the player came from.
	car.backup_warp = {
		"warp": 1,
		"map_group": int(door["map_group"]),
		"map_number": int(door["map_number"]),
	}
	_face_and_interact(PokeButton.UP)
	for _press: int in maxi(_cell.x, 0):
		_screen.press_button(PokeButton.DOWN)


## `MapSetupScript_Door` at its whitest: the step onto the warp tile and then `FadeOutToWhite`'s last order,
## which is the frame the map is loaded on.
func _stage_warp() -> void:
	for _frame: int in WARP_FRAME_CAP:
		## The first press turns, the second steps: the player is facing the room rather than the stairs when
		## the map opens.
		_screen.move_up()
		_screen.advance_frame()
		var fade: Dictionary = _screen.map_fade()
		if StringName(fade.get("stage", &"")) == &"out" \
			and int(fade.get("step", 0)) == Gen2WorldPalette.FADE_OUT_ORDERS.size() - 1:
			break


func _stage_map_anim() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	match _kind:
		&"escape_rope":
			world.escape_rope_request()
			_screen._start_gen1_map_anim(&"escape")
		&"gen1_fly":
			_screen._start_fly(VIRIDIAN_CITY)
		_:
			for _frame: int in WARP_FRAME_CAP:
				if _screen.map_fade().has("anim"):
					break
				_screen.move_up()
				_screen.advance_frame()
	_screen.advance_frames(maxi(_cell.x, 0))


## EVENT_GOT_HM01, which `VermilionDock_Script` reads before `wDestinationWarpID`.
const GOT_HM01_FLAG: int = 1504
const VERMILION_DOCK: int = 94
const VIRIDIAN_CITY: int = 1


## Off the gangway with HM01, then the script's own frames.
func _stage_ss_anne() -> void:
	_screen._world.state.set_event_flag(GOT_HM01_FLAG)
	for _frame: int in WARP_FRAME_CAP:
		_screen.move_up()
		_screen.advance_frame()
		if _screen._world.map_id() == Vector2i(0, VERMILION_DOCK) and _screen.map_fade().is_empty():
			break
	for _frame: int in maxi(_cell.x, 0):
		_screen.advance_frame()


## The step up onto the arrow, then `_cell.x` frames of the ride.
func _stage_spinner() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	_screen._world.player_facing = Gen2WorldSprite.FACING_UP
	for _press: int in MAP_SCRIPT_STEP_FRAMES:
		if world.gen1_player_movement_running():
			break
		_screen.press_button(PokeButton.UP)
		_screen.advance_frame()
	_screen.advance_frames(maxi(_cell.x, 0))


## STRENGTH on, the boulder above pushed on the second bump, then the slide and the dust behind it.
func _stage_boulder_dust() -> void:
	_screen._world.state.set_engine_flag(
		Gen1Layout.status_flag_1(Gen1Layout.STRENGTH_ACTIVE_BIT)
	)
	_screen._world.player_facing = Gen2WorldSprite.FACING_UP
	for _press: int in 2:
		_screen.move_up()
		for _frame: int in Gen2WorldAPI.STEP_PASSES_WALK:
			_screen.advance_frame()
	for _frame: int in WARP_FRAME_CAP:
		_screen.advance_frame()
		if not _screen._world.pending_script_wait().is_empty():
			break
	for _frame: int in maxi(_cell.x, 0):
		_screen.advance_frame()


const FIELD_MOVE_ROWS: Array[int] = [
	Gen2WorldFieldMove.MOVE_CUT, Gen2WorldFieldMove.MOVE_SURF,
	Gen2WorldFieldMove.MOVE_STRENGTH, Gen2WorldFieldMove.MOVE_FLASH,
]


func _stage_field_move() -> void:
	var move: int = FIELD_MOVE_ROWS[clampi(_cell.x, 0, FIELD_MOVE_ROWS.size() - 1)]
	## Cut's own cell is the one below the tree, the way `sign` and `gift` are placed; Surf's is the one above
	## the water, which the opening facing meets.
	if move == Gen2WorldFieldMove.MOVE_CUT:
		_screen.press_button(PokeButton.UP)
	_run_field_move(move, maxi(_cell.y, 0))


func _run_field_move(move: int, presses: int) -> void:
	_screen.preview_field_move_row(move)
	for _press: int in presses:
		_screen.preview_field_move_row_use(move)
		_screen.advance_frames(BOX_REVEAL_FRAMES)


## `wMapPalOffset`: the walk north into ROCK_TUNNEL_1F is what darkens it, so the picture has to be taken past
## the warp rather than on a map opened directly.
func _stage_dark_cave() -> void:
	_walk_a_warp(_screen.move_up)
	if _cell.x <= 0:
		return
	_run_field_move(Gen2WorldFieldMove.MOVE_FLASH, _cell.x - 1)


## `CheckForceBikeOrSurf`: the gate's own door lands back on a cell of `ForcedBikeOrSurfMaps`, so the walk out
## mounts the bike and every Bicycle after it is refused by `.useOrTossItem`.
func _stage_cycling_road() -> void:
	_walk_a_warp(_screen.move_right)
	_walk_a_warp(_screen.move_left)
	_screen.preview_field_item(Gen1Layout.ITEM_BICYCLE)


func _stage_incoming_call() -> void:
	_screen._show_script_results(_screen._world.request_caller_phone_call(maxi(_cell.y, 1)))
	for _frame: int in maxi(_cell.x, 0):
		_screen.advance_frame()


## Steps [param towards] until the map has changed, then spends the fade behind it: a press landing inside one
## is eaten and the next walk goes nowhere.
func _walk_a_warp(towards: Callable) -> void:
	var from: Variant = _screen.world_snapshot().get("map")
	for _frame: int in WARP_FRAME_CAP:
		towards.call()
		_screen.advance_frame()
		if _screen.world_snapshot().get("map") != from:
			break
	for _frame: int in WARP_FRAME_CAP:
		if _screen.map_fade().is_empty():
			return
		_screen.advance_frame()


## `CheckDirectionalWarp`'s carpet: the step onto an interior door's mat lands and takes no warp, which is
## what this photographs. The press after it is `.CheckWarp`, and that is the one that warps.
func _stage_door() -> void:
	for _frame: int in WARP_FRAME_CAP:
		_screen.move_down()
		_screen.advance_frame()
		if Gen2WorldCollision.is_directional_warp(
			int(_screen.world_snapshot().get("collision", -1))
		):
			## player_cell commits when the step starts, so the frames the player is still walking are spent
			## before the picture.
			_screen.advance_frames(
				Gen2WorldAPI.passes_in_frames(Gen2WorldAPI.STEP_PASSES_WALK)
			)
			break


## Yellow's follower: the lead is made the starter, the first number of steps is walked holding the second
## number's direction, then eight frames a step settle the last one and the follower's own.
func _stage_pikachu() -> void:
	_screen.preview_pikachu()
	var direction: Vector2i = PokeButton.vector(ICE_SLIDE_BUTTONS[posmod(maxi(_cell.y, 0), 4)])
	var steps: int = maxi(_cell.x, 0)
	for _frame: int in WARP_FRAME_CAP:
		if steps > 0 and _screen.move_player(direction):
			steps -= 1
		_screen.advance_frame()
		if steps == 0 and not _screen._world.player_step_in_progress():
			break
	for _frame: int in Gen2WorldAPI.passes_in_frames(Gen2WorldAPI.STEP_PASSES_WALK):
		_screen.advance_frame()


## `StepFunction_PlayerJump` at the top of its arc: the player is walked south until a cell allows the hop
## below it, and the picture is the frame `UpdateJumpPosition` draws highest (`crystal 24 4 ... ledge 5 4`).
func _stage_ledge() -> void:
	for _frame: int in WARP_FRAME_CAP:
		_screen.move_down()
		_screen.advance_frame()
		if _screen.player_height_offset_pixels() >= LEDGE_ARC_TOP:
			break


## `DoPlayerMovement.CheckForced`: one press starts the run and the frames after it are the slide's own, since
## nothing is held. The first number is the direction in `.forced_dpad` order, down, up, left, right, and the
## second how many frames to spend after the press; the cell goes in `ice_slide@x,y` (`crystal 3 61 ...
## ice_slide@11,29 3 40`).
func _stage_ice_slide() -> void:
	var slide_button: int = ICE_SLIDE_BUTTONS[posmod(maxi(_cell.x, 0), 4)]
	for _press: int in WARP_FRAME_CAP:
		if _screen.standing_on_ice():
			break
		_screen.press_button(slide_button)
		_screen.advance_frame()
	for _spent: int in maxi(_cell.y, 0):
		_screen.advance_frame()


## `MapSetupScript_Connection`'s `InitMapNameSign`: walked west off New Bark Town's edge onto Route 29,
## photographed while the sign the crossing raised is still up (`crystal 24 4 ... map_name_sign 0 6`). The
## camera and the tile animation both keep running behind it, which is the whole point of the row.
func _stage_map_name_sign() -> void:
	for _frame: int in WARP_FRAME_CAP:
		_screen.move_left()
		_screen.advance_frame()
		if _screen.map_name_sign_passes() > 0 \
			and _screen.map_name_sign_passes() < Gen2WorldAPI.MAP_NAME_SIGN_PASSES:
			break


## `Gen2ModHost.request_notice`'s banner, raised over the map the way `InitMapNameSign` raises the landmark
## one. The first number is which badge the icon shows.
func _stage_mod_notice() -> void:
	Gen2ModHost.instance().request_notice(&"preview", {
		"title": "BADGE WON",
		"line": BADGE_NAMES[clampi(_cell.x, 0, BADGE_NAMES.size() - 1)],
		"icon": {"badge": clampi(_cell.x, 0, 7)},
		"sound": &"none",
	})
	for _frame: int in WARP_FRAME_CAP:
		_screen.advance_frame()
		if _screen.map_name_sign_passes() > 0 \
			and _screen.map_name_sign_passes() < Gen2WorldAPI.MAP_NAME_SIGN_PASSES:
			break


## `START_ACTION_OPEN_MOD_PAGE`'s screen, with the eight Johto badges listed and the first number saying how
## many are won.
func _stage_mod_page() -> void:
	var won: int = clampi(_cell.x, 0, BADGE_NAMES.size())
	Gen2ModHost.instance().register_page(&"preview", {
		"title": "BADGES",
		"rows": func() -> Array:
			var rows: Array = []
			for badge: int in BADGE_NAMES.size():
				rows.append({
					"label": BADGE_NAMES[badge],
					"detail": "WON" if badge < won else "",
					"icon": {"badge": badge},
					"locked": badge >= won,
				})
			return rows,
	})
	_screen._open_mod_page(&"preview")
	_screen.advance_frame()


func _stage_pokepic() -> void:
	_screen.preview_pokepic(POKEPIC_SPECIES)


## `TalkToTrainer` on the first trainer the map carries, stood below and faced. One press opens the fight; a
## frame count stops inside `BattleTransition`.
func _stage_trainer() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world == null or world.current_map == null:
		return
	for object: Gen2WorldObject in world.objects:
		if object.object_type != Gen2WorldObject.OBJECTTYPE_TRAINER:
			continue
		world.player_cell = object.cell + Vector2i.DOWN
		break
	_screen.press_button(PokeButton.UP)
	for _frame: int in TEXT_SETTLE_FRAMES:
		_screen.advance_frame()
	_screen.interact()
	for _frame: int in BOX_REVEAL_FRAMES:
		_screen.advance_frame()
	if _cell.x <= 0:
		return
	_screen.press_button(PokeButton.A)
	for _frame: int in maxi(_cell.y, TEXT_SETTLE_FRAMES):
		_screen.advance_frame()
	if _cell.y <= 0:
		_screen.settle_battle_transition()


## `RunMapScript`, which runs on the step that lands: the cell after the @ is the one below the trigger,
## walked up out of.
func _stage_map_script() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	for _press: int in MAP_SCRIPT_STEP_FRAMES:
		if world != null and world.script_input_waiting():
			break
		_screen.press_button(PokeButton.UP)
		_screen.advance_frame()
	## An arrow tile spins the player nine cells, and the picture is the landing.
	for _frame: int in MAP_SCRIPT_STEP_FRAMES:
		if world == null or not world.gen1_player_movement_running():
			break
		_screen.advance_frame()
	_screen.advance_frames(maxi(_cell.x, 0))



func _stage_guide() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world == null:
		return
	var guide: Gen2WorldObject = null
	for object: Gen2WorldObject in world.objects:
		if object.cell.distance_squared_to(world.player_cell) == 1:
			guide = object
	if guide != null:
		world.player_facing = world._facing_toward(world.player_cell, guide.cell)
		_screen.interact()
	else:
		for _frame: int in BOX_REVEAL_FRAMES:
			if world.script_input_waiting():
				break
			_screen.press_button(PokeButton.UP)
			_screen.advance_frame()
	for _press: int in GUIDE_PRESSES:
		for _frame: int in BOX_REVEAL_FRAMES:
			_screen.advance_frame()
		if not world.pending_script_input().is_empty() \
			and StringName(world.pending_script_input().get("type", &"")) == &"choice":
			_screen.press_button(PokeButton.DOWN)
		_screen.press_button(PokeButton.A)
		if world.gen1_movement_script_running():
			break
	_screen.advance_frames(maxi(_cell.x, 0))


const GUIDE_PRESSES: int = 4


## `OaksLabRivalStartsExitScript`, the rival where `FindPathToPlayer` left him.
func _stage_lab_rival() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world == null:
		return
	world.state.set_gen1_map_script(OAKS_LAB_BYTE, OAKS_LAB_RIVAL_EXIT)
	world.state.set_event_flag(BATTLED_RIVAL_FLAG)
	(world.objects[OAKS_LAB_RIVAL] as Gen2WorldObject).cell = world.player_cell + Vector2i.UP
	world.dispatch_sight_events()
	for _frame: int in BOX_REVEAL_FRAMES:
		_screen.advance_frame()
	_screen.press_button(PokeButton.A)
	for _frame: int in MAP_SCRIPT_STEP_FRAMES:
		if world.scripted_movement_in_progress():
			break
		_screen.advance_frame()
	_screen.advance_frames(maxi(_cell.x, 0))


## `CheckFightingMapTrainers`, walked into from the far end of the line.
func _stage_sight() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world == null:
		return
	for object: Gen2WorldObject in world.objects:
		if object.sight_range < 1:
			continue
		var step: Vector2i = Gen2WorldAPI.SIGHT_STEPS[object.facing]
		world.player_cell = object.cell + step * (object.sight_range + 1)
		world.player_facing = object.facing ^ 1
		_screen.press_button(ICE_SLIDE_BUTTONS[object.facing ^ 1])
		break
	_screen.advance_frames(maxi(_cell.x, 0))


## The whole reveal, or the `x` argument: a box owing no press closes behind it.
func _staged_frames() -> int:
	if _kind in [&"sign", &"celebi_shrine"] and _cell.x > 0:
		return _cell.x
	## `AnimCut`'s tree is eight frames long; the Crystal kind's twelve outlive it.
	if _kind == &"cut" and _generation() == RomRegistry.GEN1:
		return STAGED_FRAMES
	return int(STAGED_FRAMES_BY_KIND.get(_kind, STAGED_FRAMES))


## `DisplayTextID`'s box, read by facing the cell above the `x y` argument.
func _stage_sign() -> void:
	_face_and_interact(PokeButton.UP)


const SCRIPT_MENU_DOME_FOSSIL: int = 0x29
const SCRIPT_MENU_HELIX_FOSSIL: int = 0x2A

## The box a row drew itself, filled by the drinks and fossils in the bag.
func _stage_script_menu() -> void:
	_stage_counter({"items": {
		Gen1Layout.ITEM_FRESH_WATER: 1, Gen1Layout.ITEM_SODA_POP: 1,
		Gen1Layout.ITEM_LEMONADE: 1, SCRIPT_MENU_DOME_FOSSIL: 1,
		SCRIPT_MENU_HELIX_FOSSIL: 1,
	}})


func _cable_partner() -> Gen2LinkTransport:
	var data: GameData = _screen.get("_data")
	var members: Array = []
	for species: int in [4, 7]:
		members.append(Gen2BattleMon.create(data, species, 5, data.moves_at_level(species, 5)))
	var transport := Gen2LinkTransport.new()
	transport.peer = Gen2LinkTransport.peer_from_save(Gen2SaveBattleAdapter.from_battle_party(
		data.id, data.sha1, 1, Gen2Party.create(members), "BLUE"
	))
	return transport


func _stage_cable_club() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	world.state.set_engine_flag(Gen2WorldState.ENGINE_POKEDEX, true)
	world.state.set_link_transport(_cable_partner())
	if world.pikachu != null:
		world.pikachu.set_following(true)
	_stage_counter({}, PokeButton.UP, 0)


func _stage_cup_menu() -> void:
	var save: Gen2SaveData = _stage_party()
	save.party = []
	for species: int in [1, 4, 7]:
		save.party.append(Gen2SaveBattleAdapter.from_battle_mon(
			Gen2BattleMon.create(_screen._data, species, 50, _screen._data.moves_at_level(species, 50))
		))
	_screen._refresh_party_summary()
	_cell.x = 0
	_stage_cable_club()
	for _frame: int in CUP_MENU_FRAME_CAP:
		var host: Gen2WorldServiceScreen = _screen.get("_service_host")
		if host != null and (host.get("_script_menu") as Dictionary).has("hold_frames"):
			break
		_screen.advance_frame()
		if _frame % BOX_REVEAL_FRAMES == 0:
			_screen.press_button(PokeButton.A)
	_screen.press_button(PokeButton.DOWN)
	_screen.press_button(PokeButton.DOWN)
	_screen.press_button(PokeButton.A)
	for _frame: int in Gen1Layout.LINK_MENU_HOLD_FRAMES + Gen1Layout.CUP_HANDSHAKE_FRAMES \
		+ Gen1Layout.CUP_MENU_OPEN_FRAMES + BOX_REVEAL_FRAMES:
		_screen.advance_frame()


func _stage_link_room() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	world.state.set_link_transport(_cable_partner())
	world.state.link_session().gen1_link_connected = true
	## Entered again: the script placed the friend for a cable with nobody on it.
	world.gen1_return_to_cable_club_room()
	for _frame: int in maxi(_cell.x, 0):
		_screen.advance_frame()


func _stage_gift() -> void:
	_stage_sign()
	for _press: int in maxi(_cell.x, 0):
		for _frame: int in BOX_REVEAL_FRAMES:
			_screen.advance_frame()
		_screen.press_button(PokeButton.A)


## The nurse, reached over her counter from the cell below it, which is the range
## `IsSpriteOrSignInFrontOfPlayer` doubles. The number is boxes to press past.
func _stage_nurse() -> void:
	_stage_hurt_party()
	_screen.press_button(PokeButton.UP)
	for _frame: int in TEXT_SETTLE_FRAMES:
		_screen.advance_frame()
	_screen.interact()
	for _press: int in maxi(_cell.x, 0):
		for _frame: int in BOX_REVEAL_FRAMES:
			_screen.advance_frame()
		_screen.press_button(PokeButton.A)


## The machine, faced from the cell below it, with money for any of its rows.
func _stage_vending() -> void:
	_stage_counter({"money": {Gen2WorldMartHost.MONEY_ACCOUNT: VENDING_MONEY}})


func _stage_prizes() -> void:
	_stage_counter({
		"items": {Gen1Layout.ITEM_COIN_CASE: 1}, "coins": Gen2WorldInventory.MAX_COINS,
	})


## The trader, faced the way a counter is, with a party for the list `YES` opens.
func _stage_trade() -> void:
	_stage_party()
	_stage_counter({})


func _stage_deal() -> void:
	_stage_counter(
		{"money": {Gen2WorldMartHost.MONEY_ACCOUNT: VENDING_MONEY}}, PokeButton.RIGHT
	)


func _stage_ticket() -> void:
	_stage_counter({"money": {Gen2WorldMartHost.MONEY_ACCOUNT: MUSEUM_FARE}}, PokeButton.RIGHT)


func _stage_coins() -> void:
	_stage_counter({
		"money": {Gen2WorldMartHost.MONEY_ACCOUNT: VENDING_MONEY},
		"items": {Gen1Layout.ITEM_COIN_CASE: 1},
	})


## `PrintCardKeyText` reads the CARD KEY out of the bag rather than through a pack USE, so the door is a box
## faced from the cell below it.
func _stage_card_key_door() -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world != null:
		world.state.apply_changes({}, {}, {"items": {Gen1Layout.ITEM_CARD_KEY: 1}})
	_stage_gift()


## A counter faced the way [param facing] says: presses, then rows down first.
func _stage_counter(purse: Dictionary, facing: int = PokeButton.UP, rows: int = -1) -> void:
	var world: Gen2WorldAPI = _screen.get("_world")
	if world != null:
		world.state.apply_changes({}, {}, purse)
	_screen.press_button(facing)
	for _frame: int in TEXT_SETTLE_FRAMES:
		_screen.advance_frame()
	_screen.interact()
	for _step: int in maxi(_cell.y if rows < 0 else rows, 0):
		_screen.press_button(PokeButton.DOWN)
	for _press: int in maxi(_cell.x, 0):
		for _frame: int in BOX_REVEAL_FRAMES:
			_screen.advance_frame()
		_screen.press_button(PokeButton.A)


## `NameRatersHouseNameRaterText`, faced left from the cell beside him.
func _stage_gen1_name_rater() -> void:
	var save: Gen2SaveData = _stage_party()
	## A development party carries no OT, which every real gift stamps.
	if save != null and not save.party.is_empty():
		var mon: Gen2SaveMon = save.party[0] as Gen2SaveMon
		mon.original_trainer = save.player_name
		mon.ot_id = save.player_id
	_stage_counter({}, PokeButton.LEFT, 0)


## `DaycareGentlemanText`, whose second number is `wDayCareInUse`: a seeded slot is what puts the growth, the
## price and MONEY_BOX on the screen.
func _stage_gen1_day_care() -> void:
	_stage_party()
	var world: Gen2WorldAPI = _screen.get("_world")
	if world != null and _cell.y >= 1:
		world.state.set_day_care_mon(Gen2WorldDayCare.SLOT_MAN, _day_care_slot())
		world.state.set_day_care_has_mon(Gen2WorldDayCare.SLOT_MAN, true)
	_stage_counter(
		{"money": {Gen2WorldMartHost.MONEY_ACCOUNT: VENDING_MONEY}},
		PokeButton.LEFT, 0
	)
	for _frame: int in _staged_frames():
		_screen.advance_frame()


## The development party's own lead, three levels on from where it went in.
func _day_care_slot() -> Gen2SaveMon:
	var mon: Gen2SaveMon = Gen2SaveMon.new()
	mon.species = DAY_CARE_SPECIES
	mon.level = DAY_CARE_LEVEL
	mon.nickname = ""
	mon.exp = Gen2Experience.total_exp_at(
		int(_screen._data.species(DAY_CARE_SPECIES).get("growth_rate", 0)),
		DAY_CARE_LEVEL + DAY_CARE_GROWTH
	)
	return mon


const DAY_CARE_SPECIES: int = 1
const DAY_CARE_LEVEL: int = 5
const DAY_CARE_GROWTH: int = 3

## Enough for every row of `VendingPrices` and not enough to widen the money box.
const VENDING_MONEY: int = 1000
const MUSEUM_FARE: int = 50


## `_UnownPrinter`'s browser: the first number is the slot, where 26 is the vacant one, and the second is 1
## for the page A sends.
func _stage_unown_printer() -> void:
	_screen.preview_unown_printer(maxi(_cell.x, 0), _cell.y >= 1)


## `_Diploma`'s page, `_PrintDiploma`'s with the printer's own status box over it, and page 2 behind a printer
## that answered: the first number is 1 for the printing loop and the second the page.
func _stage_diploma() -> void:
	_screen.preview_diploma(_cell.x >= 1, maxi(_cell.y, 1))


## `StartMenu_Pokedex`. The first number walks the listing down and the second spends A presses on it, so `1
## 2` is the second row's entry page.
func _stage_pokedex() -> void:
	_screen.get("_world").state.set_engine_flag(
		Gen2WorldStartMenu.ENGINE_POKEDEX, true
	)
	_screen.preview_pokedex()
	for _down: int in maxi(_cell.x, 0):
		_screen.press_button(PokeButton.DOWN)
	for _press: int in maxi(_cell.y, 0):
		_screen.preview_pokedex()


## `StartMenu_TrainerInfo`. The first number is how many badges to set, since a development save has none and
## the card's lower half is what they fill.
func _stage_trainer_card() -> void:
	var state: Gen2WorldState = _screen.get("_world").state
	for badge: int in maxi(_cell.x, 0):
		state.set_engine_flag(Gen2WorldState.gen1_badge_flag(badge), true)
	_screen.preview_trainer_card()


## `SetUpMenuItems`' own gates opened, because the list worth photographing is the eight rows a finished save
## carries: they fill the box exactly, so the host's MODS row and any a mod registered are what the window has
## to be scrolled to. The first number is how many rows down to walk before the picture, and a second number
## of 1 or more runs the Bug Catching Contest, which is the list `SetUpMenuItems` drops PACK from and puts
## QUIT in SAVE's slot.
func _stage_start_menu() -> void:
	if _cell.y >= 1:
		var contest_world: Gen2WorldAPI = _screen.get("_world")
		contest_world.state.set_engine_flag(Gen2WorldState.engine_flag(
			Gen2WorldState.ENGINE_BUG_CONTEST_TIMER,
			Gen2WorldState.is_crystal_profile(contest_world.data)
		))
		contest_world.state.set_park_balls(Gen2WorldBugContest.BALLS)
		## A second number of 2 or more has something caught, which is the LEVEL row
		## `StartMenu_PrintBugContestStatus` skips while `wContestMon` is still zero.
		if _cell.y >= 2:
			contest_world.state.set_contest_mon({
				"species": 10, "level": 7, "max_hp": 22, "hp": 22,
			})
	_screen.get("_world").state.set_engine_flag(
		Gen2WorldStartMenu.ENGINE_POKEDEX, true
	)
	_screen.get("_world").state.set_engine_flag(
		Gen2WorldStartMenu.ENGINE_POKEGEAR, true
	)
	_screen.preview_start_menu()
	for _down: int in maxi(_cell.x, 0):
		_screen.press_button(PokeButton.DOWN)
		_screen.advance_frame()


## `StartMenu_Item`'s own list, which no map cell reaches. The rows are walked down after the first A press,
## so a first number of 0 scrolls the list itself and anything above it walks the submenu that press opened.
func _stage_pack() -> void:
	_screen.preview_pack(PACK_ROWS.get(_generation(), {}))
	if _cell.x >= 1:
		_screen.press_button(PokeButton.A)
		_screen.advance_frame()
	for _down: int in maxi(_cell.y, 0):
		_screen.press_button(PokeButton.DOWN)
		_screen.advance_frame()
	for _press: int in maxi(_cell.x - 1, 0):
		_screen.press_button(PokeButton.A)
		_screen.advance_frame()


## The item a field kind grants on this cartridge, or 0 where Generation 1 has no row for it at all.
func _field_item_number() -> int:
	if _generation() != RomRegistry.GEN1:
		return int(FIELD_ITEMS.get(_kind, 0))
	return int(GEN1_FIELD_ITEMS.get(_kind, 0))


func _generation() -> int:
	var data: GameData = _screen.get("_data")
	return data.generation if data != null else RomRegistry.GEN2


## `_BillsPC`: rows down the top menu, then A presses from there, so `1 1` is the DEPOSIT list and `1 2` its
## submenu on the first party member. `@d,0` is a second run of DOWN presses spent before the last A: a
## Generation 1 machine's menus are two deep and one number cannot reach both.
func _stage_pc() -> void:
	_screen.call(SCREEN_DRIVER % _kind)
	var presses: int = maxi(_cell.y, 0)
	_press_rows(maxi(_cell.x, 0))
	for press: int in presses:
		if press == presses - 1:
			_press_rows(maxi(_kind_cell.x, 0))
		_screen.press_button(PokeButton.A)
		_screen.advance_frame()


func _press_rows(rows: int) -> void:
	for _down: int in rows:
		_screen.press_button(PokeButton.DOWN)
		_screen.advance_frame()


## `Mom_SetUpDepositMenu` and its withdraw twin, which no fixture cell reaches: her house is not a preview map
## and the dial stands three questions into `BankOfMom`.
func _stage_mom_bank() -> void:
	_screen.preview_mom_bank(
		Gen2WorldMoneyDial.MODE_WITHDRAW if _cell.y >= 1000 \
			else Gen2WorldMoneyDial.MODE_DEPOSIT,
		(maxi(_cell.y, 0) % 1000) * 100, maxi(_cell.x, 0) * 100
	)
## The mod's own renderer, once there is one to choose: `_initialize` runs before the autoloads are in the
## tree, so nothing is registered while the screen is being built and the choice has to wait for the first
## frame.
func _choose_view() -> void:
	## Remembered whether or not this run chooses one: the `view_cover` driver switches views itself, and the
	## choice is persisted wherever it is made.
	_restore_view = Gen2ModHost.instance().selected_view()
	if _view.is_empty():
		return
	var chosen: Dictionary = _screen.select_view(_view)
	## A live switch is covered by a wipe whose middle is the build; a photograph wants the picture behind it
	## rather than the wipe, unless the wipe is what is being photographed.
	if _kind != &"view_cover":
		_screen.settle_view_cover()
	if not bool(chosen.get("ok", false)):
		push_error("View %s unavailable: %s. Did you pass --mods?" % [
			_view, chosen.get("reason", "unknown")
		])


## A view is chosen per installation and persisted, so a capture that chose one puts the player's own back
## rather than leaving them on a mod's renderer.
func _restore_selected_view() -> void:
	if _restore_view.is_empty():
		return
	Gen2ModHost.instance().select_view(_restore_view)


func _render(data: GameData, map: Gen2WorldMap, tileset: Gen2WorldTileset) -> Image:
	var width: int = map.width_blocks * Gen2Layout.MAP_BLOCK_TILE_WIDTH * PokeTiles.TILE_WIDTH
	var height: int = map.height_blocks * Gen2Layout.MAP_BLOCK_TILE_WIDTH * PokeTiles.TILE_HEIGHT
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	var pixels: PackedByteArray = data.map_tile_indices(map, tileset)
	var atlas_width: int = tileset.tile_count * PokeTiles.TILE_WIDTH
	var palettes: Array = Gen2WorldPalette.tile_palettes(data, map, tileset)

	for tile_y: int in map.height_blocks * Gen2Layout.MAP_BLOCK_TILE_WIDTH:
		for tile_x: int in map.width_blocks * Gen2Layout.MAP_BLOCK_TILE_WIDTH:
			var block: int = Gen2WorldAPI.drawn_block_for(data, map, tile_x >> 2, tile_y >> 2)
			var tile: int = tileset.tile_index(block, (tile_y & 3) * 4 + (tile_x & 3))
			for pixel_y: int in PokeTiles.TILE_HEIGHT:
				for pixel_x: int in PokeTiles.TILE_WIDTH:
					var color_index: int = 0
					var palette := PackedColorArray()
					if tile < tileset.tile_count:
						color_index = pixels[pixel_y * atlas_width + tile * 8 + pixel_x]
						palette = palettes[tile]
					var color: Color = palette[color_index] if color_index < palette.size() else Color.MAGENTA
					image.set_pixel(
						tile_x * 8 + pixel_x, tile_y * 8 + pixel_y,
						color
					)

	# Mark event coordinates in a restrained red so the screenshot shows that
	# geometry and event data come from the same imported map record.
	for event: Dictionary in map.events.get("warps", []):
		_draw_marker(image, int(event["x"]), int(event["y"]), Color("#d34a5a"))
	for event: Dictionary in map.events.get("objects", []):
		var x: int = int(event["x"])
		var y: int = int(event["y"])
		if x >= 0 and y >= 0 and x < map.collision_width and y < map.collision_height:
			_draw_marker(image, x, y, Color("#3e6ed8"))
	return image


func _draw_marker(image: Image, cell_x: int, cell_y: int, color: Color) -> void:
	var pixel_x: int = cell_x * 16 + 4
	var pixel_y: int = cell_y * 16 + 4
	for y: int in 8:
		for x: int in 8:
			if pixel_x + x < image.get_width() and pixel_y + y < image.get_height():
				image.set_pixel(pixel_x + x, pixel_y + y, color)


func _open_gba_live(data: GameData, args: PackedStringArray) -> void: # `<game> <group> <map> <output.png> live <x> <y>` walks the field in a window from layout cell x, y.
	var at := Vector2i(int(args[5]), int(args[6])) if args.size() >= 7 else GBA_LIVE_CELL
	var field: Gen3FieldScreen = Gen3FieldScreen.open(data, int(args[1]), int(args[2]), at)
	if field == null:
		push_error("The player could not be placed at %s." % at)
		quit(1)
		return
	DisplayServer.window_set_size(Gen3FieldScreen.SIZE * GBA_LIVE_SCALE)
	var view: Gen3GameScreen = load("res://game/gen3/gen3_game_screen.tscn").instantiate()
	view.walk(field)
	root.add_child(view)


func _ds_game(data: GameData, map: int, at: Vector2i, way: int = Gen4Object.Way.SOUTH) -> Gen4Game: ## Without a square, the map's first warp.
	if at.x < 0:
		var header: Dictionary = data.world_map_header(0, map)
		var warps: Array[Dictionary] = Gen4Events.parse(data.gen4_files().member(&"zone_event", int(header["events"])), PackedByteArray()).warps
		at = Vector2i(warps[0]["x"], warps[0]["z"]) if not warps.is_empty() else Vector2i.ZERO
	var state := Gen4State.new(data.id)
	state.place = Gen4FieldPlaces.place(map, Gen4FieldPlaces.NO_WARP, at.x, at.y, way)
	var game := Gen4Game.new(data, state)
	game.enter_field()
	return game


func _open_ds_live(data: GameData, args: PackedStringArray) -> void: # `<game> 0 <map> <output.png> live <x> <z>` walks the field in a window.
	DisplayServer.window_set_size(DS_SCREENS * DS_LIVE_SCALE)
	var view: Gen4GameScreen = load("res://game/gen4/gen4_game_screen.tscn").instantiate()
	root.add_child(view)
	view.play(_ds_game(data, int(args[2]), Vector2i(int(args[5]), int(args[6])) if args.size() >= 7 else Vector2i(-1, -1)))


func _preview_ds(data: GameData, args: PackedStringArray) -> void: # Both screens after some steps of 1/30 s. The field is drawn by the graphics card, hence a window.
	if DisplayServer.get_name() == "headless" or int(args[2]) >= data.map_count():
		push_error("A DS map wants a window (no --headless) and a number under %d." % data.map_count())
		quit(1)
		return
	var at := Vector2i(int(args[5]), int(args[6])) if args.size() >= 7 else Vector2i(-1, -1)
	var game: Gen4Game = _ds_game(data, int(args[2]), at, int(args[7]) if args.size() >= 8 else Gen4Object.Way.SOUTH)
	var pad := Gen4Pad.new()
	for step: int in int(args[4]) if args.size() >= 5 else DS_STEPS:
		game.step(pad.step([], [], Gen4Pad.NO_TOUCH))
	var display := Gen4Display.new()
	display.size = DS_SCREENS
	root.add_child(display)
	display.show_page(game.page())
	display.refresh()
	for frame: int in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := Image.create_empty(DS_SCREENS.x, DS_SCREENS.y, false, Image.FORMAT_RGBA8)
	for half: int in 2:
		var part: Image = display.screen(half).get_texture().get_image()
		part.convert(Image.FORMAT_RGBA8)
		image.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(0, half * DS_SCREENS.y / 2))
	var error: int = image.save_png(args[3])
	game.close()
	quit(0 if error == OK else 1)


func _preview_gba(data: GameData, args: PackedStringArray) -> void:
	var options: Array[int] = []
	for index: int in range(4, 11):
		options.append(int(args[index]) if index < args.size() else -1)
	var group: int = int(args[1])
	var number: int = int(args[2])
	var path: String = args[3]
	var frames: int = maxi(options[0], 0)
	var at: Vector2i = Vector2i(options[1], options[2]) if args.size() >= 7 else Vector2i(-1, -1)
	var grid: Gen3MapGrid = Gen3MapGrid.open(data, group, number)
	if grid == null:
		push_error("The requested GBA map is not available.")
		quit(1)
		return
	var vram: Gen3FieldVram = Gen3FieldVram.load(grid.primary, grid.secondary)
	var image: Image = null
	if at.x < 0:
		for frame: int in frames:
			vram.step()
		image = vram.draw(grid, Rect2i(0, 0, grid.width, grid.height))
	else:
		image = _preview_gba_screen(data, group, number, frames, at, options[3], options[4], maxi(options[5], 0), options[6])
	var error: int = image.save_png(path) if image != null else ERR_CANT_CREATE
	if error != OK:
		push_error("Could not write %s (error %d)." % [path, error])
	quit(0 if error == OK else 1)


## The field screen [param frames] frames after the player spawns on layout cell [param at], under the map's
## weather or, when not negative, [param override].
func _preview_gba_screen(data: GameData, group: int, number: int, frames: int, at: Vector2i, override: int,
		action: int, avatar_flags: int, species: int) -> Image:
	var screen: Gen3FieldScreen = Gen3FieldScreen.open(data, group, number, at, 1, 0,
		avatar_flags if avatar_flags > 0 else Gen3PlayerAvatar.Flag.ON_FOOT, override)
	if screen == null:
		push_error("The player could not be placed at %s." % at)
		return null
	for frame: int in frames:
		if frame == 120 and action >= 0:
			screen.host.objects.set_held_movement(screen.host.avatar.object(), action)
		if frame == 120 and species > 0:
			screen.host.objects.field_move_mon.start(species, 0, 0xFF0000,
				int(screen.host.objects.camera.header["map_type"]) in Gen3ObjectEvents.OUTDOOR_MAP_TYPES)
		screen.frame()
	return screen.picture()
