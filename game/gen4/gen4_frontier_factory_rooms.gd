class_name Gen4FrontierFactoryRooms
extends Gen4FrontierHallRooms
## The Battle Factory's own commands in its rooms (`frscrcmd_battle_factory.c`).

const Ask = Gen4FrontierFactory.Ask
const NOBODY: int = 0xFF
const FLOOR := Rect2i(3, 10, 26, 11) ## The light of the machine that brings the rentals.

var factory: Gen4FrontierFactory
var _picked: Array = []


func _init(over: Gen4FrontierPage) -> void:
	super(over)
	factory = Gen4FrontierFactory.new(page.data, page.state)
	hall = factory


func _do_init_battle_factory(values: Array[int]) -> void:
	if values[0] == 0:
		factory.start(values[1] as Gen4FrontierFactory.Mode, values[2] != 0)


func _do_battle_factory_load_trainers_for_round(values: Array[int]) -> void:
	factory.load_round(values[0] != 0)


func _do_free_battle_factory(_values: Array[int]) -> void:
	if not bool(factory.run.get("kept", false)):
		factory.memory.erase("factory")


func _do_open_battle_factory_app_initial(_values: Array[int]) -> void:
	_choose(false)


func _do_open_battle_factory_app_for_trade(_values: Array[int]) -> void:
	_choose(true)


func _choose(trading: bool) -> void: ## `BattleFactoryApp_Init`
	_picked = []
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.open(Gen4FactoryPage.open_for(page.data, page.state, factory, trading), func(result: Dictionary) -> void:
		_picked = result.get("slots", [])
		page.top.brightness = Gen4Page.DARK
		page.bottom.brightness = Gen4Page.DARK
		done[0] = true)


func _do_add_selected_rentals_to_party(_values: Array[int]) -> void:
	factory.rent(_picked)


func _do_battle_factory_setup_next_opponent(_values: Array[int]) -> void:
	factory.draw_next()


func _do_battle_factory_apply_trade(_values: Array[int]) -> void:
	if _picked.size() == 2:
		factory.trade(_picked[0], _picked[1])


func _do_battle_factory_setup_next_opponents_party(_values: Array[int]) -> void:
	factory.meet_next()


func _do_battle_factory_start_battle(_values: Array[int]) -> void:
	factory.heal()
	fight(factory.setup(own()))


func _do_battle_factory_check_won_battle(values: Array[int]) -> void:
	page.program.put(values[0], int(won))


func _do_battle_factory_print_trainer_intro(values: Array[int]) -> void:
	say(factory.line(factory.trainer(values[0])))


func _do_call_battle_factory_function(values: Array[int]) -> void:
	page.program.put(values[3], _answer(values[0] as Ask, values[1], values[2]))


func _answer(what: Ask, about: int, more: int) -> int:
	match what:
		Ask.PICKED:
			return int(_picked[about]) if about < _picked.size() else NOBODY
		Ask.SPECIES:
			return int(factory.next_foes[about]["mon"]["species"])
		Ask.MOVE:
			return int(factory.next_foes[about]["mon"]["moves"][more])
		Ask.TYPE:
			return int(Gen4Mon.record(page.data, int(factory.next_foes[about]["mon"]["species"]), int(factory.next_foes[about]["mon"].get("form", 0)))["types"][0])
		Ask.COMMON:
			return factory.common_type()
		Ask.LOOKS:
			return factory.looks(about)
		Ask.RENTED:
			for index: int in factory.run["party"].size():
				page.words[index] = page.data.gen4_names(&"species_names")[int(factory.run["party"][index]["mon"]["species"])]
		Ask.FLOOR:
			page.top.layer(Gen4FrontierRoom.BACK_LAYER).repaint(FLOOR, about)
		Ask.CORRIDOR, Ask.CORRIDOR_STOPS:
			page.room.drifting = what == Ask.CORRIDOR
	return _count(what)


func _count(what: Ask) -> int:
	match what:
		Ask.STREAK:
			return int(factory.run["streak"])
		Ask.WON_ONE:
			factory.run["streak"] = mini(int(factory.run["streak"]) + 1, Gen4FrontierHall.MOST_STREAK)
		Ask.NEXT:
			return factory.beat_one()
		Ask.BATTLE:
			return int(factory.run["battle"])
		Ask.ROUND:
			return int(factory.run["round"])
		Ask.MODE:
			return factory.mode()
		Ask.KEPT:
			return int(factory.run.get("kept", false))
		Ask.LOST, Ask.WON:
			factory.finish(what == Ask.WON)
		Ask.KEEP:
			factory.keep_count()
			factory.run["kept"] = true
		Ask.POINTS:
			return factory.points()
		Ask.KIND:
			return factory.next_kind()
		Ask.SEEN_HEAD:
			var seen: int = int(factory.run.get("met_head", false))
			factory.run["met_head"] = true
			return seen
		Ask.RESET:
			page.finish({"reset": true})
	return 0
