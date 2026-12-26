class_name Gen4ScriptSideGames
extends Gen4ScriptCommands
## The script commands of HeartGold's own games and puzzles.

const PICTURES: int = 4 ## `ALPH_PUZZLE_MAX`
const COURSE_ANSWERS: Array[String] = ["points", "earned", "place"] ## Of [Gen4AthleticsCoursePage].
const COURSE_NAMES: int = 11 ## In the Dome's bank of names, the Supreme Cup's with them.
const PRIZES: int = 12 ## At most on offer in a day.
const STATUE: int = 0xF6 ## The first's number.
const PEDESTALS: Array[Vector3i] = [Vector3i(4, 0, 10), Vector3i(7, 0, 5), Vector3i(10, 0, 10)]
## What `hg_2d4` can ask for after the ten events.
const TOLD: Array[Gen4Athletics.Counter] = [
	Gen4Athletics.Counter.FIRSTS, Gen4Athletics.Counter.FAME, Gen4Athletics.Counter.JOINED, Gen4Athletics.Counter.ORDERS,
	Gen4Athletics.Counter.JUMPS, Gen4Athletics.Counter.TACKLES, Gen4Athletics.Counter.DASHES, Gen4Athletics.Counter.SWITCHES,
]


func cmd_alph_puzzle(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "screen", "screen": "alph_puzzle", "picture": values[0] if values[0] < PICTURES else 0})


func cmd_open_alph_hidden_room(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Only reads what is written on the wall.
	return ask(context, {"kind": "carving", "wall": values[0]})


func cmd_casino_game(context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## A machine and a city, for the slot machines that were here: Voltorb Flip is the same at both counters.
	return ask(context, {"kind": "screen", "screen": "voltorb_flip"})


func athletics() -> Gen4Athletics:
	return Gen4Athletics.new(state)


func cmd_open_pokeathlon_records(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return ask(context, {"kind": "screen", "screen": "athletics", "room": values[0]})


## The Pokéathlon: with friends or not, an advanced course or not, and which; then where it answers whether it was
## given up, the points, the Athlete Points for them and the place.
func cmd_pokeathlon(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.put({"kind": "screen", "screen": "pokeathlon", "course": values[2], "advanced": values[1] != 0})
	field.asking = true
	return context.wait(func() -> bool:
		if field.asking:
			return false
		var told: Dictionary = field.answered if field.answered is Dictionary else {}
		set_result(values[3], int(told.is_empty()))
		for index: int in COURSE_ANSWERS.size():
			set_result(values[4 + index], told.get(COURSE_ANSWERS[index], 0))
		return true)


func cmd_hg_2d4(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## How often something happened at the Dome.
	var asked: int = values[0] - Gen4Athletics.EVENTS
	var count: int = 0
	if asked < 0:
		count = athletics().won(values[0])
	elif asked < TOLD.size():
		count = athletics().counter(TOLD[asked])
	set_result(values[1], mini(count, 0xFFFF))
	return false


func cmd_hg_2d5(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Fame won, or used up by whoever has told of it.
	athletics().count(Gen4Athletics.Counter.FAME, values[1] if values[0] == 0 else -values[1], Gen4Athletics.MOST_FAME)
	return false


func cmd_hg_2e7(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `ScrCmd_743`
	return ask(context, {"kind": "athlete_data", "part": values[0]})


func cmd_check_pokeathlon_prizes_sold_out(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## Despite its name it answers whether some are left.
	var offered: Array[int] = Gen4ScriptGoods.listed(field.files, field.data.id, &"mart_athlete", field.clock.weekday() + 7 * int(field.national_dex()))
	set_result(values[0], int(state.extra.get("athlete_prizes", []).size() < mini(offered.size(), PRIZES)))
	return false


func cmd_buffer_pokeathlon_course_name(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	return (host.helper(Gen4ScriptNames) as Gen4ScriptNames).write(values[0], field.data.gen4_text(Gen4AthleticsPage.NAMES_BANK)[values[1]] if values[1] < COURSE_NAMES else "")


func cmd_create_pokeathlon_friendship_room_statues(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var winners: Array = athletics().kept()["statues"]
	for index: int in PEDESTALS.size():
		var old: Gen4Object = field.crowd.find(STATUE + index)
		if old != null:
			field.crowd.remove(old)
		if index < winners.size():
			_put_statue(STATUE + index, PEDESTALS[index], winners[index])
	return false


func _put_statue(id: int, at: Vector3i, of: Dictionary) -> void: ## `ov01_02201F98`
	var statue := Gen4Object.new()
	statue.id = id
	statue.map = field.map
	statue.gfx = Gen4FieldFollower.FIRST_PICTURE + Gen4FieldFollower.look(field.files, of["species"], of["form"], of["gender"])
	statue.data = PackedInt32Array([of["species"], 0, 0])
	statue.gilt = true
	statue.put(at, Gen4Object.Way.SOUTH)
	field.crowd.adopt(statue)
	field.settle(statue)
