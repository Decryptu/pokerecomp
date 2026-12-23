class_name Gen3FieldActions
extends RefCounted # What the party menu's field moves and the bag's key items ask of the field: `SetUpFieldMove_*` and `ItemUseOutOfBattle_*` first, then their effect once the field is lit.

const CUT: int = 15
const FLY: int = 19
const SURF: int = 57
const STRENGTH: int = 70
const DIG: int = 91
const TELEPORT: int = 100
const WATERFALL: int = 127
const FLASH: int = 148
const SWEET_SCENT: int = 230
const ROCK_SMASH: int = 249
const SECRET_POWER: int = 290
const DIVE: int = 291
const ROCK: int = 86 # `OBJ_EVENT_GFX_BREAKABLE_ROCK` and `_PUSHABLE_BOULDER`.
const FRLG_ROCK: int = 96
const BOULDER: int = 87
const FRLG_BOULDER: int = 97
const FAST_WATER: int = 0x11
const WATERFALL_CELL: int = 0x13
const CYCLING_MAPS: Array[Vector2i] = [Vector2i(3, 35), Vector2i(3, 36)]
const CYCLING_ROAD: Dictionary = {&"ruby": 0x82B, &"firered": 0x830, &"emerald": 0x88B} # `FLAG_SYS_CYCLING_ROAD`.
const RAILS: Array[int] = [0xD3, 0xD4, 0xD5, 0xD6]
const BIKES: Dictionary = {259: Gen3PlayerAvatar.Flag.MACH_BIKE, 272: Gen3PlayerAvatar.Flag.ACRO_BIKE, 360: Gen3PlayerAvatar.Flag.MACH_BIKE}
const RIDING: int = Gen3PlayerAvatar.Flag.MACH_BIKE | Gen3PlayerAvatar.Flag.ACRO_BIKE
const ON_WATER: int = Gen3PlayerAvatar.Flag.SURFING | Gen3PlayerAvatar.Flag.UNDERWATER
const ITEMFINDER_BEEPS: int = 4
const REACH := Vector2i(7, 5)
const GAME_STAT_ITEMFINDER: int = 39
const TURNS: Array[int] = [2, 4, 1, 3] # `sClockwiseDirections`.

var field: Gen3FieldScreen
var host: Gen3ScriptHost
var events: Gen3EventData
var frlg: bool
var _under_foot: Dictionary = {} # FireRed's buried item the player stands on.


func _init(screen: Gen3FieldScreen) -> void:
	field = screen
	host = screen.host
	events = host.objects.events
	frlg = host.avatar.frlg


func move_refusal(slot: int, move: int) -> String: # Empty when the move works here, else a `menu` text.
	if move != TELEPORT and host.avatar.braille_puzzle(move) != 0:
		return ""
	match move:
		CUT: return "" if _cut_effect(slot) >= 0 else "nothing_to_cut"
		SURF: return _surf_refusal()
		FLASH: return _flash_refusal()
		STRENGTH: return _allowed(_in_front(FRLG_BOULDER if frlg else BOULDER))
		ROCK_SMASH: return _allowed(_in_front(FRLG_ROCK if frlg else ROCK))
		FLY, TELEPORT: return _allowed(_map_type() in Gen3FieldInput.OUTDOOR_SURFACE_MAP_TYPES)
		DIVE: return _allowed(host.set_dive_warp())
		WATERFALL: return _allowed(_behavior_ahead() == WATERFALL_CELL and host.avatar.flags & Gen3PlayerAvatar.Flag.SURFING != 0
			and host.avatar.object().facing == Gen3ObjectEvents.Direction.NORTH)
		DIG: return _allowed(host.can_dig())
		SECRET_POWER: return _allowed(not frlg and host.objects.secret_power.set_up(host.avatar.object()) >= 0)
	return ""


func has_text(key: String) -> bool:
	return field.data.gen3_assets(&"menu").has("text_%s" % key)


func _allowed(works: bool) -> String:
	return "" if works else "cant_use_here"


func _flash_refusal() -> String:
	var lit: bool = events.flag_get(Gen3FieldWindows.FLAG_FLASH[host.input.engine])
	if not bool(host.objects.camera.header.get("cave", false)):
		return "cant_use_here"
	return "in_use_already" if lit and has_text("in_use_already") else _allowed(not lit)


