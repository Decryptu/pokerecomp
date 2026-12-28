class_name Gen5FieldPuzzleMarshal
extends Gen5FieldPuzzleLeague
## Marshal's room: stairs that turn towards the player, and the ring with which he comes down into the light.

const ARCHIVE: StringName = &"gimmick_league_marshal"
enum Part { STAIRS, LIGHTS, RING, SHUTTERS }
const RING_ABOVE := Vector3(248, 352, 120)
const RING_BELOW: float = 192.0
const SPEED: float = 12.0
const FASTER: float = 0x11A0 / 4096.0
const BOUNCES: int = 3
const STANDS_FIRM: int = 100
const SOUND_LANDS: StringName = &"SEQ_SE_SW_RENBU_04"


func enter() -> void:
	furnish(ARCHIVE)
	things[Part.STAIRS].shown = true
	things[Part.LIGHTS].shown = true
	things[Part.RING].at = RING_ABOVE
	if kept.get("down", false):
		things[Part.RING].shown = true
		things[Part.RING].at.y = RING_BELOW
		things[Part.STAIRS].rest(true)
		things[Part.LIGHTS].rest(true)
		return
	things[Part.SHUTTERS].shown = true
	if kept.get("risen", false):
		things[Part.STAIRS].rest(true)
		things[Part.SHUTTERS].motions[0].finish()


func league_play_marshal_model0(_values: PackedInt32Array) -> void:
	kept["risen"] = true
	only(Part.STAIRS, [0, 1])


func league_play_marshal_model1(_values: PackedInt32Array) -> void:
	only(Part.LIGHTS, [0, 1, 2])


func league_play_marshal_model3_animation(values: PackedInt32Array) -> void:
	only(Part.SHUTTERS, [values[0]])


func league_call_marshal_platform_event(_values: PackedInt32Array) -> void:
	kept["down"] = true
	var heights: PackedFloat32Array = falls()
	var he: Gen5Actor = who_waits()
	he.order(STANDS_FIRM)
	he.flies = true
	things[Part.RING].shown = true
	quake(4, 10, heights.size() - LANDING)
	for height: float in heights:
		things[Part.RING].at.y = height
		set_height(he, height)
		await field.passed
	field.sound(SOUND_LANDS)
	await field.go_on(BOUNCES)
	while field.camera.shaking():
		await field.passed
	he.flies = false
	he.drop_action()


static func falls() -> PackedFloat32Array: ## How high the ring is, frame by frame.
	var out := PackedFloat32Array()
	var speed: float = SPEED
	var height: float = RING_ABOVE.y
	while height > RING_BELOW:
		height = maxf(height - speed, RING_BELOW)
		speed *= FASTER
		out.append(height)
	return out
