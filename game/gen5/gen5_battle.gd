class_name Gen5Battle
extends Gen5BattleShoot

## One battle with nothing drawn: [method run] plays on to the next [member request] or the end and returns rows to show; [method answer] replies.

const STAGE_LIMIT: int = 4000 ## Far more than any turn takes: reaching it means a battle that never ends.

var over: bool = false

var _stage: Callable = _open


func run() -> Array[Dictionary]: ## Everything up to the next [member request], or to the end.
	var steps: int = 0
	while not over and request.is_empty():
		do_steps()
		if request.is_empty() and _steps.is_empty():
			_stage.call()
		steps += 1
		if steps > STAGE_LIMIT:
			push_error("A battle goes nowhere in stage %s." % _stage.get_method())
			over = true
	var out: Array[Dictionary] = rows.filter(func(row: Dictionary) -> bool: return not row.is_empty())
	rows = []
	return out


func answer(given: Dictionary) -> void:
	if request.is_empty():
		return
	var asked: String = request["kind"]
	request = {}
	if shoot != null and asked != "line":
		takes.append(given)
	var then: Callable = _answered
	_answered = Callable()
	then.call(given)


func _open() -> void:
	if type == TUTORIAL:
		demonstrate()
	elif setup.has("dream_ball"):
		meet_dreamt()
	else:
		open_battle()
		enter_star()
		_stage = _choose
		return
	_stage = _close


func _choose() -> void:
	if shoot == null:
		_take_orders()
	else:
		before_take()
		_stage = _take_orders


func _take_orders() -> void:
	if clients[0].human:
		choose_acts()
	else:
		_given = think(clients[0])
	_stage = _fight


func _others(ask_them: Callable) -> Array[Action]: ## The orders of everyone but the player's.
	var out: Array[Action] = []
	for client: Client in clients:
		if client != null and client.id != 0:
			out.append_array(ask_them.call(client) as Array[Action])
	return out


func _fight() -> void:
	if shoot != null and not _given.is_empty():
		shoot.first_move = _given[0].move
	begin_turn(_given + _others(think))
	_stage = _go_on


func _go_on() -> void:
	match run_acts():
		GOES_ON:
			_stage = _choose
		ASKS_SWITCH:
			_ask_who_follows()
		ASKS_REPLACEMENT:
			_ask_to_replace()
		OVER_NOW, ESCAPED, CAUGHT:
			_stage = _close


func _ask_who_follows() -> void: ## Of one whose own move called it back.
	_choose_followers()
	_stage = func() -> void:
		run_switch(_given + _others(think_replacements))
		_stage = _go_on


func _choose_followers() -> void:
	if clients[0].human:
		choose_replacements()
	else:
		_given = think_replacements(clients[0])


func _ask_to_replace() -> void:
	_stage = _replace
	if type == WILD and style == SINGLE and clients[0].human and asked_places == [0]:
		ask_yes_no_at_once([&"battle_screen", 5, []], [&"battle_screen", 1, []], func(yes: bool) -> void:
			if yes:
				_choose_followers()
			elif try_to_run(clients[0].party[0]):
				_stage = _close
			else:
				_choose_followers())
		return
	_choose_followers()


func _replace() -> void:
	var theirs: Array[Action] = _others(think_replacements)
	if _may_shift():
		var next: Array = theirs.filter(func(act: Action) -> bool: return act.kind == ACT_CHANGE)
		if not next.is_empty():
			offer_shift(clients[1].party[next[0].slot])
	_stage = _send_replacements.bind(theirs)


func _may_shift() -> bool:
	return type == TRAINER and style == SINGLE and clients[0].human and int(setup.get("options", {}).get("battle_style", 0)) == 0 \
		and asked_places.all(func(place: int) -> bool: return place != 0) and able_count(0) > 1


func _send_replacements(theirs: Array[Action]) -> void:
	var orders: Array[Action] = _given + theirs
	_given = []
	match run_replacements(orders):
		GOES_ON:
			_stage = _choose
		ASKS_REPLACEMENT:
			_ask_to_replace()
		OVER_NOW:
			_stage = _close


func _close() -> void:
	close_battle()
	over = true
