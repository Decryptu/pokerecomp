class_name Gen5BattleTurn
extends Gen5BattleBag

## A turn from the first action to its check (`ServerFlow_RunTurn` and its kin). Each `run_*` goes on from where
## the one before stopped, for the player may have had to choose something in between.

enum { CHECK_START, CHECK_WEATHER, CHECK_BEGIN, CHECK_CONDITIONS, CHECK_PLACES, CHECK_END, CHECK_DONE }

const MOST_TURNS: int = 9999
const WEATHER_ENDS: Dictionary = {SUN: 0x59, RAIN: 0x5A, SANDSTORM: 0x5B, HAIL: 0x5C}
const WEATHER_HURTS: Dictionary = {SANDSTORM: 0x18C, HAIL: 0x18F}
const EFFECT_WEATHER_HURTS: int = 0x290
const EFFECT_WEATHER_HURT: int = 0x255

var _next: int = 0
var _before: int = ACT_NONE
var _check: int = CHECK_START
var _checked: Array[Gen5Battler] = []
var _met: bool = false ## The moves of this turn have been told before the first of them.


func start_battle() -> void: ## `ServerFlow_StartBattle`, once everyone is on the screen.
	var sky: int = int(setup.get("weather", NO_WEATHER))
	if sky != NO_WEATHER and can_change_weather(sky, FOR_GOOD):
		set_weather(sky, FOR_GOOD)
	for client: Client in clients:
		if client == null:
			continue
		for slot: int in mini(client.cover, client.party.size()):
			if not client.party[slot].is_fainted():
				come_out(client.id, slot, slot)
				shown_hp[client.party[slot].id] = client.party[slot].hp
	remember_foe()
	welcome()


func begin_turn(given: Array[Action]) -> void:
	revived.clear()
	fainted.push_front([])
	fainted.resize(KEPT_TURNS)
	paid = 0
	_met = false
	end_pauses()
	asked_places = []
	for mon: Gen5Battler in fighters():
		mon.set_flag(STAYS_RECHARGING, false)
	put_in_order(given)
	_next = 0


func run_acts() -> int: ## `ActionOrder_Run`.
	result = GOES_ON
	_before = ACT_NONE
	while _next < acts.size():
		var act: Action = acts[_next]
		if _before == ACT_ROTATE and act.kind != ACT_ROTATE:
			_tell_apart(ON_ROTATION_IN, Gen5BattleEvent.new())
			order_again(_next)
			act = acts[_next]
		_before = _perform(act)
		_next += 1
		var gained: bool = check_experience()
		if is_over():
			result = OVER_NOW
		elif result not in [CAUGHT, ASKS_SWITCH] and gained:
			result = AGAIN
		if result not in [GOES_ON, ESCAPED]:
			return result
	if result == GOES_ON:
		result = _end_acts()
	return result


func _end_acts() -> int:
	var gained: bool = _check_turn()
	if is_over():
		return OVER_NOW
	if gained:
		return AGAIN
	var back: bool = revived.any(func(mon: int) -> bool: return not empty_places(mon / PARTY_SIZE).is_empty())
	if back or not (fainted[0] as Array).is_empty():
		ask_for_places()
		return ASKS_REPLACEMENT
	return GOES_ON


func ask_for_places() -> void:
	asked_places = []
	for client: Client in clients:
		if client != null:
			var empty: Array[int] = empty_places(client.id)
			asked_places.append_array(empty)
			if not empty.is_empty():
				set_disguises(client, bench_start(client.id))


func run_switch(given: Array[Action]) -> int: ## Of one whose own move called it back; the turn then goes on.
	asked_places = []
	for act: Action in given:
		if act.kind == ACT_CHANGE:
			send_out(act.client, act.place, act.slot, true)
	welcome()
	return AGAIN if check_experience() else GOES_ON


func run_replacements(given: Array[Action]) -> int: ## Of those who fell; hazards may ask for others.
	asked_places = []
	var before: int = (fainted[0] as Array).size()
	put_in_order(given)
	for act: Action in acts:
		if act.kind == ACT_CHANGE and not act.mon.is_fainted():
			swap_for(act.mon, act.slot)
			act.done = true
	for act: Action in acts:
		if act.kind == ACT_CHANGE and not act.done and act.mon.is_fainted():
			send_out(act.client, act.place, act.slot, true)
			act.done = true
	if style == ROTATION:
		for act: Action in acts:
			if act.kind == ACT_ROTATE:
				_perform(act)
	welcome()
	check_experience()
	ask_for_places()
	if before == (fainted[0] as Array).size():
		meet_in_the_middle()
		asked_places = []
		return GOES_ON
	return OVER_NOW if is_over() else ASKS_REPLACEMENT


func _perform(act: Action) -> int: ## `ActionOrder_Proc`.
	if act.done:
		return ACT_NONE
	act.done = true
	var held: Frame = frame
	frame = Frame.new()
	if (result != ESCAPED or act.kind == ACT_ESCAPE) and not act.mon.is_fainted() and (act.kind == ACT_ROTATE or is_out(act.mon.id)):
		if act.mon.has(SKY_DROP) and (act.kind != ACT_ESCAPE or can_run()):
			act.mon.counters[PROTECT_COUNTER] = 0
		else:
			_act(act)
	frame = held
	return act.kind


