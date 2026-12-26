class_name Gen4ScriptLegends
extends Gen4ScriptCommands
## The bells that call Ho-Oh and Lugia, and the two coming down (`legend_cutscene_camera.c`), and the wings that open
## the way to them (`overlay_02_02245B80.s`).

const ARCHIVE: StringName = Gen4FieldGoldShows.ARCHIVE
const BELL: int = 63 ## Tags, up to the four bells of the corners.
const SHIMMER: int = 64
const WAVES: int = 65
const LIGHT: int = 66
const WING: int = 67
const CORNERS: int = 68
const HO_OH: Dictionary[StringName, Variant] = {
	&"corners": [Vector3(200, -73, 144), Vector3(-198, -73, 144), Vector3(200, -73, -270), Vector3(-198, -73, -270)],
	&"angles": [0xF562, 0xF562, 0xF762, 0xFBA2], &"half_views": [0x5C1, 0x5C1, 0xCC1, 0xCC1],
	&"offsets": [Vector3(-195, -148.605, -45.19165), Vector3(198, -148.605, -45.19165), Vector3(0, -35.751709, -23.0476), Vector3(0, 495.6323, 28.73)],
	&"pans": [200, 20], &"bird": 5, &"cry": 250, &"high": 120, &"first_beat": 0, &"wings": &"SEQ_SE_GS_HOUOU_HABATAKI", &"light": Vector3(0, 40, -16),
}
const LUGIA: Dictionary[StringName, Variant] = {
	&"corners": [Vector3(128, 32, -180), Vector3(-128, 32, -180)],
	&"angles": [0xDFE2, 0xDFE2, 0xDEF2, 0xDEF2, 0xDEF2], &"half_views": [0x5C1, 0x5C1, 0x5C1, 0x5C1, 0x5C1],
	&"offsets": [Vector3(-127, 0, -208), Vector3(63, 0, -208), Vector3(0, 0, -82), Vector3(0, 0, -433), Vector3(0, 0, -225)],
	&"pans": [160, 200], &"bird": 5, &"cry": 249, &"high": 160, &"first_beat": 18, &"wings": &"SEQ_SE_GS_RUGIA_HABATAKI", &"light": Vector3(0, 0, -280),
}
const DISTANCE: float = 666.922119148625
const CLIP := Vector2(150, 1700)
const SKY: int = 3 ## Where the second pan leads,
const ARRIVAL: int = 4 ## and from where Lugia is seen coming.
const BACK: int = 30
const EYES_AT := Vector3(0, 100, -350)
const BEAT: int = 24
const LANDED: int = 60
const CALLS: int = 50
const CALLED: int = 65
const SETTLES: int = 30
const WINGS: Array[Array] = [[55, [57, 56, 58], [59, 60, 61], [62, 63, 64]], [65, [67, 66, 68], [69, 70, 71], [72, 73, 74]]] ## `ov02_02253254`, `ov02_02253D80`: the model, how it comes, floats and goes.
const WING_SCRIPT: int = 3 ## The map's own, while it floats.

var _at := Vector3.ZERO ## The player, as the bell came out.
var _ringing: bool = false ## The bell cannot be struck yet.
var _out: bool = false
var _pan_ends: int = 0
var _wing_gone: bool = true


func _of() -> Dictionary[StringName, Variant]:
	return LUGIA if field.data.id == RomRegistry.SOULSILVER else HO_OH


func _here() -> Vector3:
	return Vector3(field.player.body.position) / Gen4Object.UNIT


## Puts a model there and says for how many frames it plays.
func _show(tag: int, model: int, animations: PackedInt32Array, at: Vector3, more: Dictionary = {}) -> int:
	put({"kind": "model_add", "tag": tag, "archive": ARCHIVE, "model": model, "animations": animations, "at": at}.merged(more))
	return Gen4MapViewModels.length(field.files, ARCHIVE, animations) + 1


# --- The bells -------------------------------------------------------------------------------------------------

