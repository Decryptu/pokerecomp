class_name Gen3BerryBlender
extends RefCounted # The Berry Blender's rules, `berry_blender.c`: the arrow, everybody's hits, whose berries go in and the block that comes out.

enum Score { BEST, GOOD, MISS }

const PLACES: Dictionary = {2: [-1, 0, 1, -1], 3: [-1, 0, 1, 2], 4: [0, 1, 2, 3]} # `sPlayerIdMap`: the player at each corner, by how many there are.
const START_AT: Dictionary = {2: 0xC000, 3: 0xC000, 4: 0} # Where the arrow points at first; a turn is 0x10000, to the left.
const HIT_FROM: Array[int] = [32, 224, 96, 160] # Each corner's first 256th of a turn, 24 ahead of the arrow,
const HIT_WIDTH: int = 48
const BEST_FROM: int = 20 # and where in it a hit is perfect.
const BEST_WIDTH: int = 8
const AHEAD: int = 24
const SLOWEST: int = 0x80
const FAST: int = 1500 # From here a good hit adds nothing and a perfect one shakes the machine.
const SLOWDOWN: int = 6 # Frames for the arrow to lose 1.
const DIVISORS: Array[int] = [1, 1, 2, 3, 4] # `sNumPlayersToSpeedDivisor`.
const FULL: int = 1000
const LONGEST: int = (99 * 60 + 59) * 60 # The time stops at 99 minutes and 59 seconds.
const MOST_MISSES: int = 999
const MISS_DELAY: int = 6
const NEVER: int = 100 # A draw's highest.
const HABITS: Array = [ # By opponent, `[speed it goes under, a perfect hit above, a good one above, a miss below]` for a draw of 0 to 100.
	[[500, NEVER, -1, 0], [FAST, 80, 20, 10], [0x10000, 90, 70, 30]],
	[[500, 66, -1, 0], [0x10000, 65, 40, 10]],
	[[500, 88, -1, 0], [0x10000, 60, 55, 5]],
]
const SOUNDS: Array[String] = ["ice_stairs", "success", "failure"]
const FIRST_BERRY: int = 133
const ENIGMA: int = 175
const BERRY_COUNT: int = 43
const SETS: Array = [[4, 3, 2], [0, 4, 3], [1, 0, 4], [2, 1, 0], [3, 2, 1], [0, 2, 3], [1, 3, 4], [2, 4, 0], [3, 0, 1], [4, 1, 2]] # `sOpponentBerrySets`: the first five leave out the player's own.
const MASTERS: int = 30 # Spelon, the first of the Blend Master's five berries.
const FLAVORS: int = 5
const BLACK_FLAVORS: Array[int] = [0x1C, 0x16, 0x13, 0x1A, 0x19, 0x0E, 0x0D, 0x0B, 0x07, 0x15] # `sBlackPokeblockFlavorFlags`.
const BLACK: int = 12
const WHITE: int = 13
const GRAY: int = 11
const GOLD: int = 14
const GOLD_OVER: int = 50

var players: int
var arrow: int
var speed: int = 0
var time: int = 0
var progress: int = 0
var shown: int = 0 # What the bar has got to.
var max_rpm: int = 0 # In hundredths.
var shake := Vector2i.ZERO # How far the machine is off its place.
var scores: Array = [] # Per player, counts by [enum Score].
var struck := Callable() # Given the corner and [enum Score] of a hit when its marks are to be made.
var sounds: Array[Dictionary] = []
var _engine: StringName
var _random: Gen3Random
var _master: bool
var _hits: Array[int] = [] # What each player's hit will count as in the next frame, or -1.
var _passed: Array[bool] = [] # Whether an opponent has had its go at this pass of the arrow.
var _misses: Array[Vector2i] = [] # An opponent and the frames before it misses.
var _slowdown: int = 0
var _ending: bool = false


func _init(engine: StringName, count: int, random: Gen3Random, master: bool = false) -> void:
	_engine = engine
	players = count
	_random = random
	_master = master
	arrow = START_AT[count]
	for _player: int in count:
		scores.append([0, 0, 0])
		_hits.append(-1)
		_passed.append(false)


func corner(player: int) -> int:
	return (PLACES[players] as Array).find(player)


func start() -> void:
	speed = SLOWEST
	_pitch()


func rpm() -> int: # `ArrowSpeedToRPM`.
	return 360000 * speed / 0x10000


func over() -> bool:
	return shown >= FULL


