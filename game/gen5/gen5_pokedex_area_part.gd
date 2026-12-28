class_name Gen5PokedexAreaPart
extends Gen5PokedexPart
## Where a Pokémon lives (`zukan_detail_map.c`): the map, by season if it matters, and each place looked at with a cursor.

const HABITATS: StringName = &"zukan_area"
const KINDS: Array[int] = [0x07, 0x18, 0x60] ## Bits: on land, on water, by fishing.
const KIND_AREAS: Array[Rect2i] = [Rect2i(7, 28, 4, 3), Rect2i(14, 28, 4, 3), Rect2i(21, 28, 4, 3)]
const KIND_ROWS: Array[Vector2i] = [Vector2i(5, 2), Vector2i(6, 0), Vector2i(7, 4)] ## Without and with it.
const PANEL := Vector2i(12, 39)
const THROUGH := Vector2i(12, 4)
const INK := Vector2i(15, 2)
const INK_ROW: int = 8
const NAME_AREA := Rect2i(12, 21, 16, 3)
const PLACE_AREA := Rect2i(9, 25, 16, 2)
const SEASON_AREA := Rect2i(2, 0, 15, 2)
const UNKNOWN_AREA := Rect2i(8, 10, 16, 2)
const VISIT_AREA := Rect2i(10, 21, 16, 3)
const DEAD_INK := Vector2i(2, 1)
const NAME_LINE: int = 189
const SEASON_LINE: int = 190
const UNKNOWN_LINE: int = 128
const VISIT_LINE: int = 210
const LABELS := Vector3i(16, 30, 47)
const LABEL_COLOURS: int = 6
const LABEL_ROW: int = 5
const AREAS := Vector3i(15, 29, 46)
const AREA_COLOURS: int = 5
const AREA_ROW: int = 7
const MIDDLE_AT := Vector2i(128, 96)
const ICON_AT := Vector2i(56, 176)
const NEXT := Rect2i(136, 0, 24, 16)
const BEFORE := Rect2i(0, 0, 24, 16)
const LABEL := Rect2i(0, 0, 160, 24)
const RISE: int = 64
const RISE_STEP: int = 16
const WAIT: int = 1 ## Steps until another species' places are seen.
const DRAWN: float = 12.0 ## Dots from which a place draws the cursor,
const CAUGHT: float = 1.732 ## and from which it holds it.
const CHOSEN: StringName = &"SEQ_SE_SELECT1"
const TURNED: StringName = &"SEQ_SE_SELECT3"

var _map: Gen5TownMap
var _lives: PackedByteArray ## Whether it is the same all year, then by season whether it is nowhere and the kinds of each place.
var _season: int
var _changes: bool = false
var _looks: bool = false ## At one place after another.
var _place: int = Gen5TownMap.NOWHERE
var _areas: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _ring: Gen4Sprite
var _player: Gen4Sprite
var _label: Gen4Sprite
var _arrows: Dictionary[int, Gen4Sprite] = {} ## By the way they turn.
var _turned: int = 0
var _unknown: Gen4Sprite
var _icon: Gen4Sprite
var _name: Gen4Window
var _place_name: Gen4Window
var _season_name: Gen4Window
var _unknown_text: Gen4Window
var _visit: Gen4Window ## The words on the button to who else lives there.
var _habitats: Gen5Habitats
var _risen: int = 0
var _wait: int = -1
var _glow: int = Gen5PokedexScreen.GLOW_FROM


