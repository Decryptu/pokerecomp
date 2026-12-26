class_name Gen4LampJump
extends RefCounted

## Lamp Jump (`ov96_021F5BA0` and those after it): three Pokémon stand on a band that the pen pulls down under
## one of them; let go, it is thrown at the lamps. Heights are in 64ths of a pixel over the band at rest, places
## along it and speeds aside in 4096ths of a pixel.

const POINTS: int = 128 ## Of the band, two pixels apart.
const TEAM: int = 3
const FLOOR: int = 288 ## The row of the band, on both screens as one.
const PIXEL: int = 4096
const HIGH_PIXEL: int = 64
const EDGES := Vector2i(32 * PIXEL, 223 * PIXEL)
const FALL: float = 128.0 ## A step,
const PULLED: float = 819.2 ## how much a pull slackens,
const THROWN: float = 4096.0 / 12.0 ## and how much a band pushes back.
const LOWEST: int = -6144
const FASTEST: int = 2200
const LEAST_JUMP: int = 1408
const DRIFT: int = 40960 ## The most a pull aside gives,
const DRAG: int = 8192 ## and what each landing takes of it.
const FARTHEST: int = 112 ## Pixels a pull can go down.
const PUSH: int = 16 * PIXEL ## What touching on the band moves both by.
const LAMP: float = 8.0
const CHAIN: int = 5
const MOST: int = 999
const LIT_AT_ONCE: int = 25
const LIT_EVERY: int = 240
const NUMBERS: int = 6 ## Rows by stars: the strength of a jump, how long it is dazed, and how far aside it goes.
const STARS: int = 5
const PARTS: int = 12 ## Strength and skill are in twelfths.
const PAIRS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 0)]
enum Did { LIT, PULLED, DAZED, JUMPED, STUCK }

var band: Array[int] = []
var lamps: Array[Vector2i] = []
var lit: Array[bool] = []
var mons: Array[Dictionary] = [] ## `{x, height, speed, launch, pulled, flying, fresh, side, chain, daze, points, strength, dazed, skill, body, girth}`.
var events: Array[Array] = [] ## Of this step: a [enum Did], whose, and what else.
var _own: Array[Array] = [] ## The band as each one pulls it.
var _between: Array[Array] = [] ## As it is stretched between two of them.
var _apart: Dictionary = {} ## Pairs in the air that have changed their speeds since they last were apart.
var _relight: int = 0
var _random: Gen3Random


func _init(random: Gen3Random, places: PackedByteArray) -> void:
	_random = random
	for index: int in places.size() / 4:
		lamps.append(Vector2i(places.decode_s16(index * 4), places.decode_s16(index * 4 + 2)) * 8)
		lit.append(false)
	for index: int in TEAM:
		_own.append(_flat())
		_between.append(_flat())
	band = _flat()


static func _flat() -> Array[int]:
	var out: Array[int] = []
	out.resize(POINTS)
	out.fill(0)
	return out


func add(x: int, numbers: PackedByteArray, stars: Vector3i, body: int, girth: int) -> void: ## [param stars] of jump, stamina and skill.
	mons.append({
		"x": x * PIXEL, "height": 0, "speed": 0, "launch": 0, "pulled": false, "flying": false, "fresh": true, "side": 0, "chain": 0, "daze": 0, "points": 0,
		"strength": numbers.decode_s32(stars.x * 4), "dazed": numbers.decode_s32((STARS + stars.y) * 4), "skill": numbers.decode_s32((STARS * 2 + stars.z) * 4),
		"body": body, "girth": girth,
	})


func points() -> int:
	return mini(mons.reduce(func(sum: int, mon: Dictionary) -> int: return sum + int(mon["points"]), 0), MOST)


