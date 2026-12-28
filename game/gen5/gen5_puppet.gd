class_name Gen5Puppet
extends RefCounted

## A [Gen5Rig] in motion: which body it shows, where each part is and which of its cells. It is told
## every sixtieth of a second to go on; whoever draws it takes [member points] and [member texels].

const SLOW: int = 0x555 ## [member speed] of one that sleeps or is nearly beaten.
const TURN: float = TAU / 65536.0

var rig: Gen5Rig
var speed: int = NdsTrack.ONE
var held: bool = false ## By a move,
var frozen: bool = false ## and by its status: either stops it.
var eyes_shut: bool = false:
	set(value):
		changed = changed or value != eyes_shut
		eyes_shut = value
var ended := Callable() ## Called at the end of each round of the whole's motion; without one it starts again.
var changed: bool = true ## Since [method pose].
var rested: bool = false ## Between two rounds: see [method rest].
var points := PackedVector2Array() ## Four corners a part from where it stands, in pixels, the part behind first,
var texels := PackedVector2Array() ## and what they show of the sheet.
var _whole := NdsTrack.new()
var _tracks: Array[NdsTrack] = []
var _body: Dictionary = {}
var _past: int = 0
var _again: bool = false


func _init(shown: Gen5Rig, act: int = 0) -> void:
	rig = shown
	_whole.ended = _on_end
	play(act)


func play(act: int) -> void:
	_again = false
	_start(act)


func acts() -> int:
	return rig.acts.size()


func sway() -> Vector2: ## How far its motion has it from where it stands, which is where it turns about.
	if _whole.sequence.is_empty():
		return Vector2.ZERO
	var now: Dictionary = _whole.frame()
	return Vector2(now["x"], now["y"])


func _start(act: int) -> void:
	if act >= rig.acts.size() or (rig.acts[act]["frames"] as Array).is_empty():
		return
	_past = 0
	_whole.bind(rig.acts[act])
	_show()


func restart() -> void: ## From the next [method tick] on, as an animation cannot start again while it is stepped.
	_again = true


func playing() -> bool:
	return _whole.active


func _on_end() -> void:
	if ended.is_valid():
		ended.call()
	else:
		restart()


func tick(count: int = 1) -> void:
	for step: int in count:
		if not (held or frozen):
			_tick(speed)
		if _again:
			_again = false
			_start(rig.acts.find(_whole.sequence))


func _tick(time: int) -> void:
	if _whole.sequence.is_empty():
		return
	var last: int = _whole.length()
	if _whole.tick(time):
		_past += last
		_show()
		return
	for track: int in int(_body.get("tracks", 0)):
		changed = _tracks[track].tick(time) or changed


func _show() -> void: ## `SetMCDataToMCInstanceImpl_`.
	changed = true
	var number: int = _whole.frame()["cell"]
	if number >= rig.bodies.size():
		_body = {}
		return
	_body = rig.bodies[number]
	while _tracks.size() < int(_body["tracks"]):
		_tracks.append(NdsTrack.new())
	var set_up: int = 0
	for node: Dictionary in _body["nodes"]:
		var track: int = node["track"]
		if set_up >> track & 1 == 0:
			set_up |= 1 << track
			_set_up(_tracks[track], node)


func _set_up(track: NdsTrack, node: Dictionary) -> void:
	track.bind(rig.motions[mini(int(node["sequence"]), rig.motions.size() - 1)])
	if bool(node["goes_on"]):
		var total: int = track.total()
		track.tick((_past % maxi(total, 1) if track.loops() else mini(_past, total)) * NdsTrack.ONE)


func rest(on: bool) -> void: ## Only [member Gen5Rig.resting] moves, or all of it from the start.
	rested = on
	if not on:
		play(0)
	_whole.active = not on
	for index: int in (_body.get("nodes", []) as Array).size():
		_tracks[int(_body["nodes"][index]["track"])].active = not on or index in rig.resting


