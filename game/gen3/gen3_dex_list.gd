class_name Gen3DexList
extends Gen3DexPage # The Hoenn games' wheel of species, for the whole Pokédex or a search's results.

const LAYOUTS: Dictionary = { # Scrollbar x, the labels as `[x, y, first tile]`, seen and owned words, their digits, and the start menu's cursor.
	&"ruby": {
		"scrollbar": 234, "label": Vector2i(64, 32), "labels": [[16, 138, 32], [48, 138, 128], [16, 158, 96], [48, 158, 64]],
		"words": [[32, 40, 160], [32, 72, 192]], "digits": Vector3i(28, 6, 224), "menu": [Vector2i(140, 96), Vector2i(140, 80)],
	},
	&"emerald": {
		"scrollbar": 230, "label": Vector2i(32, 16), "labels": [[16, 120, 48], [48, 120, 56], [16, 144, 32], [48, 144, 40]],
		"words": [[32, 40, 64], [32, 72, 96]], "digits": Vector3i(24, 8, 128), "menu": [Vector2i(136, 96), Vector2i(136, 80)],
	},
}
const NATIONAL_WORDS: Array[Array] = [[32, 40, 64], [32, 76, 96]] # Emerald's, with both Pokédexes counted beneath.
const NATIONAL_LINES: Array[Array] = [[17, 45, 160, 0], [17, 55, 168, 1], [17, 81, 160, 2], [17, 91, 168, 3]]
const NATIONAL_DIGITS := Vector3i(40, 8, 176)
const SPEEDS: Dictionary = {&"ruby": [2, 4, 8, 16, 32], &"emerald": [4, 8, 16, 32]} # `sScrollMonIncrements`, in 256ths of a turn a frame.
const SPEED_LIMIT: int = 12
const TURN: int = 32 # Between two pictures on the wheel.
const ROW: int = 16
const PAGE: int = 7
const TOP: int = 64
const BOTTOM: int = 48
const CENTER := Vector2i(96, 80)
const MENU_ROWS: Array[int] = [4, 5]
const MENU_HEIGHTS: Array[int] = [80, 96]
const ENTRY := Vector2i(48, 56)

var results: bool = false
var national: bool
var order: Gen3Dex.Order
var entries: Array[int] = []
var selected: int = 0
var rotation: int = TOP
var _kept: Dictionary = {} # The full list's place while search results show.
var _speed: int = 0
var _direction: int = 0
var _angle: int = 0 # What the wheel still has to turn.
var _menu: int = -1
var _menu_y: int = 0
var _glide := Vector2i(-1, -1)
var _colors: PackedInt32Array


func _init(owner: Gen3DexScreen) -> void:
	super(owner)
	national = dex.national_enabled() and bool(_events.dex_view["national"])
	order = _events.dex_view["order"] as Gen3Dex.Order
	entries = dex.entries(national, order)


func current() -> int:
	return entries[selected] if selected < entries.size() else 0


func show_results(found: Array[int], in_national: bool) -> void:
	_kept = {"entries": entries, "selected": selected, "rotation": rotation, "national": national}
	entries = found
	national = in_national
	selected = 0
	rotation = TOP
	results = true


func leave_results() -> void:
	for key: String in _kept:
		set(key, _kept[key])
	results = false


func relist(in_national: bool, new_order: Gen3Dex.Order) -> void:
	national = in_national
	order = new_order
	_events.dex_view = {"national": national, "order": order}
	entries = dex.entries(national, order)
	selected = 0
	rotation = TOP


func arrive() -> void: # Back from another page.
	_glide = Vector2i(-1, -1)


func animate() -> void:
	if _menu >= 0:
		_menu_y = mini(_menu_y + 8, MENU_HEIGHTS[int(results)])
	else:
		_menu_y = maxi(_menu_y - 8, 0)


func idle() -> void:
	if _angle != 0:
		_turn_wheel()
	elif _menu >= 0:
		if _menu_y == MENU_HEIGHTS[int(results)]:
			_run_menu()
	elif _menu_y > 0:
		return
	elif screen.pressed_any([PokeButton.A]) and dex.seen(current()):
		screen.play("pin")
		_glide = CENTER
		screen.run([_glide_to_entry, screen.call_once(_open_entry)])
	elif screen.pressed_any([PokeButton.START]):
		_menu = 0
		screen.play("select")
	elif screen.pressed_any([PokeButton.SELECT]):
		screen.play("select")
		screen.play("pc_login")
		screen.run([screen.fade_out, screen.call_once(_open_search), screen.fade_in])
	elif screen.pressed_any([PokeButton.B]):
		screen.play("pc_off")
		_leave()
	else:
		_scroll()


func _open_search() -> void:
	if results:
		leave_results()
	screen.show_page(Gen3DexSearch.new(screen))


