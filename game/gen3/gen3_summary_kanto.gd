class_name Gen3SummaryKanto
extends Gen3SummaryView # FireRed and LeafGreen's three summary pages, and the one that tells a move's numbers.

const LINE: Dictionary = {"line": 14}
const PAGE_MAPS: Array[String] = ["info_map", "skills_map", "moves_map", "detail_map"]
const TITLES: Array[String] = ["page_info", "page_skills", "page_moves", "page_moves"]
const HEADER := Rect2i(0, 0, 30, 2) # Rows a page's own map leaves to the ones under it.
const NAME_BAR := Rect2i(0, 2, 15, 2)
const PROGRESS_AT := Vector2i(13, 0) # A cell further left for each page a mod adds.
const PROGRESS_BASE: int = 345 # `PokeSum_DrawPageProgressTiles`' first tile.
const PROGRESS: Dictionary = { # Six columns of an upper and a lower tile from it.
	"egg": [17, 33, 48, 64, 2, 2, 2, 2, 2, 2, 2, 2], "page 3": [49, 65, 1, 19, 49, 65, 1, 19, 50, 66, 48, 64], "forget": [1, 19, 1, 19, 1, 19, 1, 19, 50, 66, 48, 64],
}
const PROGRESS_STEPS: Dictionary = {"past": [49, 65, 1, 19], "current": [17, 33, 16, 32], "next": [18, 34, 20, 36], "last_current": [17, 33, 48, 64], "last_next": [18, 34, 21, 37]} # A page's two columns.
const ROW: int = 28 # From one move to the next.
const PICTURE := Vector2i(28, 33)
const PICTURE_TOP: int = 32 # Where the window that clips its bounces starts.
const HP_BAR := Vector2i(168, 32)
const EXP_BAR := Vector2i(152, 128)
const FULL_CELL: int = 8
const BOUNCES: Array = [[-1, 0, 1], [-2, -1, 0, 1, 2], [-3, -2, -1, 0, 1, 2, 3], [-5, -3, -1, 0, 1, 3, 5]] # `sMonPicBounceYDelta_*` from under 60% of its HP to all.
const BOUNCE_STEP: int = 3
const SHAKES: Array = [[1, 1, 0, -1, -1, 0, -1, -1, 0, 1, 1], [2, 1, 0, -1, -2, 0, -2, -1, 0, 1, 2], [2, 1, 1, 0, -1, -1, -2, 0, -2, -1, -1, 0, 1, 1, 2]] # `sEggPicShakeXDelta_*`.
const SHAKE_WAITS: Array[int] = [120, 90, 60]
const REPEATS: int = 2
const BLINK: int = 61
const INKS: Dictionary = { # A palette, then the ink and shadow: `sLevelNickTextColors` and `sPrintMoveTextColors`.
	"pane": ["window", 14, 10], "title": ["header_palette", 1, 2], "male": ["header_palette", 9, 8], "female": ["header_palette", 5, 4],
	"move": ["moves_palette", 7, 8], "pp0": ["moves_palette", 7, 8], "pp1": ["moves_palette", 1, 2], "pp2": ["moves_palette", 3, 4], "pp3": ["moves_palette", 5, 6],
}
const TYPE_ICONS := Vector2i(120, 21)

var _bag: Gen3BagView
var _inks: Dictionary = {}


func _init(game_data: GameData, summary_facts: Gen3SummaryFacts, screen_font: Gen3Font) -> void:
	super(game_data, summary_facts, screen_font)
	var window: PackedInt32Array = Gen3Canvas.colors(data.gen3_assets(&"bag_ui").bytes("info_palette_1"), true)
	for name: String in INKS:
		var row: Array = INKS[name]
		_inks[name] = inks(window if row[0] == "window" else palette(row[0]), row[1], row[2])
	font.keypad = Gen3Canvas.colors(_assets.bytes("header_palette"))


func type_icon(type: int) -> Image: # `BlitMenuInfoIcon`.
	return _cached([&"type", type], func() -> Image: return Gen3BagView.info_icon(data.gen3_assets(&"bag_ui"), Gen3BagView.TYPE_ICONS[type], 32))


