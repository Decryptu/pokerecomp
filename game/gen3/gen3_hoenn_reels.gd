class_name Gen3HoennReels
extends RefCounted # slot_machine.c on Ruby, Sapphire and Emerald, without its screen: the draws, where the reels stop, and what their lines pay.

const REELS: int = 3
const LENGTH: int = 21
const SYMBOL_HEIGHT: int = 24
const HEIGHT: int = LENGTH * SYMBOL_HEIGHT
const MAX_TURNS: int = 4 # How many symbols a stopped reel may still pass to keep to the bias.
const SPEED: int = 8
const HALF_SPEED: int = 4
const QUARTER_SPEED: int = 2
const SHOCKS: Array[int] = [2, 4, 4, 4, 8] # `sReelStopShocks`, by the symbols passed.
const CHERRY_BIAS: int = 2
const REEL_TIME_BIAS: int = 0x20
const MIXED_BIAS: int = 0x40
const STRAIGHT_BIAS: int = 0x80
const SEVENS: int = MIXED_BIAS | STRAIGHT_BIAS # The biases that last until they are met.
const MACHINES: int = 6
const FULL_POWER: int = 16
const MAX_SPINS: int = 5
const LUCK: int = 10
const LOSSES: Array[int] = [150, 200, 250, 300]
const LINES: Array = [[2, 2, 2, 1], [1, 1, 1, 2], [3, 3, 3, 2], [1, 2, 3, 3], [3, 2, 1, 3]] # Each `MATCH_*` line's row by reel, then the bet that plays it.
const MATCHES: Array[int] = [Match.RED, Match.BLUE, Match.AZURILL, Match.LOTAD, Match.CHERRY, Match.POWER, Match.REPLAY] # `sSymbolToMatch`.
const OTHER_SEVEN: Dictionary = {Symbol.RED: Symbol.BLUE, Symbol.BLUE: Symbol.RED}
const BIASED: Array[StringName] = [&"_biased_first", &"_biased_second", &"_biased_third"]
const PLAIN: Array[StringName] = [&"_plain_first", &"_plain_second", &"_plain_third"]
const MOTIONS: Array[StringName] = [&"_rest", &"_spin", &"_decide", &"_settle", &"_shake"]

enum Symbol { RED, BLUE, AZURILL, LOTAD, CHERRY, POWER, REPLAY }
enum Match { CHERRY, SIDE_CHERRY, REPLAY, LOTAD, AZURILL, POWER, MIXED, RED, BLUE, NONE }
enum Motion { REST, SPIN, DECIDE, SETTLE, SHAKE }

var random: Gen3Random
var machine: int
var lucky: bool
var bias: int = 0
var bet: int = 0
var payout: int = 0
var matches: int = 0 # Bits of [enum Match].
var lines: int = 0 # Bits of [constant LINES], for those that flash.
var power: int = 0
var spins_left: int = 0 # Of Reel Time.
var spins_used: int = 0
var losses: int = 0 # `netCoinLoss`.
var speed: int = SPEED
var offsets: Array[int] = [0, 0, 0]
var shocks: Array[int] = [0, 0, 0]
var _motions: Array[int] = [0, 0, 0]
var _turns: Array[int] = [0, 0, 0]
var _rows: Array[int] = [0, 0, 0] # `winnerRows`.
var _shakes: Array[int] = [0, 0, 0]
var _timers: Array[int] = [0, 0, 0]
var _symbol: int = 0 # `biasSymbol`: which of the sought symbols the first reel took.
var _faithful: bool = false # `didNotFailBias`.
var _assets: Gen3Assets


func _init(assets: Gen3Assets, machine_id: int, stream: Gen3Random) -> void: # `InitSlotMachine`.
	_assets = assets
	random = stream
	machine = clampi(machine_id, 0, MACHINES - 1)
	lucky = random.next() & 1 != 0
	for reel: int in REELS:
		offsets[reel] = posmod(-_word("starts", reel * 2 + int(lucky)) * SYMBOL_HEIGHT, HEIGHT)


