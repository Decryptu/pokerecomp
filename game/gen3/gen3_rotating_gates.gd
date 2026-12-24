class_name Gen3RotatingGates
extends RefCounted # rotating_gate.c's sprites: each gate of the puzzle on its pivot, swung a quarter turn as the player pushes through.

const QUARTER: int = 64
const PALETTE: int = 2
const PRIORITY: int = 2
const SUBPRIORITY: int = 0x94
const SMALL: Array[int] = [0, 4] # `GATE_SHAPE_L1` and `_T1`, of 32 pixels where the others have 64.

var _avatar: WeakRef
var _pics: Array[Dictionary] = []


func _init(avatar: Gen3PlayerAvatar) -> void:
	_avatar = weakref(avatar)


func place(gates: Array) -> void: # `RotatingGate_CreateGatesWithinViewport`, all of them at once.
	var avatar: Gen3PlayerAvatar = _avatar.get_ref()
	var sprites: Gen3ObjectSprites = avatar.objects.sprites
	for pic: Dictionary in _pics:
		sprites.pics.erase(pic)
	_pics.clear()
	for gate: int in gates.size():
		var shape: int = int(gates[gate][2])
		var anim := Gen3AffineAnim.new()
		anim.anims = [[[256, 256, _angle(avatar.gate_orientation(gate)), 0], [Gen3AffineAnim.END, 0]]]
		var pic: Dictionary = {"map_position": (Vector2i(int(gates[gate][0]), int(gates[gate][1])) + Vector2i.ONE * Gen3MapGrid.MAP_OFFSET) * 16,
			"size": Vector2i.ONE * (32 if shape in SMALL else 64), "priority": PRIORITY, "subpriority": SUBPRIORITY, "palette": PALETTE,
			"tiles": sprites.data.gen3_assets(&"field").bytes("gate_%d" % shape), "sprite_slot": sprites.effect_slot(false), "anim": anim, "step": _step}
		_step(pic)
		_pics.append(pic)
		sprites.pics.append(pic)


func turn(gate: int, orientation: int, clockwise: bool, fast: bool) -> void: # `RotatingGate_TriggerRotationAnimation`, from [param orientation].
	if gate >= _pics.size():
		return
	var anim: Gen3AffineAnim = _pics[gate]["anim"]
	var frames: int = 8 if fast else 16
	anim.anims = [[[256, 256, _angle(orientation), 0], [0, 0, QUARTER / frames * (-1 if clockwise else 1), frames], [Gen3AffineAnim.END, 0]]]
	anim.start(0)


static func _step(pic: Dictionary) -> bool:
	pic["anim"].animate()
	pic["matrix"] = pic["anim"].matrix()
	return false


static func _angle(orientation: int) -> int:
	return -QUARTER * orientation
