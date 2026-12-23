class_name Gen3Screen
extends RefCounted # A page that owns the whole GBA picture: buttons in one frame at a time, [method picture] and [member sounds] out.

var finished: bool = false
var result: Dictionary = {} # What the page answers its caller once [member finished].
var sounds: Array[Dictionary] = [] # `{"kind": "sound", "name": ...}` and `{"kind": "music", ...}` rows since the host last took them.


func frame(_held: Array[int], _pressed: Array[int]) -> void:
	pass


func picture() -> Image:
	return Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(0))


func sound(sound_name: String) -> void:
	sounds.append({"kind": "sound", "name": sound_name})


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = sounds
	sounds = []
	return out


func finish(answer: Dictionary = {}) -> void:
	finished = true
	result = answer
