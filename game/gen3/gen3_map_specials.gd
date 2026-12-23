class_name Gen3MapSpecials
extends Gen3Specials # The specials that read or change the map, the clock, the camera and the story's own variables.

const ROWS: Dictionary = {
	"GetPlayerFacingDirection": [&"_facing"], "GetPlayerAvatarBike": [&"_bike"], "SwapRegisteredBike": [&"_swap_bike"],
	"ForcePlayerOntoBike": [&"_force_state", Gen3PlayerAvatar.Flag.MACH_BIKE], "ForcePlayerToStartSurfing": [&"_force_state", Gen3PlayerAvatar.Flag.SURFING],
	"SeafoamIslandsB4F_CurrentDumpsPlayerOnLand": [&"_leave_current"], "GetSlotMachineId": [&"_slot_machine"], "PlayRoulette": [&"screen", "PlayRoulette"],
	"GetRivalSonDaughterString": [&"_rival_kin"], "GetPlayerTrainerIdOnesDigit": [&"_id_digit"], "StorePlayerCoordsInVars": [&"_store_coords"],
	"GetWeekCount": [&"_weeks"], "GetDaysUntilPacifidlogTMAvailable": [&"_pacifidlog_wait"], "SetPacifidlogTMReceivedDay": [&"_pacifidlog_set"],
	"IsMirageIslandPresent": [&"_mirage_island"], "UpdateShoalTideFlag": [&"_shoal_tide"], "SetSSTidalFlag": [&"_board_tidal"],
	"SetRoute119Weather": [&"_cycle_weather", 0x14], "SetRoute123Weather": [&"_cycle_weather", 0x15], "WaitWeather": [&"_wait_weather"],
	"FoundAbandonedShipRoom1Key": [&"_ship_key", 0], "FoundAbandonedShipRoom2Key": [&"_ship_key", 1],
	"FoundAbandonedShipRoom4Key": [&"_ship_key", 2], "FoundAbandonedShipRoom6Key": [&"_ship_key", 3], "FoundBlackGlasses": [&"_black_glasses"],
	"SetTrickHouseNuggetFlag": [&"_trick_house", true], "ResetTrickHouseNuggetFlag": [&"_trick_house", false], "InitBirchState": [&"_store", Gen3Clock.VAR_BIRCH_STATE, 0],
	"ShouldDistributeEonTicket": [&"_is_set", 0x403F], "SetMirageTowerVisibility": [&"_mirage_tower"], "CreateAbnormalWeatherEvent": [&"_abnormal_weather"],
	"GetAbnormalWeatherMapNameAndType": [&"_abnormal_place"], "PetalburgGymSlideOpenRoomDoors": [&"_petalburg_slide"], "PetalburgGymUnlockRoomDoors": [&"_petalburg_doors", 4],
	"MauvilleGymPressSwitch": [&"_mauville_switch"], "MauvilleGymSetDefaultBarriers": [&"_mauville_beams", true], "MauvilleGymDeactivatePuzzle": [&"_mauville_off"],
	"SetSootopolisGymCrackedIceMetatiles": [&"_sootopolis_ice"], "SetIcefallCaveCrackedIceMetatiles": [&"_icefall_ice"],
	"RotatingGate_InitPuzzle": [&"_gates"], "RotatingGate_InitPuzzleAndGraphics": [&"_gates"],
	"ObjectEventInteractionGetBerryTreeData": [&"_berry_tree"], "ObjectEventInteractionGetBerryName": [&"_berry_name"],
	"ObjectEventInteractionGetBerryCountString": [&"_berry_count"], "ObjectEventInteractionPickBerryTree": [&"_berry_pick"],
	"ObjectEventInteractionPlantBerryTree": [&"_berry_plant"], "ObjectEventInteractionRemoveBerryTree": [&"_berry_remove"],
	"ObjectEventInteractionWaterBerryTree": [&"_berry_water"], "PlayerHasBerries": [&"_has_berries"], "HasAtLeastOneBerry": [&"_any_berry"],
	"IncrementDailyPickedBerries": [&"_nothing"], "IncrementDailyPlantedBerries": [&"_nothing"], "DoWateringBerryTreeAnim": [&"_water_pose"],
	"ShakeCamera": [&"_shake_camera"], "OffsetCameraForBattle": [&"_offset_camera"], "DoSealedChamberShakingEffect_Long": [&"_shake", Vector2i(0, 2), 50, 5], "DoSealedChamberShakingEffect_Short": [&"_shake", Vector2i(0, 3), 2, 5],
	"MoveElevator": [&"_elevator"], "SpawnCameraObject": [&"_camera_object", true], "RemoveCameraObject": [&"_camera_object", false],
	"SetDeptStoreFloor": [&"_dept_floor"], "GetDeptStoreDefaultFloorChoice": [&"_dept_choice"], "ShowDeptStoreElevatorFloorSelect": [&"_dept_window"],
	"CloseDeptStoreElevatorWindow": [&"_close_window"], "DisplayCurrentElevatorFloor": [&"_dept_window"],
	"GetElevatorFloor": [&"_elevator_floor"], "InitElevatorFloorSelectMenuPos": [&"_elevator_choice"],
	"DrawElevatorCurrentFloorWindow": [&"_floor_window", 0x8005], "CloseElevatorCurrentFloorWindow": [&"_close_window"],
	"ListMenu": [&"_list_menu"], "ReturnToListMenu": [&"_list_menu"], "ShowScrollableMultichoice": [&"_scroll_menu"], "ShowGlassWorkshopMenu": [&"_glass_menu"],
	"DrawSeagallopDestinationMenu": [&"_seagallop_menu"], "GetSelectedSeagallopDestination": [&"_seagallop_choice"], "GetSeagallopNumber": [&"_seagallop_number"],
	"IsPlayerLeftOfVermilionSailor": [&"_left_of_sailor"], "SetVermilionTrashCans": [&"_trash_cans"],
	"Special_BeginCyclingRoadChallenge": [&"_cycling_begin"], "FinishCyclingRoadChallenge": [&"_cycling_finish"],
	"GetRecordedCyclingRoadResults": [&"_cycling_record"], "UpdateCyclingRoadState": [&"_cycling_state"],
	"TurnOffTVScreen": [&"_television", 2], "TurnOnTVScreen": [&"_television", 3], "GetMomOrDadStringForTVMessage": [&"_mom_or_dad"],
	"LoopWingFlapSE": [&"_wing_flaps"], "IsEnoughForCostInVar0x8005": [&"_can_pay"], "SubtractMoneyFromVar0x8005": [&"_pay"],
	"GetNumFansOfPlayerInTrainerFanClub": [&"_fans"], "IsFanClubMemberFanOfPlayer": [&"_is_fan"], "BufferFanClubTrainerName": [&"_fan_idol"],
	"Script_TryGainNewFanFromCounter": [&"_gain_fan"], "TryLoseFansFromPlayTime": [&"_lose_fans"], "UpdateTrainerFanClubGameClear": [&"_first_fans"],
	"SetFlavorTextFlagFromSpecialVars": [&"_fame_text"], "UpdatePickStateFromSpecialVar8005": [&"_fame_state"], "UpdateLoreleiDollCollection": [&"_lorelei_dolls"],
	"StickerManGetBragFlags": [&"_brag_flags"], "OverworldWhiteOutGetMoneyLoss": [&"_white_out_loss"], "GetMartEmployeeObjectEventId": [&"_mart_clerk"],
	"HasEnoughBerryPowder": [&"_nothing"], "WonderNews_GetRewardInfo": [&"_nothing"], "DoDeoxysTriangleInteraction": [&"_deoxys_triangle"], "ShouldDoBrailleRegicePuzzle": [&"_nothing"],
	"ScriptMenu_CreateLilycoveSSTidalMultichoice": [&"_tidal_menu"], "GetLilycoveSSTidalSelection": [&"_tidal_choice"],
	"ScriptMenu_CreateStartMenuForPokenavTutorial": [&"_pokenav_menu"], "DoDeoxysRockInteraction": [&"_deoxys_triangle"],
	"SetDeoxysTrianglePalette": [&"_paint_deoxys_rock"], "SetDeoxysRockPalette": [&"_paint_deoxys_rock"], "InitSecretBaseDecorationSprites": [&"_nothing"],
	"DoLotteryCornerComputerEffect": [&"_lottery_on"], "EndLotteryCornerComputerEffect": [&"_light_lottery", false],
	"ShowFieldMessageStringVar4": [&"_say"], "GetProfOaksRatingMessage": [&"_rating"], "ShowPokedexRatingMessage": [&"_rating"],
	"SetMatchCallRegisteredFlag": [&"_register_trainer"], "IsTrainerRegistered": [&"_trainer_registered"],
	"CableCarWarp": [&"_cable_car_warp"], "CableCar": [&"_ride"], "DoSeagallopFerryScene": [&"_ferry"], "DoSSAnneDepartureCutscene": [&"_ship_leaves"],
	"TryBattleLinkup": [&"_await_link"], "TryTradeLinkup": [&"_await_link"], "TryRecordMixLinkup": [&"_await_link"], "ValidateMixingGameLanguage": [&"_nothing"],
	"DisplayBerryPowderVendorMenu": [&"_counter", "powder_window", true], "RemoveBerryPowderVendorMenu": [&"_counter", "powder_window", false], "ShowBerryCrushRankings": [&"_rankings"],
	"ShowLinkBattleRecords": [&"_link_board", true], "RemoveRecordsWindow": [&"_remove_records"],
	"TryContestLinkup": [&"_await_link"], "TryBerryBlenderLinkup": [&"_await_link"],
	"DoBrailleWait": [&"_braille_wait"], "DoesPlayerHaveNoDecorations": [&"_no_decorations"], "TakeBerryPowder": [&"_nothing"], "PrintPlayerBerryPowderAmount": [&"_nothing"],
	"IsTrendyPhraseBoring": [&"_trend_boring"], "BufferTrendyPhraseString": [&"_trendy_phrase"], "GetDewfordHallPaintingNameIndex": [&"_trend_painting"],
	"BufferRandomHobbyOrLifestyleString": [&"_deep_link"], "BufferDeepLinkPhrase": [&"_deep_link"], "ShowEasyChatProfile": [&"_say_phrase"], "ShowEasyChatMessage": [&"_say_phrase"],
	"ShouldTryGetTrainerScript": [&"_not_trendy"], "CheckPlayerHasSecretBase": [&"_not_trendy"], "CountPlayerMuseumPaintings": [&"_nothing"],
	"GetRandomActiveShowIdx": [&"_absent", 0xFF], "GetNonMassOutbreakActiveTVShow": [&"_absent", 0xFF], "GetNextActiveShowIfMassOutbreak": [&"_absent", 0xFF],
	"CheckForBigMovieOrEmergencyNewsOnTV": [&"_absent", 0], "CheckForPlayersHouseNews": [&"_absent", 0], "IsTVShowInSearchOfTrainersAiring": [&"_absent", 0],
	"IsGabbyAndTyShowOnTheAir": [&"_absent", 0], "GabbyAndTyGetBattleNum": [&"_absent", 0], "GabbyAndTyGetLastQuote": [&"_absent", 0], "ShouldHideFanClubInterviewer": [&"_absent", 1],
	"ResetTVShowState": [&"_nothing"], "GabbyAndTyBeforeInterview": [&"_nothing"], "GabbyAndTyAfterInterview": [&"_nothing"], "GetGabbyAndTyLocalIds": [&"_nothing"],
	"TryPutLotteryWinnerReportOnAir": [&"_nothing"], "TryPutTrainerFanClubOnAir": [&"_nothing"],
	"InterviewBefore": [&"_absent", 0], "InterviewAfter": [&"_nothing"], "ShouldReadyContestArtist": [&"_nothing"],
	"GetCurrentMauvilleMan": [&"_absent", HIPSTER], "Script_GetCurrentMauvilleMan": [&"_absent", HIPSTER], "SetMauvilleOldManObjEventGfx": [&"_nothing"],
	"HasHipsterTaughtWord": [&"_absent", 1], "Script_GetLilycoveLadyId": [&"_absent", FAVOR_LADY], "GetFavorLadyState": [&"_absent", 1], "SetLilycoveLadyGfx": [&"_dress_lady"], "GetQuestLogState": [&"_absent", 0],
	"IsEnigmaBerryValid": [&"_absent", 0], "ValidateEReaderTrainer": [&"_absent", 1], "ValidateSavedWonderCard": [&"_absent", 0],
	"GetPokeblockFeederInFront": [&"_feeder_in_front"], "OpenPokeblockCaseOnFeeder": [&"screen", "OpenPokeblockCaseOnFeeder"], "DoBerryBlending": [&"screen", "DoBerryBlending"],
	"ShowBerryBlenderRecordWindow": [&"_blender_records"], "TryInitBattleTowerAwardManObjectEvent": [&"_show_person", 6],
	"TryHideBattleTowerReporter": [&"_nothing"], "LoadPlayerBag": [&"_nothing"], "SetUnlockedPokedexFlags": [&"_nothing"], "SetPostgameFlags": [&"_nothing"],
	"SetChampionSaveWarp": [&"_nothing"], "DoPCTurnOnEffect": [&"_pc_on"], "DoPCTurnOffEffect": [&"_pc_off"],
	"ScriptMenu_CreatePCMultichoice": [&"_pc_menu"], "Script_FadeOutMapMusic": [&"_fade_music"], "UpdateBattlePointsWindow": [&"_nothing"], "SetEReaderTrainerGfxId": [&"_nothing"], "BrailleCursorToggle": [&"_nothing"],
}
const LINK_OPENS: int = 10 # Frames `Task_LinkupStart` takes.
const LINKUP_FAILED: int = 5
const A_BUTTON: int = 1
const B_BUTTON: int = 2
const OUTDOORS: Array[int] = [1, 2, 3, 5, 6] # `IsMapTypeOutdoors`.
const PC_HOENN: Array = [[0x4, 0x5], [0x25A, 0x27F], [0x259, 0x27E]] # A PC's dark and lit metatiles by 0x8004: a Center's, Brendan's and May's.
const PC_KANTO: Array = [[0x62, 0x63], [0x28F, 0x28A], [0x28F, 0x28A]]
const PC_CELLS: Dictionary = {2: Vector2i(0, -1), 3: Vector2i(-1, -1), 4: Vector2i(1, -1)} # From the player, by facing.
const PC_FLICKERS: int = 5
const PC_FLICKER_FRAMES: int = 6
const LOTTERY_CELL := Vector2i(11, 1)
const LOTTERY_TILES: Array = [[0x29D, 0x2A5], [0x258, 0x260]] # `METATILE_Shop_Laptop1_Normal` and its lower half, then lit.
const PC_OWNER_FLAG: Dictionary = {&"ruby": 0x84B, &"firered": 0x834, &"emerald": 0x8AB}
const SHOAL_TIDE: Dictionary = {&"ruby": 0x83A, &"emerald": 0x89A}
const CRUISE_STEPS: int = 0x404A
const SHIP_KEYS: Dictionary = {&"ruby": 0x277, &"emerald": 0x213}
const BLACK_GLASSES: Dictionary = {&"ruby": 0x2B8, &"emerald": 0x254}
const TRICK_NUGGET: Dictionary = {&"ruby": 0x259, &"emerald": 0x1F5}
const PACIFIDLOG_DAY: int = 0x40C2
const MACH_BIKE: int = 0x103
const ACRO_BIKE: int = 0x110
const SLOT_ORDER: Array[int] = [12, 2, 4, 5, 1, 8, 7, 11, 3, 10, 9, 6]
const SLOT_LUCK: Array[int] = [0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 5]
const SLOT_LUCK_KANTO: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 5]
const PETALBURG_DOORS: Array = [[], [1, 7, 104], [1, 7, 78], [1, 7, 91], [7, 39], [1, 7, 52], [1, 65], [7, 13], [1, 26]] # A room's door columns, then their row.
const PETALBURG_FRAME: int = 0x218
const PETALBURG_DELAYS: Array[int] = [0, 1, 1, 1, 1]
const MAUVILLE_SWITCHES: Array[Vector2i] = [Vector2i(0, 15), Vector2i(4, 12), Vector2i(3, 9), Vector2i(8, 9)]
const MAUVILLE_ON: Dictionary = {0x240: 0x242, 0x241: 0x243, 0x248: 0x21A, 0x249: 0x21A, 0x250: 0x251} # A standing beam or pole and what it drops to.
const MAUVILLE_OFF: Dictionary = {0x242: 0x240, 0x243: 0x241, 0x251: 0x250}
const IMPASSABLE: int = Gen3MapGrid.COLLISION_MASK
const SOOTOPOLIS_ICE: int = 0x20E
const ICEFALL_ICE: int = 0x35A
const ICEFALL_CELLS: Array[Vector2i] = [Vector2i(8, 3), Vector2i(10, 5), Vector2i(15, 5), Vector2i(8, 9), Vector2i(9, 9),
	Vector2i(16, 9), Vector2i(8, 10), Vector2i(9, 10), Vector2i(8, 14)]
