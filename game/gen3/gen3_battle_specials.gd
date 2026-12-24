class_name Gen3BattleSpecials
extends Gen3Specials # battle_setup.c's battles that scripts begin and carry on from, and the starter's bag.

const ROWS: Dictionary = {
	"CreateEnemyEventMon": [&"_event_mon"], "BattleSetup_StartLatiBattle": [&"_begin", "legendary"],
	"BattleSetup_StartLegendaryBattle": [&"_begin", "legendary"], "StartRegiBattle": [&"_begin", "regi"],
	"StartGroudonKyogreBattle": [&"_begin", "legendary"], "StartMarowakBattle": [&"_ghost"],
	"StartOldManTutorialBattle": [&"_tutorial", "old_man", 13], "StartWallyTutorialBattle": [&"_tutorial", "wally", 280],
	"ChooseStarter": [&"_choose_starter"], "DoSpecialTrainerBattle": [&"_special_trainer"],
}
const MUSIC: Dictionary = { # By national species, where the battle does not take the wild theme.
	&"ruby": {377: 0x1CE, 378: 0x1CE, 379: 0x1CE, 382: 0x1CF, 383: 0x1CF},
	&"firered": {150: 0x154, 386: 0x153, 144: 0x155, 145: 0x155, 146: 0x155, 249: 0x155, 250: 0x155},
	&"emerald": {377: 0x1DF, 378: 0x1DF, 379: 0x1DF, 382: 0x1E0, 383: 0x1E0, 384: 0x1D6, 386: 0x227, 249: 0x229, 250: 0x229, 151: 0x1D8},
}
const FIRST_FOE: Dictionary = {&"ruby": 261, &"emerald": 263}
const FIRST_FOE_LEVEL: int = 2
const STARTER_LEVEL: int = 5
const SILPH_SCOPE: int = 0x167
const MAROWAK: Dictionary = {"species": 105, "level": 30, "item": 0, "gender": 1, "nature": 12, "iv": 31}
const STEVEN: String = "steven"
const STEVEN_BATTLE: int = 8 # `SPECIAL_BATTLE_STEVEN`.
const HALL_BATTLES: Array[int] = [0, 3, 4, 5, 6, 7, 9, 10] # Those of the Frontier's halls: the Tower, the Dome, the Palace, the Arena, the Factory, the Pike's two and the Pyramid's top.
const TOWER: String = "tower"
const SAFE_STYLES: Array[String] = ["first", "old_man", "wally", STEVEN, TOWER] # Losing these does not black out, or leaves it to the script.

var enemy: Dictionary = {} # `gEnemyParty[0]` as a script left it: national species, level, item.
var style: String = "" # The battle under way, empty for none of these.
var battle: Gen3TrainerBattle
var tower: Gen3Facility


func rows() -> Dictionary:
	return ROWS


func set_wild(species: int, level: int, item: int) -> void: # `CreateScriptedWildMon`.
	enemy = {"species": services.species(species), "level": level, "item": item}


func _event_mon() -> void:
	set_wild(events.var_get(0x8004), events.var_get(0x8005), events.var_get(0x8006))
	enemy["fateful"] = true


func begin(name: String) -> Dictionary:
	style = name
	var row: Dictionary = enemy.merged({"kind": "wild_battle", "scripted": true, "style": name})
	var music: int = MUSIC[engine].get(int(enemy["species"]), 0)
	if music != 0:
		row["music"] = music
	return row


func _begin(name: String) -> void:
	requests.append(begin(name))
	waits = true


func _ghost() -> void:
	if events.bag.has(SILPH_SCOPE, 1):
		enemy = MAROWAK.duplicate()
	_begin("ghost_unveiled" if events.bag.has(SILPH_SCOPE, 1) else "ghost")


func _tutorial(name: String, species: int) -> void:
	enemy = {"species": species, "level": 5, "item": 0, "gender": 0}
	_begin(name)


func _special_trainer() -> void: # `DoSpecialTrainerBattle`, of whose kinds the one beside Steven and the halls' are fought.
	if engine != &"firered" and events.var_get(0x8004) in (HALL_BATTLES if engine == &"emerald" else HALL_BATTLES.slice(0, 1)):
		requests.append(begin_tower(tower.opponent()))
		waits = true
		return
	if engine != &"emerald" or events.var_get(0x8004) != STEVEN_BATTLE:
		requests.append({"kind": "unsupported_special", "name": "DoSpecialTrainerBattle"})
		return
	for side: int in 2:
		var foe: Dictionary = data.world_script_instruction(data.world_native_script_offset("steven_foe_" + "ab"[side]))
		battle.configure(foe["operands"], int(foe["next_offset"]), side)
	style = STEVEN
	requests.append(battle.begin(2).merged({"style": STEVEN}))
	waits = true


func begin_tower(opponent: Dictionary) -> Dictionary: # Somebody `gTrainers` has no row for, whom [Gen3BattleSetup] puts in the battle.
	if engine != &"emerald": # The Frontier goes on asking by its number who was fought.
		battle.reset_opponents()
	style = TOWER
	return {"kind": "trainer_battle", "style": TOWER, "opponent": opponent}


func _choose_starter() -> void:
	screen("ChooseStarter")


func starter_chosen(index: int) -> Dictionary: # `CB2_GiveStarter`, then the battle that follows at once.
	events.var_set(Gen3PartySpecials.VAR_STARTER_MON[engine], index)
	var chosen: Dictionary = Gen3PartySpecials.starter(data, Gen3PartySpecials.STARTERS[engine][index])
	services.give(Gen3Mon.create(data, chosen["species"], chosen["level"], events.random, {"ot_id": events.trainer_id,
		"ot_name": events.player_name, "ot_gender": events.gender, "met_location": map_section()}))
	enemy = {"species": FIRST_FOE[engine], "level": FIRST_FOE_LEVEL, "item": 0}
	return begin("first")


func finish(outcome: int) -> bool: # Whether the script goes on; false for a loss that blacks out.
	var ended: String = style
	style = ""
	if ended in SAFE_STYLES:
		return true
	if outcome in [Gen3TrainerBattle.Outcome.LOST, Gen3TrainerBattle.Outcome.DREW]:
		return false
	if ended.begins_with("ghost"):
		result(int(outcome != Gen3TrainerBattle.Outcome.WON))
	return true
