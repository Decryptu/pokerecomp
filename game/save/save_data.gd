class_name Gen2SaveData
extends RefCounted

## One project save slot, independent of scenes and battle state.
##
## The game and ROM identifiers prevent a save from silently being opened with
## the wrong cartridge cache. The schema is versioned so a future save shape
## can be refused or migrated deliberately instead of being guessed at.

const FORMAT_VERSION: int = 6
const LEGACY_FORMAT_VERSION: int = 1
const MAX_PARTY: int = Gen2Party.MAX_SIZE
const MAX_PLAYER_NAME: int = 10
## The player's own name for the slot, which the cartridge had no concept of:
## it held one save and named it after the player. Empty means fall back to
## [member player_name], so a slot always has something to show.
const MAX_LABEL: int = 24
const BOX_COUNT: int = 14
## `BOX_NAME_LENGTH - 1`, the same cap the naming screen writes one under.
const MAX_BOX_NAME: int = 8
const BOX_CAPACITY: int = Gen2SaveBox.CAPACITY

## `constants/wram_constants.asm`: `PLAYERGENDER_FEMALE_F` is bit 0 of
## wPlayerGender, so the whole byte is 0 for Chris and 1 for Kris.
const GENDER_MALE: int = 0
const GENDER_FEMALE: int = 1

var format_version: int = FORMAT_VERSION
var game_id: StringName = &""
var rom_sha1: String = ""
var slot: int = -1
var player_name: String = ""
## wPlayerID, the two bytes wPlayerData opens with in both pins. Rolled once
## when a game starts and never changed after; GetTreeScore is the first thing
## in this project to read it.
var player_id: int = 0
## wPlayerGender, whose bit 0 is `PLAYERGENDER_FEMALE_F`. Crystal only: pokegold
## ships no wPlayerGender and no KrisStateSprites, so a Gold or Silver player is
## always male and nothing reads this there.
var gender: int = GENDER_MALE
## wGameTimeHours .. wGameTimeFrames, the play timer the trainer card prints.
var game_time: PokeGameTime = null
var label: String = ""
var party: Array = []
## The party members `ContestDropOffMons` masks off while the Bug Catching
## Contest runs. The cartridge leaves them in `wPartyMon` and drops `wPartyCount`
## to 1; this project moves them here until `ContestReturnMons`.
var contest_stashed_party: Array = []
var boxes: Array = []
var world: Gen2WorldSnapshot = null
## Per-slot, per-mod JSON objects. This namespace travels with the save.
var mods: Dictionary = {}
## The seed the world's generators are built from and the mods loaded when the
## slot was last written (`Gen2ModHost.loaded_mods`). Zero and empty read as "not
## recorded", which every older slot says. Fields from here to `reset_count`
## default rather than version: absent, each is the value a new game holds.
var run_seed: int = 0
var run_mods: Array = []
## The registered mod settings this run was created with, by mod id and option
## key. The options file is only the template for a new run, so reopening a slot
## cannot silently change the state that produced it.
var run_options: Dictionary = {}
## The divergence flags and difficulty this run is played under, its own field
## because it changes what the engine does. Null reads as "not recorded" and
## adopts the installation's once.
var run_rules: Gen2Rules = null
var boxes_shape_valid: bool = true
## `wCurBox`, where a deposit lands and where BILL'S PC's WITHDRAW opens.
var current_box: int = 0
## `sHallOfFame`, newest first: `AddHallOfFameEntry` writes the new team at the
## front and the thirtieth falls off. A record is `{ win_count, mons }`, and a
## mon is what `hof_mon` keeps: species, OT id, DVs, level and nickname.
var hall_of_fame: Array = []
## `sBoxNames`, one eight-character name per box, which BILL'S PC's NAME row
## writes and `SetDefaultBoxNames` fills. Empty is that default, which
## [method box_name] spells rather than storing.
var box_names: Array = []
## `sMailboxCount` and `sMailboxes`: the messages sent to the PC, newest last, at
## most [constant Gen2SaveMail.CAPACITY].
var mailbox: Array = []
## `sLinkBattleStats`: the three totals `_DisplayLinkRecord` prints and the five
## per-opponent rows under them, in `AddLastLinkBattleToLinkRecord`'s order.
var link_record: Dictionary = Gen2LinkSession.normalize_record({})
## `sMysteryGiftData`: the waiting gift, the day's partners, the decorations
## received and the Trainer House's name. It sits outside the checksummed save
## on the cartridge, so the exchange can happen with no file loaded.
var mystery_gift: Dictionary = Gen2MysteryGift.default_section()
## What a Nuzlocke run has spent: the areas that gave up their one encounter, the
## Pokemon lost for good, and whether it is over. Only a
## [constant Gen2Rules.CHALLENGE_NUZLOCKE] run writes here. See [Gen2Nuzlocke].
var nuzlocke: Dictionary = {}
## How many times the run has been soft reset, which the cartridge has nowhere
## to put. Written by [method Gen2SaveStore.bump_reset_count] alone, never
## through this object, which holds the walk the reset throws away.
var reset_count: int = 0
## `wSaveFileExists`: false for a New Game until its first `SaveGameData`.
var save_file_exists: bool = true
var gen3: Dictionary = {} # A Generation 3 slot's whole game, as [method Gen3SaveState.capture] wrote it; the fields above only head it.
var gen4: Dictionary = {} # The same for a Nintendo DS slot, of either generation: [method Gen4State.to_dict].