func _word(name: String, index: int) -> int:
	return _assets.bytes(name).decode_u16(index * 2)


func _roll(name: String, index: int) -> bool:
	return random.next() & 0xFF < _assets.bytes(name)[index]


func symbol_at(reel: int, row: int) -> int: # `GetSymbolAtRest`.
	return _assets.bytes("strips")[reel * LENGTH + posmod(row - offsets[reel] / SYMBOL_HEIGHT, LENGTH)]


func _seen(reel: int, row: int) -> int: # `GetSymbol`: a symbol on its way counts for where it is headed.
	return symbol_at(reel, row if offsets[reel] % SYMBOL_HEIGHT == 0 else row - 1)


func ready() -> void: # `SlotTask_ReadyNewSpin`.
	payout = 0
	bet = 0
	bias &= SEVENS


func start() -> void: # `SlotTask_StartSpin`.
	_draw_bias()
	_motions.fill(Motion.SPIN)
	speed = reel_time_speed() if spins_left > 0 else SPEED


func _draw_bias() -> void: # `DrawMachineBias`.
	if spins_left > 0 or bias & SEVENS != 0:
		return
	if _roll("special_odds", machine * 3 + bet - 1):
		for index: int in 3:
			if _roll("special_chances", index * MACHINES + machine):
				bias |= _word("special_biases", index)
				if index != 1:
					return
				break
	for index: int in 5:
		var chance: int = _assets.bytes("chances")[index * MACHINES + machine]
		if lucky:
			chance += int({0: LUCK, 4: -LUCK}.get(index, 0))
		if random.next() & 0xFF < chance:
			bias |= _word("biases", index)
			return


func hold_bias() -> void: # `ResetBiasFailure`.
	_faithful = bias != 0


func draw_spins() -> int: # `GetReelTimeDraw`: how often the reels will turn in Reel Time.
	var name: String = "lucky_spins" if lucky else "spins"
	if _roll(name, power):
		return 0
	for count: int in range(MAX_SPINS, 0, -1):
		if _roll(name, count * (FULL_POWER + 1) + power):
			return count
	return 0


func explodes(count: int) -> bool: # `ShouldReelTimeMachineExplode`.
	return random.next() & 0xFF < _word("explode", count)


func reel_time_speed() -> int:
	var row: int = LOSSES.filter(func(lost: int) -> bool: return losses >= lost).size()
	if random.next() % 100 < _word("speeds", row * 2):
		return HALF_SPEED
	var chance: int = _word("speeds", row * 2 + 1) + _word("quarter_boost", spins_used)
	return QUARTER_SPEED if random.next() % 100 < chance else SPEED


func stop(reel: int) -> void:
	_motions[reel] = Motion.DECIDE


func moving(reel: int) -> bool:
	return _motions[reel] != Motion.REST


func step() -> void: # `Task_Reel`.
	for reel: int in REELS:
		call(MOTIONS[_motions[reel]], reel)


func _rest(_reel: int) -> void:
	pass


func _advance(reel: int, by: int) -> void:
	offsets[reel] = (offsets[reel] + by) % HEIGHT


func _spin(reel: int) -> void:
	_advance(reel, speed)


func _decide(reel: int) -> void: # `ReelTask_DecideStop`; in Reel Time a reel stops where it is asked to.
	_rows[reel] = 0
	_turns[reel] = 0
	if spins_left == 0 and (bias == 0 or not _faithful or not call(BIASED[reel])):
		_faithful = false
		call(PLAIN[reel])
	_shakes[reel] = SHOCKS[mini(_turns[reel], SHOCKS.size() - 1)]
	_motions[reel] = Motion.SETTLE
	_settle(reel)


func _settle(reel: int) -> void: # `ReelTask_MoveToStop`.
	var past: int = offsets[reel] % SYMBOL_HEIGHT
	if past != 0:
		_advance(reel, mini(past, speed))
	elif _turns[reel] > 0:
		_turns[reel] -= 1
		_advance(reel, speed)
	if offsets[reel] % SYMBOL_HEIGHT == 0 and _turns[reel] == 0:
		_motions[reel] = Motion.SHAKE
		_timers[reel] = 0


