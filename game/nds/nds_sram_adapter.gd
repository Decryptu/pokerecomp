class_name NdsSramAdapter
extends RefCounted
## A Nintendo DS cartridge's flash save against [Gen4State]. Export writes the state over a sound image, as the save
## that would follow it; what the state has no name for stays, unless it is somebody else's: [method _begin].


func take(game_id: StringName, rom_sha1: String, slot: int, raw: PackedByteArray, data: GameData) -> Dictionary:
	var gate: Dictionary = _gate(game_id, rom_sha1, slot, data)
	if not gate["ok"]:
		return gate
	var image: NdsSramImage = _opened(raw, game_id)
	if not image.refusal.is_empty():
		return _failure(image.refusal)
	var row: Dictionary = {"game": String(game_id)}
	var refusal: String = move(row, image, data, false)
	if refusal != "":
		return _failure(refusal)
	var validation: Dictionary = Gen4State.validate(row, data)
	if not validation["ok"]:
		return _failure("cartridge save is invalid: %s" % validation["message"])
	var save := Gen2SaveData.new()
	save.game_id = game_id
	save.rom_sha1 = rom_sha1
	save.slot = slot
	_state(row).store_in(save)
	return {"ok": true, "message": "", "save": save, "copy": "copy %d" % (image.copies[0] + 1), "raw": raw}


func give(save: Gen2SaveData, raw: PackedByteArray, data: GameData) -> Dictionary:
	var gate: Dictionary = _gate(save.game_id, save.rom_sha1, save.slot, data)
	if not gate["ok"]:
		return gate
	var validation: Dictionary = Gen4State.validate(save.gen4, data)
	if not validation["ok"]:
		return _failure("save cannot be exported: %s" % validation["message"])
	var row: Dictionary = _state(save.gen4).to_dict()
	var held: String = _mod_refusal(row)
	if held != "":
		return _failure(held)
	var image: NdsSramImage = _opened(raw, save.game_id)
	if not image.refusal.is_empty():
		return _failure("the cartridge image to patch: %s" % image.refusal)
	_begin(row, image, data)
	var refusal: String = move(row, image, data, true)
	if refusal != "":
		return _failure(refusal)
	image.write()
	return {"ok": true, "message": "", "raw": image.raw, "copy": "copy %d" % (image.copies[0] + 1)}


func move(_row: Dictionary, _image: NdsSramImage, _data: GameData, _writing: bool) -> String: ## Between the image and the state's row. What stands in the way, or nothing.
	return ""


func _generation() -> int:
	return 0


func _opened(_raw: PackedByteArray, _game_id: StringName) -> NdsSramImage:
	return null


func _state(row: Dictionary) -> Gen4State:
	return Gen4State.from_dict(row)


func _begin(_row: Dictionary, _image: NdsSramImage, _data: GameData) -> void: ## Clears another player's save for a journey begun here.
	pass


func _mod_refusal(row: Dictionary) -> String: ## A mod's item leaves the bag it is in, but not the Pokémon that holds it, nor a move the one that knows it.
	for pocket: Array in row["bag"]:
		for stack: int in range(pocket.size() - 1, -1, -1):
			if int(pocket[stack][0]) >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
				pocket.remove_at(stack)
	var refusal: String = Gen3SramAdapter.mod_in(row["party"], row["boxes"], _boarders(row["extra"]))
	if refusal == "":
		for victory: Dictionary in row["extra"].get("hall_of_fame", []):
			victory["team"] = Gen3SramAdapter.without_mods(victory["team"])
		for list: String in ["dex_seen", "dex_caught"]:
			row[list] = row[list].filter(func(species: Variant) -> bool: return not _is_mods(species))
		_forget(row["extra"])
	return refusal


func _boarders(extra: Dictionary) -> Array:
	return extra.get("field", {}).get("daycare", {}).get("mons", [])


static func _is_mods(number: Variant) -> bool:
	return (number is int or number is float) and int(number) >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER


static func _forget(kept: Variant) -> void: # What photographs and records tell of a mod's species.
	if kept is Dictionary and _is_mods(kept.get("species")):
		kept["species"] = 0
	for part: Variant in kept.values() if kept is Dictionary else kept:
		if part is Dictionary or part is Array:
			_forget(part)


func _gate(game_id: StringName, rom_sha1: String, slot: int, data: GameData) -> Dictionary:
	if RomRegistry.generation_for(game_id) != _generation():
		return _failure("unsupported cartridge game %s" % game_id)
	return Gen3SramAdapter.gate_slot(game_id, rom_sha1, slot, data)


static func _failure(message: String) -> Dictionary:
	return {"ok": false, "message": message}
