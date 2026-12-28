class_name NdsTakeoverPage
extends Gen4Page

## A mod's own battle where the cartridge's would be: its Node shows and runs the fight, over parties whose rows are the
## player's and the foe's own, and the engine settles what its answer is worth.

const ENDS: Array[StringName] = [&"won", &"lost"]

var node: Node
var _summary: Dictionary
var _parties: Array ## The player's and the foe's.
var _levels: Array


static func claim(told: Dictionary) -> Node: ## Null where no mod takes the fight.
	return Gen2ModHost.take_battle(told).get("node")


static func summary(data: GameData, setup: Dictionary, kind: StringName, trainer: int, place: int) -> Dictionary:
	var row := func(mon: Dictionary) -> Dictionary: return {"species": int(mon["species"]), "level": int(mon["level"]), "hp": int(mon["hp"])}
	var rows := func(party: Array) -> Array: return party.map(row)
	return {"battle_kind": kind, "battle_type": int(setup["type"]), "trainer_class": 0, "trainer_index": trainer, "player_party": rows.call(setup["player"]),
		"enemy_party": rows.call(setup["enemy"]), "generation": data.generation, "map_group": 0, "map_number": place}


func _init(game_data: GameData, told: Dictionary, parties: Array, fight: Node) -> void:
	super(game_data)
	_summary = told
	_parties = parties
	_levels = _own_levels()
	node = fight
	node.connect("finished", _settle, CONNECT_ONE_SHOT)


func _battle() -> RefCounted: ## The engine's own, for the mod to look at.
	return null


func _worth(_outcome: StringName, _seen: Array, _grown: Array) -> Dictionary: ## What the field is told, with the foe's slots seen and the player's that grew.
	return {}


func mount(parent: Node) -> void: ## On the first picture, whose display it covers.
	if finished or node.get_parent() != null:
		return
	parent.add_child(node)
	if node is Control:
		(node as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.call("start", {"battle": _battle(), "player_party": _parties[0], "enemy_party": _parties[1], "data": data, "summary": _summary})


func step(pad: Gen4Pad) -> void:
	if finished or node.get_parent() == null:
		return
	for button: int in PokeButton.DUAL:
		if not finished and pad.hit(button):
			node.call("handle_button", button)
	if not finished:
		node.call("advance_frame")


func _own_levels() -> Array:
	return (_parties[0] as Array).map(func(mon: Dictionary) -> int: return int(mon["level"]))


func _settle(answer: Variant) -> void: ## `{outcome, seen}`. Nobody runs from a trainer, so that anything short of `won` is a loss there.
	var said: Dictionary = answer if answer is Dictionary else {}
	var outcome := StringName(said.get("outcome", &""))
	if outcome not in ENDS:
		outcome = &"lost" if _summary["battle_kind"] == &"trainer" else &"ran"
	var grown: Array = _own_levels()
	var higher: Array = range(grown.size()).filter(func(slot: int) -> bool: return grown[slot] > _levels[slot])
	var worth: Dictionary = _worth(outcome, [0] + Array(said.get("seen", [])), higher)
	Gen2Screen.drop(node)
	node = null
	finish(worth)


func close() -> void:
	if node != null:
		Gen2Screen.drop(node)
	node = null
	super()
