class_name Gen4FieldPuzzleUnderground
extends Gen4FieldPuzzle
## Sinnoh's Underground on foot, where the console moves the player as one of up to eight (`comm_player_manager.c`,
## `underground/manager.c`): what the buttons and the pen do there, and what standing still tells of.

const TURN: int = 4 ## Frames.
const BUMP: int = 4
const STEP: int = 8
const RUN: int = 4
const WAYS: Array[int] = [PokeButton.LEFT, PokeButton.RIGHT, PokeButton.UP, PokeButton.DOWN] ## The first one held counts.
const WAY_OF: Dictionary[int, int] = {
	PokeButton.LEFT: Gen4Object.Way.WEST, PokeButton.RIGHT: Gen4Object.Way.EAST, PokeButton.UP: Gen4Object.Way.NORTH, PokeButton.DOWN: Gen4Object.Way.SOUTH,
}
const LOOK_REST: int = 8 ## Frames before the next look or touch counts.
const TOUCH_REST: int = 30
const HEARS_AFTER: int = 20 ## Frames of standing still.
const HEARD: int = 8 ## Spots, one a frame.
const GLINT_EVERY: int = 20 ## Frames between two buried spheres', of the most there can be.
const GLINT := Vector2i(92, 164) ## A model of `fldeff` and its animation.

enum Line { TRAP_FOUND = 18, BULGING = 19, RETURN = 52, NOT_FROM_BASE = 66, SPHERE_FOUND = 69, GREW = 75, NO_ROOM_FOR_TRAP = 78, NO_ROOM_FOR_SPHERE = 83, TOOK_TRAP = 90, DUG_SPHERE = 95, DIGGING = 105 }

var own: Gen4Underground
var spots: Gen4UndergroundSpots
var traps: Gen4UndergroundTraps
var pockets: Gen4UndergroundPockets
var base: Gen4UndergroundBase
var scan: Gen4UndergroundScan ## Of the PC, instead of what is heard. Null for none.
var heard: Array[Vector2i] = [] ## Of the walls, by standing still.
var _left: int = 0 ## Frames of the move under way.
var _still: int = 0
var _look_rest: int = 0
var _touch_rest: int = 0
var _glint: int = 0
var _disarmed: Array[int] = [] ## The traps of others taken since the way down.
var _places: Dictionary[StringName, Vector2i] = {} ## Where the cursor of each list was left.


func enter() -> void:
	own = Gen4Underground.new(field.state)
	spots = Gen4UndergroundSpots.new(own, walled)
	spots.lay(Vector2i(field.ground.matrix.width, field.ground.matrix.height) * Gen4Matrix.BLOCK)
	heard.resize(HEARD)
	traps = Gen4UndergroundTraps.new(self)
	pockets = Gen4UndergroundPockets.new(self)
	base = Gen4UndergroundBase.new(self)
	base.show()
	traps.show_laid()
	field.crowd.shadowless = true ## `MapObjectMan_SetEndMovement`


func leave() -> void:
	field.crowd.shadowless = false
	Gen4TelevisionNews.disarmed(field.state, _disarmed)


func walled(x: int, z: int) -> bool: ## Also far from the player, where the land is not loaded.
	var land: Gen4Land = field.ground.land(x / Gen4Matrix.BLOCK, z / Gen4Matrix.BLOCK)
	return land == null or land.blocked(x % Gen4Matrix.BLOCK, z % Gen4Matrix.BLOCK)


func square() -> Vector2i:
	var tile: Vector3i = field.player.body.tile
	return Vector2i(tile.x, tile.z)


func ahead() -> Vector2i:
	return square() + Gen4Object.STEPS[field.player.body.facing]


func step() -> void: ## `Mining_SendNormalRadarResults`, `Spheres_AdvanceBuriedSphereSparkleTimer`
	traps.step()
	if scan != null and scan.step():
		field.sound(&"SEQ_SE_PL_UG_006")
	_glint = (_glint + 1) % (Gen4Underground.MOST_BURIED * GLINT_EVERY)
	var buried: Array = own.list("buried")
	if _glint % GLINT_EVERY == GLINT_EVERY / 2 and _glint / GLINT_EVERY < buried.size():
		sparkle(Vector2i(int(buried[_glint / GLINT_EVERY][1]), int(buried[_glint / GLINT_EVERY][2])))
	if _left > 0:
		_still = 0
	elif _still < HEARS_AFTER + HEARD:
		_still += 1
		var number: int = _still - HEARS_AFTER
		if number >= 0 and number < HEARD:
			heard[number] = spots.within_earshot(square(), field.state.random)


func marks() -> Array[Vector2i]: ## `UndergroundMan_GetRadarItemXCoord`: what the upper screen shows.
	if base.closed():
		return []
	return scan.shown() if scan != null else heard


