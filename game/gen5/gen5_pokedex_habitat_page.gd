class_name Gen5PokedexHabitatPage
extends Gen5PokedexScreen
## Who lives in one place (`pokedex_habitat.c`), and the stamps for having found them all. It answers `{"to": &"entry" | &"back" | &"closed"}`.

const LAND_LINES: Array[int] = [0, 5, 10, 15, 35, 30, 40] ## In the texts, by what the place's ground is; the four seasons' come after each.
const LINES: Array[int] = [0, 20, 25] ## By [enum Gen5Habitats.Kind].
enum Line { NOBODY = 40, ENTRY = 50, NAME, SEEN_FIRST = 57, CAUGHT_FIRST, ALL }
const NAME_AREA := Rect2i(1, 0, 31, 3)
const NAME_ROW: int = 4
const TEXT_AREA := Rect2i(1, 0, 31, 5)
const TEXT_INK := Vector3i(1, 2, 15)
const ENTRY_AREA := Rect2i(15, 21, 12, 3)
const ENTRY_INK := Vector3i(15, 1, 2)
const DOWN: int = 24 ## The map on the upper screen, under the name.
const LIST := Rect2i(4, 6, 25, 16) ## Tiles.
const ACROSS: int = 5
const CELL := Vector2i(5, 4)
const CELL_AT := Vector2i(48, 56)
const LAST_TOUCHED: int = 20
const MARK_AT := Vector2i(10, -2)
const PAPER_ROW: int = 9 ## Of a cell with somebody; then the one under the cursor and one without.
const PAPERS: Array[Vector2i] = [Vector2i(49, 9), Vector2i(50, 0), Vector2i(50, 3)] ## Members and rows, by kind.
const BAR_COLOURS: int = 8
const ICON_ROW: int = 11
const AREA_LOOKS := Vector3i(15, 29, 46)
const AREA_COLOURS: int = 5
const AREA_ROW: int = 7
const MAP_COLOURS: int = 5
const PLAYER_LOOK: int = 6
enum Look {
	CAUGHT = 9, SEEN, WAITING, TAB = 16, TAB_ON = 19, NEXT = 22, BEFORE = 24, STAMP_CAUGHT = 26, STAMP_SEEN, ENTRY, ENTRY_PUSHED, FRAME = 31,
	CAUGHT_STAMPED = 38, SEEN_STAMPED,
}
const TAB_AT := Vector2i(80, 184)
const WAITING_AT := Vector2i(82, 181)
const TAB_WIDE: int = 40
const TAB_AREA := Rect2i(68, 168, 24, 24)
const BEFORE_AT := Vector2i(20, 60)
const NEXT_AT := Vector2i(236, 60)
const SEASON_AREAS: Dictionary[int, Rect2i] = {-1: Rect2i(12, 52, 24, 24), 1: Rect2i(228, 52, 16, 24)}
const STAMP_AT := Vector2i(224, 20)
const ENTRY_AT := Vector2i(160, 180)
const ENTRY_TOUCH := Rect2i(96, 168, 117, 24)
const STAMP_BLANK: int = 20 ## At which it hits the paper.
const PACE: int = 6 ## Dots that the bars slide in a step.
const CHOSEN: StringName = &"SEQ_SE_SELECT1"
const TURNED: StringName = &"SEQ_SE_SELECT3"
const ALL_AREA := Rect2i(2, 10, 28, 5)
const FIRST_AREA := Rect2i(2, 8, 28, 9)
const ARROWS: Array[Gen5TouchBar.Round] = [Gen5TouchBar.Round.UP, Gen5TouchBar.Round.DOWN]