func _open() -> void:
	_map = Gen5TownMap.new(page.data, page.state)
	_season = page.season
	var top: Gen4Surface = page.top
	arrange(top, 3, 2, 1)
	background(top, Gen5PokedexTabs.Page.AREA, 9, 10)
	top.colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(2), 0, INK_ROW)
	page.put(top, MIDDLE, PANEL.x, PANEL.y)
	top.layer(MIDDLE).mix(THROUGH.x, THROUGH.y)
	var inks: PackedByteArray = Gen5Font.colours_of(page.data, Gen5Font.Colours.TALK)
	top.colours.put(inks, INK_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	top.sprite_colours.put(Gen5Pics.icon_colours(page.data), 0, 3 * Gen4Palette.ROW)
	_name = page.window(top, FRONT, NAME_AREA, INK, INK_ROW)
	_place_name = page.window(top, FRONT, PLACE_AREA, INK, INK_ROW)
	var bottom: Gen4Surface = page.bottom
	arrange(bottom, 3, 2, 0)
	bottom.set_priority(BAR, 1)
	Gen5TownMap.draw(bottom, page.files, MIDDLE, BACK)
	bottom.colours.put(inks, 0, Gen4Palette.ROW)
	_season_name = page.window(bottom, FRONT, SEASON_AREA, INK, 0)
	_unknown_text = page.window(bottom, FRONT, UNKNOWN_AREA, INK, 0)
	_visit = page.window(bottom, FRONT, VISIT_AREA, INK, 0)
	if page.later and page.dex.has_habitats():
		_habitats = Gen5Habitats.new(page.dex)
	bottom.sprite_colours.load(page.files, Gen5TownMap.PICTURES, Gen5TownMap.SPRITE_COLOURS, 0, LABEL_ROW)
	bottom.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(LABEL_COLOURS), LABEL_ROW, 2)
	bottom.sprite_colours.load(page.files, Gen5PokedexScreen.ARCHIVE, page.member(AREA_COLOURS), AREA_ROW, 1)
	_open_marks()
	_open_labels()
	change()
	_player.visible = _is_somewhere() and _map.here() != Gen5TownMap.NOWHERE


func _open_marks() -> void:
	var marks: Gen4Cells = Gen5TownMap.cells(page.files)
	var glows: Gen4Cells = page.cells(AREAS.x, AREAS.y, AREAS.z)
	var here: int = _map.here()
	_cursor = sprite(page.bottom, marks, 4, Vector2i.ZERO)
	_ring = sprite(page.bottom, marks, 5, Vector2i.ZERO, 1)
	_player = sprite(page.bottom, marks, 6, _map.point(here) if here != Gen5TownMap.NOWHERE else Vector2i.ZERO, 2)
	_cursor.visible = false
	_ring.visible = false
	for place: int in _map.count:
		_areas.append(sprite(page.bottom, glows, _map.value(place, Gen5TownMap.LOOK), _map.point(place, Gen5TownMap.AREA_X), 4, 2))
		_areas.back().row = AREA_ROW
		_areas.back().visible = false
		if _map.look_of(place) >= 0:
			sprite(page.bottom, marks, _map.look_of(place), _map.point(place), 5, 2)


func _open_labels() -> void:
	var labels: Gen4Cells = page.cells(LABELS.x, LABELS.y, LABELS.z)
	_label = sprite(page.bottom, labels, 1, MIDDLE_AT, 2, 2)
	_arrows[1] = sprite(page.bottom, labels, 2, MIDDLE_AT, 0, 2)
	_arrows[-1] = sprite(page.bottom, labels, 4, MIDDLE_AT, 1, 2)
	_unknown = sprite(page.bottom, labels, 0, MIDDLE_AT, 3, 2)
	_unknown.parts = THROUGH
	_unknown.visible = false
	for one: Gen4Sprite in [_label, _arrows[1], _arrows[-1], _unknown]:
		one.row = LABEL_ROW


func arrive() -> void:
	_wait = WAIT


func shade(sixteenths: int) -> void:
	page.bottom.layer(MIDDLE).light = -sixteenths
	page.bottom.layer(BACK).light = -sixteenths


func close() -> void:
	page.bottom.set_priority(BAR, 0)
	super()


func settle() -> void:
	_hide_areas()


func busy() -> bool:
	return _turned != 0


func _of(place: int) -> int:
	return _lives[(int(_season) if _changes else 0) * (_map.count + 1) + 2 + place]


func _is_somewhere() -> bool:
	return _of(-1) == 0


func change() -> void:
	var species: int = page.species_shown()
	_lives = page.files.unpacked(HABITATS, species - 1)
	_changes = _lives[0] == 0
	if _icon != null:
		_sprites.erase(_icon)
		Gen4Talk.drop(_icon)
	var shown: Dictionary = page.dex.shown(species)
	_icon = sprite(page.top, Gen5Pics.icon(page.data, species, shown.gender, shown.form), 1, ICON_AT - Vector2i(0, _risen), 1)
	_icon.row = Gen5Pics.icon_row(page.data, species, shown.gender, shown.form)
	_icon.speed = 0.0
	_name.fill(0)
	_name.write(page.font, Gen4Text.filled(page.texts[NAME_LINE + int(page.later)], {0: page.data.species(species)["name"]}), 0, 5)
	_show_season()
	_change_places()


