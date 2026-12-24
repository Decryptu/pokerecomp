class_name Gen3FieldWindows
extends RefCounted # What scripts lay over the field besides its box and menus: a Pokémon's picture, money, coins, the lift's floor, braille, and a cave's darkness.

const RADII: Dictionary = {&"ruby": [200, 72, 56, 40, 24, 0], &"firered": [200, 72, 56, 40, 24], &"emerald": [200, 72, 64, 56, 48, 40, 32, 24, 0]} # By flash level.
const DARKEST: Dictionary = {&"ruby": 4, &"firered": 4, &"emerald": 7} # `SetDefaultFlashLevel` without Flash.
const LIT: Dictionary = {&"ruby": 1, &"firered": 0, &"emerald": 1} # And with it.
const RADIUS_STEP: Dictionary = {&"ruby": 1, &"firered": 2, &"emerald": 1}
const FLAG_FLASH: Dictionary = {&"ruby": 0x828, &"firered": 0x806, &"emerald": 0x888}
const INK: Dictionary = {&"ruby": [1, 8, 15], &"firered": [2, 3, 1], &"emerald": [2, 3, 1]} # Text, shadow and paper.
const BLOCK: int = 8
const DOT: int = 3
const DOT_PITCH: int = 6
const BRAILLE_ADVANCE: int = 16
const BRAILLE_HEADER: int = 6
const CENTER := Vector2i(120, 80)
const PICTURE_PERSONALITY: int = 0x8000 # CreateMonSprite_PicBox.
const BOARD := Rect2i(2, 1, 26, 17)
const TOWER_BOARD := Rect2i(4, 2, 23, 15)
const BOARD_COLUMNS: Dictionary = {&"ruby": [25, 89, 137, 185], &"emerald": [8, 80, 128, 176]}
const GAME_STAT_LINK_WINS: int = 23
const GOODS_AREA := Rect2i(2, 9, 4, 4)
const ITEM_AT := Vector2i(36, 92)
const DECOR_AT := Vector2i(33, 88)
const NO_GOODS: int = 0xFFFF # `ITEM_LIST_END`, whose icon is the way back.
const TUTOR_AREA := Rect2i(1, 7, 12, 6)
const RANKINGS := Rect2i(3, 4, 24, 13)
const BLUE: Array[int] = [8, 9] # `TEXT_COLOR_BLUE` and its shadow.
const COUNTERS: Dictionary = {"points_window": &"_draw_points", "powder_window": &"_draw_powder", "crush_board": &"_draw_rankings",
	"jump_board": &"_draw_jumps", "dodrio_board": &"_draw_pickings"} # What stands until a request of the same kind closes it.

var arrows: Array = [] # A scrolling menu's `[centre, points down]` rows.
var _data: GameData
var _engine: StringName
var _palette: Gen3Palette
var _events: Gen3EventData
var _font: Gen3Font
var _picture: Image
var _picture_at := Vector2i.ZERO
var _money: Variant = null
var _coins: Variant = null
var _floor: String = ""
var _counters: Array[String] = [] # The open ones of [constant COUNTERS].
var _goods_shown: bool = false
var _goods: Dictionary = {} # The open list's [method Gen3Frontier.beside], and its chosen row.
var _chosen: int = 0
var _tutor: String = ""
var _notice: Dictionary = {} # A framed `window`, in cells, and its `lines`: `[text, where, HORIZONTAL_ALIGNMENT_*]`.
var _board: Dictionary = {} # The request for the records on show: `link_board`, or Ruby's `tower_board`.
var _braille := PackedByteArray()
var _radius: int = 0 # 0 shows the whole picture.
var _target: int = 0
var _growing: int = 0 # The change every other frame while the light moves; 0 at rest.
var _half: bool = false
var _clock: int = 0


func _init(data: GameData, engine: StringName, palette: Gen3Palette, events: Gen3EventData) -> void:
	_data = data
	_engine = engine
	_palette = palette
	_events = events
	_font = Gen3Font.new(data.gen3_assets(&"ui"), engine)


static func default_flash_level(engine: StringName, events: Gen3EventData, header: Dictionary) -> int: # `SetDefaultFlashLevel`.
	if not bool(header.get("requires_flash", false)):
		return 0
	return LIT[engine] if events.flag_get(FLAG_FLASH[engine]) else DARKEST[engine]