const TRIPS: Array[int] = [8, 16, 24, 32, 38, 46, 52, 56, 57]
const LOCALID_CAMERA: int = 0x7F
const WATERING_POSES: int = 11
const DEPT_STORE: Dictionary = {&"ruby": Vector2i(13, 17), &"emerald": Vector2i(13, 16)}
const VAR_DEPT_FLOOR: int = 0x4043
const VAR_ELEVATOR_FLOOR: int = 0x403A
const FLOORS: Dictionary = {42: 3, 43: 2, 45: 0} # FireRed's Rocket Hideout floors; Silph Co. and Celadon count up from 1F.
const LIST_MENUS: Array = [[4, 9, Rect2i(1, 1, 12, 7)], [7, 12, Rect2i(1, 1, 8, 12)], [4, 4, Rect2i(1, 1, 8, 8)],
	[4, 6, Rect2i(1, 1, 8, 8)], [4, 4, Rect2i(1, 1, 17, 8)], [7, 12, Rect2i(16, 1, 17, 12)], [3, 3, Rect2i(1, 1, 8, 6)]] # Rows shown, rows, window.
const SCROLL_MENUS: Array = [[1, 1, Rect2i(1, 1, 1, 1)], [5, 8, Rect2i(1, 1, 9, 10)], [6, 12, Rect2i(1, 1, 7, 12)], [6, 11, Rect2i(14, 1, 15, 12)],
	[6, 6, Rect2i(14, 1, 15, 12)], [6, 7, Rect2i(14, 1, 15, 12)], [6, 10, Rect2i(14, 1, 15, 12)], [6, 12, Rect2i(15, 1, 14, 12)],
	[6, 10, Rect2i(17, 1, 11, 12)], [6, 11, Rect2i(15, 1, 14, 12)], [6, 11, Rect2i(15, 1, 14, 12)], [6, 7, Rect2i(19, 1, 10, 12)], [6, 7, Rect2i(17, 1, 12, 12)]]
