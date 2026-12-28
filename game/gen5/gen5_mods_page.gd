class_name Gen5ModsPage
extends Gen4ModsPage
## The mods' pages and the field moves that an item stands for, in Unova's windows.

const CLICK: StringName = &"SEQ_SE_SELECT1"


func _dress() -> void:
	top.sprite_colours.put(Gen5Pics.icon_colours(data))
	_title = Gen5Window.open(top, data, 1, TITLE)
	var window: Gen5Window = Gen5Window.open(top, data, 1, AREA)
	window.dress_up(data, Gen5Window.Edge.SYSTEM)
	_window = window


func _font() -> Gen4Font:
	return Gen5Font.of(data)


func _made_list(shown: Array, count: int, place: Vector2i) -> Gen4List:
	return Gen5List.new(_window, _font(), shown, count, place)


func _put_icon(species: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = top.sprite(Gen5Pics.icon(data, species), 0, at)
	out.row = Gen5Pics.icon_row(data, species)
	return out


func _click() -> void:
	sound(CLICK)
