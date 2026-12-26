class_name Gen4PalPadFirst
extends Gen4PalPadPage

## The Pal Pad as Diamond and Pearl have it (`overlay55`): the pages follow each other without a pause, the menu
## forgets where its cursor was, and a code is typed on the naming screen.

const TITLE_COLOUR: int = 14
const TITLE_SHADOW := Color8(24 * 255 / 31, 22 * 255 / 31, 20 * 255 / 31)
const FADE_STEPS: int = 6


func set_up() -> void:
	super()
	top.colours.set_colour(int(shape["text_row"]) * Gen4Palette.ROW + TITLE_COLOUR, TITLE_SHADOW)


func title(entry: int, slots: Dictionary = {}) -> void: ## All of it at once.
	var inks: Vector2i = shape["title_ink"]
	_title.fill(0)
	_title.colours(inks.x, inks.y, 0)
	_title.write(Gen4Font.of(data, Gen4Font.MESSAGE), text(entry, slots), 0, 4)


func dated(friend: int) -> Dictionary:
	return super(friend).merged({2: Gen4SummaryText.padded(friends.value(friend, "day"), 2)}, true)


func shade(from: int, to: int, steps: int = FADE_STEPS) -> void:
	fade(from, to, steps)
	await _still()


func _after(_at: Choice) -> Choice:
	return Choice.ROSTER


func _roster() -> void:
	await Gen4PalPadFirstRoster.new(self).run()


func _ask_code() -> int: ## Nothing typed is a code of zeros.
	return int((await visit(Gen4NamingPage.new(data, state, Gen4NamingPage.Kind.CODE))).get("name", ""))


func _own_code() -> void: ## Left without a sound.
	_tell_own_code()
	await clock.until(func() -> bool: return pad.hit(PokeButton.A) or pad.hit(PokeButton.B))
	wipe_page()
