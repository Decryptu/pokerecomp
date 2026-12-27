class_name Gen5RailSlides
extends RefCounted
## Squares of the rails that carry the player along: Icirrus City's ramps, where they spin, and the currents of the
## Abyssal Ruins, which take divers who stay still.

const SPINS: Array[int] = [0xA5, 0xA4] ## Up a ramp and down.
const SPIN_WAYS: Array[Array] = [[0, 2, 1, 3], [0, 3, 1, 2]]
const HOPS: Dictionary[int, int] = {0xA7: Gen4Object.Way.WEST, 0xA6: Gen4Object.Way.EAST}
const LAST: int = 0xA8 ## Whoever slid over it looks to the right in the end.
const SINKS: int = 0xB0
const PATIENCE: int = 30
const SOUND_SPIN: StringName = &"SEQ_SE_FLD_66"
const SOUND_HOP: StringName = &"SEQ_SE_DANSA"

var _spin: int = -1
var _turn: int = 0
var _to_right: bool = false
var _still: int = 0


func takes(square: int) -> bool:
	var kind: int = Gen5FieldTiles.kind(square)
	return kind in SPINS or HOPS.has(kind) or kind == LAST


func begin(body: Gen5Actor, notes: Array[Dictionary]) -> void: ## Another step of a slide.
	var kind: int = Gen5FieldTiles.kind(body.under)
	var spin: int = SPINS.find(kind)
	if spin != _spin:
		notes.append({"kind": "sound" if spin >= 0 else "stop_sound", "id": SOUND_SPIN})
		_turn = 0
	_spin = spin
	if HOPS.get(kind, -1) == body.moving:
		notes.append({"kind": "sound", "id": SOUND_HOP})
	_to_right = _to_right or kind == LAST


func step(body: Gen5Actor, way: int) -> void: ## Every frame.
	_still = 0 if way >= 0 else mini(_still + 1, PATIENCE)
	if _spin >= 0:
		_turn = (_turn + 1) % 4
		body.facing = SPIN_WAYS[_spin][_turn]


func end(body: Gen5Actor, notes: Array[Dictionary]) -> void:
	if _spin >= 0:
		notes.append({"kind": "stop_sound", "id": SOUND_SPIN})
		body.turn(Gen4Object.opposite(body.moving))
	if _to_right:
		body.turn(Gen4Object.Way.EAST)
	_spin = -1
	_to_right = false


func sinks(player: Gen5FieldPlayer) -> bool: ## `FieldPlayerRail_ForcedInputHold`
	return (player.body.rail and Gen5FieldTiles.kind(player.body.under) == SINKS and _still >= PATIENCE
		and player.collision(Gen4Object.Way.SOUTH) == 0)
