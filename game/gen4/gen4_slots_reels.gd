class_name Gen4SlotsReels
extends RefCounted

## The three reels of a slot machine. A stopped reel runs on to the symbol the machine means the player to
## have, if one is close enough, or past whatever would pay without its leave.

const Symbol = Gen4SlotsRules.Symbol
const REELS: int = 3
const PLACES: int = 21
const TILE: int = 32
const PACE: int = 16 ## Pixels a step.
const NEAR: int = 4 ## Symbols a reel may be let run on.
const LINES: Array[Array] = [[2, 2, 2], [1, 1, 1], [3, 3, 3], [1, 2, 3], [3, 2, 1]] ## The row each has on every reel, 1 on top, by the number of its light.
const MIDDLE: int = 0
const READ: Array[int] = [1, 0, 2, 3, 4] ## The last line that pays says what was won.
const ONE: int = 0x1000
const SHAKE: int = 4 * ONE
enum Phase { STILL, TURNS, STOPS, RUNS_ON, SHAKES }

var at: Array[int] = [0, 0, 0] ## Pixels each has come down.
var shake: Array[int] = [0, 0, 0] ## In 4096ths of a pixel.
var wish: int = Symbol.NONE ## What the machine lets the player have, as long as it can still be had.
var easier: bool = false ## It is looked for on the whole reel.
var middle_only: bool = false ## The bonus games pay on one line.
var _strips: PackedInt32Array
var _phase: Array[int] = [0, 0, 0]
var _asked: Array[bool] = [true, true, true] ## Stopped by the player.
var _row: Array[int] = [0, 0, 0] ## Where the wish stands on it.
var _runs: Array[int] = [0, 0, 0] ## Symbols it still runs on.
var _swing: Array[int] = [0, 0, 0]
var _swings: Array[int] = [0, 0, 0]


func _init(strips: PackedInt32Array, random: Gen3Random) -> void:
	_strips = strips
	for reel: int in REELS:
		at[reel] = (PLACES - random.next() % PLACES) * TILE % (PLACES * TILE)


func spin() -> void:
	for reel: int in REELS:
		_phase[reel] = Phase.TURNS
		_asked[reel] = false


func turning(reel: int) -> bool: ## Nobody stopped it yet.
	return not _asked[reel]


func stop(reel: int) -> void:
	_asked[reel] = true
	_phase[reel] = Phase.STOPS


func stopped() -> int: ## How many were.
	return _asked.count(true)


func still() -> bool:
	return _phase.count(Phase.STILL) == REELS


func symbol(reel: int, row: int) -> int: ## Row 1 is the first of the three in the window.
	return _strips[reel * PLACES + posmod(_top(reel) + row - int(at[reel] % TILE != 0), PLACES)]


func symbol_at(reel: int, place: int) -> int: ## Of the five that go round on the screen, whatever part of one has come down.
	return _strips[reel * PLACES + posmod(_top(reel) + place, PLACES)]


func _top(reel: int) -> int:
	return PLACES - at[reel] / TILE


func won() -> Dictionary: ## `{symbol, lines}`, the lines by their lights' numbers.
	var lines: Array[int] = []
	var symbol_won: int = Symbol.NONE
	for line: int in ([MIDDLE] if middle_only else READ):
		var first: int = symbol(0, LINES[line][0])
		if first == Symbol.CHERRY or first == symbol(1, LINES[line][1]) and first == symbol(2, LINES[line][2]):
			lines.append(line)
			symbol_won = first
	lines.sort()
	return {"symbol": symbol_won, "lines": lines}


# --- A step ----------------------------------------------------------------------------------------------------

func step() -> void:
	for reel: int in REELS:
		match _phase[reel]:
			Phase.TURNS: _move(reel, PACE)
			Phase.STOPS:
				_plan(reel)
				_phase[reel] = Phase.RUNS_ON
				_run_on(reel)
			Phase.RUNS_ON: _run_on(reel)
			Phase.SHAKES: _shake(reel)


func _move(reel: int, by: int) -> void:
	at[reel] = (at[reel] + by) % (PLACES * TILE)


func _run_on(reel: int) -> void:
	var part: int = at[reel] % TILE
	var moved: bool = part != 0 or _runs[reel] > 0
	if part != 0:
		_move(reel, mini(part, PACE))
	elif _runs[reel] > 0:
		_runs[reel] -= 1
		_move(reel, PACE)
	if at[reel] % TILE == 0 and _runs[reel] == 0:
		_swing[reel] = SHAKE
		_swings[reel] = 0
		_phase[reel] = Phase.SHAKES
		if not moved:
			_shake(reel)


func _shake(reel: int) -> void:
	shake[reel] = _swing[reel]
	_swing[reel] = -_swing[reel]
	_swings[reel] += 1
	if _swings[reel] % 2 == 0:
		_swing[reel] >>= 2
	if _swing[reel] == 0:
		shake[reel] = 0
		_phase[reel] = Phase.STILL


# --- Where a reel stops ----------------------------------------------------------------------------------------

