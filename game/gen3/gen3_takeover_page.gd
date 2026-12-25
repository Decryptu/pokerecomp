class_name Gen3TakeoverPage
extends Gen3Screen # A mod's own battle where [Gen3BattleScreen] would be: its Node shows and runs the fight, over parties whose rows are the player's and the foe's own, and [Gen3Battle] settles what its answer is worth.

const Outcome = Gen3TrainerBattle.Outcome
const KEPT: int = Gen3BattleState.FRONTIER | Gen3Battle.Type.SAFARI | Gen3Battle.Type.FIRST_BATTLE | Gen3Battle.Type.WALLY_TUTORIAL | Gen3Battle.Type.EREADER_TRAINER | Gen3Battle.Type.TRAINER_TOWER \
	| Gen3Battle.Type.MULTI | Gen3Battle.Type.GHOST | Gen3Battle.Type.POKEDUDE # Battles with rules of their own stay the cartridge's.

var node: Node
var _data: GameData
var _battle: Gen3Battle
var _summary: Dictionary
var _levels: Array


static func of(data: GameData, setup: Dictionary) -> Gen3TakeoverPage: # Null where no mod takes the fight.
	if not Gen2ModHost.has_battle_takeovers() or int(setup["flags"]) & KEPT != 0:
		return null
	var told: Dictionary = summary(setup)
	var claimed: Dictionary = Gen2ModHost.take_battle(told)
	return null if claimed.is_empty() else Gen3TakeoverPage.new(data, setup, told, claimed["node"])


static func summary(setup: Dictionary) -> Dictionary:
	var rows := func(party: Array) -> Array: return party.map(func(row: Dictionary) -> Dictionary: return {"species": int(row.get("species", 0)), "level": int(row.get("level", 0)), "hp": int(row.get("hp", 0))})
	var map: Vector2i = setup["map"]
	return {"battle_kind": StringName(setup["kind"]), "battle_type": int(setup["flags"]), "trainer_class": 0, "trainer_index": int(setup["trainer_a"]), "player_party": rows.call(setup["player"]),
		"enemy_party": rows.call(setup["enemy"]), "generation": RomRegistry.GEN3, "map_group": map.x, "map_number": map.y}


func _init(data: GameData, setup: Dictionary, told: Dictionary, fight: Node) -> void:
	_data = data
	_summary = told
	_battle = Gen3Battle.new(data, setup)
	_levels = _own_levels()
	node = fight
	node.connect("finished", _settle, CONNECT_ONE_SHOT)


func mount(parent: Node) -> void: # On the first picture, whose display it covers.
	if finished or node.get_parent() != null:
		return
	parent.add_child(node)
	if node is Control:
		(node as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.call("start", {"battle": _battle, "player_party": _battle.parties[Gen3Battle.PLAYER], "enemy_party": _battle.parties[Gen3Battle.OPPONENT], "data": _data, "summary": _summary})


func frame(_held: Array[int], pressed: Array[int]) -> void:
	if finished or node.get_parent() == null:
		return
	for button: int in pressed:
		if not finished:
			node.call("handle_button", button)
	if not finished:
		node.call("advance_frame")


func _own_levels() -> Array:
	return (_battle.parties[Gen3Battle.PLAYER] as Array).map(func(row: Dictionary) -> int: return int(row.get("level", 0)))


func _settle(answer: Variant) -> void: # `{outcome, seen}`. Nobody runs from a trainer, so that anything short of `won` is a loss there.
	var said: Dictionary = answer if answer is Dictionary else {}
	var trainer: bool = _summary["battle_kind"] == &"trainer"
	var outcome: int = {&"won": Outcome.WON, &"lost": Outcome.LOST}.get(StringName(said.get("outcome", &"")), Outcome.LOST if trainer else Outcome.RAN)
	var grown: Array = _own_levels()
	_battle.settle(outcome, [0] + Array(said.get("seen", [])), range(grown.size()).filter(func(slot: int) -> bool: return grown[slot] > _levels[slot]))
	Gen2Screen.drop(node)
	node = null
	finish({"outcome": outcome, "results": _battle.results})
