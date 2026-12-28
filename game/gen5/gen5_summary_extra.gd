class_name Gen5SummaryExtra
extends Gen4SummaryExtra
## The mods' pages of Unova's summary.


func _init(game_data: GameData, of: Dictionary, first: int = 0) -> void:
	turn_sound = &"SEQ_SE_SELECT1"
	_leave_sound = &"SEQ_SE_CANCEL1"
	super(game_data, of, first)


func _opened(surface: Gen4Surface, area: Rect2i, framed: bool = false) -> Gen4Window:
	var out: Gen5Window = Gen5Window.open(surface, data, 1, area)
	if framed:
		out.dress_up(data, Gen5Window.Edge.SYSTEM)
	return out


func _font() -> Gen4Font:
	return Gen5Font.of(data)
