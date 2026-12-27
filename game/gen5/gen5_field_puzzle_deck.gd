class_name Gen5FieldPuzzleDeck
extends Gen5FieldPuzzle
## The Plasma Frigate's deck in Black 2 and White 2: its two hatches, of which the one at the bow is open in the one
## game and the one at the stern in the other.

const ARCHIVE: StringName = &"gimmick_plasma_frigate_deck"
const BOW := Vector3(296, 0, 312)
const STERN := Vector3(296, 0, 664)


func enter() -> void:
	lay(ARCHIVE)
	var ahead: int = int(field.data.id == RomRegistry.WHITE2)
	place(ahead, BOW)
	place(1 - ahead, STERN).turn = Basis(Vector3.UP, PI)
