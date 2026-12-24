class_name Gen3SummaryHoenn
extends Gen3SummaryView # Ruby, Sapphire and Emerald's four summary pages, which slide over the information one.

const PANEL := Rect2i(0, 13, 10, 7) # The moves pages' POWER or APPEAL panel, in cells.
const STATUS := Rect2i(0, 18, 10, 2)
const FIFTH := Rect2i(10, 11, 20, 3) # The row CANCEL or a new move takes.
const PICTURE := Rect2i(1, 4, 8, 8)
const DOTS_AT := Rect2i(11, 0, 8, 2)
const SHINY_BANK: int = 5
const EXP_BAR := Rect2i(21, 18, 8, 1)
const HEARTS: Array[Rect2i] = [Rect2i(6, 15, 4, 2), Rect2i(6, 17, 4, 2)]
const HEART_TILES: Array = [[0x103A, 0x1039], [0x103C, 0x103D]] # Appeal's and jam's, filled then empty.
const HEARTS_SHOWN: int = 8
const EXP_TILES := Vector2i(0x2062, 0x206A) # Empty and full.
const CURED: int = 0x2C # The Pokérus dot's tile.
const BLINK: int = 32
const BLINK_SHOWN: int = 24
const PAGE_MAPS: Array[String] = ["info_map", "skills_map", "moves_map", "contest_map"]
const TITLES: Array[String] = ["page_info", "page_skills", "page_moves", "page_contest"]
const DOTS: Dictionary = { # A page dot's left cell and what its right one adds: past, current and next, then the last page's own.
	"none": Vector2i(0x40, 0), "past": Vector2i(0x46, 1), "current": Vector2i(0x41, 1), "next": Vector2i(0x43, 1), "last_current": Vector2i(0x4B, 1), "last": Vector2i(0x48, 1),
}
const LAYOUTS: Dictionary = { # Where each engine prints: a point is a text's left end, a rectangle one to centre in and `_right` one's right end.
	&"ruby": {
		"title": Vector2i(2, 0), "prompt": Vector2i(200, 0), "name": Vector2i(8, 96), "egg_name": Vector2i(24, 128), "species": Vector2i(7, 112), "level": Vector2i(24, 128),
		"gender": Vector2i(56, 128), "status": Vector2i(8, 144), "trainer": Vector2i(88, 32), "id_right": Vector2i(223, 32), "type": Vector2i(88, 48), "ability": Vector2i(88, 72),
		"ability_text": Vector2i(88, 88), "memo": Vector2i(88, 112), "item": Vector2i(88, 32), "ribbons": Vector2i(168, 32), "row": 56, "left": Rect2i(88, 0, 42, 16),
		"right": Rect2i(176, 0, 36, 16), "stat": Rect2i(128, 0, 50, 16), "side_stat": Rect2i(216, 0, 18, 16), "hp": Vector2i(150, 174), "exp": Vector2i(88, 112), "exp_right": 232,
		"move": Vector2i(120, 32), "pp": Vector2i(200, 32), "pp_ends": Vector2i(214, 232), "pp_dashes": Rect2i(208, 0, 0, 16), "move_text": Vector2i(88, 120), "label": Vector2i(8, 120),
		"value": Rect2i(56, 0, 21, 16), "move_icon": Vector2i(87, 32), "selector": Vector2i(80, 32), "ball": Vector2i(-2, 128), "cured": Vector2i(2, 17), "dot_palette": 0x4000,
	},
	&"emerald": {
		"title": Vector2i(2, 1), "prompt": Vector2i(238, 1), "name": Vector2i(8, 97), "egg_name": Vector2i(8, 97), "species": Vector2i(8, 113), "level": Vector2i(32, 129),
		"gender": Vector2i(65, 129), "status": Vector2i(2, 145), "trainer": Vector2i(88, 33), "id_right": Vector2i(232, 33), "type": Vector2i(88, 49), "ability": Vector2i(88, 73),
		"ability_text": Vector2i(88, 89), "memo": Vector2i(88, 113), "item": Rect2i(86, 33, 72, 16), "ribbons": Rect2i(166, 33, 70, 16), "row": 57, "left": Rect2i(86, 0, 42, 16),
		"right": Rect2i(178, 0, 36, 16), "stat_right": 174, "side_right": 236, "hp": Vector2i(150, 174), "exp": Vector2i(86, 113), "exp_right": 236,
		"move": Vector2i(120, 33), "pp": Vector2i(236, 33), "pp_dashes": Rect2i(192, 0, 44, 16), "move_text": Vector2i(86, 121), "label": Vector2i(8, 121),
		"value": Vector2i(61, 121), "move_icon": Vector2i(85, 32), "selector": Vector2i(81, 32), "ball": Vector2i(8, 128), "cured": Vector2i(3, 17), "dot_palette": 0,
	},
}
const EMERALD_INKS: Dictionary = { # `sTextColors`: a palette of [code _palette], ink and shadow.
	"body": [6, 1, 2], "title": [6, 3, 4], "stress": [6, 5, 6], "male": [6, 7, 8], "female": [6, 9, 10], "his": [6, 11, 12], "hers": [6, 13, 14], "prompt": [7, 1, 2],
	"dex": [7, 3, 4], "dex_shiny": [7, 7, 8], "battle": [6, 13, 14], "contest": [6, 11, 12], "pp0": [8, 1, 2], "pp1": [8, 3, 4], "pp2": [8, 5, 6], "pp3": [8, 7, 8],
}
const RUBY_INKS: Dictionary = { # `sSummaryScreenTextColors` through `sub_809FE80`'s palette, as the source palette's own colours.
	"body": [1, 5], "title": [2, 3], "stress": [4, 5], "male": [6, 7], "female": [8, 9], "his": [6, 7], "hers": [10, 11], "prompt": [2, 3],
	"dex": [2, 3], "dex_shiny": [14, 15], "battle": [10, 11], "contest": [6, 7],
}
const LEFT_STATS: Array[String] = ["hp", "attack", "defense"]
const RIGHT_STATS: Array[String] = ["sp_attack", "sp_defense", "speed"]
const RIGHT_ORDER: Array[int] = [4, 5, 3] # SP. ATK, SP. DEF and SPEED in a row's `stats`.
const SHINY_COLOR: int = 4 # Ruby's backdrop of the picture, plain and shiny.
const SHINY_SHADES: Array[int] = [0x5F5A, 0x6FDE]