func draw(canvas: Gen3Canvas, screen: Gen3SummaryScreen) -> void:
	var detail: bool = screen.page == Gen3SummaryScreen.LAST
	canvas.draw(_base(screen, detail), Vector2i.ZERO)
	for layer: Array in screen.layers():
		canvas.draw(_page(screen, mini(int(layer[0]), Gen3SummaryScreen.MOVES if int(layer[0]) >= Gen3SummaryExtra.FIRST else Gen3SummaryScreen.LAST)), Vector2i(int(layer[1]), 0))
		if int(layer[0]) >= Gen3SummaryExtra.FIRST:
			canvas.draw(extra(screen, int(layer[0])), Vector2i(int(layer[1]), 0))
		if int(layer[0]) == Gen3SummaryScreen.SKILLS:
			_draw_bars(canvas, screen, int(layer[1]))
	canvas.draw(_progress(screen), _progress_at(screen) * 8)
	if screen.slide.is_empty() or Gen3SummaryScreen.LAST in [screen.page, int(screen.slide["page"])]:
		canvas.draw(_layer(&"header", [screen.index, screen.page], _print_header.bind(screen)), Vector2i.ZERO)
	if screen.slide.is_empty():
		canvas.draw(_layer(&"page", screen.printed(), _print_page.bind(screen)), Vector2i.ZERO)
	_draw_mon(canvas, screen, detail)
	if detail and screen.slide.is_empty():
		_draw_cursor(canvas, screen)


func _colors(screen: Gen3SummaryScreen) -> PackedInt32Array: # A shiny Pokémon's page takes the last two palettes for its first two.
	var bytes: PackedByteArray = _assets.bytes("palette")
	if Gen3Mon.is_shiny(screen.mon) and not bool(screen.mon["egg"]):
		bytes = bytes.slice(6 * 32, 7 * 32) + bytes.slice(5 * 32, 6 * 32) + bytes.slice(2 * 32)
	return Gen3Canvas.colors(bytes)


func _shade(screen: Gen3SummaryScreen) -> bool:
	return Gen3Mon.is_shiny(screen.mon) and not bool(screen.mon["egg"])


func _base(screen: Gen3SummaryScreen, detail: bool) -> Image:
	return _cached([&"base", detail, _shade(screen), screen.extra_pages], func() -> Image:
		var map: PackedByteArray = patched(_assets.bytes("base_detail_map" if detail else "base_map"), Rect2i(_progress_at(screen), Vector2i(6 + screen.extra_pages * 2, 2)))
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), map, _colors(screen), VIEW, {"stride": WIDE}))


func _page(screen: Gen3SummaryScreen, page: int) -> Image:
	var egg: bool = bool(screen.mon["egg"]) and page == 0
	return _cached([&"page", page, egg, _shade(screen)], func() -> Image:
		var map: PackedByteArray = patched(patched(_assets.bytes("egg_map" if egg else PAGE_MAPS[page]), HEADER), NAME_BAR)
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), map, _colors(screen), VIEW, {"stride": WIDE}))


func _progress_at(screen: Gen3SummaryScreen) -> Vector2i:
	return PROGRESS_AT - Vector2i(screen.extra_pages, 0)


static func _progress_tiles(page: int, pages: int) -> Array:
	var out: Array = []
	for step: int in pages:
		out += PROGRESS_STEPS["past" if step < page else ("last_" if step == pages - 1 else "") + ("current" if step == page else "next")]
	return out


func _progress(screen: Gen3SummaryScreen) -> Image:
	var kind: String = "egg" if bool(screen.mon["egg"]) else ("forget" if screen.new_move != 0 else "page %d" % screen.page)
	return _cached([&"progress", kind, _shade(screen)], func() -> Image:
		var tiles: Array = PROGRESS[kind] if PROGRESS.has(kind) else _progress_tiles(screen.page - int(screen.page >= Gen3SummaryExtra.FIRST), PAGE_MAPS.size() - 1 + screen.extra_pages)
		var words: Array = []
		for row: int in 2:
			for column: int in tiles.size() / 2:
				words.append(PROGRESS_BASE + int(tiles[column * 2 + row]))
		return Gen3Canvas.tilemap(_assets.bytes("tiles"), cells(words), _colors(screen), Vector2i(words.size() / 2, 2)))