const SEAGALLOP_MORE: int = 0xFE
const CYCLING_STATE: int = 0x40A9
const CYCLING_COLLISIONS: int = 0x4027
const CYCLING_TIME_L: int = 0x4028
const CYCLING_TIME_H: int = 0x4029
const CYCLING_ENTRANCE := Vector2i(29, 12)
const MB_TELEVISION: int = 0x86
const LITTLEROOT_HOUSES: Array = [Vector2i(1, 0), Vector2i(1, 2)]
const FAN_VARS: Dictionary = {&"ruby": [0x4041, 0x4042, 0x4095], &"firered": [0x4038, 0x4039, 0x4073], &"emerald": [0x4041, 0x4042, 0x4095]} # Flags, timer, scene.
const FAN_NAMES: Dictionary = {10: "WINONA", 11: "STEVEN", 12: "WALLACE", 13: "PHOEBE", 14: "GLACIA"}
const KANTO_FAN_NAMES: Dictionary = {4: "LT. SURGE", 6: "KOGA"}
const FAN_HIDERS: Dictionary = {&"ruby": [0x315, 0x316, 0x317, 0x318], &"firered": [0x6C, 0x6D, 0x6E, 0x6F], &"emerald": [0x315, 0x316, 0x317, 0x318, 0x2DA]}
const FIRST_FANS: Dictionary = {&"ruby": [13, 8, 10], &"firered": [0, 1, 2], &"emerald": [13, 8, 10]}
const FAN_COUNTS: Array[int] = [2, 1, 2, 1]
const DOLL_FLAGS: int = 0xA5
const LOSS_BY_BADGES: Array[int] = [2, 4, 6, 9, 12, 16, 20, 25, 30]
const FIRST_BADGE: Dictionary = {&"ruby": 0x807, &"firered": 0x820, &"emerald": 0x867}
const DEOXYS_CELLS: Array[Vector2i] = [Vector2i(15, 12), Vector2i(11, 14), Vector2i(15, 8), Vector2i(19, 14), Vector2i(12, 11),
	Vector2i(18, 11), Vector2i(15, 14), Vector2i(11, 14), Vector2i(19, 14), Vector2i(15, 15), Vector2i(15, 10)]
const DEOXYS_STEPS: Array[int] = [4, 8, 8, 8, 4, 4, 4, 6, 3, 3]
const FLAG_DEOXYS_AWAKE: int = 0x848
const HIPSTER: int = 1 # Of Mauville's old men, the one who has nothing left to teach once he has taught.
const FAVOR_LADY: int = 1 # Of Lilycove's ladies, one whose favor is already done.
const LADY_LOOK: int = 20 # `OBJ_EVENT_GFX_WOMAN_2`, kept in `VAR_OBJ_GFX_ID_0`.
const VAR_OBJECT_LOOK: int = 0x4010
const TIDAL_PLACES: Array[String] = ["SLATEPORT CITY", "BATTLE FRONTIER", "SOUTHERN ISLAND", "NAVEL ROCK", "BIRTH ISLAND", "FARAWAY ISLAND", "EXIT"]
const TIDAL_TICKETS: Array = [[2, 0x113, 0x8B3, 0x1AE], [3, 0x172, 0x8E0, 0x1DB], [4, 0x173, 0x8D5, 0x1AF], [5, 0x178, 0x8D6, 0x1B0]] # Place, ticket, its ship's flag, its shown flag.
const FLAG_MET_SCOTT: int = 0x1D0
const FERRY_STOPS: Array = [[3, 5, 0x17, 0x20], [32, 4, 8, 5], [33, 4, 8, 5], [38, 0, 8, 5], [35, 5, 8, 5], [36, 2, 8, 5], [37, 2, 8, 5],
	[31, 6, 8, 5], [3, 8, 0x15, 7], [2, 59, 8, 5], [2, 58, 8, 5]] # `sSeag`.
const BRAILLE_WAIT_FRAMES: int = 7230
const ABNORMAL_VAR: int = 0x4037
const ABNORMAL_MAPS: Array[int] = [29, 30, 31, 33, 20, 40, 42, 44]
const ABNORMAL_STEPS: int = 999
const VAR_END_ABNORMAL_WEATHER: int = 0x4039
const UNDERWATER_ROUTES: Array[int] = [52, 54, 55, 56]
const CAVE_GROUP: int = 24
const CAVES: Array[int] = [101, 102, 103, 104, 105] # Marine Cave's three maps and Terra Cave's two.
const REGICE_MAP := Vector2i(24, 67)
const REGICE_DONE: int = 0x8B1
const REGICE_VARS: Array[int] = [0x403B, 0x403C, 0x403D]
const REGICE_PATH: Array[Vector2i] = [Vector2i(4, 21), Vector2i(5, 21), Vector2i(6, 21), Vector2i(7, 21), Vector2i(8, 21), Vector2i(9, 21),
	Vector2i(10, 21), Vector2i(11, 21), Vector2i(12, 21), Vector2i(12, 22), Vector2i(12, 23), Vector2i(13, 23), Vector2i(13, 24), Vector2i(13, 25),
	Vector2i(13, 26), Vector2i(13, 27), Vector2i(12, 27), Vector2i(12, 28), Vector2i(4, 29), Vector2i(5, 29), Vector2i(6, 29), Vector2i(7, 29),
	Vector2i(8, 29), Vector2i(9, 29), Vector2i(10, 29), Vector2i(11, 29), Vector2i(12, 29), Vector2i(4, 28), Vector2i(4, 27), Vector2i(3, 27),
	Vector2i(3, 26), Vector2i(3, 25), Vector2i(3, 24), Vector2i(3, 23), Vector2i(4, 23), Vector2i(4, 22)]
const REGICE_EXIT := Vector2i(8, 21)
const BIRTH_ISLAND := Vector2i(2, 56)
const ABNORMAL_ROUTES: Array[int] = [114, 115, 116, 118, 105, 125, 127, 129]

var warps: Gen3Warp
var selected_slot: int = -1 # `gSelectedObjectEvent`.
var cycling_frames: int = -1 # `sBikeCyclingTimer`; -1 outside the challenge.
var pressed: int = 0 # The keys that went down this frame.
var _task: Dictionary = {}
var _lottery_clock: int = 0 # The same of Lilycove's lottery machine.
var _pc_clock: int = 0 # The lit screen's flicker, which the script runs past; 0 when still.
var _tidal: Array = [] # The places the S.S. Tidal menu shows, by row.


func rows() -> Dictionary:
	return ROWS


func count_step() -> void: # What each step moves along in FireRed, whatever script it then starts.
	if engine != &"firered":
		return
	Gen3RenewableItems.step(events)
	if events.var_get(0x4025) < 500:
		events.var_set(0x4025, events.var_get(0x4025) + 1)
	_resort_step()
	if _map() == BIRTH_ISLAND:
		events.var_set(0x4026, 0 if events.var_get(0x4026) >= 99 else events.var_get(0x4026) + 1)


func walk() -> String: # The native script Emerald's own step rules start, or none.
	if engine != &"emerald":
		return ""
	if _abnormal_weather_expired():
		return "abnormal_weather_end"
	return "open_regi_entrance" if _regice_path_walked() else ""