var layout: Dictionary
var _inks: Dictionary = {}


func _init(game_data: GameData, summary_facts: Gen3SummaryFacts, screen_font: Gen3Font) -> void:
	super(game_data, summary_facts, screen_font)
	layout = LAYOUTS[engine]
	var table: Dictionary = EMERALD_INKS if engine == &"emerald" else RUBY_INKS
	for name: String in table:
		var row: Array = table[name]
		if engine == &"ruby":
			_inks[name] = inks(palette("text_palette"), row[0], row[1])
		else:
			_inks[name] = inks(palette("pp_palette") if row[0] == 8 else palette("palette", row[0]), row[1], row[2])


func draw(canvas: Gen3Canvas, screen: Gen3SummaryScreen) -> void:
	var mon: Dictionary = screen.mon
	var egg: bool = bool(mon["egg"])
	canvas.draw(_page(screen, 0), Vector2i.ZERO)
	canvas.draw(_dots(screen), DOTS_AT.position * 8)
	if not egg:
		canvas.draw(_strip([CURED if Gen3SummaryFacts.was_infected(mon) else 0x81A], 1), (layout["cured"] as Vector2i) * 8)
		if screen.status_columns > 0:
			canvas.draw(_status_panel(), STATUS.position * 8, Rect2i((STATUS.size.x - screen.status_columns) * 8, 0, screen.status_columns * 8, 16))
	canvas.draw(ball(int(mon.get("ball", 0))), layout["ball"])
	if screen.status_columns == STATUS.size.x and screen.status != 0:
		canvas.draw(status_icon(screen.status), Vector2i(48, 148))
	for layer: Array in screen.layers():
		_draw_layer(canvas, screen, int(layer[0]), int(layer[1]))
	canvas.draw(_layer(&"mon", [screen.index, screen.detail_columns == 0, screen.status_columns == STATUS.size.x], _print_mon.bind(screen)), Vector2i.ZERO)
	canvas.draw(portrait(mon), PICTURE.position * 8)
	if int(mon.get("markings", 0)) != 0:
		canvas.draw(markings(int(mon["markings"])), Vector2i(44, 22))
	if screen.slide.is_empty():
		canvas.draw(_layer(&"page", screen.printed(), _print_page.bind(screen)), Vector2i.ZERO)
		_draw_icons(canvas, screen)


