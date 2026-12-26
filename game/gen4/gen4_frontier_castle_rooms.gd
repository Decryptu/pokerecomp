class_name Gen4FrontierCastleRooms
extends Gen4FrontierHallRooms
## The Battle Castle's own commands in its rooms (`frscrcmd_battle_castle.c`).

const Ask = Gen4FrontierCastle.Ask
const NOTHING: int = -1
const POINTS_BOX := Rect2i(1, 1, 10, 4)
const PADDED: int = 4 ## Digits.
const EMBLEM := Rect2i(11, 6, 10, 3) ## Over the door, a picture for each round and its mirror image.
const EMBLEM_TILES := Vector2i(16, 96) ## The first round's and from one to the next, in rows of 32.
const FLIPPED: int = 0x400

var castle: Gen4FrontierCastle
var _box: Gen4Window


func _init(over: Gen4FrontierPage) -> void:
	super(over)
	castle = Gen4FrontierCastle.new(page.data, page.state)
	hall = castle


func _do_init_battle_castle(values: Array[int]) -> void:
	if values[0] == 0:
		castle.start(values[1] as Gen4FrontierCastle.Mode, [values[2], values[3], values[4]])


func _do_load_trainers_for_round(values: Array[int]) -> void:
	castle.load_round(values[0] != 0)


func _do_free_battle_castle(_values: Array[int]) -> void:
	if not bool(castle.run.get("kept", false)):
		castle.memory.erase("castle")


func _do_open_battle_castle_self_app(_values: Array[int]) -> void:
	_open(Gen4CastleSelfPage.new(page.data, page.state, castle))


func _do_open_battle_castle_opponent_app(_values: Array[int]) -> void:
	_open(Gen4CastleOpponentPage.new(page.data, page.state, castle))


func _open(screen: Gen4Page) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.open(screen, func(_result: Dictionary) -> void:
		page.top.brightness = Gen4Page.DARK
		page.bottom.brightness = Gen4Page.DARK
		done[0] = true)


func _do_battle_castle_setup_first_opponent(_values: Array[int]) -> void: ## Drawn with the round's trainers.
	pass


func _do_battle_castle_setup_next_opponent(_values: Array[int]) -> void:
	castle.draw_foes()


func _do_battle_castle_start_battle(_values: Array[int]) -> void:
	fight(castle.setup(own()))


func _do_battle_castle_cleanup_battle(_values: Array[int]) -> void:
	pass


func _do_battle_castle_check_won_battle(values: Array[int]) -> void:
	page.program.put(values[0], int(won))


func _do_battle_castle_print_trainer_intro(values: Array[int]) -> void:
	say(castle.line(castle.trainer(values[0])))


func _do_get_current_castle_points(values: Array[int]) -> void:
	page.program.put(values[1], castle.points_of(values[0]))


func _do_spend_castle_points(values: Array[int]) -> void:
	castle.spend(values[0], values[1])


func _do_receive_castle_points(values: Array[int]) -> void:
	castle.receive(values[0], values[1])


func _do_show_castle_points_windows(_values: Array[int]) -> void: ## `BattleCastle_ShowPlayerInfoWindows`
	_box = page.text_window(page.top, Gen4FrontierRoom.TEXT_LAYER, POINTS_BOX)
	_box.frame(page.data, Gen4Window.Frame.SYSTEM)
	_do_reprint_castle_points_info([])


func _do_clear_castle_points_windows(_values: Array[int]) -> void:
	if is_instance_valid(_box):
		_box.queue_free()
	_box = null


func _do_reprint_castle_points_info(_values: Array[int]) -> void:
	var texts: PackedStringArray = page.data.gen4_text(Gen4CastleSelfPage.TEXTS[Gen4Layout.family(page.data.id)])
	var font: Gen4Font = Gen4Font.of(page.data)
	_box.fill(15)
	_box.write(font, Gen4Text.filled(texts[Gen4CastlePage.Entry.POINTS], {0: Gen4SummaryText.padded(castle.at(Gen4FrontierCastle.Stat.POINTS), PADDED)}), 16, 16)
	_box.write(font, page.state.player_name)


func _do_call_battle_castle_function(values: Array[int]) -> void:
	var out: int = _answer(values[0] as Ask, values[1], values[2])
	if out != NOTHING:
		page.program.put(values[3], out)


func _answer(what: Ask, about: int, more: int) -> int:
	match what:
		Ask.SPECIES:
			return int(castle.foes[0]["party"][about]["species"])
		Ask.MOVE:
			return int(castle.foes[0]["party"][about]["moves"][more])
		Ask.LOOKS:
			return castle.looks(about)
		Ask.STREAK, Ask.ROUND, Ask.BATTLE, Ask.MODE:
			return int(castle.run[{Ask.STREAK: "streak", Ask.ROUND: "round", Ask.BATTLE: "battle", Ask.MODE: "mode"}[what]])
		Ask.KEPT:
			return int(castle.run.get("kept", false))
		Ask.POINTS:
			return castle.points()
		Ask.KIND:
			return castle.next_kind()
		Ask.FAINTED:
			return int(castle.fainted)
		Ask.HEARD_DARACH:
			return _once(castle.memory, "castle_heard")
		Ask.SEEN_VALET:
			return _once(castle.run, "met_valet")
		Ask.SEVERAL, Ask.TURN, Ask.SECOND:
			return 0
	return _act(what)


func _once(kept: Dictionary, name: String) -> int:
	var before: int = int(kept.get(name, false))
	kept[name] = true
	return before


func _act(what: Ask) -> int:
	match what:
		Ask.WON_ONE:
			castle.won_one()
		Ask.NEXT:
			return castle.beat_one()
		Ask.EARNED:
			var points: int = castle.earn()
			castle.receive(castle.mode(), points)
			return points
		Ask.READY:
			castle.make_ready()
		Ask.LOST, Ask.WON:
			castle.finish(what == Ask.WON)
		Ask.KEEP:
			castle.keep()
		Ask.EMBLEM:
			_show_emblem()
		Ask.RESET:
			page.finish({"reset": true})
	return NOTHING


func _show_emblem() -> void: ## `BattleCastle_UpdateEmblemFrame`
	var first: int = EMBLEM_TILES.x + EMBLEM_TILES.y * mini(int(castle.run["round"]), Gen4FrontierHall.POOLED_ROUNDS - 1)
	var half: int = EMBLEM.size.x / 2
	for y: int in EMBLEM.size.y:
		for x: int in EMBLEM.size.x:
			var tile: int = first + y * 32 + (x if x < half else EMBLEM.size.x - 1 - x)
			page.top.layer(Gen4FrontierRoom.BACK_LAYER).put_entry(EMBLEM.position.x + x, EMBLEM.position.y + y, tile | (FLIPPED if x >= half else 0))
