class_name Gen4HeartGoldPokedexView
extends RefCounted

## One of the pages behind an entry of Johto's Pokédex, opened by [Gen4HeartGoldPokedexDetails].

const LIT: int = 4 ## Steps a pressed button is lit for.

var asked: StringName = &"" ## `&"again"` to be opened anew, `&"grid"`, or `&"compare"` and `&"forms"` for one another.
var top: Gen4HeartGoldPokedexArt
var bottom: Gen4HeartGoldPokedexArt
var data: GameData
var state: Gen4State
var species: int = 0
var _sound: Callable
var _button: Array = [] ## Of the lit one its layer, its tiles, the row to go back to and what comes then.
var _left: int = 0


func _init(page: Gen4HeartGoldPokedexPage) -> void:
	top = page.upper
	bottom = page.lower
	data = page.data
	state = page.state
	species = page.order.current()
	_sound = page.sound


func open() -> void: ## On two empty screens that have their colours.
	pass


func step(_pad: Gen4Pad) -> void:
	pass


func chosen(by_pen: bool) -> void: ## The sound of it.
	_sound.call(&"SEQ_SE_GS_ZKN04" if by_pen else &"SEQ_SE_GS_ZKN03")


func light(number: int, area: Rect2i, rows: Vector2i, then: Callable = Callable()) -> void: ## `ov18_021EDB68`: [param rows] lit and at rest.
	bottom.surface.layer(number).repaint(area, rows.x)
	_button = [number, area, rows.y, then]
	_left = LIT


func lit() -> bool: ## Whether a button still is, which nothing else goes on with.
	if _left == 0:
		return false
	_left -= 1
	if _left == 0:
		bottom.surface.layer(_button[0]).repaint(_button[1], _button[2])
		var then: Callable = _button[3]
		_button = [] # It holds whoever holds this.
		if then.is_valid():
			then.call()
	return true
