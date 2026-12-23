class_name Gen3StorageView
extends RefCounted # Draws [Gen3StorageScreen]'s state in the PC box screen's own layers, back to front.

const WALLPAPER_AT := Vector2i(80, 16)
const PARTY_AT: int = 80
const PARTY_ROWS: int = 22
const CLOSE_AT := Vector2i(168, 0)
const PICTURE_AT := Vector2i(8, 16)
const WAVES: Array = [[8, [0], [1, 2, 3]], [71, [4], [5, 2, 6]]] # Each waveform's x and its frames without and with a Pokémon.
const TITLE_X: int = 176
const TITLE_Y: int = 20
const ARROWS: Array[int] = [92, 228]
const ARROW_Y: int = 20
const SCROLL_FRAMES: int = 32
const SCROLL_SPEED: int = 6
const ICON_LIMITS := Vector2i(68, 252) # A box icon outside these centres is not on the screen while boxes scroll.
const FLASH_FRAMES: int = 30
const MESSAGE := Rect2i(11, 17, 18, 2)
const YES_NO := Rect2i(24, 11, 5, 4)
const POPUP_AT := Vector2i(120, 64)
const MARKS_AT := Vector2i(176, 16)
const MARKS_WORDS: Dictionary = {&"ruby": Vector2i(64, 32), &"firered": Vector2i(32, 32), &"emerald": Vector2i(32, 32)}
const MARKS_Y: Dictionary = {&"ruby": 145, &"firered": 146, &"emerald": 146}
const MENU_WIDTH_EXTRA: Dictionary = {&"ruby": 0, &"firered": 2, &"emerald": 2}
const MENU_LEFT: Dictionary = {&"ruby": 0, &"firered": 8, &"emerald": 8}
const MENU_TOP: Dictionary = {&"ruby": 0, &"firered": 2, &"emerald": 1}
const YES_NO_LINE: Dictionary = {&"ruby": 16, &"firered": 14, &"emerald": 16}
const MAIN_MENU: Dictionary = {&"ruby": Rect2i(1, 1, 12, 8), &"firered": Rect2i(1, 1, 17, 10), &"emerald": Rect2i(1, 1, 17, 10)}
const INFO: Dictionary = { # Each line's font and place, by whether items are being moved.
	&"ruby": {false: {"name": [&"normal", 8, 88], "species": [&"normal", 7, 104], "level": [&"normal", 16, 120], "item": [&"small", 8, 128]}},
	&"firered": {
		false: {"name": [&"normal", 6, 88], "species": [&"normal", 6, 102], "level": [&"normal", 10, 116], "item": [&"small", 6, 132]},
		true: {"item": [&"small", 6, 88], "name": [&"normal", 6, 103], "species": [&"normal", 6, 117], "level": [&"normal", 10, 131]},
	},
	&"emerald": {
		false: {"name": [&"normal", 6, 88], "species": [&"short", 6, 103], "level": [&"short", 10, 117], "item": [&"small", 6, 131]},
		true: {"item": [&"small", 6, 88], "name": [&"normal", 6, 101], "species": [&"short", 6, 116], "level": [&"short", 10, 130]},
	},
}
const ICON_HALF := Vector2i(16, 16)
const LEVEL: int = 0x34 # The "Lv" glyph.
const NO_GENDER: int = 0x77 # As wide as a gender sign.
const GENDER_SIGNS: Dictionary = {Gen3Mon.GENDER_MALE: "♂", Gen3Mon.GENDER_FEMALE: "♀"}
const NIDORANS: Array[int] = [29, 32]

var art: Gen3StorageArt
var box: Gen3MenuBox
var _data: GameData
var _engine: StringName
var _icons: Dictionary = {}


func _init(data: GameData, engine: StringName, items: bool, menu_box: Gen3MenuBox) -> void:
	_data = data
	_engine = engine
	art = Gen3StorageArt.new(data, engine, items)
	box = menu_box


func draw(page: Gen3StorageScreen) -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw_wrapped(art.scrolling(), Vector2i(1, -1) * (page.clock / 2))
	_draw_box(canvas, page)
	_draw_panels(canvas, page)
	_draw_shown(canvas, page)
	_draw_party(canvas, page)
	_draw_hand(canvas, page)
	_draw_words(canvas, page)
	if page.goods != null:
		page.goods.draw_description(canvas, art)
	if page.popup_box >= 0:
		_draw_popup(canvas, page)
	if page.marks_cursor >= 0:
		_draw_marks_menu(canvas, page)
	return canvas.image


