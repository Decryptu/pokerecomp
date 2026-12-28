class_name Gen5FieldHost
extends NdsScriptHost
## What the field asks of whatever runs a zone's scripts. This one has none: [Gen5Field] walks about
## without any story until another takes its place.


func start(_script: int, _who: Gen5Actor = null) -> void: ## Goes on frame after frame until it ends.
	pass


func run_at_once(_script: int) -> void: ## Whole, within the frame.
	pass


func scene_script() -> int: ## The one the zone starts by itself now, or -1.
	return -1


func zone_init() -> void: ## The zone changed: before its people are there.
	pass


func zone_loaded(_again: bool) -> void: ## Its people are there; [param again] when only the screen came back.
	pass


func step() -> void:
	pass


func running() -> bool:
	return false


func close() -> void:
	pass
