class_name Gen4UndergroundTraps
extends RefCounted
## What the Underground's traps do to the player who steps on one (`underground/traps.c`, `comm_player_manager.c`):
## carried off, dropped into a hole, turned about, or held up by what [Gen4UndergroundTrapShow] puts on the screen.
## One lasts until its effect is over or the next one is stepped on.

enum Trap {
	NONE, MOVE_UP, MOVE_RIGHT, MOVE_DOWN, MOVE_LEFT, HURL_UP, HURL_RIGHT, HURL_DOWN, HURL_LEFT, HOLE = 11, PIT, REVERSE, CONFUSE,
	SMOKE = 18, BIG_SMOKE, ROCK, ROCKFALL, FOAM, BUBBLE, ALERT, LAST_ALERT = 27, LEAF, FLOWER, EMBER, FIRE,
}
enum Line { ESCAPED = 98, STEPPED = 99, STEPPED_ON_OWN = 100, ALERT = 117 }

const WAYS: Array[Gen4Object.Way] = [Gen4Object.Way.NORTH, Gen4Object.Way.EAST, Gen4Object.Way.SOUTH, Gen4Object.Way.WEST] ## Of those that carry off.
const BACK: Dictionary[int, int] = {
	PokeButton.LEFT: PokeButton.RIGHT, PokeButton.RIGHT: PokeButton.LEFT, PokeButton.UP: PokeButton.DOWN, PokeButton.DOWN: PokeButton.UP,
}
const MOVES: int = 27 ## Squares, the last two of them only waited for.
const HURLS: int = 45
const WALKS: Dictionary[int, int] = {8: Gen4ObjectAction.WALK, 4: Gen4ObjectAction.WALK_FAST, 2: Gen4ObjectAction.WALK_FASTER} ## By the frames a square takes.
const DIZZY_STEPS: int = 30
const DIZZY_FRAMES: int = 16
const TURNS: Dictionary[int, int] = {Trap.HOLE: 8, Trap.PIT: 18} ## In the hole, until the player is out.
const DEPTHS: Dictionary[int, int] = {Trap.HOLE: 2, Trap.PIT: 3} ## Also how wide it is.
const LEAP: Array[int] = [-1, 3, 7, 11, 15]
const MARK_AT := Vector3(0.0, 25.0, -15.0)
const MARK_FIRST_AT := Vector3(0.0, 25.0, -5.0) ## For one frame.
const PUFF_AT := Vector3(8.0, 10.0, 0.0)
const FLOOR_AT := Vector3(8.5, -1.0, 5.0)
const EXCLAMATION: int = 23 ## Models of `fldeff`; a trap's own picture is so far after [constant HOLE_PICTURE].
const OK: int = 24
const HOLE_PICTURE: int = 25
const PUFF: Vector2i = Vector2i(58, 162) ## The model and its animation.
const OK_LASTS: int = 2 ## Frames, of which it is seen for one: `UndergroundPlayer_HandleEmoteDisplay` takes it away again at once.
const DIMMED: int = -4
const STEPS_BACK: int = 9 ## Frames.
const HEARD: int = 2 ## Frames until its name is told.

enum Tag { MARK = 7000, PUFF, HOLE, FLOOR = 1 << 20, GLINT = 1 << 21 } ## The last two have the square's number added.

var trap: int = Trap.NONE ## The one that holds the player.
var _tunnels: Gen4FieldPuzzleUnderground
var _field: Gen4Field
var _steps: int = 0 ## Left to be dizzy for.
var _dizzy_way: int = PokeButton.NONE
var _dizzy_for: int = 0
var _turns: int = 0
var _height: int = 0 ## In the hole or out of it, in DS units.
var _came: int = 0 ## The way the player stepped on it.
var _steps_back: bool = false
var _ok: int = 0


func _init(tunnels: Gen4FieldPuzzleUnderground) -> void:
	_tunnels = tunnels
	_field = tunnels.field


static func pace(left: int) -> int: ## Frames for a square, so many before the end of a slide. `CommPlayerMan_GetSlideMovementSpeed`
	return 8 if left < 5 else 4 if left < 10 else 2


func step() -> void: ## The mark that all is well again goes by itself.
	if _ok > 0:
		_ok -= 1
		if _ok == 0:
			_field.put({"kind": "model_remove", "tag": Tag.MARK})


func springs() -> bool: ## Whether the player stands on one. `CheckPlayerSteppedOnTrap`
	var at: Vector2i = _tunnels.square()
	if _tunnels.spots.trap_at(at) == Trap.NONE:
		return false
	_field.run_task(_set_off.bind(at))
	return true