func on_idle() -> bool: ## `FieldInput_Process_Underground`, then `CommPlayer_Move`: nothing else is asked down here.
	_left = maxi(_left - 1, 0)
	_look_rest = maxi(_look_rest - 1, 0)
	if _left > 0:
		_touches(field.pad, false)
	elif not traps.springs() and not base.springs() and (traps.trap != Gen4UndergroundTraps.Trap.NONE or not _acts(field.pad)):
		_move(field.pad)
	return true


func _acts(pad: Gen4Pad) -> bool:
	if pad.hit(PokeButton.A):
		if _look_rest == 0 or _touch_rest == 0:
			_look_rest = LOOK_REST
			return _look()
	elif pad.hit(PokeButton.X):
		field.sound(&"SEQ_SE_DP_WIN_OPEN")
		field.run_task(_open_menu)
		return true
	return _touches(pad, true)


func _touches(pad: Gen4Pad, answers: bool) -> bool: ## `UndergroundMan_CheckForTouchInput`: one in mid-step only takes the time.
	if _look_rest > 0 or _touch_rest > 0:
		_touch_rest = maxi(_touch_rest - 1, 0)
		return false
	if not pad.touched:
		return false
	_touch_rest = TOUCH_REST
	if answers:
		field.run_task(_listen.bind(pad.touch))
	return answers


func _look() -> bool: ## `UndergroundMan_ProcessInteractEvent`
	var at: Vector2i = ahead()
	if spots.trap_at(at) != 0:
		field.run_task(_disengage.bind(at))
	elif spots.has(at):
		field.run_task(_dig.bind(at))
	elif base.look(at):
		return true
	elif occupied(at):
		field.run_task(_talk.bind(at))
	elif not spots.sphere_at(at).is_empty():
		field.run_task(_dig_sphere.bind(at))
	else:
		return false
	return true


func _talk(at: Vector2i) -> void: ## `UndergroundVendors_StartShopMenuTask`
	var who: Gen4Object = field.crowd.at(Vector3i(at.x, field.player.body.tile.y, at.y))
	if who != null:
		who.order(Gen4ObjectAction.FACE + Gen4Object.STEPS.find(square() - at))
	await Gen4UndergroundShop.new(self, at).open()


func _disengage(at: Vector2i) -> void: ## `Traps_TryDisengageTrap`
	if not own.has_room("traps"):
		await field.ask({"kind": "notice", "text": line(Line.NO_ROOM_FOR_TRAP)})
		return
	var laid: int = own.list("laid").size()
	var trap: int = spots.take_trap(at)
	if own.list("laid").size() == laid:
		_disarmed.append(trap)
	traps.hide_one(at)
	own.list("traps").append(trap)
	field.sound(&"SEQ_SE_DP_PIRORIRO2")
	field.put({"kind": "underground_line", "text": line(Line.TOOK_TRAP, {0: field.state.player_name})})
	await field.ask({"kind": "notice", "text": line(Line.TRAP_FOUND, {1: field.state.player_name, 3: Gen4Underground.text(field.data, Gen4Underground.Text.TRAPS, trap)})})


func _dig_sphere(at: Vector2i) -> void: ## `Spheres_ProcessRetrieveBuriedSphereRequest`
	var sphere: Array = spots.sphere_at(at)
	var size: int = int(sphere[3]) + int(sphere[4])
	if not own.take_sphere(int(sphere[0]), size):
		await field.ask({"kind": "notice", "text": line(Line.NO_ROOM_FOR_SPHERE)})
		return
	own.list("buried").erase(sphere)
	field.sound(&"SEQ_SE_DP_PIRORIRO2")
	var name: String = Gen4Underground.text(field.data, Gen4Underground.Text.THINGS_COUNTED, int(sphere[0]))
	field.put({"kind": "underground_line", "text": line(Line.DUG_SPHERE, {2: Gen4Underground.capital(name)})})
	var found: String = line(Line.SPHERE_FOUND, {1: str(mini(size, Gen4Underground.MOST_SIZE)), 2: name})
	await field.ask({"kind": "notice", "text": found, "keep": int(sphere[4]) > 0})
	if int(sphere[4]) > 0:
		await field.ask({"kind": "notice", "text": line(Line.GREW, {0: str(int(sphere[4]))})})


func sparkle(at: Vector2i) -> void: ## `ov5_DisplayBuriedSphereSparkle`
	field.put({
		"kind": "model_add", "tag": Gen4UndergroundTraps.Tag.GLINT + at.y * Gen4UndergroundSpots.FURTHEST.x + at.x, "archive": Gen4MapViewModels.EFFECTS, "model": GLINT.x,
		"animations": PackedInt32Array([traps.animation(GLINT.y)]), "at": Vector3(at.x + 0.5, 0.0, at.y + 0.5) * Gen4MapView.TILE,
	})


