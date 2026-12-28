class_name Gen5FieldPuzzleSkyarrow
extends Gen5FieldPuzzleTrains
## The Skyarrow Bridge: lorries and a ship pass under it, the song's melody comes in with the height, and running down its slopes whistles in the ears.

enum Wind { NONE, BLOWS, DIES_DOWN }

const LEADERS: Array[int] = [0, 2] ## Whose trailers set off right after them.
const SHIP: int = 4
const STEP: int = 16
const HEIGHTS: int = 32
const FALL: float = 100.0
const BORDERS: Dictionary[bool, float] = {true: 1884.0, false: 1980.0} ## Where the wind begins, on foot or not,
const WINDS: Dictionary[bool, StringName] = {true: &"SEQ_SE_FLD_173", false: &"SEQ_SE_FLD_171"}
const LAND: float = 1816.0 ## and up to where it dies down as soon as one stands.

var _melody: PackedByteArray ## Its tracks, and the heights between which it comes in.
var _loud: int = 0
var _wind := Wind.NONE
var _whistle: StringName
var _dying: int = 0
var _heights: Array[float] = []
var _was_at: float = 0.0


func _init() -> void:
	_rows = [[3, 2, 1, 8], [5, 4, 0, SILENT], [8, 7, 6, 9], [10, 9, 0, SILENT], [11, 13, 12, 7]]


func enter() -> void:
	super()
	things[SHIP].play(0, true)
	_melody = field.files.member(_archive(), 0)


func _archive() -> StringName:
	return &"skyarrow_bridge"


func _set_off(index: int) -> void:
	super(index)
	if index in LEADERS:
		_waits[index + 1] = 1


func step() -> void:
	super()
	_play_melody()
	_blow()


func _play_melody() -> void:
	var part: float = inverse_lerp(_melody.decode_float(4), _melody.decode_float(8), field.camera.eye.y)
	var goal: int = int(Gen4AudioEngine.VOLUME_MAX * clampf(part, 0.0, 1.0))
	_loud = move_toward(_loud, goal, STEP)
	field.put({"kind": "song_tracks", "tracks": _melody.decode_u32(0), "volume": _loud})


func _blow() -> void: ## `PassingSE_Update`
	var eye: Vector3 = field.camera.eye
	if _wind == Wind.DIES_DOWN:
		_die_down()
	if eye.z == _was_at:
		_heights.clear()
		if _wind == Wind.BLOWS and eye.z > LAND:
			_wind = Wind.DIES_DOWN
			_dying = Gen4AudioEngine.VOLUME_MAX
		return
	_heights.append(eye.y)
	if _heights.size() > HEIGHTS:
		_heights.pop_front()
	var walks: bool = field.player.form() == Gen5FieldPlayer.Form.WALK
	var side: float = (eye.z - BORDERS[walks]) * (_was_at - BORDERS[walks])
	if side < 0.0 and _heights[0] - eye.y >= FALL:
		_whistle = WINDS[walks]
		field.sound(_whistle)
		_wind = Wind.BLOWS
	_was_at = eye.z


func _die_down() -> void:
	_dying -= STEP
	if _dying < 0:
		field.put({"kind": "stop_sound", "id": _whistle})
		_wind = Wind.NONE
	else:
		field.put({"kind": "adjust_sound", "id": _whistle, "volume": _dying})
