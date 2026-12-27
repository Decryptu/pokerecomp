class_name Gen5FieldPuzzleIcirrus
extends Gen5FieldPuzzle
## Icirrus' ice: three switches that move a piece of the way, and the places where the player goes from the floor onto
## the slides, or back, when the switch there is as it should be. The sequels kept it, without its Gym.

const ARCHIVE: StringName = &"gym_icirrus"
const SWITCHES: int = 3 ## Things, then what they move.
const PLACES: Array[Vector2i] = [ ## The switch and its state.
	Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 1),
]
const FLIPPED: String = "flipped"
const SOUND_MOVES: StringName = &"SEQ_SE_FLD_65"
const SOUND_RESTS: StringName = &"SEQ_SE_FLD_95"


func enter() -> void:
	var spots: PackedByteArray = table(&"icirrus_places")
	lay(ARCHIVE)
	for index: int in SWITCHES * 2:
		_stand(place(index, spot(spots, index * 12)), _state(index % SWITCHES))


func _state(which: int) -> int:
	return int(bit(kept, FLIPPED, which))


func _stand(thing: Gen5Thing, state: int) -> void:
	thing.motions[1 - state].on = false
	thing.motions[state].rest()


func _move(index: int) -> void:
	var state: int = _state(index % SWITCHES)
	things[index].play(state)
	await played(things[index], state)
	_stand(things[index], 1 - state)


func icirrus_gym_call_switch_anim(values: PackedInt32Array) -> void:
	await _move(values[0] + SWITCHES)


func icirrus_gym_call_flip_switch(values: PackedInt32Array) -> void:
	field.sound(SOUND_MOVES)
	await _move(values[0])
	field.put({"kind": "stop_sounds"})
	field.sound(SOUND_RESTS)
	set_bit(kept, FLIPPED, values[0], _state(values[0]) == 0)


func icirrus_gym_toggle_movement_at_place(values: PackedInt32Array) -> void:
	var needed: Vector2i = PLACES[values[0]]
	if _state(needed.x) == needed.y:
		field.rails.change(body().facing)