func _resort_step() -> void: # Selphy's request lapses after 250 steps.
	if events.var_get(Gen3PartySpecials.VAR_RESORT_MON) == 0:
		return
	events.var_set(Gen3PartySpecials.VAR_RESORT_STEPS, events.var_get(Gen3PartySpecials.VAR_RESORT_STEPS) + 1)
	if events.var_get(Gen3PartySpecials.VAR_RESORT_STEPS) >= 250:
		events.var_set(Gen3PartySpecials.VAR_RESORT_MON, 0xFFFF)
		events.var_set(Gen3PartySpecials.VAR_RESORT_STEPS, 0)


func _abnormal_weather_expired() -> bool:
	var place: int = events.var_get(ABNORMAL_VAR)
	if place == 0:
		return false
	events.var_set(0x4038, events.var_get(0x4038) + 1)
	if events.var_get(0x4038) <= ABNORMAL_STEPS:
		return false
	events.var_set(0x4038, 0)
	var map: Vector2i = _map()
	if map.x == CAVE_GROUP and map.y in CAVES or map.x == 0 and map.y in UNDERWATER_ROUTES:
		events.var_set(VAR_END_ABNORMAL_WEATHER, 1)
		return false
	if map == Vector2i(0, ABNORMAL_MAPS[(place - 1) / 2]):
		return true
	events.var_set(ABNORMAL_VAR, 0)
	return false


func _regice_path_walked() -> bool: # Emerald's lap along the walls of Island Cave, with no cell off it.
	if _map() != REGICE_MAP or events.flag_get(REGICE_DONE) or not events.flag_get(2) or events.flag_get(3):
		return false
	var at: int = REGICE_PATH.find(_player_cell())
	if at < 0:
		events.flag_set(3)
		events.flag_clear(2)
		return false
	events.var_set(REGICE_VARS[at / 16], events.var_get(REGICE_VARS[at / 16]) | 1 << (at % 16))
	return events.var_get(REGICE_VARS[0]) == 0xFFFF and events.var_get(REGICE_VARS[1]) == 0xFFFF \
		and events.var_get(REGICE_VARS[2]) == 0xF and _player_cell() == REGICE_EXIT


func step() -> Array[Dictionary]: # One frame of the camera, door or sound task a special left running.
	requests = []
	if cycling_frames >= 0:
		cycling_frames += 1
	if _pc_clock > 0:
		_flicker_pc()
	if _lottery_clock > 0:
		_flicker_lottery()
	if not _task.is_empty():
		call(_task["method"])
	return requests


func _pc_on() -> void:
	_pc_clock = 1


func _pc_off() -> void:
	_pc_clock = 0
	_light_pc(false)


func _flicker_pc() -> void: # Task_PCTurnOnEffect: lit on the first, third and last change.
	var change: int = _pc_clock / PC_FLICKER_FRAMES
	_pc_clock += 1
	if _pc_clock % PC_FLICKER_FRAMES == 0:
		_light_pc(change & 1 == 0)
	if _pc_clock >= PC_FLICKERS * PC_FLICKER_FRAMES:
		_pc_clock = 0


func _light_pc(lit: bool) -> void:
	var tiles: Array = PC_KANTO if engine == &"firered" else PC_HOENN
	var at: Vector2i = avatar.object().current + PC_CELLS.get(avatar.object().facing, Vector2i.ZERO)
	_grid().set_metatile_id(at.x, at.y, int(tiles[clampi(events.var_get(0x8004), 0, 2)][int(lit)]) | IMPASSABLE)


func _pc_menu() -> void:
	var known: bool = events.flag_get(PC_OWNER_FLAG[engine])
	var cleared: bool = events.flag_get(Gen3PartySpecials.GAME_CLEAR_FLAG[engine])
	var kanto: bool = engine == &"firered"
	var choices: Array = [("BILL'S PC" if kanto else "LANETTE'S PC") if known else "SOMEONE'S PC", "%s's PC" % events.player_name]
	if kanto and (cleared or events.flag_get(Gen3FieldInput.FLAGS[engine]["pokedex"])):
		choices.append("PROF. OAK's PC")
	if cleared:
		choices.append("HALL OF FAME")
	menu(choices + ["LOG OFF"], Rect2i(0, 0, 0, 0))


func _fade_music() -> void: # Overworld_FadeOutMapMusic.
	requests.append({"kind": "fade_music", "speed": 4})


func _start(method: StringName, task: Dictionary) -> void:
	_task = task.merged({"method": method, "clock": 0})
	waits = true


func _end() -> void:
	_task = {}
	avatar.objects.camera.pan = Vector2i.ZERO
	requests.append({"kind": "script_enable"})


func _grid() -> Gen3MapGrid:
	return avatar.objects.camera.grid


func _put(cell: Vector2i, metatile: int) -> void:
	_grid().set_metatile_id(cell.x + Gen3MapGrid.MAP_OFFSET, cell.y + Gen3MapGrid.MAP_OFFSET, metatile)


func _tile(cell: Vector2i) -> int:
	return _grid().metatile_id_at(cell.x + Gen3MapGrid.MAP_OFFSET, cell.y + Gen3MapGrid.MAP_OFFSET)


func _redraw() -> void:
	requests.append({"kind": "redraw_map"})


func _map() -> Vector2i:
	return Vector2i(avatar.objects.camera.group, avatar.objects.camera.number)


func _player_cell() -> Vector2i:
	return avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET


func _dynamic() -> Vector2i:
	return Vector2i(int(warps.dynamic.get("group", -1)), int(warps.dynamic.get("number", -1)))


func _from_outdoors() -> bool: # `IsMapTypeOutdoors(GetLastUsedWarpMapType())`.
	var header: Dictionary = data.world_map_header(int(warps.last.get("group", -1)), int(warps.last.get("number", -1))) if not warps.last.is_empty() else {}
	return int(header.get("map_type", 0)) in OUTDOORS


func _show_person(local_id: int) -> void: # `TryInitLocalObjectEvent`.
	var objects: Gen3ObjectEvents = avatar.objects
	var template: Dictionary = objects.template_by_id(local_id, objects.camera.number, objects.camera.group)
	if not template.is_empty() and not events.flag_get(int(template["flag"])):
		objects.spawn(template, objects.camera.number, objects.camera.group)


func _nothing() -> int:
	return 0


func _not_trendy() -> void:
	result(0)


func _store(id: int, value: int) -> void:
	events.var_set(id, value)


func _is_set(id: int) -> int:
	return int(events.var_get(id) != 0)


func _facing() -> int:
	return avatar.object().facing


func _bike() -> int:
	return 1 if avatar.flags & Gen3PlayerAvatar.Flag.ACRO_BIKE else (2 if avatar.flags & Gen3PlayerAvatar.Flag.MACH_BIKE else 0)


func _swap_bike() -> void:
	events.registered_item = {MACH_BIKE: ACRO_BIKE, ACRO_BIKE: MACH_BIKE}.get(events.registered_item, events.registered_item)


func _force_state(flag: int) -> void:
	avatar.transition(flag)
	if flag == Gen3PlayerAvatar.Flag.MACH_BIKE:
		requests.append({"kind": "music", "name": "cycling"})


func _leave_current() -> void:
	avatar.start_stop_surfing(Gen3ObjectEvents.Direction.NORTH, requests)


func _slot_machine() -> int: # Hoenn's twelve change places with Dewford's trend; Celadon's draw their luck anew each time (`GetRandomSlotMachineId`).
	if engine == &"firered":
		return SLOT_LUCK_KANTO[events.random.next() % SLOT_LUCK_KANTO.size()]
	var place: int = SLOT_ORDER[clampi(events.var_get(0x8004), 0, SLOT_ORDER.size() - 1)]
	return SLOT_LUCK[(Gen3DewfordTrend.new(data, events).seed_number() + place) % SLOT_LUCK.size()]


func _rival_kin() -> void:
	services.strings[0] = "daughter" if events.gender == 0 else "son"


func _id_digit() -> int:
	return (events.trainer_id & 0xFFFF) % 10


func _store_coords() -> void:
	events.var_set(0x8004, _player_cell().x)
	events.var_set(0x8005, _player_cell().y)


func _days() -> int:
	return int(Gen3Clock.local(events)["days"])


func _weeks() -> int:
	return mini(_days() / 7, 9999)


func _pacifidlog_wait() -> int:
	return maxi(7 - (_days() - events.var_get(PACIFIDLOG_DAY)), 0)


func _pacifidlog_set() -> int:
	events.var_set(PACIFIDLOG_DAY, _days())
	return _days()


