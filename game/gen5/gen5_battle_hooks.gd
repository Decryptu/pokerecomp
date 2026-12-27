class_name Gen5BattleHooks
extends Gen5BattleState

## Tells the rules at work in a battle what happens, highest first, so that they answer it
## (`battle_event.c`). What a rule changes shows in the event, or it gives the battle an order.

const MOVE_HOOKS: int = 9 ## At most, of one Pokémon.
const KEPT: int = 6 ## The place of [member Gen5BattleHook.work] that says a move's or an item's rule outlives it.

var hooks: Array[Gen5BattleHook] = [] ## Never changed in place: a new one takes over, so that a call goes on with the one it began with.

var _listened: Dictionary = {} ## How many of them answer each moment.
var _silencers: Array[Gen5BattleHook] = []
var _fresh: Array[Gen5BattleHook] = []
var _depth: int = 0


## Puts a rule to work, after those of the same level.
func add_hook(factor: int, id: int, mon: int, answers: Dictionary, priority: int, sub_priority: int = 0) -> Gen5BattleHook:
	var hook := Gen5BattleHook.new()
	hook.factor = factor
	hook.id = id
	hook.mon = mon
	hook.owner = mon if factor in [OF_MOVE, OF_ABILITY, OF_ITEM] else NOBODY
	hook.level = 7 - priority << 24 | sub_priority
	hook.answers = answers
	hook.depth = _depth
	if _depth != 0:
		_fresh.append(hook)
	var at: int = hooks.size()
	while at > 0 and hooks[at - 1].level < hook.level:
		at -= 1
	hooks = hooks.duplicate()
	hooks.insert(at, hook)
	for moment: int in answers:
		_listened[moment] = int(_listened.get(moment, 0)) + 1
	return hook


func remove_hook(hook: Gen5BattleHook) -> void: ## One that is answering leaves once it has.
	if hook == null or not hook.active:
		return
	if hook.running:
		hook.leaving = true
		return
	hook.active = false
	hooks = hooks.duplicate()
	hooks.erase(hook)
	_silencers.erase(hook)
	for moment: int in hook.answers:
		_listened[moment] -= 1


func remove_loose_hooks() -> void: ## Those that outlived who brought them.
	for hook: Gen5BattleHook in hooks.filter(func(each: Gen5BattleHook) -> bool: return each.factor == OF_NOTHING):
		remove_hook(hook)


func silence_with(hook: Gen5BattleHook, silences: Callable) -> void: ## [param silences] says for which other hook and moment.
	hook.silences = silences
	if hook not in _silencers:
		_silencers.append(hook)


func stop_silencing(hook: Gen5BattleHook) -> void:
	hook.silences = Callable()
	_silencers.erase(hook)


func tell(moment: int, event: Gen5BattleEvent, factor: int = OF_ALL, by_force: bool = false) -> void:
	if int(_listened.get(moment, 0)) == 0:
		return
	_depth += 1
	for hook: Gen5BattleHook in hooks:
		if (hook.running and not hook.again) or hook.paused or hook.sleeping or not hook.active or not hook.answers.has(moment):
			continue
		if factor != OF_ALL and hook.factor != factor or hook.depth != 0 and hook.depth >= _depth or moment == ON_USE_TEMP_ITEM and not hook.temporary:
			continue
		if by_force or not is_silenced(hook, moment):
			_answer(hook, moment, event)
	_depth -= 1
	if _depth == 0:
		for hook: Gen5BattleHook in _fresh:
			hook.depth = 0
		_fresh.clear()


func _answer(hook: Gen5BattleHook, moment: int, event: Gen5BattleEvent) -> void:
	hook.running = true
	(hook.answers[moment] as Callable).call(self, event, hook.mon, hook)
	if hook.again:
		hook.again = false
	else:
		hook.running = false
	if hook.leaving:
		hook.running = false
		remove_hook(hook)


