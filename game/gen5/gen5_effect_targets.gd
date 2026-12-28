class_name Gen5EffectTargets
extends RefCounted

## Whom a script of a battle's animations means by attacker, defender and those around them (`BattleViewEffectVM_GetTargetPositions`).

enum Target { ONE, SELF_OR_ALLY, ALLY, FOE, OTHERS, FOES, PARTY, SELF, EVERYONE, ANY_FOE, FIELD, FOE_SIDE, OWN_SIDE, DEPENDS } ## Of a move.
enum Who { ATTACKER = 14, ATTACKER_ALLY, DEFENDER, DEFENDER_ALLY, ALL, PLAYERS, ENEMIES } ## Over the fourteen positions.
const NONE: int = -1
const PAIRED: int = 2 ## The first position of any battle but one against one.
const LAST: int = 7
const AROUND: Array[Array] = [[4, 5, 7], [4, 5, 6], [3, 4, 5], [2, 4, 5]] ## Those next to one at an end of a row of three.
const SEEN_FROM: Dictionary[int, int] = {2: 5, 3: 4, 6: 3, 7: 2} ## For who stands there, which place of a double battle the middle of the foes is.

var _machine: Gen5EffectMachine


func _init(machine: Gen5EffectMachine) -> void:
	_machine = machine


func _exists(position: int) -> bool:
	return _machine.view.standing(position) != null


func _first_of(positions: Array, otherwise: int) -> int:
	for position: int in positions:
		if _exists(position):
			return position
	return otherwise


func one(who: int) -> int: ## `GetTargetPosition`.
	match who:
		Who.ATTACKER:
			return _machine.attacker if _machine.attacker != NONE else _first_of([2, 4, 6], 0)
		Who.ATTACKER_ALLY:
			return _machine.attacker ^ 2 if _machine.attacker > 1 else NONE
		Who.DEFENDER:
			if _machine.defender != NONE:
				return _machine.defender
			return _first_of([2, 4, 6], 0) if _machine.attacker & 1 else _first_of([3, 5, 7], 1)
		Who.DEFENDER_ALLY:
			return _machine.defender ^ 2 if _machine.defender > 1 else NONE
	return who


func several(who: int) -> Array[int]: ## `GetTargetPositions`: only those who are there.
	var out: Array[int] = []
	match who:
		Who.ALL:
			out.assign(range(LAST + 1))
		Who.PLAYERS, Who.ENEMIES:
			out.assign(range(who - Who.PLAYERS, LAST + 1, 2))
		Who.DEFENDER:
			out = _defenders(false) if _machine.defender == NONE else ([_machine.defender] as Array[int])
		Who.ATTACKER:
			out = [_machine.attacker if _machine.attacker != NONE else _first_of([0, 2, 4, 6], 0)]
		_:
			out = [one(who)]
	return out.filter(_exists)


func for_emitters() -> Array[int]: ## `GetDefenderPositions`: where what comes out of those a move is for does; also places of a double battle, as [enum Gen5EffectEmitters.At] has them.
	return _defenders(true) if _machine.defender == NONE else ([_machine.defender] as Array[int])


func _pairs() -> bool:
	return _machine.view.arena.style in [Gen5Arena.Style.DOUBLE, Gen5Arena.Style.TRIPLE]


func _defenders(for_emitter: bool) -> Array[int]:
	var from: int = _machine.attacker
	var target: int = _machine.given[Gen5EffectMachine.Has.TARGET]
	if not _pairs():
		var both: Array[int] = [from, from ^ 1]
		return both.slice(int(target not in [Target.EVERYONE, Target.FIELD])).filter(_exists)
	var at_end: bool = _machine.view.arena.style == Gen5Arena.Style.TRIPLE and from not in [4, 5]
	var out: Array[int] = []
	match target:
		Target.ONE, Target.SELF_OR_ALLY, Target.ALLY, Target.FOE, Target.OTHERS:
			out.assign(AROUND[(from & 1) + (2 if from > 3 else 0)] if at_end else range(PAIRED, LAST + 1).filter(func(position: int) -> bool: return position != from))
		Target.FOES, Target.SELF, Target.ANY_FOE, Target.DEPENDS, Target.FOE_SIDE:
			if for_emitter:
				return [_facing_middle(from, at_end)]
			out.assign(_foes(from, target == Target.FOE_SIDE))
		Target.PARTY, Target.OWN_SIDE:
			out.assign(range(3 if from & 1 else 2, LAST + 1, 2))
		_:
			out.assign(range(PAIRED, LAST + 1))
	return out.filter(func(position: int) -> bool: return _exists(position) and not (for_emitter and _machine.view.hidden(position)))


func _foes(from: int, whole_side: bool) -> Array: ## In a triple battle, those within reach unless it is about all of them.
	var triple: bool = _machine.view.arena.style == Gen5Arena.Style.TRIPLE
	var first: int = 2 if from & 1 else 3
	var last: int = LAST if whole_side or triple else 5
	if triple and not whole_side:
		first += 2 * int(from <= 3)
		last -= 2 * int(from >= 6)
	return range(first, last + 1, 2)


func _facing_middle(from: int, at_end: bool) -> int:
	if _machine.view.arena.style == Gen5Arena.Style.DOUBLE:
		return from & 1 ^ 1
	return SEEN_FROM[from] + Gen5EffectEmitters.At.PAIR - PAIRED if at_end else from ^ 1


## `GetDefenderForEmitter`: the place, and by the places of which style of battle it is meant.
func aimed_at() -> Vector2i:
	var style: int = _machine.view.arena.style
	var from: int = _machine.attacker
	if _machine.defender != NONE:
		return Vector2i(_machine.defender, style)
	if not _pairs() or not _machine.is_move:
		return Vector2i(from ^ 1, style)
	match _machine.given[Gen5EffectMachine.Has.TARGET]:
		Target.OTHERS, Target.FOES, Target.EVERYONE, Target.FIELD:
			if style == Gen5Arena.Style.DOUBLE:
				return Vector2i(from & 1 ^ 1, Gen5Arena.Style.SINGLE)
			if SEEN_FROM.has(from):
				return Vector2i(SEEN_FROM[from], Gen5Arena.Style.DOUBLE)
		Target.FOE_SIDE:
			return Vector2i(from & 1 ^ 1, Gen5Arena.Style.SINGLE)
		Target.PARTY, Target.OWN_SIDE:
			return Vector2i(from & 1, Gen5Arena.Style.SINGLE)
	return Vector2i(from ^ 1, style)