func set_flash_level(level: int) -> void:
	_events.flash_level = level if level >= 0 and level < RADII[_engine].size() else 0
	_growing = 0
	_radius = 0 if _events.flash_level == 0 else maxi(int(RADII[_engine][_events.flash_level]), 1)


func animate_flash(level: int) -> void: # `AnimateFlash`; [method step] answers true once the light is there.
	_radius = maxi(int(RADII[_engine][_events.flash_level]), 1)
	_target = maxi(int(RADII[_engine][level]), 1)
	_growing = int(RADIUS_STEP[_engine]) * (1 if _target > _radius else -1)
	_half = false


func set_radius(radius: int) -> void: # `setflashradius`, the Battle Pyramid's own light.
	_growing = 0
	_radius = maxi(radius, 1)


func step() -> bool:
	_clock = _clock + 1 if not arrows.is_empty() else 0
	if _growing == 0:
		return false
	_half = not _half
	if _half:
		return false
	_radius += _growing
	if _growing > 0 and _radius <= _target or _growing < 0 and _radius >= _target:
		return false
	_growing = 0
	_radius = _target
	return true


func dark() -> bool:
	return _radius > 0


func darkness() -> Color: # What lies past the light.
	return PokePalette.from_packed(_palette.faded_color(0))


func follow(menu: Gen3FieldMenu) -> void: # What stands beside a list with more rows, or tells of the chosen one.
	arrows = menu.arrows()
	_goods = menu.beside if menu.active and menu.beside.has("goods") else {}
	if menu.active and menu.beside.has("notes"):
		_chosen = menu.chosen()
		if _goods.is_empty():
			_tutor = menu.beside["notes"][_chosen]


func command(row: Dictionary) -> bool: # The script commands that only change what is shown.
	var operands: Array = row.get("operands", [])
	if COUNTERS.has(row["kind"]):
		_show_counter(row)
		return true
	match String(row["kind"]):
		"showmonpic": show_picture(int(operands[0]), Vector2i(int(operands[1]), int(operands[2])))
		"hidemonpic": _picture = null
		"picture":
			_picture = row["image"]
			_picture_at = row["at"] + Vector2i.ONE
		"showmoneybox", "updatemoneybox": _place_money(operands, row["kind"] == "showmoneybox")
		"hidemoneybox": _money = null
		"showcoinsbox": _coins = Vector2i(int(operands[0]), int(operands[1]))
		"updatecoinsbox": pass # Drawn from the live count.
		"hidecoinsbox": _coins = null
		"floor_window": _floor = row["text"]
		"goods_window": _goods_shown = row["shown"]
		"tutor_window": _tutor = ""
		"text_window": _notice = row["shown"]
		"link_board", "tower_board": _show_board(row)
		"braillemessage": _braille = row["bytes"]
		"closebraillemessage": _braille = PackedByteArray()
		"setflashlevel": set_flash_level(int(operands[0]))
		"setflashradius": set_radius(int(operands[0]))
		_: return false
	return true


func _place_money(operands: Array, opening: bool) -> void: # Only Ruby's update draws the box anew.
	if (opening or _engine == &"ruby") and (operands.size() < 3 or int(operands[2]) == 0):
		_money = Vector2i(int(operands[0]), int(operands[1]))


func show_picture(species: int, at: Vector2i) -> void:
	_picture = Gen3Pictures.mon(_data, {"species": species, "personality": PICTURE_PERSONALITY, "ot_id": 0, "egg": false})
	_picture_at = at + Vector2i.ONE


func clear() -> void: # A new map's `InitTextBoxGfxAndPrinters`.
	_picture = null
	_money = null
	_coins = null
	_counters.clear()
	_goods_shown = false
	_tutor = ""
	_floor = ""
	_notice = {}
	_board = {}
	_braille = PackedByteArray()
	arrows = []


func hide_text() -> void: # The box's rows and RS/E's braille window close together, and so does what `erasebox` wipes.
	_braille = PackedByteArray()
	_notice = {}
	_board = {}


