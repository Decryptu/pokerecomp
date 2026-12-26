class_name Gen4FrontierTowerRooms
extends Gen4FrontierHallRooms
## The Battle Tower's own commands in its rooms (`frscrcmd_battle_tower.c`).

const PLAYER: int = 0
const PARTNER: int = 1
const WHICH: int = 2

var tower: Gen4FrontierTower


func _init(over: Gen4FrontierPage) -> void:
	super(over)
	tower = Gen4FrontierTower.new(page.data, page.state)
	hall = tower


func _do_call_battle_tower_function(values: Array[int]) -> void:
	page.program.put(values[2], _answer(values[0] as Gen4FrontierTower.Ask, values[1]))


func _answer(what: Gen4FrontierTower.Ask, about: int) -> int:
	match what:
		Gen4FrontierTower.Ask.NONE:
			return int(tower.run.is_empty())
		Gen4FrontierTower.Ask.MODE:
			return tower.mode()
		Gen4FrontierTower.Ask.NEXT:
			return int(tower.run["next"])
		Gen4FrontierTower.Ask.WON_ONE:
			return tower.beat_one()
		Gen4FrontierTower.Ask.SEVEN:
			return int(tower.round_won())
		Gen4FrontierTower.Ask.STREAK:
			return tower.streak()
		Gen4FrontierTower.Ask.TEAMS:
			tower.draw_foes()
		Gen4FrontierTower.Ask.LOOKS:
			return tower.looks(about)
		Gen4FrontierTower.Ask.PEOPLE:
			return looks_of(about)
		Gen4FrontierTower.Ask.SET_TYCOON:
			tower.run["tycoon"] = about
		Gen4FrontierTower.Ask.LOST:
			tower.finish(false)
		Gen4FrontierTower.Ask.WON:
			tower.finish(true)
		Gen4FrontierTower.Ask.KEEP:
			tower.run["kept"] = true
		Gen4FrontierTower.Ask.POINTS:
			return tower.pay(tower.points())
		Gen4FrontierTower.Ask.RESET:
			page.finish({"reset": true})
	return 0


func looks_of(who: int) -> int: ## `BattleTower_GetPartnerParam`
	match who:
		WHICH:
			return int(tower.run["partner"])
		PARTNER:
			return tower.looks_of(int(tower.partner()["class"]))
	return page.own_looks()


func _do_battle_tower_print_trainer_intro(values: Array[int]) -> void:
	say(tower.line(int(tower.foes[values[0]]["number"])))


func _do_battle_tower_start_battle(_values: Array[int]) -> void:
	fight(tower.setup(own()))


func _do_battle_tower_check_won_battle(values: Array[int]) -> void:
	page.program.put(values[0], int(won))
