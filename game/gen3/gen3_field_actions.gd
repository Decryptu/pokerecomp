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

var field: Gen3FieldScreen
var host: Gen3ScriptHost
var events: Gen3EventData
var frlg: bool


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
	var ability: int = Gen3Mon.ability(field.data, events.party[slot]) if slot < events.party.size() else 0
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
		&"field_move": return item_move_refusal(int(field.data.item(item)["field_move"]))
	return ""


func item_move_refusal(move: int) -> String: # [method move_refusal] for a move an item stands for.
	return move_refusal(Gen3FieldMoves.doer(field.data, events, move), move) if Gen3FieldMoves.has_badge(events, move) else "cant_use_here"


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
		&"itemfinder": Gen3Itemfinder.new(self).start()
		&"vs_seeker": Gen3VsSeekerUse.new(self).start()
		&"field_move": use_move(Gen3FieldMoves.doer(field.data, events, int(field.data.item(item)["field_move"])), int(field.data.item(item)["field_move"]))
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


func ask(text: String, then: Callable) -> void: # YES or NO under [param text]; [param then] is given which once the field is its own again.
	host.freeze_for_menu()
	events.controls_locked = true
	field.message.show(Gen3Text.encode(text), "message", Gen3ScriptHost.TEXT_COLOR_DEFAULT)
	field.scene = func(_requests: Array) -> bool:
		if field.message.printing:
			return false
		field.menu.open({"choices": ["YES", "NO"], "yes_no": true, "left": 20, "top": 8})
		field.scene = _answered.bind(then)
		return false


func _answered(_requests: Array, then: Callable) -> bool:
	if field.menu.active:
		return false
	field.message.hide()
	host.unfreeze_field()
	then.call(events.var_get(Gen3ScriptServices.VAR_RESULT) == 1)
	return true


func renew_repel(row: Dictionary) -> void: # The bag's own use of one, once the player has said YES.
	var item: int = int(row["item"])
	ask("REPEL's effect wore off.\nUse another %s?" % field.data.item_name(item), func(yes: bool) -> void:
		if yes and events.bag.remove(item, 1):
			events.var_set(int(host.input.flags["repel"]), int(row["steps"]))
			field.request({"kind": "sound", "id": int(Gen3MenuScreen.SOUND_EFFECTS[host.input.engine]["repel"])}))


func tell(text: String, then: Callable) -> void: # A mod's words, as [method say] has the cartridge's.
	host.freeze_for_menu()
	events.controls_locked = true
	_show(text.replace(Gen2TextStream.PAGE_BREAK, "<PROMPT_CLEAR>"), func() -> void:
		host.unfreeze_field()
		then.call())


func _print(key: String, then: Callable) -> void: # A `menu` text in the message box, closed with A or B.
	var bytes: PackedByteArray = field.data.gen3_assets(&"menu").bytes("text_%s" % key)
	_show(host.services.filled(Gen3Text.decode_fixed(events.game, bytes, 0, bytes.size())), then)


func _show(text: String, then: Callable) -> void:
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
