extends GutTest

## The opening movies' frame, without a cartridge: when a scene does what, what a button ends, where sparkles and the last
## forms of the starters come from.

const DARK: int = Gen4Page.DARK
const WHITE: int = Gen4Page.WHITE


class Scene extends Gen4MovieScene:
	var did: Array = []

	func _init(of: Gen4MoviePage) -> void:
		super(of)
		_acts = [[1, _note.bind("first")], [0, _darken], [0, _note.bind("dark")], [12, _note.bind("last")]]

	func _note(what: String) -> void:
		did.append([page.count, what])

	func _darken() -> void:
		_note("fade")
		_fade(true, 4, false, [top])


class After extends Gen4MovieScene:
	func _init(of: Gen4MoviePage) -> void:
		super(of)
		_acts = [[0, func() -> void: page.listening = true], [20, func() -> void: pass]]


func after_each() -> void: ## A closed page's nodes go at the end of the frame.
	await get_tree().process_frame


func _movie(scenes: Array[GDScript]) -> Gen4MoviePage:
	var data := GameData.new()
	data.id = RomRegistry.PLATINUM
	return Gen4MoviePage.new(data, scenes)


func _steps(page: Gen4Page, count: int, held: Array[int] = []) -> void:
	var pad := Gen4Pad.new()
	for step: int in count:
		page.advance(pad.step(held, held))


func test_a_scene_does_one_thing_a_step_and_waits_for_its_fades() -> void:
	var movie: Gen4MoviePage = _movie([Scene])
	_steps(movie, 1)
	var scene: Scene = movie._scene
	_steps(movie, 11)
	assert_eq(scene.did, [[1, "first"], [2, "fade"], [7, "dark"]])
	assert_false(movie.finished)
	_steps(movie, 1)
	assert_eq(scene.did[-1], [12, "last"])
	assert_true(movie.finished)
	assert_eq(movie.result, {"skipped": false})
	movie.close()


func test_a_fade_shows_a_step_after_it_was_asked_for() -> void:
	var movie: Gen4MoviePage = _movie([Scene])
	movie.top.brightness = 0
	var seen: Array[int] = []
	for step: int in 8:
		_steps(movie, 1)
		seen.append(movie.top.brightness)
	assert_eq(seen, [0, 0, 0, -4, -8, -12, -16, -16] as Array[int])
	assert_eq(movie.bottom.brightness, WHITE, "the other screen stays as it began")
	movie.close()


func test_scenes_follow_one_another_on_one_count() -> void:
	var movie: Gen4MoviePage = _movie([Scene, After])
	_steps(movie, 20)
	assert_true(movie._scene is After)
	assert_eq(movie.count, 20)
	_steps(movie, 1)
	assert_true(movie.finished)
	movie.close()


func test_it_waits_until_its_programs_were_drawn_with() -> void:
	var movie: Gen4MoviePage = _movie([Scene])
	Gen4Rehearsal._known.clear()
	movie._rehearsal = Gen4Rehearsal.for_movie(true)
	movie.top.add_child(movie._rehearsal)
	add_child(movie.top)
	var frames: int = 0
	while movie.count == 0 and frames < 100:
		_steps(movie, 1)
		frames += 1
		await get_tree().process_frame
	assert_between(frames, 10, 30, "one a frame")
	assert_eq(movie.count, 1)
	assert_null(movie._rehearsal)
	movie.close()


func test_what_a_game_loads_leaves_nothing_to_compile_for_a_battle_or_a_movie() -> void:
	Gen4Rehearsal._known.clear()
	var loading: Gen4Rehearsal = Gen4Rehearsal.for_game(&"platinum", false)
	add_child_autofree(loading)
	var frames: int = 0
	while loading.goes_on() and frames < 100:
		frames += 1
		await get_tree().process_frame
	assert_eq(loading.left(), 0)
	assert_null(Gen4Rehearsal.for_movie(false), "the stage, its particles and the models of both")


func test_a_button_ends_it_once_the_notices_have_been_seen() -> void:
	for button: int in [PokeButton.A, PokeButton.START]:
		var movie: Gen4MoviePage = _movie([Scene, After])
		_steps(movie, 5, [button] as Array[int])
		assert_true(movie.fading())
		assert_false(movie.finished)
		movie.listening = true
		_steps(movie, 1, [button] as Array[int])
		assert_true(movie.finished, "though a fade is under way")
		assert_eq(movie.result, {"skipped": true})
		assert_eq([movie.top.brightness, movie.bottom.brightness], [DARK, DARK])
		movie.close()


func test_sparkles_take_what_is_free() -> void:
	var random := Gen3Random.new()
	var again := Gen3Random.new()
	var sparkles := Gen4MovieSparkles.new(random, 2, 3)
	var sprites: Array[Gen4Sprite] = []
	for number: int in 3:
		sprites.append(autofree(Gen4Sprite.new()))
		sparkles.add([sprites[number]] as Array[Gen4Sprite], [100] as Array[int])
	sparkles.scatter(2, Rect2i(10, 200, 50, 40))
	assert_eq(sprites.map(func(sprite: Gen4Sprite) -> bool: return sprite.visible), [true, true, false])
	var at := Vector2(10 + again.next() % 50, 100 + again.next() % 40)
	assert_eq(sprites[0].position, at)
	sparkles.step()
	assert_eq(sprites[0].position, at + Vector2(0, 3))
	sparkles.scatter(2, Rect2i(10, 200, 50, 40))
	assert_true(sprites[2].visible)
	sparkles.step()
	assert_eq(sprites.map(func(sprite: Gen4Sprite) -> bool: return sprite.visible), [false, false, true])


func test_sparkles_that_are_not_shown_draw_their_numbers_all_the_same() -> void:
	var random := Gen3Random.new()
	var sparkles := Gen4MovieSparkles.new(random, 2)
	var sprite: Gen4Sprite = autofree(Gen4Sprite.new())
	sparkles.add([sprite] as Array[Gen4Sprite], [0] as Array[int])
	sparkles.shown = false
	sparkles.scatter(1, Rect2i(0, 0, 8, 8))
	assert_false(sprite.visible)
	assert_ne(random.value, Gen3Random.new().value)


func test_the_clock_says_which_starters_come() -> void:
	var orders: Dictionary = {0: [0, 2, 1], 1: [1, 2, 0], 2: [2, 1, 0], 3: [0, 1, 2], 4: [1, 0, 2], 5: [2, 0, 1]}
	for second: int in orders:
		assert_eq(Gen4MovieStarters.by_the_clock(null, {"hour": 0, "minute": 30, "second": second}).order, orders[second] as Array[int])
	assert_eq(Gen4MovieStarters.by_the_clock(null, {"hour": 5, "minute": 7, "second": 0}).order, [0, 1, 2] as Array[int])


func test_the_title_has_the_song_of_its_own_scene_after_the_movie() -> void:
	var movie: Gen4MoviePage = _movie([Scene])
	movie.title_music(&"SEQ_TITLE00")
	assert_eq(movie.take_sounds(), [{"kind": "scene", "scene": Gen4AudioEngine.Scene.NONE},
		{"kind": "music", "id": &"SEQ_TITLE00", "scene": Gen4AudioEngine.Scene.TITLE}] as Array[Dictionary])
	movie.close()
