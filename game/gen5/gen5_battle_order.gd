class_name Gen5BattleOrder
extends Gen5BattleGear

## Whom a move is aimed at (`server_flow_sub.c`), and in which order the Pokémon act in a turn: by kind of
## action, then priority, then speed, with those a rule brings forward or sends last.

enum { ACT_NONE, ACT_FIGHT, ACT_ITEM, ACT_CHANGE, ACT_ESCAPE, ACT_SHIFT, ACT_ROTATE, ACT_SKIP } ## What a client can order.
enum { GOES_ON, ASKS_SWITCH, ASKS_REPLACEMENT, AGAIN, OVER_NOW, ESCAPED, CAUGHT } ## What a turn, or a part of it, leads to.

const RANKS: Dictionary = {ACT_ESCAPE: 4, ACT_CHANGE: 3, ACT_ITEM: 2, ACT_ROTATE: 1, ACT_NONE: 4}
const PRIORITY_BASE: int = 7
const MOST_ACTS: int = 6


class Action:
	var kind: int = ACT_NONE
	var client: int = 0
	var mon: Gen5Battler
	var move: int = 0
	var place: int = NOWHERE ## It aims at, or for [constant ACT_CHANGE] the slot that leaves.
	var slot: int = 0 ## In the party, of who comes in or takes the item; for [constant ACT_ROTATE] 2 or 3.
	var item: int = 0
	var move_slot: int = 0 ## For an item that restores a move.
	var rank: int = 0
	var priority: int = 0
	var special: int = 1
	var speed: int = 0
	var done: bool = false
	var cuts_in: bool = false

	func is_before(other: Action) -> int: ## 1 when it acts first, -1 when the other does, 0 for neither.
		for pair: Array in [[rank, other.rank], [priority, other.priority], [special, other.special], [speed, other.speed]]:
			if pair[0] != pair[1]:
				return 1 if pair[0] > pair[1] else -1
		return 0


var acts: Array[Action] = []
var result: int = GOES_ON


static func fight(mon: Gen5Battler, number: int, place: int) -> Action:
	var out := Action.new()
	out.kind = ACT_FIGHT
	out.mon = mon
	out.client = mon.id / PARTY_SIZE
	out.move = number
	out.place = place
	return out


func put_in_order(given: Array[Action]) -> void: ## `ActionOrder_Build`.
	acts = given.slice(0, MOST_ACTS)
	for act: Action in acts:
		act.rank = 0 if act.kind == ACT_ESCAPE and is_wild_foe(act.mon.id) else int(RANKS.get(act.kind, 0))
		act.done = false
		if act.kind == ACT_NONE:
			continue
		_rate(act)
		if act.kind in [ACT_SHIFT, ACT_SKIP]:
			act.priority = PRIORITY_BASE
	acts = _sorted(acts)
	if acts.any(func(act: Action) -> bool: return act.kind == ACT_ROTATE):
		return
	acts.map(_rate_special)
	acts = _sorted(acts)


func _rate(act: Action) -> void:
	var before: int = open()
	if act.kind == ACT_FIGHT:
		act.priority = priority_of(act.mon, act.move)
	act.speed = speed_of(act.mon, true)
	close(before)


func _rate_special(act: Action) -> void:
	if act.kind in [ACT_FIGHT, ACT_SHIFT]:
		var event := Gen5BattleEvent.of(act.mon.id)
		_tell_apart(ON_CHECK_SPECIAL_PRIORITY, event)
		act.special = event.special_priority


func order_again(from: int) -> void: ## Once the rotations are done (`ActionOrder_RecalcAndSort`).
	var left: Array[Action] = acts.slice(from)
	for act: Action in left:
		_rate(act)
		_rate_special(act)
	left = _sorted(left)
	acts = acts.slice(0, from)
	acts.append_array(left)


func _sorted(given: Array[Action]) -> Array[Action]: ## As the game goes about it, for the same draws.
	for index: int in given.size():
		for other: int in range(index + 1, given.size()):
			var first: int = given[index].is_before(given[other])
			if first < 0 or first == 0 and random.below(2) != 0:
				var held: Action = given[index]
				given[index] = given[other]
				given[other] = held
	return given


