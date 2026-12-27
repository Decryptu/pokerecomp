class_name Gen4SramAdapter
extends RefCounted
## A Generation 4 cartridge's flash save against [Gen4State]. Export writes the state over a sound image, as the
## save that would follow it; what the state has no name for stays, unless it is somebody else's: [Gen4SramFresh].


static func import_bytes(game_id: StringName, rom_sha1: String, slot: int, raw: PackedByteArray, data: GameData) -> Dictionary:
	var gate: Dictionary = _gate(game_id, rom_sha1, slot, data)
	if not gate["ok"]:
		return gate
	var image := Gen4SramImage.new(raw, Gen4Layout.family(game_id))
	if not image.refusal.is_empty():
		return _failure(image.refusal)
	var row: Dictionary = {"game": String(game_id)}
	var refusal: String = _move(row, image, data, false)
	if refusal != "":
		return _failure(refusal)
	var validation: Dictionary = Gen4State.validate(row, data)
	if not validation["ok"]:
		return _failure("cartridge save is invalid: %s" % validation["message"])
	var save := Gen2SaveData.new()
	save.game_id = game_id
	save.rom_sha1 = rom_sha1
	save.slot = slot
	Gen4State.from_dict(row).store_in(save)
	return {"ok": true, "message": "", "save": save, "copy": "copy %d" % (image.copies[Gen4SramImage.Block.NORMAL] + 1), "raw": raw}


static func export_bytes(save: Gen2SaveData, raw: PackedByteArray, data: GameData) -> Dictionary:
	var gate: Dictionary = _gate(save.game_id, save.rom_sha1, save.slot, data)
	if not gate["ok"]:
		return gate
	var validation: Dictionary = Gen4State.validate(save.gen4, data)
	if not validation["ok"]:
		return _failure("save cannot be exported: %s" % validation["message"])
	var row: Dictionary = Gen4State.from_dict(save.gen4).to_dict()
	var held: String = _mod_refusal(row)
	if held != "":
		return _failure(held)
	var image := Gen4SramImage.new(raw, Gen4Layout.family(save.game_id))
	if not image.refusal.is_empty():
		return _failure("the cartridge image to patch: %s" % image.refusal)
	Gen4SramFresh.fill(row, image, data)
	var refusal: String = _move(row, image, data, true)
	if refusal != "":
		return _failure(refusal)
	image.write()
	return {"ok": true, "message": "", "raw": image.raw, "copy": "copy %d" % (image.copies[Gen4SramImage.Block.NORMAL] + 1)}


static func _move(row: Dictionary, image: Gen4SramImage, data: GameData, writing: bool) -> String:
	var world := Gen4SramWorld.new(data, image.blocks[Gen4SramImage.Block.NORMAL], writing)
	var store := Gen4SramBlock.new(data, image.blocks[Gen4SramImage.Block.BOXES], writing)
	var mons := Gen4SramMons.new(data, world.family, writing)
	for step: Callable in [world.run.bind(row), func() -> String: return mons.party(world.block, world.entries["party"], row),
			func() -> String: return Gen4SramField.new(world.block, world.entries, world.family, data).run(row["extra"], mons),
			func() -> String: return Gen4SramMigration.run(world.block, mons, world.family, row["extra"]),
			func() -> String: return Gen4SramGifts.run(world.block, data, world.family, row["extra"]),
			func() -> String: return Gen4SramFrontier.new(world.block, world.entries, world.family, int(row["place"]["map"])).run(row["extra"]), func() -> String: return mons.boxes(store, row, row["extra"])]:
		var refusal: String = step.call()
		if refusal != "":
			return refusal
	Gen4SramExtra.new(image, world.block, world.entries["misc"], world.family).run(row)
	if writing:
		image.blocks[Gen4SramImage.Block.NORMAL] = world.block.bytes
		image.blocks[Gen4SramImage.Block.BOXES] = store.bytes
	return ""


static func _mod_refusal(row: Dictionary) -> String: ## A mod's item leaves the bag it is in, but not the Pokémon that holds it, nor a move the one that knows it.
	for pocket: Array in row["bag"]:
		for stack: int in range(pocket.size() - 1, -1, -1):
			if int(pocket[stack][0]) >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER:
				pocket.remove_at(stack)
	var refusal: String = Gen3SramAdapter.mod_in(row["party"], row["boxes"], row["extra"].get("field", {}).get("daycare", {}).get("mons", []))
	if refusal == "":
		for victory: Dictionary in row["extra"].get("hall_of_fame", []):
			victory["team"] = Gen3SramAdapter.without_mods(victory["team"])
		for list: String in ["dex_seen", "dex_caught"]:
			row[list] = row[list].filter(func(species: Variant) -> bool: return not _is_mods(species))
		_forget(row["extra"])
	return refusal


static func _is_mods(number: Variant) -> bool:
	return (number is int or number is float) and int(number) >= Gen2ContentOverlay.FIRST_GEN3_MOD_NUMBER


static func _forget(kept: Variant) -> void: # What photographs and records tell of a mod's species.
	if kept is Dictionary and _is_mods(kept.get("species")):
		kept["species"] = 0
	for part: Variant in kept.values() if kept is Dictionary else kept:
		if part is Dictionary or part is Array:
			_forget(part)


static func _gate(game_id: StringName, rom_sha1: String, slot: int, data: GameData) -> Dictionary:
	if RomRegistry.generation_for(game_id) != RomRegistry.GEN4:
		return _failure("unsupported cartridge game %s" % game_id)
	return Gen3SramAdapter.gate_slot(game_id, rom_sha1, slot, data)


static func _failure(message: String) -> Dictionary:
	return {"ok": false, "message": message}
