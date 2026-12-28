class_name Gen4Peer
extends RefCounted
## Another save of this player's from the same generation, met as a console within reach of the wireless would be: it
## agrees to whatever it is asked.

const MOST: int = 10 ## The Union Room's leaders.

var data: GameData
var state: Gen4State
var keep := Callable() ## `func(state: Gen4State) -> bool`, as [member Gen4Game.save].


func _init(game_data: GameData, game_state: Gen4State, writer: Callable = Callable()) -> void:
	data = game_data
	state = game_state
	keep = writer


func settle(own: Gen4State, store: Callable, change: Callable) -> bool: ## [param change] in both saves and both written, this game's first; when a write fails, neither.
	var before: Array[Dictionary] = [own.to_dict(), state.to_dict()]
	change.call()
	var kept: bool = store.call()
	if kept and keep.call(state):
		return true
	own.put_back(before[0])
	state.put_back(before[1])
	if kept:
		store.call()
	return false


static func others(games: Array[StringName], own: Gen2SaveData, own_data: GameData) -> Array[Gen4Peer]: ## Every other slot of [param games], or of all the generation's with none named, those of the same cartridge first.
	var out: Array[Gen4Peer] = []
	var generation: int = RomRegistry.generation_for(own.game_id)
	var asked: Array[StringName] = games if not games.is_empty() else RomRegistry.ids_of_generation(generation)
	for id: StringName in asked.filter(func(game: StringName) -> bool: return game == own.game_id) + asked.filter(func(game: StringName) -> bool: return game != own.game_id):
		var from: GameData = own_data if id == own.game_id else GameData.open(id)
		for slot: int in Gen2SaveStore.occupied_slots(id, from.sha1) if from != null else ([] as Array[int]):
			if out.size() == MOST:
				return out
			if id == own.game_id and slot == own.slot:
				continue
			var save: Gen2SaveData = Gen2SaveStore.load_result(id, from.sha1, slot, from).get("save")
			if save == null or not bool(Gen4State.validate(save.gen4, from)["ok"]) or (save.gen4["party"] as Array).is_empty():
				continue
			out.append(Gen4Peer.new(from, _state_of(save.gen4, generation), func(state: Gen4State) -> bool:
				state.store_in(save)
				return bool(Gen2SaveStore.save(save, from).get("ok", false))))
	return out


static func _state_of(row: Dictionary, generation: int) -> Gen4State:
	return Gen5State.from_dict(row) if generation == RomRegistry.GEN5 else Gen4State.from_dict(row)
