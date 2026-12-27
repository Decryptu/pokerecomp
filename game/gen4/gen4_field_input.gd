class_name Gen4FieldInput
extends RefCounted
## What the player's buttons and squares start, in the order the cartridge asks (`FieldInput_Process`).

const NO_SCRIPT: int = 0xFFFF
const TREE_LAND: int = 208
const COMMON: int = 2000
const BACK_IN_FORM: int = 2064 ## `std_revert_shaymin`
const NOTICES: int = 2500 ## `SCRIPT_ID_OFFSET_BG_EVENTS`
const MOVES: int = 10000
const TELEVISION: int = 10100
const APPROACH: Dictionary[StringName, int] = {&"platinum": 3000 + 928, &"diamond": 3000 + 850, &"heartgold": 3000 + 739} ## After the last trainer's: the script of those who walk up.
const SHELVES: Dictionary[int, int] = {0xE0: 0, 0xEA: 1, 0xE1: 2, 0xE2: 3, 0xE4: 4, 0xE5: 5, 0xEB: 6, 0xEC: 7} ## By tile, from [constant NOTICES].
const SIGN_SPRITES: Array[int] = [0x5B, 0x60]
const TABLE: int = 0x80
const UNTOUCHABLE: int = 0x34 ## HeartGold: nothing is looked at from here.
const FOG_BADGE: int = 3
const SURF: int = 57
const WATERFALL: int = 127

var bystanders: Callable ## Mods' own actors: whether one on a square answers `A`.
var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


func process(pad: Gen4Pad) -> bool: ## Whether something began, so the player does not walk on.
	var player: Gen4FieldPlayer = _field.player
	var still: bool = player.arrival == Gen4FieldPlayer.Arrival.NONE or player.arrival == Gen4FieldPlayer.Arrival.END
	var over: bool = player.arrival == Gen4FieldPlayer.Arrival.END
	if _frame_script() or _trainers() or _field.features.on_idle():
		return true
	if over and player.move_state == Gen4FieldPlayer.Move.MOVING:
		_field.state.set_flag(Gen4FieldFlags.STEP, false)
		if _step():
			return true
	if _field.contest.time_up():
		return true
	if _field.moves.before_step(player.way_from(pad)):
		return true
	if over and (_field.encounters.on_step() or _read_sign()):
		return true
	return still and _start_by_button(pad)


func _start_by_button(pad: Gen4Pad) -> bool: ## What the player does standing still.
	var player: Gen4FieldPlayer = _field.player
	var held: Vector2i = Gen4FieldPlayer.way_held(pad)
	if held != Vector2i(-1, -1) and player.body.facing == player.way_from(pad) and _read_sign():
		return true
	var pressed: int = _pressed(pad)
	if pressed == PokeButton.A and _look():
		return true
	if (held.x == player.body.facing or held.y == player.body.facing) and _leave(player.body.facing):
		return true
	if pressed == PokeButton.Y:
		return _field.use_registered(0)
	if pressed == PokeButton.X:
		_field.sound(&"SEQ_SE_DP_WIN_OPEN")
		_field.rings.spare()
		_field.open_menu()
		return true
	if _field.follower.out_of_form():
		_field.run_script(BACK_IN_FORM)
		return true
	return _field.is_heartgold() and _field.rings.asks()


static func _pressed(pad: Gen4Pad) -> int:
	for button: int in [PokeButton.X, PokeButton.Y, PokeButton.A]:
		if pad.hit(button):
			return button
	return -1


func _frame_script() -> bool: ## `INIT_SCRIPT_ON_FRAME_TABLE`: the first whose variable has its value.
	for row: Array in _field.events.init_scripts.get(Gen4Events.Init.FRAME, []):
		if _field.scripts.value_of(row[0]) == _field.scripts.value_of(row[1]):
			_field.run_script(row[2])
			return true
	return false


func _trainers() -> bool: ## `FieldSystem_CheckForTrainersWantingBattle`
	var state: Gen4State = _field.state
	var pair: bool = state.flag(Gen4FieldFlags.PARTNER) or _field.able_mons() >= 2
	var seen: Dictionary = Gen4FieldSight.find(_field.crowd, state)
	if seen.is_empty():
		return false
	var trainer: int = Gen4FieldSight.trainer_of(seen.object.script_id)
	var double: bool = _field.data.trainer(trainer).get("double_battle", false)
	if double and not pair:
		return false
	var first: Gen4FieldApproach = Gen4FieldApproach.from_sight(seen, 0, false)
	_field.approaching = [first]
	if double:
		var other: Gen4Object = _field.crowd.partner_of(first.who)
		if other != null:
			var beside: Dictionary = {"object": other, "distance": first.distance, "way": first.way}
			_field.approaching.append(Gen4FieldApproach.from_sight(beside, 1, false))
	elif pair:
		var second: Dictionary = _second_stranger(first.who)
		if not second.is_empty():
			first.paired = true
			_field.approaching.append(Gen4FieldApproach.from_sight(second, 1, true))
	_field.player.forget_move()
	_field.crowd.set_paused(true)
	if _field.follower.body() != null: ## The script waits for it to come up.
		_field.follower.body().paused = false
	_field.run_script(APPROACH[_field.family])
	return true


