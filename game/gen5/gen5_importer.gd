class_name Gen5Importer
extends RefCounted

## Copies a Generation 5 cartridge's own archives into the cache as [Gen4Files] keeps them and
## writes the shared records beside them. Everything else is decoded on demand.

const SPECIES_ENDS: Array[String] = ["Bulbasaur", "Genesect"]
const FIRST_MOVE: Array = ["Pound", 40, 100, 35]


static func verify_layout(rom: RomFile) -> Dictionary:
	if not Gen5Layout.HEADERS.has(rom.id):
		return NdsImport.fail("No Generation 5 layout for %s." % rom.id)
	var cartridge: NdsRom = NdsRom.open(rom)
	var wrong: String = NdsImport.header_fault(cartridge, Gen5Layout.HEADERS[rom.id])
	if not wrong.is_empty():
		return NdsImport.fail(wrong)
	wrong = NdsCodeTables.verify(Gen5Tables.ROWS, cartridge)
	if not wrong.is_empty():
		return NdsImport.fail("The %s table is not where the layout says." % wrong)
	cartridge.read_names()
	var held: Dictionary = {}
	for path: String in cartridge.files:
		var name: StringName = Gen5Layout.archive_name(rom.id, path)
		if name in [&"msg", &"waza_tbl"]:
			held[name] = NdsImport.split(cartridge.file(path))
	var files: Gen4Files = Gen4Files.from_members(held)
	var names: PackedStringArray = Gen5Records.texts(rom.id, files, &"species_names")
	if names.size() <= Gen5Records.LAST_SPECIES or [names[1], names[Gen5Records.LAST_SPECIES]] != SPECIES_ENDS:
		return NdsImport.fail("The species names do not match the layout.")
	var move: PackedByteArray = files.member(&"waza_tbl", 1)
	if [Gen5Records.texts(rom.id, files, &"move_names")[1], move[3], move[4], move[5]] != FIRST_MOVE:
		return NdsImport.fail("The move table does not match the layout.")
	return {"ok": true, "message": "Layout verified."}


static func import_rom(rom: RomFile, on_progress: Callable = Callable(), yield_ms: int = 0) -> Dictionary:
	var verified: Dictionary = verify_layout(rom)
	if not bool(verified["ok"]):
		return verified
	return await NdsImport.run(rom, {"gen5_version": RomCache.GEN5_VERSION}, _archives, _finish, _records, on_progress, yield_ms)


static func _archives(rom: RomFile, path: String, _paths: Dictionary) -> StringName:
	var name: StringName = Gen5Layout.archive_name(rom.id, path)
	return &"" if name in Gen5Layout.UNUSED else name


static func _finish(cartridge: NdsRom, writer: Gen4Files.Writer) -> void:
	NdsImport.add_sound(cartridge.file(Gen5Layout.SOUND[Gen5Layout.family(cartridge.rom.id)]), writer)
	NdsCodeTables.pack(Gen5Tables.ROWS, cartridge, writer)
	Gen5Scenes.pack(cartridge, writer)


static func _records(id: StringName, directory: String, files: Gen4Files) -> Dictionary:
	return {
		RomCache.species_path(directory): Gen5Records.species(id, files),
		RomCache.moves_path(directory): Gen5Records.moves(id, files),
		RomCache.items_path(directory): Gen5Records.items(id, files),
		RomCache.abilities_path(directory): Gen5Records.abilities(id, files),
		RomCache.types_path(directory): Gen5Records.types(id, files),
		RomCache.matchups_path(directory): Gen5Records.matchups(files),
		RomCache.trainers_path(directory): Gen5Records.trainers(id, files),
		RomCache.tmhm_moves_path(directory): Gen5Records.tmhm_moves(files),
		RomCache.world_maps_path(directory): Gen5Records.zones(id, files),
	}
