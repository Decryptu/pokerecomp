class_name Gen5SramAdapter
extends NdsSramAdapter
## A Generation 5 cartridge's flash save.


func _generation() -> int:
	return RomRegistry.GEN5


func _opened(raw: PackedByteArray, game_id: StringName) -> NdsSramImage:
	return Gen5SramImage.new(raw, Gen5Layout.family(game_id))


func _state(row: Dictionary) -> Gen4State:
	return Gen5State.from_dict(row)


func _boarders(extra: Dictionary) -> Array:
	return super(extra) + (extra.get("battle_box", []) as Array).map(func(mon: Dictionary) -> Dictionary: return {"mon": mon})


func _begin(row: Dictionary, image: NdsSramImage, data: GameData) -> void:
	Gen5SramFresh.fill(row, image as Gen5SramImage, data)


func move(row: Dictionary, image: NdsSramImage, data: GameData, writing: bool) -> String:
	var parts := Gen5SramParts.new(image as Gen5SramImage, data, writing)
	var refusal: String = Gen5SramJourney.new(parts).run(row)
	if refusal == "":
		refusal = Gen5SramMons.new(data, parts.family, writing).run(parts, row)
	if refusal == "":
		Gen5SramPlace.new(parts).run(row)
		Gen5SramWild.new(parts).run(row)
		Gen5SramGear.new(parts).run(row)
		Gen5SramDex.new(parts).run(row)
		Gen5SramRecords.new(parts).run(row)
		Gen5SramHalls.new(parts).run(row)
		Gen5SramShows.new(parts).run(row)
		Gen5SramTown.new(parts).run(row)
		if parts.later:
			Gen5SramAvenue.new(parts).run(row["extra"])
			Gen5SramMemories.new(parts).run(row["extra"])
		parts.close()
	return refusal