func _init() -> void:
	game_time = PokeGameTime.new()
	for _box_index: int in BOX_COUNT:
		boxes.append(Gen2SaveBox.new())


func _mailbox_dicts() -> Array:
	var out: Array = []
	for mail: Gen2SaveMail in mailbox:
		if mail != null:
			out.append(mail.to_dict())
	return out


func to_dict() -> Dictionary:
	var saved_party: Array = []
	for mon: Gen2SaveMon in party:
		saved_party.append(mon.to_dict() if mon != null else {})
	var stashed_party: Array = []
	for mon: Gen2SaveMon in contest_stashed_party:
		stashed_party.append(mon.to_dict() if mon != null else {})
	var saved_boxes: Array = []
	for box: Gen2SaveBox in boxes:
		saved_boxes.append(box.to_dict() if box != null else [])
	return {
		"format_version": FORMAT_VERSION,
		"game_id": String(game_id),
		"rom_sha1": rom_sha1,
		"slot": slot,
		"player_name": player_name,
		"player_id": player_id,
		"gender": gender,
		"game_time": game_time.to_dict() if game_time != null else PokeGameTime.new().to_dict(),
		"label": label,
		"party": saved_party,
		"contest_stashed_party": stashed_party,
		"boxes": saved_boxes,
		"current_box": current_box,
		"hall_of_fame": hall_of_fame.duplicate(true),
		"link_record": link_record.duplicate(true),
		"mystery_gift": mystery_gift.duplicate(true),
		"nuzlocke": nuzlocke.duplicate(true),
		"reset_count": reset_count,
		"save_file_exists": save_file_exists,
		"box_names": box_names.duplicate(),
		"mailbox": _mailbox_dicts(),
		"world": world.to_dict() if world != null else {},
		"mods": mods.duplicate(true),
		"gen3": gen3.duplicate(true),
		"gen4": gen4.duplicate(true),
		"run": {
			"seed": run_seed,
			"mods": run_mods.duplicate(true),
			"mod_options": run_options.duplicate(true),
			"rules": run_rules.to_dict() if run_rules != null else {},
		},
	}


## Parses the serialized shape without claiming that the data is usable. The
## selected cartridge cache is needed for species, move, item and HP checks.
static func from_dict(raw: Variant) -> Gen2SaveData:
	if not raw is Dictionary:
		return null
	var migration: Dictionary = migrate_dict(raw)
	if not bool(migration.get("ok", false)):
		return null
	var source: Dictionary = migration["data"]
	var out := Gen2SaveData.new()
	_read_header(out, source)
	_read_lists(out, source)
	_read_boxes(out, source)
	var raw_world: Variant = source.get("world", {})
	if raw_world is Dictionary and not (raw_world as Dictionary).is_empty():
		out.world = Gen2WorldSnapshot.from_dict(raw_world)
		_repair_beat_red(out)
	_read_mods(out, source)
	_read_run(out, source)
	return out


static func _repair_beat_red(out: Gen2SaveData) -> void:
	if out.world != null and RomRegistry.generation_for(out.game_id) != RomRegistry.GEN1:
		out.world.world_state.beat_red = int(out.world.world_state.has_beaten_red())


