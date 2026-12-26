class_name Gen4PoketchPokemonHistory
extends Gen4PoketchApp
## `pokemon_history`: the last twelve Pokémon caught, hatched, evolved or traded for, which cry when touched.

const FIRST := Vector2i(48, 48)
const APART := Vector2i(40, 48)
const ACROSS: int = 4
const AREA := Vector2i(48, 36)
const STILL: int = 4


func open() -> void:
	plain(PAPER)
	var title: Gen4Window = text_box(Rect2i(2, 2, 24, 2))
	title.write_centred(font(), text(Bank.HISTORY, 0))
	colour_icons()
	var list: Array = record.history()
	for index: int in list.size():
		icon(int(list[index][0]), int(list[index][1]), false, STILL, _place(index), Gen4PoketchRecord.HISTORY - index)
	for index: int in range(Gen4PoketchRecord.HISTORY - 1, -1, -1):
		var corner: Vector2i = _place(index) - AREA / 2
		buttons.add(corner.x, corner.y, corner.x + AREA.x, corner.y + AREA.y)


static func _place(index: int) -> Vector2i:
	return FIRST + Vector2i(index % ACROSS, index / ACROSS) * APART


func step() -> void:
	if not buttons.took(Gen4PoketchButtons.Event.TOUCH):
		return
	var touched: int = Gen4PoketchRecord.HISTORY - 1 - buttons.button
	if touched < record.history().size():
		cry(int(record.history()[touched][0]), int(record.history()[touched][1]))
