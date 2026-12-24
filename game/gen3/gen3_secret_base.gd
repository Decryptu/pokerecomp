class_name Gen3SecretBase
extends Gen3Specials # secret_base.c for the player's own base, and what its floor and furniture do in fldeff_misc.c. Bases mixed in from friends' records are not kept.

const ROWS: Dictionary = {
	"SetPlayerSecretBase": [&"_claim"], "CheckPlayerHasSecretBase": [&"_owned"], "EnterSecretBase": [&"_enter"],
	"EnterNewlyCreatedSecretBase": [&"_settle"], "ClearAndLeaveSecretBase": [&"_abandon", false], "MoveOutOfSecretBase": [&"_abandon", true],
	"MoveOutOfSecretBaseFromOutside": [&"_abandon_afar"], "IsCurSecretBaseOwnedByAnotherPlayer": [&"_is_a_friends"],
	"GetSecretBaseTypeInFrontOfPlayer": [&"_spot_ahead"], "GetSecretBaseNearbyMapName": [&"_name_place"], "CopyCurSecretBaseOwnerName_StrVar1": [&"_name_owner"],
	"InitSecretBaseDecorationSprites": [&"_bring_dolls"], "ShowSecretBaseDecorationMenu": [&"_decorate"],
	"DoSecretBasePCTurnOffEffect": [&"_turn_off_pc"], "InteractWithShieldOrTVDecoration": [&"_look_at"],
	"SetSecretBaseOwnerGfxId": [&"_nothing"], "InitSecretBaseVars": [&"_nothing"], "CheckInteractedWithFriendsSandOrnament": [&"_nothing"],
	"CheckInteractedWithFriendsDollDecor": [&"_nothing"], "CheckInteractedWithFriendsCushionDecor": [&"_nothing"], "CheckInteractedWithFriendsFurnitureBottom": [&"_nothing"],
	"CheckInteractedWithFriendsFurnitureMiddle": [&"_nothing"], "CheckInteractedWithFriendsFurnitureTop": [&"_nothing"], "CheckInteractedWithFriendsPosterDecor": [&"_nothing"],
}
const GROUP: int = 25 # `MAP_GROUP(SECRET_BASE_RED_CAVE1)`, whose first maps are each of the six kinds, four times over; ids go through a kind's four first.
const NEW: String = "new_secret_base" # The warp that shows the player their computer.
const COMPUTERS: Array[Vector2i] = [Vector2i(1, 3), Vector2i(5, 9), Vector2i(1, 3), Vector2i(7, 13), Vector2i(2, 3), Vector2i(9, 2), Vector2i(13, 4), Vector2i(1, 2),
	Vector2i(1, 3), Vector2i(1, 2), Vector2i(3, 15), Vector2i(3, 14), Vector2i(9, 3), Vector2i(8, 7), Vector2i(3, 6), Vector2i(5, 9),
	Vector2i(2, 3), Vector2i(5, 6), Vector2i(15, 3), Vector2i(4, 10), Vector2i(3, 3), Vector2i(1, 2), Vector2i(7, 8), Vector2i(9, 6)] # Where the player stands before each, by tens of the id.
const OPEN_SPOTS: Array[int] = [0x91, 0x93, 0x95, 0x97, 0x99, 0x9B, 0x9D]
const SPOTS: Dictionary = {0x90: 1, 0x92: 2, 0x9A: 3, 0x94: 4, 0x96: 5, 0x9C: 5, 0x98: 6} # `SECRET_BASE_RED_CAVE` and its five kin.
const VAR_PLACE: int = 0x4026 # `VAR_SECRET_BASE_MAP`.
const VAR_CURRENT: int = 0x4054
const VAR_FURNISHED: int = 0x4089 # `VAR_SECRET_BASE_INITIALIZED`.
const VAR_SETTLED: int = 0x4097 # `VAR_INIT_SECRET_BASE`.
const VAR_0X8007: int = 0x8007
const STAT_MOVED: int = 20
const PC: int = 0x220
const PC_ON: int = 0x224
const GROUND: int = 0x20A
const SOLID: int = Gen3MapGrid.COLLISION_MASK
const PC_FLICKERS: Dictionary = {4: PC_ON, 8: PC, 12: PC_ON, 16: PC, 20: PC_ON}
const FLDEFF_PC_ON: int = 61
const FLDEFF_SAND_PILLAR: int = 52
const SAND: Dictionary = {"top_at_wall": 0x286, "wall": 0x202, "broken_top": 0x284, "broken": 0x28C}
const SAND_FRAMES: int = 20
const GLITTER_MAT: int = 0xBA
const SOUND_MAT: int = 0xBD
const NOTES: Dictionary = {0x278: "note_c", 0x279: "note_d", 0x27A: "note_e", 0x27B: "note_f", 0x27C: "note_g", 0x27D: "note_a", 0x27E: "note_b", 0x2B3: "note_c_high"}
const MAT_DELAY: int = 8
const GLITTER_FRAMES: int = 32
const SHIELDS: Dictionary = {0x336: ["100", "decor_gold"], 0x2DE: ["50", "decor_silver"]}
const SCREENS: Dictionary = {0x2F4: 1, 0x2F5: 2, 0x2F6: 3}

