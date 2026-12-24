class_name Gen3CreditsScreen
extends Gen3Screen # The credits. Options: `gender`, `caught` (national numbers) and `starter` for Hoenn's pictures, `seen` once the save has a Hall of Fame record, which lets B hurry them, `backdrop` for the field Kanto's open over, `random`. [member result] is empty: the game starts over.

var _scene: Gen3Scene


func _init(data: GameData, options: Dictionary = {}) -> void:
	help_for = Gen3HelpTopics.OFF
	_scene = Gen3KantoCredits.new(data, options) if Gen3FieldInput.ENGINES[data.id] == &"firered" else Gen3HoennCredits.new(data, options)


static func lines(data: GameData) -> Array[PackedByteArray]: # The `credits` section's texts, in the engine's own order.
	var out: Array[PackedByteArray] = []
	var bytes: PackedByteArray = data.gen3_assets(&"credits").bytes("lines")
	var from: int = 0
	var at: int = 0
	while at < bytes.size():
		if bytes[at] == Gen3Text.EOS:
			out.append(bytes.slice(from, at + 1))
			from = at + 1
			at = from
		else:
			at += maxi(Gen3Text.unit_width(data.id, bytes, at), 1)
	return out


func frame(held: Array[int], pressed: Array[int]) -> void:
	if finished:
		return
	_scene.frame(held, pressed)
	sounds.append_array(_scene.take_sounds())
	if _scene.finished:
		finish(_scene.result)


func picture() -> Image:
	return _scene.picture()