func _show_season() -> void:
	for one: Gen4Sprite in [_label, _arrows[1], _arrows[-1]]:
		one.visible = _changes
	_season_name.fill(0)
	if _changes:
		_season_name.write_centred(page.font, page.texts[SEASON_LINE + int(page.later) + _season], 1)


func _hide_areas() -> void:
	for area: Gen4Sprite in _areas:
		area.visible = false
	_unknown.visible = false
	_unknown_text.fill(0)


func _change_places() -> void:
	_hide_areas()
	_wait = WAIT if page.part == self else -1
	if not _is_somewhere():
		_player.visible = false
		_cursor.visible = false
		_place = Gen5TownMap.NOWHERE
		_show_place()
	_show_kinds()


func _show_places() -> void:
	_glow = Gen5PokedexScreen.GLOW_FROM
	if _is_somewhere():
		for place: int in _map.count:
			_areas[place].visible = _of(place) != 0 and not _map.hidden(place)
		_player.visible = _map.here() != Gen5TownMap.NOWHERE
		_shine()
		return
	_unknown.visible = true
	_unknown_text.write_centred(page.font, page.texts[UNKNOWN_LINE], 1)


func _shine() -> void:
	_glow = (_glow + Gen5PokedexScreen.GLOW_STEP) & 0xFFFF
	for area: Gen4Sprite in _areas:
		if area.visible:
			area.parts = Gen5PokedexScreen.glow_at(_glow)


func _show_place() -> void:
	_place_name.fill(0)
	_ring.visible = _place != Gen5TownMap.NOWHERE
	if _ring.visible:
		_place_name.write(page.font, _map.name_of(_place), 0, 1)
		_ring.position = _map.point(_place)
		_ring.play(5)


func _show_kinds() -> void:
	var kinds: int = _of(_place) if _place != Gen5TownMap.NOWHERE and _is_somewhere() else 0
	for number: int in KINDS.size():
		page.top.layer(MIDDLE).repaint(KIND_AREAS[number], KIND_ROWS[number].y if kinds & KINDS[number] != 0 else KIND_ROWS[number].x)
	if _looks and _habitats != null:
		_offer_visit(kinds)


func _offer_visit(kinds: int) -> void:
	var known: Array = range(KINDS.size()).filter(func(kind: int) -> bool: return kinds & KINDS[kind] != 0 and _habitats.knows(kind))
	var area: Dictionary = _habitats.of_zone(_map.value(_place, Gen5TownMap.ZONE)) if not known.is_empty() else {}
	var on: bool = not area.is_empty() and _habitats.is_open(area)
	page.tabs.bar.enable(Gen5PokedexTabs.PLACE as Gen5TouchBar.Round, on)
	_visit.fill(0)
	var ink: Vector2i = INK if on else DEAD_INK
	_visit.colours(ink.x, ink.y, 0)
	_visit.write(page.font, page.texts[VISIT_LINE], 0, 5)
	if on:
		var kept: Dictionary = _habitats.record()
		kept["zone"] = area["zone"]
		kept["kind"] = known[0]
		if _changes:
			kept["season"] = _season


func _rise() -> void: ## The panel, with what is written on it.
	var to: int = move_toward(_risen, RISE if _looks else 0, RISE_STEP)
	var by := Vector2(0, _risen - to)
	_risen = to
	page.top.layer(MIDDLE).scroll.y = _risen
	_name.position += by
	_place_name.position += by
	_icon.position += by


func step() -> void:
	super()
	_rise()
	if page.tabs.bar.pushed == Gen5PokedexTabs.PLACE:
		_visit.fill(0)
	if _wait >= 0:
		_wait -= 1
		if _wait < 0:
			_show_places()
	elif _is_somewhere():
		_shine()
	if _turned != 0 and _arrows[_turned].finished():
		_arrows[_turned].play(2 if _turned > 0 else 4)
		_arrows[-_turned].speed = Gen4Sprite.SPEED
		_turned = 0


