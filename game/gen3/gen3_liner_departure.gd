class_name Gen3LinerDeparture
extends RefCounted # `ss_anne.c`: the S.S. Anne leaves its pier with a wake behind it and smoke above, while the player looks on.

enum Phase { SAILING, GONE, OVER } # Its horn sounds once more as it is GONE.

const LINER: int = 1 # Its local id.
const WAIT: int = 50
const SMOKE_EVERY: int = 70
const PIXEL_EVERY: int = 5
const OUT_OF_SIGHT: int = -120
const SILENCE: int = 40
const PALETTE: int = 10
const WAKE := {"at": Vector2i(80, 109), "size": Vector2i(16, 32), "priority": 2, "subpriority": 0xFF, "tiles": 0x100, "lasts": [12, 12]}
const SMOKE := {"at": Vector2i(49, 78), "size": Vector2i(16, 16), "priority": 0, "subpriority": 8, "tiles": 0x80, "lasts": [10, 20, 20, 30]}
const WAKE_REACH: int = 22

var _objects: Gen3ObjectEvents
var _assets: Gen3Assets
var _clock: int = 0
var _since: int = -1
var _pics: Array[Dictionary] = []


func _init(objects: Gen3ObjectEvents) -> void:
	_objects = objects
	_assets = objects.camera.data.gen3_assets(&"voyage")


func step() -> Phase:
	var camera: Gen3FieldCamera = _objects.camera
	var liner: Gen3ObjectEvents.ObjectEvent = _objects.by_identity(LINER, camera.number, camera.group)
	_clock += 1
	if _since >= 0 or liner == null:
		_since += 1
		if _since < SILENCE and liner != null:
			return Phase.SAILING
		_clear()
		return Phase.OVER
	var sailed: int = _clock - WAIT
	if sailed == 0:
		_show(WAKE, "liner_wake", _at(liner), _step_wake)
	elif sailed > 0:
		if sailed % SMOKE_EVERY == 0:
			_show(SMOKE, "liner_smoke", _at(liner), _step_smoke)
		if _at(liner) < OUT_OF_SIGHT:
			_since = 0
			return Phase.GONE
		liner.x2 = -(sailed / PIXEL_EVERY)
	return Phase.SAILING


func _at(liner: Gen3ObjectEvents.ObjectEvent) -> int: # The middle of the liner's sprite across, as its trail's own sprites count.
	return liner.pixel_position.x + 8 + liner.x2 - _objects.camera.screen_origin().x - _objects.camera.sprite_coord_offset().x


func _show(kind: Dictionary, name: String, from: int, step_pic: Callable) -> void:
	var at: Vector2i = kind["at"] + Vector2i(from, 0)
	var slot: int = _objects.sprites.effect_slot()
	if slot < 0 or at.x < -32:
		return
	var pic: Dictionary = {"sprite_slot": slot, "position": at, "from": at, "size": kind["size"], "priority": kind["priority"], "subpriority": kind["subpriority"], "palette": PALETTE,
		"sheet": _assets.bytes(name), "tiles": _assets.bytes(name).slice(0, kind["tiles"]), "clock": 0, "step": step_pic}
	_pics.append(pic)
	_objects.sprites.pics.append(pic)


func _step_wake(pic: Dictionary) -> bool: # It falls back to its full length, then keeps to the stern.
	pic["clock"] += 1
	var liner: Gen3ObjectEvents.ObjectEvent = _objects.by_identity(LINER, _objects.camera.number, _objects.camera.group)
	pic["position"].x = _at(liner) + WAKE["at"].x + mini(pic["clock"] / 6, WAKE_REACH)
	_turn(pic, WAKE, (pic["clock"] - 1) / WAKE["lasts"][0] % WAKE["lasts"].size())
	return pic["position"].x < -18


func _step_smoke(pic: Dictionary) -> bool:
	pic["clock"] += 1
	pic["position"].x = pic["from"].x + pic["clock"] / 4
	var left: int = pic["clock"]
	for image: int in SMOKE["lasts"].size():
		if left <= SMOKE["lasts"][image]:
			_turn(pic, SMOKE, image)
			return false
		left -= SMOKE["lasts"][image]
	return left > 1


func _turn(pic: Dictionary, kind: Dictionary, image: int) -> void:
	pic["tiles"] = pic["sheet"].slice(image * kind["tiles"], (image + 1) * kind["tiles"])


func _clear() -> void: # All of it out of sight by now.
	for pic: Dictionary in _pics:
		_objects.sprites.pics.erase(pic)
	_pics.clear()
