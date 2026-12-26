class_name Gen4FrontierHallRooms
extends RefCounted
## The commands every hall of the Battle Frontier answers alike in its rooms.

const FLASHES: int = 2
const FLASH_STEPS: int = 8 ## From white to black.
const SHUT: Vector2i = Vector2i(32, 12) ## The [Gen4Wipe] into the battle, and its steps.
const RECORDED: Dictionary[int, Array] = { ## The Vs. Recorder's kinds of battles.
	1: [15, 16, 17, 17, 15, 15, 17], 2: [18, 19, 20, 20], 3: [21, 22, 23, 23], 4: [27, 28, 29, 29], 5: [24, 25, 26, 26], 6: [30, 31, 32, 32],
}

var page: Gen4FrontierPage
var hall: Gen4FrontierHall
var ended: Dictionary = {} ## What the last battle answered,
var won: bool = false ## and whether it was won.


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


func _do_add_to_record_value(values: Array[int]) -> void:
	Gen4FieldRecords.add(page.state, values[0], values[1])


func _do_get_num_battle_points(values: Array[int]) -> void:
	page.program.put(values[0], int(page.state.extra.get("battle_points", 0)))


func _do_give_battle_points(values: Array[int]) -> void:
	hall.pay(values[0])


func _do_remote_battle_points(values: Array[int]) -> void: ## Takes them.
	hall.pay(-values[0])


func _do_get_player_obj_event_gfx(values: Array[int]) -> void:
	page.program.put(values[0], page.own_looks())


func _do_init_particle_system(values: Array[int]) -> void:
	page.effects.open(values[0], values[1], values[2] != 0)


func _do_free_particle_system(values: Array[int]) -> void:
	page.effects.close(values[0])


func _do_create_particle_system_emitter(values: Array[int]) -> void:
	page.effects.emit(values[0], values[1])


func _do_wait_for_particle_system_emitters(_values: Array[int]) -> void:
	page.program.wait(func() -> bool: return not page.effects.busy())


func _do_cmd_4c(values: Array[int]) -> void:
	page.effects.rock(Vector2i(values[0], values[1]), values[2], values[3])


func _do_cmd_4d(_values: Array[int]) -> void:
	page.program.wait(func() -> bool: return not page.effects.rocking())


func _do_cmd_45(values: Array[int]) -> void: ## One of the party on a screen of the room.
	page.room.add_picture(values[3], Gen4Pics.picture(page.data, page.state.party[values[0]]), Vector2i(values[1], values[2]))


func _do_cmd_46(values: Array[int]) -> void:
	page.room.remove_object(values[0])


func _do_cmd_4e(_values: Array[int]) -> void: ## Hides where a sprite that left the screen above would come back below; here none does.
	pass


func _do_heal_party(_values: Array[int]) -> void:
	for mon: Dictionary in page.state.party:
		Gen4Mon.heal(page.data, mon)


func _do_save(_values: Array[int]) -> void:
	page.store()


func _do_init_new_battle_recording(_values: Array[int]) -> void:
	page.recording = null


func _do_free_battle_recording(_values: Array[int]) -> void:
	page.recording = null


func _do_recordings_open(values: Array[int]) -> void: ## `sub_0202FAC0`: whether the menu offers to keep the last battle, which only unknown versions of linked players forbid.
	page.program.put(values[0], 1)


func _do_save_recording(values: Array[int]) -> void: ## `ov104_02230A2C`: the hall, how it was fought, the wins in a row and where the answer goes.
	if page.recording != null:
		Gen4Recorder.new(page.state).record(page.recording, RECORDED[values[0]][values[1]], values[2])
	page.program.put(values[3], int(page.recording != null))


func _do_has_recording(values: Array[int]) -> void:
	page.program.put(values[0], int(not Gen4Recorder.new(page.state).video(Gen4Recorder.OWN).is_empty()))


func fight(setup: Dictionary) -> void:
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.fight(setup, func(result: Dictionary) -> void:
		ended = result
		won = int(result.get("outcome", 0)) not in Gen4FieldBattles.FAINTED
		done[0] = true)


func open(screen: Gen4Page, then: Callable = Callable()) -> void: ## [param then] hears what it answers; the room's script goes on in the dark.
	var done: Array[bool] = [false]
	page.program.wait(func() -> bool: return done[0])
	page.open(screen, func(result: Dictionary) -> void:
		if then.is_valid():
			then.call(result)
		page.top.brightness = Gen4Page.DARK
		page.bottom.brightness = Gen4Page.DARK
		done[0] = true)


func own() -> Dictionary: ## The player's side of a [Gen4BattleSetup].
	return Gen4BattleSetup.player(page.data, page.state, {"time": 0, "weather": 0, "map_header": 0})


func say(line: String) -> void:
	page.say(line)
	page.program.wait(func() -> bool: return not page.talk.printing())
