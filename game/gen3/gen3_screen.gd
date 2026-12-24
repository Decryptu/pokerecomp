class_name Gen3Screen
extends RefCounted # A page that owns the whole GBA picture: buttons in one frame at a time, [method picture] and [member sounds] out.

var finished: bool = false
var result: Dictionary = {} # What the page answers its caller once [member finished].
var help_for: int = 0 # What FireRed's L and R explain while the page shows, a [enum Gen3HelpTopics.Context]; with 0 it stays as it was before the page.
var sounds: Array[Dictionary] = [] # `{"kind": "sound", "name": ...}` and `{"kind": "music", ...}` rows since the host last took them.


func frame(_held: Array[int], _pressed: Array[int]) -> void:
	pass


func picture() -> Image:
	return Gen3Canvas.solid(Gen3Canvas.SIZE, Gen3FieldVram.rgba(0))


func nested() -> Gen3Screen: # The page this one is showing in its place, or null.
	return null


func help_context() -> int:
	var inner: Gen3Screen = nested()
	var context: int = inner.help_context() if inner != null and help_for != Gen3HelpTopics.OFF else 0
	return context if context != 0 else help_for


func sound(sound_name: String) -> void:
	sounds.append({"kind": "sound", "name": sound_name})


func take_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = sounds
	sounds = []
	return out


func finish(answer: Dictionary = {}) -> void:
	finished = true
	result = answer
