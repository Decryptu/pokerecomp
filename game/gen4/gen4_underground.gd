class_name Gen4Underground
extends RefCounted
## What the Underground of Sinnoh remembers of one player (`underground.c`), in `state.extra.underground`:
## `goods` in the PC, and carried `bag` (goods), `traps`, `spheres` (`[type, size]`) and `treasures`; `spots`
## (`[x, z]`) and `spawned` (`[trap, x, z]`) as `seed` last laid them, or `spawn` when it is to lay them again;
## `buried` (`[type, x, z, size, growth]`); `plates` ever dug up, a bit each; `mined` once a wall was opened; `steps`,
## and the `record`. Things are numbered as in the walls, see [Gen4Mining]; a treasure is an item of the bag too.

const MAP: int = 2 ## `MAP_HEADER_UNDERGROUND`
const CORNER := Vector2i(32, 64) ## The tunnels lie strictly inside these two; everything around them is Secret Bases.
const FAR_CORNER := Vector2i(479, 479)
const SLOTS: int = 40 ## Of each thing that is carried.
const PC_SLOTS: int = 200
const MOST_BURIED: int = 100
const MOST_SPAWNED: int = 64
const MOST_LAID: int = 16
const MOST_SPOTS: int = 255
const MOST_SIZE: int = 99
const MOST_DAYS: int = 99
const MOST_COUNTED: int = 999999
const SPHERES: int = 5
const LARGE: int = 5 ## What a large sphere's number is over its type.
const FIRST_TREASURE: int = 11
const FIRST_PLATE: int = 44
const LAST_PLATE: int = 59
const FOSSILS: Array[int] = [23, 24, 25, 26, 27, 28, 36, 37] ## A Rare Bone counts as one.
const GROWTH: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 2), Vector2i(1, 2), Vector2i(3, 4), Vector2i(3, 4), Vector2i(5, 5)] ## A day's least, and how many sizes from there, by type.
const STEPS_ROUND: int = 100
const STEPS_COUNT: int = 50 ## Where in each round the steps are counted for the Trainer's score.

const VAR_FOSSILS: int = 0x4047 ## `VAR_UNDERGROUND_FOSSILS_UNEARTHED`
const VAR_TRAPS_SET: int = 0x4048
const VAR_TALKS: int = 0x4049
const VAR_GIVEN: Dictionary[StringName, int] = {&"diamond": 0x4046, &"platinum": 0x4054}
const ENTERED: int = 0x96E ## `FLAG_ENTERED_UNDERGROUND`
const DUG: int = 0x96F ## `FLAG_DIGGING_FOR_FOSSILS`
const BURIED: int = 0x970 ## `FLAG_SPHERE_ACQUIRED`
const RECORD_BURIED: int = 47 ## `RECORD_SPHERES_BURIED`, which Diamond and Pearl do not count.

const TEXTS: Dictionary[StringName, int] = {&"diamond": 567, &"platinum": 626} ## The first of the banks in [enum Text].
enum Text { GOODS, GOODS_COUNTED, THINGS, THINGS_COUNTED, TRAPS, TRAPS_COUNTED, ANSWERS, QUESTIONS, COMMON, TALK, PEOPLE, DECORATING, FLAG, PC, RECORDS } ## Those called counted have their article before them.
const CIRCLE: int = 16 ## `FADE_TYPE_CIRCLE_OUT`, and the wipe in after it.
const HALF_CIRCLE: int = 18 ## `FADE_TYPE_TOP_HALF_CIRCLE_OUT`
const FONT_COLOURS: int = 2 ## The row of `ug_trap`'s window colours that texts are in; the message box takes the first.
const FRAME_COLOURS: int = 45 ## `winframe`'s `standard_underground`.

enum Score { UNCOVERED = 30, NEW_BASE = 35, ENTERED = 36, STEPS = 37 } ## `TRAINER_SCORE_EVENT_UNDERGROUND_*`

var kept: Dictionary
var state: Gen4State


func _init(of_state: Gen4State) -> void:
	state = of_state
	kept = state.extra.get_or_add("underground", {})


static func text(data: GameData, bank: Text, entry: int, slots: Dictionary = {}) -> String:
	return Gen4Text.filled(data.gen4_text(TEXTS[Gen4Layout.family(data.id)] + bank)[entry], slots)


