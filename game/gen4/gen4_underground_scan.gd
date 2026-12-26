class_name Gen4UndergroundScan
extends RefCounted
## What the three radars of a Secret Base's PC tell of the tunnels (`mining.c`, `spheres.c`, `traps.c`): a few of all the
## places at a time, going on to the next ones with every frame.

enum Kind { TREASURE, SPHERE, TRAP }

const SHOWN: int = 16
const PLACES: Dictionary[Kind, int] = {Kind.TREASURE: 83, Kind.SPHERE: 100, Kind.TRAP: 80}
const LASTS: Dictionary[Kind, int] = {Kind.TREASURE: 83, Kind.SPHERE: 100, Kind.TRAP: 160} ## Frames of a round. That of the spheres never gets to the later ones, the cartridge's mistake.
const FRAMES: Dictionary[Kind, int] = {Kind.TREASURE: 1, Kind.SPHERE: 2, Kind.TRAP: 2} ## For each place.
const BEGINS: Dictionary[Kind, int] = {Kind.TREASURE: 73, Kind.SPHERE: 100, Kind.TRAP: 0}
const LOOKS: Dictionary[Kind, Gen4UndergroundMap.Look] = {
	Kind.TREASURE: Gen4UndergroundMap.Look.SPOT, Kind.SPHERE: Gen4UndergroundMap.Look.SPHERE, Kind.TRAP: Gen4UndergroundMap.Look.TRAP,
}

var kind: Kind
var _all: Array[Vector2i] = [] ## Row by row.
var _next: int = 0
var _found: Array[Vector2i] = []
var _timer: int = 0


func _init(which: Kind, own: Gen4Underground, spots: Gen4UndergroundSpots) -> void:
	kind = which
	_timer = BEGINS[kind]
	match kind:
		Kind.TREASURE:
			_all = spots.spots
		Kind.SPHERE:
			_found.assign(own.list("buried").map(func(row: Array) -> Vector2i: return Vector2i(int(row[1]), int(row[2]))))
		Kind.TRAP:
			_all.assign((own.list("spawned") + own.list("laid")).map(func(row: Array) -> Vector2i: return Vector2i(int(row[1]), int(row[2]))))
			_all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or a.y == b.y and a.x < b.x)


func step() -> bool: ## Whether a round begins, which is heard.
	_find()
	_timer += 1
	if _timer <= LASTS[kind]:
		return false
	_timer = 0
	return true


func _find() -> void: ## One a frame, and of what is in the walls only every other one. `Mining_SendTreasureRadarResults`
	if _next < _all.size():
		_found.append(_all[_next])
		_next += 2 if kind == Kind.TREASURE else 1


func shown() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for index: int in SHOWN:
		var place: int = (_timer / FRAMES[kind] + index) % PLACES[kind]
		out.append(_found[place] if place < _found.size() else Gen4UndergroundSpots.NOWHERE)
	return out