static func bar(points: int, most: int, cells_across: int, steps: int) -> Array[int]: # `UpdateHpBarObjs` and `UpdateExpBarObjs`: how full each cell of a bar is.
	var out: Array[int] = []
	out.resize(cells_across)
	out.fill(0)
	var each: int = maxi(most * 4 / cells_across, 1)
	var left: int = points * 4
	var cell: int = 0
	while left > each and cell < cells_across - 1:
		left -= each
		out[cell] = FULL_CELL
		cell += 1
	out[cell] = FULL_CELL if points == most else mini(left * steps / each, FULL_CELL)
	return out


func _draw_bars(canvas: Gen3Canvas, screen: Gen3SummaryScreen, x: int) -> void:
	var mon: Dictionary = screen.mon
	var hp: int = int(mon["hp"])
	var most: int = int(mon["stats"][0])
	var level: int = Gen3PartyView.level(hp, most)
	var shade: String = "bar_palette" if level in [Gen3PartyView.GREEN, Gen3PartyView.FULL] else ("bar_yellow" if level == Gen3PartyView.YELLOW else "bar_red")
	_draw_bar(canvas, "hp_bar", shade, HP_BAR + Vector2i(x, 0), bar(hp, most, 6, 6))
	var gained: Dictionary = facts.experience(mon)
	var points: int = int(gained["points"]) - Gen3Mon.exp_for_level(data, int(mon["species"]), int(mon["level"]))
	var full: bool = int(mon["level"]) >= Gen3Mon.MAX_LEVEL
	_draw_bar(canvas, "exp_bar", "bar_palette", EXP_BAR + Vector2i(x, 0), bar(0 if full else points, 1 if full else points + int(gained["next"]), 8, 8))


func _draw_bar(canvas: Gen3Canvas, name: String, shade: String, at: Vector2i, filled: Array[int]) -> void: # Two cells of label, the bar's own and its end.
	canvas.draw(_cached([name, shade, filled], func() -> Image:
		var sheet: Image = _sheet(name, shade, 1)
		var frames: Array = [9, 10] + filled + [11]
		var out := Image.create_empty(frames.size() * 8, 8, false, Image.FORMAT_RGBA8)
		for cell: int in frames.size():
			out.blit_rect(sheet, Rect2i(0, int(frames[cell]) * 8, 8, 8), Vector2i(cell * 8, 0))
		return out), at)


func _draw_mon(canvas: Gen3Canvas, screen: Gen3SummaryScreen, detail: bool) -> void:
	var mon: Dictionary = screen.mon
	var egg: bool = bool(mon["egg"])
	if detail:
		canvas.draw(Gen3Pictures.icon(data, mon, 0), Vector2i(8, 16))
	else:
		canvas.draw(ball(int(mon.get("ball", 0))), Vector2i(98, 80))
		var at: Vector2i = PICTURE + _shake(screen)
		var hidden: int = maxi(PICTURE_TOP - at.y, 0)
		canvas.draw(portrait(mon), at + Vector2i(0, hidden), Rect2i(0, hidden, 64, 64 - hidden))
	if egg:
		return
	if screen.status != 0:
		canvas.draw(status_icon(screen.status), Vector2i(0, 41 if detail else 34))
	elif Gen3SummaryFacts.was_infected(mon) and not detail:
		canvas.draw(_sheet("cured", "cured_palette", 1), Vector2i(110, 88))
	if Gen3Mon.is_shiny(mon):
		canvas.draw(_sheet("star", "star_palette", 1), Vector2i(4, 20) if detail else Vector2i(102, 36))
	if int(mon.get("markings", 0)) != 0 and not detail:
		canvas.draw(markings(int(mon["markings"])), Vector2i(4, 87))