func _plan(reel: int) -> void:
	_row[reel] = 0
	_runs[reel] = 0
	if wish != Symbol.NONE and _help(reel):
		return
	wish = Symbol.NONE
	_spoil(reel)


func _settle(reel: int, row: int, runs: int) -> bool:
	_row[reel] = row
	_runs[reel] = runs
	return true


func _help(reel: int) -> bool:
	if middle_only:
		for runs: int in range(_reach() + 1):
			if symbol(reel, 2 - runs) == wish:
				return _settle(reel, 2, runs)
		return false
	var alone: bool = stopped() == 1
	if reel == 0:
		return _help_left_first() if alone else _help_left(_rows_left(reel))
	return _help_first(reel) if alone else _help_later(reel, _rows_left(reel))


func _reach() -> int:
	return PLACES if easier else NEAR


func _clean(runs: int) -> bool: ## The left reel shows no cherry that was not meant.
	return wish == Symbol.CHERRY or not _cherry(runs)


func _cherry(runs: int) -> bool:
	return range(1, REELS + 1).any(func(row: int) -> bool: return symbol(0, row - runs) == Symbol.CHERRY)


func _rows_left(reel: int) -> Array[int]: ## Where the wish can still make a line with the reels that stand.
	var out: Array[int] = []
	for line: Array in LINES:
		var fits: bool = range(REELS).all(func(other: int) -> bool: return other == reel or not _asked[other] or line[other] == _row[other])
		if fits and line[reel] not in out:
			out.append(line[reel])
	out.sort()
	return out


func _help_left_first() -> bool: ## `ov101_021D2E94`
	for row: int in range(1, REELS + 1):
		if symbol(0, row) == wish:
			for runs: int in range(REELS - row + 1):
				if _clean(runs):
					return _settle(0, row + runs, runs)
	var top: int = _top(0)
	for far: int in range(1, _reach() + 1):
		if symbol(0, 1 - far) != wish:
			continue
		for more: int in REELS:
			if _clean(far + more):
				var lower: bool = more == 0 and top % 4 == 0 or more == 1 and top % 6 < 2
				return _settle(0, REELS, far + 2) if lower and _clean(far + 2) else _settle(0, 1 + more, far + more)
	return false


func _help_left(rows: Array[int]) -> bool: ## `ov101_021D2FAC`
	if _clean(0):
		for row: int in rows:
			if symbol(0, row) == wish:
				return _settle(0, row, 0)
	for runs: int in range(1, _reach() + 1):
		if not _clean(runs):
			continue
		for index: int in _turns(rows.size(), runs):
			if symbol(0, rows[index] - runs) == wish:
				return _settle(0, rows[index], runs)
	return false


static func _turns(rows: int, runs: int) -> Array: ## Which row is tried first changes from one symbol to the next.
	if rows == REELS:
		return [[0, 1, 2], [1, 0], [2, 0, 1], [2, 0, 1]][runs % 4]
	return range(rows) if runs % 2 == 1 or rows < 2 else [1, 0]


func _help_first(reel: int) -> bool: ## `ov101_021D32EC`
	for row: int in range(1, REELS + 1):
		if symbol(reel, row) == wish:
			return _settle(reel, row, 0)
	for far: int in range(1, _reach() + 1):
		if symbol(reel, 1 - far) == wish:
			var row: int = [1, 3, 2, 2][far % 4]
			return _settle(reel, row, far + row - 1)
	return false


func _help_later(reel: int, rows: Array[int]) -> bool: ## `ov101_021D3394`
	for row: int in rows:
		if symbol(reel, row) == wish:
			return _settle(reel, row, 0)
	var top: int = _top(reel)
	var first: int = top % 3 if rows.size() == REELS else (top + 1) % 2 if rows.size() == 2 else 0
	for index: int in rows.size():
		var row: int = rows[(first + index) % rows.size()]
		for runs: int in range(1, _reach() + 1):
			if symbol(reel, row - runs) == wish:
				return _settle(reel, row, runs)
	return false


func _spoil(reel: int) -> void: ## `ov101_021D3780` and `ov101_021D3830`: nothing is won that was not meant.
	var first: bool = stopped() < 2
	if first and reel != 0:
		return
	var least: int = int(not first and not middle_only)
	for runs: int in range(least, PLACES + 1):
		var pays: bool = _pays(reel, runs)
		if first:
			pays = symbol(0, 2 - runs) == Symbol.CHERRY if middle_only else _cherry(runs)
		if not pays:
			_runs[reel] = runs
			return


func _pays(reel: int, runs: int) -> bool: ## Any line, were [param reel] to run on by so many.
	for line: Array in ([LINES[MIDDLE]] if middle_only else LINES):
		var shown: Array = range(REELS).map(func(each: int) -> int: return symbol(each, line[each] - (runs if each == reel else _runs[each])))
		if reel == 0 and shown[0] == Symbol.CHERRY or shown[0] == shown[1] and shown[0] == shown[2]:
			return true
	return false