func priority_of(mon: Gen5Battler, number: int) -> int:
	var event := Gen5BattleEvent.by(mon.id, NOBODY, number)
	event.priority = move(number).priority + PRIORITY_BASE
	return ask(ON_GET_MOVE_PRIORITY, event, &"priority")


func act_of_mon(mon: int) -> Action:
	for act: Action in acts:
		if act.mon.id == mon:
			return act
	return null


func pending(mon: int) -> Action: ## What it does this turn, a rotation aside.
	for act: Action in acts:
		if act.mon.id == mon and act.kind != ACT_ROTATE:
			return act
	return null


func is_last(mon: int) -> bool: ## Everyone else has acted.
	return acts.all(func(act: Action) -> bool: return act.done or act.mon.id == mon)


func _bring_forward(act: Action, from: int = 0) -> int: ## Where it now stands, -1 for no move.
	var at: int = acts.find(act, from)
	for index: int in range(from, acts.size()):
		if not acts[index].done:
			if at <= index:
				return -1
			acts.remove_at(at)
			acts.insert(index, act)
			return index
	return -1


func act_next(mon: int, text: Array = []) -> bool:
	var act: Action = act_of_mon(mon)
	if act == null or act.done or _bring_forward(act) < 0:
		return done(false)
	say(text)
	return done(true)


func act_next_with(number: int) -> bool: ## Everyone who is to use the move (Round).
	var from: int = 0
	var act: Action = fighting_with(number)
	while act != null:
		var at: int = _bring_forward(act, from)
		if at < 0:
			break
		from = at + 1
		act = fighting_with(number, from)
	return done(from != 0)


func act_last(mon: int, text: Array = []) -> bool:
	var act: Action = act_of_mon(mon)
	if act == null or act.done:
		return done(false)
	acts.erase(act)
	acts.append(act)
	say(text)
	return done(true)


func fighting_with(number: int, from: int = 0) -> Action: ## Who is still to use a move.
	for act: Action in acts.slice(from):
		if not act.done and act.kind == ACT_FIGHT and act.move == number:
			return act
	return null


func _give_up_turn(mon: int) -> void:
	var act: Action = act_of_mon(mon)
	if act != null:
		act.done = true


func usual_place(mon: Gen5Battler, number: int) -> int: ## `DecideMoveTargetAuto`: where a move goes when nobody aims it.
	var place: int = place_held(mon.id)
	var target: int = move(number).target
	if number == Move.CURSE:
		target = TO_SELECTED if mon.is_type(Type.GHOST) else TO_USER
	var far: bool = style == TRIPLE and has_move_flag(number, DISTANT)
	var kind: int = SELF
	match target:
		TO_USER:
			return place
		TO_SELECTED, TO_FOE, TO_RANDOM_FOE:
			kind = ALL_FOES if far else NEAR_FOES
		TO_USER_OR_ALLY:
			kind = NEAR_SIDE
		TO_ALLY:
			if style == SINGLE:
				return NOWHERE
			kind = ALL_SIDE if far else NEAR_ALLIES
		TO_ALL_ADJACENT, TO_ADJACENT_FOES:
			return facing(place) if style == SINGLE else NOWHERE
		_:
			return NOWHERE
	if style == SINGLE:
		return expand(kind, place)[0]
	var able: Array[int] = standing(kind, place)
	if not able.is_empty():
		return place_held(able[random.below(able.size())])
	var around: Array[int] = expand(kind, place)
	return NOWHERE if around.is_empty() else around[random.below(around.size())]


func foreseen_place(mon: Gen5Battler, number: int) -> int: ## The same for one who only gives an order: the battle's dice stay as they were.
	var before: int = random.value
	var out: int = usual_place(mon, number)
	random.value = before
	return out


func is_beyond(mon: Gen5Battler, target: Gen5Battler, number: int) -> bool: ## Too far away, in a triple battle.
	if style != TRIPLE or number != 0 and has_move_flag(number, DISTANT):
		return false
	return place_held(target.id) not in expand(NEAR_ALL, place_held(mon.id))


func aim(mon: Gen5Battler, place: int, act: Act, into: MonSet) -> void: ## `CollectMoveTargets`.
	into.clear()
	frame.target_place = NOWHERE
	var drawn: Gen5Battler = null if act.reflected else _drawn_to(mon, act)
	var whom: Array = _aimed_alone(mon, act, drawn) if style in [SINGLE, ROTATION] else _aimed_among(mon, place, act, drawn)
	for target: Gen5Battler in whom:
		if target != null:
			into.add(target)
	if whom.size() == 1 and not into.mons.is_empty():
		frame.target_place = place_of(into.mons[0].id)
		_aim_past_fainted(mon, place, act, into)