func _second_stranger(first: Gen4Object) -> Dictionary:
	var seen: Dictionary = Gen4FieldSight.find(_field.crowd, _field.state, first)
	if seen.is_empty() or _field.data.trainer(Gen4FieldSight.trainer_of(seen.object.script_id)).get("double_battle", false):
		return {}
	return seen


func _step() -> bool: ## `Field_ProcessStep`
	var body: Gen4Object = _field.player.body
	if _field.features.on_step():
		return true
	var way: int = Gen4FieldTiles.SLIDES.find(body.under)
	if way >= 0:
		_field.run_task(_field.warps.spin.bind(way))
		return true
	_field.ambience.listen()
	for row: Dictionary in _field.events.triggers:
		if Rect2i(row.x, row.z, row.width, row.length).has_point(Vector2i(body.tile.x, body.tile.z)) and _field.scripts.value_of(row.var) == row.value:
			_field.run_script(row.script)
			return true
	if _warp_on(body):
		return true
	return not _field.player.forced and _field.steps.count()


func _warp_on(body: Gen4Object) -> bool: ## `Field_CheckTransition`: squares that carry off whoever stands there.
	var to: Dictionary = _field.connection(body.tile.x, body.tile.z)
	if to.is_empty():
		return false
	var tile: int = body.under
	if tile == Gen4FieldTiles.ESCALATOR or tile == Gen4FieldTiles.ESCALATOR_FLIP:
		if body.facing < Gen4Object.Way.WEST:
			return false
		to.way = Gen4Object.opposite(body.facing) if tile == Gen4FieldTiles.ESCALATOR_FLIP else body.facing
		return _go(to, Gen4FieldWarps.Kind.MOVING_STAIRS)
	if tile == Gen4FieldTiles.WARP_ENTRANCES[Gen4Object.Way.NORTH] or tile == Gen4FieldTiles.WARPS[Gen4Object.Way.NORTH]:
		to.way = Gen4Object.Way.NORTH
		return _go(to, Gen4FieldWarps.kind_between(_field.header, _field.header_of(to.map)))
	if tile == Gen4FieldTiles.WARP_PANEL:
		to.way = body.facing
		_field.remember_exit(to.map)
		_field.run_task(_field.warps.step_through.bind(to))
		return true
	if tile == Gen4FieldTiles.LADDER_DOWN and _field.is_heartgold():
		to.way = Gen4Object.Way.NORTH
		return _go(to, Gen4FieldWarps.Kind.LADDER_DOWN)
	return false


func _go(to: Dictionary, kind: int) -> bool:
	_field.remember_exit(to.map)
	_field.run_task(_field.warps.take.bind(to, kind))
	return true


func _leave(way: int) -> bool: ## `Field_CheckMapTransition`: walking against a door or the edge of a mat.
	var body: Gen4Object = _field.player.body
	if _field.features.on_push(way):
		return true
	var here: int = body.under
	if _field.is_heartgold() and (here == Gen4FieldTiles.LADDER_NORTH or here == Gen4FieldTiles.LADDER_SOUTH):
		var up: Dictionary = _field.connection(body.tile.x, body.tile.z)
		if up.is_empty() or way != (Gen4Object.Way.NORTH if here == Gen4FieldTiles.LADDER_NORTH else Gen4Object.Way.SOUTH):
			return false
		up.way = way
		return _go(up, Gen4FieldWarps.Kind.LADDER)
	var ahead: Vector3i = body.ahead(way)
	if not _field.ground.blocked(ahead.x, ahead.z):
		return false
	if _field.ground.behaviour(ahead.x, ahead.z) == Gen4FieldTiles.DOOR:
		var door: Dictionary = _field.connection(ahead.x, ahead.z)
		if not door.is_empty():
			door.way = _field.features.way_through(Vector2i(ahead.x, ahead.z), way)
			return _go(door, Gen4FieldWarps.Kind.DOOR)
	return _leave_square(way, here)


func _leave_square(way: int, here: int) -> bool:
	var stairs: bool = here == Gen4FieldTiles.STAIRS_EAST or here == Gen4FieldTiles.STAIRS_WEST
	var side: int = Gen4FieldTiles.warp_side(here)
	if side != way or not stairs and here not in Gen4FieldTiles.WARP_ENTRANCES and here not in Gen4FieldTiles.WARPS:
		return false
	var body: Gen4Object = _field.player.body
	var to: Dictionary = _field.connection(body.tile.x, body.tile.z)
	if to.is_empty():
		return false
	to.way = way
	return _go(to, Gen4FieldWarps.Kind.STAIRS if stairs else Gen4FieldWarps.kind_between(_field.header, _field.header_of(to.map)))


func facing_object() -> Gen4Object: ## `sub_0203C9D4`: also across a counter.
	var body: Gen4Object = _field.player.body
	var to: Vector3i = _field.player.facing_square()
	if _field.ground.behaviour(to.x, to.z) == TABLE:
		to += to - body.tile
	return _field.crowd.at(to, body)


