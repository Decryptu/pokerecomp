class_name Gen4FrontierHallRooms
extends RefCounted
## The commands every hall of the Battle Frontier answers alike in its rooms.

const FLASHES: int = 2
const FLASH_STEPS: int = 8 ## From white to black.
const SHUT: Vector2i = Vector2i(32, 12) ## The [Gen4Wipe] into the battle, and its steps.

var page: Gen4FrontierPage
var won: bool = false ## The last battle.


func _init(over: Gen4FrontierPage) -> void:
	page = over


func _do_flash(_values: Array[int]) -> void: ## `ov104_02231148`
	_song(false)
	_flash(FLASHES)


func _do_play_frontier_brain_encounter_effect(_values: Array[int]) -> void:
	_song(true)
	_flash(FLASHES)


func _song(brain: bool) -> void:
	page.sounds.append({"kind": "scene", "scene": Gen4AudioEngine.Scene.BATTLE, "id": Gen4FieldChallenge.frontier_song(page.files, Gen4Layout.family(page.data.id), brain)})


func _flash(left: int) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	_flash_once(left, done)


func _flash_once(left: int, done: Array[bool]) -> void:
	if left == 0:
		page.wipe(true, SHUT.x, SHUT.y, 1, false, func() -> void: done[0] = true)
		return
	page.fade(Gen4Page.WHITE, 0, FLASH_STEPS, 1, _flash_once.bind(left - 1, done), [page.top])


func _do_increment_record_value(values: Array[int]) -> void:
	Gen4FieldRecords.add(page.state, values[0])


func _do_increment_trainer_score(values: Array[int]) -> void:
	Gen4FieldRecords.score(page.state, Gen4Layout.family(page.data.id), values[0])


func _do_heal_party(_values: Array[int]) -> void:
	for mon: Dictionary in page.state.party:
		Gen4Mon.heal(page.data, mon)


func _do_save(_values: Array[int]) -> void:
	page.store()


func _do_save_recording(values: Array[int]) -> void: ## Nothing here records a battle, so the attendant says that it did not work.
	page.program.put(values[3], 0)


func _do_has_recording(values: Array[int]) -> void:
	page.program.put(values[0], 0)


func fight(setup: Dictionary) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.fight(setup, func(result: Dictionary) -> void:
		won = int(result.get("outcome", 0)) not in Gen4FieldBattles.FAINTED
		done[0] = true)


func own() -> Dictionary: ## The player's side of a [Gen4BattleSetup].
	return Gen4BattleSetup.player(page.data, page.state, {"time": 0, "weather": 0, "map_header": 0})


func say(line: String) -> void:
	page.say(line)
	page.program.wait(func() -> bool: return not page.talk.printing())
