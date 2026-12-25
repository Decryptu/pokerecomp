class_name Gen4TakeoverPage
extends Gen4Page

## A mod's own battle where [Gen4BattlePage] would be: its Node shows and runs the fight, over parties whose rows are the
## player's and the foe's own, and [Gen4Battle] settles what its answer is worth.

const KEPT: int = Gen4BattleIds.BATTLE_TYPE_LINK | Gen4BattleIds.BATTLE_TYPE_SAFARI | Gen4BattleIds.BATTLE_TYPE_FRONTIER | Gen4BattleIds.BATTLE_TYPE_PAL_PARK \
	| Gen4BattleIds.BATTLE_TYPE_CATCH_TUTORIAL | Gen4BattleIds.BATTLE_TYPE_AI | Gen4BattleIds.BATTLE_TYPE_BUG_CONTEST ## Battles with rules of their own stay the cartridge's.
const OUTCOMES: Dictionary[StringName, int] = {&"won": Gen4BattleIds.BATTLE_RESULT_WIN, &"lost": Gen4BattleIds.BATTLE_RESULT_LOSE}

var node: Node
var battle: Gen4Battle
var _summary: Dictionary
var _levels: Array


static func of(game_data: GameData, setup: Dictionary) -> Gen4TakeoverPage: ## Null where no mod takes the fight.
	if not Gen2ModHost.has_battle_takeovers() or int(setup["type"]) & KEPT != 0 or int(setup.get("status", 0)) & Gen4BattleSetup.FIRST_BATTLE != 0:
		return null
	var told: Dictionary = summary(setup)
	var claimed: Dictionary = Gen2ModHost.take_battle(told)
	return null if claimed.is_empty() else Gen4TakeoverPage.new(game_data, setup, told, claimed["node"])


static func summary(setup: Dictionary) -> Dictionary:
	var rows := func(party: Array) -> Array: return party.map(func(mon: Dictionary) -> Dictionary: return {"species": int(mon["species"]), "level": int(mon["level"]), "hp": int(mon["hp"])})
	return {"battle_kind": Gen4BattleMods.kind(setup), "battle_type": int(setup["type"]), "trainer_class": 0, "trainer_index": int(setup.get("trainer_a", 0)), "player_party": rows.call(setup["player"]),
		"enemy_party": rows.call(setup["enemy"]), "generation": RomRegistry.GEN4, "map_group": 0, "map_number": int(setup.get("map_header", 0))}


func _init(game_data: GameData, setup: Dictionary, told: Dictionary, fight: Node) -> void:
	super(game_data)
	_summary = told
	battle = Gen4Battle.new(data, setup)
	_levels = _own_levels()
	node = fight
	node.connect("finished", _settle, CONNECT_ONE_SHOT)


func mount(parent: Node) -> void: ## On the first picture, whose display it covers.
	if finished or node.get_parent() != null:
		return
	parent.add_child(node)
	if node is Control:
		(node as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.call("start", {"battle": battle, "player_party": battle.parties[0], "enemy_party": battle.parties[1], "data": data, "summary": _summary})


func step(pad: Gen4Pad) -> void:
	if finished or node.get_parent() == null:
		return
	for button: int in PokeButton.DUAL:
		if not finished and pad.hit(button):
			node.call("handle_button", button)
	if not finished:
		node.call("advance_frame")


func _own_levels() -> Array:
	return (battle.parties[0] as Array).map(func(mon: Dictionary) -> int: return int(mon["level"]))


func _settle(answer: Variant) -> void: ## `{outcome, seen}`. Nobody runs from a trainer, so that anything short of `won` is a loss there.
	var said: Dictionary = answer if answer is Dictionary else {}
	var trainer: bool = _summary["battle_kind"] == &"trainer"
	var outcome: int = OUTCOMES.get(StringName(said.get("outcome", &"")), Gen4BattleIds.BATTLE_RESULT_LOSE if trainer else Gen4BattleIds.BATTLE_RESULT_PLAYER_FLED)
	var grown: Array = _own_levels()
	battle.settle(outcome, [0] + Array(said.get("seen", [])), range(grown.size()).filter(func(slot: int) -> bool: return grown[slot] > _levels[slot]))
	Gen2Screen.drop(node)
	node = null
	finish(battle.results)


func close() -> void:
	if node != null:
		Gen2Screen.drop(node)
	node = null
	super()