func _whom_to_ask() -> Gen4Object: ## `sub_0203CA40`: only on the player's own level.
	var who: Gen4Object = facing_object()
	return who if who != null and who.level() == _field.player.body.level() else null


func _look() -> bool: ## `A`: somebody, something written, or the square itself.
	var player: Gen4FieldPlayer = _field.player
	var who: Gen4Object = _whom_to_ask()
	if who != null:
		if player.settled():
			player.stop()
		if _field.features.talks(who):
			return true
		_field.run_script(0 if who.trainer == 9 else who.script_id, who)
		return true
	for script: int in [_sign_ahead(player.body), _field.features.look(), _tile_script(tile_looked_at()), MOVES + 14 if at_tree() else NO_SCRIPT]:
		if script != NO_SCRIPT:
			_field.run_script(script)
			return true
	var to: Vector3i = player.body.ahead(player.body.facing)
	return bystanders.is_valid() and bystanders.call(Vector2i(to.x, to.z), player.body.facing)


func tile_looked_at() -> int:
	return _field.player.tile_ahead(_field.player.heading())


func at_tree() -> bool: ## `FieldSystem_FacingModelIsHeadbuttTree`: one block has them everywhere.
	var at: Vector3i = _field.player.body.ahead(_field.player.body.facing)
	return _field.is_heartgold() and (tile_looked_at() == Gen4FieldTiles.HEADBUTT or _field.ground.matrix.land(at.x >> 5, at.z >> 5) == TREE_LAND)


func _sign_ahead(body: Gen4Object) -> int: ## `FieldEvent_GetInteractedBgEventScript`
	var at: Vector3i = body.ahead(body.facing)
	if _field.player.guide != null:
		return NO_SCRIPT
	for row: Dictionary in _field.events.signs:
		if row.x != at.x or row.z != at.z:
			continue
		if row.kind == Gen4Events.SignKind.HIDDEN_ITEM:
			if not _field.state.flag(_field.scripts.hidden_item_flag(row.script)):
				return row.script
		elif _faces(body.facing, row.facing):
			return row.script
	return NO_SCRIPT


static func _faces(way: int, wanted: int) -> bool: ## `BG_EVENT_DIR_*`: north, east, west, south, all, sideways, up and down.
	match way:
		Gen4Object.Way.NORTH:
			return wanted in [0, 4, 6]
		Gen4Object.Way.SOUTH:
			return wanted in [3, 4, 6]
		Gen4Object.Way.WEST:
			return wanted in [2, 4, 5]
	return wanted in [1, 4, 5]


func _read_sign() -> bool: ## `Field_CheckSign`: read by walking up to it.
	var body: Gen4Object = _field.player.body
	if body.facing != Gen4Object.Way.NORTH:
		return false
	var who: Gen4Object = null if _field.is_heartgold() else _whom_to_ask()
	if who != null and who.gfx >= SIGN_SPRITES[0] and who.gfx <= SIGN_SPRITES[1]:
		_field.run_script(who.script_id, who)
		return true
	var at: Vector3i = body.ahead(body.facing)
	for row: Dictionary in _field.events.signs:
		if row.x == at.x and row.z == at.z and row.kind == Gen4Events.SignKind.WALL_SIGN:
			_field.run_script(row.script)
			return true
	return false


func _tile_script(tile: int) -> int: ## `Field_TileBehaviorToScript`
	var gold: bool = _field.is_heartgold()
	var body: Gen4Object = _field.player.body
	var north: bool = body.facing == Gen4Object.Way.NORTH
	if gold and body.under == UNTOUCHABLE:
		return NO_SCRIPT
	if tile == Gen4FieldTiles.PC and north:
		return COMMON + (10 if gold else 18)
	if tile == Gen4FieldTiles.TV and north:
		return TELEVISION
	if tile == Gen4FieldTiles.TOWN_MAP:
		return NOTICES + 8
	if SHELVES.has(tile):
		return NOTICES + SHELVES[tile]
	if tile == Gen4FieldTiles.BIKE_PARKING and not gold:
		return COMMON + 30
	return _move_script(tile, body.facing, gold)


func _move_script(tile: int, way: int, gold: bool) -> int:
	var surfing: bool = _field.player.ride == Gen4FieldPlayer.Ride.SURF
	if tile == (Gen4FieldTiles.ROCK_CLIMB_NORTH_SOUTH if way < 2 else Gen4FieldTiles.ROCK_CLIMB_EAST_WEST):
		return MOVES + 3
	if tile == Gen4FieldTiles.WATERFALL and (surfing or not gold):
		return MOVES + (5 if gold else 6)
	if tile == Gen4FieldTiles.HEADBUTT and gold:
		return MOVES + 14
	if tile == Gen4FieldTiles.WHIRLPOOL and gold and surfing:
		return MOVES + 16
	var badge: bool = _field.state.badges >> FOG_BADGE & 1 != 0
	if not surfing and badge and _field.player.body.on_water(_field.ground, tile) and _field.moves.doer(SURF) >= 0:
		return MOVES + 4
	return NO_SCRIPT