static func capital(name: String) -> String: ## `StringTemplate_CapitalizeArgAtIndex`
	return name.left(1).to_upper() + name.substr(1)


static func dress(files: Gen4Files) -> Array[PackedByteArray]: ## For [member Gen4Surface.dress].
	var own: PackedByteArray = Nds2d.palette(files.unpacked(&"ug_trap", 52))
	var row: int = Gen4Palette.ROW * 4
	return [own.slice(FONT_COLOURS * row, (FONT_COLOURS + 1) * row), own.slice(0, row), Nds2d.palette(files.unpacked(&"winframe", FRAME_COLOURS)).slice(0, row)]


func list(what: String) -> Array:
	return kept.get_or_add(what, [])


func has_room(what: String) -> bool:
	return list(what).size() < (PC_SLOTS if what == "goods" else SLOTS)


static func move(rows: Array, from: int, after: int) -> void: ## `Underground_MoveTrapInInventory`: upwards it stays under the one it is set on.
	var moved: Variant = rows.pop_at(from)
	rows.insert(after if from < after else after + 1, moved)


func random_seed() -> int: ## `Underground_Init` takes it from the clock.
	if not kept.has("seed"):
		kept["seed"] = int(Time.get_unix_time_from_system()) * Time.get_ticks_usec() & Gen4SdkRandom.WORD
	return int(kept["seed"])


func lays_anew() -> bool: ## `Underground_ShouldSpawnNewBuriedObjects`
	return bool(kept.get("spawn", true))


static func in_tunnels(x: int, z: int) -> bool: ## The other way round of `UndergroundMan_AreCoordinatesInSecretBase`.
	return x > CORNER.x and z > CORNER.y and x < FAR_CORNER.x and z < FAR_CORNER.y


static func is_sphere(thing: int) -> bool:
	return thing > 0 and thing < FIRST_TREASURE


static func is_plate(thing: int) -> bool:
	return thing >= FIRST_PLATE and thing <= LAST_PLATE


func dug_before(plate: int) -> bool: ## `Underground_HasPlateNeverBeenMined`, the other way round: each is there once.
	return is_plate(plate) and int(kept.get("plates", 0)) >> (plate - FIRST_PLATE) & 1 != 0


func take_sphere(thing: int, size: int) -> bool: ## `UndergroundInventory_TryAddSphere`. False with a full bag.
	if not has_room("spheres"):
		return false
	list("spheres").append([thing - LARGE if thing > SPHERES else thing, mini(size, MOST_SIZE)])
	return true


func take_dug(thing: int, size: int) -> bool: ## `Mining_AddItem`
	if is_sphere(thing):
		return take_sphere(thing, size)
	if not has_room("treasures"):
		return false
	list("treasures").append(thing)
	if is_plate(thing):
		kept["plates"] = int(kept.get("plates", 0)) | 1 << (thing - FIRST_PLATE)
	return true


func count_dug(thing: int) -> void: ## `Mining_ProcessNextDugUpItem`: also for what the bag has no room for.
	if is_sphere(thing):
		count("spheres_dug")
	elif thing in FOSSILS:
		count("fossils_dug")
		state.set_variable(VAR_FOSSILS, state.variable(VAR_FOSSILS) + 1)
	else:
		count("others_dug")


func count(what: String, amount: int = 1) -> void:
	var record: Dictionary = kept.get_or_add("record", {})
	record[what] = mini(int(record.get(what, 0)) + amount, MOST_COUNTED)


func counted(what: String) -> int:
	return int(kept.get("record", {}).get(what, 0))


func step() -> bool: ## `Underground_IncrementStepCount`. Whether the Trainer's score goes up.
	kept["steps"] = (int(kept.get("steps", 0)) + 1) % STEPS_ROUND
	return int(kept["steps"]) == STEPS_COUNT


func pass_days(days: int) -> void: ## `Underground_HandleDailyEvents`: the buried spheres grow, and the walls are filled again.
	if days <= 0:
		return
	var random := Gen4SdkRandom.new(random_seed(), true)
	for day: int in mini(days, MOST_DAYS):
		for sphere: Array in list("buried"):
			var rate: Vector2i = GROWTH[int(sphere[0])]
			sphere[4] = mini(int(sphere[4]) + random.below(rate.y) + rate.x, MOST_SIZE)
	kept["seed"] = Gen4SdkRandom.stir(random_seed() + days)
	kept["spawn"] = true