func pull(index: int, by: Vector2i) -> void: ## `ov96_021F6088`: from where the pen came down to where it is let go.
	var mon: Dictionary = mons[index]
	if by.y <= 0 or mon["pulled"]:
		return
	var strength: int = int(mini(by.y, FARTHEST) * HIGH_PIXEL / 2.5)
	mon["side"] = clampi(-by.x * PIXEL / 4, -DRIFT, DRIFT) * int(mon["skill"]) / PARTS
	mon["speed"] = -strength
	mon["launch"] = -strength
	mon["pulled"] = true
	events.append([Did.PULLED, index])


func place(index: int) -> Vector2i: ## In pixels.
	return Vector2i(int(mons[index]["x"]) / PIXEL, (FLOOR * PIXEL - int(mons[index]["height"]) * PIXEL / HIGH_PIXEL) / PIXEL)


func circle(index: int) -> Vector2: ## The middle of what the lamps and the others touch.
	return Vector2(place(index) - Vector2i(0, mons[index]["body"]))


func step() -> void:
	for index: int in TEAM:
		_move(index)
	for index: int in TEAM:
		_take_lamps(index)
	for mon: Dictionary in mons:
		mon["daze"] = maxi(int(mon["daze"]) - 1, 0)
	_stretch()
	for index: int in TEAM:
		if not mons[index]["pulled"]:
			mons[index]["height"] = band[_point(index)]
	for index: int in TEAM:
		for other: int in TEAM:
			if index != other:
				_meet(index, other)
	_relight -= 1
	if _relight < 0:
		_light()


# --- The band ----------------------------------------------------------------------------------------------------

func _point(index: int) -> int:
	return int(mons[index]["x"]) / PIXEL / 2


func _shape(index: int, height: int) -> void: ## `ov96_021F6BE4`: straight from both ends to where one stands.
	var at: int = _point(index)
	var after: int = POINTS - 1 - at
	for point: int in at:
		_own[index][point] = (point + 1) * height / (at + 1)
	_own[index][at] = height
	for point: int in after:
		_own[index][at + 1 + point] = (after - point) * height / (after + 1)


func _stretch() -> void: ## `ov96_021F6424`
	for pair: int in PAIRS.size():
		_between[pair].fill(0)
		var from: int = PAIRS[pair].x
		var to: int = PAIRS[pair].y
		if _point(from) > _point(to):
			from = PAIRS[pair].y
			to = PAIRS[pair].x
		var start: int = _point(from)
		var span: int = _point(to) - start
		var height: int = _own[from][start]
		for index: int in range(1, span):
			_between[pair][start + index] = height + index * (int(_own[to][_point(to)]) - height) / span
	for point: int in POINTS:
		band[point] = 0
		for index: int in TEAM:
			band[point] = mini(band[point], mini(_own[index][point], _between[index][point]))


func _under(index: int) -> int: ## The band as the others leave it, where one stands (`ov96_021F64A0`).
	var point: int = _point(index)
	var out: int = 0
	for other: int in TEAM:
		if other != index:
			out = mini(out, mini(_own[other][point], _between[other][point]))
	return out


# --- Who stands on it ----------------------------------------------------------------------------------------------

func _move(index: int) -> void: ## `ov96_021F6798`
	var mon: Dictionary = mons[index]
	if not mon["pulled"]:
		return
	var under: int = _under(index)
	mon["height"] += mon["speed"]
	if mon["flying"]:
		_fly(index, mon, under)
	else:
		_swing(index, mon, under)
	if not (mon["flying"] and mon["pulled"] and int(mon["speed"]) != 0):
		mon["chain"] = 0
	if not mon["pulled"]:
		mon["fresh"] = true
	elif not mon["flying"]:
		_shape(index, mon["height"])


func _fly(index: int, mon: Dictionary, under: int) -> void:
	if int(mon["side"]) != 0 and int(mon["height"]) > 0:
		mon["x"] = clampi(int(mon["x"]) + int(mon["side"]), EDGES.x, EDGES.y)
	if int(mon["height"]) > under:
		mon["speed"] = maxi(int(int(mon["speed"]) - FALL), -int(mon["launch"]))
	elif int(mon["speed"]) >= 0:
		_rest(index, under)
	else:
		mon["flying"] = false
		mon["side"] = move_toward(int(mon["side"]), 0, DRAG)
		mon["speed"] = mini(mon["speed"], -int(FALL))
		mon["launch"] = mon["speed"]


