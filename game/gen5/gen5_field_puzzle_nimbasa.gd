class_name Gen5FieldPuzzleNimbasa
extends Gen5FieldPuzzle
## Nimbasa's Gym in Black 2 and White 2, a stage in the dark: each model beaten clears the fog up to the next one, gives
## the song a voice and lights more of the show, and the public's cameras flash around the player.

const SONG: StringName = &"SEQ_BGM_ERECTRIC_GYM_01"
const RUNWAY := Vector3(256, 0, 256)
const ENTRY := Vector3(256, 0, 768)
const LAMPS: Array[int] = [4, 5, 6] ## Things: one for each model beaten,
const SHOWS: Array[int] = [16, 17] ## what goes on behind the first two,
const FINALE: int = 18
const SCREENS: Array[int] = [7, 8, 9] ## and what the great screen shows: nothing much, him or her.
const PUBLIC: Array[int] = [19, 20]
const BEAT: int = 21 ## In time with the music.
const FLASHES: Array[Array] = [[10, 11, 12], [13, 14, 15]]
const FLASHES_AT_ONCE: Array[int] = [3, 2, 1, 3, 2, 3, 1, 3, 2] ## In turn.
const SIDES: Array[Rect2i] = [Rect2i(-112, -109, 40, 194), Rect2i(70, -109, 40, 192)] ## Beside the player, in units.
const FLASH_HEIGHT: int = 85
const FLASH_ROWS := Vector2i(160, 900)
const FLASH_WAITS: Array[int] = [0, 5, 4]
const FLASH_SOUND: StringName = &"SEQ_SE_GYM_E02"
const CHEERS: Dictionary[int, StringName] = {1: &"SEQ_SE_GYM_E01", 2: &"SEQ_SE_GYM_E04"}
const SPOTLIGHT_SOUND: StringName = &"SEQ_SE_GYM_E03"
const FOG_STAGES: Array[Vector4i] = [ ## From one row to another, and the fog's offset there.
	Vector4i(968, 872, 0x7F8A, 0x7F6F), Vector4i(872, 632, 0x7FB4, 0x7F6F), Vector4i(632, 392, 0x7FAF, 0x7F6F),
]
const FOG_SLOPE: int = 9
const FOG_DEPTH: int = 0x68 ## Of its farther half.
const FADE: int = 60
const FULL: int = 31

var _spotlights: Dictionary[int, Gen5Actor] = {} ## Things and whom they follow.
var _cheer: int = 0
var _wait: int = 0
var _flashes: int = 0
var _dark: int = FOG_DEPTH


func enter() -> void:
	lay(&"gym_elec")
	for thing: Gen5Thing in things:
		thing.at = RUNWAY
		thing.shown = false
	things[LAMPS[0]].at = ENTRY
	things[PUBLIC[0]].at = ENTRY
	things[BEAT].shown = true
	things[BEAT].play_all(true)
	things[SCREENS[0]].shown = true
	_apply()
	gym_elec_set_stage([0])


func gimmick_set_nimbasa_gym(values: PackedInt32Array) -> void:
	kept["progress"] = values[0]


func gym_elec_reapply_progress(_values: PackedInt32Array) -> void:
	_apply()


func _progress() -> int:
	return int(kept.get("progress", 0))


func _apply() -> void:
	var beaten: int = mini(_progress(), LAMPS.size())
	for index: int in beaten:
		things[LAMPS[index]].shown = true
		things[LAMPS[index]].rest(true)
	for index: int in mini(beaten, SHOWS.size()):
		_light(SHOWS[index], true)
	if beaten == LAMPS.size():
		_show_on_screen(_progress() > beaten)
	if _progress() > beaten:
		_light(FINALE, true)
	if beaten == 0:
		sing(SONG, {1: false, 2: false})
	elif beaten < LAMPS.size():
		sing(SONG, {1: true} if beaten == 1 else {1: true, 2: true})
	_thicken()


func _light(index: int, again: bool) -> void:
	things[index].shown = true
	things[index].play_all(again)