func _map(page: int, egg: bool) -> PackedByteArray:
	return _assets.bytes("egg_map" if page == 0 and egg else PAGE_MAPS[page])


func _page(screen: Gen3SummaryScreen, page: int) -> Image: # A page's own map, less the cells that change.
	var egg: bool = bool(screen.mon["egg"]) and page == 0
	var shiny: bool = Gen3Mon.is_shiny(screen.mon) and page == 0
	var fifth: bool = page >= Gen3SummaryScreen.MOVES and screen.choosing
	return _cached([&"page", page, egg, shiny, fifth], func() -> Image:
		var colors: PackedByteArray = _assets.bytes("palette").duplicate()
		if engine == &"ruby":
			colors.encode_u16(SHINY_COLOR * 2, SHINY_SHADES[1 if shiny else 0])
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), _page_map(page, egg, shiny, fifth), Gen3Canvas.colors(colors), VIEW, {"stride": WIDE}))


func _page_map(page: int, egg: bool, shiny: bool, fifth: bool) -> PackedByteArray:
	var map: PackedByteArray = _map(page, egg)
	if page == Gen3SummaryScreen.SKILLS:
		return patched(map, EXP_BAR)
	if page >= Gen3SummaryScreen.MOVES:
		return _with_fifth(patched(map, PANEL), page, fifth)
	map = patched(map, DOTS_AT)
	if not egg:
		map = _without_status(patched(map, Rect2i(layout["cured"], Vector2i.ONE)))
	return _repainted(map, PICTURE, SHINY_BANK) if shiny and engine == &"emerald" else map


static func _repainted(map: PackedByteArray, area: Rect2i, bank: int) -> PackedByteArray:
	var out: PackedByteArray = map.duplicate()
	for cell: int in area.size.x * area.size.y:
		var at: int = ((area.position.y + cell / area.size.x) * WIDE + area.position.x + cell % area.size.x) * 2
		out.encode_u16(at, out.decode_u16(at) & 0xFFF | bank << 12)
	return out


func _without_status(map: PackedByteArray) -> PackedByteArray: # `sStatusSlidingWindow`s with no column showing.
	var plain: Array = []
	plain.resize(STATUS.size.x * STATUS.size.y)
	plain.fill(1)
	return patched(map, STATUS, cells(plain))


func _with_fifth(map: PackedByteArray, page: int, shown: bool) -> PackedByteArray: # `TilemapFiveMovesDisplay`.
	var row: int = FIFTH.size.x * 2
	var pieces: PackedByteArray = _assets.bytes("cancel_map")
	if engine == &"ruby":
		pieces = _assets.bytes("row_open").slice(0, row) + _assets.bytes("row_middle").slice(0, row) + _assets.bytes("row_close").slice(0, row)
	var rows: Array[int] = [0, 0, 1]
	if not shown:
		rows = [1, 2, 2]
	var words := PackedByteArray()
	for piece: int in rows:
		words.append_array(pieces.slice(piece * row, (piece + 1) * row))
	return patched(map, FIFTH, words, 0x3000 if page == Gen3SummaryScreen.MOVES else 0x1000)


func _strip(words: Array, columns: int) -> Image:
	return _cached([&"strip", words, columns], func() -> Image:
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), cells(words), Gen3Canvas.colors(_assets.bytes("palette")), Vector2i(columns, words.size() / columns)))


