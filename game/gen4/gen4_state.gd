class_name Gen4State
extends RefCounted

## Everything a Generation 4 slot keeps, JSON-safe through [method to_dict]. The field, the menus
## and battles all read and write this one object.

const FLAGS: int = 0x1000
const VARS: int = 0x200
const FIRST_VAR: int = 0x4000 ## `VARS_START`; script operands from here up name a variable.
const POCKETS: int = 8
const MOST_PARTY: int = 6
const BOXES: int = 18
const BOX_SLOTS: int = 30
const MAX_MONEY: int = 999999
const MAX_COINS: int = 50000

var game: StringName = &""
var player_name: String = ""
var rival_name: String = ""
var gender: int = 0 ## 0 is male.
var trainer_id: int = 0 ## All 32 bits; the low half is the one shown.
var money: int = 3000
var coins: int = 0
var badges: int = 0 ## A bit for each; HeartGold's Kanto eight are bits 8 to 15.
var play_seconds: int = 0
var options: Dictionary = {"text_speed": 1, "battle_scene": 0, "battle_style": 0, "sound": 0, "button_mode": 0, "frame": 0}
var flags := PackedByteArray() ## One bit each.
var vars := PackedInt32Array()
var party: Array[Dictionary] = [] ## [Gen4Mon] records.
var boxes: Array = [] ## Eighteen boxes of thirty, `{}` where empty.
var bag: Array = [] ## By pocket number, `[item, count]` pairs in the order the player keeps them.
var registered: Array = [0, 0] ## Items on Y; HeartGold has two.
var dex_seen: Dictionary = {} ## National number to true.
var dex_caught: Dictionary = {}
var place: Dictionary = {} ## `{map, x, z, y, facing}` in tiles, and whatever else the field keeps.
var extra: Dictionary = {} ## A subsystem's own saved record under its own key, JSON-safe.
var random := Gen3Random.new() ## `LCRNG_Next`, the same generator as the Game Boy Advance's.


func _init(id: StringName = &"") -> void:
	game = id
	flags.resize(FLAGS / 8)
	vars.resize(VARS)
	for pocket: int in pocket_total():
		bag.append([])


func pocket_total() -> int: ## What Generation 5 has another number of, as [method box_total].
	return POCKETS


func box_total() -> int:
	return BOXES


func flag(id: int) -> bool:
	return id > 0 and id < FLAGS and flags[id >> 3] >> (id & 7) & 1 != 0


func set_flag(id: int, on: bool = true) -> void:
	if id > 0 and id < FLAGS:
		flags[id >> 3] = flags[id >> 3] | 1 << (id & 7) if on else flags[id >> 3] & ~(1 << (id & 7))


func variable(id: int) -> int:
	var at: int = id - FIRST_VAR
	return vars[at] if at >= 0 and at < VARS else 0


func set_variable(id: int, value: int) -> void:
	var at: int = id - FIRST_VAR
	if at >= 0 and at < VARS:
		vars[at] = value & 0xFFFF


func item_counts() -> Dictionary: ## How many of each item the bag holds, by number.
	var out: Dictionary = {}
	for pocket: Array in bag:
		for row: Array in pocket:
			out[int(row[0])] = int(out.get(int(row[0]), 0)) + int(row[1])
	return out


func has_national_dex() -> bool:
	return bool(extra.get("dex", {}).get("national", false))


func badge_count() -> int:
	var out: int = 0
	for bit: int in 16:
		out += badges >> bit & 1
	return out


func keep(mon: Dictionary) -> Dictionary: ## In the party or the first free place of a box; `{destination, box}`, or `{}` when there is none.
	if party.size() < MOST_PARTY:
		party.append(mon)
		return {"destination": &"party"}
	return store(mon)


func store(mon: Dictionary) -> Dictionary: ## The same without the party.
	var number: int = free_box()
	if number < 0:
		return {}
	while boxes.size() < box_total():
		boxes.append([])
	var box: Array = boxes[number]
	while box.size() < BOX_SLOTS:
		box.append({})
	box[box.find({})] = mon
	return {"destination": &"box", "box": number}