static func _read_header(out: Gen2SaveData, source: Dictionary) -> void:
	out.format_version = FORMAT_VERSION
	out.game_id = StringName(source.get("game_id", ""))
	out.rom_sha1 = String(source.get("rom_sha1", ""))
	out.slot = int(source.get("slot", -1))
	out.player_name = String(source.get("player_name", ""))
	out.player_id = int(source.get("player_id", 0)) & 0xFFFF
	out.gender = GENDER_FEMALE if int(source.get("gender", GENDER_MALE)) & 1 else GENDER_MALE
	out.game_time = PokeGameTime.parse(source.get("game_time", {}))
	out.label = String(source.get("label", ""))
	out.current_box = clampi(int(source.get("current_box", 0)), 0, BOX_COUNT - 1)
	out.hall_of_fame = Gen2HallOfFame.parse_records(source.get("hall_of_fame", []))
	out.link_record = Gen2LinkSession.normalize_record(source.get("link_record", {}))
	out.mystery_gift = Gen2MysteryGift.normalize(source.get("mystery_gift", {}))
	out.nuzlocke = Gen2Nuzlocke.normalize(source.get("nuzlocke", {}))
	out.reset_count = maxi(int(source.get("reset_count", 0)), 0)
	out.save_file_exists = bool(source.get("save_file_exists", true))
	var raw_gen3: Variant = source.get("gen3", {})
	out.gen3 = raw_gen3 if raw_gen3 is Dictionary else {}
	var raw_gen4: Variant = source.get("gen4", {})
	out.gen4 = raw_gen4 if raw_gen4 is Dictionary else {}


static func _read_lists(out: Gen2SaveData, source: Dictionary) -> void:
	var raw_box_names: Variant = source.get("box_names", [])
	if raw_box_names is Array:
		for index: int in mini((raw_box_names as Array).size(), BOX_COUNT):
			out.box_names.append(
				String((raw_box_names as Array)[index]).substr(0, MAX_BOX_NAME)
			)
	var raw_mailbox: Variant = source.get("mailbox", [])
	if raw_mailbox is Array:
		for raw_mail: Variant in (raw_mailbox as Array).slice(0, Gen2SaveMail.CAPACITY):
			var mail: Gen2SaveMail = Gen2SaveMail.from_dict(raw_mail)
			if mail != null:
				out.mailbox.append(mail)
	var raw_party: Variant = source.get("party", [])
	if raw_party is Array:
		for raw_mon: Variant in raw_party as Array:
			out.party.append(Gen2SaveMon.from_dict(raw_mon))
	var raw_stash: Variant = source.get("contest_stashed_party", [])
	if raw_stash is Array:
		for raw_mon: Variant in raw_stash as Array:
			out.contest_stashed_party.append(Gen2SaveMon.from_dict(raw_mon))


## A file whose boxes are the wrong shape is marked rather than refused here, so
## the validator is the one that turns it away.
static func _read_boxes(out: Gen2SaveData, source: Dictionary) -> void:
	var raw_boxes: Variant = source.get("boxes", null)
	out.boxes_shape_valid = raw_boxes is Array and (raw_boxes as Array).size() == BOX_COUNT
	if raw_boxes is Array:
		var boxes_source: Array = raw_boxes as Array
		for box_index: int in BOX_COUNT:
			var box: Gen2SaveBox = Gen2SaveBox.from_dict(
				boxes_source[box_index] if box_index < boxes_source.size() else null
			)
			if box == null:
				out.boxes_shape_valid = false
				out.boxes[box_index] = Gen2SaveBox.new()
			else:
				out.boxes[box_index] = box
	else:
		out.boxes_shape_valid = false


static func _read_mods(out: Gen2SaveData, source: Dictionary) -> void:
	var raw_mods: Variant = source.get("mods", {})
	if raw_mods is Dictionary:
		for raw_id: Variant in raw_mods:
			var id: String = String(raw_id)
			var value: Variant = raw_mods[raw_id]
			if _valid_mod_id(id) and value is Dictionary:
				out.mods[StringName(id)] = (value as Dictionary).duplicate(true)