func _act(act: Action) -> void:
	var mon: Gen5Battler = act.mon
	_tell_act(ON_ACTION_START, act)
	mon.set_turn_flag(TURN_BEGUN)
	match act.kind:
		ACT_ROTATE:
			rotate(act.client, act.slot)
		ACT_FIGHT:
			_meet_moves()
			obedience = obedience_of(mon)
			use_move(mon, act)
		ACT_ITEM:
			if use_bag_item(mon, act.item, act.slot, act.move_slot) and run_away(mon, true, true):
				result = ESCAPED
		ACT_CHANGE:
			swap_for(mon, act.slot)
			welcome()
		ACT_ESCAPE:
			if try_to_run(mon):
				result = ESCAPED
		ACT_SHIFT:
			shift(mon)
		ACT_SKIP:
			say_must_rest(mon)
	if act.kind in [ACT_FIGHT, ACT_ITEM]:
		mon.set_turn_flag(TURN_ACTED)
		mon.set_flag(STAYS_ACTED)
	_tell_act(ON_ACTION_END, act)


func _tell_act(moment: int, act: Action) -> void:
	var event := Gen5BattleEvent.of(act.mon.id)
	event.action = act.kind
	_tell_apart(moment, event)


func _meet_moves() -> void: ## `ServerControl_BeforeFirstFight`: Focus Punch and its like get ready.
	if _met:
		return
	_met = true
	var before: int = open()
	for act: Action in acts:
		if act.move != 0 and add_move(act.mon, act.move, act.mon.raw(SPEED)):
			var event := Gen5BattleEvent.of(act.mon.id)
			event.move = act.move
			tell(ON_BEFORE_FIGHT, event)
			remove_move(act.mon, act.move)
	close(before)


func _check_turn() -> bool: ## `ServerControl_TurnCheck`: true when experience cuts it short, for it to go on afterwards.
	if _check == CHECK_START:
		_checked = by_speed()
		_check = CHECK_WEATHER
	while _check != CHECK_DONE:
		var step: int = _check
		_check += 1
		if _check_step(step):
			return true
		if step != CHECK_PLACES and is_over():
			return false
	_tell_turn(ON_TURN_CHECK_DONE)
	for mon: Gen5Battler in _checked:
		mon.end_turn()
		mon.pledge = []
	meet_in_the_middle()
	remove_loose_hooks()
	turn = mini(turn + 1, MOST_TURNS)
	simulating = 0
	_check = CHECK_START
	return false


func _check_step(step: int) -> bool:
	match step:
		CHECK_WEATHER:
			return _check_weather()
		CHECK_BEGIN:
			return _tell_turn(ON_TURN_CHECK_BEGIN)
		CHECK_CONDITIONS:
			return _check_conditions()
		CHECK_PLACES:
			pass_side_turns()
			pass_field_turns()
		CHECK_END:
			return _tell_turn(ON_TURN_CHECK_END)
	return false


func _tell_turn(moment: int) -> bool:
	_tell_apart(moment, Gen5BattleEvent.of(NOBODY))
	if not is_over():
		for mon: Gen5Battler in _checked:
			_tell_apart(moment, Gen5BattleEvent.of(mon.id))
			check_fainted(mon)
			if is_over():
				break
	return check_experience()


func _check_conditions() -> bool:
	for condition: int in lists.of(&"turn_end"):
		if condition == 0:
			break
		for mon: Gen5Battler in _checked:
			if mon.is_fainted() or not mon.has(condition) or condition in [SLEEP, CONFUSION]: # They count as it acts.
				continue
			var was: int = mon.conditions[condition]
			var before: int = open()
			if mon.tick(condition):
				Gen5ConditionRules.ended(self, mon, condition, was)
			else:
				Gen5ConditionRules.end_turn(self, mon, condition)
			close(before)
		if is_over():
			break
	return check_experience()


func _check_weather() -> bool:
	if weather != NO_WEATHER and weather_turns != FOR_GOOD:
		weather_turns -= 1
		if weather_turns <= 0:
			say([STD, WEATHER_ENDS[weather]])
			weather = NO_WEATHER
			put("weather", {"weather": NO_WEATHER, "effect": 0})
			weather_changed(NO_WEATHER)
			return false
	var now: int = weather_now()
	var hurts: bool = false
	for mon: Gen5Battler in _checked:
		if mon.is_fainted() or mon.has_flag(STAYS_DIGGING) or mon.has_flag(STAYS_DIVING):
			continue
		hurts = _weather_strikes(mon, now) or hurts
		check_fainted(mon)
	if hurts:
		show_effect(EFFECT_WEATHER_HURT)
	return check_experience()


func _weather_strikes(mon: Gen5Battler, now: int) -> bool:
	var before: int = open()
	var event := Gen5BattleEvent.of(mon.id)
	event.weather = now
	event.damage = weather_damage(mon, now)
	tell(ON_CHECK_WEATHER_DAMAGE, event)
	var amount: int = 0 if event.fail != 0 else event.damage
	if amount > 0 and can_be_hurt(mon, amount):
		if WEATHER_HURTS.has(now):
			say([SET, WEATHER_HURTS[now], mon.id])
		show_effect(EFFECT_WEATHER_HURTS, place_of(mon.id))
		if mon.hp <= amount:
			show_effect(EFFECT_WEATHER_HURT)
		lose_hp(mon, amount)
	close(before)
	return amount != 0