func pose() -> void: ## Fills [member points] and [member texels].
	changed = false
	points.clear()
	texels.clear()
	if _body.is_empty():
		return
	var whole: Transform2D = _place(_whole.frame(), Vector2.ZERO)
	var nodes: Array = _body["nodes"]
	for index: int in range(nodes.size() - 1, -1, -1):
		var now: Dictionary = _tracks[int(nodes[index]["track"])].frame()
		if int(now["cell"]) < rig.cells.size():
			_put(whole * _place(now, Vector2(nodes[index]["x"], nodes[index]["y"])), rig.cells[int(now["cell"])])


func marks() -> Dictionary: ## By kind, `[place, turn]` of where a costume hangs on it now (`MusicalMultiCellSprite_DrawSystem`).
	var out: Dictionary = {}
	var whole: Dictionary = _whole.frame()
	var sway := Transform2D(int(whole["turn"]) * TURN, Vector2(whole["scale_x"], whole["scale_y"]), 0.0, Vector2.ZERO)
	for node: Dictionary in _body.get("nodes", []):
		var now: Dictionary = _tracks[int(node["track"])].frame()
		var turn: int = int(whole["turn"]) + int(now["turn"])
		var size := Vector2(whole["scale_x"], whole["scale_y"]) * Vector2(now["scale_x"], now["scale_y"])
		var stands: Vector2 = sway * Vector2(node["x"] + whole["x"], node["y"] + whole["y"]) + Vector2(now["x"], now["y"])
		for mark: Array in rig.marks[int(now["cell"])] if int(now["cell"]) < rig.marks.size() else []:
			out[mark[0]] = [stands + (mark[1] as Vector2).rotated(turn * TURN) * size, turn + int(mark[2]) & 0xFFFF]
	return out


static func _place(now: Dictionary, from: Vector2) -> Transform2D:
	return Transform2D(int(now["turn"]) * TURN, Vector2(now["scale_x"], now["scale_y"]), 0.0, from + Vector2(now["x"], now["y"]))


func _put(by: Transform2D, cell: Array) -> void:
	for index: int in range(cell.size() - 1, -1, -1):
		var place: Rect2 = cell[index][0]
		var source: Rect2 = cell[index][1]
		if eyes_shut and bool(cell[index][2]):
			source.position.y += source.size.y
		for corner: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT]:
			points.append(by * (place.position + place.size * corner))
			texels.append(source.position + source.size * corner)


func bounds() -> Rect2:
	if changed:
		pose()
	if points.is_empty():
		return Rect2()
	var out := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		out = out.expand(point)
	return out


func paint(put: Callable) -> void: ## Calls [param put] with each pixel and its index, the part behind first: for pictures made without a renderer.
	if changed:
		pose()
	for first: int in range(0, points.size(), 4):
		var across: Vector2 = points[first + 3] - points[first]
		var down: Vector2 = points[first + 1] - points[first]
		if is_zero_approx(across.cross(down)):
			continue
		var back: Transform2D = Transform2D(across, down, points[first]).affine_inverse()
		var area := Rect2(points[first], Vector2.ZERO).expand(points[first + 1]).expand(points[first + 2]).expand(points[first + 3])
		var extent: Vector2 = texels[first + 2] - texels[first]
		for y: int in range(floori(area.position.y), ceili(area.end.y)):
			for x: int in range(floori(area.position.x), ceili(area.end.x)):
				var at: Vector2 = back * Vector2(x + 0.5, y + 0.5)
				if at.x >= 0.0 and at.x < 1.0 and at.y >= 0.0 and at.y < 1.0:
					var texel := Vector2i((texels[first] + at * extent).floor())
					var index: int = rig.sheet.get_pixelv(texel).r8 if Rect2i(Vector2i.ZERO, rig.sheet.get_size()).has_point(texel) else 0
					if index != 0:
						put.call(x, y, index)
