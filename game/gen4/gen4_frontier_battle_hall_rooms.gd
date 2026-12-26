class_name Gen4FrontierBattleHallRooms
extends Gen4FrontierHallRooms
## The Battle Hall's own commands in its rooms (`frscrcmd_battle_hall.c`).

const Ask = Gen4FrontierBattleHall.Ask

var rules: Gen4FrontierBattleHall


func _init(over: Gen4FrontierPage) -> void:
	super(over)
	rules = Gen4FrontierBattleHall.new(page.data, page.state)
	hall = rules


func _do_init_battle_hall(values: Array[int]) -> void:
	if values[0] == 0:
		rules.start(values[1] as Gen4FrontierBattleHall.Mode, [values[2], values[3]])
	else:
		rules.resume()


func _do_free_battle_hall(_values: Array[int]) -> void:
	if not bool(rules.run.get("kept", false)):
		rules.memory.erase("hall")


func _do_battle_hall_setup_next_opponent(_values: Array[int]) -> void:
	rules.draw_next()


func _do_open_battle_hall_app(_values: Array[int]) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.open(Gen4BattleHallPage.new(page.data, page.state, rules), func(result: Dictionary) -> void:
		rules.square = int(result.get("square", 0))
		page.top.brightness = Gen4Page.DARK
		page.bottom.brightness = Gen4Page.DARK
		done[0] = true)


func _do_battle_hall_start_battle(_values: Array[int]) -> void:
	_do_heal_party([])
	fight(rules.setup(own()))


func _do_battle_hall_cleanup_battle(_values: Array[int]) -> void:
	pass


func _do_battle_hall_check_won_battle(values: Array[int]) -> void:
	page.program.put(values[0], int(won))


func _do_battle_hall_print_trainer_intro(values: Array[int]) -> void:
	say(rules.line(rules.trainer(values[0])))


func _do_battle_hall_update_win_record(values: Array[int]) -> void:
	page.program.put(values[0], int(rules.enter_record()))


func _do_cmd_c7(_values: Array[int]) -> void: ## Tells the television of a round won alone.
	pass


func _do_call_battle_hall_function(values: Array[int]) -> void:
	page.program.put(values[3], _answer(values[0] as Ask, values[1]))


func _answer(what: Ask, about: int) -> int:
	match what:
		Ask.SQUARE:
			return rules.square
		Ask.STREAK:
			return int(rules.run["streak"])
		Ask.ROUND:
			return int(rules.run["round"])
		Ask.BATTLE:
			return int(rules.run["battle"])
		Ask.MODE:
			return rules.mode()
		Ask.KEPT:
			return int(rules.run.get("kept", false))
		Ask.SPECIES:
			return int(rules.fighters()[0]["species"])
		Ask.LOOKS:
			return rules.looks_of(int(rules.who(rules.trainer(about))["class"]))
		Ask.RANK:
			return rules.rank()
		Ask.POINTS:
			return rules.points()
		Ask.KIND:
			return rules.head()
	return _act(what, about)


func _act(what: Ask, about: int) -> int:
	match what:
		Ask.WON_ONE:
			rules.run["streak"] = mini(int(rules.run["streak"]) + 1, Gen4FrontierHall.MOST_STREAK)
		Ask.NEXT:
			return rules.beat_one()
		Ask.RISE:
			rules.rise()
		Ask.CAP:
			rules.cap()
		Ask.LOST, Ask.WON:
			rules.finish(what == Ask.WON)
		Ask.KEEP:
			rules.keep_count()
			rules.run["kept"] = true
		Ask.LIGHTS:
			page.room.lit = about == 0
		Ask.RESET:
			page.finish({"reset": true})
	return 0
