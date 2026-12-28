class_name Gen5TakeoverPage
extends NdsTakeoverPage
## Generation 5's battles that a mod may take over, which a fresh [Gen5Battle] settles.

const OWN_RULES: Array[String] = ["partner", "demo", "dream_ball", "film"] ## Battles with these stay the cartridge's.
const OUTCOMES: Dictionary[StringName, String] = {&"won": Gen5Battle.VICTORY, &"lost": Gen5Battle.DEFEAT, &"ran": Gen5Battle.FLED}

var _setup: Dictionary


static func of(game_data: GameData, setup: Dictionary) -> Gen5TakeoverPage: ## Null where no mod takes the fight.
	if not Gen2ModHost.has_battle_takeovers() or int(setup["type"]) > Gen5BattleIds.TRAINER or OWN_RULES.any(func(rule: String) -> bool: return setup.has(rule)):
		return null
	var told: Dictionary = summary(game_data, setup, Gen5BattleMods.kind(setup), Gen5BattleMods.trainer(setup), int(setup.get("zone", 0)))
	var fight: Node = claim(told)
	return null if fight == null else Gen5TakeoverPage.new(game_data, told, setup, fight)


func _init(game_data: GameData, told: Dictionary, setup: Dictionary, fight: Node) -> void:
	_setup = setup
	super(game_data, told, [setup["player"], setup["enemy"]], fight)


func _battle() -> RefCounted:
	return Gen5Battle.new(data, _setup)


func _worth(outcome: StringName, seen: Array, grown: Array) -> Dictionary:
	var fought := Gen5Battle.new(data, _setup)
	fought.settle(OUTCOMES[outcome], seen, grown)
	return fought.results
