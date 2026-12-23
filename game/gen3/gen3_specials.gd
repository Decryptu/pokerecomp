class_name Gen3Specials
extends RefCounted # One group of `data/specials.inc` handlers: name to method and its fixed arguments, run by [Gen3ScriptHost].

var services: Gen3ScriptServices
var avatar: Gen3PlayerAvatar
var data: GameData
var events: Gen3EventData
var engine: StringName
var requests: Array[Dictionary] = [] # What the last special asks of the screen.
var waits: bool = false # Whether the script's next `waitstate` lasts until `resume()`.
var stops: bool = false # Whether that special stops the script itself, no `waitstate` following.


func _init(host_services: Gen3ScriptServices, player: Gen3PlayerAvatar) -> void:
	services = host_services
	avatar = player
	data = player.objects.camera.data
	events = player.objects.events
	engine = Gen3FieldInput.ENGINES[data.id]


func rows() -> Dictionary:
	return {}


func run(name: String) -> int: # The value `specialvar` stores; a handler without one gives 0.
	requests = []
	waits = false
	stops = false
	var row: Array = rows()[name]
	var value: Variant = callv(row[0], row.slice(1))
	return int(value) if value != null else 0


func result(value: int) -> void:
	events.var_set(Gen3ScriptServices.VAR_RESULT, value)


func species_name(national: int) -> String:
	return String(data.species(national).get("name", ""))


func map_section() -> int:
	return int(avatar.objects.camera.header.get("region_map_section", 0))


func sound(name: String) -> void:
	requests.append({"kind": "sound", "name": name})


func screen(name: String, options: Dictionary = {}) -> void: # A full-screen scene, which ends with `resume()`.
	requests.append({"kind": "field_special", "name": name}.merged(options))
	waits = true


func say(text: String) -> void: # `ShowFieldMessage`, which fills its text in.
	services.field_text = services.filled(text)
	requests.append({"kind": "message", "mode": "message", "color": 3, "text": services.field_text})


func menu(choices: Array, window: Rect2i, options: Dictionary = {}) -> void: # A list whose window is sized by its text when [param window] has no size.
	result(0xFF)
	requests.append({"kind": "menu", "left": window.position.x, "top": window.position.y, "choices": choices, "window": window}.merged(options))
	waits = true