static func _read_run(out: Gen2SaveData, source: Dictionary) -> void:
	var raw_run: Variant = source.get("run", {})
	if raw_run is Dictionary:
		out.run_seed = int((raw_run as Dictionary).get("seed", 0))
		var raw_run_mods: Variant = (raw_run as Dictionary).get("mods", [])
		if raw_run_mods is Array:
			for entry: Variant in raw_run_mods as Array:
				if entry is Dictionary and _valid_mod_id(String((entry as Dictionary).get("id", ""))):
					out.run_mods.append({
						"id": String((entry as Dictionary).get("id", "")),
						"version": String((entry as Dictionary).get("version", "")),
					})
		var raw_rules: Variant = (raw_run as Dictionary).get("rules", {})
		if raw_rules is Dictionary and not (raw_rules as Dictionary).is_empty():
			out.run_rules = Gen2Rules.parse(raw_rules)
		var raw_run_options: Variant = (raw_run as Dictionary).get("mod_options", {})
		if raw_run_options is Dictionary:
			for raw_id: Variant in raw_run_options:
				var id: String = String(raw_id)
				var options: Variant = (raw_run_options as Dictionary)[raw_id]
				if _valid_mod_id(id) and options is Dictionary:
					out.run_options[StringName(id)] = (options as Dictionary).duplicate(true)