func _leave() -> void:
	if results:
		screen.run([screen.fade_out, screen.call_once(leave_results), screen.fade_in])
	else:
		screen.close()


func _scroll() -> void: # `TryDoPokedexScroll`.
	var step: int = int(PokeButton.DOWN in screen._held) - int(PokeButton.UP in screen._held)
	if step != 0 and selected + step >= 0 and selected + step < entries.size():
		selected += step
		_direction = step
		_angle = TURN * step
		screen.play("dex_scroll")
		_turn_wheel()
		return
	_speed = 0
	var jump: int = PAGE * (int(screen.pressed_any([PokeButton.RIGHT])) - int(screen.pressed_any([PokeButton.LEFT])))
	var to: int = clampi(selected + jump, 0, maxi(entries.size() - 1, 0))
	if to != selected:
		rotation += ROW * (to - selected)
		selected = to
		screen.play("dex_page")


func _turn_wheel() -> void:
	var step: int = SPEEDS[screen.engine][_speed / 4]
	_angle -= step * _direction
	rotation += step / 2 * _direction
	if _angle == 0:
		_speed = mini(_speed + 1, SPEED_LIMIT)


func _run_menu() -> void:
	var row: int = _menu + int(PokeButton.DOWN in screen._repeated) - int(PokeButton.UP in screen._repeated)
	if screen.pressed_any([PokeButton.A]):
		_choose()
	elif screen.pressed_any([PokeButton.START, PokeButton.B]):
		_close_menu()
	elif row != _menu and row >= 0 and row < MENU_ROWS[int(results)]:
		_menu = row
		screen.play("select")


func _close_menu() -> void:
	_menu = -1
	screen.play("select")


func _choose() -> void: # Back to list, its top, its bottom, then the results' way out and the Pokédex's.
	if _menu == 1:
		selected = 0
		rotation = TOP
	elif _menu == 2:
		selected = maxi(entries.size() - 1, 0)
		rotation = entries.size() * ROW + BOTTOM
	elif _menu == 3:
		screen.play("pc_off")
		_menu = -1 if results else _menu
		_leave()
		return
	elif _menu == 4:
		screen.play("pc_off")
		screen.close()
		return
	_close_menu()


func _glide_to_entry() -> bool: # `SpriteCB_MoveMonForInfoScreen`, while everything else goes dark.
	screen.fade_out()
	_glide = Vector2i(move_toward(_glide.x, ENTRY.x, 1), move_toward(_glide.y, ENTRY.y, 1))
	return _glide == ENTRY


func _open_entry() -> void:
	screen.show_page(Gen3DexEntry.new(screen, current()))


func over(canvas: Gen3Canvas) -> void:
	if _glide.x >= 0:
		canvas.draw(dex.picture(current()), _glide - Vector2i(32, 32))


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	_colors = Gen3Canvas.colors(dex.assets.bytes(screen.palette()))
	canvas.draw(map("tiles", "underlay_map", screen.palette()), Vector2i.ZERO)
	if _glide.x < 0:
		_draw_wheel(canvas)
	_draw_rows(canvas)
	canvas.draw(map("tiles", "list_map", screen.palette()), Vector2i.ZERO)
	_draw_ball(canvas)
	_draw_labels(canvas)
	if _menu_y > 0:
		_draw_menu(canvas)
	return canvas.image


func _draw_wheel(canvas: Gen3Canvas) -> void:
	for step: int in range(-2, 3):
		var angle: int = step * TURN + _angle
		if absi(angle) >= 64 or selected + step < 0 or selected + step >= entries.size():
			continue
		var height: int = Gen3Trig.sine(angle + 64) * 64 / 256
		var picture: Image = dex.picture(entries[selected + step])
		var y: int = CENTER.y + Gen3Trig.sine(angle) * 76 / 256
		canvas.draw(picture if height >= 64 else Gen3Canvas.scaled(picture, Vector2i(64, height)), Vector2i(CENTER.x - 32, y - height / 2))


func _draw_rows(canvas: Gen3Canvas) -> void:
	var ink: PackedInt32Array = screen.ink()
	for step: int in range(-6, 7):
		var index: int = selected + step
		if index < 0 or index >= entries.size():
			continue
		_draw_row(canvas, entries[index], (step + 5) * ROW - 8 + _angle / 2, ink)


