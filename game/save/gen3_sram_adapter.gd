class_name Gen3SramAdapter
extends RefCounted # A Generation 3 cartridge's flash save against [Gen3SaveState]'s row. Export writes the row over a sound image, as the save that would follow it; what the row has no name for stays.


static func import_bytes(game_id: StringName, rom_sha1: String, slot: int, raw: PackedByteArray, data: GameData) -> Dictionary:
	var gate: Dictionary = _gate(game_id, rom_sha1, slot, data)
	if not gate["ok"]:
		return gate
	var engine: StringName = Gen3FieldInput.ENGINES[game_id]
	var image := Gen3SramImage.new(raw, engine)
	if not image.refusal.is_empty():
		return _failure(image.refusal)
	var row: Dictionary = {"events": {}, "field": {}}
	var worker := Gen3SramWorld.new(data, image, false)
	var refusal: String = worker.run(row)
	if not refusal.is_empty():
		return _failure(refusal)
	var save := Gen2SaveData.new()
	save.game_id = game_id
	save.rom_sha1 = rom_sha1
	save.slot = slot
	Gen3SaveState.store_in(save, row)
	var validation: Dictionary = Gen3SaveState.validate(row, data)
	if not validation["ok"]:
		return _failure("cartridge save is invalid: %s" % validation["message"])
	return {"ok": true, "message": "", "save": save, "copy": "slot %d" % (image.slot + 1), "raw": raw}


static func export_bytes(save: Gen2SaveData, raw: PackedByteArray, data: GameData) -> Dictionary:
	var gate: Dictionary = _gate(save.game_id, save.rom_sha1, save.slot, data)
	if not gate["ok"]:
		return gate
	var row: Dictionary = Gen3Mon.integers(save.gen3)
	var validation: Dictionary = Gen3SaveState.validate(row, data)
	if not validation["ok"]:
		return _failure("save cannot be exported: %s" % validation["message"])
	var image := Gen3SramImage.new(raw, Gen3FieldInput.ENGINES[save.game_id])
	if not image.refusal.is_empty():
		return _failure("the cartridge image to patch: %s" % image.refusal)
	var worker := Gen3SramWorld.new(data, image, true)
	var refusal: String = worker.run(row)
	if not refusal.is_empty():
		return _failure(refusal)
	image.write(worker.hall)
	return {"ok": true, "message": "", "raw": image.raw, "copy": "slot %d" % (image.slot + 1)}


static func _gate(game_id: StringName, rom_sha1: String, slot: int, data: GameData) -> Dictionary:
	if RomRegistry.generation_for(game_id) != RomRegistry.GEN3:
		return _failure("unsupported cartridge game %s" % game_id)
	if RomRegistry.sha1_for(game_id) != rom_sha1:
		return _failure("the save belongs to an unsupported cartridge revision")
	if slot < 0 or slot >= Gen2SaveStore.MAX_SLOTS:
		return _failure("save slot %d is out of range" % slot)
	if data == null:
		return _failure("a cartridge save is read through the selected cartridge cache")
	return {"ok": true, "message": ""}


static func _failure(message: String) -> Dictionary:
	return {"ok": false, "message": message}
