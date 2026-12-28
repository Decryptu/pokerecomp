class_name Gen5Notice
extends Gen4PlaceName
## A mod's notice over the field in Unova, which comes and goes as [method Gen4PlaceName.tell] says.

const OVER: int = 2 ## The background it lies on.


func _note_font() -> Gen4Font:
	return Gen5Font.of(_page.data)


func _note_window(area: Rect2i) -> Gen4Window:
	var out: Gen5Window = Gen5Window.open(_page.top, _page.data, OVER, area)
	out.fill(Gen4Font.PAPER)
	out.dress_up(_page.data, Gen5Window.Edge.SYSTEM)
	return out


func _note_icon(species: int) -> Gen4Sprite:
	_page.top.sprite_colours.put(Gen5Pics.icon_colours(_page.data), ICON_ROW * Gen4Palette.ROW)
	var out: Gen4Sprite = _page.top.sprite(Gen5Pics.icon(_page.data, species), 0, ICON_AT, 0, 0)
	out.row = ICON_ROW + Gen5Pics.icon_row(_page.data, species)
	return out
