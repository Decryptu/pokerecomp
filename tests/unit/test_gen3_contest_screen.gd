extends GutTest

const GAMES: Array[StringName] = [RomRegistry.RUBY, RomRegistry.SAPPHIRE, RomRegistry.EMERALD]
const LIMIT: int = 20000
const NONE: Array[int] = []
const TAP: Array[int] = [PokeButton.A]
const BOX: int = 5 # Rows from one contestant's box to the next.

var random: Gen3Random


func before_each() -> void:
	random = Gen3Random.new()


func _screen(game: StringName = RomRegistry.EMERALD) -> Gen3ContestScreen:
	var data: Gen3ContestFixture = Gen3ContestFixture.hall(game)
	return Gen3ContestScreen.new(data, Gen3MenuFixture.events_for(data), {"contest": data.contest(random)})


func _press(screen: Gen3ContestScreen, button: int) -> void:
	Gen3MenuFixture.step(screen, button, 2)


func _until(screen: Gen3ContestScreen, step: StringName) -> void: # Presses A at every message on the way.
	for at: int in LIMIT:
		if screen.finished or (not screen._steps.is_empty() and screen._steps[0].get_method() == step):
			return
		var keys: Array[int] = TAP if at % 8 == 0 else NONE
		screen.frame(keys, keys)


func _heart(scene: Gen3ContestScene, turn: int, at: int) -> int:
	var cell: Vector2i = Gen3ContestScene.HEARTS_AT + Vector2i(at % Gen3ContestScene.HEARTS_ACROSS, turn * BOX + at / Gen3ContestScene.HEARTS_ACROSS)
	return scene.stage.layers[0].map.decode_u16((cell.y * 32 + cell.x) * 2)


func test_a_contest_is_played_to_its_end_in_every_hall() -> void:
	for game: StringName in GAMES:
		var screen: Gen3ContestScreen = _screen(game)
		_until(screen, &"never")
		assert_true(screen.finished, game)
		assert_eq(screen.contest.seats[Gen3Contest.PLAYER].used, [1, 1, 1, 1, 1], game)
		var places: Array = screen.contest.seats.map(func(seat: Gen3Contestant) -> int: return seat.place)
		places.sort()
		assert_eq(places, [0, 1, 2, 3], game)


func test_the_moves_go_down_the_list_and_round_and_b_puts_them_away() -> void:
	var screen: Gen3ContestScreen = _screen()
	_until(screen, &"_pick_move")
	_press(screen, PokeButton.UP)
	assert_eq(screen.choice, 3)
	_press(screen, PokeButton.DOWN)
	_press(screen, PokeButton.DOWN)
	assert_eq(screen.choice, 1)
	_press(screen, PokeButton.B)
	assert_eq(screen._steps[0].get_method(), &"_await_menu")
	_press(screen, PokeButton.A)
	_press(screen, PokeButton.A)
	assert_eq(screen.contest.seats[Gen3Contest.PLAYER].move, 2)
	screen.finish()


func test_an_appeal_fills_its_hearts_one_at_a_time() -> void:
	var screen: Gen3ContestScreen = _screen()
	var who: Gen3Contestant = screen.contest.seats[0]
	var empty: int = _heart(screen.scene, who.turn, 0)
	screen.scene.fill_hearts(who, 0, 30)
	assert_true(screen.scene.is_busy(&"hearts"))
	Gen3MenuFixture.settle(screen, 200)
	assert_false(screen.scene.is_busy(&"hearts"))
	assert_eq(range(4).map(func(at: int) -> bool: return _heart(screen.scene, who.turn, at) != empty), [true, true, true, false])
	screen.finish()


func test_a_move_s_background_leaves_the_boxes_alone() -> void:
	var screen: Gen3ContestScreen = _screen()
	var library: Gen3AnimLibrary = screen.scene.vm.of(&"screen")
	var map: PackedByteArray = screen.scene.stage.layers[2].map.duplicate()
	map.encode_u16(0, 0x5012)
	screen.scene.stage.layers[2].map = map.duplicate()
	for bg: int in [1, 2]:
		library.clear_battle_anim_bg(bg)
	for second: bool in [false, true]:
		library.reset_battle_anim_bg(second)
	assert_eq(screen.scene.stage.layers[2].map, map)
	screen.finish()


func test_whoever_appeals_stands_where_a_contest_puts_them() -> void:
	var screen: Gen3ContestScreen = _screen()
	screen.scene.bring_in(screen.contest.seats[1])
	var mons: Gen3BattleMons = screen.scene.mons
	assert_eq(mons.count(), 4)
	assert_eq(range(4).map(mons.is_visible), [false, false, false, true])
	assert_true(mons.is_present(Gen3BattleMons.RIVAL), "its moves aim there")
	assert_true(mons.from_behind(Gen3BattleMons.RIVAL))
	screen.finish()