func _surf_refusal() -> String:
	if host.avatar.flags & Gen3PlayerAvatar.Flag.SURFING:
		return "already_surfing"
	if frlg and _behavior_ahead() == FAST_WATER:
		return "current_too_fast"
	if host.avatar.facing_fishable_water():
		return ""
	return "enjoy_cycling" if frlg and Vector2i(host.objects.camera.group, host.objects.camera.number) in CYCLING_MAPS else "cant_surf"


func use_move(slot: int, move: int) -> void:
	if host.use_braille_puzzle(move, slot):
		return
	match move:
		CUT:
			var effect: int = _cut_effect(slot)
			if effect == Gen3CutGrass.FLDEFF_USE_CUT_ON_TREE:
				host.use_script("use_cut", slot)
			else:
				_start(effect, slot)
		SURF: _start(Gen3PlayerAvatar.FLDEFF_USE_SURF, slot)
		WATERFALL: _start(Gen3PlayerAvatar.FLDEFF_USE_WATERFALL, slot)
		DIVE: _start(Gen3PlayerAvatar.FLDEFF_USE_DIVE, slot)
		FLASH: host.use_flash(slot)
		STRENGTH: host.use_script("use_strength", slot)
		ROCK_SMASH: host.use_script("use_rock_smash", slot)
		DIG: host.use_dig(slot)
		TELEPORT: host.use_teleport(slot)
		SWEET_SCENT: host.use_sweet_scent(slot)
		SECRET_POWER: host.start(host.objects.secret_power.set_up(host.avatar.object()))


func _start(effect: int, slot: int) -> void:
	for row: Dictionary in host.use_field_effect(effect, slot):
		field.request(row)


func _cut_effect(slot: int) -> int:
	var species: int = int(events.party[slot]["species"]) if slot < events.party.size() else 0
	var abilities: Array = field.data.species(species).get("abilities", [0, 0])
	var ability: int = int(abilities[int(events.party[slot].get("ability", 0)) & 1]) if slot < events.party.size() and abilities.size() > 1 else 0
	return host.objects.cut_grass.set_up(host.avatar.object(), ability)


func _in_front(graphics: int) -> bool: # CheckObjectGraphicsInFrontOfPlayer.
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	var slot: int = host.objects.at_position(player.current + Gen3FieldCamera.DIRECTIONS[player.facing], player.previous_elevation)
	if slot < 0 or host.objects.objects[slot].graphics_id != graphics:
		return false
	events.var_set(Gen3ScriptHost.VAR_LAST_TALKED, host.objects.objects[slot].local_id)
	return true


func _behavior_ahead() -> int:
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	var at: Vector2i = player.current + Gen3FieldCamera.DIRECTIONS[player.facing]
	return host.objects.camera.grid.behavior_at(at.x, at.y) & 0xFF


func _map_type() -> int:
	return int(host.objects.camera.header.get("map_type", 0))


func fly(slot: int, target: Dictionary) -> void: # `Task_UseFly` and `Task_FlyIntoMap`.
	var objects: Gen3ObjectEvents = host.objects
	host.freeze_for_menu()
	events.controls_locked = true
	var mon: Dictionary = events.party[slot]
	objects.fly.fly_out(host.avatar, int(mon["species"]), int(mon.get("personality", 0)), int(mon.get("ot_id", 0)), Gen3FieldWeather.Fade.TO_BLACK)
	field.scene = func(_requests: Array) -> bool:
		if host.objects.field_effect_active(Gen3Fly.FLDEFF_USE_FLY) or field.vram.palette.fade_active:
			return false
		host.reset_travel()
		field.enter(target)
		field.fade_in()
		host.avatar.object().invisible = true
		host.freeze_for_menu()
		events.controls_locked = true
		field.scene = _land
		return false


func _land(_requests: Array) -> bool:
	if field.vram.palette.fade_active:
		return false
	host.objects.fly.fly_in(host.avatar)
	field.scene = func(_rows: Array) -> bool:
		if host.objects.field_effect_active(Gen3Fly.FLDEFF_FLY_IN):
			return false
		host.unfreeze_field()
		return true
	return false


