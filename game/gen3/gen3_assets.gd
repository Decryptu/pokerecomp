class_name Gen3Assets
extends RefCounted # One subsystem's cartridge runs in one blob, by name; a provider's `TABLE` says where each lies.

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.FIRERED, RomRegistry.LEAFGREEN, RomRegistry.EMERALD]
const LZ: int = 0 # A row's size for a packed run, whose header carries its own and says whether it is LZ77 or run-length.
const LZ_LIMIT: int = 0x20000

static var PROVIDERS: Dictionary = { # `TABLE` rows are `name: [bytes, one offset per GAMES]`, 0 where a cartridge lacks it. `bytes` may be five sizes.
	&"audio": Gen3AudioAssets, &"bag_ui": Gen3BagAssets, &"battle": Gen3BattleAssets, &"battle_anim": Gen3BattleAnimAssets,
	&"battle_tower": Gen3BattleTowerAssets, &"battle_ui": Gen3BattleUiAssets, &"berry_blender": Gen3BerryBlenderAssets, &"berry_tag": Gen3BerryTagAssets, &"condition": Gen3ConditionAssets, &"contest": Gen3ContestAssets,
	&"credits": Gen3CreditsAssets, &"dex": Gen3DexAssets, &"diploma": Gen3DiplomaAssets,
	&"easy_chat": Gen3EasyChatAssets, &"egg_hatch": Gen3EggHatchAssets, &"evolution": Gen3EvolutionAssets, &"field": Gen3FieldAssets,
	&"hall_of_fame": Gen3HallOfFameAssets, &"help": Gen3HelpAssets, &"intro": Gen3IntroAssets, &"item_icons": Gen3ItemIconAssets, &"mail": Gen3MailAssets,
	&"main_menu": Gen3MainMenuAssets, &"mart_ui": Gen3MartAssets, &"match_call": Gen3MatchCallAssets, &"menu": Gen3MenuAssets,
	&"mon": Gen3MonAssets, &"naming": Gen3NamingAssets, &"new_game": Gen3NewGameAssets, &"painting": Gen3PaintingAssets, &"party_ui": Gen3PartyAssets,
	&"pokeblock": Gen3PokeblockAssets, &"pokenav": Gen3PokenavAssets, &"rayquaza": Gen3RayquazaAssets, &"region_map": Gen3RegionMapAssets, &"rental": Gen3RentalAssets, &"dome": Gen3DomeAssets, &"ribbons": Gen3RibbonAssets, &"ride": Gen3RideAssets, &"roulette": Gen3RouletteAssets, &"scene": Gen3SceneAssets,
	&"slot_machine": Gen3SlotMachineAssets, &"starter": Gen3StarterAssets, &"storage": Gen3StorageAssets, &"summary_ui": Gen3SummaryAssets, &"teachy_tv": Gen3TeachyTvAssets, &"title": Gen3TitleAssets,
	&"trade": Gen3TradeAssets, &"transition": Gen3TransitionAssets, &"trainer_card": Gen3TrainerCardAssets,
	&"trainer_tower": Gen3TrainerTowerAssets, &"ui": Gen3UiAssets, &"voyage": Gen3VoyageAssets, &"wall_clock": Gen3WallClockAssets,
}

var _index: Dictionary = {}
var _blob := PackedByteArray()
var _runs: Dictionary = {}
var wording: Gen3Wording = null # What mods wrote over the section's texts.


static func path(directory: String, section: StringName) -> String:
	return "%s/gen3_%s.json" % [directory, section]


static func open(directory: String, section: StringName) -> Gen3Assets:
	var out := Gen3Assets.new()
	var json_path: String = path(directory, section)
	var index: Variant = RomCache.read_json(json_path)
	if index is Dictionary:
		out._index = index
		out._blob = RomCache.read_indices(RomCache.blob_path(json_path))
	return out


static func from_runs(runs: Dictionary) -> Gen3Assets: # Runs already in memory, for a caller with no cache.
	var out := Gen3Assets.new()
	for name: String in runs:
		out._add(name, runs[name], 0)
	return out


func has(name: String) -> bool:
	return _index.has(name)


func names() -> Array:
	return _index.keys()


func bytes(name: String) -> PackedByteArray:
	return own(name) if wording == null else wording.over(name, own(name))


func texts() -> Dictionary:
	return wording.texts(self) if wording != null else {}


func own(name: String) -> PackedByteArray: # The run as the cartridge has it.
	if not _runs.has(name):
		var row: Array = _index.get(name, [0, 0, 0])
		_runs[name] = _blob.slice(int(row[0]), int(row[0]) + int(row[1]))
	return _runs[name]


func replace(name: String, run: PackedByteArray) -> void: # With one that has a mod's rows.
	_runs[name] = run


func base(name: String) -> int: # The ROM offset the run was read from, for data that points into itself.
	return int(_index.get(name, [0, 0, 0])[2])


func _add(name: String, run: PackedByteArray, at: int) -> void:
	_index[name] = [_blob.size(), run.size(), at]
	_blob.append_array(run)


static func verify(rom: RomFile, _layout: Dictionary = {}) -> Dictionary:
	for section: StringName in PROVIDERS:
		var read: Variant = _read(rom, section)
		if read is String:
			return {"ok": false, "message": "%s: %s" % [section, read]}
	return {"ok": true, "message": ""}


static func import_all(rom: RomFile, directory: String) -> String: # Empty, or what went wrong.
	for section: StringName in PROVIDERS:
		var read: Variant = _read(rom, section)
		if read is String:
			return "%s: %s" % [section, read]
		var assets: Gen3Assets = read
		var json_path: String = path(directory, section)
		if not RomCache.write_json(json_path, assets._index) or not RomCache.write_indices(RomCache.blob_path(json_path), assets._blob):
			return "Could not write %s." % json_path.get_file()
	return ""


static func _read(rom: RomFile, section: StringName) -> Variant: # A Gen3Assets, or the String naming a run that is not where the table says.
	var provider: GDScript = PROVIDERS[section]
	var game: int = GAMES.find(rom.id)
	var out := Gen3Assets.new()
	for name: String in provider.TABLE:
		var row: Array = provider.TABLE[name]
		var at: int = int(row[game + 1])
		if at == 0:
			continue
		var size: int = int(row[0][game]) if row[0] is Array else int(row[0])
		var run: PackedByteArray = _unpack(rom, at) if size == LZ else (rom.slice(at, size) if rom.in_bounds(at, size) else PackedByteArray())
		if run.is_empty():
			return "%s is not at 0x%X." % [name, at]
		out._add(name, run, at)
	if provider.get_script_method_list().any(func(method: Dictionary) -> bool: return method["name"] == "extra"):
		var failed: String = provider.extra(rom, game, out._add)
		if not failed.is_empty():
			return failed
	return out


static func pointed(rom: RomFile, table: int, index: int, size: int) -> PackedByteArray: # The run a table's [param index]th pointer names; packed when [param size] is [constant LZ].
	var at: int = Gen3Layout.rom_offset(rom.u32le(table + index * 4)) if rom.in_bounds(table + index * 4, 4) else -1
	if at < 0:
		return PackedByteArray()
	if size == LZ:
		return _unpack(rom, at)
	return rom.slice(at, size) if rom.in_bounds(at, size) else PackedByteArray()


static func _unpack(rom: RomFile, at: int) -> PackedByteArray:
	var packed: PackedByteArray = rom.bytes()
	return GbaRl.decompress(packed, at, LZ_LIMIT) if at < packed.size() and packed[at] == GbaRl.HEADER else GbaLz.decompress(packed, at, LZ_LIMIT)