func _dots(screen: Gen3SummaryScreen) -> Image: # `DrawPagination`.
	var words: Array = []
	var pages: int = PAGE_MAPS.size() + screen.extra_pages
	var end: int = screen.last_page + screen.extra_pages
	for row: int in DOTS_AT.size.y:
		for page: int in pages:
			var last: bool = page == end
			var kind: String = "current" if page == screen.page else "next"
			if page < screen.first_page or page > end:
				kind = "none"
			elif page < screen.page:
				kind = "past"
			elif last:
				kind = "last_current" if page == screen.page else "last"
			var cell: int = int((DOTS[kind] as Vector2i).x) + (0x0A if page > end else 0) + row * 0x10 + int(layout["dot_palette"])
			words.append_array([cell, cell + int((DOTS[kind] as Vector2i).y)])
	return _strip(words, pages * 2)


func _status_panel() -> Image:
	return _cached(&"status panel", func() -> Image:
		if engine == &"emerald":
			return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes("status_map"), Gen3Canvas.colors(_assets.bytes("palette")), STATUS.size)
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes("info_map"), Gen3Canvas.colors(_assets.bytes("palette")), STATUS.size, {"stride": WIDE, "from": STATUS.position}))


func _detail_panel(page: int) -> Image:
	return _cached([&"panel", page], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("palette"))
		if engine == &"emerald":
			return Gen3Canvas.tilemap(_assets.bytes("tiles"), _assets.bytes("power_map" if page == Gen3SummaryScreen.MOVES else "appeal_map"), colors, PANEL.size)
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), _map(page, false), colors, PANEL.size, {"stride": WIDE, "from": PANEL.position}))


func _draw_layer(canvas: Gen3Canvas, screen: Gen3SummaryScreen, page: int, x: int) -> void:
	if page == 0:
		return
	var from := Vector2i(x, 0)
	if page >= Gen3SummaryExtra.FIRST:
		canvas.draw(extra(screen, page), from)
		return
	canvas.draw(_page(screen, page), from)
	if page == Gen3SummaryScreen.SKILLS:
		canvas.draw(_exp_bar(int(facts.experience(screen.mon)["ticks"])), from + EXP_BAR.position * 8)
		return
	var shown: int = screen.detail_columns
	if shown > 0:
		canvas.draw(_detail_panel(page), from + (PANEL.position + Vector2i(PANEL.size.x - shown, 0)) * 8, Rect2i(0, 0, shown * 8, PANEL.size.y * 8))
		if page > Gen3SummaryScreen.MOVES and shown == PANEL.size.x:
			_draw_hearts(canvas, from, screen.shown_move())


func _exp_bar(ticks: int) -> Image: # `DrawExperienceProgressBar`.
	var words: Array = []
	for tile: int in EXP_BAR.size.x:
		words.append(EXP_TILES.x + clampi(ticks - tile * 8, 0, 8))
	return _strip(words, EXP_BAR.size.x)


func _draw_hearts(canvas: Gen3Canvas, from: Vector2i, move: int) -> void: # `DrawContestMoveHearts`.
	for kind: int in 2:
		var filled: int = facts.hearts(move, kind == 1) if move != 0 else 0
		var words: Array = []
		for heart: int in HEARTS_SHOWN:
			words.append(HEART_TILES[kind][0 if heart < filled else 1])
		canvas.draw(_strip(words, HEARTS[kind].size.x), from + HEARTS[kind].position * 8)


func _draw_icons(canvas: Gen3Canvas, screen: Gen3SummaryScreen) -> void:
	if screen.page == Gen3SummaryScreen.INFO:
		var own: Array = types(screen.mon)
		for index: int in own.size():
			canvas.draw(type_icon(own[index]), Vector2i(120 + 40 * index, 48))
	if screen.page not in [Gen3SummaryScreen.MOVES, Gen3SummaryScreen.LAST]:
		return
	for row: int in screen.rows():
		var move: int = screen.move_at(row)
		if move != 0:
			var type: int = int(data.move(move)["type"]) if screen.page == Gen3SummaryScreen.MOVES else Gen3SummaryFacts.CATEGORIES + facts.contest(move).y
			canvas.draw(type_icon(type), (layout["move_icon"] as Vector2i) + Vector2i(0, row * 16))
	if not screen.choosing:
		return
	var blinked: bool = screen.blink % BLINK < BLINK_SHOWN
	if screen.swapping >= 0:
		_draw_selector(canvas, screen.slot, true)
		if blinked:
			_draw_selector(canvas, screen.swapping, false)
	elif blinked:
		_draw_selector(canvas, screen.slot, false)


