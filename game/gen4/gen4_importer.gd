class_name Gen4Importer
extends RefCounted

## Copies a Nintendo DS cartridge's own files into the cache, renamed so one reader serves the
## five games, and writes the shared records beside them. Everything else is decoded on demand.

const SPECIES_ENDS: Array[String] = ["BULBASAUR", "ARCEUS"]
const FIRST_MOVE: Array = ["Pound", 40, 100, 35]


static func verify_layout(rom: RomFile) -> Dictionary:
	if not Gen4Layout.HEADERS.has(rom.id):
		return NdsImport.fail("No Generation 4 layout for %s." % rom.id)
	var cartridge: NdsRom = NdsRom.open(rom)
	var wrong: String = NdsImport.header_fault(cartridge, Gen4Layout.HEADERS[rom.id])
	if not wrong.is_empty():
		return NdsImport.fail(wrong)
	wrong = Gen4Tables.verify(cartridge)
	if not wrong.is_empty():
		return NdsImport.fail("The %s table is not where the layout says." % wrong)
	cartridge.read_names()
	var held: Dictionary = {}
	for name: StringName in [&"msg", &"waza_tbl"]:
		held[name] = _members(cartridge, name)
	var files: Gen4Files = Gen4Files.from_members(held)
	var names: PackedStringArray = Gen4Records.texts(rom.id, files, &"species_names")
	if names.size() <= Gen4Records.LAST_SPECIES or [names[1], names[Gen4Records.LAST_SPECIES]] != SPECIES_ENDS:
		return NdsImport.fail("The species names do not match the layout.")
	var move: PackedByteArray = files.member(&"waza_tbl", 1)
	if [Gen4Records.texts(rom.id, files, &"move_names")[1], move[3], move[5], move[6]] != FIRST_MOVE:
		return NdsImport.fail("The move table does not match the layout.")
	return {"ok": true, "message": "Layout verified."}


static func _members(cartridge: NdsRom, name: StringName) -> Array[PackedByteArray]:
	for path: String in cartridge.files:
		if Gen4Layout.archive_name(cartridge.rom.id, path, cartridge.files) == name:
			return Gen4Keystream.undone(cartridge.rom.id, name, NdsImport.split(cartridge.file(path)))
	return []


static func import_rom(rom: RomFile, on_progress: Callable = Callable(), yield_ms: int = 0) -> Dictionary:
	var verified: Dictionary = verify_layout(rom)
	if not bool(verified["ok"]):
		return verified
	return await NdsImport.run(rom, {"gen4_version": RomCache.GEN4_VERSION}, _archives, _finish, _records, on_progress, yield_ms, Gen4Keystream.undone)


static func _archives(rom: RomFile, path: String, paths: Dictionary) -> StringName:
	var name: StringName = Gen4Layout.archive_name(rom.id, path, paths)
	return &"" if name in Gen4Layout.UNUSED else name


static func _finish(cartridge: NdsRom, writer: Gen4Files.Writer) -> void:
	NdsImport.add_sound(cartridge.file(Gen4Layout.SOUND[Gen4Layout.family(cartridge.rom.id)]), writer)
	NdsCodeTables.pack(Gen4Tables.ROWS, cartridge, writer)


static func _records(id: StringName, directory: String, files: Gen4Files) -> Dictionary:
	return {
		RomCache.species_path(directory): Gen4Records.species(id, files),
		RomCache.moves_path(directory): Gen4Records.moves(id, files),
		RomCache.items_path(directory): Gen4Records.items(id, files),
		RomCache.abilities_path(directory): Gen4Records.abilities(id, files),
		RomCache.types_path(directory): Gen4Records.types(id, files),
		RomCache.matchups_path(directory): Gen4Records.matchups(files),
		RomCache.trainers_path(directory): Gen4Records.trainers(id, files),
		RomCache.tmhm_moves_path(directory): Gen4Records.tmhm_moves(files),
		RomCache.world_maps_path(directory): Gen4Records.map_headers(id, files),
	}
