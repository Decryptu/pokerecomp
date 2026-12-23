class_name Gen3WaterDrop
extends RefCounted # `CreateWaterDrop`: a drop that may slide down its leaf and hang from the tip first, then falls and leaves three rings.

enum Phase { REST, SLIDE, TURN, HANG, FALL, RINGS }

const TIP_X: int = 116
const RING_FROM: int = 1024
const RING_LEAST: int = 192

var phase: Phase
var cue: int = 0 # 1 lets it slide and 2 lets it fall.
var at: Vector2i
var offset := Vector2i.ZERO
var matrices: Array[Array] = [] # `SetOamMatrix` for the shine, the drop's upper half and its lower one.
var rings: Array[Dictionary] = [] # `scale` in 256ths of a pixel's step, 0 before it shows, and `palette`, how many colours later its shades start.
var _pond: int
var _scale: int
var _angle: int = 0


func _init(from: Vector2i, scale: int, pond: int, falling: bool) -> void:
	at = from
	_scale = scale
	_pond = pond
	phase = Phase.FALL if falling else Phase.REST
	var least: int = scale + 32
	matrices = [[least, 0, 0, least], [least, 0, 0, least], [least, 0, 0, least * 2]]


func step() -> void:
	match phase:
		Phase.REST:
			if cue != 0:
				phase = Phase.SLIDE
		Phase.SLIDE: _slide()
		Phase.TURN:
			var least: int = _scale + 64
			matrices = [[least, 0, 0, least], [least, 0, 0, least], [least, 0, 0, least]]
			if _angle != 64:
				_angle -= 8
				_hang(_angle)
			else:
				_angle = 0
				phase = Phase.HANG
		Phase.HANG:
			if cue == 2:
				phase = Phase.FALL
			else:
				_angle += 8
				_hang(Gen3Trig.sine(_angle) / 16 + 64)
		Phase.FALL:
			if at.y < _pond:
				at.y += 4
			else:
				at += offset
				phase = Phase.RINGS
				for index: int in 3:
					rings.append({"wait": 8 * (index + 1), "next": RING_FROM, "scale": 0, "palette": 0})
		Phase.RINGS: _spread()


func _hang(angle: int) -> void:
	offset = Vector2i(Gen3Trig.sine(angle + 64), Gen3Trig.sine(angle)) / 64


func _slide() -> void:
	if at.x <= TIP_X:
		at += Vector2i(4, offset.y)
		offset = Vector2i(-4, 0)
		_angle = 128
		phase = Phase.TURN
		return
	var lean: int = -Gen3Trig.sine(_angle + 64) / 16
	offset.y = Gen3Trig.sine(_angle) / 32
	_angle += 2
	at.x -= 1
	at.y += at.x & 1
	var across: int = Gen3Trig.sine(lean + 48) * _scale / 256
	var along: int = Gen3Trig.sine(lean - 16) * _scale / 256
	matrices = [[_scale, 0, 0, _scale], [across, along, -along, across], [across, along, -along * 2, across * 2]]


func _spread() -> void:
	for ring: Dictionary in rings:
		if ring["wait"] > 0:
			ring["wait"] -= 1
			continue
		ring["scale"] = ring["next"]
		ring["next"] = int(ring["next"]) * 95 / 100
		ring["palette"] = 15 - mini((int(ring["next"]) - RING_LEAST) / 128 + 9, 15)
	rings = rings.filter(func(ring: Dictionary) -> bool: return ring["scale"] == 0 or ring["scale"] >= RING_LEAST)
