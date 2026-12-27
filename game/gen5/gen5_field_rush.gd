class_name Gen5FieldRush
extends RefCounted
## The crowds in the streets of Castelia City (`castelia_rush.c`): passers-by come along the lanes of the zone's file and step around whoever stands in
## their way, now and then one of them stops for the player, and the talk of the town is read in small windows: rows `chatter {number, at, text}`, without
## a text to close one.

const FILES: StringName = &"castelia_rush"
const ZONES: int = 5 ## The file that names the zones, in the order of theirs,
const SAYINGS: int = 6 ## and the one with the six scripts of each look.
const SAYING_ROW: int = 16
const LANE_ROW: int = 12
const MOST: int = 32
const FIRST_ID: int = 48
const SILENT: int = 2000 ## The script of whoever says nothing.
const WALKS: Dictionary[int, int] = {2: 0x14, 4: 0x10, 6: 0x4C, 8: 0x0C, 16: 0x08} ## By the frames that a tile takes.
const ASIDE: int = 4 * Gen4Object.UNIT ## The furthest that a picture stands from the middle of its square.
const PACE_FRAMES: int = 6 ## What the crowd that is there at first is reckoned with.
const TALKERS: int = 10 ## One in that many.
const BANKS: Dictionary[StringName, int] = {&"black": 159, &"black2": 209}
const NOTES_AT: Array[Vector2i] = [Vector2i(1, 6), Vector2i(22, 2), Vector2i(2, 17), Vector2i(20, 14), Vector2i(4, 17), Vector2i(21, 10), Vector2i(3, 14),
	Vector2i(19, 2), Vector2i(1, 10), Vector2i(19, 17), Vector2i(2, 10), Vector2i(22, 6), Vector2i(3, 2), Vector2i(20, 6), Vector2i(4, 14), Vector2i(21, 6)]
const NOTE_FRAMES: int = 16


class Lane:
	extends RefCounted
	var area: Rect2i
	var way: int
	var steps: int
	var gone: int = 0 ## Frames since somebody last came.


class Passer:
	extends RefCounted
	var who: Gen5Actor
	var saying: int = SILENT
	var lane: Lane = null ## Null while nobody sees them.
	var steps: int = 0
	var talks: bool = false
	var aside: int = Gen4Object.NO_WAY ## Where they last stepped out of the way to.


var _field: Gen5Field
var _row: PackedByteArray
var _walk: int
var _lanes: Array[Lane] = []
var _passers: Array[Passer] = []
var _notes: PackedInt32Array = [] ## Frames left of each window.
var _next: int
var _until: int ## Frames to the next window.


func _init(field: Gen5Field) -> void:
	_field = field
	_notes.resize(NOTES_AT.size())
	_row = _own_row()
	if _row.is_empty():
		return
	_walk = WALKS.get(_row[24], WALKS[8])
	for index: int in _row[12]:
		_lanes.append(_lane(_row.slice(26 + index * LANE_ROW)))
	for index: int in MOST:
		_passers.append(_passer(FIRST_ID + index))
	for lane: Lane in _lanes:
		for index: int in lane.steps * PACE_FRAMES / _interval():
			_send(lane, index * _interval() / PACE_FRAMES)
	_next = _field.below(NOTES_AT.size())
	_until = _pause()


func _own_row() -> PackedByteArray:
	var zones: PackedByteArray = _field.files.member(FILES, ZONES)
	for index: int in zones.size() / 4:
		if zones.decode_u32(index * 4) == _field.zone:
			return _field.files.member(FILES, index)
	return PackedByteArray()


static func _lane(bytes: PackedByteArray) -> Lane:
	var out := Lane.new()
	var from := Vector2i(bytes.decode_u16(4), bytes.decode_u16(0))
	out.area = Rect2i(from, Vector2i(bytes.decode_u16(6), bytes.decode_u16(2)) - from + Vector2i.ONE)
	out.way = bytes.decode_u16(8)
	out.steps = bytes.decode_u16(10)
	return out


func _passer(id: int) -> Passer:
	var out := Passer.new()
	var look: int = _row.decode_u16(14 + _field.below(_row[13]) * 2)
	var sayings: PackedByteArray = _field.files.member(FILES, SAYINGS)
	for at: int in range(0, sayings.size(), SAYING_ROW):
		if sayings.decode_u32(at) == look:
			out.saying = sayings.decode_u16(at + 4 + _field.below(6) * 2)
	out.who = _field.crowd.spawn(0, 0, Gen4Object.Way.SOUTH, id, look, 0)
	out.who.passing = true
	out.who.flies = true
	out.who.nudge.x = _field.below(ASIDE * 2) - ASIDE
	_leave(out)
	return out


func _interval() -> int:
	return maxi(_row.decode_s16(_field.day_part() * 2), 1)


func _pause() -> int:
	return _field.below(_interval()) + NOTE_FRAMES


# --- Who comes and goes ------------------------------------------------------------------------------------------

