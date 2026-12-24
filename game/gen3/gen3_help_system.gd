class_name Gen3HelpSystem
extends RefCounted # `RunHelpSystemCallback`: L and R on FireRed and LeafGreen, while the BUTTON MODE is HELP.

var greeted: bool = false # `sSeenHelpSystemIntro`: this once is enough until the cartridge is switched off.
var _data: GameData
var _kanto: bool


func _init(data: GameData) -> void:
	_data = data
	_kanto = Gen3FieldInput.ENGINES[data.id] == &"firered"


func asked(options: Dictionary, pressed: Array[int]) -> bool:
	return _kanto and int(options["button_mode"]) == Gen3EventData.ButtonMode.NORMAL and (PokeButton.L in pressed or PokeButton.R in pressed)


func open(events: Gen3EventData, context: int, backdrop: Image, saved: bool = false) -> Gen3HelpScreen: # Null where it is switched off.
	if context == Gen3HelpTopics.OFF:
		return null
	var greet: bool = not greeted and not (saved and events.flag_get(Gen3HelpTopics.GREETED)) # `HelpSystem_UpdateHasntSeenIntro`.
	if greet:
		events.flag_set(Gen3HelpTopics.GREETED)
		greeted = true
	return Gen3HelpScreen.new(_data, events, {"context": context, "backdrop": backdrop, "greet": greet, "quiet": context == Gen3HelpTopics.Context.POKEDEX})