func _swing(index: int, mon: Dictionary, under: int) -> void:
	if int(mon["height"]) < LOWEST:
		mon["height"] = LOWEST
		mon["speed"] = 0
	if int(mon["height"]) >= under:
		_leap(index, mon, under)
	elif int(mon["speed"]) < 0:
		mon["speed"] = mini(int(int(mon["speed"]) + PULLED), 0)
	else:
		mon["speed"] = mini(int(int(mon["speed"]) + THROWN), -int(mon["launch"]))


func _leap(index: int, mon: Dictionary, under: int) -> void:
	_shape(index, 0)
	if mon["fresh"]:
		mon["speed"] = int(mon["strength"]) * int(mon["speed"]) / PARTS
	mon["speed"] = mini(mon["speed"], FASTEST) * 9 / 10
	if int(mon["speed"]) == 0 or int(mon["speed"]) > 0 and int(mon["speed"]) <= LEAST_JUMP and not mon["fresh"]:
		if int(mon["speed"]) == 0 and mon["fresh"]:
			events.append([Did.STUCK, index])
		_rest(index, under)
	elif int(mon["speed"]) > 0:
		mon["flying"] = true
		mon["launch"] = mon["speed"]
		mon["fresh"] = false
		events.append([Did.JUMPED, index])


func _rest(index: int, under: int) -> void:
	mons[index].merge({"flying": false, "pulled": false, "speed": 0, "launch": 0, "height": under}, true)
	_shape(index, 0)


func _meet(index: int, other: int) -> void: ## `ov96_021F7194`
	var one: Dictionary = mons[index]
	var two: Dictionary = mons[other]
	var pair := Vector2i(mini(index, other), maxi(index, other))
	if circle(index).distance_to(circle(other)) > int(one["girth"]) + int(two["girth"]):
		_apart.erase(pair)
		return
	if _apart.has(pair):
		return
	one["daze"] = one["dazed"]
	two["daze"] = two["dazed"]
	events.append([Did.DAZED, index, other, Vector2i(circle(index) + (circle(other) - circle(index)).normalized() * int(one["girth"]))])
	if one["flying"]:
		if two["flying"] and int(one["height"]) > 0 and int(two["height"]) > 0:
			_apart[pair] = true
			for key: String in ["speed", "side"]:
				var kept: int = one[key]
				one[key] = two[key]
				two[key] = kept
			one["speed"] = maxi(one["speed"], 0)
			two["speed"] = maxi(two["speed"], 0)
		return
	var way: int = -PUSH if int(one["x"]) <= int(two["x"]) else PUSH
	one["x"] = clampi(int(one["x"]) + way, EDGES.x, EDGES.y)
	two["x"] = clampi(int(two["x"]) - way, EDGES.x, EDGES.y)


# --- The lamps -----------------------------------------------------------------------------------------------------

func _take_lamps(index: int) -> void:
	var mon: Dictionary = mons[index]
	for lamp: int in lamps.size():
		if lit[lamp] and circle(index).distance_to(lamps[lamp]) <= int(mon["girth"]) + LAMP:
			lit[lamp] = false
			mon["chain"] = mini(int(mon["chain"]) + 1, CHAIN)
			mon["points"] = mini(int(mon["points"]) + int(mon["chain"]), MOST)
			events.append([Did.LIT, index, lamp, mon["chain"]])


func _light() -> void: ## `ov96_021F7620`
	_relight = LIT_EVERY
	var dark: Array = range(lamps.size()).filter(func(lamp: int) -> bool: return not lit[lamp])
	for index: int in mini(LIT_AT_ONCE, dark.size()):
		var drawn: int = _random.next() % dark.size()
		lit[dark[drawn]] = true
		dark[drawn] = dark[-1]
		dark.pop_back()
