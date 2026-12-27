class_name Gen5FieldPuzzleLeagueCenter
extends Gen5FieldPuzzle
## The middle of the League when the player of Black 2 and White 2 has become its Champion: fireworks in the night, seen
## on a strip of the screen, whose noise dies away as the Elite Four come.

const ARCHIVE: StringName = &"gimmick"
const PLACE := Vector3(512, 768, -256)
const DUSK: int = 11 | 11 << 5 | 16 << 10
const LOUD: int = 127
const QUIETER: int = 2 ## A frame.


func enter() -> void:
	lay(ARCHIVE)
	place(0, PLACE)
	glow = DUSK
	await field.passed
	narrow()


func plugin14_start_league_center_animations(_values: PackedInt32Array) -> void:
	things[0].play_all(true)


func plugin14_fade_out_sequence(values: PackedInt32Array) -> void: ## A sound.
	_die_away(values[0])


func _die_away(sound: int) -> void:
	for volume: int in range(LOUD, 0, -QUIETER):
		field.put({"kind": "adjust_sound", "id": sound, "volume": volume})
		await field.passed
	field.put({"kind": "stop_sound", "id": sound})