func is_silenced(hook: Gen5BattleHook, moment: int) -> bool:
	var mon: Gen5Battler = mons[hook.owner] if hook.owner != NOBODY else null
	if hook.factor == OF_ABILITY and mon.has(GASTRO_ACID):
		return true
	if hook.factor == OF_ITEM and (has_field(MAGIC_ROOM) or mon.has(EMBARGO) or mon.has_turn_flag(TURN_NO_ITEM)):
		return true
	for other: Gen5BattleHook in _silencers:
		if other.sleeping or other.factor == OF_ABILITY and mons[other.owner].has(GASTRO_ACID):
			continue
		if other.silences.call(self, other, hook, moment):
			return true
	return false


func hooks_of(factor: int, mon: int) -> Array[Gen5BattleHook]:
	return hooks.filter(func(hook: Gen5BattleHook) -> bool: return hook.factor == factor and hook.mon == mon and not hook.leaving)


func hook_of(factor: int, mon: int, id: int = -1) -> Gen5BattleHook:
	for hook: Gen5BattleHook in hooks:
		if hook.factor == factor and hook.mon == mon and not hook.leaving and id in [-1, hook.id]:
			return hook
	return null


func put_to_sleep(mon: int, factor: int, asleep: bool) -> bool: ## For one that a rotation sets aside; whether it had any.
	var own: Array[Gen5BattleHook] = hooks.filter(func(hook: Gen5BattleHook) -> bool: return hook.owner == mon and hook.factor == factor)
	for hook: Gen5BattleHook in own:
		hook.sleeping = asleep
	return not own.is_empty()


func end_pauses() -> void:
	for hook: Gen5BattleHook in hooks:
		hook.paused = false


func pause_moves(mon: int, paused: bool) -> void:
	for hook: Gen5BattleHook in hooks:
		if hook.factor == OF_MOVE and hook.owner == mon and (not paused or hook.work[KEPT] != 0):
			hook.paused = paused


func add_ability(mon: Gen5Battler) -> void:
	var rules: Array = Gen5AbilityRules.of(mon.ability)
	if not rules.is_empty():
		add_hook(OF_ABILITY, mon.ability, mon.id, rules[0], rules[1], mon.raw(SPEED))


func remove_ability(mon: Gen5Battler) -> void:
	for hook: Gen5BattleHook in hooks_of(OF_ABILITY, mon.id):
		remove_hook(hook)


func wake_ability(mon: Gen5Battler) -> void:
	if not put_to_sleep(mon.id, OF_ABILITY, false):
		add_ability(mon)


func add_item(mon: Gen5Battler, number: int = mon.item, for_now: bool = false) -> Gen5BattleHook:
	var answers: Dictionary = Gen5ItemRules.of(number)
	if answers.is_empty():
		return null
	var hook: Gen5BattleHook = add_hook(OF_ITEM, number, mon.id, answers, 6, mon.raw(SPEED))
	hook.temporary = for_now
	hook.work[KEPT] = int(for_now)
	return hook


func remove_item(mon: Gen5Battler) -> void:
	for hook: Gen5BattleHook in hooks_of(OF_ITEM, mon.id):
		if hook.work[KEPT] == 0:
			remove_hook(hook)


func wake_item(mon: Gen5Battler) -> void:
	if not put_to_sleep(mon.id, OF_ITEM, false):
		add_item(mon)


func add_move(mon: Gen5Battler, number: int, sub_priority: int) -> bool:
	var answers: Dictionary = Gen5MoveRules.of(number)
	if answers.is_empty() or hook_of(OF_MOVE, mon.id, number) != null or hooks_of(OF_MOVE, mon.id).size() >= MOVE_HOOKS:
		return false
	add_hook(OF_MOVE, number, mon.id, answers, 0, sub_priority)
	return true


func remove_move(mon: Gen5Battler, number: int, by_force: bool = false) -> void:
	for hook: Gen5BattleHook in hooks_of(OF_MOVE, mon.id):
		if hook.id == number and (by_force or hook.work[KEPT] == 0):
			remove_hook(hook)


func remove_moves(mon: Gen5Battler) -> void:
	for hook: Gen5BattleHook in hooks_of(OF_MOVE, mon.id):
		remove_hook(hook)