## Converts an older project save shape into the current schema one version step
## at a time. Each step adds only what its version lacked: 1 had no PC-box field,
## 2 no slot label, 3 no player trainer ID (zero, not a rolled one, which would
## change a save's headbutt encounters), 4 neither gender nor a play timer, and 5
## no per-mod namespace.
static func migrate_dict(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {"ok": false, "message": "save data is not an object"}
	var source: Dictionary = raw as Dictionary
	var version: int = int(source.get("format_version", -1))
	if version == FORMAT_VERSION:
		return {"ok": true, "data": source.duplicate(true), "migrated": false}
	if version < LEGACY_FORMAT_VERSION or version > FORMAT_VERSION:
		return {"ok": false, "message": "unsupported save format %d" % version}
	var migrated: Dictionary = source.duplicate(true)
	if version < 2 and not migrated.has("boxes"):
		migrated["boxes"] = _empty_boxes()
	if version < 3 and not migrated.has("label"):
		migrated["label"] = ""
	if version < 4 and not migrated.has("player_id"):
		migrated["player_id"] = 0
	if version < 5:
		if not migrated.has("gender"):
			migrated["gender"] = GENDER_MALE
		if not migrated.has("game_time"):
			migrated["game_time"] = PokeGameTime.new().to_dict()
	if version < 6 and not migrated.has("mods"):
		migrated["mods"] = {}
	migrated["format_version"] = FORMAT_VERSION
	return {"ok": true, "data": migrated, "migrated": true}


static func _empty_boxes() -> Array:
	var empty_boxes: Array = []
	for _box_index: int in BOX_COUNT:
		var empty_slots: Array = []
		for _slot: int in BOX_CAPACITY:
			empty_slots.append(null)
		empty_boxes.append(empty_slots)
	return empty_boxes


## Where a deposit lands, which on the cartridge is only ever the open box:
## `SendMonIntoBox` and `InsertPokemonIntoBox` both write `sBoxCount` and neither
## looks at another box. A full open box is refused with the other thirteen still
## empty, which is what `Ball_BoxIsFullMessage` and `.FailedToGiveMon` say.
func deposit_box_slot() -> Dictionary:
	var box_index: int = clampi(current_box, 0, BOX_COUNT - 1)
	var box: Gen2SaveBox = boxes[box_index] if box_index < boxes.size() else null
	if box == null:
		return {"ok": false, "reason": &"storage_full"}
	var empty_slot: int = box.first_empty_slot()
	if empty_slot < 0:
		return {"ok": false, "reason": &"storage_full"}
	return {"ok": true, "box": box_index, "slot": empty_slot}


## `CheckCurPartyMonFainted`: carry when every slot but [param party_index]
## reads zero HP. `DayCare_GiveEgg` zeroes an egg's, so an egg is fainted here.
func others_all_fainted(party_index: int) -> bool:
	for index: int in party.size():
		if index == party_index:
			continue
		var other: Gen2SaveMon = party[index] as Gen2SaveMon
		if other != null and other.hp > 0:
			return false
	return true


func party_fainted_flags() -> Array:
	var out: Array = []
	for member: Variant in party:
		out.append(member is Gen2SaveMon and (member as Gen2SaveMon).hp <= 0)
	return out


## `_GetVarAction`'s `.BoxFreeSpace`, which is `MONS_PER_BOX - [sBoxCount]` on
## the open box alone. A full one answers 0, which is the same refusal the
## source's zero gives every script that reads the var.
func box_free_space() -> int:
	var box_index: int = clampi(current_box, 0, BOX_COUNT - 1)
	var box: Gen2SaveBox = boxes[box_index] if box_index < boxes.size() else null
	if box == null:
		return 0
	return Gen2SaveBox.CAPACITY - box.occupied_count()


## `TryAddMonToParty` and then the box behind it. A new Pokemon the party has no
## room for goes to the front of the box and moves every row down one:
## `SendMonIntoBox`'s `ShiftBoxMon`, `InsertPokemonIntoBox` at slot 0 and
## `SendNewMonToBox` alike.
func add_party_or_box(mon: Gen2SaveMon, data: GameData = null) -> Dictionary:
	if mon == null:
		return {"ok": false, "reason": &"missing_pokemon"}
	if party.size() < MAX_PARTY:
		party.append(mon)
		return {"ok": true, "destination": &"party", "party_index": party.size() - 1}
	var destination: Dictionary = deposit_box_slot()
	if not bool(destination.get("ok", false)):
		return destination
	var box: Gen2SaveBox = boxes[int(destination["box"])]
	var placed: Dictionary = box.put(mon, 0)
	if not bool(placed.get("ok", false)):
		return {"ok": false, "reason": placed.get("reason", &"box_insert_failed")}
	Gen2SaveStorage.deposited(data, mon)
	return {"ok": true, "destination": &"box", "box": int(destination["box"]), "slot": 0}


## Replaces this shared runtime save with a validated candidate while keeping
## the object identity that GameRuntime and open screens already reference.
func copy_from(source: Gen2SaveData) -> bool:
	if source == null:
		return false
	var copied: Gen2SaveData = Gen2SaveData.from_dict(source.to_dict())
	if copied == null:
		return false
	format_version = copied.format_version
	game_id = copied.game_id
	rom_sha1 = copied.rom_sha1
	slot = copied.slot
	player_name = copied.player_name
	player_id = copied.player_id
	gender = copied.gender
	game_time = copied.game_time
	label = copied.label
	party = copied.party
	contest_stashed_party = copied.contest_stashed_party
	boxes = copied.boxes
	current_box = copied.current_box
	hall_of_fame = copied.hall_of_fame.duplicate(true)
	link_record = copied.link_record.duplicate(true)
	mystery_gift = copied.mystery_gift.duplicate(true)
	nuzlocke = copied.nuzlocke.duplicate(true)
	reset_count = copied.reset_count
	save_file_exists = copied.save_file_exists
	box_names = copied.box_names.duplicate()
	mailbox = copied.mailbox.duplicate()
	world = copied.world
	mods = copied.mods.duplicate(true)
	gen3 = copied.gen3.duplicate(true)
	gen4 = copied.gen4.duplicate(true)
	run_seed = copied.run_seed
	run_mods = copied.run_mods.duplicate(true)
	run_options = copied.run_options.duplicate(true)
	run_rules = copied.run_rules.duplicate_rules() if copied.run_rules != null else null
	boxes_shape_valid = copied.boxes_shape_valid
	return true


func mod_data(id: StringName) -> Dictionary:
	var value: Variant = mods.get(id, {})
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func set_mod_data(id: StringName, value: Dictionary) -> Dictionary:
	if not _valid_mod_id(String(id)):
		return {"ok": false, "reason": &"invalid_mod_save_id"}
	var encoded: String = JSON.stringify(value)
	if encoded.to_utf8_buffer().size() > 65536:
		return {"ok": false, "reason": &"mod_save_too_large"}
	if value.is_empty():
		mods.erase(id)
	else:
		mods[id] = value.duplicate(true)
	return {"ok": true, "id": id}


static var _mod_id_regex: RegEx = null


static func _valid_mod_id(id: String) -> bool:
	if _mod_id_regex == null:
		_mod_id_regex = RegEx.new()
		_mod_id_regex.compile("^[a-z0-9][a-z0-9_-]*$")
	return _mod_id_regex.search(id) != null


## `GetBoxName`, with `SetDefaultBoxNames`' own spelling behind it: the default
## is "BOX" and the number with no space between them.
func box_name(index: int) -> String:
	if index < 0 or index >= BOX_COUNT:
		return ""
	var stored: String = String(box_names[index]) if index < box_names.size() else ""
	return stored if not stored.is_empty() else "BOX%d" % (index + 1)


## `BillsPC_ChangeBoxSubmenu.Name`, which writes `wBoxNameBuffer` back over the
## box's own name. An empty name is the default again rather than a blank label.
func set_box_name(index: int, name: String) -> bool:
	if index < 0 or index >= BOX_COUNT:
		return false
	while box_names.size() < BOX_COUNT:
		box_names.append("")
	box_names[index] = name.substr(0, MAX_BOX_NAME)
	return true
