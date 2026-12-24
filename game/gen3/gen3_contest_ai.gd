class_name Gen3ContestAi
extends Gen3ContestEffects # contest_ai.c: how the three others pick a move, by the cartridge's own scripts. Only the commands those reach are here.

const SCORE: int = 0x00
const RANDOM: int = 0x7D
const GOTO: int = 0x7F
const CALL: int = 0x80
const END: int = 0x81
const TESTS: Dictionary = { # What a command reads, how it compares it, the bytes naming a turn and the bytes compared with; all then hold where to go.
	0x04: [&"_round", "=", 0, 1], 0x05: [&"_round", "!", 0, 1], 0x07: [&"_crowd", "<", 0, 1], 0x09: [&"_crowd", "=", 0, 1], 0x0A: [&"_crowd", "!", 0, 1],
	0x0D: [&"_turn", ">", 0, 1], 0x0E: [&"_turn", "=", 0, 1], 0x0F: [&"_turn", "!", 0, 1], 0x11: [&"_form", "<", 0, 1], 0x13: [&"_form", "=", 0, 1],
	0x20: [&"_contest", "=", 0, 1], 0x23: [&"_thrill", "<", 0, 1], 0x25: [&"_thrill", "=", 0, 1], 0x28: [&"_effect", "=", 0, 1], 0x29: [&"_effect", "!", 0, 1],
	0x2B: [&"_kind", "=", 0, 1], 0x3D: [&"_uses", ">", 0, 1], 0x3E: [&"_uses", "=", 0, 1], 0x3F: [&"_uses", "!", 0, 1],
	0x42: [&"_starts", "-", 0, 0], 0x45: [&"_ends", "-", 0, 0], 0x47: [&"_would_end", "+", 0, 0], 0x4C: [&"_form_at", "=", 1, 1], 0x51: [&"_started_at", "=", 1, 1],
	0x54: [&"_plays_at", "+", 1, 0], 0x55: [&"_plays_at", "-", 1, 0], 0x58: [&"_combined_at", "-", 1, 0], 0x83: [&"_thrills", "+", 0, 0], 0x87: [&"_knows", "-", 0, 2],
}
const ALWAYS: int = 0x100
const ODDS: Dictionary = {51: ALWAYS, 60: ALWAYS, 125: 1, 127: ALWAYS} # `if_random_less_than` takes its operand for an index past `eContestAI.vars`: what Emerald's heap holds there. Ruby's memory is empty.
const ODDS_MOVE: int = 80 # Emerald's falls on the first seat's second appeal.
const SCRIPTS: int = 32
const NEUTRAL: int = 100
const STEPS: int = 5000

var engine: StringName = &"emerald"

var _script: PackedByteArray
var _script_base: int = 0
var _thinker: Gen3Contestant
var _slot: int = 0
var _pc: int = 0
var _stack: Array[int] = []
var _scores: Array[int] = [0, 0, 0, 0]


func pick(who: Gen3Contestant) -> int: # `ContestAI_GetActionToUse`: a slot.
	_thinker = who
	_scores = [NEUTRAL, NEUTRAL, NEUTRAL, NEUTRAL]
	for index: int in SCRIPTS:
		if who.scripts >> index & 1 != 0:
			for slot: int in 4:
				_slot = slot
				if who.moves[slot] == 0:
					_scores[slot] = 0
				else:
					_run(_long(index * 4))
	var best: int = _scores.max()
	while true:
		var slot: int = random.next() % 4
		if _scores[slot] == best:
			return slot
	return 0


func scores() -> Array[int]:
	return _scores


func _run(at: int) -> void:
	_pc = at
	_stack.clear()
	for _step: int in STEPS:
		if not _command():
			return


func _command() -> bool: # Whether the script goes on.
	var code: int = _byte()
	match code:
		SCORE:
			_scores[_slot] = clampi(_scores[_slot] + _signed(_byte()), 0, 255)
		GOTO:
			_pc = _long(_pc)
		CALL:
			_stack.append(_pc + 4)
			_pc = _long(_pc)
		END:
			if _stack.is_empty():
				return false
			_pc = _stack.pop_back()
		RANDOM:
			_branch(_chance(_byte()) > random.next() & 0xFF)
		_:
			_test(TESTS[code])
	return true


func _test(row: Array) -> void:
	var fact: int = call(row[0], _at(_byte())) if row[2] == 1 else (call(row[0], _word()) if row[3] == 2 else call(row[0]))
	var against: int = _byte() if row[3] == 1 else 0
	match String(row[1]):
		"<": _branch(fact < _signed(against))
		">": _branch(fact > _signed(against))
		"=": _branch(fact == _signed(against))
		"!": _branch(fact != _signed(against))
		"+": _branch(fact != 0)
		"-": _branch(fact == 0)


func _branch(taken: bool) -> void:
	_pc = _long(_pc) if taken else _pc + 4


func _chance(operand: int) -> int:
	if engine != &"emerald":
		return 0
	if operand == ODDS_MOVE:
		return seats[0].used[1] if seats[0].used.size() > 1 else 0
	return ODDS.get(operand, 0)


func _byte() -> int:
	_pc += 1
	return _script[_pc - 1]


func _word() -> int:
	_pc += 2
	return _script.decode_u16(_pc - 2)


func _long(at: int) -> int: # A pointer, as a place in the run.
	return Gen3Layout.rom_offset(_script.decode_u32(at)) - _script_base


static func _signed(value: int) -> int:
	return value - 0x100 if value >= 0x80 else value


func _considered() -> int:
	return _thinker.moves[_slot]


func _round() -> int:
	return appeal_number


func _crowd() -> int:
	return applause


func _turn() -> int:
	return _thinker.turn


func _form() -> int:
	return _form_at(_thinker)


func _contest() -> int:
	return category


func _thrill() -> int:
	return excitement_of(_considered())


func _effect() -> int:
	return effect_of(_considered())


func _kind() -> int:
	return kind_of(_considered())


func _uses() -> int:
	return _thinker.repeats + 1 if _considered() == _thinker.last_move else 0


func _starts() -> int:
	return int(_thinker.moves.any(func(move: int) -> bool: return move != 0 and combo(_considered(), move)))


func _ends() -> int:
	return int(_thinker.moves.any(func(move: int) -> bool: return move != 0 and combo(move, _considered())))


func _would_end() -> int:
	return int(_thinker.last_move != 0 and combo(_thinker.last_move, _considered()))


func _thrills() -> int:
	return int(_thinker.moves.any(func(move: int) -> bool: return move != 0 and excitement_of(move) == 1))


func _knows(move: int) -> int: # The scripts mean an effect; the cartridge compares moves.
	return int(_thinker.moves.has(move))


func _form_at(who: Gen3Contestant) -> int:
	return who.condition / 10


func _started_at(who: Gen3Contestant) -> int:
	return int(who.combines() and starter_of(who.last_move) != 0)


func _plays_at(who: Gen3Contestant) -> int:
	return int(not who.out())


func _combined_at(who: Gen3Contestant) -> int:
	return int(who.combo_ever)