func play(pressed: bool) -> void: # A frame of `CB2_PlayBlender`: opponents move after the hits have counted, so theirs count in the next.
	arrow = (arrow + speed) & 0xFFFF
	time = mini(time + 1, LONGEST)
	if pressed:
		_hits[0] = grade(0)
	_slowdown = (_slowdown + 1) % SLOWDOWN
	if _slowdown == 0:
		speed = maxi(speed - 1, SLOWEST)
	for player: int in players:
		if _hits[player] >= 0:
			_take(player, _hits[player])
	_hits.fill(-1)
	if shown < progress:
		shown += 2
	max_rpm = maxi(max_rpm, rpm())
	settle()
	_run_opponents()


func grade(player: int) -> int: # `GetArrowProximity`.
	var at: int = (arrow >> 8) + AHEAD - HIT_FROM[corner(player)]
	if at < 0 or at >= HIT_WIDTH:
		return Score.MISS
	return Score.BEST if at >= BEST_FROM and at < BEST_FROM + BEST_WIDTH else Score.GOOD


func _take(player: int, score: int) -> void: # `UpdateOpponentScores`.
	if score == Score.MISS:
		_mark(player, score)
		_change_speed(score)
	else:
		_change_speed(score)
		progress += speed / (55 if score == Score.BEST else 70)
		if score == Score.BEST:
			progress = mini(progress, FULL)
		_mark(player, score)
	if score != Score.MISS or scores[player][score] < MOST_MISSES:
		scores[player][score] += 1
	if _engine == &"ruby" or score == Score.MISS or player == 2: # Emerald looks up the other hits by the wrong index, which only the third player's answer.
		sounds.append({"kind": "tempo", "scale": (speed - 750) / 20 + 256 if speed > FAST else 256})


func _mark(player: int, score: int) -> void:
	sounds.append({"kind": "sound", "name": SOUNDS[score]})
	if struck.is_valid():
		struck.call(corner(player), score)


func _change_speed(score: int) -> void: # `UpdateSpeedFromHit`; the pitch is a hit late.
	_pitch()
	var fast: bool = speed >= FAST
	match score:
		Score.BEST:
			speed += (128 if fast else 384) / DIVISORS[players]
			if fast:
				shake.x = _shaken(shake.x, speed / 100 - 10)
				shake.y = _shaken(shake.y, speed / 100 - 10)
		Score.GOOD: speed += 0 if fast else 256 / DIVISORS[players]
		Score.MISS: speed = maxi(speed - 256 / DIVISORS[players], SLOWEST)


func _pitch() -> void:
	sounds.append({"kind": "pitch", "pitch": (speed - SLOWEST) * 2})


func _shaken(from: int, strength: int) -> int:
	return from if from != 0 else _random.next() % strength - strength / 2


func settle() -> void: # `RestoreBgCoords`.
	shake -= shake.sign()


func land(frame: int) -> bool: # `UpdateBlenderLandScreenShake`, true once the machine stands.
	if frame == 1:
		shake = Vector2i.ZERO
	var strength: int = 16 if frame < 10 else 8
	shake = Vector2i(_shaken(0, strength) if shake.x == 0 else shake.x - signi(shake.x), _shaken(0, strength) if shake.y == 0 else shake.y - signi(shake.y))
	if frame < 20:
		return false
	shake = Vector2i.ZERO
	return true


func _run_opponents() -> void:
	for opponent: int in range(1, players):
		if not _in_reach(opponent):
			_passed[opponent] = false
		elif not _passed[opponent]:
			_passed[opponent] = true
			_act(opponent)
	for index: int in range(_misses.size() - 1, -1, -1):
		_misses[index].y -= 1
		if _misses[index].y == 0:
			_hits[_misses[index].x] = Score.MISS
			_misses.remove_at(index)


func _in_reach(opponent: int) -> bool: # The first one waits for a perfect hit's range, the others for a wider one.
	if opponent == 1:
		return grade(1) == Score.BEST
	var at: int = ((arrow + (AHEAD << 8)) & 0xFFFF) >> 8
	var from: int = HIT_FROM[corner(opponent)]
	return at > from + 20 and at < from + 40


func _act(opponent: int) -> void: # `Task_HandleOpponent1` to 3, and `Task_HandleBerryMaster`.
	if _master:
		_hits[opponent] = Score.BEST
		return
	var draw: int = _random.next() / 655
	for habit: Array in HABITS[opponent - 1]:
		if speed >= int(habit[0]):
			continue
		if draw > int(habit[1]):
			_hits[opponent] = Score.BEST
		elif draw > int(habit[2]):
			_hits[opponent] = Score.GOOD
		elif draw < int(habit[3]):
			_misses.append(Vector2i(opponent, MISS_DELAY))
		return