func item_refusal(item: int) -> String: # What the bag says instead of closing; empty for an item that can be used here.
	match Gen3ItemUse.kind(field.data, item):
		&"bike": return _bike_refusal()
		&"rod": return "" if host.avatar.can_fish() else "dads_advice"
		&"escape_rope":
			var escapes: bool = Gen3Warp.allows_escape(events.game, host.objects.camera.header) and host.warps.has_escape_destination(field.data)
			return "" if escapes else "dads_advice"
		&"wailmer_pail": return "" if host.water_tree() else "dads_advice"
		&"vs_seeker":
			var seeker: Gen3VsSeeker = host.rematches as Gen3VsSeeker
			return "" if seeker != null and seeker.usable() else "dads_advice"
	return ""


func _bike_refusal() -> String:
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	var behavior: int = host.objects.camera.grid.behavior_at(player.current.x, player.current.y) & 0xFF
	if events.flag_get(CYCLING_ROAD[host.input.engine]) or not frlg and behavior in RAILS:
		return "cant_dismount"
	var camera: Gen3FieldCamera = host.objects.camera
	var rides: bool = host.input.biking_allowed(Vector2i(camera.group, camera.number), camera.header) and host.avatar.flags & ON_WATER == 0 \
		and not host.avatar.running_disallowed_by_behavior(behavior)
	return "" if rides else "dads_advice"


func use_item(item: int) -> bool: # Whether the field itself does what [param item] is for.
	match Gen3ItemUse.kind(field.data, item):
		&"bike": _get_on_or_off(int(BIKES.get(item, Gen3PlayerAvatar.Flag.MACH_BIKE)))
		&"rod": host.use_fishing_rod(item)
		&"escape_rope": field.use_escape_rope()
		&"wailmer_pail": host.show_watering()
		&"itemfinder": _search()
		&"vs_seeker": Gen3VsSeekerUse.new(self).start()
		_: return false
	return true


func _get_on_or_off(bike: int) -> void: # `GetOnOffBike`.
	host.unfreeze_field()
	if host.avatar.flags & RIDING:
		host.avatar.transition(Gen3PlayerAvatar.Flag.ON_FOOT)
		events.saved_music = 0
		field.request({"kind": "field_music"})
		return
	if frlg:
		field.request({"kind": "sound", "name": "bike_bell"})
	host.avatar.transition(bike)
	field.request({"kind": "music", "name": "cycling", "saved": true})


func say(key: String, then: Callable = Callable()) -> void: # `DisplayItemMessageOnField`, then the field's own again.
	host.freeze_for_menu()
	events.controls_locked = true
	_print(key, func() -> void:
		host.unfreeze_field()
		if then.is_valid():
			then.call())


func _print(key: String, then: Callable) -> void: # A `menu` text in the message box, closed with A or B.
	var bytes: PackedByteArray = field.data.gen3_assets(&"menu").bytes("text_%s" % key)
	var text: String = Gen3Text.expand_placeholders(Gen3Text.decode_fixed(events.game, bytes, 0, bytes.size()), host.services.placeholders())
	field.message.show(Gen3Text.encode(text), "message", Gen3ScriptHost.TEXT_COLOR_DEFAULT)
	field.scene = func(_requests: Array) -> bool:
		if field.message.printing or not field.pressed_any([PokeButton.A, PokeButton.B]):
			return false
		field.message.hide()
		then.call()
		return true


func tell_faints(names: Array, then: Callable) -> void: # `Task_TryFieldPoisonWhiteOut`: a message for each that fainted.
	if names.is_empty():
		then.call()
		return
	host.services.strings[0] = String(names[0])
	_print("poison_fainted", tell_faints.bind(names.slice(1), then))


func _search() -> void: # The Itemfinder.
	events.increment_stat(GAME_STAT_ITEMFINDER)
	var found: Array = nearest_hidden_item()
	_under_foot = {}
	if found.is_empty():
		say("finder_nothing")
		return
	host.freeze_for_menu()
	events.controls_locked = true
	var delta: Vector2i = found[0]
	_under_foot = found[1] if bool(found[1].get("underfoot", false)) else {}
	var beeps: int = ITEMFINDER_BEEPS if not frlg or maxi(absi(delta.x), absi(delta.y)) <= 3 else 2
	var period: int = 25 if frlg else 32
	var clock: Array[int] = [0]
	field.scene = func(requests: Array) -> bool:
		if clock[0] % period == 0:
			if clock[0] / period == beeps:
				_point_at(delta)
				return false
			requests.append({"kind": "sound", "name": "itemfinder"})
		clock[0] += 1
		return false