func _draw_row(canvas: Gen3Canvas, species: int, y: int, ink: PackedInt32Array) -> void: # `CreateMonDexNum`, `CreateCaughtBall` and `CreateMonName`.
	var digits: String = "%03d" % dex.number(species, national)
	var ruby: bool = screen.engine == &"ruby"
	if dex.caught(species):
		canvas.draw(_sprite("ball", 1, 0, 2) if not ruby else _sprite("labels", 1, 2, 2), Vector2i(136, y))
	if ruby:
		canvas.draw(_sprite("labels", 1, 0, 2), Vector2i(144, y))
		screen.box.font.draw(canvas.image, Vector2i(152, y), digits, ink)
		screen.box.font.draw(canvas.image, Vector2i(172, y), dex.species_name(species), ink)
		return
	screen.box.font.draw(canvas.image, Vector2i(144, y + 1), "<EXTRA_SYMBOL 8>" + digits, ink, Gen3Font.NARROW)
	screen.box.font.draw(canvas.image, Vector2i(176, y + 1), dex.species_name(species), ink, Gen3Font.NARROW)


func _sprite(sheet: String, columns: int, first: int, count: int) -> Image:
	return art("%s/%d/%s" % [sheet, first, screen.palette()], func() -> Image:
		return Gen3Canvas.tiles(dex.assets.bytes(sheet), Gen3Canvas.colors(dex.assets.bytes("palette" if sheet == "sprites" else screen.palette())), columns, first, count))


func _draw_ball(canvas: Gen3Canvas) -> void: # `SpriteCB_RotatingPokeBall`: two halves, half a turn apart.
	for half: int in 2:
		var turn: int = (rotation + half * 128) & 0xFF
		var picture: Image = art("half/%d" % turn, func() -> Image: return Gen3Trig.turned(_sprite("sprites", 4, 16, 16), turn))
		var at := Vector2i(Gen3Trig.sine(turn + 128) * 40 / 256, CENTER.y + Gen3Trig.sine(turn + 64) * 40 / 256)
		canvas.draw(picture, at - Vector2i(16, 16))


func _draw_labels(canvas: Gen3Canvas) -> void:
	var layout: Dictionary = LAYOUTS[screen.engine]
	var last: int = entries.size() - 1
	if _menu_y == 0:
		var bob: int = Gen3Trig.sine(screen.clock * 8) / 64
		if selected > 0:
			canvas.draw(_sprite("sprites", 2, 1, 2), Vector2i(176, -bob))
		if selected < last:
			canvas.draw(art("arrow_down", func() -> Image:
				var out: Image = _sprite("sprites", 2, 1, 2).duplicate()
				out.flip_y()
				return out), Vector2i(176, 152 + bob))
	canvas.draw(_sprite("sprites", 1, 3, 1), Vector2i(int(layout["scrollbar"]) - 4, 16 + (selected * 120 / last if last > 0 else 0)))
	var size: Vector2i = layout["label"]
	for label: Array in layout["labels"]:
		canvas.draw(_sprite("sprites", size.x / 8, label[2], size.x * size.y / 64), Vector2i(label[0], label[1]) - size / 2)
	if not results:
		_draw_counts(canvas, layout)


func _draw_counts(canvas: Gen3Canvas, layout: Dictionary) -> void:
	var both: bool = screen.engine == &"emerald" and dex.national_enabled()
	for word: Array in NATIONAL_WORDS if both else layout["words"]:
		canvas.draw(_sprite("sprites", 8, word[2], 32), Vector2i(word[0] - 32, word[1] - 16))
	var region: Dictionary = {} if dex.national_enabled() and not both else dex.regional_numbers
	var counts: Array[int] = [_events.seen_count(region), _events.caught_count(region)]
	if not both:
		_draw_digits(canvas, counts[0], 48, layout["digits"])
		_draw_digits(canvas, counts[1], 80, layout["digits"])
		return
	counts = [counts[0], _events.seen_count(), counts[1], _events.caught_count()]
	for line: Array in NATIONAL_LINES:
		canvas.draw(_sprite("sprites", 4, line[2], 8), Vector2i(line[0] - 16, line[1] - 8))
		_draw_digits(canvas, counts[line[3]], line[1], NATIONAL_DIGITS)


func _draw_digits(canvas: Gen3Canvas, value: int, y: int, layout: Vector3i) -> void: # Three 8x16 digits at x, stride and first tile [param layout], without leading zeros.
	var text: String = "%3d" % mini(value, 999)
	for index: int in 3:
		if text[index] != " ":
			canvas.draw(_sprite("sprites", 1, layout.z + int(text[index]) * 2, 2), Vector2i(layout.x + index * layout.y - 4, y - 8))


func _draw_menu(canvas: Gen3Canvas) -> void:
	canvas.draw(map("tiles", "results_map" if results else "start_map", screen.palette(), {"size": Vector2i(30, 12)}), Vector2i(0, 160 - _menu_y))
	if _menu >= 0 and _menu_y == MENU_HEIGHTS[int(results)]:
		var at: Vector2i = LAYOUTS[screen.engine]["menu"][int(results)]
		canvas.draw(_sprite("sprites", 1, 4, 2), at + Vector2i(Gen3Trig.sine(screen.clock * 8) / 64 - 4, _menu * 16 - 8))