func heed(pad: Gen4Pad) -> void:
	if _turned != 0:
		return
	var way: int = _way_of(pad)
	if way != 0:
		_turn_to(way)
	elif _looks:
		if _is_somewhere() and not (pad.touched and not _is_on_map(pad.touch)):
			_look(pad)
	elif (pad.hit(PokeButton.A) or pad.touched and _is_on_map(pad.touch)) and (_changes or _is_somewhere()):
		Gen5PokedexScreen.by_pen = not pad.hit(PokeButton.A)
		page.sound(Gen5PokedexScreen.DECIDED)
		_begin(pad.touch)
		pad.hush()


func _is_on_map(spot: Vector2i) -> bool:
	return spot.y < Gen5TownMap.SIZE.y and not (_changes and LABEL.has_point(spot))


func _way_of(pad: Gen4Pad) -> int:
	if not _changes:
		return 0
	var by_pen: int = int(pad.touched_in(NEXT)) - int(pad.touched_in(BEFORE))
	var by_key: int = int(pad.again(PokeButton.R)) - int(pad.again(PokeButton.L))
	if by_pen != 0 or by_key != 0:
		Gen5PokedexScreen.by_pen = by_key == 0
	return by_key if by_key != 0 else by_pen


func _turn_to(way: int) -> void:
	_turned = way
	_season = posmod(_season + way, Gen5FieldClock.Season.size())
	page.sound(TURNED)
	_show_season()
	_arrows[way].play(3 if way > 0 else 5, true)
	_arrows[-way].set_frame(0)
	_arrows[-way].speed = 0.0
	if Gen5PokedexScreen.by_pen:
		_cursor.visible = false
	elif _looks and _is_somewhere():
		_reset_cursor()
		_show_place()
	_change_places()


func _begin(touch: Vector2i) -> void: ## To look at one place after another.
	_looks = true
	page.tabs.show_place(_habitats != null)
	if not _is_somewhere():
		_show_kinds()
		return
	if Gen5PokedexScreen.by_pen:
		_place = _map.at(touch)
	else:
		_place = _map.here()
		_reset_cursor()
	_show_place()
	_show_kinds()
	_place = Gen5TownMap.NOWHERE


func take(button: Gen5TouchBar.Round) -> bool:
	if not _looks or button != Gen5TouchBar.Round.RETURN:
		return false
	_looks = false
	_visit.fill(0)
	_cursor.visible = false
	_ring.visible = false
	page.tabs.show_pages(Gen5PokedexTabs.Page.AREA)
	page.show_title(Gen5PokedexTabs.Page.AREA)
	return true


func _reset_cursor() -> void:
	if _place == Gen5TownMap.NOWHERE:
		_place = _map.here()
	_cursor.position = _map.point(_place) if _place != Gen5TownMap.NOWHERE else MIDDLE_AT
	_cursor.visible = true


func _look(pad: Gen4Pad) -> void:
	if pad.touched:
		_cursor.visible = false
		Gen5PokedexScreen.by_pen = true
		var before: int = _place
		_place = _map.at(pad.touch)
		_show_place()
		_show_kinds()
		if _place == before and page.tabs.bar.is_live(Gen5PokedexTabs.PLACE as Gen5TouchBar.Round):
			page.tabs.bar.push(Gen5PokedexTabs.PLACE as Gen5TouchBar.Round)
			page.sound(Gen5PokedexScreen.DECIDED)
		elif _place != before and _place != Gen5TownMap.NOWHERE:
			page.sound(Gen5PokedexScreen.DECIDED)
	elif not Gen5PokedexScreen.by_pen:
		for blank: int in Gen4StorageClock.TICKS:
			_walk(pad)
	elif not pad.pressed.is_empty():
		Gen5PokedexScreen.by_pen = false
		_reset_cursor()
		_show_place()
		_show_kinds()


func _walk(pad: Gen4Pad) -> void:
	var from := Vector2i(_cursor.position)
	var way: Vector2i = Gen5TownMap.held(pad)
	var near: int = _map.near(from, DRAWN)
	var drawn: Vector2i = _map.point(near, Gen5TownMap.CURSOR_X) - from if near != Gen5TownMap.NOWHERE else Vector2i.ZERO
	if way == Vector2i.ZERO and drawn.length() < CAUGHT:
		_cursor.position = from + drawn
	else:
		_cursor.position = Gen5TownMap.walk(from, way, drawn)
	var place: int = _map.at(_cursor.position)
	if place != _place:
		_place = place
		_show_place()
		_show_kinds()
		if place != Gen5TownMap.NOWHERE:
			page.sound(CHOSEN)
