class_name Gen4FieldFlags
extends RefCounted
## The flags and variables the field itself reads and writes (`system_flags.c`, `system_vars.c`). Diamond, Pearl and
## Platinum agree on them all; HeartGold and SoulSilver moved a few.

const BAG: int = 0x960 ## `FLAG_BAG_ACQUIRED`; HeartGold has one for each pocket it fills.
const CLEARED: int = 0x964 ## `FLAG_GAME_COMPLETED`
const PARTNER: int = 0x961 ## A trainer walks along.
const STRENGTH: int = 0x962
const STEP: int = 0x965
const CLUB: int = 0x966 ## The Pokémon Communication Club is open.
const SAFARI: int = 0x967
const VS_SEEKER_USED: int = 0x96D
const PAL_PARK: int = 0x979 ## Sinnoh's; [constant PARKS] has every family's.
const CYCLING_ROAD: int = 0x994
const GATE_BIKE: int = 0x996
const VILLA_FURNITURE: int = 0x997 ## Platinum's, a flag for each of the twenty pieces.
const VILLA_VISITOR_INSIDE: int = 0x9AB
const VILLA_VISITOR_OUTSIDE: int = 0x9AC
const FLY_POINTS: int = 0x9B0 ## `FLAG_FIRST_ARRIVAL_*`
const COSTUME: int = 0x969 ## HeartGold's Rocket uniform.
const LIGHTHOUSE: int = 0x96A ## HeartGold's: the Pokémon of Olivine's shines again.
const NO_SURF_SONG: int = 0x99A ## HeartGold's.
const HIDEOUT_CLEARED: int = 0xCA ## HeartGold's `FLAG_ROCKET_HIDEOUT_CLEARED`.
const DAILY: Array[int] = [0xAA0, 0xB60]
const LOCAL_FLAGS: int = 0x40 ## Cleared by every change of map, with the variables below.
const LOCAL_VARS: Array[int] = [0x4000, 0x4020]

const VAR_STARTER: int = 0x4030
const VAR_VS_SEEKER_CHARGE: int = 0x4033
const VAR_VS_SEEKER_STEPS: int = 0x4034
const VAR_HIDDEN_PLACES: int = 0x4036 ## Full Moon Island, New Moon Island, Spring Path, Seabreak Path.
const VAR_AMITY_STEPS: int = 0x403A
const VAR_DEADLINE: int = 0x403B ## Days left to bring the newspaper what it asked for.
const VAR_LOTTERY: int = 0x403C ## Two halves.
const VAR_SPIRITOMB: int = 0x403E
const VAR_PARTNER: int = 0x403F
const VAR_BONUS_WINS: int = 0x4040
const VAR_DAILY_LEVEL: int = 0x4041
const VAR_STORE_VISITS: int = 0x4042
const VAR_VILLA_VISITOR: int = 0x404E ## Platinum's, 255 for nobody.
const VAR_VILLA_VISITOR_SAYS: int = 0x405A
const HIDDEN_PLACE_MARKS: Array[int] = [0x0208, 0x0229, 0x0312, 0x1028]
const SPRING_PATH: int = 2
const SEABREAK_PATH: int = 3
const JOHTO_MARKS: Array[int] = [0x6208, 0xF229, 0x0382, 0x1228] ## HeartGold's for the same variables, of which it uses two.
const NO_TREE: int = 0 ## The antenna that looked like one is gone from Mahogany.
const LOW_LAKE: int = 1

const PARKS: Dictionary[StringName, int] = {&"diamond": PAL_PARK, &"platinum": PAL_PARK, &"heartgold": 0x971}
const FLASH: Dictionary[StringName, int] = {&"diamond": 0x97A, &"platinum": 0x97A, &"heartgold": 0x973}
const DEFOG: Dictionary[StringName, int] = {&"diamond": 0x97B, &"platinum": 0x97B, &"heartgold": 0x974}
const VAR_FRIENDSHIP_STEPS: Dictionary[StringName, int] = {&"diamond": 0x404A, &"platinum": 0x404A, &"heartgold": 0x404B}
const HIDDEN_ITEMS: Dictionary[StringName, int] = {&"diamond": 0x2DA, &"platinum": 0x2DA, &"heartgold": 0x320}
const FIRST_MAGIKARP: int = 56150 ## HeartGold's size to beat; Sinnoh's first script writes its own.


static func start(state: Gen4State, johto: bool) -> void: ## `StartNewSave`, HeartGold's `NewGame_InitSaveData`: no script gives the bag.
	state.set_flag(BAG, true)
	if johto:
		state.set_variable(Gen4ScriptMoves.VAR_SIZE, FIRST_MAGIKARP)


static func clear_local(state: Gen4State) -> void: ## `FieldSystem_ClearLocalFlags`
	for id: int in LOCAL_FLAGS:
		state.set_flag(id, false)
	for id: int in range(LOCAL_VARS[0], LOCAL_VARS[1]):
		state.set_variable(id, 0)


static func clear_daily(state: Gen4State) -> void:
	for id: int in range(DAILY[0], DAILY[1]):
		state.set_flag(id, false)


static func place_revealed(state: Gen4State, which: int) -> bool: ## `SystemVars_CheckHiddenLocation`
	return state.variable(VAR_HIDDEN_PLACES + which) == _marks(state)[which]


static func reveal_place(state: Gen4State, which: int, shown: bool) -> void:
	state.set_variable(VAR_HIDDEN_PLACES + which, _marks(state)[which] if shown else 0)


static func _marks(state: Gen4State) -> Array[int]:
	return JOHTO_MARKS if Gen4Layout.family(state.game) == &"heartgold" else HIDDEN_PLACE_MARKS
