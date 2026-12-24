class_name Gen3KantoReels
extends RefCounted # slot_machine.c on FireRed and LeafGreen, without its screen: the draws, the three reels and what their lines pay.

const REELS: int = 3
const LENGTH: int = 21
const CHERRY: int = 4
const REACH: int = 5 # How many places a stopped reel may still slip.
const STEPS: int = 3 # Frames an icon takes to give way to the next.
const LINES: Array = [[0, 4, 8, 3], [0, 3, 6, 2], [1, 4, 7, 1], [2, 5, 8, 2], [2, 4, 6, 3]] # `sRowAttributes`: three cells of the nine, then the coins that light the line.
const PAIRS: Array = [[0, 3], [1, 4], [2, 5], [0, 4], [2, 4]] # The rows of `sSecondReelBiasCheckIndices` the first two reels fill.
const RANKS: Array[int] = [Win.SEVEN, Win.ROCKET, Win.PIKACHU, Win.PIKACHU, Win.CHERRY, Win.SHELL, Win.SHELL] # `ReelIconToPayoutRank`.
const LONG_WAIT: int = 60
const SHORT_WAIT: int = 5
const DRAW: int = 0x3FFF
const REDRAW: int = 11468 # Seven tenths of [constant DRAW].

enum Win { NONE, CHERRY, CHERRIES, SHELL, PIKACHU, ROCKET, SEVEN }

var random: Gen3Random
var bias: int = Win.NONE # The C allocates this and `cooldown` without clearing them.
var cooldown: int = 0
var bet: int = 0
var payout: int = 0
var positions: Array[int] = [0, 0, 0]
var slips: Array[int] = [0, 0, 0] # `reelSubpixel`: how many tiles each reel has rolled past its place.
var spinning: Array[bool] = [false, false, false]
var won: Array[bool] = [false, false, false, false, false] # By [constant LINES].
var _targets: Array[int] = [LENGTH, LENGTH, LENGTH]
var _strips: PackedByteArray
var _payouts: PackedByteArray
var _chances: PackedByteArray


func _init(assets: Gen3Assets, machine: int, stream: Gen3Random) -> void:
	random = stream
	_strips = assets.bytes("kanto_strips")
	_payouts = assets.bytes("kanto_payouts")
	var row: int = (Win.SEVEN + 1) * 2
	var all: PackedByteArray = assets.bytes("kanto_chances")
	var at: int = machine if machine >= 0 and (machine + 1) * row <= all.size() else 0
	_chances = all.slice(at * row, (at + 1) * row)


func icon(reel: int, place: int) -> int:
	return _strips[reel * LENGTH + posmod(place, LENGTH)]


func start() -> void: # `CalcSlotBias`, then `StartReels`.
	_draw()
	spinning = [true, true, true]
	won.fill(false)


func _draw() -> void:
	var roll: int = random.next() / 4
	var drawn: int = 0
	while drawn < Win.SEVEN and roll >= _chance(drawn):
		drawn += 1
	if bias >= Win.ROCKET:
		return
	if cooldown == 0 and random.next() & DRAW < _chance(Win.SEVEN):
		cooldown = _wait()
	if cooldown != 0:
		if drawn == Win.NONE and random.next() & DRAW < REDRAW:
			cooldown = _wait()
		cooldown -= 1
	bias = drawn


func _chance(row: int) -> int:
	return _chances.decode_u16(row * 2)


func _wait() -> int:
	return SHORT_WAIT if random.next() & 1 != 0 else LONG_WAIT


func step() -> void: # `Task_SpinReels`.
	for reel: int in REELS:
		if not spinning[reel] and slips[reel] == 0:
			continue
		if slips[reel] != 0 or positions[reel] != _targets[reel]:
			slips[reel] = (slips[reel] + 1) % STEPS
			if slips[reel] == 0:
				positions[reel] = posmod(positions[reel] - 1, LENGTH)
			if positions[reel] != _targets[reel]:
				continue
		_targets[reel] = LENGTH
		spinning[reel] = false