func wind_down() -> bool: # `CB2_EndBlenderGame`, true once the arrow has stopped.
	arrow = (arrow + speed) & 0xFFFF
	if not _ending:
		_ending = true
		sounds.append({"kind": "tempo", "scale": 256})
	else:
		speed = maxi(speed - 32, 0)
		_pitch()
	settle()
	return speed == 0


func ranking() -> Array[int]: # `SortScores`: the players from first to last.
	var places: Array[int] = []
	var points: Array[int] = []
	for player: int in players:
		places.append(player)
		points.append(1000000 * int(scores[player][Score.BEST]) + 1000 * int(scores[player][Score.GOOD]) + 1000 - int(scores[player][Score.MISS]))
	for first: int in players:
		for second: int in players:
			if points[places[first]] > points[places[second]]:
				var place: int = places[first]
				places[first] = places[second]
				places[second] = place
	return places


static func berry(data: GameData, item: int) -> Dictionary: # `ConvertItemToBlenderBerry`: `flavors` ends with the smoothness.
	var number: int = item - FIRST_BERRY
	var at: int = (number if number >= 0 and number < BERRY_COUNT else 0) * Gen3BerryTagAssets.ROW_BYTES
	var rows: PackedByteArray = data.gen3_assets(&"berry_tag").bytes("berries")
	return {"item": item, "name": Gen3Text.decode_fixed(data.id, rows, at, Gen3BerryTagAssets.NAME_BYTES),
		"flavors": Array(rows.slice(at + Gen3BerryTagAssets.FLAVORS_AT, at + Gen3BerryTagAssets.FLAVORS_AT + FLAVORS + 1))}


static func opponents_berries(player: Dictionary, count: int, master: bool = false) -> Array[int]: # `SetOpponentsBerryData`: the items the others of [param count] players put in.
	var own: int = int(player["item"]) - FIRST_BERRY
	var row: int = own if own < FLAVORS else own % FLAVORS + FLAVORS
	if int(player["item"]) == ENIGMA:
		var tastes: Array = (player["flavors"] as Array).slice(0, FLAVORS)
		row = tastes.find(tastes.min()) + FLAVORS
	if master:
		return [FIRST_BERRY + MASTERS + row % FLAVORS - (FLAVORS if own >= MASTERS and own < MASTERS + FLAVORS else 0)]
	var out: Array[int] = []
	for opponent: int in count - 1:
		out.append(FIRST_BERRY + int(SETS[row][opponent]))
	return out


static func block(berries: Array, fastest: int, random: Gen3Random) -> Array: # `CalculatePokeblock`: a row of [Gen3Pokeblocks] from [method berry]'s of every player and the highest RPM.
	var sums: Array[int] = [0, 0, 0, 0, 0, 0]
	for part: Dictionary in berries:
		for index: int in sums.size():
			sums[index] += int(part["flavors"][index])
	var flavors: Array[int] = []
	var lost: int = 0
	for index: int in FLAVORS:
		var rest: int = sums[index] - sums[(index + 1) % FLAVORS]
		lost += int(rest < 0)
		flavors.append(maxi(rest, 0))
	for index: int in FLAVORS:
		var tenths: int = maxi(flavors[index] - lost, 0) * (fastest / 333 + 100) / 10
		flavors[index] = tenths / 10 + int(tenths % 10 > 4)
	var color: int = _color(berries, flavors, lost)
	if color == BLACK:
		var flags: int = BLACK_FLAVORS[random.next() % BLACK_FLAVORS.size()]
		for index: int in FLAVORS:
			flavors[index] = 2 * (flags >> index & 1)
	var out: Array = [color]
	for value: int in flavors + [maxi(sums[FLAVORS] / berries.size() - berries.size(), 0)]:
		out.append(mini(value, 255))
	return out


static func _color(berries: Array, flavors: Array[int], lost: int) -> int: # `CalculatePokeblockColor`.
	var present: Array = range(FLAVORS).filter(func(index: int) -> bool: return flavors[index] > 0)
	if present.is_empty() or lost > 3 or _alike(berries):
		return BLACK
	if present.size() > 2:
		return WHITE if present.size() > 3 else GRAY
	if flavors.max() > GOLD_OVER:
		return GOLD
	if present.size() == 1:
		return 1 + int(present[0])
	return 1 + FLAVORS + int(present[0] if flavors[present[0]] >= flavors[present[1]] else present[1])


static func _alike(berries: Array) -> bool: # Two of the same.
	var items: Dictionary = {}
	for part: Dictionary in berries:
		items[int(part["item"])] = true
	return items.size() < berries.size()
