class_name Gen4ContestConfetti
extends RefCounted
## What comes down on a contest's winner (`ov17_02250FE4`), only in Platinum.

const PAPER := Vector3i(102, 101, 100)
const ROW: int = 2
const RANK := Vector2i(1, 20) ## Priority and order.
const LOOKS: int = 9
const AT_FIRST: int = 8
const MOST: int = 48
const EVERY: int = 5 ## Steps until the next one.
const PART: float = 256.0 ## Speeds and angles are in so many parts of a pixel and of a degree.
const FALL: int = 0x280
const GONE := Vector2i(-16, 208)

var _art: Gen4ContestArt
var _surface: Gen4Surface
var _random: Gen3Random
var _papers: Array[Dictionary] = []
var _wait: int = 0


func _init(art: Gen4ContestArt, surface: Gen4Surface, random: Gen3Random) -> void:
	_art = art
	_surface = surface
	_random = random
	for count: int in AT_FIRST if art.files.count(Gen4ContestArt.SPRITES) > PAPER.x else 0:
		_add()


func _add() -> void: ## `ov17_02251070`
	var at := Vector2i((_random.next() & 0xFF) + 20, _random.next() % 48 - 16)
	var paper: Dictionary = {"at": at * int(PART), "drift": _random.next() % 0x200 + 0x60, "turn": _random.next() % 0x300 + 0x100, "sway": _random.next() % 24 + 16, "angle": 0}
	paper["sprite"] = _art.sprite(_surface, PAPER, at, ROW, RANK, _random.next() % LOOKS)
	_papers.append(paper)


func step() -> void:
	if _papers.is_empty():
		return
	for paper: Dictionary in _papers.duplicate():
		_drop(paper)
	if _papers.size() < MOST:
		_wait += 1
		if _wait == EVERY:
			_wait = 0
			_add()


func _drop(paper: Dictionary) -> void: ## `ov17_02251140`
	var at: Vector2i = paper["at"] + Vector2i(-int(paper["drift"]), FALL)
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
	sprite.step()