func set_off_tool(at: Vector2i, which: int) -> void: ## `Traps_HandleTriggeredTool`: a good that works as one, and stays where it is.
	trap = which
	_came = _field.player.body.facing
	_steps_back = true
	await _go_off(at, false)


func _set_off(at: Vector2i) -> void:
	while at != Gen4UndergroundSpots.NOWHERE: ## One may carry the player onto the next.
		if trap != Trap.NONE:
			_let_go()
			_field.sound(&"SEQ_SE_DP_WIN_OPEN2")
		at = await _spring(at)


func _spring(at: Vector2i) -> Vector2i: ## Answers where the next one was stepped on.
	var own: bool = _tunnels.spots.laid_by_player(at)
	trap = _tunnels.spots.take_trap(at)
	_field.put({"kind": "model_remove", "tag": _floor_tag(at)})
	if own:
		_field.state.set_variable(Gen4Underground.VAR_TRAPS_SET, _field.state.variable(Gen4Underground.VAR_TRAPS_SET) + 1)
	return await _go_off(at, own)


func _go_off(at: Vector2i, own: bool) -> Vector2i:
	_field.sound(&"SEQ_SE_DP_UG_007")
	_tunnels.own.count("traps_triggered")
	var name: String = _field.state.player_name
	var alert: bool = trap >= Trap.ALERT and trap <= Trap.LAST_ALERT
	var line: int = Line.ALERT + trap - Trap.ALERT if alert else Line.STEPPED_ON_OWN if own else Line.STEPPED
	_field.put({"kind": "underground_line", "text": _tunnels.line(line, {0: name, 1: name})})
	await _field.wait(HEARD)
	await _field.ask({"kind": "underground_trap", "trap": trap, "with": [_marked(EXCLAMATION), puff(Tag.PUFF, at)]})
	return await _take_effect()


func puff(tag: int, at: Vector2i) -> Dictionary: ## `ov5_021F5634`
	return {
		"kind": "model_add", "tag": tag, "archive": Gen4MapViewModels.EFFECTS, "model": PUFF.x, "animations": PackedInt32Array([animation(PUFF.y)]),
		"at": _corner(at) + PUFF_AT, "faces": true,
	}


func _take_effect() -> Vector2i:
	match trap:
		Trap.HOLE, Trap.PIT:
			_fall()
		Trap.REVERSE, Trap.CONFUSE:
			_steps = DIZZY_STEPS
			_dizzy_way = PokeButton.NONE
		_:
			if trap <= Trap.HURL_LEFT:
				return await _slide(WAYS[(trap - 1) % WAYS.size()], MOVES if trap < Trap.HURL_UP else HURLS)
			await _step_back()
			_escape()
	return Gen4UndergroundSpots.NOWHERE


func _slide(way: int, left: int) -> Vector2i: ## `CommPlayer_MoveSlide`
	var body: Gen4Object = _field.player.body
	_field.put({"kind": "scene_light", "to": DIMMED})
	_field.sound(&"SEQ_SE_DP_F007")
	body.order(Gen4ObjectAction.FACE + opposite(way))
	await _field.ticked
	body.way_locked = true
	body.frozen = true
	while true:
		var frames: int = pace(left)
		left -= 1
		if left > 0 and _tunnels.stopped(_tunnels.square() + Gen4Object.STEPS[way]):
			left = 1
		if left == 0:
			break
		if left > 1:
			body.order(WALKS[frames] + way)
		await _field.wait(frames)
		if _tunnels.spots.trap_at(_tunnels.square()) != Trap.NONE:
			return _tunnels.square()
	_escape()
	return Gen4UndergroundSpots.NOWHERE


static func opposite(way: int) -> int:
	return Gen4Object.STEPS.find(-Gen4Object.STEPS[way])


func _fall() -> void: ## `CommPlayerMan_PutPlayerInHole`
	_turns = TURNS[trap]
	_sink(-DEPTHS[trap])
	_field.put(floor_picture(Tag.HOLE, HOLE_PICTURE, _tunnels.square(), DEPTHS[trap]))


func _sink(units: int) -> void: ## The camera and the mark go along.
	_field.player.body.position.y += (units - _height) * Gen4MapViewPerson.UNITS
	_height = units


