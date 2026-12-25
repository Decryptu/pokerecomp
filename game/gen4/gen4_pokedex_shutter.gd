class_name Gen4PokedexShutter
extends RefCounted

## What closes over the upper screen of Sinnoh's list and search, and opens again (`PokedexMain_LoadingScreenMove`).

const SHUT := Vector2i(12, 20) ## Rows above and below: closed, open around the list, and gone.
const OPEN := Vector2i(3, 14)
const GONE := Vector2i.ZERO
const STEPS: int = 4
const LAYER: int = 2
const CLEAR_TILE: int = 0
enum Member { SINNOH = 40, NATIONAL = 42 }

var below: int = 0 ## Rows its lower part covers now.
var _layer: Gen4Layer
var _entries: PackedInt32Array
var _from := GONE
var _to := GONE
var _done: int = STEPS + 1


func _init(art: Gen4PokedexArt, national: bool) -> void:
	_layer = art.surface.layer(LAYER)
	_entries = Nds2d.screen(art.files.unpacked(Gen4PokedexArt.ARCHIVE, Member.NATIONAL if national else Member.SINNOH))["entries"]


func move(from: Vector2i, to: Vector2i) -> void:
	_from = from
	_to = to
	_done = 0
	step()


func busy() -> bool:
	return _done <= STEPS


func step() -> void:
	if not busy():
		return
	var now: Vector2i = _from + (_to - _from) * _done / STEPS
	_done += 1
	_layer.fill(Rect2i(0, 0, 32, 32), CLEAR_TILE)
	if now.x > 0:
		_layer.copy_map(_entries, 32, Rect2i(0, 32 - now.x, 32, now.x), Vector2i.ZERO)
	_layer.copy_map(_entries, 32, Rect2i(0, 0, 32, now.y), Vector2i(0, 32 - now.y))
	below = now.y