func _draw_selector(canvas: Gen3Canvas, row: int, held: bool) -> void: # Ten sprites: an end, eight middles and the end turned over.
	canvas.draw(_cached([&"selector", held], func() -> Image:
		var sheet: Image = _sheet("selector", "selector_palette", 2)
		var out := Image.create_empty(160, 16, false, Image.FORMAT_RGBA8)
		var from: int = 6 if held else 4
		for part: int in 10:
			var piece: Image = sheet.get_region(Rect2i(0, (from + (0 if part in [0, 9] else 1)) * 16, 16, 16))
			out.blit_rect(Gen3Canvas.flipped(piece) if part == 9 else piece, Rect2i(0, 0, 16, 16), Vector2i(part * 16, 0))
		return out), (layout["selector"] as Vector2i) + Vector2i(0, row * 16))


func _say(target: Image, place: Variant, text: Variant, ink: String = "title") -> int:
	if place is Rect2i:
		font.draw_centered(target, place, text, _inks[ink])
		return 0
	return font.draw(target, place, text, _inks[ink])


func _say_right(target: Image, right: Vector2i, text: Variant, ink: String = "title") -> void:
	font.draw_right(target, right, text, _inks[ink])


func _tiles(target: Image, at: Vector2i, tile: int, bank: int) -> void: # Ruby's own 8x16 characters: ID, No, PP and the A button.
	var image: Image = _cached([&"characters", tile, bank], func() -> Image:
		var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("font_palette"))
		var source: PackedInt32Array = palette("text_palette")
		colors[9] = source[3]
		if bank == 8:
			for pair: Array in [[1, 14], [8, 15], [15, 14], [9, 15]]:
				colors[pair[0]] = source[pair[1]]
		return Gen3Canvas.tiles(_assets.bytes("text_tiles"), colors, 1, tile * 2, 2))
	target.blend_rect(image, Rect2i(0, 0, 8, 16), at)


func _print_mon(target: Image, screen: Gen3SummaryScreen) -> void: # What stays under every page: the number, names, level and gender.
	var mon: Dictionary = screen.mon
	var egg: bool = bool(mon["egg"])
	if egg:
		_say(target, layout["egg_name"], String(mon["nickname"]))
		return
	var ink: String = "dex_shiny" if Gen3Mon.is_shiny(mon) else "dex"
	var number: int = facts.dex_number(mon)
	if number != 0 and engine == &"ruby":
		_tiles(target, Vector2i(8, 16), 2, 8 if ink == "dex_shiny" else 15)
		_say(target, Vector2i(17, 16), "%03d" % number, ink)
	elif number != 0:
		_say(target, Vector2i(8, 17), "<EXTRA_SYMBOL 8><CLEAR 1>%03d" % number, ink)
	_say(target, layout["name"], String(mon["nickname"]))
	if screen.detail_columns > 0:
		return
	_say(target, layout["species"], "/" + String(data.species(int(mon["species"]))["name"]))
	_say(target, layout["level"], ("<LV>" if engine == &"ruby" else "<EXTRA_SYMBOL 5>") + str(int(mon["level"])))
	var gender: String = facts.gender(mon)
	if not gender.is_empty():
		_say(target, layout["gender"], gender, "male" if gender == "♂" else "female")
	if screen.status != 0 and screen.status_columns == STATUS.size.x:
		_say(target, layout["status"], screen.words("status"))


func _print_page(target: Image, screen: Gen3SummaryScreen) -> void:
	if screen.page >= Gen3SummaryExtra.FIRST:
		_say(target, layout["title"], Gen3SummaryExtra.title(screen.page))
		return
	_say(target, layout["title"], screen.words(TITLES[screen.page]))
	_print_prompt(target, screen)
	match screen.page:
		Gen3SummaryScreen.INFO:
			_print_info(target, screen)
		Gen3SummaryScreen.SKILLS:
			_print_skills(target, screen)
		_:
			_print_moves(target, screen)