## The buttons as the trap has them: [param way] is the held one. In a hole they only turn the player.
func swayed(way: int) -> int:
	if _steps == 0 or way == PokeButton.NONE:
		return way
	if trap == Trap.REVERSE:
		return BACK[way]
	if _dizzy_way != PokeButton.NONE:
		_dizzy_for -= 1
		var kept: int = _dizzy_way
		if _dizzy_for < 0:
			_dizzy_way = PokeButton.NONE
		return kept
	_dizzy_way = Gen4FieldPuzzleUnderground.WAYS[_field.state.random.next() % Gen4FieldPuzzleUnderground.WAYS.size()]
	_dizzy_for = _field.state.random.next() % DIZZY_FRAMES
	return _dizzy_way


func walked() -> void: ## A square further, dizzy.
	if _steps > 0:
		_steps -= 1
		if _steps == 0:
			_escape()


func in_hole() -> bool:
	return _turns > 0


func turned() -> void: ## In the hole.
	_field.sound(&"SEQ_SE_DP_BOX02")
	_turns -= 1
	if _turns == 0:
		_field.run_task(_leap_out)


func _leap_out() -> void: ## `HOLE_TRAP_STATE_ESCAPE_HOLE`
	await _field.wait(Gen4FieldPuzzleUnderground.TURN)
	_field.sound(&"SEQ_SE_DP_DANSA")
	for height: int in LEAP:
		_sink(height)
		if height == LEAP[-1]:
			_field.put({"kind": "model_remove", "tag": Tag.HOLE})
		await _field.ticked
	_sink(0)
	await _field.ticked
	_field.put({"kind": "model_remove", "tag": Tag.MARK})
	await _field.ticked
	await _step_back()
	_escape()


func _step_back() -> void: ## `Traps_StepBackFromTool`: from one that would catch the player again.
	if not _steps_back:
		return
	_steps_back = false
	var body: Gen4Object = _field.player.body
	body.order(Gen4ObjectAction.WALK + opposite(_came))
	await _field.wait(STEPS_BACK)


func _escape() -> void: ## `Traps_ProcessEscapedTrap`
	var alert: bool = trap >= Trap.ALERT and trap <= Trap.LAST_ALERT
	_let_go()
	_approve()
	if not alert:
		_field.put({"kind": "underground_line", "text": _tunnels.line(Line.ESCAPED, {0: _field.state.player_name})})


func _let_go() -> void:
	var body: Gen4Object = _field.player.body
	body.way_locked = false
	body.frozen = false
	_sink(0)
	_steps = 0
	_turns = 0
	_ok = 0
	trap = Trap.NONE
	_field.put({"kind": "model_remove", "tag": Tag.HOLE})
	_field.put({"kind": "model_remove", "tag": Tag.MARK})
	_field.put({"kind": "scene_light", "to": 0})
	_field.put({"kind": "stop_sound", "id": &"SEQ_SE_DP_F007"})


func _approve() -> void: ## `UndergroundPlayer_AddOKEmote`
	_ok = OK_LASTS
	_field.put(_marked(OK))


func _marked(picture: int) -> Dictionary: ## `ov5_021F53A8`
	return _still(Tag.MARK, picture, MARK_FIRST_AT).merged({"over": _field.player.body, "faces": true})


func show_laid() -> void: ## The player's own are seen on the floor. `Traps_EnableTrapGraphics`
	for row: Array in _tunnels.own.list("laid"):
		show_one(int(row[0]), Vector2i(int(row[1]), int(row[2])))


func show_one(laid: int, at: Vector2i) -> void:
	_field.put(floor_picture(_floor_tag(at), HOLE_PICTURE + laid, at, 1))


func hide_one(at: Vector2i) -> void:
	_field.put({"kind": "model_remove", "tag": _floor_tag(at)})


static func _floor_tag(at: Vector2i) -> int:
	return Tag.FLOOR + at.y * Gen4UndergroundSpots.FURTHEST.x + at.x


static func _corner(at: Vector2i) -> Vector3:
	return Vector3(at.x, 0.0, at.y) * Gen4MapView.TILE


static func _still(tag: int, model: int, at: Vector3) -> Dictionary:
	return {"kind": "model_add", "tag": tag, "archive": Gen4MapViewModels.EFFECTS, "model": model, "animations": PackedInt32Array(), "at": at, "plays": false}


static func floor_picture(tag: int, model: int, at: Vector2i, size: float) -> Dictionary: ## `ov5_DrawFloorTexture`
	return _still(tag, model, _corner(at) + FLOOR_AT).merged({"size": size})


func animation(member: int) -> int: ## Of `fldeff`.
	return member + (Gen4MapViewEffect.DIAMOND_ANIMATIONS if _field.family == &"diamond" else 0)