var warps: Gen3Warp
var _running: Array[Dictionary] = [] # Tasks: `run`, the method that steps one, and its `clock`.


func rows() -> Dictionary:
	return ROWS


func step() -> Array[Dictionary]:
	requests = []
	for task: Dictionary in _running.duplicate():
		task["clock"] += 1
		if call(task["run"], task):
			_running.erase(task)
	return requests


static func title(data: GameData, events: Gen3EventData) -> String: # `GetSecretBaseMapName`.
	var suffix: PackedByteArray = data.gen3_assets(&"menu").bytes("text_base_of")
	return events.player_name + Gen3Text.decode_fixed(data.id, suffix, 0, suffix.size())


static func furnish(camera: Gen3FieldCamera, events: Gen3EventData, hide_pc: bool) -> void: # `InitSecretBaseAppearance`.
	if not Gen3Decor.is_base(camera):
		return
	for row: Array in events.base_decorations:
		if int(Gen3FieldAssets.decoration(camera.data, int(row[0])).get("permission", Gen3Decor.Permission.SPRITE)) != Gen3Decor.Permission.SPRITE:
			Gen3Decor.lay(camera.data, camera.grid, int(row[0]), Vector2i(int(row[1]), int(row[2])) + Gen3Decor.MAP_OFFSET)
	if hide_pc and events.var_get(VAR_FURNISHED) == 1:
		var at: Vector2i = _computer(camera)
		camera.grid.set_metatile_id(at.x, at.y, GROUND | SOLID)


static func open_entrance(camera: Gen3FieldCamera, events: Gen3EventData, shut: bool = false) -> void: # `SetOccupiedSecretBaseEntranceMetatiles`, or with [param shut] `ClosePlayerSecretBaseEntrance`.
	if events.secret_bases.is_empty() or events.secret_bases[0] == 0:
		return
	for row: Dictionary in camera.data.world_map_events(camera.group, camera.number).get("backgrounds", []):
		if int(row["kind"]) != Gen3SecretPower.BG_EVENT_SECRET_BASE or int(row["secret_base_id"]) != events.secret_bases[0]:
			continue
		var at: Vector2i = Vector2i(int(row["x"]), int(row["y"])) + Gen3Decor.MAP_OFFSET
		var tile: int = camera.grid.metatile_id_at(at.x, at.y)
		for tiles: Array in Gen3SecretPower.ENTRANCES:
			if tile == tiles[int(shut)]:
				camera.grid.set_metatile_id(at.x, at.y, int(tiles[int(not shut)]) | SOLID)
				return


static func _computer(camera: Gen3FieldCamera) -> Vector2i: # `FindMetatileIdMapCoords`, on the map as the cartridge has it.
	var bare: Gen3MapGrid = Gen3MapGrid.open(camera.data, camera.group, camera.number)
	for index: int in bare.blocks.size():
		if bare.blocks[index] & Gen3MapGrid.METATILE_MASK == PC:
			return Vector2i(index % bare.width, index / bare.width)
	return Vector2i(-1, -1)


static func spot_script(camera: Gen3FieldCamera, events: Gen3EventData, id: int) -> int: # `TrySetCurSecretBase`: -1 for a spot someone lives behind.
	events.var_set(Gen3ScriptHost.VAR_0X8004, id)
	events.current_secret_base = id
	return -1 if Gen3SecretPower.find_owner(events) else camera.data.world_native_script_offset("secret_base_spot")


func start_effect(effect: int) -> bool: # The field effects the base's scripts wait for.
	if effect == FLDEFF_PC_ON:
		_begin(&"_flicker_pc")
	elif effect == FLDEFF_SAND_PILLAR:
		var ahead: Vector2i = _ahead()
		var south: bool = avatar.object().facing == Gen3ObjectEvents.Direction.SOUTH
		avatar.objects.start_sprite(effect, avatar.objects.camera.sprite_position(ahead) + Vector2i(8, 0), 2, 0 if south else 148, requests)
		_begin(&"_break_sand", {"at": ahead})
	else:
		return false
	return true


func walk(behavior: int, at: Vector2i) -> void: # `TryStartMiscWalkingScripts`' two mats.
	if behavior == GLITTER_MAT:
		var sparkle: Dictionary = avatar.objects.start_sprite(Gen3ObjectEvents.FLDEFF_BERRY_TREE_GROWTH_SPARKLE, avatar.objects.camera.sprite_position(at) + Vector2i(8, 4), 1, 0, requests)
		sparkle["lasts"] = GLITTER_FRAMES
		_begin(&"_sound_after", {"name": "m_heal_bell"})
	elif behavior == SOUND_MAT:
		_begin(&"_sound_after", {"name": NOTES.get(_tile(at), "")})


func _nothing() -> void:
	pass