func _mirage_island() -> int:
	return int(events.party.any(func(mon: Dictionary) -> bool: return int(mon["personality"]) & 0xFFFF == events.var_get(Gen3Clock.VAR_MIRAGE_RND_H)))


func _shoal_tide() -> void: # High from 9 to 15 and from 21 to 3.
	if not _from_outdoors():
		return
	var hour: int = int(Gen3Clock.local(events)["hours"])
	if hour % 12 < 3 or hour % 12 >= 9:
		events.flag_set(SHOAL_TIDE[engine])
	else:
		events.flag_clear(SHOAL_TIDE[engine])


func _board_tidal() -> void:
	events.flag_set(Gen3FieldInput.new(events).flags["cruise"])
	events.var_set(CRUISE_STEPS, 0)


func _cycle_weather(id: int) -> void:
	if not _from_outdoors() and avatar.objects.sprites.weather != null:
		avatar.objects.sprites.weather.set_saved(id)


func _wait_weather() -> void:
	_start(&"_step_weather", {})


func _step_weather() -> void:
	if avatar.objects.sprites.weather == null or avatar.objects.sprites.weather.change_complete:
		_end()


func _ship_key(index: int) -> int:
	events.var_set(0x8004, SHIP_KEYS[engine] + index)
	return int(events.flag_get(SHIP_KEYS[engine] + index))


func _black_glasses() -> int:
	return int(events.flag_get(BLACK_GLASSES[engine]))


func _trick_house(found: bool) -> void:
	events.var_set(0x8004, TRICK_NUGGET[engine])
	if found:
		events.flag_set(TRICK_NUGGET[engine])
	else:
		events.flag_clear(TRICK_NUGGET[engine])


func _mirage_tower() -> void:
	events.flag_clear(0x14E)
	if events.var_get(0x40CB) == 0 and (events.random.next() & 1 != 0 or events.flag_get(0x9D)):
		events.flag_set(0x14E)


func _abnormal_weather() -> void: # Terra Cave's eight places, then Marine Cave's.
	var terra: bool = events.flag_get(0x1BE) or not events.flag_get(0x1BF) and events.random.next() & 1 == 0
	events.var_set(0x4038, 0)
	events.var_set(ABNORMAL_VAR, events.random.next() % 8 + (1 if terra else 9))


func _abnormal_place() -> int:
	var place: int = events.var_get(ABNORMAL_VAR)
	services.strings[0] = "ROUTE %d" % ABNORMAL_ROUTES[clampi((place - 1) / 2, 0, 7)]
	return int(place >= 9)


func _petalburg_slide() -> void:
	sound("unlock")
	_start(&"_step_doors", {"frame": 0})


func _step_doors() -> void:
	if int(_task["clock"]) < PETALBURG_DELAYS[int(_task["frame"])]:
		_task["clock"] = int(_task["clock"]) + 1
		return
	_petalburg_doors(int(_task["frame"]))
	_task["clock"] = 0
	_task["frame"] = int(_task["frame"]) + 1
	if int(_task["frame"]) == PETALBURG_DELAYS.size():
		_end()


func _petalburg_doors(frame: int) -> void:
	var row: Array = PETALBURG_DOORS[clampi(events.var_get(0x8004), 0, 8)]
	for column: int in row.slice(0, -1):
		_put(Vector2i(column, row.back()), PETALBURG_FRAME + frame | IMPASSABLE)
		_put(Vector2i(column, row.back() + 1), PETALBURG_FRAME + 8 + frame | IMPASSABLE)
	_redraw()


func _mauville_switch() -> void:
	for index: int in MAUVILLE_SWITCHES.size():
		_put(MAUVILLE_SWITCHES[index], 0x206 if index == events.var_get(0x8004) else 0x205)


func _mauville_off() -> void:
	for cell: Vector2i in MAUVILLE_SWITCHES:
		_put(cell, 0x206)
	_mauville_beams(false)


func _mauville_beams(toggle: bool) -> void: # Every standing beam falls; [param toggle] also raises the fallen ones.
	for y: int in range(5, 17):
		for x: int in 9:
			var cell := Vector2i(x, y)
			var tile: int = _tile(cell)
			if tile & ~0xB == 0x220:
				_put(cell, tile + 0x10)
			elif MAUVILLE_ON.has(tile):
				_put(cell, int(MAUVILLE_ON[tile]) | (0 if tile in [0x248, 0x249, 0x250] else IMPASSABLE))
			elif toggle:
				_raise_beam(cell, tile)


func _raise_beam(cell: Vector2i, tile: int) -> void:
	if tile & ~0xB == 0x230:
		_put(cell, tile - 0x10 | (IMPASSABLE if tile & 8 else 0))
	elif MAUVILLE_OFF.has(tile):
		_put(cell, int(MAUVILLE_OFF[tile]) | IMPASSABLE)
	elif tile == 0x21A:
		_put(cell, (0x248 if _tile(cell + Vector2i.UP) == 0x240 else 0x249) | IMPASSABLE)


func _sootopolis_ice() -> void:
	for y: int in _grid().height:
		for x: int in _grid().width:
			if Gen3StepCallback.ice_visited(events, Vector2i(x, y)):
				_put(Vector2i(x, y), SOOTOPOLIS_ICE)


func _icefall_ice() -> void:
	for index: int in ICEFALL_CELLS.size():
		if events.flag_get(index + 1):
			_put(ICEFALL_CELLS[index], ICEFALL_ICE)


func _gates() -> void:
	avatar.load_rotating_gates(true)


func _tree() -> int: # `GetObjectEventBerryTreeId(gSelectedObjectEvent)`.
	return avatar.objects.objects[selected_slot].trainer_range if selected_slot >= 0 else 0


func _berry_item() -> int:
	return Gen3Bag.FIRST_BERRY + int(events.berries.record(_tree())["berry"]) - 1


func _berry_tree() -> void:
	events.berries.allow_growth(_tree())
	var tree: Dictionary = events.berries.record(_tree())
	events.var_set(0x8004, int(tree["stage"]))
	events.var_set(0x8005, range(4).filter(func(bit: int) -> bool: return int(tree["watered"]) >> bit & 1 != 0).size())
	events.var_set(0x8006, int(tree["yield"]))
	if int(tree["berry"]) != 0:
		services.strings[0] = services.berry_count_text(_berry_item(), int(tree["yield"]))


func _berry_name() -> void:
	services.strings[0] = String(data.item(_berry_item()).get("name", "")).trim_suffix(" BERRY")


func _berry_count() -> void:
	services.strings[0] = services.berry_count_text(_berry_item(), int(events.berries.record(_tree())["yield"]))


func _berry_pick() -> void:
	events.var_set(0x8004, int(events.bag.add(_berry_item(), int(events.berries.record(_tree())["yield"]))))


func _berry_plant() -> void:
	events.berries.plant(_tree(), events.var_get(0x800E) - Gen3Bag.FIRST_BERRY + 1, Gen3BerryTrees.Stage.PLANTED)
	_berry_tree()


func _berry_remove() -> void:
	events.berries.remove(_tree())


func _berry_water() -> int:
	return int(events.berries.water(_tree()))


func _has_berries() -> int:
	return int(range(Gen3Bag.FIRST_BERRY, Gen3Bag.LAST_BERRY + 1).any(func(item: int) -> bool: return events.bag.has(item, 1)))


func _any_berry() -> int:
	result(_has_berries())
	return _has_berries()


func _water_pose() -> void:
	avatar.objects.set_graphics_id(avatar.object(), avatar.graphics_for(Gen3PlayerAvatar.State.WATERING))
	_start(&"_step_watering", {"poses": WATERING_POSES})


func _step_watering() -> void:
	var player: Gen3ObjectEvents.ObjectEvent = avatar.object()
	if player.held_movement_active and not player.held_movement_finished:
		return
	Gen3ObjectEvents.clear_held_movement(player)
	_task["poses"] = int(_task["poses"]) - 1
	if int(_task["poses"]) >= 0:
		avatar.objects.set_held_movement(player, avatar.action(&"in_place_normal", player.facing))
		return
	avatar.transition(avatar.flags)
	_end()


func _shake_camera() -> void:
	sound("m_strength")
	_shake(Vector2i(events.var_get(0x8005), events.var_get(0x8004)), events.var_get(0x8006), events.var_get(0x8007))


func _offset_camera() -> void:
	avatar.objects.camera.pan = Vector2i(8, 0)


func _shake(pan: Vector2i, count: int, delay: int) -> void:
	_start(&"_step_shake", {"pan": pan, "count": count, "delay": maxi(delay, 1)})


func _step_shake() -> void:
	_task["clock"] = int(_task["clock"]) + 1
	if int(_task["clock"]) < int(_task["delay"]):
		return
	_task["clock"] = 0
	_task["pan"] = -Vector2i(_task["pan"])
	_task["count"] = int(_task["count"]) - 1
	avatar.objects.camera.pan = _task["pan"]
	if int(_task["count"]) <= 0:
		if _task.has("finish"):
			sound(_task["finish"])
		_end()