var habitats: Gen5Habitats
var areas: Array[Dictionary]
var index: int = 0
var kind: Gen5Habitats.Kind
var season: int
var _wanted: Gen5Habitats.Kind ## The kind that the player chose last, which not every place has.
var _map: Gen5TownMap
var _name: Gen4Window
var _text: Gen4Window
var _entry_text: Gen4Window
var _entry: Gen4Sprite
var _stamp: Gen4Sprite
var _area: Gen4Sprite
var _tabs: Array[Gen4Sprite] = []
var _waiting: Array[Gen4Sprite] = [] ## Marks of the tabs that a stamp waits behind.
var _turns: Dictionary[int, Gen4Sprite] = {} ## The seasons' arrows, by the way they turn.
var _icons: Array[Gen4Sprite] = []
var _shown: Array[int] = [] ## The species of the icons.
var _cursor: int = 0
var _pointing: bool = false ## At one of them.
var _lit: bool = false ## The cursor is in sight.
var _blinks: Array[Gen5Blink] = []
var _glow: int = GLOW_FROM


## [param alone] leaves out all places but the one it opens at.
func _init(game_data: GameData, game_state: Gen4State, alone: bool = false) -> void:
	super(game_data, game_state)
	texts = data.gen4_text(Gen5PokedexAreasPage.HABITAT_BANK)
	pace = PACE
	habitats = Gen5Habitats.new(dex)
	var kept: Dictionary = habitats.record()
	areas = habitats.open_areas()
	index = maxi(0, areas.map(func(area: Dictionary) -> int: return area["zone"]).find(int(kept.get("zone", 0))))
	if alone:
		areas = areas.slice(index, index + 1)
		index = 0
	season = int(kept.get("season", 0))
	_wanted = int(kept.get("kind", 0)) as Gen5Habitats.Kind
	kind = _wanted
	_open_map()
	_open_paper()
	_open_bar()
	if not areas.is_empty():
		_show_area()


func area() -> Dictionary:
	return areas[index]


func _open_map() -> void:
	_map = Gen5TownMap.new(data, state)
	top.colours.load(files, ARCHIVE, member(51))
	Gen5TownMap.draw(top, files, MIDDLE, BACK)
	for number: int in [MIDDLE, BACK]:
		top.layer(number).scroll.y = -DOWN
	put(top, BAR, 59, 129)
	_name = window(top, BAR, NAME_AREA, Gen5PokedexRowsPage.INK, NAME_ROW)
	top.sprite_colours.load(files, Gen5TownMap.PICTURES, Gen5TownMap.SPRITE_COLOURS, 0, MAP_COLOURS)
	top.sprite_colours.load(files, ARCHIVE, member(AREA_COLOURS), AREA_ROW, 1)
	var marks: Gen4Cells = Gen5TownMap.cells(files)
	_area = top.sprite(cells(AREA_LOOKS.x, AREA_LOOKS.y, AREA_LOOKS.z), 0, Vector2i.ZERO, 0, 1)
	_area.row = AREA_ROW
	if _map.here() != Gen5TownMap.NOWHERE:
		_mark(top, marks, PLAYER_LOOK, _map.point(_map.here()) + Vector2i(0, DOWN), 0, 0)
	for place: int in _map.count:
		if _map.look_of(place) >= 0:
			_mark(top, marks, _map.look_of(place), _map.point(place) + Vector2i(0, DOWN), 2, 2)


