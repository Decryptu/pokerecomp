class_name Gen4MoviePage
extends Gen4Page

## A cartridge's opening movie, from its notices to its title: one [Gen4MovieScene] after another, each doing what it does
## at fixed steps of the whole. Once the notices are gone A or START ends it at once; the result's `skipped` says so.

var count: int = 0 ## Steps since it began, by which the games tell their scenes.
var listening: bool = false ## The notices have to be read.
var sparks: int = 0 ## Where the particles' own random numbers have come to: they go on from scene to scene.
var random := Gen3Random.new() ## The games start theirs at 0 for the movie.
var _scenes: Array[GDScript] = []
var _scene: Gen4MovieScene


static func of(game_data: GameData) -> Gen4MoviePage: ## Null for a cartridge whose movie is not here.
	return Gen4MoviePage.new(game_data, [Gen4MoviePlatinumNotices, Gen4MoviePlatinumJourney, Gen4MoviePlatinumHeroes, Gen4MoviePlatinumEnd]) if Gen4Layout.family(game_data.id) == &"platinum" else null


func _init(game_data: GameData, scenes: Array[GDScript]) -> void:
	super(game_data)
	_scenes = scenes
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = WHITE


func advance(pad: Gen4Pad) -> void: ## No fade keeps a button from being heard.
	if listening and (pad.hit(PokeButton.A) or pad.hit(PokeButton.START)):
		for surface: Gen4Surface in [top, bottom]:
			surface.brightness = DARK
		_end(true)
		return
	_step_fade()
	step(pad)


func step(_pad: Gen4Pad) -> void:
	for surface: Gen4Surface in [top, bottom]:
		surface.step_sprites()
	if _scene == null:
		_scene = _scenes.pop_front().new(self)
	if _scene.step():
		_scene = null
		if _scenes.is_empty():
			_end(false)
	count += 1


func _end(skipped: bool) -> void:
	_scene = null
	finish({"skipped": skipped})


func close() -> void: ## The scene knows the page, which would keep both.
	_scene = null
	super()