func _drawn_to(mon: Gen5Battler, act: Act) -> Gen5Battler:
	var event := Gen5BattleEvent.by(mon.id, NOBODY, act.move)
	event.type = act.type
	tell(ON_DECIDE_MOVE_TARGET, event)
	return mons[event.defender] if event.defender != NOBODY else null


func _aimed_alone(mon: Gen5Battler, act: Act, drawn: Gen5Battler) -> Array:
	var foe: Gen5Battler = holder(facing(place_held(mon.id)))
	match act.target:
		TO_SELECTED, TO_FOE, TO_ALL_ADJACENT, TO_ADJACENT_FOES, TO_RANDOM_FOE:
			return [foe if drawn == null else drawn]
		TO_USER_OR_ALLY, TO_USER:
			return [mon if drawn == null else drawn]
		TO_ALL:
			return [mon, foe]
		TO_DEPENDS:
			return [] if drawn == null else [drawn]
	return []


func _aimed_among(mon: Gen5Battler, place: int, act: Act, drawn: Gen5Battler) -> Array:
	var own: int = place_held(mon.id)
	var foes: Array = expand(NEAR_FOES, own).map(holder)
	if style == TRIPLE and not is_centre(own): # The one right across comes first.
		foes.reverse()
	var allies: Array = expand(NEAR_ALLIES, own).map(holder)
	if act.move == Move.CURSE:
		place = _curse_place(mon, act, own, place)
	match act.target:
		TO_SELECTED, TO_FOE:
			return [_baited(mon, act, holder(place) if place != NOWHERE else null)]
		TO_RANDOM_FOE:
			return [_baited(mon, act, foes[random.below(foes.size())])]
		TO_ADJACENT_FOES:
			return foes
		TO_ALL_ADJACENT:
			return allies + foes if style == DOUBLES else foes + allies
		TO_ALL:
			return [mon] + _side_of(own) + expand(ALL_FOES, own).map(holder)
		TO_USER:
			return [mon if drawn == null else drawn]
		TO_USER_OR_ALLY:
			return [holder(place) if place != NOWHERE else mon]
		TO_ALLY:
			return [allies[0] if style == DOUBLES else holder(place) if place != NOWHERE else null]
		TO_DEPENDS:
			return [] if drawn == null else [_baited(mon, act, drawn)]
	return []


func _side_of(place: int) -> Array:
	return expand(ALL_SIDE, place).filter(func(at: int) -> bool: return at != place).map(holder)


func _curse_place(mon: Gen5Battler, act: Act, own: int, place: int) -> int:
	if act.target == TO_USER:
		return own
	return usual_place(mon, Move.CURSE) if place in [own, NOWHERE] else place


func _baited(mon: Gen5Battler, act: Act, target: Gen5Battler) -> Gen5Battler: ## Somebody may draw it to themselves.
	if target == null:
		return null
	var event := Gen5BattleEvent.by(mon.id, target.id, act.move)
	event.type = act.type
	_tell_apart(ON_BAIT_MOVE_TARGET, event)
	return mons[event.defender]


func _aim_past_fainted(mon: Gen5Battler, place: int, act: Act, into: MonSet) -> void: ## `RetargetFromFaintedFoe`.
	var fallen: Gen5Battler = into.mons[0]
	if FRONT[style] < 2 or not fallen.is_fainted() or are_allies(mon.id, fallen.id):
		return
	into.mons.clear()
	var able: Array[int] = standing(ALL_FOES if has_move_flag(act.move, DISTANT) else NEAR_FOES, place_held(mon.id))
	if able.is_empty():
		return
	var chosen: int = 0
	if able.size() == 2:
		var gaps: Array = able.map(func(foe: int) -> int: return absi(place_held(foe) - place))
		if gaps[0] == gaps[1]:
			gaps = able.map(func(foe: int) -> int: return mons[foe].hp)
		chosen = random.below(2) if gaps[0] == gaps[1] else int(gaps[1] < gaps[0])
	into.add(mons[able[chosen]])
