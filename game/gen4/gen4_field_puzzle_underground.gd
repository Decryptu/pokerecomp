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

enum Line { BULGING = 19, RETURN = 52, NOT_FROM_BASE = 66, DIGGING = 105 }

var own: Gen4Underground
var spots: Gen4UndergroundSpots
var heard: Array[Vector2i] = [] ## What the upper screen shows of the walls.
var _left: int = 0 ## Frames of the move under way.
var _still: int = 0
var _look_rest: int = 0
var _touch_rest: int = 0


func enter() -> void:
	own = Gen4Underground.new(field.state)
	spots = Gen4UndergroundSpots.new(own, walled)
	spots.lay(Vector2i(field.ground.matrix.width, field.ground.matrix.height) * Gen4Matrix.BLOCK)
	heard.resize(HEARD)


func walled(x: int, z: int) -> bool: ## Also far from the player, where the land is not loaded.
	var land: Gen4Land = field.ground.land(x / Gen4Matrix.BLOCK, z / Gen4Matrix.BLOCK)
	return land == null or land.blocked(x % Gen4Matrix.BLOCK, z % Gen4Matrix.BLOCK)


func square() -> Vector2i:
	var tile: Vector3i = field.player.body.tile
	return Vector2i(tile.x, tile.z)


func ahead() -> Vector2i:
	return square() + Gen4Object.STEPS[field.player.body.facing]


func step() -> void: ## `Mining_SendNormalRadarResults`
	if _left > 0:
		_still = 0
	elif _still < HEARS_AFTER + HEARD:
		_still += 1
		var number: int = _still - HEARS_AFTER
		if number >= 0 and number < HEARD:
			heard[number] = spots.within_earshot(square(), field.state.random)


func on_idle() -> bool: ## `FieldInput_Process_Underground`, then `CommPlayer_Move`: nothing else is asked down here.
	_left = maxi(_left - 1, 0)
	if _left == 0 and not _acts(field.pad):
		_move(field.pad)
	return true


func _acts(pad: Gen4Pad) -> bool:
	_look_rest = maxi(_look_rest - 1, 0)
	if pad.hit(PokeButton.A):
		if _look_rest == 0 or _touch_rest == 0:
			_look_rest = LOOK_REST
			return _look()
	elif pad.hit(PokeButton.X):
		field.sound(&"SEQ_SE_DP_WIN_OPEN")
		field.run_task(_open_menu)
		return true
	elif _look_rest > 0 or _touch_rest > 0:
		_touch_rest = maxi(_touch_rest - 1, 0)
	elif pad.touched:
		_touch_rest = TOUCH_REST
		field.run_task(_listen.bind(pad.touch))
		return true
	return false


func _look() -> bool: ## `UndergroundMan_ProcessInteractEvent`
	if spots.has(ahead()):
		field.run_task(_dig.bind(ahead()))
		return true
	return false


func _move(pad: Gen4Pad) -> void:
	var body: Gen4Object = field.player.body
	var held: int = WAYS.find_custom(func(button: int) -> bool: return button in pad.held)
	if held < 0:
		if not body.ready():
			body.order(Gen4ObjectAction.FACE + body.facing)
		return
	var way: int = WAY_OF[WAYS[held]]
	if way != body.facing:
		body.order(Gen4ObjectAction.SPOT_FAST + way)
		_left = TURN
	elif _stopped(ahead()):
		if body.ready() or body.action != Gen4ObjectAction.SPOT_SLOW + way:
			body.order(Gen4ObjectAction.SPOT_SLOW + way)
		_left = BUMP
	else:
		var runs: bool = PokeButton.B in pad.held
		body.order((Gen4ObjectAction.RUN if runs else Gen4ObjectAction.WALK) + way)
		_left = RUN if runs else STEP
		if own.step():
			Gen4FieldRecords.score(field.state, field.family, Gen4Underground.Score.STEPS)


func _stopped(at: Vector2i) -> bool: ## `CommPlayer_CheckCollision`
	return walled(at.x, at.y) or field.events.objects.any(func(row: Dictionary) -> bool: return row.x == at.x and row.z == at.y)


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
	out.lay(Gen4Mining.odds(field.state.trainer_id, field.national_dex()), not own.kept.get("mined", false), own.dug_before)
	return out


func _open_menu() -> void:
	while true:
		var chosen: Variant = await field.ask({"kind": "underground_menu"})
		if chosen == Gen4StartMenu.CLOSE:
			return
		if chosen != &"go_up":
			continue
		if not Gen4Underground.in_tunnels(square().x, square().y):
			await field.ask({"kind": "notice", "text": line(Line.NOT_FROM_BASE)})
			return
		if await asks(Line.RETURN):
			field.run_task(field.items.kit.go_up)
			return