func _mark(screen: Gen4Surface, of: Gen4Cells, look: int, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = screen.sprite(of, look, at, priority, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _object(look: int, at: Vector2i, priority: int, order: int = 0) -> Gen4Sprite:
	return _mark(bottom, cells(57, 63, 73), look, at, priority, order)


func _open_paper() -> void:
	bottom.colours.load(files, ARCHIVE, member(49))
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW)
	put(bottom, BACK, 58, 115)
	put(bottom, MIDDLE, 58, 128)
	bottom.set_priority(BAR, 0)
	bottom.sprite_colours.load(files, ARCHIVE, member(53))
	bottom.sprite_colours.put(Gen5Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	_text = window(bottom, WINDOWS, TEXT_AREA, Vector2i(TEXT_INK.x, TEXT_INK.y))
	_text.colours(TEXT_INK.x, TEXT_INK.y, TEXT_INK.z)
	_entry_text = window(bottom, WINDOWS, ENTRY_AREA, Vector2i(ENTRY_INK.x, ENTRY_INK.y))
	_turns = {-1: _object(Look.BEFORE, BEFORE_AT, 1), 1: _object(Look.NEXT, NEXT_AT, 1)}
	_stamp = _object(Look.SEEN_STAMPED, STAMP_AT, 1)
	_blinks = [blink(bottom.sprite_colours, 53, Vector2i(1, 2), 1)]


func _open_bar() -> void:
	bar = Gen5TouchBar.new(bottom, data, BAR_COLOURS, {
		Gen5TouchBar.Round.UP: Gen5PokedexTabs.UP, Gen5TouchBar.Round.DOWN: Gen5PokedexTabs.DOWN, Gen5TouchBar.Round.CHECK: Gen5PokedexTabs.CHECK,
		Gen5TouchBar.Round.CLOSE: Gen5PokedexTabs.CLOSE, Gen5TouchBar.Round.RETURN: Gen5PokedexTabs.RETURN,
	})
	bar.apart = ARROWS
	bar.cover(Gen5TouchBar.Round.CHECK, Rect2i(184, 168, 24, 24))
	bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.HABITATS)
	_riders.append(_object(Look.FRAME, Gen4Surface.SIZE / 2, 1, 1))
	for each: int in LINES.size():
		_waiting.append(_object(Look.WAITING, WAITING_AT + Vector2i(each * TAB_WIDE, 0), 0))
		_tabs.append(_object(Look.TAB + each, TAB_AT + Vector2i(each * TAB_WIDE, 0), 0, 1))
	_entry = _object(Look.ENTRY, ENTRY_AT, 1)
	_riders.append_array(_waiting + _tabs + [_entry])
	_show_buttons()


func _show_buttons() -> void: ## Those of the list, or those of one of its Pokémon.
	bar.show(Gen5TouchBar.Round.CLOSE, not _pointing)
	bar.show(Gen5TouchBar.Round.CHECK, not _pointing)
	for arrow: Gen5TouchBar.Round in ARROWS:
		bar.show(arrow, not _pointing and areas.size() > 1)
	_entry.visible = _pointing
	_entry_text.fill(0)
	for way: int in _turns:
		_turns[way].visible = not _pointing and not areas.is_empty() and Gen5Habitats.by_season(area(), kind)
	for each: int in _tabs.size():
		_tabs[each].visible = not _pointing and not areas.is_empty() and each in _kinds()
	_show_waiting()


func _show_waiting() -> void:
	for each: int in _waiting.size():
		_waiting[each].visible = _tabs[each].visible and habitats.due(area(), each) != Gen5Habitats.Found.NOT_ALL


func _kinds() -> Array[int]:
	return habitats.kinds(area())


func _show_area() -> void:
	while kind not in _kinds():
		kind = ((kind + 1) % LINES.size()) as Gen5Habitats.Kind
	var place: int = _map.of_zone(_map.zone_shown(area()["zone"]))
	_area.visible = place != Gen5TownMap.NOWHERE
	if _area.visible:
		_area.play(_map.value(place, Gen5TownMap.LOOK))
		_area.position = _map.point(place, Gen5TownMap.AREA_X) + Vector2i(0, DOWN)
	_glow = GLOW_FROM
	_name.fill(0)
	_name.write(font, _place_name(), 0, 4)
	_show_kind()


func _place_name() -> String:
	return data.world_map_header(0, area()["zone"])["name"]


func _show_kind() -> void:
	bottom.colours.load(files, ARCHIVE, member(PAPERS[kind].x), PAPER_ROW, 3, PAPERS[kind].y)
	var from: int = PAPERS[kind].y
	_blinks.resize(1)
	_blinks.append(blink(bottom.colours, PAPERS[kind].x, Vector2i(from, from + 1), PAPER_ROW + 1))
	for each: int in _tabs.size():
		_tabs[each].play((Look.TAB_ON if each == kind else Look.TAB) + each)
		_tabs[each].speed = 0.0
	_show_species()
	_show_buttons()
	_show_stamp()
	_write_text()


func _show_species() -> void:
	for icon: Gen4Sprite in _icons:
		Gen4Talk.drop(icon)
	_icons.clear()
	_shown = habitats.met(area(), kind, season)
	bottom.layer(MIDDLE).repaint(LIST, PAPER_ROW + 2)
	for resident: int in habitats.residents(area(), kind, season):
		var species: int = Gen5Habitats.species_at(area(), resident)
		if not dex.has(species, false):
			continue
		var cell: int = _icons.size() / 2
		var shown: Dictionary = dex.shown(species)
		var form: int = Gen5Habitats.form_at(area(), resident, kind, season)
		if dex.has_met(species, dex.shown_kind(species), form):
			shown["form"] = form
		var at: Vector2i = CELL_AT + Vector2i(cell % ACROSS, cell / ACROSS) * CELL * Nds2d.TILE
		var icon: Gen4Sprite = bottom.sprite(Gen5Pics.icon(data, species, shown["gender"], shown["form"]), 1, at, 1, 2)
		icon.row = ICON_ROW + Gen5Pics.icon_row(data, species, shown["gender"], shown["form"])
		_icons.append(icon)
		_icons.append(_object(Look.CAUGHT if dex.has(species, true) else Look.SEEN, at + MARK_AT, 1))
		_paint_cell(cell, 0)


func _paint_cell(cell: int, row: int) -> void:
	bottom.layer(MIDDLE).repaint(Rect2i(LIST.position + Vector2i(cell % ACROSS, cell / ACROSS) * CELL, CELL), PAPER_ROW + row)


func _show_stamp() -> void:
	var given: int = int(habitats.stamps(area())[kind])
	_stamp.visible = given != Gen5Habitats.Found.NOT_ALL
	_stamp.play(Look.CAUGHT_STAMPED if given == Gen5Habitats.Found.CAUGHT else Look.SEEN_STAMPED)


func _write_text() -> void:
	var line: int = LAND_LINES[area()["land"]] if kind == Gen5Habitats.Kind.LAND else LINES[kind]
	if habitats.residents(area(), kind, season).is_empty():
		line = Line.NOBODY
	if Gen5Habitats.by_season(area(), kind):
		line += season + 1
	_text.fill(0)
	_text.write(font, Gen4Text.filled(texts[line], {0: _place_name()}), 4, 4)


func _move() -> void:
	_drift += 1
	if _drift % DRIFT == 0:
		bottom.layer(BACK).scroll.x += 1
	for one: Gen5Blink in _blinks:
		one.step()
	_glow = (_glow + GLOW_STEP) & 0xFFFF
	_area.parts = glow_at(_glow)


func _live() -> void:
	await slide_in()
	if areas.is_empty():
		await _leave(&"back")
		return
	await _reward()
	while not finished:
		await clock.steps(1)
		if _pointing:
			await _point()
		else:
			await _look()


func _look() -> void: ## At the whole list.
	if not bar.pushing() and not bar.flashing() and await _turned():
		return
	match bar.step(pad):
		Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.HABITATS, bar.checked)
		Gen5TouchBar.Round.CLOSE:
			await _leave(&"closed")
		Gen5TouchBar.Round.RETURN:
			await _leave(&"back")
	if bar.heard != &"":
		sound(bar.heard)


