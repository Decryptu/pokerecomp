class_name NdsImport
extends RefCounted

## What the imports of the Nintendo DS generations share: every archive the layout names goes into
## one pack, then the records and the manifest beside it.


static func fail(message: String) -> Dictionary:
	return {"ok": false, "message": message}


## Why a cartridge is not the build its layout reads, or "". [param wanted] is its game code and revision.
static func header_fault(cartridge: NdsRom, wanted: Array) -> String:
	if cartridge.game_code == String(wanted[0]) and cartridge.revision == int(wanted[1]) and cartridge.checksum_holds():
		return ""
	return "%s claims to be %s, not %s revision %d." % [RomRegistry.title_for(cartridge.rom.id), cartridge.describe(), wanted[0], wanted[1]]


static func split(data: PackedByteArray) -> Array[PackedByteArray]: ## An archive's members, or the file as its only one.
	if NdsArchive.is_archive(data):
		return NdsArchive.members(data)
	return [data]


static func add_sound(archive: PackedByteArray, writer: Gen4Files.Writer) -> void:
	var parts: Dictionary = NdsSoundArchive.split(archive)
	for name: StringName in parts:
		writer.add(name, parts[name])


## [param archives] names a path, from the ROM, the path and all paths, "" to leave it out;
## [param finish] adds what is not a file; [param records] gives each record file's value.
static func run(
	rom: RomFile, version: Dictionary, archives: Callable, finish: Callable, records: Callable,
	on_progress: Callable, yield_ms: int, undone: Callable = Callable()
) -> Dictionary:
	var started: int = Time.get_ticks_msec()
	var directory: String = RomCache.directory_for(rom.id, rom.sha1)
	RomCache.clear(directory)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return fail("Could not create %s." % directory)
	var cartridge: NdsRom = NdsRom.open(rom)
	cartridge.read_names()
	var writer := Gen4Files.Writer.new(directory)
	var done: int = 0
	var rested: int = Time.get_ticks_msec()
	for path: String in cartridge.files:
		done += 1
		var name: StringName = archives.call(rom, path, cartridge.files)
		if name != &"":
			var members: Array[PackedByteArray] = split(cartridge.file(path))
			writer.add(name, undone.call(rom.id, name, members) if undone.is_valid() else members)
		if on_progress.is_valid():
			on_progress.call("files", done, cartridge.files.size())
		if yield_ms > 0 and Time.get_ticks_msec() - rested > yield_ms:
			await (Engine.get_main_loop() as SceneTree).process_frame
			rested = Time.get_ticks_msec()
	finish.call(cartridge, writer)
	if not writer.finish():
		return fail("Could not write the cartridge's files.")
	var values: Dictionary = records.call(rom.id, directory, Gen4Files.open(directory))
	var counts: Dictionary = {}
	for path: String in values:
		if not RomCache.write_json(path, values[path]):
			return fail("Could not write %s." % path.get_file())
		counts[path.get_file().get_basename()] = values[path].size()
	var manifest: Dictionary = {
		"format_version": RomCache.FORMAT_VERSION, "game_id": String(rom.id), "sha1": rom.sha1,
		"generation": RomRegistry.generation_for(rom.id), "species_count": counts["species"], "move_count": counts["moves"], "type_count": counts["types"],
		"item_count": counts["items"], "ability_count": counts["abilities"], "trainer_count": counts["trainers"], "map_count": counts["world_maps"],
		"matchup_count": counts["matchups"], "complete": true,
	}
	manifest.merge(version)
	if not RomCache.write_json(RomCache.manifest_path(directory), manifest):
		return fail("Could not write manifest.")
	var catalog: Gen2WorldCatalog = await Gen2WorldCatalog.build_reporting(GameData.open_directory(directory), on_progress, yield_ms)
	RomCache.write_json(RomCache.world_catalog_path(directory), catalog.to_dict())
	var elapsed: int = Time.get_ticks_msec() - started
	return {
		"ok": true, "directory": directory, "species": counts["species"], "trainers": counts["trainers"], "maps": counts["world_maps"], "elapsed_ms": elapsed,
		"message": "%d species, %d moves, %d items, %d trainers and %d maps in %d ms." % [
			counts["species"], counts["moves"], counts["items"], counts["trainers"], counts["world_maps"], elapsed,
		],
	}
