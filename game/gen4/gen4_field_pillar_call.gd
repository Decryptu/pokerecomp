class_name Gen4FieldPillarCall
extends RefCounted

## Dialga or Palkia is called (`ov06_02239B58`): a hole opens behind where it will stand, the ground shakes and the sky
## flashes until it comes out of a line of light, and its cry bursts over the pillar.

const HOLE: int = 7
const HOLE_MOVES: Array[int] = [8, 9, 10, 11]
const HOLE_BEHIND := Vector3(0.0, 0.0, -16.0)
const HOLE_CLOSES: int = 16
const HOLE_SOUNDS: Array[Array] = [[82, &"SEQ_SE_DP_CLIMAX01"], [73, &"SEQ_SE_DP_CLIMAX03"], [301, &"SEQ_SE_DP_CLIMAX10"], [133, &"SEQ_SE_DP_CLIMAX12"]]
const BURST: int = 15
const BURST_MOVES: Array[int] = [16, 17, 18, 19]
const BURST_HIDES_SHADOW: int = 72
const BRIGHT: int = 13
const STORM: Array[Array] = [ ## Steps before it, how fast a flash comes and goes, how far and how often the ground shakes.
	[243, 4, 16, 0, 0], [81, 4, 24, 2, 8], [33, 4, 27, 0, 0], [61, 0, 0, 3, 10], [61, 8, 32, 0, 0], [41, 4, 16, 4, 12],
]
const LAST_FLASHES: Array[Array] = [[34, 4, 8], [17, 4, 8], [17, 4, 32]]
const AFTER: int = 41
const FALL: float = 32.0 ## Units it comes down from.

var _over: Gen4FieldPillarShows
var _shows: Gen4FieldShows
var _open: bool = true ## The hole is, or it is still coming down.


func _init(of: Gen4FieldPillarShows) -> void:
	_over = of
	_shows = of.shows


func run() -> void:
	_over.trail(true)
	await _shows.wait(Gen4FieldPillarShows.TRAIL_STEPS)
	_open_hole()
	_sing()
	for row: Array in STORM:
		await _shows.wait(row[0])
		if row[2] > 0:
			_over.flash(BRIGHT, row[1], row[2])
		if row[4] > 0:
			_over.shake(row[3], row[4])
	await _shows.ticked
	while _open:
		await _shows.ticked
	for row: Array in LAST_FLASHES:
		await _shows.wait(row[0])
		_over.flash(BRIGHT, row[1], row[2])
	await _shows.wait(AFTER)
	_over.trail(false)
	await _shows.wait(Gen4FieldPillarShows.TRAIL_STEPS)
	await _burst()


func _feet() -> Vector3:
	return Vector3(_over.called().position) / Gen4FieldPillarShows.FX


func _sing() -> void:
	for row: Array in HOLE_SOUNDS:
		await _shows.wait(row[0])
		_over.page.sound(row[1])


func _open_hole() -> void: ## `ov06_0223AD24`
	var hole := Gen4FieldPillarModel.new(_over.page.view, Gen4FieldPillarShows.ARCHIVE, HOLE, HOLE_MOVES)
	hole.prop.position = _feet() + HOLE_BEHIND
	hole.prop.update()
	while not hole.forward():
		await _shows.ticked
	await _shows.ticked
	_come_down()
	for step: int in HOLE_CLOSES:
		hole.prop.stretch = Vector3.ONE * maxf(1.0 - (step + 1.0) / HOLE_CLOSES, 0.001)
		hole.prop.update()
		await _shows.ticked
	hole.prop.leave()


func _come_down() -> void: ## `ov06_0223ADD4`: it is a line that widens, a little too far, before it falls.
	var who: Gen4Object = _over.called()
	who.hidden = false
	_place(who, 0.0, FALL)
	await _shows.ticked
	for width: Vector3 in [Vector3(0.0, 1.5, 6.0), Vector3(1.5, 1.0, 2.0)]:
		for step: int in int(width.z) + 1:
			_place(who, lerpf(width.x, width.y, step / width.z), FALL)
			await _shows.ticked
	for step: int in 45:
		_place(who, 1.0, FALL * (1.0 - step / 44.0))
		await _shows.ticked
	await _shows.wait(2)
	_open = false


func _place(who: Gen4Object, width: float, up: float) -> void:
	who.nudge = Vector3i(0, int(up * Gen4FieldPillarShows.FX), 0)
	var person: Gen4MapViewPerson = _over.page.people.person_of(who)
	if person != null:
		person.sprite.stretch(Vector2(maxf(width, 0.001), 1.0))


func _burst() -> void:
	var who: Gen4Object = _over.called()
	var burst := Gen4FieldPillarModel.new(_over.page.view, Gen4FieldPillarShows.ARCHIVE, BURST, BURST_MOVES)
	burst.prop.position = _feet()
	burst.prop.update()
	_over.page.sound(&"SEQ_SE_DP_CLIMAX15")
	var step: int = 0
	while not burst.forward():
		step += 1
		who.no_shadow = step >= BURST_HIDES_SHADOW
		await _shows.ticked
	who.no_shadow = false
	burst.prop.leave()