func _begin(method: StringName, task: Dictionary = {}) -> void:
	_running.append(task.merged({"run": method, "clock": 0}))


func _ahead() -> Vector2i:
	return avatar.object().current + Gen3FieldCamera.DIRECTIONS[avatar.object().facing]


func _tile(at: Vector2i) -> int:
	return avatar.objects.camera.grid.metatile_id_at(at.x, at.y)


func _put(at: Vector2i, word: int) -> void:
	avatar.objects.camera.grid.set_metatile_id(at.x, at.y, word)


func _warp(mode: String, target: Dictionary) -> void:
	warps.destination = target
	requests.append({"kind": "scene_warp", "mode": mode})
	waits = true


func _claim() -> void:
	if events.secret_bases.is_empty():
		events.secret_bases.append(0)
	events.secret_bases[0] = events.current_secret_base
	events.var_set(VAR_CURRENT, 0)
	events.var_set(VAR_PLACE, map_section())


func _owned() -> void:
	result(int(not events.secret_bases.is_empty() and events.secret_bases[0] != 0))


func _enter() -> void:
	var camera: Gen3FieldCamera = avatar.objects.camera
	var at: Vector2i = avatar.object().current - Gen3Decor.MAP_OFFSET
	warps.dynamic = Gen3Warp.record(camera.group, camera.number, -1, at.x, at.y)
	_warp("secret_base", Gen3Warp.record(GROUP, events.current_secret_base / 40 + events.current_secret_base / 10 % 4 * 6, 0))


func _settle() -> void:
	var camera: Gen3FieldCamera = avatar.objects.camera
	var at: Vector2i = COMPUTERS[clampi(events.current_secret_base / 10, 0, COMPUTERS.size() - 1)]
	_warp(NEW, Gen3Warp.record(camera.group, camera.number, -1, at.x, at.y))


func _forget() -> void: # `ClearSecretBase`: the decorations are in the PC again.
	events.secret_bases[0] = 0
	events.base_decorations.clear()


func _abandon(moved: bool) -> void:
	if moved:
		events.increment_stat(STAT_MOVED)
	_forget()
	_warp("secret_base", warps.dynamic.duplicate())


func _abandon_afar() -> void:
	open_entrance(avatar.objects.camera, events, true)
	events.increment_stat(STAT_MOVED)
	_forget()


func _is_a_friends() -> void:
	result(int(events.secret_bases.is_empty() or events.current_secret_base != events.secret_bases[0]))


func _spot_ahead() -> void:
	var at: Vector2i = _ahead()
	events.var_set(VAR_0X8007, int(SPOTS.get(avatar.objects.camera.grid.behavior_at(at.x, at.y) & 0xFF, 0)))


func _name_place() -> void:
	var name: PackedByteArray = Gen3RegionMap.new(data).title(events.var_get(VAR_PLACE))
	services.strings[0] = Gen3Text.decode_fixed(data.id, name, 0, name.size())


func _name_owner() -> void:
	services.strings[0] = events.player_name


func _bring_dolls() -> void:
	Gen3Decor.new(avatar).bring_dolls()


func _decorate() -> void:
	screen("ShowSecretBaseDecorationMenu")


func _turn_off_pc() -> void:
	sound("pc_off")
	_put(_ahead(), PC | SOLID)


func _look_at() -> void: # A shield's wins and metal, or which television it is.
	var tile: int = _tile(_ahead())
	if SHIELDS.has(tile):
		var metal: PackedByteArray = data.gen3_assets(&"menu").bytes("text_%s" % SHIELDS[tile][1])
		services.strings[0] = SHIELDS[tile][0]
		services.strings[1] = Gen3Text.decode_fixed(data.id, metal, 0, metal.size())
		result(0)
	elif SCREENS.has(tile):
		result(SCREENS[tile])


func _flicker_pc(task: Dictionary) -> bool: # `Task_SecretBasePCTurnOn`.
	if PC_FLICKERS.has(task["clock"]):
		_put(_ahead(), int(PC_FLICKERS[task["clock"]]) | SOLID)
	if task["clock"] < PC_FLICKERS.keys().back():
		return false
	requests.append({"kind": "script_enable"})
	return true


func _break_sand(task: Dictionary) -> bool: # `SpriteCB_SandPillar_BreakTop` and `_BreakBase`.
	var at: Vector2i = task["at"]
	if task["clock"] == 1:
		sound("m_rock_throw")
		_put(at + Vector2i.UP, SAND["wall"] | SOLID if _tile(at + Vector2i.UP) == SAND["top_at_wall"] else SAND["broken_top"])
		_put(at, GROUND)
	elif task["clock"] == SAND_FRAMES:
		_put(at, SAND["broken"] | SOLID)
	elif task["clock"] > SAND_FRAMES:
		requests.append({"kind": "script_enable"})
		return true
	return false


func _sound_after(task: Dictionary) -> bool:
	if task["clock"] < MAT_DELAY:
		return false
	if not String(task["name"]).is_empty():
		sound(task["name"])
	return true