func _shake(screen: Gen3SummaryScreen) -> Vector2i: # `SpriteCB_PokeSum_MonPicSprite` bounces a Pokémon by its HP, `SpriteCB_PokeSum_EggPicShake` an Egg by how near it is.
	var mon: Dictionary = screen.mon
	if bool(mon["egg"]):
		var near: int = ["egg_some", "egg_soon", "egg_soonest"].find(facts.egg_state(mon))
		if near < 0:
			return Vector2i.ZERO
		var steps: Array = SHAKES[near]
		var turn: int = SHAKE_WAITS[near] + steps.size()
		return Vector2i.ZERO if screen.seen >= turn * REPEATS else Vector2i(_sum(steps, screen.seen % turn - SHAKE_WAITS[near]), 0)
	var percent: int = int(mon["hp"]) * 100 / maxi(int(mon["stats"][0]), 1)
	var deltas: Array = BOUNCES[3 if percent >= 100 else (2 if percent >= 80 else (1 if percent >= 60 else 0))]
	var step: int = screen.seen / BOUNCE_STEP - 1
	return Vector2i.ZERO if step < 0 or step >= deltas.size() * REPEATS else Vector2i(0, _sum(deltas, step % deltas.size()))


static func _sum(deltas: Array, last: int) -> int:
	var total: int = 0
	for index: int in last + 1:
		total += int(deltas[index])
	return total


func _draw_cursor(canvas: Gen3Canvas, screen: Gen3SummaryScreen) -> void: # `SpriteCB_MoveSelectionCursor`: the slot being moved blinks under the other.
	if screen.swapping < 0:
		_draw_frame(canvas, screen.slot, 0)
		return
	_draw_frame(canvas, screen.slot, 1)
	if screen.blink / BLINK % 2 == 0:
		_draw_frame(canvas, screen.swapping, 0)


func _draw_frame(canvas: Gen3Canvas, row: int, style: int) -> void:
	for side: int in 2:
		canvas.draw(_sheet(["cursor_left", "cursor_right"][side], "cursor_palette", 8), Vector2i(120 + side * 64, 18 + ROW * row), Rect2i(0, style * 32, 64, 32))


func _say(target: Image, place: Vector2i, text: String, ink: String = "pane") -> void:
	font.draw(target, place, text, _inks[ink], Gen3Font.NORMAL, LINE)


func _say_right(target: Image, right: Vector2i, text: String, ink: String = "pane") -> void:
	font.draw_right(target, right, text, _inks[ink])


func _print_header(target: Image, screen: Gen3SummaryScreen) -> void: # `PokeSum_PrintPageHeaderText`.
	var mon: Dictionary = screen.mon
	var more: bool = screen.page >= Gen3SummaryExtra.FIRST
	_say(target, Vector2i(4, 1), Gen3SummaryExtra.title(screen.page) if more else screen.words(TITLES[screen.page]), "title")
	var controls: String = "prompt_page" if more else ["prompt_page_cancel", "prompt_page", "prompt_info", "prompt_switch"][screen.page]
	if bool(mon["egg"]):
		controls = "prompt_cancel"
	elif screen.selecting:
		controls = "prompt_delete"
	elif screen.page == Gen3SummaryScreen.LAST and screen.locked:
		controls = "prompt_pick"
	font.draw_right(target, Vector2i(236, 0), screen.words(controls), _inks["title"], Gen3Font.SMALL)
	if bool(mon["egg"]):
		return
	if screen.page != Gen3SummaryScreen.LAST:
		_say(target, Vector2i(4, 18), "<EXTRA_SYMBOL 5>" + str(int(mon["level"])), "title")
	_say(target, Vector2i(40, 18), String(mon["nickname"]), "title")
	var gender: String = facts.gender(mon)
	if not gender.is_empty():
		_say(target, Vector2i(105, 18), gender, "male" if gender == "♂" else "female")


func _print_page(target: Image, screen: Gen3SummaryScreen) -> void:
	match screen.page:
		Gen3SummaryScreen.INFO:
			_print_info(target, screen)
		Gen3SummaryScreen.SKILLS:
			_print_skills(target, screen)
		Gen3SummaryScreen.MOVES, Gen3SummaryScreen.LAST:
			_print_moves(target, screen)