func stop(reel: int) -> void: # `StopCurrentReel`; the reels stop left to right.
	var next: int = posmod(positions[reel] - (1 if slips[reel] != 0 else 0), LENGTH)
	var slip: int = _first_slip(next) if reel == 0 else _later_slip(reel, next)
	_targets[reel] = posmod(next - slip, LENGTH)


func _first_slip(next: int) -> int: # `StopReel1`.
	var found: Array[int] = []
	if bias == Win.NONE:
		for slip: int in REACH:
			if range(3).all(func(row: int) -> bool: return not _cherry_at(next - slip + 1 + row)):
				found.append(slip)
	else:
		if range(3).any(func(row: int) -> bool: return _fits(icon(0, next + 1 + row))):
			found.append(0)
		for slip: int in range(1, REACH):
			if _fits(icon(0, next - slip + 1)):
				found.append(slip)
	return random.next() % REACH if found.is_empty() else found[random.next() % found.size()]


func _cherry_at(place: int) -> bool: # Above the strip's first icon the C reads the bytes before it, which are no cherries.
	return place >= 0 and icon(0, place) == CHERRY


func _later_slip(reel: int, next: int) -> int: # `StopReel2` and `StopReel3`.
	for slip: int in REACH:
		var cells: Array[int] = _cells(reel, next - slip)
		if _suits_two(cells) if reel == 1 else _suits_three(cells):
			return slip
	return REACH - 1 if bias >= Win.ROCKET else 0


func _cells(moving: int = REELS, place: int = 0) -> Array[int]: # The nine icons seen, reel by reel, with [param moving] at [param place].
	var out: Array[int] = []
	for reel: int in REELS:
		for row: int in range(1, 4):
			out.append(icon(reel, (place if reel == moving else positions[reel]) + row))
	return out


func _fits(symbol: int) -> bool: # `TestReelIconAttribute`, for the bias.
	return RANKS[symbol] == (Win.CHERRY if bias == Win.CHERRIES else bias)


func _suits_two(cells: Array[int]) -> bool: # `TwoReelBiasCheck`.
	var paired: Array = PAIRS.filter(func(pair: Array) -> bool: return cells[pair[0]] == cells[pair[1]])
	var cherry: bool = CHERRY in cells.slice(0, 3)
	match bias:
		Win.NONE: return not cherry and not paired.is_empty()
		Win.CHERRY: return cherry and paired.is_empty()
	return paired.any(func(pair: Array) -> bool: return _fits(cells[pair[0]]))


func _suits_three(cells: Array[int]) -> bool: # `OneReelBiasCheck`.
	var cherry: bool = CHERRY in cells.slice(0, 3)
	var cherries: bool = LINES.any(func(line: Array) -> bool: return cells[line[0]] == CHERRY and cells[line[1]] == CHERRY)
	var full: Array = LINES.filter(func(line: Array) -> bool: return cells[line[0]] == cells[line[1]] and cells[line[0]] == cells[line[2]])
	match bias:
		Win.NONE: return not cherry and full.is_empty()
		Win.CHERRY: return cherry and not cherries
		Win.CHERRIES: return cherries
	return full.any(func(line: Array) -> bool: return _fits(cells[line[0]]))


func score() -> int: # `CalcPayout`: the best [enum Win] of the lines the bet lit, whose pay `payout` sums.
	var cells: Array[int] = _cells()
	var best: int = Win.NONE
	payout = 0
	for index: int in LINES.size():
		var line: Array = LINES[index]
		var win: int = _worth(cells[line[0]], cells[line[1]], cells[line[2]]) if bet >= int(line[3]) else Win.NONE
		won[index] = win != Win.NONE
		payout += _payouts.decode_u16(win * 2)
		best = maxi(best, win)
	return best


static func _worth(first: int, second: int, third: int) -> int:
	if first == CHERRY:
		return Win.CHERRIES if second == CHERRY else Win.CHERRY
	return RANKS[first] if first == second and first == third else Win.NONE
