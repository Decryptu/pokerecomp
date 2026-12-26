class_name Gen4FrontierTowerRooms
extends RefCounted
## The Battle Tower's own commands in its rooms (`frscrcmd_battle_tower.c`).

const PLAYER: int = 0
const PARTNER: int = 1
const WHICH: int = 2
const FLASHES: int = 2
const FLASH_STEPS: int = 8 ## From white to black.
const SHUT: Vector2i = Vector2i(32, 12) ## The [Gen4Wipe] into the battle, and its steps.

var page: Gen4FrontierPage
var tower: Gen4FrontierTower
var _won: bool = false
var _family: StringName


func _init(over: Gen4FrontierPage) -> void:
	page = over
	tower = Gen4FrontierTower.new(page.data, page.state)
	_family = tower.family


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
			return tower.pay()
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
	page.say(tower.line(int(tower.foes[values[0]]["number"])))
	page.program.wait(func() -> bool: return not page.talk.printing())


func _do_flash(_values: Array[int]) -> void: ## `ov104_02231148`
	_song(false)
	_flash(FLASHES)


func _do_play_frontier_brain_encounter_effect(_values: Array[int]) -> void:
	_song(true)
	_flash(FLASHES)


func _song(brain: bool) -> void:
	page.sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.BATTLE, "id": Gen4FieldChallenge.frontier_song(page.files, _family, brain)})


func _flash(left: int) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	_flash_once(left, done)


func _flash_once(left: int, done: Array[bool]) -> void:
	if left == 0:
		page.wipe(true, SHUT.x, SHUT.y, 1, false, func() -> void: done[0] = true)
		return
	page.fade(Gen4Page.WHITE, 0, FLASH_STEPS, 1, _flash_once.bind(left - 1, done), [page.top])


func _do_battle_tower_start_battle(_values: Array[int]) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.fight(tower.setup(Gen4BattleSetup.player(page.data, page.state, {"time": 0, "weather": 0, "map_header": 0})), func(result: Dictionary) -> void:
		_won = int(result.get("outcome", 0)) not in Gen4FieldBattles.FAINTED
		done[0] = true)


func _do_battle_tower_check_won_battle(values: Array[int]) -> void:
	page.program.put(values[0], int(_won))


func _do_increment_record_value(values: Array[int]) -> void:
	Gen4FieldRecords.add(page.state, values[0])


func _do_increment_trainer_score(values: Array[int]) -> void:
	Gen4FieldRecords.score(page.state, _family, values[0])


func _do_heal_party(_values: Array[int]) -> void:
	for mon: Dictionary in page.state.party:
		Gen4Mon.heal(page.data, mon)


func _do_save(_values: Array[int]) -> void:
	page.store()


func _do_save_recording(values: Array[int]) -> void: ## Nothing here records a battle, so the attendant says that it did not work.
	page.program.put(values[3], 0)


func _do_has_recording(values: Array[int]) -> void:
	page.program.put(values[0], 0)