func _show_on_screen(player: bool) -> void:
	for index: int in SCREENS:
		things[index].shown = false
	_light(SCREENS[1 + field.state.gender if player else 0], true)


func _fade_in(index: int) -> void:
	things[index].alpha = 0
	_light(index, true)
	for frame: int in FADE + 1:
		await field.passed
		things[index].alpha = FULL * frame / FADE


func gym_elec_set_progress(values: PackedInt32Array) -> void:
	kept["progress"] = values[0]
	var beaten: int = values[0]
	if beaten < 1 or beaten > LAMPS.size():
		return
	if beaten <= SHOWS.size():
		Gen5ScriptSounds.voice(field, beaten, true)
		_fade_in(SHOWS[beaten - 1])
	for frame: int in FADE + 1:
		_dark = FOG_DEPTH - FOG_DEPTH * frame / FADE
		_thicken(beaten - 1)
		await field.passed
	_light(LAMPS[beaten - 1], false)
	_dark = FOG_DEPTH
	_thicken()


func _thicken(stage: int = _progress()) -> void: ## The fog of that stage, thicker the farther in the camera looks.
	if stage >= FOG_STAGES.size():
		haze = {}
		return
	var over: Vector4i = FOG_STAGES[stage]
	var offset: int = over.z - (over.x - int(field.camera.target.z)) * (over.z - over.w) / (over.x - over.y)
	var table_of := PackedByteArray()
	table_of.resize(32)
	for index: int in range(16, 32):
		table_of[index] = _dark
	haze = {"offset": clampi(offset, 0, 0x7FFF), "slope": FOG_SLOPE, "table": table_of, "colour": Color.BLACK}


func gym_elec_set_follower(values: PackedInt32Array) -> void: ## Whether on, whom and which spotlight.
	if values[0] == 0:
		things[values[2]].shown = false
		_spotlights.erase(values[2])
		return
	field.sound(SPOTLIGHT_SOUND)
	if not _spotlights.has(values[2]):
		_spotlights[values[2]] = field.crowd.find(values[1]) as Gen5Actor
		things[values[2]].shown = true


func gym_elec_set_stage(values: PackedInt32Array) -> void: ## 0 to 2 the public, 3 and 4 the screen, 5 and 6 the finale.
	match values[0]:
		0, 1, 2:
			_let_cheer(values[0])
		3, 4:
			_show_on_screen(values[0] == 4)
		5:
			_fade_in(FINALE)
		6:
			_light(FINALE, true)


func _let_cheer(how: int) -> void:
	if how == 0 and _cheer == 2:
		field.put({"kind": "stop_sound", "id": CHEERS[2]})
	elif how > 0:
		field.sound(CHEERS[how])
	_cheer = how
	_wait = 0
	for index: int in PUBLIC:
		things[index].shown = true
		for motion: Gen5Thing.Motion in things[index].motions:
			motion.on = false
		things[index].play(how, true)


func step() -> void:
	super()
	for index: int in _spotlights:
		if _spotlights[index] != null:
			things[index].at = where(_spotlights[index])
	if not haze.is_empty() and _dark == FOG_DEPTH:
		_thicken()
	for group: Array in FLASHES:
		for index: int in group:
			things[index].shown = things[index].going(0)
	if _cheer > 0:
		_wait -= 1
		if _wait < 0:
			_wait = randi_range(1, 4) + FLASH_WAITS[_cheer]
			_flash()


func _flash() -> void:
	for group: Array in FLASHES:
		if group.any(func(index: int) -> bool: return things[index].going(0)):
			continue
		var count: int = FLASHES_AT_ONCE[_flashes % FLASHES_AT_ONCE.size()]
		_flashes += 1
		field.sound(FLASH_SOUND)
		for which: int in count:
			var side: Rect2i = SIDES[which % SIDES.size()]
			var at: Vector3 = where(body()) + Vector3(side.position.x + randi() % side.size.x, 0, side.position.y + randi() % side.size.y)
			things[group[which]].at = Vector3(at.x, FLASH_HEIGHT, clampf(at.z, FLASH_ROWS.x, FLASH_ROWS.y))
			_light(group[which], false)
		return