func _send(lane: Lane, ahead: int = 0) -> void: ## `CasteliaRush_SpawnPasserby`
	var free: int = _passers.find_custom(func(passer: Passer) -> bool: return passer.lane == null)
	if free < 0:
		return
	var step: Vector2i = Gen4Object.STEPS[lane.way]
	var across := Vector2i(_field.below(lane.area.size.x), 0) if step.x == 0 else Vector2i(0, _field.below(lane.area.size.y))
	var at: Vector2i = lane.area.position + across + step * ahead
	var talkers: Array[Passer] = _passers.filter(func(passer: Passer) -> bool: return passer.lane != null and passer.talks)
	if talkers.any(func(passer: Passer) -> bool: return _square(passer.who) == at):
		return
	var follows: bool = talkers.any(func(passer: Passer) -> bool: return (_square(passer.who) - at).sign() == step)
	_come(_passers[free], lane, at, lane.steps - ahead, not follows and _field.below(TALKERS) == 0)


static func _square(who: Gen5Actor) -> Vector2i:
	return Vector2i(who.tile.x, who.tile.z)


func _come(passer: Passer, lane: Lane, at: Vector2i, steps: int, talks: bool) -> void:
	passer.lane = lane
	passer.steps = steps
	passer.aside = Gen4Object.NO_WAY
	passer.talks = talks
	passer.who.drop_action()
	passer.who.put_on_grid(Vector3i(at.x, 0, at.y), lane.way)
	passer.who.first = passer.who.tile
	passer.who.hidden = false
	passer.who.solid = talks
	passer.who.script_id = SILENT


static func _leave(passer: Passer) -> void:
	passer.lane = null
	passer.talks = false
	passer.who.hidden = true
	passer.who.solid = false


# --- As time goes by ---------------------------------------------------------------------------------------------

func step() -> void:
	if _row.is_empty():
		return
	for lane: Lane in _lanes:
		lane.gone += 1
		if lane.gone > _interval():
			lane.gone = 0
			_send(lane)
	for passer: Passer in _passers:
		if passer.talks and passer.who.script_id == SILENT and not _field.idle():
			_hush(passer)
		if passer.lane != null and passer.who.finished():
			_walk_on(passer)
	_step_notes()


static func _hush(passer: Passer) -> void: ## Somebody else is spoken to.
	passer.talks = false
	passer.who.solid = false


func _walk_on(passer: Passer) -> void:
	var who: Gen5Actor = passer.who
	if passer.steps == 0:
		_leave(passer)
		return
	if passer.talks and _is_ahead(passer, _field.player.body, 1, 1):
		who.script_id = passer.saying
		return
	who.script_id = SILENT
	var other: Gen5Actor = _in_the_way(passer)
	if other != null:
		_step_aside(passer, other)
		_hush(passer)
	else:
		who.order(_walk + passer.lane.way)
		passer.steps -= 1


func _in_the_way(passer: Passer) -> Gen5Actor:
	for other: Gen5Actor in _field.crowd.list:
		if other != passer.who and other.solid and not other.hidden and _is_ahead(passer, other, 1 if passer.talks else 2, 0):
			return other
	return null


static func _is_ahead(passer: Passer, other: Gen5Actor, most: int, least: int) -> bool: ## It, or where it first stood.
	var step: Vector2i = Gen4Object.STEPS[passer.lane.way]
	for at: Vector2i in [_square(other), Vector2i(other.first.x, other.first.z)]:
		var off: Vector2i = at - _square(passer.who)
		var ahead: int = off.x * step.x + off.y * step.y
		if off == step * ahead and ahead >= least and ahead <= most:
			return true
	return false


func _step_aside(passer: Passer, other: Gen5Actor) -> void: ## The way it took last, and back at the lane's edge.
	var way: int = passer.aside
	if way == Gen4Object.NO_WAY:
		var along: bool = (Gen4Object.STEPS[other.facing].x == 0) == (Gen4Object.STEPS[passer.lane.way].x == 0)
		way = Gen4Object.Way.WEST + _field.below(2) if along else other.facing ^ 1
	var step: Vector2i = Gen4Object.STEPS[way]
	var to: Vector2i = _square(passer.who) + step
	var area: Rect2i = passer.lane.area
	if step.x != 0 and (to.x < area.position.x or to.x >= area.end.x) or step.y != 0 and (to.y < area.position.y or to.y >= area.end.y):
		way ^= 1
	passer.aside = way
	passer.who.order(_walk + way)


# --- What the town says ------------------------------------------------------------------------------------------

func _step_notes() -> void: ## `CasteliaRushBalloons_Update`
	var quiet: bool = not _field.idle()
	for number: int in _notes.size():
		if _notes[number] == 0:
			continue
		_notes[number] = 0 if quiet else _notes[number] - 1
		if _notes[number] == 0:
			_field.put({"kind": "chatter", "number": number, "text": ""})
	if quiet:
		return
	_until -= 1
	if _until > 0:
		return
	_field.put({"kind": "chatter", "number": _next, "at": NOTES_AT[_next], "text": _field.line(BANKS[_field.family], _row[22] + _field.below(_row[23]))})
	_notes[_next] = NOTE_FRAMES
	_next = (_next + 1) % NOTES_AT.size()
	_until = _pause()
