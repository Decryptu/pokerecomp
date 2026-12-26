class_name Gen4MoviePage
extends Gen4Page

## A cartridge's opening movie, from its notices to its title: one [Gen4MovieScene] after another, each doing what it does
## at fixed steps of the whole. Once the notices are gone A or START ends it at once; the result's `skipped` says so.

var count: int = 0 ## Steps since it began, by which the games tell their scenes.
var listening: bool = false ## The notices have to be read.
var sparks: int = 0 ## Where the particles' own random numbers have come to: they go on from scene to scene.
var random := Gen3Random.new() ## The games start theirs at 0 for the movie.
var twinkles: Gen4MovieTwinkles ## Those of a scene that the next one goes on with.
var left_as: int = DARK ## The screens, by whoever ends it at once.
var rests: Dictionary[int, int] = {} ## By [member count], for how many steps the cartridge stands still to load: the music goes on.
var _rested: int = 0
var _rehearsal: Gen4MovieRehearsal ## The movie waits for it.
var _scenes: Array[GDScript] = []
var _scene: Gen4MovieScene


static func of(game_data: GameData) -> Gen4MoviePage: ## Null for a cartridge whose movie is not here.
	var out: Gen4MoviePage = null
	match Gen4Layout.family(game_data.id):
		&"platinum":
			out = Gen4MoviePage.new(game_data, [Gen4MoviePlatinumNotices, Gen4MoviePlatinumJourney, Gen4MoviePlatinumHeroes, Gen4MoviePlatinumEnd])
			out.rests = {531: 10, 1194: 1, 1401: 3, 1601: 2, 1925: 3, 2268: 1}
		&"diamond":
			out = Gen4MoviePage.new(game_data, [Gen4MoviePlatinumNotices, Gen4MovieDiamondJourney, Gen4MovieDiamondHeroes, Gen4MovieDiamondEnd])
			out.rests = {531: 6, 532: 5, 2265: 2}
			out.left_as = WHITE
		&"heartgold":
			out = Gen4MovieJohtoPage.new(game_data)
	if out != null:
		out._rehearsal = Gen4MovieRehearsal.before(out, out is Gen4MovieJohtoPage)
	return out


func _init(game_data: GameData, scenes: Array[GDScript]) -> void:
	super(game_data)
	_scenes = scenes
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = WHITE


func advance(pad: Gen4Pad) -> void: ## No fade keeps a button from being heard.
	if listening and _is_stopped(pad):
		for surface: Gen4Surface in [top, bottom]:
			surface.cover([])
			surface.brightness = left_as
		_end(true)
		return
	if _rehearsal != null:
		if _rehearsal.goes_on():
			return
		_rehearsal.queue_free()
		_rehearsal = null
	if _rested < int(rests.get(count, 0)):
		_rested += 1
		return
	_rested = 0
	_step_fade()
	step(pad)


func _is_stopped(pad: Gen4Pad) -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.START)


func halfway() -> bool:
	return _scene != null and _rested == 0 and _scene.halfway()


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
