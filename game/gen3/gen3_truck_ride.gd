class_name Gen3TruckRide
extends RefCounted # field_special_scene.c::ExecuteTruckSequence: the ride to Littleroot, heard in the dark, then seen until the door opens.

enum Stage { DARK, ROLLING, LIT, BRAKING, STOPPED, UNLOADED }

const DOOR := Vector2i(4, 1) # Three cells down from here.
const CLOSED: Array[int] = [0x20D, 0x215, 0x21D] # METATILE_InsideOfTruck_DoorClosedFloor_* and ExitLight_*.
const OPEN: Array[int] = [0x208, 0x210, 0x218]
const BOXES: Array[Vector2i] = [Vector2i(3, 3), Vector2i(0, -3), Vector2i(-3, 0)] # Local ids 1 to 3.
const BOUNCES: Array[Vector2i] = [Vector2i(30, 4), Vector2i(0, 2), Vector2i(0, 4)] # How early each box jumps, and how far.
const SWAY: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 2, -1, -1, -1, 0] # `sTruckCamera_HorizontalTable`.
const SWAY_FRAMES: int = 6
const LENGTHS: Dictionary = {Stage.DARK: 90, Stage.ROLLING: 150, Stage.LIT: 301, Stage.STOPPED: 90, Stage.UNLOADED: 120}

var stage: Stage = Stage.DARK
var _field: WeakRef
var _timer: int = 0
var _age: int = 0


func _init(field: Gen3FieldScreen) -> void:
	_field = weakref(field)
	_set_door(CLOSED)
	field.host.objects.events.controls_locked = true


func step(requests: Array) -> bool:
	var field: Gen3FieldScreen = _field.get_ref()
	_timer += 1
	if stage in [Stage.ROLLING, Stage.LIT]:
		_roll(_age, 0)
		_age += 1
		field.host.objects.camera.pan = Vector2i(0, _bob(_age))
	elif stage == Stage.BRAKING:
		if _brake():
			_next()
		return false
	if _timer < LENGTHS[stage] or stage == Stage.LIT and field.vram.palette.fade_active:
		return false
	match stage:
		Stage.DARK: requests.append({"kind": "sound", "name": "truck_move"})
		Stage.ROLLING: field.fade_in()
		Stage.LIT: requests.append({"kind": "sound", "name": "truck_stop"})
		Stage.STOPPED: requests.append({"kind": "sound", "name": "truck_unload"})
		Stage.UNLOADED:
			_set_door(OPEN)
			requests.append({"kind": "sound", "name": "truck_door"})
			field.host.objects.events.controls_locked = false
			return true
	_next()
	return false


func _next() -> void:
	stage = (stage + 1) as Stage
	_timer = 0


func _brake() -> bool: # Task_Truck2, then Task_Truck3, whose bobbing has stopped.
	var at: int = _timer / SWAY_FRAMES
	var camera: Gen3FieldCamera = (_field.get_ref() as Gen3FieldScreen).host.objects.camera
	if at >= SWAY.size():
		camera.pan = Vector2i.ZERO
		return true
	var still: bool = at > SWAY.find(2) or at == SWAY.find(2) and _timer % SWAY_FRAMES > 0
	camera.pan = Vector2i(SWAY[at], 0 if still else _bob(_timer))
	_roll(-1 if still else _timer, SWAY[at])
	return false


func _roll(time: int, pan: int) -> void: # A negative [param time] keeps the boxes down.
	var objects: Gen3ObjectEvents = (_field.get_ref() as Gen3FieldScreen).host.objects
	for index: int in BOXES.size():
		var box: Gen3ObjectEvents.ObjectEvent = objects.by_identity(index + 1, objects.camera.number, objects.camera.group)
		if box == null:
			continue
		var jumps: bool = time >= 0 and (time + BOUNCES[index].x + 120) % 180 == 0
		box.x2 = BOXES[index].x - pan
		box.jump_y = BOXES[index].y - (BOUNCES[index].y if jumps else 0)


static func _bob(time: int) -> int: # GetTruckCameraBobbingY.
	if time % 120 == 0:
		return -1
	return int(time % 10 <= 4)


func _set_door(metatiles: Array[int]) -> void:
	var grid: Gen3MapGrid = (_field.get_ref() as Gen3FieldScreen).host.objects.camera.grid
	for index: int in metatiles.size():
		grid.set_metatile_id(DOOR.x + Gen3MapGrid.MAP_OFFSET, DOOR.y + index + Gen3MapGrid.MAP_OFFSET, metatiles[index])