func _elevator() -> void:
	sound("elevator")
	var floors: int = mini(absi(events.var_get(0x8005) - events.var_get(0x8006)), 8)
	_start(&"_step_shake", {"pan": Vector2i(0, 1), "count": TRIPS[floors], "delay": 3, "finish": "ding_dong"})


func _camera_object(spawned: bool) -> void:
	var objects: Gen3ObjectEvents = avatar.objects
	if not spawned:
		avatar.track_camera()
		objects.remove(LOCALID_CAMERA, _map().y, _map().x)
		return
	var at: Vector2i = _player_cell()
	var slot: int = objects.spawn({"x": at.x, "y": at.y, "kind": 0, "local_id": LOCALID_CAMERA, "graphics_id": 7, "movement_type": 8, "elevation": 3,
		"movement_range_x": 0, "movement_range_y": 0, "trainer_type": 0, "trainer_sight_or_berry_tree_id": 0}, _map().y, _map().x)
	if slot < 0:
		return
	objects.objects[slot].invisible = true
	for object: Gen3ObjectEvents.ObjectEvent in objects.objects:
		if object != null:
			object.tracked_by_camera = object == objects.objects[slot]


func _dept_level() -> int: # 0 to 4 for 1F to 5F, 5 for the roof; another map counts as 1F.
	var at: Vector2i = _dynamic() - Vector2i(DEPT_STORE[engine])
	return at.y if at.x == 0 and at.y >= 0 and at.y <= 5 else 0


func _dept_floor() -> void:
	var level: int = _dept_level()
	events.var_set(VAR_DEPT_FLOOR, 15 if level == 5 else 4 + level)


func _dept_choice() -> int:
	var level: int = _dept_level()
	return 4 - level if level < 5 and _dynamic().x == Vector2i(DEPT_STORE[engine]).x else 0


func _dept_window() -> void:
	_floor_window(VAR_DEPT_FLOOR)


func _floor_window(id: int) -> void:
	requests.append({"kind": "floor_window", "text": Gen3FieldAssets.texts(data, "floors")[clampi(events.var_get(id), 0, 15)]})


func _remove_records() -> void: # The blender's or the link battles'.
	_link_board(false)
	requests.append({"kind": "text_window", "shown": {}})


func _blender_records() -> void: # `ShowBerryBlenderRecordWindow`.
	var words: Gen3Assets = data.gen3_assets(&"berry_blender")
	var said := func(name: String) -> String: return Gen3Text.decode_fixed(data.id, words.bytes(name), 0, words.bytes(name).size())
	var ruby: bool = engine == &"ruby"
	var lines: Array = [[said.call("text_record"), Vector2i(64, 32) if ruby else Vector2i(120, 33), HORIZONTAL_ALIGNMENT_LEFT if ruby else HORIZONTAL_ALIGNMENT_CENTER],
		[said.call("text_players"), Vector2i(64, 72) if ruby else Vector2i(52, 73), HORIZONTAL_ALIGNMENT_LEFT]]
	for index: int in events.blender_records.size():
		var speed: int = events.blender_records[index]
		var at := Vector2i(138, 72 + index * 16) if ruby else Vector2i(188, 73 + index * 16)
		if ruby:
			lines.append([str(speed / 100), at, HORIZONTAL_ALIGNMENT_RIGHT])
		lines.append([" . %02d%s" % [speed % 100, said.call("text_rpm")] if ruby else "%d.%02d%s" % [speed / 100, speed % 100, said.call("text_rpm")], at, HORIZONTAL_ALIGNMENT_LEFT if ruby else HORIZONTAL_ALIGNMENT_RIGHT])
	requests.append({"kind": "text_window", "shown": {"window": Rect2i(7, 4, 16, 12) if ruby else Rect2i(6, 4, 18, 11), "lines": lines}})


func _close_window() -> void:
	requests.append({"kind": "floor_window", "text": ""})


func _elevator_floor() -> void:
	events.var_set(VAR_ELEVATOR_FLOOR, _kanto_floor())


func _kanto_floor() -> int:
	var at: Vector2i = _dynamic()
	match at.x:
		1: return int(FLOORS.get(at.y, at.y - 43 if at.y >= 47 and at.y <= 57 else 4))
		10: return 4 + at.y if at.y <= 4 else 4
		2: return 3 if at.y == 10 else 15
	return 4


func _elevator_choice() -> int: # The row of the floor the lift stands at, with Silph Co.'s seven visible rows.
	var at: Vector2i = _dynamic()
	if at.x == 10:
		return 4 - at.y if at.y <= 4 else 0
	if at.x == 2:
		return int(at.y == 10)
	if at.x != 1 or at.y < 47:
		return {42: 0, 43: 1, 45: 2}.get(at.y, 0) if at.x == 1 else 0
	var row: int = 57 - at.y
	return row - clampi(row - 4, 0, 5)


func _list_menu() -> void:
	var id: int = events.var_get(0x8004)
	if id >= LIST_MENUS.size():
		result(0x7F)
		return
	_scrolling("list_menus", 12, id, LIST_MENUS[id], 57 - _dynamic().y if id == 1 and _dynamic().x == 1 else 0)


func _scroll_menu() -> void:
	var id: int = events.var_get(0x8004)
	if id >= SCROLL_MENUS.size():
		result(0x7F)
		return
	_scrolling("list_menus", 16, id, SCROLL_MENUS[id], 0, Gen3Frontier.beside(data, id))


func _glass_menu() -> void: # Emerald's script asks `ShowScrollableMultichoice` instead, and its own special is empty.
	var texts: Array[String] = Gen3FieldAssets.texts(data, "glass_workshop")
	if not texts.is_empty():
		menu(texts, Rect2i(1, 1, 9, 10), {"visible": 5})


func _scrolling(table: String, width: int, id: int, row: Array, chosen: int, beside: Dictionary = {}) -> void:
	var texts: Array[String] = Gen3FieldAssets.texts(data, table)
	var window: Rect2i = row[2]
	window.size.x = 0 # Both engines measure the longest row.
	menu(texts.slice(id * width, id * width + int(row[1])), window, {"visible": row[0], "default": clampi(chosen, 0, int(row[1]) - 1), "beside": beside})


func _seagallop_places() -> Array[int]: # The places on the page 0x8005 names, without the one the ship is at.
	var here: int = events.var_get(0x8004)
	var later: bool = events.var_get(0x8005) == 1
	var from: int = (5 if here < 5 else 4) if later else 0
	var out: Array[int] = []
	for place: int in range(from, 8):
		if place != here and out.size() < (3 if later else 4):
			out.append(place)
	return out


func _seagallop_menu() -> void:
	var texts: Array[String] = Gen3FieldAssets.texts(data, "seagallop")
	var choices: Array = _seagallop_places().map(func(place: int) -> String: return texts[place])
	var rows_shown: int = choices.size() + 2
	menu(choices + ["OTHER", "EXIT"], Rect2i(18, 3 if rows_shown == 5 else 1, 11, rows_shown * 2))


func _seagallop_choice() -> int:
	var picked: int = events.var_get(Gen3ScriptServices.VAR_RESULT)
	var places: Array[int] = _seagallop_places()
	if picked < places.size():
		return places[picked]
	return SEAGALLOP_MORE if picked == places.size() else 0x7F


func _seagallop_number() -> int:
	var ends: Array[int] = [events.var_get(0x8004), events.var_get(0x8006)]
	for row: Array in [[8, 1], [0, 7], [9, 10], [10, 12]]:
		if row[0] in ends:
			return row[1]
	for row: Array in [[1, 3, 2], [4, 5, 3], [6, 7, 5]]:
		if ends.all(func(place: int) -> bool: return place >= row[0] and place <= row[1]):
			return row[2]
	return 6


func _left_of_sailor() -> int:
	return int(_map() == Vector2i(3, 5) and _player_cell().x < 24)


func _trash_cans() -> void: # The first switch's can, then one beside it; the order of the choices is the cartridge's.
	var first: int = events.random.next() % 15 + 1
	var column: int = (first - 1) % 5
	var near: Array[int] = []
	if first > 5:
		near.append(-5)
	if column < 4:
		near.append(1)
	if first <= 10:
		near.append(5)
	if column > 0:
		near.append(-1)
	events.var_set(0x8004, first)
	events.var_set(0x8005, first + near[events.random.next() % near.size()])


func _cycling_begin() -> void:
	cycling_frames = 0
	avatar.bike.cycling_challenge = true
	avatar.bike.cycling_collisions = 0