func _print_info(target: Image, screen: Gen3SummaryScreen) -> void: # `PrintInfoPage` and `PokeSum_PrintTrainerMemo`.
	var mon: Dictionary = screen.mon
	if bool(mon["egg"]):
		_say(target, Vector2i(167, 35), String(mon["nickname"]))
		_say(target, Vector2i(127, 61), screen.words(facts.egg_state(mon)))
		_say(target, Vector2i(8, 115), screen.words(facts.egg_origin(mon)))
		return
	var number: int = facts.dex_number(mon)
	var item: int = int(mon.get("item", 0))
	_say(target, Vector2i(167, 21), "%03d" % number if number != 0 else screen.words("dex_unknown"))
	_say(target, Vector2i(167, 35), String(data.species(int(mon["species"]))["name"]))
	var own: Array = types(mon)
	for index: int in own.size():
		target.blend_rect(type_icon(own[index]), Rect2i(0, 0, 32, 12), Vector2i(167 + 36 * index, 51))
	_say(target, Vector2i(167, 65), String(mon["ot_name"]))
	_say(target, Vector2i(167, 80), "%05d" % (int(mon["ot_id"]) & 0xFFFF))
	_say(target, Vector2i(167, 95), screen.words("nothing") if item == 0 else String(data.item(item)["name"]))
	_say(target, Vector2i(8, 115), facts.memo(mon, screen.words))


func _print_skills(target: Image, screen: Gen3SummaryScreen) -> void: # `PrintSkillsPage`.
	var mon: Dictionary = screen.mon
	var stats: Array = mon["stats"]
	_say_right(target, Vector2i(237, 20), "%d/%d" % [int(mon["hp"]), int(stats[0])])
	for row: int in 5:
		_say_right(target, Vector2i(237, 38 + 13 * row), str(int(stats[[1, 2, 4, 5, 3][row]])))
	var gained: Dictionary = facts.experience(mon)
	_say_right(target, Vector2i(238, 103), str(int(gained["points"])))
	_say_right(target, Vector2i(238, 116), str(int(gained["next"])))
	_say(target, Vector2i(74, 103), screen.words("exp_points"))
	_say(target, Vector2i(74, 116), screen.words("next_level"))
	var ability: Dictionary = data.ability(Gen3Mon.ability(data, mon))
	_say(target, Vector2i(74, 129), String(ability["name"]))
	_say(target, Vector2i(10, 143), String(ability["description"]))


func _print_moves(target: Image, screen: Gen3SummaryScreen) -> void: # `PokeSum_PrintMoveName`.
	for row: int in screen.rows():
		var at := Vector2i(163, 21 + ROW * row)
		var move: int = screen.move_at(row)
		if move == 0:
			_say(target, at, screen.words("fifth_cancel" if row == Gen3Mon.MOVES else "one_dash"), "move")
			if row < Gen3Mon.MOVES:
				_say(target, at + Vector2i(33, 11), screen.words("pp"), "move")
				_say(target, at + Vector2i(43, 11), screen.words("two_dashes"), "move")
			continue
		var pp: Vector2i = screen.pp_at(row)
		var ink: String = "pp%d" % Gen3SummaryFacts.kanto_pp(pp.x, pp.y)
		target.blend_rect(type_icon(int(data.move(move)["type"])), Rect2i(0, 0, 32, 12), Vector2i(123, at.y))
		_say(target, at, String(data.move(move)["name"]), "move")
		_say(target, at + Vector2i(33, 11), screen.words("pp"), ink)
		_say_right(target, at + Vector2i(55, 11), str(pp.x), ink)
		_say(target, at + Vector2i(55, 11), "/", ink)
		_say_right(target, at + Vector2i(73, 11), str(pp.y), ink)
	if screen.page == Gen3SummaryScreen.LAST:
		_print_detail(target, screen)


func _print_detail(target: Image, screen: Gen3SummaryScreen) -> void: # `PokeSum_PrintSelectedMoveStats` beside the Pokémon's own types.
	var own: Array = types(screen.mon)
	for index: int in own.size():
		target.blend_rect(type_icon(own[index]), Rect2i(0, 0, 32, 12), Vector2i(48 + 36 * index, 35))
	if screen.refused:
		_say(target, Vector2i(7, 98), screen.words("hm_kept"))
		return
	var move: int = screen.shown_move()
	if move == 0:
		return
	var row: Dictionary = data.move(move)
	_say(target, Vector2i(57, 57), str(int(row["power"])) if int(row["power"]) >= 2 else "---")
	_say(target, Vector2i(57, 71), str(int(row["accuracy"])) if int(row["accuracy"]) != 0 else "---")
	_say(target, Vector2i(7, 98), facts.text("move_text", move - 1))
