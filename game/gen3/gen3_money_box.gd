class_name Gen3MoneyBox
extends RefCounted # `money.c`'s window with the player's money, and amounts as each engine prints them.

const AREAS: Dictionary = {&"ruby": Rect2i(1, 1, 12, 2), &"firered": Rect2i(1, 1, 8, 3), &"emerald": Rect2i(1, 1, 10, 2)}
const LABEL_AT := Vector2i(-5, -5) # Its sprite's corner over the frame.
const DIGITS: int = 6


static func amount(screen: Gen3MenuScreen, money: int) -> String: # `PrintMoneyAmount`'s text, padded to six digits where it starts at the left.
	var number: String = str(money)
	if screen.engine == &"ruby":
		return "¥" + number
	return "<UNK_SPACER>".repeat(DIGITS - number.length()) + screen.words("yen", {1: number})


static func open(screen: Gen3MenuScreen) -> void:
	var area: Rect2i = AREAS[screen.engine]
	var window: Gen3MenuWindow = screen.open(&"money", area, &"std" if screen.engine == &"firered" else &"user", &"menu" if screen.engine == &"firered" else &"text")
	var money: String = amount(screen, screen.events.bag.money)
	if screen.engine == &"firered":
		window.text(Vector2i.ZERO, screen.words("money"))
		window.text_right(Vector2i(64, 12), money, window.ink, Gen3Font.SMALL)
		return
	var assets: Gen3Assets = screen.data.gen3_assets(&"bag_ui")
	window.picture(Gen3Canvas.tiles(assets.bytes("money_label"), Gen3Canvas.colors(assets.bytes("money_palette")), 4), LABEL_AT)
	if screen.engine == &"emerald":
		window.text(Vector2i(38, 1), money)
	else:
		window.text_right(Vector2i(area.size.x * 8, 0), money)