func icon(canvas: Gen3Canvas, mon: Dictionary, center: Vector2i, scale: int = 256) -> void:
	var image: Image = Gen3Pictures.icon(_data, mon)
	if scale < 256:
		image = Gen3Canvas.scaled(image, Vector2i.ONE * maxi(32 * scale / 256, 1))
	canvas.draw(image, center - image.get_size() / 2)


func _draw_box(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	var moved: int = page.scroll_step * SCROLL_SPEED
	_draw_one_box(canvas, page, page.storage.current, -moved * page.scroll_direction)
	if page.scroll_direction != 0:
		_draw_one_box(canvas, page, page.scroll_to, (SCROLL_FRAMES * SCROLL_SPEED - moved) * page.scroll_direction)
	if page.wallpaper_fade > 0:
		var white: int = Gen3FieldVram.rgba(0x7FFF) & 0xFFFFFF | mini(page.wallpaper_fade * 16, 255) << 24
		canvas.fill(Rect2i(WALLPAPER_AT, Gen3StorageArt.WALLPAPER_CELLS * 8), white)
	if page.cursor.shadowed():
		canvas.draw(art.shadow(), page.cursor.at + Vector2i(-8, 12))
	if page.scroll_direction == 0:
		for slot: int in Gen3Storage.SLOTS:
			_draw_place(canvas, page, slot)
	_draw_arrows(canvas, page, moved)


func _draw_one_box(canvas: Gen3Canvas, page: Gen3StorageScreen, index: int, shift: int) -> void:
	canvas.draw(art.wallpaper(page.storage.wallpapers[index]), WALLPAPER_AT + Vector2i(shift, 0))
	var name: String = page.storage.names[index]
	canvas.draw(art.title(name), Vector2i(TITLE_X - art.font.width(name) / 2 - 16 + shift, TITLE_Y))
	if page.scroll_direction == 0:
		return
	for slot: int in Gen3Storage.SLOTS:
		var center: Vector2i = box_place(slot) + Vector2i(shift, 0)
		var mon: Dictionary = page.storage.at(index, slot)
		if not mon.is_empty() and center.x > ICON_LIMITS.x and center.x < ICON_LIMITS.y:
			_draw_mon(canvas, page, mon, center, false)


static func box_place(slot: int) -> Vector2i:
	return Vector2i(slot % Gen3Storage.COLUMNS * 24 + 100, slot / Gen3Storage.COLUMNS * 24 + 44)


static func party_place(slot: int) -> Vector2i:
	return Vector2i(104, 64) if slot == 0 else Vector2i(152, slot * 24 - 8)


func _draw_place(canvas: Gen3Canvas, page: Gen3StorageScreen, slot: int) -> void:
	var mon: Dictionary = page.storage.at(page.storage.current, slot)
	if mon.is_empty():
		return
	if page.group.selects(slot):
		canvas.draw(_whitened(mon), box_place(slot) - ICON_HALF)
		return
	var under: bool = page.cursor.area == Gen3StorageCursor.Area.BOX and page.cursor.slot == slot
	_draw_mon(canvas, page, mon, box_place(slot), under)


func _draw_mon(canvas: Gen3Canvas, page: Gen3StorageScreen, mon: Dictionary, center: Vector2i, under: bool) -> void: # One stored Pokémon; the one [param under] the hand may be changing places or leaving.
	if under and page.shift_step > 0:
		center += Vector2i(roundi(sin(page.shift_step * PI / 16) * 16), -(page.shift_step + 1) / 2)
	var image: Image = Gen3Pictures.icon(_data, mon)
	if under and page.held.is_empty() and page.release_scale < 256:
		image = Gen3Canvas.scaled(image, Vector2i.ONE * maxi(32 * page.release_scale / 256, 1))
	elif page.goods != null and int(mon["item"]) == 0:
		image = _faint(mon)
	canvas.draw(image, center - image.get_size() / 2)


func _faint(mon: Dictionary) -> Image: # `ST_OAM_OBJ_BLEND` at 7/16: a Pokémon with no item to move.
	return _tinted([&"faint", mon], func(image: Image) -> void: _scale_alpha(image, 7))


func _whitened(mon: Dictionary) -> Image:
	return _tinted([&"white", mon], func(image: Image) -> void:
		var mask: Image = image.duplicate()
		var white: Image = Gen3Canvas.solid(image.get_size(), Gen3FieldVram.rgba(0x7FFF)).duplicate()
		_scale_alpha(white, 8)
		image.blend_rect_mask(white, mask, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO))


func _tinted(key: Array, change: Callable) -> Image:
	var mon: Dictionary = key[1]
	var name: Array = [key[0], mon["species"], mon["personality"], mon["egg"]]
	if not _icons.has(name):
		var image: Image = Gen3Pictures.icon(_data, mon).duplicate()
		change.call(image)
		_icons[name] = image
	return _icons[name]


static func _scale_alpha(image: Image, sixteenths: int) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color: Color = image.get_pixel(x, y)
			color.a *= sixteenths / 16.0
			image.set_pixel(x, y, color)


func _draw_arrows(canvas: Gen3Canvas, page: Gen3StorageScreen, moved: int) -> void: # On the title they nudge outward; while boxes scroll they ride along and re-enter from the far side.
	for side: int in 2:
		var x: int = ARROWS[side]
		if page.scroll_direction != 0:
			x -= moved * page.scroll_direction
			if x <= 72 or x >= 248:
				x += SCROLL_FRAMES * SCROLL_SPEED * page.scroll_direction
			if x <= 72 or x >= 248:
				continue
		elif page.cursor.area == Gen3StorageCursor.Area.TITLE and not page.cursor.moving() and page.menu.is_empty() and page.popup_box < 0:
			x += (page.clock / 4) % 6 * (side * 2 - 1)
		canvas.draw(art.arrow(side == 1), Vector2i(x - 4, ARROW_Y))


func _draw_panels(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	canvas.draw(art.panel(not page.shown.is_empty()), Vector2i.ZERO)
	var closing: bool = page.cursor.area == Gen3StorageCursor.Area.BUTTONS and page.cursor.slot == 1 and not page.cursor.moving()
	canvas.draw(art.close_button(closing and page.clock / FLASH_FRAMES & 1 == 0), CLOSE_AT)
	canvas.draw(art.party_panel(page.filled_slots), Vector2i(PARTY_AT, (page.party_rows - PARTY_ROWS) * 8))


func _draw_shown(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	var on: bool = not page.shown.is_empty()
	for wave: Array in WAVES:
		var frames: Array = wave[2 if on else 1]
		canvas.draw(art.waveform(frames[page.clock / 8 % frames.size()]), Vector2i(int(wave[0]) - 8, 5))
	if not on:
		return
	var picture: Image = Gen3Pictures.mon(_data, page.shown)
	if page.mosaic > 0:
		picture = Gen3Canvas.scaled(Gen3Canvas.scaled(picture, picture.get_size() / (page.mosaic + 1)), picture.get_size())
	canvas.draw(picture, PICTURE_AT)
	if page.mode != Gen3StorageScreen.Mode.ITEMS:
		canvas.draw(art.marks(int(page.shown.get("markings", 0))), Vector2i(24, MARKS_Y[_engine]))
	_draw_info(canvas, page)


func _draw_info(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	var mon: Dictionary = page.shown
	var rows: Dictionary = INFO[_engine][page.mode == Gen3StorageScreen.Mode.ITEMS]
	var plain: PackedInt32Array = art.info_ink[Gen3Mon.GENDERLESS]
	_info(canvas, rows["name"], String(mon["nickname"]), plain)
	if bool(mon.get("egg", false)):
		return
	var species: int = int(mon["species"])
	_info(canvas, rows["species"], "/" + String(_data.species(species).get("name", "")), plain)
	_info(canvas, rows["item"], String(_data.item(int(mon["item"])).get("name", "")) if int(mon["item"]) != 0 else "", plain)
	var gender: int = Gen3Mon.gender(_data, mon) if not species in NIDORANS else Gen3Mon.GENDERLESS
	var sign: PackedByteArray = Gen3Text.encode(GENDER_SIGNS[gender]) if GENDER_SIGNS.has(gender) else PackedByteArray([NO_GENDER])
	var level: PackedByteArray = PackedByteArray([LEVEL]) + Gen3Text.encode(str(int(mon["level"])))
	var row: Array = rows["level"]
	if _engine == &"ruby":
		_info(canvas, row, PackedByteArray([LEVEL]), plain)
		var digits: String = str(int(mon["level"]))
		_info(canvas, [row[0], 42 - art.font.width(digits), row[2]], digits, plain)
		if GENDER_SIGNS.has(gender):
			_info(canvas, [row[0], 50, row[2]], sign, art.info_ink[gender])
		return
	var x: int = _info(canvas, row, sign, art.info_ink[gender])
	_info(canvas, [row[0], x, row[2]], PackedByteArray([0]) + level, plain)


func _info(canvas: Gen3Canvas, row: Array, text: Variant, ink: PackedInt32Array) -> int:
	return art.font.draw(canvas.image, Vector2i(row[1], row[2]), text, ink, row[0])


func _draw_party(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	if page.party_rows <= Gen3StorageScreen.PARTY_CLOSED:
		return
	var lift := Vector2i(0, (page.party_rows - PARTY_ROWS) * 8)
	for slot: int in page.party.size():
		var center: Vector2i = party_place(slot)
		center += (party_place(page.party_from[slot]) - center) * page.gap_left / Gen3StorageScreen.COMPACT_FRAMES
		_draw_mon(canvas, page, page.party[slot], center + lift, page.in_party() and page.cursor.slot == slot)


func _draw_hand(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	var cursor: Gen3StorageCursor = page.cursor
	for index: int in page.group.taken.size():
		if not page.group.taken[index].is_empty():
			canvas.draw(_whitened(page.group.taken[index]), page.group.place(index) - ICON_HALF)
	if page.goods != null:
		page.goods.draw(canvas, cursor)
	if not page.held.is_empty() and page.group.taken.is_empty():
		var center: Vector2i = cursor.at + Vector2i(0, cursor.dip + 4)
		center += Vector2i(-roundi(sin(page.shift_step * PI / 16) * 16), (page.shift_step + 1) / 2)
		icon(canvas, page.held, center, page.release_scale)
	canvas.draw(art.hand(cursor.frame(), page.auto, cursor.flipped), cursor.at + Vector2i(-16, cursor.dip - 16))


func _draw_words(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void:
	var ink: PackedInt32Array = box.ink
	if not page.message.is_empty():
		box.window(canvas, MESSAGE)
		art.font.draw(canvas.image, MESSAGE.position * 8 + Vector2i(0, MENU_TOP[_engine]), page.message, ink)
	if page.yes_no >= 0:
		_draw_list(canvas, YES_NO, [Gen3Text.encode("YES"), Gen3Text.encode("NO")], page.yes_no, YES_NO_LINE[_engine])
	elif not page.menu.is_empty():
		_draw_list(canvas, menu_area(page.menu_texts), page.menu_texts, page.menu_cursor, 16)


func menu_area(texts: Array) -> Rect2i: # `sMenu`'s window: as wide as its longest text, resting on the message's frame.
	var width: int = 0
	for text: PackedByteArray in texts:
		width = maxi(width, ceili(art.font.width(text) / 8.0) if _engine == &"ruby" else text.size() - 1)
	width += int(MENU_WIDTH_EXTRA[_engine])
	return Rect2i(29 - width, 15 - texts.size() * 2, width, texts.size() * 2)


func _draw_list(canvas: Gen3Canvas, area: Rect2i, texts: Array, selected: int, line: int) -> void:
	box.window(canvas, area)
	var origin: Vector2i = area.position * 8 + Vector2i(0, MENU_TOP[_engine])
	for index: int in texts.size():
		box.text(canvas, origin + Vector2i(MENU_LEFT[_engine], index * line), texts[index])
	box.cursor(canvas, origin + Vector2i(0, selected * line), area.size.x * 8)


func _draw_popup(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void: # `ChooseBoxMenu_PrintInfo`: the box's name over how many it holds.
	canvas.draw(art.popup(), POPUP_AT)
	var ink: PackedInt32Array = PackedInt32Array(Gen3StorageArt.TITLE_INK.map(Gen3FieldVram.rgba))
	var texts: Array[String] = [page.storage.names[page.popup_box], "%d/%d" % [page.storage.count(page.popup_box), Gen3Storage.SLOTS]]
	for row: int in 2:
		var top: int = POPUP_AT.y + 8 + int(MENU_TOP[_engine]) + row * 16
		art.font.draw_centered(canvas.image, Rect2i(POPUP_AT.x + 8, top, 64, 16), texts[row], ink)
	for side: int in 2:
		canvas.draw(art.arrow(side == 1), POPUP_AT + Vector2i(side * 72 + (page.clock / 4) % 6 * (side * 2 - 1), 16))


func _draw_marks_menu(canvas: Gen3Canvas, page: Gen3StorageScreen) -> void: # `CreateMonMarkingsMenuSprites`.
	box.window(canvas, Rect2i(MARKS_AT / 8 + Vector2i.ONE, Vector2i(6, 12)))
	for mark: int in 4:
		var on: int = page.marks >> mark & 1
		canvas.draw(art.marks_tile(mark * 2 + on), MARKS_AT + Vector2i(28, 12 + mark * 16))
	canvas.draw(art.marks_tile(9, MARKS_WORDS[_engine]), MARKS_AT + Vector2i(16, 72))
	if _engine == &"ruby":
		box.cursor(canvas, MARKS_AT + Vector2i(8, 8 + page.marks_cursor * 16), 48)
	else:
		canvas.draw(art.marks_tile(8), MARKS_AT + Vector2i(8, 12 + page.marks_cursor * 16))
