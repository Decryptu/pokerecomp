class_name Gen5FieldPuzzleDeck
extends Gen5FieldPuzzle
## The Plasma Frigate's deck: two hatches, the one at the bow open in Black 2 and the one at the stern in White 2.

const ARCHIVE: StringName = &"gimmick_plasma_frigate_deck"
const BOW := Vector3(296, 0, 312)
const STERN := Vector3(296, 0, 664)


func enter() -> void:
	lay(ARCHIVE)
	var ahead: int = int(field.data.id == RomRegistry.WHITE2)
	place(ahead, BOW)
	place(1 - ahead, STERN).turn = Basis(Vector3.UP, PI)
