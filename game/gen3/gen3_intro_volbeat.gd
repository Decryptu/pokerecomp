class_name Gen3IntroVolbeat
extends RefCounted # `SpriteCB_Volbeat`: in, about in zigzags, three figures of eight, and out.

enum State { ENTER, BACK, DOWN, ALONG, TURN, EIGHT, LEAVE, HOVER }

const ENTER_AT: int = 180
const DARTS: Dictionary = { # Where each leads, by how much, the coordinate that ends it, how long it hovers there and what follows.
	State.ENTER: [Vector2i(-4, 0), 60, 20, State.BACK], State.BACK: [Vector2i(8, -2), 124, 20, State.DOWN],
	State.DOWN: [Vector2i(0, 4), 80, 10, State.ALONG], State.ALONG: [Vector2i(-8, -2), 60, 10, State.TURN],
}

var state: State = State.ENTER
var at := Vector2i(272, 80)
var offset := Vector2i.ZERO
var gone: bool = false
var _age: int = 0
var _wait: int = 0
var _next: State = State.ENTER
var _wave := Vector2i(0xC0, 0x80)
var _loops: int = 3


func step() -> void:
	_age += 1
	if _age < ENTER_AT or gone:
		return
	match state:
		State.HOVER:
			offset.y = Gen3Scene.cosine(_age * 4, 2)
			_wait -= 1
			if _wait == 0:
				state = _next
		State.TURN:
			at.x += 60
			state = State.EIGHT
			_loop()
		State.EIGHT: _loop()
		State.LEAVE:
			at.x -= 2
			offset.y = Gen3Scene.sine(_wave.y, 20)
			_wave.y += 4
			gone = at.x < -16
		_: _dart()


func _dart() -> void:
	var row: Array = DARTS[state]
	at += row[0]
	if (at.y if state == State.DOWN else at.x) == int(row[1]):
		_wait = row[2]
		_next = row[3]
		state = State.HOVER


func _loop() -> void:
	offset = Vector2i(Gen3Scene.sine(_wave.x, 60), Gen3Scene.sine(_wave.y, 20))
	_wave += Vector2i(2, 4)
	if _wave.x & 0xFF == 64:
		_loops -= 1
		if _loops == 0:
			at.x += offset.x
			offset.x = 0
			state = State.LEAVE