func _turned() -> bool: ## Whether another part of the list was asked for, or one of its Pokémon.
	var cell: int = _touched_cell()
	if cell >= 0:
		_begin_pointing(cell, false)
		return true
	if _icons.size() > 0 and pad.hit(PokeButton.A):
		_begin_pointing(0, true)
		return true
	var turn: int = _way(PokeButton.L, PokeButton.R, SEASON_AREAS)
	if turn != 0 and Gen5Habitats.by_season(area(), kind):
		await _turn_season(turn)
		return true
	var tab: int = _kind_asked()
	if tab != kind:
		await _turn_kind(tab)
		return true
	for arrow: Gen5TouchBar.Round in ARROWS:
		if areas.size() > 1 and (bar.touched(pad, arrow) or pad.again(Gen5TouchBar.KEYS[arrow])):
			await _turn_area(arrow)
			return true
	return false


func _way(before: int, after: int, places: Dictionary[int, Rect2i] = {}) -> int:
	for way: int in places:
		if pad.touched_in(places[way]):
			return way
	return int(pad.again(after)) - int(pad.again(before))


func _touched_cell() -> int: ## With somebody in it, or -1.
	if not pad.touched_in(Rect2i(LIST.position * Nds2d.TILE, LIST.size * Nds2d.TILE)):
		return -1
	var at: Vector2i = (pad.touch - LIST.position * Nds2d.TILE) / (CELL * Nds2d.TILE)
	var cell: int = at.x + at.y * ACROSS
	return cell if cell < mini(_shown.size(), LAST_TOUCHED) else -1


