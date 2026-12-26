class_name Gen4FieldPillarLight
extends RefCounted

## The pillar of light around the player that the lake's three put out (`ov06_0223A21C`): it grows while the day goes
## dark, turns until [member going], then slows down, stops and is gone the other way.

const LIGHT: int = 12
const LIGHT_MOVES: Array[int] = [13, 14]
const ABOVE := Vector3(0.0, 2.0, 0.0)
const GROWS: int = 128
const SPEED: float = 2.0
const SLOWER: float = 205.0 / 4096.0 ## Each step.
const FLASHES_AT: float = 1638.0 / 4096.0
const STILL: int = 8
const BACKWARDS: float = -40.0
const SHRINKS: int = 32
const COVERS: float = 0.5 ## Of its size: from there on its solid middle lies over the shadow of whoever was called.
const DARKENS: Array[int] = [8, 16] ## Steps until each darker light after the first.
const LIGHT_ROW: int = 48
const DAY_COMES: int = 64 ## Steps after [member going].

var going: bool = false
var _over: Gen4FieldPillarShows
var _shows: Gen4FieldShows
var _dark: bool = true


func _init(of: Gen4FieldPillarShows) -> void:
	_over = of
	_shows = of.shows


func run() -> void:
	_darken()
	_over.trail(true)
	await _shows.wait(Gen4FieldPillarShows.TRAIL_STEPS)
	var view: Gen4MapView = _over.page.view
	var light := Gen4FieldPillarModel.new(view, Gen4FieldPillarShows.ARCHIVE, LIGHT, LIGHT_MOVES, view.camera.target + ABOVE)
	var speed: float = SPEED
	var step: int = 0
	while speed > 0.0:
		var grown: float = minf(step / float(GROWS), 1.0)
		light.size(Vector3.ONE * grown)
		_over.called().no_shadow = grown >= COVERS
		light.turn(speed)
		if going and step > GROWS:
			var before: float = speed
			speed -= SLOWER
			if speed <= FLASHES_AT and before > FLASHES_AT:
				_over.flash(Gen4Page.WHITE, 12, 28)
		step += 1
		await _shows.ticked
	await _shows.wait(STILL)
	for left: int in range(SHRINKS, -1, -1):
		light.size(Vector3(1.0, -1.0, 1.0) * left / SHRINKS)
		_over.called().no_shadow = left >= SHRINKS * COVERS
		light.turn(BACKWARDS)
		await _shows.ticked
	light.leave()
	_over.trail(false)
	await _shows.wait(Gen4FieldPillarShows.TRAIL_STEPS)
	while _dark:
		await _shows.ticked


func _darken() -> void: ## `ov06_0223B768`
	var table: PackedByteArray = _over.page.files.member(&"table/pillar_lights")
	for row: int in DARKENS.size():
		await _shows.wait(DARKENS[row] - (DARKENS[row - 1] if row > 0 else 1))
		_shine(table, row + 1)
	while not going:
		await _shows.ticked
	await _shows.wait(DAY_COMES)
	for row: int in [1, 0]:
		await _shows.wait(8)
		_shine(table, row)
	await _shows.wait(7)
	var view: Gen4MapView = _over.page.view
	view.light.apply(view.atlases(), view.seconds(), true)
	_dark = false


func _shine(table: PackedByteArray, row: int) -> void: ## An `AreaLightTemplate` in the place of the hour's.
	var at: int = row * LIGHT_ROW
	var ways := PackedVector3Array()
	var colours := PackedVector3Array()
	for index: int in 4:
		var on: bool = table[at + 4] >> index & 1 == 1
		var way := Vector3.ZERO
		for axis: int in 3:
			way[axis] = Gen4MapViewLight.part(table.decode_s16(at + 14 + index * 6 + axis * 2))
		var colour: int = table.decode_u16(at + 6 + index * 2)
		ways.append(way if on else Vector3.ZERO)
		colours.append(Vector3(colour & 31, colour >> 5 & 31, colour >> 10 & 31) if on else Vector3.ZERO)
	var materials := PackedInt32Array()
	for index: int in 4:
		materials.append(table.decode_u16(at + 38 + index * 2))
	for atlas: NdsModelAtlas in _over.page.view.atlases():
		atlas.set_parameter(&"light_ways", ways)
		atlas.set_parameter(&"light_colours", colours)
		atlas.set_scene_colours(materials)
		atlas.commit()
