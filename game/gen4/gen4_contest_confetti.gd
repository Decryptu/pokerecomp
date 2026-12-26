class_name Gen4ContestConfetti
extends RefCounted
## What comes down on a contest's winner (`ov17_02250FE4`): bunches of paper in Diamond and Pearl, single ones in Platinum.

const PAPERS: Dictionary[StringName, Vector3i] = {&"diamond": Vector3i(81, 80, 79), &"platinum": Vector3i(102, 101, 100)}
const LOOKS: Dictionary[StringName, int] = {&"diamond": 1, &"platinum": 9}
const EVERY: Dictionary[StringName, int] = {&"diamond": 7, &"platinum": 5} ## Steps until the next one.
const HEIGHTS: Dictionary[StringName, int] = {&"diamond": 64, &"platinum": 48} ## In which they begin, from [constant HIGHEST].
const DRIFTS: Dictionary[StringName, Vector2i] = {&"diamond": Vector2i(0x30, 0x100), &"platinum": Vector2i(0x60, 0x200)} ## The least and how many there are, as in all pairs.
const TURNS: Dictionary[StringName, Vector2i] = {&"diamond": Vector2i(0, 0x300), &"platinum": Vector2i(0x100, 0x300)}
const FALLS: Dictionary[StringName, int] = {&"diamond": 0x200, &"platinum": 0x280}
const SWAYS := Vector2i(16, 24)
const ROW: int = 2
const RANK := Vector2i(1, 20) ## Priority and order.
const AT_FIRST: int = 8
const MOST: int = 48
const LEFTMOST: int = 20
const HIGHEST: int = -16
const PART: float = 256.0 ## Speeds and angles are in so many parts of a pixel and of a degree.
const GONE := Vector2i(-16, 208)

var _art: Gen4ContestArt
var _surface: Gen4Surface
var _random: Gen3Random
var _family: StringName
var _papers: Array[Dictionary] = []
var _wait: int = 0


func _init(art: Gen4ContestArt, surface: Gen4Surface, random: Gen3Random) -> void:
	_art = art
	_surface = surface
	_random = random
	_family = Gen4Layout.family(art.data.id)
	for count: int in AT_FIRST:
		_add()


func _between(range_of: Vector2i) -> int:
	return _random.next() % range_of.y + range_of.x


func _add() -> void: ## `ov17_02251070`
	var at := Vector2i((_random.next() & 0xFF) + LEFTMOST, _between(Vector2i(HIGHEST, HEIGHTS[_family])))
	var paper: Dictionary = {"at": at * int(PART), "drift": _between(DRIFTS[_family]), "turn": _between(TURNS[_family]), "sway": _between(SWAYS), "angle": 0}
	var look: int = _random.next() % LOOKS[_family] if LOOKS[_family] > 1 else 0
	var sprite: Gen4Sprite = _art.sprite(_surface, PAPERS[_family], at, ROW, RANK, look)
	sprite.advance(1)
	paper["sprite"] = sprite
	_papers.append(paper)


func step() -> void:
	for paper: Dictionary in _papers.duplicate():
		_drop(paper)
	if _papers.size() < MOST:
		_wait += 1
		if _wait == EVERY[_family]:
			_wait = 0
			_add()


func _drop(paper: Dictionary) -> void: ## `ov17_02251140`
	var at: Vector2i = paper["at"] + Vector2i(-int(paper["drift"]), FALLS[_family])
	var angle: int = (int(paper["angle"]) + int(paper["turn"])) % (360 * int(PART))
	var spot := Vector2i(at.x / int(PART) + int(sin(deg_to_rad(angle / int(PART))) * int(paper["sway"])), at.y / int(PART))
	var sprite: Gen4Sprite = paper["sprite"]
	if spot.y > GONE.y or spot.x < GONE.x:
		sprite.queue_free()
		_papers.erase(paper)
		return
	paper["at"] = at
	paper["angle"] = angle
	sprite.position = spot
	sprite.advance(1)