static func circle(radius: int, middle: int) -> PackedInt32Array: # `SetFlashScanlineEffectWindowBoundaries`: half the light's width on each line, below 0 where it has none.
	var spans := PackedInt32Array()
	spans.resize(160)
	spans.fill(-1)
	var r: int = radius
	var error: int = radius
	var other: int = 0
	while r >= other:
		for pair: Vector2i in [Vector2i(other, r), Vector2i(r, other)]:
			for y: int in [middle - pair.x, middle + pair.x]:
				if y >= 0 and y < 160:
					spans[y] = maxi(spans[y], pair.y)
		error -= other * 2 - 1
		other += 1
		if error < 0:
			error += 2 * (r - 1)
			r -= 1
	return spans


func shade(image: Image) -> void: # WIN0's circle; outside it only BG0 and the backdrop show.
	if _radius <= 0:
		return
	var color: Color = darkness()
	var spans: PackedInt32Array = circle(_radius, CENTER.y)
	for y: int in 160:
		if spans[y] < 0:
			image.fill_rect(Rect2i(0, y, 240, 1), color)
		elif spans[y] < CENTER.x:
			image.fill_rect(Rect2i(0, y, CENTER.x - spans[y], 1), color)
			image.fill_rect(Rect2i(CENTER.x + spans[y], y, CENTER.x - spans[y], 1), color)


func draw(image: Image) -> void:
	if [_picture, _money, _coins].all(func(shown: Variant) -> bool: return shown == null) and not _goods_shown \
			and [_counters, _floor, _tutor, _notice, _board, _braille, arrows].all(func(shown: Variant) -> bool: return shown.is_empty()):
		return
	var canvas := Gen3Canvas.new()
	canvas.image = image
	if _picture != null:
		_frame(canvas, Rect2i(_picture_at, Vector2i(8, 8)))
		canvas.draw(_picture, _picture_at * BLOCK)
	if _money != null:
		_draw_money(canvas, _money)
	if _coins != null:
		_draw_coins(canvas, _coins)
	if not _floor.is_empty():
		_draw_floor(canvas)
	_draw_exchange(canvas)
	if not _notice.is_empty():
		_draw_notice(canvas)
	if _board.get("kind", "") == "link_board":
		_draw_board(canvas)
	elif not _board.is_empty():
		_draw_tower_board(canvas)
	if not _braille.is_empty():
		_draw_braille(canvas)
	for row: Array in arrows:
		var arrow: Image = Gen3BagView.arrow_image(_data.gen3_assets(&"bag_ui"), "down" if row[1] else "up")
		canvas.draw(arrow, row[0] - arrow.get_size() / 2 + Vector2i(0, Gen3BagView.arrow_sway(_clock, _engine) * (-1 if row[1] else 1)))


func _frame(canvas: Gen3Canvas, area: Rect2i) -> void:
	var frame: Dictionary = Gen3UiAssets.frame(_data, int(_events.options["frame"]))
	canvas.frame(Gen3Canvas.tiles(frame["tiles"], Gen3Canvas.colors(frame["palette"]), 9), area, _ink()[2])


func _ink() -> Array: # Text, shadow and paper.
	var colors: PackedInt32Array = Gen3Canvas.colors(_data.world_text_box().get("frame_palette", PackedByteArray()))
	return INK[_engine].map(func(index: int) -> int: return colors[index])


func _print(canvas: Gen3Canvas, text: String, at: Vector2i, style: StringName = Gen3Font.NORMAL) -> void:
	_font.draw(canvas.image, at, text, PackedInt32Array(_ink().slice(0, 2)), style)


func _print_right(canvas: Gen3Canvas, text: String, right: Vector2i, style: StringName = Gen3Font.NORMAL) -> void:
	_print(canvas, text, right - Vector2i(_font.width(text, style), 0), style)


func _draw_money(canvas: Gen3Canvas, at: Vector2i) -> void: # DrawMoneyBox and OpenMoneyWindow.
	var inside: Vector2i = at + Vector2i.ONE
	var size: Vector2i = {&"ruby": Vector2i(12, 2), &"firered": Vector2i(8, 3), &"emerald": Vector2i(10, 2)}[_engine]
	_frame(canvas, Rect2i(inside, size))
	var amount: String = "¥%d" % _events.bag.money
	var right: int = (inside.x + size.x) * BLOCK
	if _engine == &"firered":
		_print(canvas, "MONEY", inside * BLOCK)
		_print_right(canvas, amount, Vector2i(right, inside.y * BLOCK + 12), Gen3Font.SMALL)
		return
	var label: Image = Gen3FieldAssets.money_label(_data)
	if label != null:
		canvas.draw(label, at * BLOCK + Vector2i(3, 3))
	_print_right(canvas, amount, Vector2i(right, inside.y * BLOCK + int(_engine == &"emerald")))


