class_name Gen4FieldUnderground
extends RefCounted
## The way from Sinnoh's surface into the Underground and up again (`FieldTask_MapChangeToUnderground`,
## `FieldTask_MapChangeFromUnderground`): the hole opens anywhere in the open, once the game was saved.

const TEXTS: Dictionary[StringName, int] = {&"diamond": 207, &"platinum": 221}
const LAUNCHES: int = 124 ## Its line about the wireless communications.
const SAVE_SCRIPT: int = 2005
const HUSH: int = 30 ## Frames the song takes to go.
const SURFACE: String = "special" ## The place come back to.
const HALVES: Array[int] = [8, 23] ## Squares into a block of the tunnels, which stands for two of the surface.

var _field: Gen4Field


func _init(field: Gen4Field) -> void:
	_field = field


## `MapChangeUndergroundContext_New`: the square of the tunnels under one of the surface.
static func under(x: int, z: int) -> Vector2i:
	var half := Vector2i(x / Gen4Matrix.BLOCK - 1, z / Gen4Matrix.BLOCK - 6)
	return Vector2i((half.x / 2 + 1) * Gen4Matrix.BLOCK + HALVES[half.x % 2], (half.y / 2 + 3) * Gen4Matrix.BLOCK + HALVES[half.y % 2])


func set_out() -> void:
	await _field.ask({"kind": "say", "text": _field.data.gen4_text(TEXTS[_field.family])[LAUNCHES]})
	var yes: Variant = await _field.ask({"kind": "yes_no"})
	_field.put({"kind": "close_box"})
	if yes != 1:
		return
	_field.put({"kind": "save_info", "map": _field.map})
	_field.scripts.stored = 0
	_field.run_script(SAVE_SCRIPT)
	_field.scripts.after = _once_saved


func _once_saved() -> void:
	_field.put({"kind": "close_save_info"})
	if _field.scripts.stored != 0:
		_field.run_task(_go_down)


func _go_down() -> void:
	var from: Dictionary = _field.here()
	from.way = Gen4Object.Way.SOUTH
	_field.places.remember(SURFACE, from)
	var to: Vector2i = under(from.x, from.z)
	await _travel(Gen4FieldPlaces.place(Gen4Underground.MAP, Gen4FieldPlaces.NO_WARP, to.x, to.y, Gen4Object.Way.SOUTH), &"sink", &"land")
	_field.state.set_flag(Gen4Underground.ENTERED, true)
	Gen4FieldRecords.score(_field.state, _field.family, Gen4Underground.Score.ENTERED)
	await _field.ask({"kind": "underground_map", "on": true})


func go_up() -> void:
	await _field.ask({"kind": "underground_map", "on": false})
	await _travel(_field.places.recall(SURFACE), &"rise", &"emerge")
	_field.ambience.listen()


func _travel(to: Dictionary, out: StringName, into: StringName) -> void:
	_field.music.ride_bicycle(false)
	_field.music.leave_for(_field.song_of(to.map), HUSH)
	await _field.ask({"kind": "underground_way", "how": out})
	_field.player.change(Gen4FieldPlayer.Ride.WALK)
	await _field.change_map(to)
	while _field.music.fading():
		await _field.ticked
	_field.play_music()
	await _field.ask({"kind": "underground_way", "how": into})