func _kind_asked() -> int:
	for each: int in _tabs.size():
		if _tabs[each].visible and pad.touched_in(Rect2i(TAB_AREA.position + Vector2i(each * TAB_WIDE, 0), TAB_AREA.size)):
			return each
	var way: int = _way(PokeButton.LEFT, PokeButton.RIGHT)
	var out: int = kind
	if way != 0:
		out = posmod(kind + way, _tabs.size())
		while not _tabs[out].visible:
			out = posmod(out + way, _tabs.size())
	return out


func _turn_season(way: int) -> void:
	season = posmod(season + way, Gen5Habitats.SEASONS)
	sound(TURNED)
	_show_kind()
	_turns[-way].set_frame(0)
	_turns[-way].speed = 0.0
	await _play(_turns[way], Look.NEXT + 1 if way > 0 else Look.BEFORE + 1)
	_turns[1].play(Look.NEXT, true)
	_turns[-1].play(Look.BEFORE, true)
	_turns[-way].speed = Gen4Sprite.SPEED


func _play(sprite: Gen4Sprite, look: int) -> void:
	sprite.speed = Gen4Sprite.SPEED
	sprite.play(look, true)
	while not sprite.finished():
		await clock.steps(1)


func _turn_kind(to: int) -> void:
	kind = to as Gen5Habitats.Kind
	sound(TURNED)
	_show_kind()
	await _play(_tabs[kind], Look.TAB_ON + kind)
	_tabs[kind].speed = 0.0
	_tabs[kind].set_frame(0)
	await _reward()
	_wanted = kind


func _turn_area(arrow: Gen5TouchBar.Round) -> void:
	season = int(habitats.record().get("season", 0))
	kind = _wanted
	index = posmod(index + (1 if arrow == Gen5TouchBar.Round.DOWN else -1), areas.size())
	sound(CHOSEN)
	bar.flash(arrow)
	_show_area()
	await clock.steps(1)
	bar.step(Gen4Pad.new())
	await _reward()


func _reward() -> void: ## The stamp that is due, if one is.
	var due: Gen5Habitats.Found = habitats.due(area(), kind)
	var stamps: Array = habitats.stamps(area())
	var all: bool = habitats.all_caught(area()) and int(stamps[Gen5Habitats.WHOLE]) == 0
	if all:
		sounds.append({"kind": "fanfare", "id": &"SEQ_ME_ZUKAN_01"})
		await _tell(ALL_AREA, Gen4Text.filled(texts[Line.ALL], {0: _place_name()}), true)
		for each: int in stamps.size():
			stamps[each] = int(Gen5Habitats.Found.CAUGHT) if each != Gen5Habitats.WHOLE else 1
		habitats.record()["caught_told"] = true
	if due == Gen5Habitats.Found.NOT_ALL:
		_show_waiting()
		return
	await _press_stamp(due)
	stamps[kind] = int(due)
	_show_waiting()
	var told: String = "caught_told" if due == Gen5Habitats.Found.CAUGHT else "seen_told"
	if not all and not bool(habitats.record().get(told, false)):
		habitats.record()[told] = true
		await _tell(FIRST_AREA, texts[Line.CAUGHT_FIRST if due == Gen5Habitats.Found.CAUGHT else Line.SEEN_FIRST], false)


func _press_stamp(which: Gen5Habitats.Found) -> void:
	_stamp.visible = true
	_stamp.z_index = Gen4Surface.depth(0, 0)
	clock.play(STAMP_BLANK, func(blank: int) -> void: if blank == STAMP_BLANK: sound(&"SEQ_SE_SW_ZUKANSTUMP_01"))
	await _play(_stamp, Look.STAMP_CAUGHT if which == Gen5Habitats.Found.CAUGHT else Look.STAMP_SEEN)
	_stamp.z_index = Gen4Surface.depth(1, 0)
	_show_waiting()