func _draw_coins(canvas: Gen3Canvas, at: Vector2i) -> void: # ShowCoinsWindow; Emerald gives the inside's corner.
	var inside: Vector2i = at if _engine == &"emerald" else at + Vector2i.ONE
	var frlg: bool = _engine == &"firered"
	_frame(canvas, Rect2i(inside, Vector2i(8, 3 if frlg else 2)))
	var text: String = "%d COINS" % _events.bag.coins
	if frlg:
		_print(canvas, "COINS", inside * BLOCK)
		_print_right(canvas, text, inside * BLOCK + Vector2i(64, 12), Gen3Font.SMALL)
	else:
		_print_right(canvas, text, inside * BLOCK + Vector2i(64, int(_engine == &"emerald")))


func _draw_points(canvas: Gen3Canvas) -> void: # `ShowBattlePointsWindow`, drawn from the live count.
	_frame(canvas, Rect2i(1, 1, 6, 2))
	_print_right(canvas, "%4dBP" % int(_events.frontier.get("points", 0)), Vector2i(56, 9))


func _show_counter(row: Dictionary) -> void:
	_counters.erase(row["kind"])
	if row["shown"]:
		_counters.append(row["kind"])


func _draw_powder(canvas: Gen3Canvas) -> void: # `DrawPlayerPowderAmount`: only crushing berries over a link makes any.
	var frlg: bool = _engine == &"firered"
	var style: StringName = Gen3Font.SMALL if frlg else Gen3Font.NORMAL
	_frame(canvas, Rect2i(1, 1, 8, 3) if frlg else Rect2i(1, 1, 7, 4))
	_print(canvas, Gen3FieldAssets.texts(_data, "powder")[0], Vector2i(8, 8 if frlg else 9), style)
	_print(canvas, "0".lpad(5), Vector2i(47, 20) if frlg else Vector2i(34, 25), style)


func _draw_rankings(canvas: Gen3Canvas) -> void: # `Task_ShowBerryCrushRankings`, whose four speeds nobody without a link has.
	var frlg: bool = _engine == &"firered"
	var corner: Vector2i = RANKINGS.position * BLOCK
	var texts: Array[String] = Gen3FieldAssets.texts(_data, "crush_rankings")
	var speed: String = "0.00 " + Gen3FieldAssets.texts(_data, "crush_speed")[0].strip_edges()
	var colors: PackedInt32Array = Gen3Canvas.colors(_data.world_text_box().get("frame_palette", PackedByteArray()))
	_frame(canvas, RANKINGS)
	for index: int in 2:
		var at := Vector2i(RANKINGS.size.x * BLOCK / 2 - _font.width(texts[index]) / 2, 1 + int(frlg) + index * 16)
		_font.draw(canvas.image, corner + at, texts[index], PackedInt32Array([colors[BLUE[0]], colors[BLUE[1]]]))
	for row: int in 4:
		var y: int = 42 + row * 14 if frlg else 41 + row * 16
		_print(canvas, Gen3Text.expand_placeholders(texts[2], {"STR_VAR_1": str(row + 2)}), corner + Vector2i(4 if frlg else 0, y))
		_print_right(canvas, speed, corner + Vector2i(RANKINGS.size.x * BLOCK, y))


func _draw_jumps(canvas: Gen3Canvas) -> void: # pokemon_jump.c's `PrintRecordsText`.
	var frlg: bool = _engine == &"firered"
	_draw_scores(canvas, "jump_records", 9, 38, [[20, 20], [34, 34], [48, 48]] if frlg else [[25, 25], [41, 41], [57, 57]], Vector2i.ZERO, 222)


func _draw_pickings(canvas: Gen3Canvas) -> void: # dodrio_berry_picking.c's.
	var frlg: bool = _engine == &"firered"
	_draw_scores(canvas, "dodrio_records", 11, 50, [[24, 24], [40, 40], [56, 70]] if frlg else [[25, 25], [41, 41], [57, 73]], Vector2i.ONE, 224)


