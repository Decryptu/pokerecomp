class_name Gen4Migration
extends RefCounted

## What comes over from a Generation 3 slot's boxes to Pal Park (`gba_migrator.c`, `GBABoxPokemon_ToBoxMon`): who
## may, what becomes of them, and when that slot may send again. The six wait in `extra.migrants` for
## [Gen4FieldPark]; `extra.migrations` keeps `[trainer number, seconds since 2000]` for each one that sent some.

enum Refusal { NONE, EGG, HIDDEN_MOVE, NOT_ALLOWED }
enum Status { READY, WAIT, TOO_FEW, STOCKED }
const MONS: int = 6
const DAY: int = 24 * 60 * 60
const EPOCH: int = 946684800 ## The clock counts from 2000.
const TRAINERS: int = 20
const SPECIES: int = 386
const FRIENDSHIP: int = 70
const LANGUAGE: int = 2
const ARCHIVES: StringName = &"table/item_archives"
const ARCHIVE: int = 8 ## Bytes for an item, its number in Generation 3 in the last two.
const SAFARI_BALL: int = 5
const KEY_ITEMS: int = 259 ## From here on nothing comes over but the technical machines.
const MACHINES := Vector2i(289, 338)
const UNOWN: int = 201
const DEOXYS: int = 386
const DEOXYS_FORMS: Dictionary = {&"firered": 1, &"leafgreen": 2, &"emerald": 3} ## Everywhere the one its own game shows.
const CONTESTS: Array[String] = ["cool", "beauty", "cute", "smart", "tough"]
const RIBBONS: Array[String] = ["champion", "winning", "victory", "artist", "effort", "marine", "land", "sky", "country", "national", "earth", "world"] ## In the order of their bits, behind four for each contest.

var data: GameData
var state: Gen4State
var from: GameData ## The cartridge in the other slot of the console,
var slot: Gen2SaveData ## the game saved on it,
var storage: Gen3Storage ## and its boxes.
var keep := Callable() ## `func(state: Gen4State) -> bool`, as [member Gen4Game.save].
var keep_slot: Callable = _written ## `func(slot: Gen2SaveData, from: GameData) -> bool`
var clock: Callable = now


func _init(game_data: GameData, game_state: Gen4State, sender: GameData, sender_slot: Gen2SaveData) -> void:
	data = game_data
	state = game_state
	from = sender
	slot = sender_slot
	storage = Gen3Storage.new(from)
	storage.from_row(slot.gen3["events"].get("storage", {}))


static func now() -> int:
	return int(Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system())) - EPOCH


static func _written(save: Gen2SaveData, cartridge: GameData) -> bool:
	return bool(Gen2SaveStore.save(save, cartridge).get("ok", false))


func trainer_id() -> int:
	return int(slot.gen3["events"]["trainer_id"])


func status() -> Status: ## `GetCanMigrateStatus`, but for its questions about the console.
	var time: int = clock.call()
	for row: Array in state.extra.get("migrations", []):
		if int(row[0]) == trainer_id() and time != int(row[1]) and time - int(row[1]) < DAY:
			return Status.WAIT
	if range(Gen3Storage.BOXES).reduce(func(sum: int, box: int) -> int: return sum + storage.count(box), 0) < MONS:
		return Status.TOO_FEW
	return Status.READY if (state.extra.get("migrants", []) as Array).is_empty() else Status.STOCKED


static func refusal(files: Gen4Files, mon: Dictionary) -> Refusal: ## What `GBAMigrator_TrySelectGBABoxMon` has against [param mon].
	if bool(mon.get("egg", false)):
		return Refusal.EGG
	if (mon["moves"] as Array).any(func(move: Variant) -> bool: return int(move) in Gen3BattleRewards.HM_MOVES):
		return Refusal.HIDDEN_MOVE
	var species: int = int(mon["species"])
	return Refusal.NONE if species > 0 and species <= SPECIES and item_of(files, int(mon.get("item", 0))) >= 0 else Refusal.NOT_ALLOWED


static func item_of(files: Gen4Files, item: int) -> int: ## `Item_FromGBAID`, or -1 for one that does not come over (`sInvalidGBAItems`).
	if item == 0:
		return 0
	if item == SAFARI_BALL or item >= KEY_ITEMS and (item < MACHINES.x or item > MACHINES.y):
		return -1
	var rows: PackedByteArray = files.member(ARCHIVES, 0)
	for row: int in rows.size() / ARCHIVE:
		if rows.decode_u16(row * ARCHIVE + ARCHIVE - 2) == item:
			return row
	return -1


