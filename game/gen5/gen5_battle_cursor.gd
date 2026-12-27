class_name Gen5BattleCursor
extends Gen4BattleCursor

## The four corners in Generation 5's battles, the same around a button of the panel, of the party or of the bag.

const COLOURS: int = 4 ## Their row in the file.
const SEQUENCES: Array[int] = [0, 2, 1, 3]


func _init(page: Gen4Page, row: int, priority: int, order: int) -> void:
	super(page, row, priority, order)
	inset = 0
	_moves = &"SEQ_SE_SELECT1"


func _open(row: int) -> Gen4Cells:
	var sequel: bool = Gen5Layout.family(_page.data.id) == Gen5Layout.SECOND
	var member := func(number: int) -> PackedByteArray: return _page.files.unpacked(ARCHIVE, Gen5Arena.member(sequel, number))
	_page.bottom.sprite_colours.put(Nds2d.palette(member.call(Gen5PanelArt.CELL_COLOURS)), row * Gen4Palette.ROW, Gen4Palette.ROW, COLOURS * Gen4Palette.ROW)
	return Gen4Cells.from_bytes(member.call(Gen5PanelArt.CORNERS.x), member.call(Gen5PanelArt.CORNERS.y), member.call(Gen5PanelArt.CORNERS.z))


func _sequence(corner: int) -> int:
	return SEQUENCES[corner]