func lay_trap(trap: int, at: Vector2i) -> void:
	var laid: Array = own.list("laid")
	if laid.size() >= Gen4Underground.MOST_LAID:
		traps.hide_one(Vector2i(int(laid[0][1]), int(laid[0][2])))
	spots.lay_trap(trap, at)
	traps.show_one(trap, at)


func list(row: Dictionary, menu: StringName = &"") -> int: ## Asks a row `underground_list`; the cursor of a [param menu] is where it was left.
	row["place"] = _places.get(menu, Vector2i.ZERO)
	var out: Array = await field.ask(row)
	if menu != &"":
		_places[menu] = out[1]
	return out[0]


func _move(pad: Gen4Pad) -> void:
	var body: Gen4Object = field.player.body
	var held: int = WAYS.find_custom(func(button: int) -> bool: return button in pad.held)
	if held < 0:
		if not body.ready():
			body.order(Gen4ObjectAction.FACE + body.facing)
		return
	var way: int = WAY_OF[traps.swayed(WAYS[held])]
	if way != body.facing:
		body.order(Gen4ObjectAction.SPOT_FAST + way)
		_left = TURN
		if traps.in_hole():
			traps.turned()
	elif traps.in_hole() or base.meets(ahead()):
		return
	elif stopped(ahead()):
		if body.ready() or body.action != Gen4ObjectAction.SPOT_SLOW + way:
			body.order(Gen4ObjectAction.SPOT_SLOW + way)
		_left = BUMP
	else:
		var runs: bool = PokeButton.B in pad.held
		body.order((Gen4ObjectAction.RUN if runs else Gen4ObjectAction.WALK) + way)
		_left = RUN if runs else STEP
		traps.walked()
		if own.step():
			Gen4FieldRecords.score(field.state, field.family, Gen4Underground.Score.STEPS)


func stopped(at: Vector2i) -> bool: ## `CommPlayer_CheckCollision`
	return walled(at.x, at.y) or occupied(at) or base.stops(at)


func occupied(at: Vector2i) -> bool: ## `CommPlayer_CheckNPCCollision`
	return field.events.objects.any(func(row: Dictionary) -> bool: return row.x == at.x and row.z == at.y)


## `UndergroundMan_TouchRadarSearch`: the squares around one with traps, and those with something in the wall or the floor.
func near(at: Vector2i) -> Dictionary:
	return {
		"traps": Gen4UndergroundSpots.around(at, func(other: Vector2i) -> bool: return spots.trap_at(other) != 0),
		"things": Gen4UndergroundSpots.around(at, spots.has) + Gen4UndergroundSpots.around(at, func(other: Vector2i) -> bool: return not spots.sphere_at(other).is_empty()),
	}


func _listen(at: Vector2i) -> void:
	await field.ask({"kind": "touch_radar", "at": at})


func line(entry: int, slots: Dictionary = {}) -> String:
	return Gen4Underground.text(field.data, Gen4Underground.Text.COMMON, entry, slots)


func asks(entry: int) -> bool:
	await field.ask({"kind": "say", "text": line(entry)})
	var yes: Variant = await field.ask({"kind": "yes_no"})
	field.put({"kind": "close_box"})
	return yes == 1


func _dig(at: Vector2i) -> void: ## `Mining_ConfirmStartMiningTask`: whatever comes of it, the place is used up.
	if not await asks(Line.BULGING):
		return
	spots.remove(at)
	field.journal.note(Gen4Journal.Place.DUG)
	field.state.set_flag(Gen4Underground.DUG, true)
	field.put({"kind": "underground_line", "text": line(Line.DIGGING, {0: field.state.player_name})})
	await field.ask({"kind": "mining", "wall": _wall()})
	_still = 0


func _wall() -> Gen4Mining:
	var row: Array = Gen4Tables.ROWS[&"mining_objects"][field.data.id]
	var random: Gen3Random = field.state.random
	var out := Gen4Mining.new(Gen4Mining.read_rows(Gen4Tables.of(field.files, &"mining_objects"), row[1]), Gen4SdkRandom.new(random.next() << 16 | random.next()))
	out.lay(Gen4Mining.odds(field.data.id, field.state.trainer_id, field.national_dex()), not own.kept.get("mined", false), own.dug_before)
	return out


func _open_menu() -> void:
	while true:
		var chosen: Variant = await field.ask({"kind": "underground_menu"})
		if chosen == Gen4StartMenu.CLOSE:
			return
		if chosen in Gen4UndergroundPockets.POCKETS:
			if not await pockets.open(chosen):
				return
			continue
		if chosen == &"trainer":
			await field.ask({"kind": "underground_record", "lines": Gen4UndergroundRecords.card(field.data, own)})
			continue
		if not Gen4Underground.in_tunnels(square().x, square().y):
			await field.ask({"kind": "notice", "text": line(Line.NOT_FROM_BASE)})
			return
		if await asks(Line.RETURN):
			field.run_task(field.items.kit.go_up)
			return
