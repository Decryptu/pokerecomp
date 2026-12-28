class_name Gen5FieldStory
extends RefCounted
## The two ways a script gives up the field for good: a lost battle (`event_battle_lose.c`) and the end of the story (`event_game_clear.c`).

const AT_HOME: int = 2 ## The scripts after a defeat: whoever waits at home, and a Pokémon Center's nurse.
const AT_CENTER: int = 2001
const AFTER_HALL: int = 9601
const CROWNED: String = "crowned" ## In [member Gen5Field.memory]: when, and for how many seconds the boards tell of it.
const CELEBRATED: int = 86400
const ENDING: int = 0x9F8 ## The flag that is on meanwhile.
const HEARD_OF: Array[int] = [0x56, 0x5A]
const ONE_TYPE: Array[int] = [236, 242, 245, 243, 244, 248, 247, 249, 252, 237, 238, 240, 239, 246, 241, 250, 251] ## The medals, by type.
const LAST_LOOKS: Array[Dictionary] = [ ## The first where the credits begin, the second after them.
	{"to": {"zone": 0x8B, "at": Vector3i(31, 47, 1), "facing": Gen4Object.Way.SOUTH}, "script": 1},
	{"to": {"zone": 0x1AB, "at": Vector3i(43, 1, 757), "facing": Gen4Object.Way.SOUTH}, "script": 32},
]
const END_SONG: int = 0x4F4
const FAREWELLS: Dictionary[StringName, int] = {RomRegistry.WHITE: 8, RomRegistry.BLACK: 7} ## The films after the first credits.
const PAUSE: int = 60
const AWAY: int = 30

var _field: Gen5Field


func _init(field: Gen5Field) -> void:
	_field = field


func set_refuge(number: int) -> void:
	_field.memory["refuge"] = number


func refuge() -> int:
	return int(_field.memory.get("refuge", Gen5Refuges.HOME))


func black_out() -> void: ## To where the party was healed last.
	await _field.ask({"kind": "screen", "screen": "defeat"})
	var to: Dictionary = Gen5Refuges.way_to(_field.files, refuge())
	_field.memory["way_out"] = _field.fly_place(Gen5Refuges.row(_field.files, refuge()).town)
	_field.crowd.forget_boulders(_field.family)
	_field.player.change(0)
	_field.pair.part()
	_field.voices.clear()
	_field.enter_zone(to)
	_field.run_script(AT_HOME if refuge() == Gen5Refuges.HOME else AT_CENTER)


func finish(repeat: bool) -> void:
	_field.put({"kind": "fade_music", "frames": AWAY})
	if _field.family == Gen5Layout.SECOND:
		await _finish_second(repeat)
	elif repeat:
		await _finish_league()
	else:
		await _finish_first()
	_field.put({"kind": "title"})


func _screen(name: String, with: Dictionary = {}) -> void:
	await _field.ask({"kind": "screen", "screen": name}.merged(with))


func _finish_first() -> void: ## N's Castle.
	await _screen("credits", {"skippable": false})
	await _field.wait(PAUSE)
	await _screen("demo", {"demo": FAREWELLS.get(_field.data.id, FAREWELLS[RomRegistry.WHITE]), "value": 0})
	await _field.wait(PAUSE)
	_field.host.run_at_once(AFTER_HALL)
	await _screen("save_after", {"league": false})
	await _field.wait(PAUSE)
	await _screen("the_end")


func _finish_league() -> void:
	await _fade_away()
	await _screen("hall_of_fame")
	_field.host.run_at_once(AFTER_HALL)
	await _screen("save_after", {"league": true})
	await _screen("credits", {"skippable": true})
	await _screen("the_end")


func _finish_second(repeat: bool) -> void:
	_field.state.set_flag(ENDING)
	_give_medals()
	await _fade_away()
	await _screen("hall_of_fame")
	if not repeat:
		await _screen("unova_link", {"key": "challenge" if _field.data.id == RomRegistry.BLACK2 else "easy"})
		await _field.wait(PAUSE)
	_field.host.run_at_once(AFTER_HALL)
	await _screen("save_after", {"league": repeat})
	await _field.wait(PAUSE)
	await _look(LAST_LOOKS[0])
	await _screen("credits", {"skippable": repeat})
	await _look(LAST_LOOKS[1])
	_field.put({"kind": "music", "id": END_SONG})
	await _screen("the_end")
	_field.state.set_flag(ENDING, false)


func _fade_away() -> void:
	_field.fade(true)
	await _field.wait_fade()


func _look(at: Dictionary) -> void: ## The scripts there show the land by themselves.
	_field.enter_zone(at.to)
	_field.put({"kind": "music", "id": 0})
	_field.run_script(at.script)
	while _field.host.running():
		_field.host.step()
		await _field.ticked


func _give_medals() -> void: ## One for a whole party of a type.
	var state: Gen4State = _field.state
	for medal: int in HEARD_OF:
		Gen5Medals.discover(state, medal)
	var party: Array = state.party.filter(func(mon: Dictionary) -> bool: return not mon.egg)
	for type: int in ONE_TYPE.size():
		if party.all(func(mon: Dictionary) -> bool: return type in Gen5Mon.types(_field.data, mon)):
			Gen5Medals.give(state, ONE_TYPE[type])
