class_name Gen4SummaryCondition
extends RefCounted

## What moves on the page of contest conditions: the graph, the sparks on its best corners, the
## arrows a Poffin raises and the stars of the sheen.

enum Member { ARROW = 17, SPARK = 47, STAR = 66 } ## Of the sprites' animations.
const ARROWS: Array[Vector2i] = [Vector2i(208, 48), Vector2i(224, 88), Vector2i(216, 120), Vector2i(144, 120), Vector2i(136, 88)]
const SPARKS: Array = [ ## From where a condition of 0 is to where one of 256 would be.
	[Vector2i(180, 90), Vector2i(180, 57)], [Vector2i(184, 93), Vector2i(213, 85)], [Vector2i(182, 97), Vector2i(200, 125)],
	[Vector2i(178, 97), Vector2i(159, 125)], [Vector2i(176, 93), Vector2i(146, 85)],
]
const STARS := Vector2i(152, 168)
const STAR_STEP: int = 8
const STAR_GONE: int = 6 ## The frame a star goes out at.
enum Sheen { WAIT, ONE_BY_ONE, OUT, PAUSE, TOGETHER }
const SHEEN_WAITS: Dictionary = {Sheen.WAIT: 8, Sheen.PAUSE: 32, Sheen.TOGETHER: 32}
const STAR_WAIT: int = 10

var graph := Gen4SummaryGraph.new()
var _contest: Array = [0, 0, 0, 0, 0, 0]
var _arrows: Array[Gen4Sprite] = []
var _sparks: Array[Gen4Sprite] = []
var _stars: Array[Gen4Sprite] = []
var _sheen: Sheen = Sheen.WAIT
var _clock: int = 0
var _lit: int = 0 ## Stars lit so far.
var _most: int = 0 ## Stars to light.
var _shown: bool = false


func _init(marks: Gen4SummaryMarks) -> void:
	graph.z_index = Gen4Surface.plane(2, Gen4Surface.LAYERS - 1)
	marks.surface.add_child(graph)
	for index: int in SPARKS.size():
		_arrows.append(marks.add(marks.cells(Member.ARROW), 0, ARROWS[index], 0))
		_sparks.append(marks.add(marks.cells(Member.SPARK), 0, SPARKS[index][0], 2))
		_sparks[index].speed = 1.0
	for index: int in Gen4SummaryRules.SHEEN_STARS:
		_stars.append(marks.add(marks.cells(Member.STAR), 0, STARS + Vector2i(index * STAR_STEP, 0), 2, 3))
	hide()


func hide() -> void:
	_shown = false
	graph.visible = false
	for sprite: Gen4Sprite in _arrows + _sparks + _stars:
		sprite.visible = false


func show_mon(contest: Array, afresh: bool) -> void: ## [param afresh] when the page opens: the graph grows from its middle.
	_shown = true
	_contest = contest
	graph.show_mon(contest, afresh)
	_most = Gen4SummaryRules.sheen_stars(int(contest[Gen4SummaryRules.FLAVORS]))
	_sheen = Sheen.WAIT
	_clock = 0
	for star: Gen4Sprite in _stars + _sparks:
		star.visible = false


func show_raised(conditions: Array[int]) -> void:
	for condition: int in conditions:
		_arrows[condition].visible = true


func step() -> void:
	if not _shown:
		return
	if _most > 0:
		_time_sheen()
		_step_stars()
	if not graph.settled:
		graph.step()
		if graph.settled:
			_show_sparks()


func _show_sparks() -> void:
	var best: int = _contest.slice(0, SPARKS.size()).max()
	for index: int in _sparks.size():
		var from: Vector2i = SPARKS[index][0]
		_sparks[index].visible = best > 0 and int(_contest[index]) == best
		_sparks[index].position = from + (SPARKS[index][1] - from) * best / 256
		_sparks[index].play(0, true)


func _step_stars() -> void:
	for star: Gen4Sprite in _stars:
		if star.visible:
			star.advance(1.0)
			star.visible = star.frame != STAR_GONE


func _time_sheen() -> void: ## `PokemonSummaryScreen_DrawSheenSprites`
	if _sheen == Sheen.ONE_BY_ONE:
		if _clock == 0:
			_light(_lit)
			_lit += 1
			if _lit == _most:
				_sheen = Sheen.OUT
				return
		_clock = (_clock + 1) % STAR_WAIT
	elif _sheen == Sheen.OUT:
		if not _stars[_most - 1].visible:
			_enter(Sheen.PAUSE)
	else:
		_clock += 1
		if _clock == int(SHEEN_WAITS[_sheen]):
			_enter({Sheen.WAIT: Sheen.ONE_BY_ONE, Sheen.PAUSE: Sheen.TOGETHER, Sheen.TOGETHER: Sheen.WAIT}[_sheen])


func _enter(state: Sheen) -> void:
	_sheen = state
	_clock = 0
	_lit = 0
	if state == Sheen.TOGETHER:
		for index: int in _most:
			_light(index)


func _light(index: int) -> void:
	_stars[index].visible = true
	_stars[index].play(0, true)