func _print_prompt(target: Image, screen: Gen3SummaryScreen) -> void:
	if screen.page == Gen3SummaryScreen.SKILLS or screen.selecting:
		return
	var text: String = screen.words("prompt_cancel" if screen.page == Gen3SummaryScreen.INFO else ("prompt_switch" if screen.choosing and not screen.locked else "prompt_info"))
	if engine == &"ruby":
		_tiles(target, Vector2i(184, 0), 5, 15)
		_tiles(target, Vector2i(192, 0), 6, 15)
		_say(target, layout["prompt"], text, "prompt")
		return
	var left: int = (layout["prompt"] as Vector2i).x - font.width(text)
	var button: Image = _cached(&"button", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("buttons"), Gen3Canvas.colors(_assets.bytes("palette").slice(7 * 32, 8 * 32)), 2, 0, 4))
	target.blend_rect(button, Rect2i(0, 0, 16, 16), Vector2i(left - 16, 0))
	_say(target, Vector2i(left, 1), text, "prompt")


func _print_info(target: Image, screen: Gen3SummaryScreen) -> void:
	var mon: Dictionary = screen.mon
	var egg: bool = bool(mon["egg"])
	if bool(mon.get("rental", false)):
		_say(target, layout["trainer"], screen.words("rental"))
	else:
		_print_owner(target, screen)
	_say(target, layout["type"], screen.words("type"), "body")
	if egg:
		_say(target, layout["ability"], screen.words(facts.egg_state(mon)), "body")
		_say(target, layout["memo"], screen.words(facts.egg_origin(mon)), "body")
		return
	var ability: Dictionary = data.ability(Gen3Mon.ability(data, mon))
	_say(target, layout["ability"], String(ability["name"]))
	_say(target, layout["ability_text"], String(ability["description"]), "body")
	stressed(target, layout["memo"], facts.memo(mon, screen.words), _inks["body"], _inks["stress"])


func _print_owner(target: Image, screen: Gen3SummaryScreen) -> void:
	var mon: Dictionary = screen.mon
	var egg: bool = bool(mon["egg"])
	var marks: String = screen.words("five_marks")
	var pen: int = _say(target, layout["trainer"], screen.words("trainer"))
	_say(target, Vector2i(pen, (layout["trainer"] as Vector2i).y), marks if egg else String(mon["ot_name"]), "title" if egg else ("his" if int(mon.get("ot_gender", 0)) == 0 else "hers"))
	var number: String = marks if egg else "%05d" % (int(mon["ot_id"]) & 0xFFFF)
	if engine == &"ruby":
		_tiles(target, Vector2i(176, 32), 0, 15)
		_tiles(target, Vector2i(184, 32), 2, 15)
		_say(target, Vector2i(193, 32), number)
	else:
		_say_right(target, layout["id_right"], screen.words("id_number") + number)


func _print_skills(target: Image, screen: Gen3SummaryScreen) -> void:
	var mon: Dictionary = screen.mon
	var stats: Array = mon["stats"]
	var item: int = int(mon.get("item", 0))
	var ribbons: int = Gen3SummaryFacts.ribbons(mon)
	_say(target, layout["item"], screen.words("nothing") if item == 0 else String(data.item(item)["name"]), "body")
	var counted: String = screen.words("ribbons", {1: ribbons})
	_say(target, layout["ribbons"], screen.words("nothing") if ribbons == 0 else (counted.trim_suffix("00") + "%02d" % ribbons if engine == &"ruby" else counted), "body")
	for row: int in LEFT_STATS.size():
		var y: int = int(layout["row"]) + row * 16
		_say(target, Rect2i((layout["left"] as Rect2i).position.x, y, 42, 16), screen.words(LEFT_STATS[row]))
		_say(target, Rect2i((layout["right"] as Rect2i).position.x, y, 36, 16), screen.words(RIGHT_STATS[row]))
		if row > 0:
			_stat(target, "stat", y, int(stats[row]))
		_stat(target, "side_stat" if engine == &"ruby" else "side", y, int(stats[RIGHT_ORDER[row]]))
	var ends: Vector2i = layout["hp"]
	_say_right(target, Vector2i(ends.x, layout["row"]), str(int(mon["hp"])), "body")
	_say(target, Vector2i(ends.x, layout["row"]), "/", "body")
	_say_right(target, Vector2i(ends.y, layout["row"]), str(int(stats[0])), "body")
	var gained: Dictionary = facts.experience(mon)
	for row: int in 2:
		var at: Vector2i = (layout["exp"] as Vector2i) + Vector2i(0, row * 16)
		_say(target, at, screen.words(["exp_points", "next_level"][row]))
		_say_right(target, Vector2i(layout["exp_right"], at.y), str(int(gained[["points", "next"][row]])), "body")


