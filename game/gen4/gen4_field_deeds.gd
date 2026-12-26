class_name Gen4FieldDeeds
extends RefCounted
## The deeds the field and its battles count among [Gen4FieldRecords] (`encounter.c`, `player_move.c`, `fishing.c`,
## `field_control.c`, `daycare.c`). The Rankings Machines show them, and Platinum's villa sells some furniture by them.

enum Deed { STEP, WILD_BATTLE, TRAINER_BATTLE, FISH, HATCHED, DAY_CARE, FISH_LOST, MUD, BOULDER }
enum Event { WON_WILD, NEARBY_CAUGHT, FAR_CAUGHT, WON_TRAINER, HATCHED }

const RECORDS: Dictionary[StringName, Array] = {
	&"diamond": [5, 7, 8, 10, 11, 40, 73, Gen4BattleIds.NOT_COUNTED, Gen4BattleIds.NOT_COUNTED],
	&"platinum": [0, 7, 8, 10, 11, 40, 100, 56, 55],
	&"heartgold": [0, 8, 9, 11, 12, 41, 101, Gen4BattleIds.NOT_COUNTED, Gen4BattleIds.NOT_COUNTED],
}
const SCORES: Dictionary[StringName, Array] = {&"diamond": [8, 9, 10, 11, 15], &"platinum": [8, 9, 10, 11, 15], &"heartgold": [9, 10, 11, 12, 15]}
const SMALL_GAME: Array[StringName] = [&"wild", &"roamer", &"wild_with_partner"] ## Whose defeat counts.


static func did(state: Gen4State, family: StringName, deed: Deed) -> void:
	var record: int = RECORDS[family][deed]
	if record != Gen4BattleIds.NOT_COUNTED:
		Gen4FieldRecords.add(state, record)


static func scored(state: Gen4State, family: StringName, event: Event) -> void:
	Gen4FieldRecords.score(state, family, SCORES[family][event])


static func battled(state: Gen4State, results: Dictionary) -> void: ## What the battle itself counted, frontiers included.
	var counted: Dictionary = results.get("records", {})
	for record: int in counted:
		Gen4FieldRecords.add(state, record, counted[record])


static func begun(state: Gen4State, family: StringName, setup: Dictionary) -> void: ## Not the lesson in catching.
	var type: int = setup["type"]
	if type & Gen4BattleSetup.TYPE.trainer != 0:
		did(state, family, Deed.TRAINER_BATTLE)
	elif type != Gen4BattleSetup.TYPE.tutorial:
		did(state, family, Deed.WILD_BATTLE)


static func ended(files: Gen4Files, state: Gen4State, family: StringName, setup: Dictionary, results: Dictionary) -> void: ## `UpdateGameRecords`
	battled(state, results)
	var type: int = setup["type"]
	var outcome: int = int(results.get("outcome", 0))
	if outcome == Gen4BattleIds.BATTLE_RESULT_WIN:
		if type & Gen4BattleSetup.TYPE.trainer != 0:
			scored(state, family, Event.WON_TRAINER)
		elif SMALL_GAME.any(func(kind: StringName) -> bool: return type == Gen4BattleSetup.TYPE[kind]):
			scored(state, family, Event.WON_WILD)
	elif outcome == Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON and type & (Gen4BattleSetup.TYPE.bug_contest | Gen4BattleSetup.TYPE.tutorial) == 0:
		var species: int = int((setup["enemy"] as Array)[0].species) ## The first foe's, whichever of two was caught.
		scored(state, family, Event.NEARBY_CAUGHT if Gen4FieldRecords.nearby(files, species) else Event.FAR_CAUGHT)