func open_box() -> int: ## The one the PC shows first.
	return clampi(int((extra.get("storage", {}) as Dictionary).get("current", 0)), 0, box_total() - 1)


func free_box() -> int: ## `PCStorage_FindFirstBoxWithEmptySlot`: from the open one on, -1 when all are full.
	for turn: int in box_total():
		var number: int = (open_box() + turn) % box_total()
		if number >= boxes.size() or boxes[number].size() < BOX_SLOTS or boxes[number].has({}):
			return number
	return -1


func to_dict() -> Dictionary:
	return {
		"game": String(game), "player_name": player_name, "rival_name": rival_name, "gender": gender, "trainer_id": trainer_id, "money": money, "coins": coins,
		"badges": badges, "play_seconds": play_seconds, "options": options.duplicate(), "flags": Marshalls.raw_to_base64(flags), "vars": Array(vars),
		"party": party.duplicate(true), "boxes": boxes.duplicate(true), "bag": bag.duplicate(true), "registered": registered.duplicate(),
		"dex_seen": dex_seen.keys(), "dex_caught": dex_caught.keys(), "place": place.duplicate(true), "extra": extra.duplicate(true), "seed": random.value,
	}


func store_in(slot: Gen2SaveData) -> void: ## The save slot's own heading beside the state, for the launcher's list.
	slot.gen4 = to_dict()
	slot.player_name = player_name
	slot.player_id = trainer_id & 0xFFFF
	slot.gender = gender
	slot.game_time = PokeGameTime.create(play_seconds / 3600, play_seconds / 60 % 60, play_seconds % 60, 0)


static func validate(row: Dictionary, data: GameData) -> Dictionary: ## Whether [method from_dict] can be trusted with [param row].
	if StringName(row.get("game", "")) != data.id:
		return {"ok": false, "message": "the save holds no %s game" % data.title()}
	var mons: Variant = row.get("party")
	if not mons is Array or (mons as Array).size() > MOST_PARTY:
		return {"ok": false, "message": "the party cannot contain more than six Pokémon"}
	if not row.get("place") is Dictionary or data.world_map_header(0, int((row["place"] as Dictionary).get("map", -1))).is_empty():
		return {"ok": false, "message": "the save stands on a map this cartridge does not have"}
	return {"ok": true, "message": ""}


static func from_dict(saved: Dictionary) -> Gen4State:
	return Gen4State.new(StringName(saved.get("game", ""))).filled(saved)


func filled(saved: Dictionary) -> Gen4State: ## This new state with what [method to_dict] gave put in.
	var row: Dictionary = Gen3Mon.integers(saved)
	var out: Gen4State = self
	for key: String in ["player_name", "rival_name"]:
		out.set(key, String(row.get(key, "")))
	for key: String in ["gender", "trainer_id", "money", "coins", "badges", "play_seconds"]:
		out.set(key, int(row.get(key, out.get(key))))
	for key: String in ["options", "place", "extra"]:
		(out.get(key) as Dictionary).merge(row.get(key, {}), true)
	var bits: PackedByteArray = Marshalls.base64_to_raw(String(row.get("flags", "")))
	for index: int in mini(bits.size(), out.flags.size()):
		out.flags[index] = bits[index]
	var words: Array = row.get("vars", [])
	for index: int in mini(words.size(), VARS):
		out.vars[index] = int(words[index])
	out.party.assign(row.get("party", []))
	out.boxes = row.get("boxes", [])
	out.bag = row.get("bag", out.bag)
	out.registered = row.get("registered", out.registered)
	for number: Variant in row.get("dex_seen", []):
		out.dex_seen[int(number)] = true
	for number: Variant in row.get("dex_caught", []):
		out.dex_caught[int(number)] = true
	out.random.value = int(row.get("seed", 0))
	return out


func put_back(row: Dictionary) -> void: ## What [method to_dict] gave, in this same state.
	var from: Gen4State = (get_script() as GDScript).new(game).filled(row)
	random.value = from.random.value
	for property: Dictionary in get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and property["name"] != "random":
			set(property["name"], from.get(property["name"]))
