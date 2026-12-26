class_name Gen4DiamondCreditsPage
extends Gen4CreditsPage

## Diamond and Pearl's credits (overlay 84): the same names as Platinum's go by before an evening, a day and a night on the
## bicycle, with things of the journey between them.

enum { EVENING, BAG, SHAPES, BICYCLE, DAY, SHOES, NIGHT, FIN }
const COLOURS_BEHIND: int = 65 ## Of every picture, on both screens.
const FIRST_ROW: int = 4
const STILLS: Dictionary = {BAG: Vector2i(36, 735), BICYCLE: Vector2i(38, 815), SHOES: Vector2i(40, 850)} ## The map, and how long.
const LOADS: Array[int] = [0, 6, 11, 6, 11, 6, 13, 0] ## Steps before each scene, in the dark.
const FADE_IN: int = 32
const SKIP: int = 16
const LEAVE: int = 8
const FIN_LAYER: int = 1

var _shown: Gen4DiamondCreditsScene
var _loading: int = 0
var _mons: Array[Dictionary]


func _init(game_data: GameData, game_state: Gen4State, again: bool) -> void:
	super(game_data, game_state, again)
	skip_steps = SKIP
	_mons = Gen4DiamondCreditsShapes.caught(data, state)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, ARCHIVE, COLOURS_BEHIND, FIRST_ROW)
	_begin_scene(EVENING)
	_begun = true
	darken(NORMAL, NORMAL, 0)
	fade(DARK, 0, FADE_IN)


func _last_scene() -> int:
	return FIN


func step(now: Gen4Pad) -> void:
	if _shown != null:
		_shown.move()
	if frames > 0 or not fading():
		super(now)


func _begin_scene(number: int) -> void:
	_loading = LOADS[number]
	match number:
		EVENING:
			_shown = Gen4DiamondCreditsRide.new(self)
		SHAPES:
			_shown = Gen4DiamondCreditsShapes.new(self, _mons)
		DAY:
			_shown = Gen4DiamondCreditsDay.new(self)
		NIGHT:
			_shown = Gen4DiamondCreditsNight.new(self)
		FIN:
			if _skipped:
				_begin_fin()
		_:
			_shown = Gen4DiamondCreditsStill.new(self, STILLS[number].x, STILLS[number].y)


func _run_scene(number: int) -> bool:
	if _loading > 0:
		_loading -= 1
		return false
	if number != FIN:
		return _shown.run()
	if not fading() and (pad.hit(PokeButton.A) or pad.hit(PokeButton.START)):
		leave({}, DARK, LEAVE)
	return false


func _end_scene(_number: int) -> void:
	if _shown != null:
		_shown.close()
		_shown = null


func _begin_fin() -> void: ## `ov84_021D87B0`, once the rest has been skipped.
	_drop_names()
	write_fin_over(PAPER)
	darken(NORMAL, NORMAL, 0)
	fade(DARK, 0, FADE_IN)


func write_fin_over(paper: int) -> void: ## On the top screen, where the names were.
	write_fin(top, FIN_LAYER, paper)
	top.set_priority(FIN_LAYER, 0)


func show_fin(sixteenths: int) -> void:
	top.layer(FIN_LAYER).modulate.a = sixteenths / 16.0