func _cycling_finish() -> void:
	var frames: int = cycling_frames
	var collisions: int = avatar.bike.cycling_collisions
	stop_cycling()
	_cycling_results(frames, collisions)
	var record: int = events.var_get(CYCLING_TIME_H) << 16 | events.var_get(CYCLING_TIME_L)
	if record == 0 or record > frames:
		events.var_set(CYCLING_TIME_L, frames)
		events.var_set(CYCLING_TIME_H, frames >> 16)
		events.var_set(CYCLING_COLLISIONS, collisions)


func stop_cycling() -> void: # `ResetCyclingRoadChallengeData`, on every map load too.
	cycling_frames = -1
	avatar.bike.cycling_challenge = false
	avatar.bike.cycling_collisions = 0


func _cycling_record() -> int:
	var record: int = events.var_get(CYCLING_TIME_H) << 16 | events.var_get(CYCLING_TIME_L)
	if record != 0:
		_cycling_results(record, events.var_get(CYCLING_COLLISIONS))
	return int(record != 0)


func _cycling_results(frames: int, collisions: int) -> void: # `DetermineCyclingRoadResults`: up to five points each for collisions and time.
	services.strings[0] = "%d times" % collisions if collisions < 100 else "99 times +"
	services.strings[1] = "%2d.%02d seconds" % [frames / 60, frames % 60 * 100 / 60] if frames < 3600 else "1 minute +"
	var points: int = 0
	for limit: int in [1, 4, 10, 20, 100]:
		points += int(collisions < limit)
	for limit: int in [11, 16, 21, 41, 60]:
		points += int(frames / 60 < limit)
	result(points)


func _cycling_state() -> void:
	if Vector2i(int(warps.last.get("group", -1)), int(warps.last.get("number", -1))) != CYCLING_ENTRANCE and events.var_get(CYCLING_STATE) in [2, 3]:
		events.var_set(CYCLING_STATE, 0)
		events.saved_music = 0


func _television(metatile: int) -> void:
	for y: int in _grid().height:
		for x: int in _grid().width:
			if _grid().behavior_at(x, y) & 0xFF == MB_TELEVISION:
				_grid().set_metatile_id(x, y, metatile | IMPASSABLE)
	_redraw()


func _mom_or_dad() -> void:
	if _map() == LITTLEROOT_HOUSES[events.gender]:
		events.var_set(0x4003, 1)
	var kept: int = events.var_get(0x4003)
	if kept == 0:
		kept = 1 if events.random.next() % 2 != 0 else 2
		events.var_set(0x4003, kept)
	services.strings[0] = "MOM" if kept == 1 or kept > 2 and kept % 2 == 0 else "DAD"


func _wing_flaps() -> void:
	sound("m_wing_attack")
	_task = {"method": &"_step_flaps", "clock": 0, "left": events.var_get(0x8004) - 1, "delay": maxi(events.var_get(0x8005), 1)}


func _step_flaps() -> void:
	if int(_task["left"]) <= 0:
		_task = {}
		return
	_task["clock"] = int(_task["clock"]) + 1
	if int(_task["clock"]) == int(_task["delay"]):
		_task["clock"] = 0
		_task["left"] = int(_task["left"]) - 1
		sound("m_wing_attack")


func _can_pay() -> int:
	return int(events.bag.money >= events.var_get(0x8005))


func _pay() -> void:
	events.bag.remove_money(events.var_get(0x8005))


func _fan_bit(member: int) -> int: # FireRed keeps its members in the high byte that the others number from 8.
	return 1 << (member + 8 if engine == &"firered" else member)


func _fan_members() -> Array:
	return range(8) if engine == &"firered" else range(8, 16)


func _fan_word() -> int:
	return events.var_get(FAN_VARS[engine][0])


func _fans() -> int:
	return _fan_members().filter(func(member: int) -> bool: return _fan_word() & _fan_bit(member) != 0).size()


func _is_fan() -> int:
	return int(_fan_word() & _fan_bit(events.var_get(0x8004)) != 0)


func _fan_idol() -> void:
	var member: int = events.var_get(0x8004)
	services.strings[0] = KANTO_FAN_NAMES.get(member, events.rival_name) if engine == &"firered" else FAN_NAMES.get(member, "WALLACE")


func _gain_fan() -> int:
	var word: int = _fan_word()
	var count: int = word & 0x7F
	if events.var_get(FAN_VARS[engine][2]) != 2:
		return count
	count += FAN_COUNTS[events.var_get(0x8004) & 3]
	if count > 19:
		count = 20 if _fans() >= 3 else 0
		if count == 0:
			_flip_fan(false)
	events.var_set(FAN_VARS[engine][0], _fan_word() & ~0x7F | count)
	return count


func _flip_fan(leaving: bool) -> void: # A coin for each member in turn, else the last one that could change.
	var able: Array = _fan_members().filter(func(member: int) -> bool: return (_fan_word() & _fan_bit(member) != 0) == leaving)
	var chosen: int = able.back()
	for member: int in able:
		if events.random.next() & 1 != 0:
			chosen = member
			break
	events.var_set(FAN_VARS[engine][0], _fan_word() ^ _fan_bit(chosen))


func _lose_fans() -> void:
	var hours: int = int(events.play_time["hours"])
	var timer: int = FAN_VARS[engine][1]
	if hours >= Gen3Game.MOST_HOURS:
		return
	for attempt: int in 8:
		if _fans() < 5:
			events.var_set(timer, hours)
			return
		if hours - events.var_get(timer) < 12:
			return
		_flip_fan(true)
		events.var_set(timer, events.var_get(timer) + 12)


func _first_fans() -> void:
	if _fan_word() & 0x80 != 0:
		return
	var word: int = _fan_word() | 0x80
	for member: int in FIRST_FANS[engine]:
		word |= _fan_bit(member)
	events.var_set(FAN_VARS[engine][0], word)
	events.var_set(FAN_VARS[engine][1], int(events.play_time["hours"]))
	for flag: int in FAN_HIDERS[engine]:
		events.flag_clear(flag)
	events.var_set(FAN_VARS[engine][2], 1)


func _fame_row() -> Dictionary:
	return events.fame_checker.get_or_add(events.var_get(0x8004), {"state": 0, "texts": 0})


func _fame_text() -> void:
	if events.var_get(0x8004) < 16 and events.var_get(0x8005) < 6:
		_fame_row()["texts"] = int(_fame_row()["texts"]) | 1 << events.var_get(0x8005)
		events.var_set(0x8005, 1)
		_fame_state()


func _fame_state() -> void: # Unknown 0, a silhouette 1, in colour 2; it never goes back.
	if events.var_get(0x8004) < 16 and events.var_get(0x8005) < 3:
		_fame_row()["state"] = maxi(int(_fame_row()["state"]), events.var_get(0x8005))


func _lorelei_dolls() -> void:
	for index: int in mini(int(events.stats.get(Gen3FieldInput.GAME_STAT_ENTERED_HOF, 0)) / 25, 8):
		events.flag_clear(DOLL_FLAGS + index)


func _brag_flags() -> int:
	var bits: int = 0
	var stats: Array[int] = [Gen3FieldInput.GAME_STAT_ENTERED_HOF, Gen3Daycare.STAT_HATCHED_EGGS, 23]
	for index: int in stats.size():
		var value: int = mini(int(events.stats.get(stats[index], 0)), 0xFFFF)
		events.var_set(0x8004 + index, value)
		bits |= int(value != 0) << index
	return bits


func white_out_loss() -> int: # FireRed's `ComputeWhiteOutMoneyLoss`; the others halve the purse.
	if engine != &"firered":
		return events.bag.money / 2
	var badges: int = range(8).filter(func(index: int) -> bool: return events.flag_get(FIRST_BADGE[engine] + index)).size()
	var level: int = events.party.map(func(mon: Dictionary) -> int: return int(mon["level"]) if not bool(mon["egg"]) else 0).max()
	return mini(level * 4 * LOSS_BY_BADGES[badges], events.bag.money)


func _white_out_loss() -> void:
	services.strings[0] = str(white_out_loss())


func _mart_clerk() -> int:
	return 3 if engine == &"firered" and _map() == Vector2i(6, 3) else 1


func _deoxys_triangle() -> void: # `Task_DoDeoxysTriangleInteraction`: too many steps since the last touch start it again.
	if events.flag_get(FLAG_DEOXYS_AWAKE):
		result(3)
		return
	var stage: int = events.var_get(0x403E)
	var late: bool = stage != 0 and DEOXYS_STEPS[stage - 1] < events.var_get(0x4026)
	events.var_set(0x4026, 0)
	if stage == 10 and not late:
		events.flag_set(FLAG_DEOXYS_AWAKE)
		result(2)
		return
	stage = 0 if late else stage + 1
	events.var_set(0x403E, stage)
	_paint_deoxys_rock()
	result(int(not late))
	var rock: Gen3ObjectEvents.ObjectEvent = avatar.objects.by_identity(1, _map().y, _map().x)
	sound("m_confuse_ray" if late else "deoxys_move" if engine == &"firered" else "rg_deoxys_move")
	_start(&"_slide_rock", {"rock": rock, "to": DEOXYS_CELLS[stage], "left": 60 if late else 5, "at": rock.pixel_position * 16 if rock != null else Vector2i.ZERO})
	_task["speed"] = ((Vector2i(_task["to"]) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET) * 256 - Vector2i(_task["at"])) / int(_task["left"])