static func converted(data: GameData, from: GameData, mon: Dictionary) -> Dictionary: ## [param mon] of [param from]'s boxes as a record of this generation.
	var species: int = int(mon["species"])
	var out: Dictionary = Gen4Mon.create(data, species, 1, Gen3Random.new(), {
		"personality": int(mon["personality"]), "ot_id": int(mon["ot_id"]), "ot_name": String(mon["ot_name"]), "ot_gender": int(mon["ot_gender"]),
		"nickname": String(mon["nickname"]), "form": form_of(from.id, mon), "item": item_of(data.gen4_files(), int(mon.get("item", 0))),
		"ball": int(mon["ball"]), "friendship": FRIENDSHIP, "met_location": int(mon["met_location"]), "ability_num": ability_of(from, mon),
		"ivs": mon["ivs"], "fateful": bool(mon.get("fateful", false)), "moves": mon["moves"],
	})
	out.merge({
		"exp": int(mon["exp"]), "evs": (mon["evs"] as Array).duplicate(), "contest": (mon["contest"] as Array).duplicate(), "met_level": int(mon["met_level"]),
		"met_game": Gen3SramMons.GAMES.find(String(mon["met_game"])), "pokerus": int(mon["pokerus"]), "markings": int(mon["markings"]),
		"language": int(mon.get("language", LANGUAGE)), "ribbons": {"hoenn": ribbons_of(mon.get("ribbons", {}))}, "pp_ups": (mon["pp_ups"] as Array).duplicate(),
	}, true)
	out["pp"] = range((out["moves"] as Array).size()).map(func(slot: int) -> int: return Gen4Mon.max_pp(data, int(out["moves"][slot]), int(out["pp_ups"][slot])))
	Gen4Mon.calculate_stats(data, out)
	out["hp"] = int(out["stats"][0])
	return out


static func ability_of(from: GameData, mon: Dictionary) -> int: ## The first of two where Generation 3 knew only one (`sSpeciesWithNewAbilities`).
	var own: Array = from.species(int(mon["species"]))["abilities"]
	return 0 if int(own[1]) == 0 or int(own[1]) == int(own[0]) else int(mon.get("ability_num", 0)) & 1


static func form_of(game: StringName, mon: Dictionary) -> int: ## `GetSpeciesGBAForm`
	match int(mon["species"]):
		UNOWN: return Gen3Mon.unown_letter(int(mon["personality"]))
		DEOXYS: return int(DEOXYS_FORMS.get(game, 0))
	return 0


static func ribbons_of(ribbons: Dictionary) -> int:
	var out: int = 0
	for contest: int in CONTESTS.size():
		out |= (1 << clampi(int(ribbons.get(CONTESTS[contest], 0)), 0, 4)) - 1 << contest * 4
	for ribbon: int in RIBBONS.size():
		out |= int(int(ribbons.get(RIBBONS[ribbon], 0)) != 0) << CONTESTS.size() * 4 + ribbon
	return out


func move(chosen: Array[Vector2i]) -> bool: ## Each a box and a slot. This game is saved first, so that nobody is lost if the other cannot be; then this one is put back.
	var before: Dictionary = {}
	for key: String in ["migrants", "migrations"]:
		before[key] = (state.extra.get(key, []) as Array).duplicate(true)
	state.extra["migrants"] = chosen.map(func(at: Vector2i) -> Dictionary: return converted(data, from, storage.at(at.x, at.y)))
	_remember()
	if keep.call(state):
		var boxes: Dictionary = storage.to_row()
		for at: Vector2i in chosen:
			storage.take(at.x, at.y)
		slot.gen3["events"]["storage"] = storage.to_row()
		if keep_slot.call(slot, from):
			return true
		slot.gen3["events"]["storage"] = boxes
		storage.from_row(boxes)
		state.extra.merge(before, true)
		keep.call(state)
	state.extra.merge(before, true)
	return false


func _remember() -> void: ## `PalParkTransfer_SaveTransferHistory`: over its last time, or the oldest once there are twenty.
	var rows: Array = state.extra.get_or_add("migrations", [])
	var own: int = rows.find_custom(func(row: Array) -> bool: return int(row[0]) == trainer_id())
	if own < 0 and rows.size() == TRAINERS:
		own = range(TRAINERS).reduce(func(oldest: int, row: int) -> int: return row if int(rows[row][1]) < int(rows[oldest][1]) else oldest, 0)
	if own < 0:
		own = rows.size()
		rows.append([])
	rows[own] = [trainer_id(), int(clock.call())]
