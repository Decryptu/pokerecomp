class_name Gen5BattleSkin
extends Gen4BattleSkin

## How Generation 5's battles dress the party and the bag (`select_app_tool.c`): their buttons only change colour, and
## everything goes by sixtieths of a second.

const PRESSED: int = 5 ## Ticks a button stays down,
const LET_GO: int = 2 ## and up before anything follows.


func _prepare() -> void:
	rise = 1
	pace = 1
	press.assign(range(PRESSED + LET_GO).map(func(tick: int) -> int: return Gen4BattleSubScreen.Look.DOWN if tick < PRESSED else Gen4BattleSubScreen.Look.UP))
	names = white
	plain = Vector3i(8, 9, 0)
	speed = clampi(speed, 0, Gen5Printer.FAST)


func letters(_font: int) -> Gen4Font:
	return Gen5Font.of(page.data)


func cursor(row: int) -> Gen4BattleCursor:
	return Gen5BattleCursor.new(page, row, 1, 0)


func sound_of(back: bool) -> StringName:
	return &"SEQ_SE_CANCEL2" if back else &"SEQ_SE_DECIDE2"


func message(area: Rect2i) -> Gen4Window:
	var out: Gen5Window = Gen5Window.open(page.bottom, page.data, Gen4BattleSubScreen.Layer.MESSAGES, area)
	out.fill(Gen4Font.PAPER)
	out.dress_up(page.data, Gen5Window.Edge.SYSTEM)
	return out


func printer(window: Gen4Window, text: String) -> Gen4Printer:
	window.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	var out := Gen5Printer.new(window, letters(Gen4Font.MESSAGE), text)
	out.speed = speed
	return out
