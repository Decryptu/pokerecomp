class_name Gen4TakeoverPage
extends NdsTakeoverPage

## Generation 4's battles that a mod may take over, which [Gen4Battle] settles.

const KEPT: int = Gen4BattleIds.BATTLE_TYPE_LINK | Gen4BattleIds.BATTLE_TYPE_SAFARI | Gen4BattleIds.BATTLE_TYPE_FRONTIER | Gen4BattleIds.BATTLE_TYPE_PAL_PARK \
	| Gen4BattleIds.BATTLE_TYPE_CATCH_TUTORIAL | Gen4BattleIds.BATTLE_TYPE_AI | Gen4BattleIds.BATTLE_TYPE_BUG_CONTEST ## Battles with rules of their own stay the cartridge's.
const OUTCOMES: Dictionary[StringName, int] = {&"won": Gen4BattleIds.BATTLE_RESULT_WIN, &"lost": Gen4BattleIds.BATTLE_RESULT_LOSE, &"ran": Gen4BattleIds.BATTLE_RESULT_PLAYER_FLED}

var battle: Gen4Battle


static func of(game_data: GameData, setup: Dictionary) -> Gen4TakeoverPage: ## Null where no mod takes the fight.
	if not Gen2ModHost.has_battle_takeovers() or int(setup["type"]) & KEPT != 0 or int(setup.get("status", 0)) & Gen4BattleSetup.FIRST_BATTLE != 0:
		return null
	var told: Dictionary = summary(game_data, setup, Gen4BattleMods.kind(setup), int(setup.get("trainer_a", 0)), int(setup.get("map_header", 0)))
	var fight: Node = claim(told)
	return null if fight == null else Gen4TakeoverPage.new(game_data, told, Gen4Battle.new(game_data, setup), fight)


func _init(game_data: GameData, told: Dictionary, fought: Gen4Battle, fight: Node) -> void:
	battle = fought
	super(game_data, told, battle.parties, fight)


func _battle() -> RefCounted:
	return battle


func _worth(outcome: StringName, seen: Array, grown: Array) -> Dictionary:
	battle.settle(OUTCOMES[outcome], seen, grown)
	return battle.results
