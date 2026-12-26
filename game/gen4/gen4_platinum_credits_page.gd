class_name Gen4PlatinumCreditsPage
extends Gen4CreditsPage

## Platinum's credits (`end_credits.c`): a ride through the day with the journey remembered in between, home, and the end.

enum { MORNING, FIRST_MEMORIES, DAY, LAST_MEMORIES, NIGHT, HOME, FIN }
const FIRST_COUNT: int = 7 ## Memories, for 400 steps each; the last three have 300.
const LAST_COUNT: int = 3
const FIN_IN: int = 30
const FIN_OUT: int = 45
const FIN_ENDS: int = 10080
const FIN_LAYER: int = 3

var _shown: RefCounted ## The scene that is running, with its `run` and `close`.


func _last_scene() -> int:
	return FIN


func _begin_scene(number: int) -> void:
	match number:
		MORNING, DAY, NIGHT:
			_shown = Gen4CreditsRide.new(self, {MORNING: Gen4CreditsRide.MORNING, DAY: Gen4CreditsRide.DAY, NIGHT: Gen4CreditsRide.NIGHT}[number])
		FIRST_MEMORIES:
			_shown = Gen4CreditsMemories.new(self, 0, FIRST_COUNT, 400)
		LAST_MEMORIES:
			_shown = Gen4CreditsMemories.new(self, FIRST_COUNT, LAST_COUNT, 300)
		HOME:
			_drop_names()
			_shown = Gen4CreditsHome.new(self)
		FIN:
			_begin_fin()


func _run_scene(number: int) -> bool:
	return bool(_shown.call(&"run")) if number != FIN else _run_fin()


func _end_scene(number: int) -> void:
	if number != FIN:
		_shown.call(&"close")
		_shown = null


func _begin_fin() -> void: ## `ECScenes_LoadFin`
	_drop_names()
	top.colours.set_colour(0, Color.BLACK)
	write_fin(bottom, FIN_LAYER, PAPER)
	darken(NORMAL, NORMAL, 0)
	fade(DARK, 0, FIN_IN)


func _run_fin() -> bool: ## `ECFinScene_Run`; the page leaves on its own.
	if not fading() and (frames > FIN_ENDS or pad.hit(PokeButton.A) or pad.hit(PokeButton.START)):
		leave({}, DARK, FIN_OUT)
	return false