func cmd_legend_cutscene_clear_bell_anim_begin(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	_at = _here()
	_out = true
	_ringing = true
	put({"kind": "camera_keep"})
	return false


func cmd_legend_cutscene_clear_bell_rise_from_bag(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	_rise()
	return false


func _rise() -> void:
	await field.go_on(_show(BELL, 18, [19, 20, 21], _at, {"stays": true}))
	_show(BELL, 18, [22, 23, 24], _at, {"loops": 0})
	_ringing = false


func cmd_legend_cutscene_clear_bell_shimmer(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	field.run_task(func() -> void:
		while _ringing:
			await field.ticked
		_ring(values[0] != 0))
	return true


func _ring(alone: bool) -> void:
	_ringing = true
	put({"kind": "model_set", "tag": BELL, "shown": false})
	var corners: Array = [] if alone else _of()[&"corners"]
	for index: int in corners.size():
		_show(CORNERS + index, 32, [33], _at + corners[index])
	await field.go_on(_show(SHIMMER, 25, [26, 27], _at))
	for index: int in corners.size():
		put({"kind": "model_remove", "tag": CORNERS + index})
	put({"kind": "model_set", "tag": BELL, "shown": true})
	_ringing = false


func cmd_legend_cutscene_clear_bell_anim_end(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool: ## Seen until the map makes way.
	return false


func cmd_cinematic(context: Gen4ScriptContext, values: PackedInt32Array) -> bool: ## `sub_02097BE0`
	if _out:
		_out = false
		put({"kind": "model_remove", "tag": BELL})
		put({"kind": "camera_back", "frames": 0})
	return ask(context, {"kind": "cinematic", "what": "cinematic", "part": values[0], "leaves": true})


# --- The camera ------------------------------------------------------------------------------------------------

func _view_of(place: int) -> Dictionary:
	var from: Dictionary[StringName, Variant] = _of()
	return {"offset": from[&"offsets"][place], "angle": from[&"angles"][place], "half_view": from[&"half_views"][place], "distance": DISTANCE}


func cmd_legend_cutscene_move_camera_to(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	put({"kind": "camera_go", "clip": CLIP}.merged(_view_of(values[0])))
	return false


func cmd_legend_cutscene_pan_camera_to(_context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	var frames: int = _of()[&"pans"][mini(values[0], 1)]
	put({"kind": "camera_path", "frames": frames}.merged(_view_of(0 if values[0] == 0 else SKY)))
	_pan_ends = field.frame + frames
	return false


func cmd_legend_cutscene_wait_camera_pan(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(func() -> void:
		while field.frame < _pan_ends:
			await field.ticked)
	return true


func cmd_legend_cutscene_lugia_arrives_effect_begin(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "camera_keep"})
	put({"kind": "camera_go", "clip": CLIP}.merged(_view_of(ARRIVAL)))
	return false


func cmd_legend_cutscene_lugia_arrives_effect_camera_pan(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "camera_back", "frames": BACK})
	field.run_task(field.wait.bind(BACK + 1))
	return true


func cmd_legend_cutscene_lugia_arrives_effect_end(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	return false


# --- What is seen ----------------------------------------------------------------------------------------------

func cmd_legend_cutscene_waves_or_leaves_effect_begin(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	if _of() == LUGIA:
		_show(WAVES, 38, [39, 40], _here(), {"loops": 0})
	else:
		put({"kind": "leaves", "on": true})
	return false


func cmd_legend_cutscene_waves_or_leaves_effect_end(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	put({"kind": "model_remove", "tag": WAVES} if _of() == LUGIA else {"kind": "leaves", "on": false})
	return false


func cmd_legend_cutscene_lugia_eye_glimmer_effect(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	field.run_task(_glimmer)
	return true


func _glimmer() -> void: ## `Task_LugiaEyeGlimmer`
	var frames: int = _show(LIGHT, 28, [29, 30, 31], _here() + EYES_AT)
	await field.ticked
	field.sound(&"SEQ_SE_GS_RUGIA_MENOHIKARI")
	await field.wait(frames)


func cmd_legend_cutscene_bird_final_approach(_context: Gen4ScriptContext, _values: PackedInt32Array) -> bool:
	var bird: Gen4Object = field.crowd.find(_of()[&"bird"])
	if bird != null:
		field.run_task(_come_down.bind(bird, _of()))
	return true


func _come_down(bird: Gen4Object, how: Dictionary[StringName, Variant]) -> void: ## `Task_BirdFinalApproach`
	var low: int = bird.position.y
	bird.flies = true
	bird.hidden = false
	for left: int in range(how[&"high"], -1, -1):
		bird.position.y = low + left * Gen4Object.UNIT
		var beat: int = how[&"high"] - left - maxi(how[&"first_beat"], 1)
		if left < how[&"high"] and beat >= 0 and beat % BEAT == 0:
			field.sound(how[&"wings"])
		await field.ticked
	await field.wait(LANDED)
	bird.set_pace(Gen4Object.Pace.SLOWER)
	await field.wait(CALLS)
	field.put({"kind": "cry", "species": how[&"cry"]})
	_show(LIGHT, 34, [35, 36, 37], _here() + how[&"light"], {"stays": true})
	await field.wait(CALLED)
	put({"kind": "model_remove", "tag": LIGHT})
	bird.set_pace(Gen4Object.Pace.STILL)
	await field.wait(SETTLES)
	bird.flies = false


# --- The wings -------------------------------------------------------------------------------------------------

func cmd_show_legendary_wing(context: Gen4ScriptContext, values: PackedInt32Array) -> bool:
	_wing_gone = false
	_float(WINGS[values[0]])
	return context.wait(func() -> bool: return _wing_gone)


func _float(wing: Array) -> void: ## `ov02_022461DC`
	field.sound(&"SEQ_SE_GS_STOPPERKAIJO")
	await field.go_on(_show(WING, wing[0], PackedInt32Array(wing[1]), _here(), {"stays": true}))
	var circle: int = _show(WING, wing[0], PackedInt32Array(wing[2]), _here(), {"loops": 0}) - 1
	var from: int = field.frame
	host.sub = host.open(WING_SCRIPT)
	while host.sub != null and host.sub.running:
		await field.passed
	await field.go_on(circle - (field.frame - from) % circle)
	await field.go_on(_show(WING, wing[0], PackedInt32Array(wing[3]), _here(), {"stays": true}))
	put({"kind": "model_remove", "tag": WING})
	_wing_gone = true
