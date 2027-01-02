class_name Gen5MoveCalls
extends Gen5BattleIds

## The moves that become another one (`hand_waza.c`): each names the move and the place it goes to.

const MOVES: int = 559

static var rules: Dictionary = {
	Move.METRONOME: {ON_GET_CALLED_MOVE: _metronome, ON_SET_MOVE_MESSAGE: _says.bind(0x78)},
	Move.NATURE_POWER: {ON_GET_CALLED_MOVE: _nature_power, ON_SET_MOVE_MESSAGE: _says.bind(0x79)},
	Move.ASSIST: {ON_GET_CALLED_MOVE: _assist}, Move.COPYCAT: {ON_GET_CALLED_MOVE: _copycat}, Move.MIRROR_MOVE: {ON_GET_CALLED_MOVE: _mirror_move},
	Move.ME_FIRST: {ON_GET_CALLED_MOVE: _me_first, ON_MOVE_POWER: _me_first_power},
	Move.SLEEP_TALK: {ON_GET_CALLED_MOVE: _sleep_talk, ON_CAN_USE_MOVE_ASLEEP: Gen5MoveWaits.sleeps_on, ON_CHECK_MOVE_FAIL_LATE: Gen5MoveWaits.only_asleep},
}


static func _becomes(b: Gen5Battle, e: Gen5BattleEvent, move: int) -> void:
	e.move = move
	e.position = b.usual_place(b.mons[e.mon], move)


static func _says(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook, text: int) -> void:
	if e.mon == mon:
		e.text = [b.STD, text, e.move]
		e.claim(&"flag")


static func _metronome(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		var able: Array = range(1, MOVES + 1).filter(func(move: int) -> bool: return not b.lists.has(&"metronome", move))
		_becomes(b, e, able[b.roll(able.size())])


static func _nature_power(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon == mon:
		_becomes(b, e, _move_of(b.terrain))


static func _move_of(terrain: int) -> int:
	match terrain:
		1, 2, 3, 8, 15, 17:
			return Move.EARTHQUAKE
		10, 19:
			return Move.ROCK_SLIDE
		0, 5:
			return Move.SEED_BOMB
		6, 11, 12:
			return Move.HYDRO_PUMP
		9:
			return Move.MUD_BOMB
		7:
			return Move.BLIZZARD
		13:
			return Move.ICE_BEAM
	return Move.TRI_ATTACK


static func _any_of(b: Gen5Battle, e: Gen5BattleEvent, moves: Array[int]) -> void:
	if moves.is_empty():
		e.claim(&"fail")
	else:
		_becomes(b, e, moves[b.roll(moves.size())])


static func _assist(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var moves: Array[int] = []
	for other: Gen5Battler in b.clients[mon / PARTY_SIZE].party:
		if other.id == mon:
			continue
		for slot: Gen5Battler.Slot in other.slots.slice(0, other.move_count):
			if not b.lists.has(&"uncallable", slot.id) and not b.lists.has(&"assist", slot.id):
				moves.append(slot.id)
	_any_of(b, e, moves)


static func _sleep_talk(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon or not b.mons[mon].has(SLEEP):
		return
	var moves: Array[int] = []
	for slot: Gen5Battler.Slot in b.mons[mon].slots.slice(0, b.mons[mon].move_count):
		if not b.lists.has(&"uncallable", slot.id) and not b.lists.has(&"sleep_talk", slot.id) and not b.has_move_flag(slot.id, CHARGE):
			moves.append(slot.id)
	_any_of(b, e, moves)


static func _copycat(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	if b.last_move == 0 or b.lists.has(&"uncallable", b.last_move) or b.lists.has(&"copycat", b.last_move):
		e.claim(&"fail")
	else:
		_becomes(b, e, b.last_move)


static func _mirror_move(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var place: int = Gen5MovePlaces.facing(b, mon, e.original_position)
	var target: Gen5Battler = b.holder(place)
	if target == null or target.is_fainted():
		e.claim(&"fail")
		return
	if target.last_move == 0 or not b.has_move_flag(target.last_move, MIRRORABLE):
		e.claim(&"fail")
	else:
		e.move = target.last_move
		e.position = place


static func _me_first(b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.mon != mon:
		return
	var place: int = Gen5MovePlaces.facing(b, mon, e.original_position)
	var target: Gen5Battler = b.holder(place)
	var move: int = 0
	if target != null and not target.is_fainted() and not b.is_in_sky_drop(target):
		move = Gen5MoveWaits.planned(b, target.id)
	if move == 0 or b.lists.has(&"me_first", move):
		e.claim(&"fail")
	else:
		e.move = move
		e.position = place


static func _me_first_power(_b: Gen5Battle, e: Gen5BattleEvent, mon: int, _hook: Gen5BattleHook) -> void:
	if e.attacker == mon:
		e.scale(X1_5)