func _draw_scores(canvas: Gen3Canvas, kind: String, height: int, beside: int, rows: Array, margin: Vector2i, right: int) -> void: # Three records nobody sets without a link. [param margin] and [param right] are FireRed's; Emerald's window fits its words.
	var texts: Array[String] = Gen3FieldAssets.texts(_data, kind)
	var area := Rect2i(1, 1, 28, height)
	var title: Vector2i = margin
	if _engine != &"firered":
		var widest: int = maxi(_font.width(texts[0]), texts.slice(1).map(_font.width).max() + beside)
		area.size.x = ((widest + 7) / BLOCK + 1) / 2 * 2
		area.position.x = (30 - area.size.x) / 2
		right = area.size.x * BLOCK
		title = Vector2i(_font.centered(right, texts[0]), 1)
		margin.x = 0
	var corner: Vector2i = area.position * BLOCK
	_frame(canvas, area)
	_print(canvas, texts[0], corner + title)
	for index: int in rows.size():
		_print(canvas, texts[index + 1], corner + Vector2i(margin.x, rows[index][0]))
		_print_right(canvas, "0", corner + Vector2i(right, rows[index][1]))


func _draw_exchange(canvas: Gen3Canvas) -> void: # The Battle Frontier's prices, and what its points buy.
	for kind: String in _counters:
		call(COUNTERS[kind], canvas)
	if _goods_shown:
		_draw_goods(canvas)
	if not _tutor.is_empty():
		_frame(canvas, TUTOR_AREA)
		_print(canvas, _tutor, TUTOR_AREA.position * BLOCK + Vector2i(0, 1))


func _draw_goods(canvas: Gen3Canvas) -> void: # `FillFrontierExchangeCornerWindowAndItemIcon`.
	_frame(canvas, GOODS_AREA)
	if _goods.is_empty():
		return
	var number: int = _goods["goods"][_chosen]
	if bool(_goods["decor"]) and number != NO_GOODS:
		Gen3MartAssets.draw_decoration(canvas, _data, number, DECOR_AT)
	else:
		canvas.draw(Gen3BagView.icon_image(_data.gen3_assets(&"bag_ui"), Gen3ItemIconAssets.shown_as(_data, number) if number != NO_GOODS else -1), ITEM_AT - Vector2i(16, 16))


func _draw_floor(canvas: Gen3Canvas) -> void: # DrawElevatorCurrentFloorWindow and ShowDeptStoreElevatorFloorSelect.
	var frlg: bool = _engine == &"firered"
	var area := Rect2i(22, 1, 7, 4) if frlg else Rect2i(21, 1, 8, 4)
	_frame(canvas, area)
	var at: Vector2i = area.position * BLOCK
	if frlg:
		_print(canvas, "Now on:", at + Vector2i(0, 2))
		_print_right(canvas, _floor, at + Vector2i(56, 16))
		return
	var top: int = int(_engine == &"emerald")
	_print(canvas, "Now on:", at + Vector2i(_font.centered(64, "Now on:"), top))
	_print(canvas, _floor, at + Vector2i(_font.centered(64, _floor), 16 + top))


func _draw_notice(canvas: Gen3Canvas) -> void:
	_frame(canvas, _notice["window"])
	for line: Array in _notice["lines"]:
		var width: int = _font.width(line[0])
		_print(canvas, line[0], line[1] - Vector2i({HORIZONTAL_ALIGNMENT_RIGHT: width, HORIZONTAL_ALIGNMENT_CENTER: (width + 1) / 2}.get(line[2], 0), 0))


func _draw_board(canvas: Gen3Canvas) -> void: # `ShowLinkBattleRecords`, whose five partners nobody without a link has.
	var ruby: bool = _engine == &"ruby"
	var corner := Vector2i.ZERO if ruby else BOARD.position * BLOCK
	var width: int = 240 if ruby else BOARD.size.x * BLOCK
	var texts: Array[String] = Gen3FieldAssets.texts(_data, "link_board")
	var dashes: Array[String] = Gen3FieldAssets.texts(_data, "link_dashes")
	var values: Dictionary = {"PLAYER": _events.player_name}
	for index: int in 3:
		var count: String = str(int(_events.stats.get(GAME_STAT_LINK_WINS + index, 0)))
		values["STR_VAR_%d" % (index + 1)] = count.lpad(4) if ruby else count
	var title: String = Gen3Text.expand_placeholders(texts[0], values)
	var total: String = Gen3Text.expand_placeholders(texts[1], values)
	_frame(canvas, BOARD)
	_print(canvas, title, corner + Vector2i(_font.centered(width, title), 8 if ruby else 1))
	_print(canvas, total, corner + (Vector2i(24, 24) if ruby else Vector2i(_font.centered(width, total), 17)))
	_print(canvas, texts[2], corner + (Vector2i(96, 48) if ruby else Vector2i(0, 41)))
	for row: int in 5:
		for column: int in 4:
			var at: Vector2i = corner + Vector2i(BOARD_COLUMNS[_engine][column], (64 if ruby else 57) + row * 16)
			_font.draw(canvas.image, at, dashes[mini(column, 1)], PackedInt32Array(_ink().slice(0, 2)), Gen3Font.NORMAL, {"least": 6 if ruby else 0})


