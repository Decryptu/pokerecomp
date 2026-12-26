class_name Gen4Importer
extends RefCounted

## Copies a Nintendo DS cartridge's own files into the cache, renamed so one reader serves the
## five games, and writes the shared records beside them. Everything else is decoded on demand.

const SPECIES_ENDS: Array[String] = ["BULBASAUR", "ARCEUS"]
const FIRST_MOVE: Array = ["Pound", 40, 100, 35]


static func verify_layout(rom: RomFile) -> Dictionary:
	if not Gen4Layout.HEADERS.has(rom.id):
		return _fail("No Generation 4 layout for %s." % rom.id)
	var cartridge: NdsRom = NdsRom.open(rom)
	var wanted: Array = Gen4Layout.HEADERS[rom.id]
	if cartridge.game_code != String(wanted[0]) or cartridge.revision != int(wanted[1]) or not cartridge.checksum_holds():
		return _fail("%s claims to be %s, not %s revision %d." % [RomRegistry.title_for(rom.id), cartridge.describe(), wanted[0], wanted[1]])
	var wrong: String = Gen4Tables.verify(cartridge)
	if not wrong.is_empty():
		return _fail("The %s table is not where the layout says." % wrong)
	cartridge.read_names()
	var held: Dictionary = {}
	for name: StringName in [&"msg", &"waza_tbl"]:
		held[name] = _members(cartridge, name)
	var files: Gen4Files = Gen4Files.from_members(held)
	var names: PackedStringArray = Gen4Records.texts(rom.id, files, &"species_names")
	if names.size() <= Gen4Records.LAST_SPECIES or [names[1], names[Gen4Records.LAST_SPECIES]] != SPECIES_ENDS:
		return _fail("The species names do not match the layout.")
	var move: PackedByteArray = files.member(&"waza_tbl", 1)
	if [Gen4Records.texts(rom.id, files, &"move_names")[1], move[3], move[5], move[6]] != FIRST_MOVE:
		return _fail("The move table does not match the layout.")
	return {"ok": true, "message": "Layout verified."}


static func _fail(message: String) -> Dictionary:
	return {"ok": false, "message": message}


static func _members(cartridge: NdsRom, name: StringName) -> Array[PackedByteArray]:
	for path: String in cartridge.files:
		if Gen4Layout.archive_name(cartridge.rom.id, path, cartridge.files) == name:
			return Gen4Keystream.undone(cartridge.rom.id, name, _split(cartridge.file(path)))
	return []


static func _split(data: PackedByteArray) -> Array[PackedByteArray]:
	if NdsArchive.is_archive(data):
		return NdsArchive.members(data)
	return [data]


static func import_rom(rom: RomFile, on_progress: Callable = Callable(), yield_ms: int = 0) -> Dictionary:
	var started: int = Time.get_ticks_msec()
	var verified: Dictionary = verify_layout(rom)
	if not bool(verified["ok"]):
		return verified
	var directory: String = RomCache.directory_for(rom.id, rom.sha1)
	RomCache.clear(directory)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return _fail("Could not create %s." % directory)
	if not await _pack(rom, directory, on_progress, yield_ms):
		return _fail("Could not write the cartridge's files.")
	var files: Gen4Files = Gen4Files.open(directory)
	var records: Dictionary = {
		RomCache.species_path(directory): Gen4Records.species(rom.id, files),
		RomCache.moves_path(directory): Gen4Records.moves(rom.id, files),
		RomCache.items_path(directory): Gen4Records.items(rom.id, files),
		RomCache.abilities_path(directory): Gen4Records.abilities(rom.id, files),
		RomCache.types_path(directory): Gen4Records.types(rom.id, files),
		RomCache.matchups_path(directory): Gen4Records.matchups(files),
		RomCache.trainers_path(directory): Gen4Records.trainers(rom.id, files),
		RomCache.tmhm_moves_path(directory): Gen4Records.tmhm_moves(files),
		RomCache.world_maps_path(directory): Gen4Records.map_headers(rom.id, files),
	}
	for path: String in records:
		if not RomCache.write_json(path, records[path]):
			return _fail("Could not write %s." % path.get_file())
	var counts: Dictionary = {}
	for path: String in records:
		counts[path.get_file().get_basename()] = records[path].size()
	var manifest: Dictionary = {
		"format_version": RomCache.FORMAT_VERSION, "gen4_version": RomCache.GEN4_VERSION, "game_id": String(rom.id), "sha1": rom.sha1,
		"generation": RomRegistry.GEN4, "species_count": counts["species"], "move_count": counts["moves"], "type_count": counts["types"],
		"item_count": counts["items"], "ability_count": counts["abilities"], "trainer_count": counts["trainers"], "map_count": counts["world_maps"],
		"matchup_count": counts["matchups"], "complete": true,
	}
	if not RomCache.write_json(RomCache.manifest_path(directory), manifest):
		return _fail("Could not write manifest.")
	var catalog: Gen2WorldCatalog = await Gen2WorldCatalog.build_reporting(GameData.open_directory(directory), on_progress, yield_ms)
	RomCache.write_json(RomCache.world_catalog_path(directory), catalog.to_dict())
	return {
		"ok": true, "directory": directory, "species": counts["species"], "trainers": counts["trainers"], "maps": counts["world_maps"], "elapsed_ms": Time.get_ticks_msec() - started,
		"message": "%d species, %d moves, %d items, %d trainers and %d maps in %d ms." % [
			counts["species"], counts["moves"], counts["items"], counts["trainers"], counts["world_maps"], Time.get_ticks_msec() - started,
		],
	}


static func _pack(rom: RomFile, directory: String, on_progress: Callable, yield_ms: int) -> bool:
	var cartridge: NdsRom = NdsRom.open(rom)
	cartridge.read_names()
	var writer := Gen4Files.Writer.new(directory)
	var done: int = 0
	var rested: int = Time.get_ticks_msec()
	for path: String in cartridge.files:
		done += 1
		var name: StringName = Gen4Layout.archive_name(rom.id, path, cartridge.files)
		if name != &"" and name not in Gen4Layout.UNUSED:
			writer.add(name, Gen4Keystream.undone(rom.id, name, _split(cartridge.file(path))))
		if on_progress.is_valid():
			on_progress.call("files", done, cartridge.files.size())
		if yield_ms > 0 and Time.get_ticks_msec() - rested > yield_ms:
			await (Engine.get_main_loop() as SceneTree).process_frame
			rested = Time.get_ticks_msec()
	var sound: Dictionary = NdsSoundArchive.split(cartridge.file(Gen4Layout.SOUND[Gen4Layout.family(rom.id)]))
	for archive: StringName in sound:
		writer.add(archive, sound[archive])
	for table: StringName in Gen4Tables.ROWS:
		if Gen4Tables.has(rom.id, table):
			writer.add(StringName(Gen4Tables.PREFIX + String(table)), [Gen4Tables.read(cartridge, table)])
	return writer.finish()
