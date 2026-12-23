class_name Gen3Porthole
extends RefCounted # field_special_scene.c::LookThroughPorthole: the S.S. Tidal seen at sea from its corridor, sailing on until A is pressed or it leaves the currents.

const MODE: String = "porthole"
const FLAGS: Array[int] = [Gen3FieldMusic.FLAG_KEEP_MUSIC, Gen3MapPopup.HIDE_FLAG]
const VAR_STATE: int = 0x40B4 # `VAR_SS_TIDAL_STATE`.
const DEPART_SLATEPORT: int = 2
const HALFWAY_SLATEPORT: int = 7
const LEFT_CURRENTS: Dictionary = {DEPART_SLATEPORT: 9, HALFWAY_SLATEPORT: 10} # `SS_TIDAL_EXIT_CURRENTS_*`.
const ROUTES: Dictionary = { # From which step on the ship is on which route, and the step its x is counted from.
	DEPART_SLATEPORT: [[0, 49, -19], [60, 48, 60], [140, 47, 140]],
	HALFWAY_SLATEPORT: [[0, 47, 65], [66, 48, 145], [146, 49, 224]],
}
const SHIP_Y: int = 20
const GRAPHICS: int = 140 # `OBJ_EVENT_GFX_SS_TIDAL`.
const AT := Vector2i(112, 80)

var _field: WeakRef
var _moves: int = -1 # Cells sailed so far; none before the picture is lit.
var _leaving: bool = false


static func place(events: Gen3EventData, steps: int) -> Dictionary: # `GetSSTidalLocation` in the currents; nothing elsewhere.
	var state: int = events.var_get(VAR_STATE)
	if not ROUTES.has(state):
		return {}
	var row: Array = ROUTES[state].filter(func(route: Array) -> bool: return steps >= route[0]).back()
	return Gen3Warp.record(0, row[1], -1, steps - row[2] if state == DEPART_SLATEPORT else row[2] - steps, SHIP_Y)


func _init(field: Gen3FieldScreen) -> void: # `FieldCB_ShowPortholeView`: the ship keeps still in the middle, and the player, unseen on the cartridge, is what moves the sea.
	_field = weakref(field)
	var ship: Gen3ObjectEvents.ObjectEvent = field.host.avatar.object()
	field.host.objects.set_graphics_id(ship, GRAPHICS)
	ship.subsprite_mode = Gen3ObjectSprites.Subsprites.IGNORE_PRIORITY
	ship.screen_fixed = true
	ship.screen_position = AT
	field.host.avatar.face(_heading())
	field.host.objects.events.controls_locked = true


func step(requests: Array) -> bool: # `Task_HandlePorthole`.
	var field: Gen3FieldScreen = _field.get_ref()
	var host: Gen3ScriptHost = field.host
	if _moves < 0:
		_moves = -1 if field.vram.palette.fade_active else 0
		return false
	_leaving = _leaving or field.pressed_any([PokeButton.A])
	if not host.movement_finished(Gen3ObjectEvents.LOCALID_PLAYER, Vector2i.ZERO):
		return false
	if _moves > 0 and host.input.cruise_step() != "":
		host.objects.events.var_set(VAR_STATE, LEFT_CURRENTS[host.objects.events.var_get(VAR_STATE)])
		_leaving = true
	_moves += 1
	if _leaving:
		for flag: int in FLAGS:
			host.objects.events.flag_clear(flag)
		host.warps.destination = host.warps.dynamic.duplicate()
		requests.append({"kind": "scene_warp", "mode": "dive"})
	else:
		host.move_slots({host.objects.objects.find(host.avatar.object()): PackedByteArray([host.avatar.action(&"walk_fast", _heading()), Gen3Script.MOVEMENT_STEP_END])})
	return _leaving


func _heading() -> int:
	var state: int = (_field.get_ref() as Gen3FieldScreen).host.objects.events.var_get(VAR_STATE)
	return Gen3ObjectEvents.Direction.EAST if state == DEPART_SLATEPORT else Gen3ObjectEvents.Direction.WEST