func _tell(place: Rect2i, words: String, waits: bool) -> void: ## [param waits] for the jingle and a press.
	var box: Gen5Window = Gen5Window.open(bottom, data, BAR, place)
	box.fill(TEXT_INK.z)
	box.dress_up(data, Gen5Window.Edge.SYSTEM)
	var printer := Gen5Printer.new(box, font, words)
	printer.speed = clampi(int(state.options.get("text_speed", 1)), 0, Gen5Printer.FAST)
	printer.ticks = Gen4StorageClock.TICKS
	while not printer.done:
		await clock.steps(1)
		printer.step(pad)
		if printer.pressed:
			sound(&"SEQ_SE_MESSAGE")
	if waits:
		await clock.until(func() -> bool: return not playing(&"fanfare"))
		await clock.until(func() -> bool: return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched)
	Gen4Talk.drop(box)


func _begin_pointing(cell: int, by_key: bool) -> void:
	_pointing = true
	sound(DECIDED)
	_show_buttons()
	_point_at(cell, by_key)


func _point_at(cell: int, with_cursor: bool) -> void:
	_paint_cell(_cursor, 0 if _cursor < _shown.size() else 2)
	if _cursor < _shown.size():
		_icons[_cursor * 2].speed = 0.0
	_cursor = cell
	_lit = with_cursor
	_icons[cell * 2].speed = Gen4Sprite.SPEED
	if with_cursor:
		_paint_cell(cell, 1)
	_entry_text.fill(0)
	_entry_text.colours(ENTRY_INK.x, ENTRY_INK.y, 0)
	_entry_text.write(font, texts[Line.ENTRY], 4, 4)
	_entry.play(Look.ENTRY)


func _point() -> void: ## At one Pokémon after another.
	if bar.step(pad) == Gen5TouchBar.Round.RETURN:
		_stop_pointing()
		return
	if bar.heard != &"":
		sound(bar.heard)
	if bar.pushing():
		return
	var cell: int = _touched_cell()
	if cell >= 0:
		if cell != _cursor:
			sound(CHOSEN)
		_point_at(cell, false)
	elif pad.touched_in(ENTRY_TOUCH) or _lit and pad.hit(PokeButton.A):
		await _open_entry()
	elif not _lit and not pad.pressed.is_empty():
		sound(CHOSEN)
		_point_at(_cursor, true)
	elif _lit:
		cell = _moved()
		if cell != _cursor:
			sound(CHOSEN)
			_point_at(cell, true)


func _stop_pointing() -> void:
	_paint_cell(_cursor, 0)
	_icons[_cursor * 2].speed = 0.0
	_pointing = false
	_show_buttons()


func _moved() -> int: ## The cell that the pad leads to; the last row may not be full.
	var count: int = _shown.size()
	var row: int = _cursor / ACROSS
	var across: int = _way(PokeButton.LEFT, PokeButton.RIGHT)
	if across != 0:
		return row * ACROSS + posmod(_cursor % ACROSS + across, mini(ACROSS, count - row * ACROSS))
	var down: int = _way(PokeButton.UP, PokeButton.DOWN)
	if down == 0:
		return _cursor
	var rows: int = (count - _cursor % ACROSS - 1) / ACROSS + 1
	return _cursor % ACROSS + posmod(row + down, rows) * ACROSS


func _open_entry() -> void:
	var kept: Dictionary = habitats.record()
	kept["kind"] = int(kind)
	kept["season"] = season
	dex.set_last(_shown[_cursor])
	sound(DECIDED)
	await _play(_entry, Look.ENTRY_PUSHED)
	await _leave(&"entry")


func _leave(to: StringName) -> void:
	if not areas.is_empty():
		habitats.record()["zone"] = area()["zone"]
	_entry_text.fill(0)
	_entry.visible = false
	for one: Gen4Sprite in _waiting:
		one.visible = false
	await slide_out()
	finish({"to": to})
