class_name Gen4BattleSkin
extends RefCounted

## What [Gen4BattleSubScreen] writes with, how its buttons go down and what they sound like: Generation 4's here,
## and another's in a class of its own.

const MESSAGE_ROW: int = 15

var rise: int = 0 ## HeartGold writes on its buttons a pixel higher.
var press: Array[Gen4BattleSubScreen.Look] = [Gen4BattleSubScreen.Look.DOWN, Gen4BattleSubScreen.Look.LOW, Gen4BattleSubScreen.Look.UP] ## A pressed button's, step by step.
var pace: int = 10 ## Of the fades.
var names := Vector3i(7, 8, 9) ## On a button.
var plain := Vector3i(1, 2, 0)
var white := Vector3i(15, 14, 0)
var page: Gen4Page
var speed: int
var _frame: int


func _init(over: Gen4Page, state: Gen4State) -> void:
	page = over
	speed = int(state.options.get("text_speed", 1))
	_frame = int(state.options.get("frame", 0))
	_prepare()


func _prepare() -> void:
	rise = 1 if Gen4Layout.family(page.data.id) == &"heartgold" else 0
	speed = Gen4Printer.SPEEDS[clampi(speed, 0, 2)]
	page.bottom.colours.load(page.files, &"font", Gen4BattleSkin.font_member(page.data) + 1, MESSAGE_ROW, 1)


static func font_member(data: GameData) -> int:
	return Gen4Font.TEXT_COLOURS.get(Gen4Layout.family(data.id), Gen4Font.TEXT_COLOURS_ELSEWHERE)


func letters(font: int) -> Gen4Font:
	return Gen4Font.of(page.data, font)


func cursor(row: int) -> Gen4BattleCursor:
	return Gen4BattleCursor.new(page, row, 1, 0)


func sound_of(_back: bool) -> StringName: ## [param back]: of the button that leaves.
	return &"SEQ_SE_DP_DECIDE"


func message(area: Rect2i) -> Gen4Window: ## Empty, with its frame, [param area] in tiles.
	var out: Gen4Window = page.bottom.window(Gen4BattleSubScreen.Layer.MESSAGES, area, MESSAGE_ROW)
	out.fill(Gen4Font.PAPER)
	out.frame(page.data, Gen4Window.Frame.MESSAGE, _frame)
	return out


func printer(window: Gen4Window, text: String) -> Gen4Printer:
	var out := Gen4Printer.new(window, letters(Gen4Font.MESSAGE), text)
	out.speed = speed
	return out
