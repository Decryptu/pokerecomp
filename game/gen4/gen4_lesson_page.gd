class_name Gen4LessonPage
extends Gen4RoutinePage
## What is said and asked on every screen of the moves a Pokémon can remember or be taught. Answers `{"learned": bool}`, the Pokémon having been changed.

enum Say { WHICH, TEACH, GIVE_UP, LEARNED, FULL, POOF, LEARNED_LOUDLY, STOP, NOT_LEARNED, FORGET = 10 }
const NONE: int = 4 ## The place of the move that is not learned.
const REMINDS: int = 11 ## From a tutor's sentences to the reminder's.

var state: Gen4State
var _mon: Dictionary
var _moves: Array[int] = []
var _texts: PackedStringArray
var _first_text: int


func _init(game_data: GameData, game_state: Gen4State, mon: Dictionary, moves: Array, reminds: bool, bank: int) -> void:
	super(game_data)
	state = game_state
	_mon = mon
	_moves.assign(moves)
	_texts = data.gen4_text(bank)
	_first_text = REMINDS if reminds else 0


func _run() -> void:
	while fading():
		await stepped
	while true:
		var move: int = await _pick()
		if move == Gen4List.CANCEL:
			if await _agrees(Say.GIVE_UP):
				_go(false)
				return
		elif (_mon["moves"] as Array).size() >= NONE:
			await _replace(move)
			return
		elif await _agrees(Say.TEACH, move):
			await _say(Say.LEARNED, move)
			_learn((_mon["moves"] as Array).size(), move)
			return
		_pick_again()


func _replace(move: int) -> void: ## Until a known move is given up for [param move], or it is.
	while true:
		if await _agrees(Say.FULL, move):
			var slot: int = await _choose_old(move)
			while slot < NONE and not await _agrees(Say.FORGET, slot):
				slot = await _choose_old(move)
			if slot < NONE:
				await _say(Say.POOF, slot)
				await _say(Say.LEARNED_LOUDLY, move)
				_learn(slot, move)
				return
		if await _agrees(Say.STOP, move):
			await _say(Say.NOT_LEARNED, move)
			_go(false)
			return


func _learn(slot: int, move: int) -> void:
	if slot == (_mon["moves"] as Array).size():
		for key: String in ["moves", "pp", "pp_ups"]:
			_mon[key].append(0)
	Gen4Mon.replace_move(data, _mon, slot, move)
	_go(true)


func _sentence(number: Say, about: int = 0) -> String:
	var move: int = int(_mon["moves"][about]) if number in [Say.FORGET, Say.POOF] else about
	var name_of: String = String(data.move(move)["name"]) if move != 0 else ""
	return Gen4Text.filled(_texts[_first_text + number], {0: name_of if number == Say.FORGET else String(_mon["nickname"]), 1: name_of})


func _forgotten(move: int) -> int: ## The place of the one that the summary's page gives up for [param move], over a dark page.
	var answer: Dictionary = await visit(_summary({"list": [_mon], "locked": true, "move": move}))
	var slot: int = int(answer.get("slot", NONE))
	return slot if slot >= 0 else NONE


func _summary(how: Dictionary) -> Gen4Page:
	return Gen4SummaryPage.open_for(data, state, how)


# --- What each screen does its own way ----------------------------------------------------------------------------

func _pick() -> int: ## The move to teach, or [constant Gen4List.CANCEL].
	return Gen4List.CANCEL


func _pick_again() -> void: ## A question about one was answered no.
	pass


func _agrees(_number: Say, _about: int = 0) -> bool: ## [param _about]: the move, or for [constant Say.FORGET] the place of the one it takes.
	return true


func _say(_number: Say, _about: int) -> void:
	pass


func _choose_old(move: int) -> int:
	return await _forgotten(move)


func _go(learned: bool) -> void:
	leave({"learned": learned})