func _stat(target: Image, name: String, y: int, value: int) -> void: # Ruby centres them, Emerald sets them right.
	if layout.has(name):
		var area: Rect2i = layout[name]
		_say(target, Rect2i(area.position.x, y, area.size.x, 16), str(value), "body")
	else:
		_say_right(target, Vector2i(layout["%s_right" % name], y), str(value), "body")


func _print_moves(target: Image, screen: Gen3SummaryScreen) -> void:
	var from: Vector2i = layout["move"]
	for row: int in screen.rows():
		var at: Vector2i = from + Vector2i(0, row * 16)
		var move: int = screen.move_at(row)
		if row == Gen3Mon.MOVES and move == 0:
			_say(target, at, screen.words("fifth_cancel"))
		elif move == 0:
			_say(target, at, screen.words("one_dash"))
			var area: Rect2i = layout["pp_dashes"]
			_say(target, Rect2i(area.position.x, at.y, area.size.x, 16) if area.size.x > 0 else Vector2i(area.position.x, at.y), screen.words("two_dashes"), "body" if engine == &"ruby" else "pp3")
		else:
			var new_ink: String = "battle" if screen.page == Gen3SummaryScreen.MOVES else "contest"
			_say(target, at, String(data.move(move)["name"]), new_ink if row == Gen3Mon.MOVES else "title")
			_print_pp(target, at.y, screen.pp_at(row))
	if screen.refused:
		_say(target, layout["move_text"], screen.words("hm_kept"), "body")
	elif screen.choosing and screen.shown_move() != 0:
		_print_detail(target, screen, screen.shown_move())


func _print_pp(target: Image, y: int, pp: Vector2i) -> void: # What is left and the most.
	if engine == &"emerald":
		_say_right(target, Vector2i((layout["pp"] as Vector2i).x, y), "<EXTRA_SYMBOL 6>%s/%s" % [_padded(pp.x), _padded(pp.y)], "pp%d" % Gen3SummaryFacts.emerald_pp(pp.x, pp.y))
		return
	var ends: Vector2i = layout["pp_ends"]
	_tiles(target, Vector2i((layout["pp"] as Vector2i).x - 8, y), 1, 15)
	_say_right(target, Vector2i(ends.x, y), str(pp.x), "body")
	_say(target, Vector2i(ends.x, y), "/", "body")
	_say_right(target, Vector2i(ends.y, y), str(pp.y), "body")


static func _padded(number: int) -> String: # `STR_CONV_MODE_RIGHT_ALIGN` to two digits, with a digit's width of space.
	return str(number) if number > 9 else "<CLEAR 6>%d" % number


func _print_detail(target: Image, screen: Gen3SummaryScreen, move: int) -> void: # The chosen move's description and, once its panel is out, its numbers.
	var battle: bool = screen.page == Gen3SummaryScreen.MOVES
	_say(target, layout["move_text"], facts.text("move_text", move - 1) if battle else facts.text("contest_text", facts.contest(move).x), "body")
	if screen.detail_columns < PANEL.size.x:
		return
	var row: Dictionary = data.move(move)
	var labels: Array = [["power", int(row["power"]) if int(row["power"]) >= 2 else 0], ["accuracy", int(row["accuracy"])]] if battle else [["appeal", -1], ["jam", -1]]
	for index: int in labels.size():
		var at: Vector2i = (layout["label"] as Vector2i) + Vector2i(0, index * 16)
		_say(target, at, screen.words(labels[index][0]))
		if battle:
			var value: String = "---" if int(labels[index][1]) == 0 else str(int(labels[index][1]))
			if engine == &"ruby":
				_say_right(target, Vector2i((layout["value"] as Rect2i).end.x, at.y), value, "body")
			else:
				_say_right(target, Vector2i((layout["value"] as Vector2i).x + 18, at.y), value, "body")
