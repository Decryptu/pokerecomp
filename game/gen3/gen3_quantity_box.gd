class_name Gen3QuantityBox
extends RefCounted # `AdjustQuantityAccordingToDPadInput` in a window of its page's: how many to toss, store, sell or buy.

const ARROWS: Dictionary = {true: Vector2i(152, 72), false: Vector2i(212, 120)} # FireRed's, beside a box with a price or without.
const MONEY: int = 52 # From FireRed's count to its price.

var number: int = 1
var most: int
var price: int # One item's, or -1 in a box with no price.
var _digits: int
var _left: int
var _quiet: bool
var _screen: Gen3MenuScreen
var _window: Gen3MenuWindow
var _then: Callable


func _init(screen: Gen3MenuScreen, area: Rect2i, settings: Dictionary, chosen: Callable) -> void: # Settings: `most`, `price`, `digits`, `left` (FireRed's margin), `quiet` (Ruby's mart answers without a sound). [param chosen] gets the number, 0 for B.
	_screen = screen
	most = int(settings["most"])
	price = int(settings.get("price", -1))
	_digits = int(settings.get("digits", 2))
	_left = int(settings.get("left", 4))
	_quiet = bool(settings.get("quiet", false))
	_then = chosen
	_window = screen.open(&"count", area)
	_print()
	screen.task(_run)


func _run() -> void:
	if PokeButton.A in _screen.pressed or PokeButton.B in _screen.pressed:
		_answer(number if PokeButton.A in _screen.pressed else 0)
		return
	var next: int = stepped(number, most, _screen.repeated)
	if next != number:
		_screen.sound("select")
		number = next
		_print()


func _answer(chosen: int) -> void:
	var page: Gen3MenuScreen = _screen
	var then: Callable = _then
	_screen = null
	_then = Callable()
	if not _quiet:
		page.sound("select")
	page.close(&"count")
	page.task(Callable())
	then.call(chosen)


static func stepped(from: int, most_of: int, keys: Array[int]) -> int: # One up or down with a wrap, ten right or left without.
	if PokeButton.UP in keys:
		return from + 1 if from < most_of else 1
	if PokeButton.DOWN in keys:
		return from - 1 if from > 1 else most_of
	if PokeButton.RIGHT in keys:
		return mini(from + 10, most_of)
	return maxi(from - 10, 1) if PokeButton.LEFT in keys else from


func _print() -> void:
	_window.clear()
	var money: String = Gen3MoneyBox.amount(_screen, price * number) if price >= 0 else ""
	var count: String = ("%0" + str(_digits) + "d") % number
	match _screen.engine:
		&"ruby":
			_window.text(Vector2i.ZERO, "×")
			_window.text_right(Vector2i(24 if _digits == 3 else 18, 0), str(number))
			_window.text_right(Vector2i(_window.area.size.x * 8, 0), money)
		&"emerald" when price < 0: _window.text_centered(Vector2i(0, 2), 40, _screen.words("times", {1: count}))
		&"emerald":
			_window.text(Vector2i(0, 1), _screen.words("times", {1: count}))
			_window.text(Vector2i(38, 1), money)
		&"firered":
			_window.text(Vector2i(_left, 10), _screen.words("times", {1: count}), _window.ink, Gen3Font.SMALL)
			_window.text(Vector2i(_left + MONEY, 10), money, _window.ink, Gen3Font.SMALL)


func draw_arrows(canvas: Gen3Canvas) -> void: # `CreateArrowPair_QuantitySelect`, only FireRed's.
	if _screen == null or _screen.engine != &"firered" or most == 1:
		return
	var assets: Gen3Assets = _screen.data.gen3_assets(&"bag_ui")
	var at: Vector2i = ARROWS[price >= 0]
	canvas.draw(Gen3BagView.arrow_image(assets, "up"), at + Vector2i(-8, -8))
	canvas.draw(Gen3BagView.arrow_image(assets, "down"), at + Vector2i(-8, 24))
