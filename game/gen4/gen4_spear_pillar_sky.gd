class_name Gen4SpearPillarSky
extends RefCounted

## The red sky over the Spear Pillar on the top screen, its colours never at rest and its lines in waves, and the lake's
## three as balls of light in it (`LightBall_Update`, `ScreenScrollTask_Scroll`).

enum Way { COME, ROUND, WANDER, DRIFT } ## How a ball moves in the last stage.
const LIGHTS := {&"tiles": 49, &"cells": 48, &"animations": 47, &"colours": 50, &"rows": 3}
const BEHIND: int = 2 ## The priority of the sky.
const TURN: int = 8 ## Degrees a step.
const CIRCLE: int = 360
const WAVE: String = "	ivec2 spot = ivec2(floor(at)) + scroll;"
const WAVED: String = """	int line = int(floor(at.y));
	ivec2 spot = ivec2(floor(at)) + scroll;
	spot.y += int(floor(sin(float((line + gone + 180) % 192) * 682.0 / 65536.0 * TAU) * swing));"""
const UNIFORMS: String = "uniform ivec2 scroll = ivec2(0);"
const LINES: int = 192
const POINTS: Array[Vector2] = [
	Vector2(97, 80), Vector2(87, 106), Vector2(102, 94), Vector2(182, 83), Vector2(129, 116),
	Vector2(97, 116), Vector2(172, 84), Vector2(187, 99), Vector2(168, 123), Vector2(108, 93),
]
const FULL: int = 31 ## Of the glow, which comes and goes a step at a time.
const RED: int = 0x0010
const VIOLET: int = 0x4CCC

static var _waved: Shader


class Ball extends RefCounted:
	var picture: Gen4Sprite
	var at: Vector2
	var way: Way = Way.ROUND
	var round_by: int ## Degrees.
	var drift_by: int
	var drifts: int = 0
	var width := Vector2.ONE
	var goal: int = 0


	func near(point: Vector2, pace: float, enough: float) -> bool: ## `LightBall_ApproachTarget`: true while it is on its way.
		var way_off: Vector2 = point.floor() - at
		var far: float = way_off.length()
		if far < pace or enough > far or far == 0.0:
			return false
		drift_by = (drift_by + TURN) % CIRCLE
		at += way_off * pace / far + _off(drift_by)
		return true


	func circle(centre: Vector2, wide: Vector2) -> void:
		round_by = (round_by + TURN) % CIRCLE
		at = centre + _off(round_by) * wide


	func step() -> void:
		match way:
			Way.COME:
				near(Vector2(128, 40), 5.0, 32.0)
			Way.ROUND:
				circle(Vector2(128, 48), Vector2(64, 24))
			Way.WANDER:
				if not near(POINTS[goal], 3.0, 10.0):
					goal = randi() % POINTS.size()
					way = Way.DRIFT
			Way.DRIFT:
				drift_by = (drift_by + TURN) % CIRCLE
				if drift_by < 12:
					drifts = (drifts + 1) % 3
					width = Vector2(1 + randi() % maxi(drifts, 1), 1 + randi() % maxi(drifts, 1))
					way = Way.WANDER
				at += _off(drift_by) * 3.0 * width


	static func _off(degrees: int) -> Vector2:
		return Vector2(sin(deg_to_rad(degrees)), cos(deg_to_rad(degrees)))


var balls: Array[Ball] = []
var _surface: Gen4Surface
var _pattern: PackedByteArray
var _gone: int = 0
var _paint: ShaderMaterial
var _glow: int = FULL
var _phase: int = 0
var _hold: int = 0


func _init(page: Gen4Page, member: Dictionary, swing: int) -> void: ## [param member]: the `tiles`, `map` and `colours` of the sky, and what is `before` it.
	var archive: StringName = Gen4SpearPillarStage.ARCHIVE
	_surface = page.top
	_surface.clear()
	_surface.colours.load(page.files, archive, member[&"colours"], 0, 2)
	_pattern = _surface.colours.bytes.duplicate()
	_lay(page.files, 1, member[&"tiles"], member[&"map"])
	_surface.set_priority(1, BEHIND)
	if member.has(&"before"):
		_lay(page.files, 0, member[&"tiles"], member[&"before"])
	_paint = _surface.layer(1).material as ShaderMaterial
	if _waved == null:
		_waved = Shader.new()
		_waved.code = Gen4Layer.SHADER.replace(WAVE, WAVED).replace(UNIFORMS, UNIFORMS + "\nuniform int gone = 0;\nuniform float swing = 0.0;")
	_paint.shader = _waved
	_paint.set_shader_parameter(&"swing", float(swing))
	_surface.sprite_colours.load(page.files, archive, LIGHTS[&"colours"], 0, LIGHTS[&"rows"])
	var cells: Gen4Cells = Gen4Cells.open(page.files, archive, LIGHTS[&"tiles"], LIGHTS[&"cells"], LIGHTS[&"animations"])
	for index: int in LIGHTS[&"rows"]:
		var ball := Ball.new()
		ball.picture = _surface.sprite(cells, 0, Vector2i.ZERO)
		ball.picture.row = index
		ball.round_by = index * CIRCLE / 3
		ball.drift_by = ball.round_by
		ball.drifts = index
		ball.goal = randi() % POINTS.size()
		balls.append(ball)


func _lay(files: Gen4Files, number: int, tiles: int, map: int) -> void:
	_surface.layer(number).load_tiles(files, Gen4SpearPillarStage.ARCHIVE, tiles)
	_surface.layer(number).load_map(files, Gen4SpearPillarStage.ARCHIVE, map)


func step() -> void:
	_paint.set_shader_parameter(&"gone", _gone)
	_gone = (_gone + 1) % LINES
	for ball: Ball in balls:
		ball.picture.position = ball.at.floor()
		ball.picture.advance(2.0)


func by_depth() -> void: ## `LightBall_UpdateDepth`: the higher up, the nearer.
	for ball: Ball in balls:
		var low: int = int(ball.at.y)
		ball.picture.scale = Vector2.ONE * clampf(0.8 - low / 100.0, 0.2, 0.6)
		ball.picture.z_index = Gen4Surface.depth(0, low)


func keep_glow(from: Gen4SpearPillarSky) -> void: ## It goes on from one stage to the next.
	_glow = from._glow
	_phase = from._phase


func redden(times: int) -> void: ## `SpearPillarCutscene_UpdateGuardianFlash`, slower to come back the more of the three have come.
	if _phase == 2:
		_hold += 1
		if _hold > (mini(times, 2) + 1) * 2:
			_phase = 0
			_hold = 0
		return
	_breathe(_phase + 1)
	_surface.colours.blend(0, 32, Gen4Palette.colour_of(RED), _glow / 4, _pattern)


func darken() -> void: ## `SpearPillarCutscene_UpdateBackgroundPulse`
	_breathe(_phase ^ 1)
	_surface.colours.blend(0, 10, Gen4Palette.colour_of(VIOLET), _glow / 8, _pattern)


func _breathe(then: int) -> void:
	if _phase == 0 and _glow < FULL:
		_glow += 1
	elif _phase != 0 and _glow > 0:
		_glow -= 1
	else:
		_phase = then