func _shake(reel: int) -> void:
	shocks[reel] = _shakes[reel]
	_shakes[reel] = -_shakes[reel]
	_timers[reel] += 1
	if _timers[reel] & 3 == 0:
		_shakes[reel] = _shakes[reel] >> 1
	if _shakes[reel] == 0:
		_motions[reel] = Motion.REST
		shocks[reel] = 0


func _bias_symbol() -> int:
	for bit: int in 8:
		if bias >> bit & 1 != 0:
			return _assets.bytes("bias_symbols")[bit]
	return 0


func _take(reel: int, row: int, turns: int) -> bool:
	_rows[reel] = row
	_turns[reel] = turns
	return true


func _reach(reel: int, row: int, symbol: int) -> int: # The turns that bring [param symbol] to [param row], below 0 when none does.
	for turns: int in MAX_TURNS + 1:
		if _seen(reel, row - turns) == symbol:
			return turns
	return -1


func _seek(reel: int, row: int, symbol: int) -> bool:
	var turns: int = _reach(reel, row, symbol)
	return turns >= 0 and _take(reel, row, turns)


func _cherries(turns: int) -> bool: # `AreCherriesOnScreen_Reel1`.
	return range(1, REELS + 1).any(func(row: int) -> bool: return _seen(0, row - turns) == Symbol.CHERRY)


func _sought(row: int) -> bool: # `EitherSymbolAtPos_Reel1`.
	var symbol: int = _seen(0, row)
	if not (OTHER_SEVEN.has(symbol) if bias & SEVENS != 0 else symbol == _bias_symbol()):
		return false
	_symbol = symbol
	return true


func _biased_first() -> bool: # `DecideStop_Bias_Reel1`.
	if bet == 1:
		for turns: int in MAX_TURNS + 1:
			if _sought(2 - turns):
				return _take(0, 2, turns)
		return false
	var loose: bool = bias & (SEVENS | CHERRY_BIAS) != 0
	if loose or not _cherries(0):
		for row: int in range(1, REELS + 1):
			if _sought(row):
				return _take(0, row, 0)
	for turns: int in range(1, MAX_TURNS + 1):
		if (loose or not _cherries(turns)) and _sought(1 - turns):
			if turns == 1 and (loose or not _cherries(3)):
				return _take(0, 3, 3)
			if turns <= 3 and (loose or not _cherries(turns + 1)):
				return _take(0, 2, turns + 1)
			return _take(0, 1, turns)
	return false


func _biased_second() -> bool: # `DecideStop_Bias_Reel2`; a full bet may cross to the middle row for a diagonal.
	var off_middle: bool = bet == 3 and _rows[0] != 2
	if not _seek(1, _rows[0], _symbol):
		return off_middle and _seek(1, 2, _symbol)
	if off_middle and _turns[1] > 1 and _turns[1] != MAX_TURNS:
		_seek(1, 2, _symbol)
	return true


func _biased_third() -> bool: # `DecideStop_Bias_Reel3`.
	var row: int = _rows[1] if bet < 3 or _rows[0] == _rows[1] else _opposite()
	return _seek(2, row, int(OTHER_SEVEN.get(_symbol, Symbol.RED)) if bias & MIXED_BIAS != 0 else _symbol)


func _opposite() -> int: # Where the diagonal from the first reel's row ends.
	return 3 if _rows[0] == 1 else 1


func _plain_first() -> void: # `DecideStop_NoBias_Reel1`: past every cherry.
	while _cherries(_turns[0]):
		_turns[0] += 1


