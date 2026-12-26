class_name Gen4CreditsFlyer
extends RefCounted

## What crosses the top screen in Platinum's credits (`bike_morning.c`, `bike_night.c`): bobs up and down on its way, and
## swells or rocks. Places and speeds are 4096ths of a dot, angles 4096ths of a degree, its own turning 65536ths of a turn.

const DRIFLOONS: Array[Dictionary] = [
	{"wait": 900, "at": Vector2i(-64, 80), "speed": Vector2i(1536, -128), "bob": 3584, "sway": 32768, "swell": 0.0030, "turn": 0, "for": 60},
	{"wait": 1350, "at": Vector2i(-64, 190), "speed": Vector2i(1920, -160), "bob": 4096, "sway": 49152, "swell": -0.0040, "turn": 0, "for": 50},
	{"wait": 1590, "at": Vector2i(-64, 120), "speed": Vector2i(1600, -144), "bob": 3072, "sway": 32768, "swell": -0.0045, "turn": 0, "for": 60},
]
const MAGNEZONES: Array[Dictionary] = [
	{"wait": 0, "at": Vector2i(304, -10), "speed": Vector2i(-3584, 1536), "bob": 32768, "sway": 49152, "swell": 0.0, "turn": 150, "for": 20},
]
const CIRCLE: int = 360 * NdsFixed.ONE

var sprite: Gen4Sprite
var row: Dictionary
var at: Vector2i
var _wait: int
var _angle: int = 0
var _back: bool = false
var _time: int = 0


func _init(from: Dictionary, shown: Gen4Sprite) -> void:
	row = from
	sprite = shown
	sprite.speed = Gen4Sprite.SPEED
	_wait = row["wait"]
	at = (row["at"] as Vector2i) * NdsFixed.ONE
	_show(Vector2i.ZERO)


func step(frames: int) -> void: ## [param frames] of the credits have gone by.
	sprite.step()
	if _wait > 0:
		_wait -= 1
		return
	_move(frames)


func _move(_frames: int) -> void:
	_angle = (_angle + int(row["bob"])) % CIRCLE
	at += row["speed"]
	_show(Vector2i(0, NdsFixed.times(sine(_angle), row["sway"])))
	_rock()


func _show(off: Vector2i) -> void:
	sprite.position = Vector2(at.x + off.x >> NdsFixed.SHIFT, at.y + off.y >> NdsFixed.SHIFT)


func _rock() -> void:
	var way: int = -1 if _back else 1
	sprite.scale += Vector2.ONE * float(row["swell"]) * way
	sprite.rotation += int(row["turn"]) * way * TAU / 0x10000
	_time += 1
	if _time >= int(row["for"]):
		_time = 0
		_back = not _back


static func sine(degrees: int) -> int: ## `CalcSineDegrees_FX32`, of whole ones.
	return NdsFixed.sine((degrees >> NdsFixed.SHIFT) % 360 * 0x10000 / 360)


static func cosine(degrees: int) -> int:
	return NdsFixed.cosine((degrees >> NdsFixed.SHIFT) % 360 * 0x10000 / 360)