func _point_at(delta: Vector2i) -> void: # The player turns to it, or all the way round on top of it.
	if delta == Vector2i.ZERO:
		var turn: Array[int] = [maxi(TURNS.find(host.avatar.object().facing), 0), 0]
		field.scene = func(_requests: Array) -> bool:
			if not _turned():
				return false
			turn[1] += 1
			if turn[1] > TURNS.size():
				say("finder_underfoot", _dig_up if not _under_foot.is_empty() else Callable())
			else:
				_face(TURNS[(turn[0] + turn[1]) % TURNS.size()])
			return false
		return
	if absi(delta.x) > absi(delta.y):
		_face(Gen3ObjectEvents.Direction.WEST if delta.x < 0 else Gen3ObjectEvents.Direction.EAST)
	else:
		_face(Gen3ObjectEvents.Direction.NORTH if delta.y < 0 else Gen3ObjectEvents.Direction.SOUTH)
	field.scene = func(_requests: Array) -> bool:
		if _turned():
			say("finder_nearby")
		return false


func _dig_up() -> void: # `SetUnderfootHiddenItem`, then its script.
	events.var_set(Gen3ScriptHost.VAR_0X8004, host.input.hidden_item_flag(_under_foot))
	events.var_set(Gen3ScriptHost.VAR_0X8005, int(_under_foot["item"]))
	events.var_set(Gen3ScriptHost.VAR_0X8006, 1)
	host.use_script("dig_up_item")


func _face(direction: int) -> void:
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	Gen3ObjectEvents.clear_held_movement(player)
	Gen3ObjectEvents.unfreeze(player)
	host.objects.set_held_movement(player, host.avatar.action(&"in_place_fast", direction))


func _turned() -> bool:
	var player: Gen3ObjectEvents.ObjectEvent = host.avatar.object()
	return not Gen3ObjectEvents.movement_overridden(player) or Gen3ObjectEvents.held_movement_status(player) == 1


func nearest_hidden_item() -> Array: # The cells from the player to it, then its event; empty for none in reach.
	var at: Vector2i = host.avatar.object().current - Vector2i.ONE * Gen3MapGrid.MAP_OFFSET
	var camera: Gen3FieldCamera = host.objects.camera
	var best: Array = _nearest_of(camera.group, camera.number, at, [])
	for row: Dictionary in camera.header.get("connections", []):
		var other: Dictionary = field.data.world_map_header(int(row["group"]), int(row["number"]))
		var offset: int = int(row["offset"])
		var corner: Vector2i
		match int(row["direction"]):
			Gen3MapGrid.Connection.SOUTH: corner = Vector2i(offset, int(camera.header["height"]))
			Gen3MapGrid.Connection.NORTH: corner = Vector2i(offset, -int(other["height"]))
			Gen3MapGrid.Connection.WEST: corner = Vector2i(-int(other["width"]), offset)
			Gen3MapGrid.Connection.EAST: corner = Vector2i(int(camera.header["width"]), offset)
			_: continue
		best = _nearest_of(int(row["group"]), int(row["number"]), at - corner, best)
	return best


func _nearest_of(group: int, number: int, at: Vector2i, best: Array) -> Array: # `SetDistanceOfClosestHiddenItem`.
	for row: Dictionary in field.data.world_map_events(group, number).get("backgrounds", []):
		if int(row["kind"]) not in Gen3FieldInput.HIDDEN_ITEM_KINDS or events.flag_get(host.input.hidden_item_flag(row)):
			continue
		var delta: Vector2i = Vector2i(int(row["x"]), int(row["y"])) - at
		if bool(row.get("underfoot", false)):
			if delta == Vector2i.ZERO:
				return [delta, row]
			continue
		if absi(delta.x) <= REACH.x and absi(delta.y) <= REACH.y and (best.is_empty() or _nearer(delta, best[0])):
			best = [delta, row]
	return best


static func _nearer(delta: Vector2i, than: Vector2i) -> bool:
	var length: int = absi(delta.x) + absi(delta.y)
	var known: int = absi(than.x) + absi(than.y)
	if length != known:
		return length < known
	return absi(delta.y) < absi(than.y) or absi(delta.y) == absi(than.y) and than.y < delta.y
