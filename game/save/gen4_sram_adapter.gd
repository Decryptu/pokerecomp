class_name Gen4SramAdapter
extends NdsSramAdapter
## A Generation 4 cartridge's flash save.


func _generation() -> int:
	return RomRegistry.GEN4


func _opened(raw: PackedByteArray, game_id: StringName) -> NdsSramImage:
	return Gen4SramImage.new(raw, Gen4Layout.family(game_id))


func _begin(row: Dictionary, image: NdsSramImage, data: GameData) -> void:
	Gen4SramFresh.fill(row, image, data)


func move(row: Dictionary, image: NdsSramImage, data: GameData, writing: bool) -> String:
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
	Gen4SramExtra.new(image as Gen4SramImage, world.block, world.entries["misc"], world.family).run(row)
	if writing:
		image.blocks[Gen4SramImage.Block.NORMAL] = world.block.bytes
		image.blocks[Gen4SramImage.Block.BOXES] = store.bytes
	return ""
