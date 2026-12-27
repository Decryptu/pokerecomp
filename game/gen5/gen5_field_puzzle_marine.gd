class_name Gen5FieldPuzzleMarine
extends Gen5FieldPuzzle
## The Marine Tube: what swims around it, each on its round. Its other two sets of swimmers never come up on the cartridge either.

const ARCHIVE: StringName = &"gimmick_expobj_marinetube"
const FILES_THERE: int = 29
const SWIMMERS: Array[Array] = [ ## Model, texture, motions, and how far along the tube.
	[0, 0, [1], 1792], [0, 2, [3], 768], [4, 4, [5], 1792], [6, 6, [7], 768],
	[11, 11, [12], 2304], [13, 13, [14], 768], [15, 15, [16, 17], 2304], [18, 18, [19, 20], 768],
]
const MIDDLE: float = 256.0


func enter() -> void:
	var files: Array = range(FILES_THERE).map(func(member: int) -> Array: return [ARCHIVE, member])
	for row: Array in SWIMMERS:
		var thing := Gen5Thing.from(field.files, {"files": files}, [row[0], 0, row[1], row[2].map(func(file: int) -> Array: return [file, 0])])
		thing.at = Vector3(MIDDLE, 0.0, row[3])
		for motion: int in thing.motions.size():
			thing.play(motion, true)
		things.append(thing)