func _show_board(row: Dictionary) -> void:
	_board = row if bool(row.get("shown", true)) else {}


func _draw_tower_board(canvas: Gen3Canvas) -> void: # `ShowBattleTowerRecords`: the streak and the best of each level.
	var texts: Array[String] = Gen3FieldAssets.texts(_data, "tower_records")
	var title: String = Gen3Text.expand_placeholders(texts[0], {"PLAYER": _events.player_name})
	_frame(canvas, TOWER_BOARD)
	_print(canvas, title, Vector2i(24 + _font.centered(200, title), 16))
	for x: int in range(5, 26):
		_print(canvas, "-", Vector2i(x, 10) * BLOCK)
	for level: int in 2:
		var top: int = 6 + level * 6
		_print(canvas, texts[1 + level], Vector2i(5, top) * BLOCK)
		_print_streak(canvas, texts[4 if _board["running"][level] else 6], int(_board["streaks"][level]), top)
		_print_streak(canvas, texts[5], int(_board["records"][level]), top + 2)


func _print_streak(canvas: Gen3Canvas, kind: String, streak: int, row: int) -> void:
	var label: String = Gen3FieldAssets.texts(_data, "tower_records")[3].replace("<STR_VAR_1>", "")
	_print(canvas, kind, Vector2i(10, row) * BLOCK)
	_print(canvas, label, Vector2i(17, row) * BLOCK)
	_print_right(canvas, str(streak), Vector2i(17, row) * BLOCK + Vector2i(_font.width(label) + 24, 0))


func _draw_braille(canvas: Gen3Canvas) -> void: # FRLG prints in its message box; RS names its window, and Emerald measures one.
	var text: PackedByteArray = _braille if _engine == &"firered" else _braille.slice(BRAILLE_HEADER)
	var lines: Array[PackedByteArray] = [PackedByteArray()]
	for code: int in text:
		if code == Gen3Text.EOS:
			break
		if code == Gen3Text.NEWLINE:
			lines.append(PackedByteArray())
		else:
			lines[-1].append(code)
	var at := Vector2i(16, 121)
	var pitch: int = 16
	if _engine == &"ruby":
		_frame(canvas, Rect2i(_braille[0] + 1, _braille[1] + 1, _braille[2] - _braille[0] - 1, _braille[3] - _braille[1] - 1))
		at = Vector2i(_braille[4], _braille[5]) * BLOCK
		pitch = 24
	elif _engine == &"emerald":
		var longest: int = lines.reduce(func(best: int, line: PackedByteArray) -> int: return maxi(best, line.size()), 0)
		var size := Vector2i(mini(longest * BRAILLE_ADVANCE / BLOCK, 28), mini(4 + 3 * (lines.size() - 1), 18))
		var corner := Vector2i((28 - size.x) / 2 + 1, (18 - size.y) / 2 + 1)
		_frame(canvas, Rect2i(corner, size))
		at = corner * BLOCK + Vector2i(3, 8)
		pitch = 24
	for row: int in lines.size():
		for column: int in lines[row].size():
			_draw_cell(canvas, at + Vector2i(column * BRAILLE_ADVANCE, row * pitch), lines[row][column])


func _draw_cell(canvas: Gen3Canvas, at: Vector2i, code: int) -> void: # A code's bits are its six dots, row by row; a space has none, not even hollow ones.
	if code == 0:
		return
	var ink: Array = _ink()
	for dot: int in 6:
		canvas.fill(Rect2i(at + Vector2i(dot & 1, dot >> 1) * DOT_PITCH, Vector2i.ONE * DOT), ink[0 if code >> dot & 1 else 1])