func _paint_deoxys_rock() -> void: # `SetDeoxysTrianglePalette`: redder with every stage.
	var rock: Gen3ObjectEvents.ObjectEvent = avatar.objects.by_identity(1, _map().y, _map().x)
	var colors: PackedByteArray = data.gen3_assets(&"field").bytes("deoxys_rock")
	if rock != null:
		avatar.objects.sprites.palette.load(colors.slice(events.var_get(0x403E) * 32, events.var_get(0x403E) * 32 + 8), Gen3Palette.OBJ_OFFSET + rock.palette_num * 16)


func _slide_rock() -> void: # `Task_MoveDeoxysRock_Step`, in sixteenths of a pixel.
	var rock: Gen3ObjectEvents.ObjectEvent = _task["rock"]
	if int(_task["left"]) > 0 and rock != null:
		_task["left"] = int(_task["left"]) - 1
		_task["at"] = Vector2i(_task["at"]) + Vector2i(_task["speed"])
		rock.pixel_position = Vector2i(_task["at"]) / 16
		return
	avatar.objects.set_template_coords(1, _task["to"])
	if rock != null:
		Gen3ObjectEvents.move_to_map_coords(rock, Vector2i(_task["to"]) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET)
	_end()


func _lottery_on() -> void:
	_lottery_clock = 1


func _flicker_lottery() -> void: # `Task_LotteryCornerComputerEffect`: five changes, so that it stays lit.
	if _lottery_clock % PC_FLICKER_FRAMES == 0:
		_light_lottery(_lottery_clock / PC_FLICKER_FRAMES & 1 == 1)
	_lottery_clock = 0 if _lottery_clock >= PC_FLICKERS * PC_FLICKER_FRAMES else _lottery_clock + 1


func _light_lottery(lit: bool) -> void:
	for row: int in 2:
		_put(LOTTERY_CELL + Vector2i(0, row), LOTTERY_TILES[int(lit)][row] | IMPASSABLE)
	_redraw()


func _feeder_in_front() -> void: # Whose block's name goes to `STR_VAR_1`.
	var index: int = events.feeders.in_front(avatar.objects.camera.number, avatar.object().current + Gen3FieldCamera.DIRECTIONS[_facing()])
	if index >= 0:
		services.strings[0] = Gen3Pokeblocks.new(data, events).title(int(events.feeders.block(index)[Gen3Pokeblocks.COLOR]))
	result(index & 0xFFFF)


func _absent(answer: int) -> int: # What a feature this port does not have answers so that its script takes the quiet way out.
	result(answer)
	return answer


func _tidal_menu() -> void: # `CreateLilycoveSSTidalMultichoice`: 0x8004 is 1 when a new ticket is being shown off.
	var showing: bool = events.var_get(0x8004) == 1
	_tidal = [] if showing else [0]
	if not showing and events.flag_get(FLAG_MET_SCOTT):
		_tidal.append(1)
	for row: Array in TIDAL_TICKETS:
		if not events.bag.has(row[1], 1) or not events.flag_get(row[2]) or showing and events.flag_get(row[3]):
			continue
		_tidal.append(row[0])
		if showing:
			events.flag_set(row[3])
	_tidal.append(6)
	menu(_tidal.map(func(place: int) -> String: return TIDAL_PLACES[place]), Rect2i(28, maxi(6 - _tidal.size(), 0) * 2, 0, 0), {"default": _tidal.size() - 1})


func _tidal_choice() -> void:
	var row: int = events.var_get(Gen3ScriptServices.VAR_RESULT)
	if row < _tidal.size():
		result(_tidal[row])


func _pokenav_menu() -> void:
	menu(["POKéDEX", "POKéMON", "BAG", "POKéNAV", events.player_name, "SAVE", "OPTION", "EXIT"], Rect2i(22, 0, 0, 0))


func _say() -> void:
	requests.append({"kind": "message", "mode": "message", "color": 3, "text": services.field_text})


func _rating() -> void: # Every ten caught another line; the last is for a complete regional Pokédex.
	var lines: Array[String] = Gen3FieldAssets.texts(data, "dex_ratings")
	var count: int = events.var_get(0x8004)
	var line: int = count / 10
	if engine == &"firered":
		result(int(count >= 150 and (count > 150 or not events.dex_caught.has(151))))
		line = lines.size() - 1 if events.var_get(Gen3ScriptServices.VAR_RESULT) == 1 else mini(line, lines.size() - 2)
	elif count >= 200:
		var mythical: int = int(events.dex_caught.has(385)) + int(events.dex_caught.has(386))
		line = lines.size() - 1 if count - mythical >= 200 else lines.size() - 2
	services.field_text = lines[line]
	_say()


func _register_trainer() -> void:
	events.registered_trainers[events.var_get(0x8004)] = true


func _trainer_registered() -> int:
	return int(events.registered_trainers.has(events.var_get(0x8004)))


func _cable_car_warp() -> void:
	warps.destination = Gen3Warp.record(19, 0 if events.var_get(0x8004) != 0 else 1, -1, 6, 4)


func _ride() -> void: # The scene in between is not drawn.
	requests.append({"kind": "scene_warp"})
	waits = true


func _ferry() -> void:
	var row: Array = FERRY_STOPS[clampi(events.var_get(0x8006), 0, FERRY_STOPS.size() - 1)]
	warps.destination = Gen3Warp.record(row[0], row[1], -1, row[2], row[3])
	_ride()


func _ship_leaves() -> void:
	sound("ss_anne_horn")
	_start(&"_step_shake", {"pan": Vector2i.ZERO, "count": 1, "delay": 50})


func _counter(kind: String, shown: bool) -> void:
	requests.append({"kind": kind, "shown": shown})


func _rankings() -> void:
	_counter("crush_board", true)
	_start(&"_step_rankings", {})


func _step_rankings() -> void:
	if pressed & (A_BUTTON | B_BUTTON) and int(_task["clock"]) > 0:
		_counter("crush_board", false)
		_end()
	else:
		_task["clock"] = 1


func _link_board(shown: bool) -> void:
	requests.append({"kind": "link_board", "shown": shown})


func _await_link() -> void: # `Task_LinkupAwaitConnection` with no cable plugged in: only B ends it.
	result(0)
	_start(&"_step_link", {})


func _step_link() -> void:
	_task["clock"] = int(_task["clock"]) + 1
	if int(_task["clock"]) > LINK_OPENS and pressed & B_BUTTON:
		result(LINKUP_FAILED)
		_end()


func _braille_wait() -> void: # Regice's door in Ruby and Sapphire opens for two minutes without a button.
	_start(&"_step_braille", {"left": BRAILLE_WAIT_FRAMES})


func _step_braille() -> void:
	_task["left"] = int(_task["left"]) - 1
	if pressed != 0:
		_task = {}
		requests.append({"kind": "close_message"})
		requests.append({"kind": "script_stop"})
	elif int(_task["left"]) == 0:
		_task = {}
		requests.append({"kind": "close_message"})
		requests.append({"kind": "script", "offset": data.world_native_script_offset("open_regice_chamber")})


func _no_decorations() -> void:
	result(int(events.decorations.is_empty()))


func _dress_lady() -> void: # The favor lady's clothes; only the contest lady brings a Pokémon.
	_store(VAR_OBJECT_LOOK, LADY_LOOK)
	result(0)


func _trendy_phrase() -> void:
	services.strings[0] = Gen3DewfordTrend.new(data, events).text(events.var_get(0x8004))


func _trend_boring() -> void:
	result(int(Gen3DewfordTrend.new(data, events).boring()))


func _trend_painting() -> void:
	result(Gen3DewfordTrend.new(data, events).painting())


func _deep_link() -> void: # `BufferDeepLinkPhrase`: what a man in Dewford's hall ties the phrase to.
	var chat := Gen3EasyChat.new(data, events)
	services.strings[1] = chat.text(chat.random_word(Gen3DewfordTrend.HOBBIES if events.random.next() & 1 != 0 else Gen3DewfordTrend.LIFESTYLE))


func _say_phrase() -> void:
	services.field_text = Gen3EasyChatPhrases.new(data, events).message(events.var_get(0x8004))
	_say()