func _plain_second() -> void: # `DecideStop_NoBias_Reel2`: a straight bias that failed still teases with the other seven.
	var row: int = _rows[0]
	var other: int = int(OTHER_SEVEN.get(_seen(0, row), -1))
	if row == 0 or bias & STRAIGHT_BIAS == 0 or other < 0:
		return
	if bet < 3 or row == 2:
		_seek(1, row, other)
		return
	for at: int in ([3, 2] if row == 3 else [2, 1]):
		if _seen(1, at) == other:
			_take(1, at, 0)
			return
	var turns: int = 1
	while turns <= MAX_TURNS and _seen(1, row - turns) != other:
		turns += 1
	if turns > MAX_TURNS:
		return
	if row == 1:
		_take(1, 2 if turns <= 2 else 1, turns + 1 if turns <= 2 else turns)
	else:
		_take(1, 3 if turns <= 2 else 2, turns if turns <= 2 else turns - 1)


func _teases(first_row: int, second_row: int) -> bool: # `MismatchedSyms_77`, while a straight bias stands.
	return bias & STRAIGHT_BIAS != 0 and int(OTHER_SEVEN.get(_seen(0, first_row), -1)) == _seen(1, second_row)


func _spoils(line: Array) -> bool: # Whether [param line], a row by reel, would pay or, without a straight bias, show sevens of both colours.
	var first: int = _seen(0, line[0])
	var second: int = _seen(1, line[1])
	var third: int = _seen(2, int(line[2]) - _turns[2])
	var sevens: bool = [first, second, third].all(func(symbol: int) -> bool: return OTHER_SEVEN.has(symbol))
	if first != second:
		return sevens and first == third and bias & STRAIGHT_BIAS == 0
	return sevens or first == third


func _plain_third() -> void: # `DecideStop_NoBias_Reel3`: on to a place where no line the bet plays wins.
	var row: int = 2 if bet == 1 else (_rows[1] if _rows[0] == _rows[1] else 0)
	if row != 0 and _teases(row, row):
		_turns[2] = maxi(_reach(2, row, _seen(0, row)), 0)
	while (LINES.slice(0, 1) if bet == 1 else LINES.slice(0, 3)).any(_spoils):
		_turns[2] += 1
	if bet < 3:
		return
	if _rows[1] != 0 and _rows[0] != _rows[1] and _teases(_rows[0], _rows[1]):
		_turns[2] += maxi(_reach(2, _opposite() - _turns[2], _seen(0, _rows[0])), 0)
	for line: Array in LINES.slice(3):
		while _spoils(line):
			_turns[2] += 1


func check() -> void: # `CheckMatch`, with what `SlotTask_CheckMatches` keeps of it.
	bias &= SEVENS
	matches = 0
	lines = 0
	for index: int in LINES.size():
		if bet >= int(LINES[index][3]):
			_check_line(index)
	if spins_left > 0:
		spins_left -= 1
		spins_used += 1
	if matches == 0:
		losses = mini(losses + bet, Gen3Bag.MAX_COINS)
		return
	losses = maxi(losses - payout, 0)
	if has([Match.POWER]):
		power = mini(power + 1, FULL_POWER)
	if has([Match.MIXED, Match.RED, Match.BLUE]):
		bias &= ~SEVENS
	if has([Match.RED, Match.BLUE]):
		spins_left = 0
		spins_used = 0
		lucky = has([Match.BLUE])


func has(kinds: Array) -> bool:
	return kinds.any(func(kind: int) -> bool: return matches >> kind & 1 != 0)


func _check_line(index: int) -> void: # A cherry pays by its row; on a diagonal it only lights the line.
	var line: Array = LINES[index]
	var found: int = _match(symbol_at(0, line[0]), symbol_at(1, line[1]), symbol_at(2, line[2]))
	if found == Match.NONE:
		return
	lines |= 1 << index
	if found == Match.CHERRY and index > 0:
		if index > 2:
			return
		found = Match.SIDE_CHERRY
	payout += _word("payouts", found)
	matches |= 1 << found


static func _match(first: int, second: int, third: int) -> int: # `GetMatchFromSymbols`.
	if first == second and first == third:
		return MATCHES[first]
	if first == second and int(OTHER_SEVEN.get(first, -1)) == third:
		return Match.MIXED
	return Match.CHERRY if first == Symbol.CHERRY else Match.NONE
