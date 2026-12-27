class_name Gen3BagView
extends RefCounted # The bag's, TM CASE's and BERRY POUCH's background, list, sprites and text, which their page draws under its windows.

const CURSOR: int = 0xEF # ▶.
const LAYOUTS: Dictionary = { # Each page's list in pixels with its rows, and the centres its sprites sit at.
	&"ruby": {"list": Rect2i(112, 16, 120, 128), "rows": 8, "bag": Vector2i(58, 40), "ball": Vector2i(16, 88), "up": Vector2i(172, 12), "left": Vector2i(28, 88), "right": Vector2i(100, 88),
		"down": Vector2i(172, 148), "words": Vector2i(4, 104), "line": 16},
	&"emerald": {"list": Rect2i(112, 16, 120, 128), "rows": 8, "bag": Vector2i(68, 66), "ball": Vector2i(16, 16), "up": Vector2i(172, 12), "left": Vector2i(28, 16), "right": Vector2i(100, 16),
		"down": Vector2i(172, 148), "words": Vector2i(3, 105), "line": 16, "icon": Vector2i(24, 88), "swap": Vector2i(120, 17), "info": Vector2i(8, 104)},
	&"pyramid": {"list": Rect2i(112, 16, 120, 128), "rows": 8, "bag": Vector2i(68, 56), "up": Vector2i(172, 12), "down": Vector2i(172, 148), "words": Vector2i(3, 104), "line": 17,
		"icon": Vector2i(24, 88), "swap": Vector2i(120, 17)},
	&"firered": {"list": Rect2i(88, 8, 144, 96), "rows": 6, "bag": Vector2i(40, 68), "up": Vector2i(160, 8), "left": Vector2i(8, 72), "right": Vector2i(72, 72),
		"down": Vector2i(160, 104), "words": Vector2i(40, 115), "line": 14, "icon": Vector2i(24, 140), "swap": Vector2i(96, 9)},
	&"tm_case": {"list": Rect2i(80, 8, 152, 80), "rows": 5, "up": Vector2i(160, 8), "down": Vector2i(160, 88), "words": Vector2i(98, 99), "line": 14, "info": Vector2i(8, 104)},
	&"berry_pouch": {"list": Rect2i(88, 8, 144, 112), "rows": 7, "bag": Vector2i(40, 76), "up": Vector2i(160, 8), "down": Vector2i(160, 120), "words": Vector2i(40, 130), "line": 14,
		"icon": Vector2i(24, 147)},
}
const BAG_FRAMES: Dictionary = { # Where a pocket's picture is in the bag's sheet, whose first is the closed bag.
	&"ruby": {&"items": 1, &"key": 2, &"balls": 3, &"machines": 4, &"berries": 5}, &"pyramid": {&"battle": 0}, &"emerald": {&"items": 1, &"key": 2, &"balls": 3, &"machines": 4, &"berries": 5},
	&"firered": {&"balls": 1, &"items": 2, &"key": 3},
}
const SHAKE: Array[int] = [-2, -4, -2, 0, 2, 4, 2, 0, -2, -4, -2, 0] # `sBagSpriteAffineAnimSeq`'s angle on each frame, in 256ths of a turn.
const CLOSED_FRAMES: int = 5
const REVEAL: Dictionary = {&"ruby": 16, &"emerald": 16, &"firered": 12, &"tm_case": 0, &"berry_pouch": 0} # Frames a new pocket's rows take to come up.
const BALL_TURNS: Dictionary = {&"ruby": 32, &"emerald": 16}
const WIDE: Dictionary = {"stride": 32}
const HOENN_BLANK_TILE: int = 11 # Emerald's list before its rows are drawn in, then with them.
const HOENN_ROW_TILE: int = 17
const RUBY_BLANK_TILE: int = 3
const RUBY_ROW_TILE: int = 0x4F
const KANTO_BLANK_TILE: int = 0x2D
const DOT_TILES: Dictionary = {&"ruby": [0x107C, 0x107D, 9], &"emerald": [0x1017, 0x102B, 3]} # A pocket's dot, the open one's, and their row from column 5.
const INFO_ICONS: Array[int] = [0xA8, 0xC0, 0xC8, 0xE0] # `sMenuInfoIcons`' TYPE, POWER, ACCURACY and PP tiles.
const TYPE_ICONS: Array[int] = [0x20, 0x64, 0x60, 0x80, 0x48, 0x44, 0x6C, 0x68, 0x88, 0xA4, 0x24, 0x28, 0x2C, 0x40, 0x84, 0x4C, 0xA0, 0x8C]
const DISC_PALETTES: Array[int] = [0, 9, 8, 12, 6, 5, 11, 10, 14, 0, 1, 2, 3, 4, 13, 7, 16, 15] # `sTMSpritePaletteOffsetByType`.
const DISC_HIDDEN: int = 20
const CASE_WORDS := Rect2i(0, 96, 240, 64)
const CASE_COLORS: Array[int] = [0x2108, 0x1A1E] # `sPal3Override`, colours 6 and 7 of the TM CASE's windows.
const RED: Array[int] = [2, 8]

var page: StringName
var look: StringName # The page it lists its rows as.
var pocket: StringName = &"items"
var rows: Array[Vector2i] = []
var list := Gen3ListMenu.new(1, 1)
var last_words: String = "" # The row past the items: CLOSE BAG, CANCEL or CLOSE; empty without one.
var registered: int = 0
var source: int = -1 # The row a menu or a swap is about, which turns the cursor grey, or its line red in Ruby.
var swapping: bool = false
var words: String = ""
var machine: int = -1 # The item whose move the TYPE to PP table shows, 0 for dashes; -1 hides it.
var arrows: bool = true
var pockets: Array[StringName] = [] # Those LEFT and RIGHT can go to.
var _data: GameData
var _screen_ref: WeakRef
var _screen: Gen3MenuScreen:
	get: return _screen_ref.get_ref()
var _assets: Gen3Assets
var _layout: Dictionary
var _images: Dictionary = {}
var _palette := PackedInt32Array()
var _listed: Image
var _listed_as: Array = []
var _shake: int = SHAKE.size()
var _closed: int = 0
var level: int = 0 # The Battle Pyramid's level mode, which colours its bag.
var _drop: int = 0
var _reveal: int = 0
var _roll: int = 0
var _roll_step: int = 0
var _left: StringName = &"" # The pocket whose name is still leaving.
var _clock: int = 0
var shaded: bool = false # The words' part of the TM CASE in its darker colours.
var dim: int = 0 # Sixteenths of black over the rest of it, and over its words.
var words_dim: int = 0
var _disc: Dictionary = {"item": 0, "next": 0, "y": DISC_HIDDEN, "rising": false}


func _init(screen: Gen3MenuScreen, page_name: StringName, female: bool, deposit: bool = false) -> void:
	_screen_ref = weakref(screen)
	_data = screen.data
	page = page_name
	_assets = _data.gen3_assets(&"bag_ui")
	_layout = LAYOUTS[page]
	look = &"emerald" if page == &"pyramid" else page
	_images["female"] = female
	_images["deposit"] = deposit
	level = int(screen.events.frontier.get("level_mode", 0))
	_palette = _page_palette(female)


func _page_palette(female: bool) -> PackedInt32Array:
	var bytes: PackedByteArray
	match page:
		&"pyramid": bytes = _assets.bytes("battle_palette")
		&"tm_case":
			bytes = _assets.bytes("case_female_palette" if female else "case_male_palette")
		&"berry_pouch":
			bytes = (_assets.bytes("pouch_female_palette") if female else PackedByteArray()) + _assets.bytes("pouch_palette").slice(0x20 if female else 0)
		&"firered":
			bytes = (_assets.bytes("female_palette") if female else PackedByteArray()) + _assets.bytes("screen_palette").slice(0x20 if female else 0)
		_:
			bytes = _assets.bytes("female_palette" if female else "screen_palette")
	return Gen3Canvas.colors(bytes)


func window_rows() -> int:
	return _layout["rows"]


func shake() -> void:
	if _shake == SHAKE.size():
		_shake = 0


func turn(delta: int, from: StringName) -> void: # A pocket opening from [param from]'s: 1 to the right, -1 to the left, 0 with no movement.
	if page != &"pyramid":
		_closed = CLOSED_FRAMES
		_drop = -5
	if delta == 0:
		return
	_left = from
	_roll_step = delta
	_roll = 0
	_reveal = REVEAL[look]


func turning() -> bool:
	return _reveal > 0


func show_disc(item: int) -> void: # `SwapDisc`: the disc drops into the case and the next one rises.
	_disc["next"] = item
	_disc["rising"] = false


func animate() -> void:
	_clock += 1
	_shake = mini(_shake + 1, SHAKE.size())
	_closed = maxi(_closed - 1, 0)
	_drop = mini(_drop + 1, 0)
	_reveal = maxi(_reveal - 1, 0)
	if _roll_step != 0:
		_roll += 1
		if _roll >= int(BALL_TURNS.get(page, 0)):
			_roll = 0
			_roll_step = 0
	if page == &"tm_case":
		_slide_disc()


func _slide_disc() -> void:
	if _disc["rising"]:
		_disc["y"] = maxi(int(_disc["y"]) - 10, 0)
	elif int(_disc["y"]) < DISC_HIDDEN:
		_disc["y"] = int(_disc["y"]) + 10
	elif int(_disc["next"]) != 0:
		_disc["item"] = _disc["next"]
		_disc["rising"] = true


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_background(), Vector2i.ZERO)
	if page == &"tm_case":
		_draw_disc(canvas)
		canvas.draw(_case_front(), Vector2i.ZERO)
	_draw_reveal(canvas)
	_draw_title(canvas)
	_draw_sprites(canvas)
	_draw_rows(canvas)
	if dim > 0:
		_draw_arrows(canvas)
		canvas.fade(dim)
		canvas.draw(_background(), CASE_WORDS.position, CASE_WORDS)
	if machine >= 0:
		_draw_info(canvas)
	if not words.is_empty():
		_screen.font.draw(canvas.image, _layout["words"], words, _darkened(_ink(&"words"), words_dim), Gen3Font.NORMAL, {"line": _layout["line"]})
	if arrows and dim == 0:
		_draw_arrows(canvas)


static func _darkened(ink: PackedInt32Array, by: int) -> PackedInt32Array: # [param by] sixteenths toward black.
	var out := PackedInt32Array()
	for color: int in ink:
		out.append(color & 0xFF000000 | (color & 0xFF) * (16 - by) / 16 | (color >> 8 & 0xFF) * (16 - by) / 16 << 8 | (color >> 16 & 0xFF) * (16 - by) / 16 << 16)
	return out


func _ink(part: StringName) -> PackedInt32Array: # A text and shadow colour; Emerald prints with the bag's second palette, the others with their windows'.
	match page:
		&"ruby": return _screen.pair(_screen.colors(&"text"), RED if part == &"red" else [1, 8])
		&"pyramid": return _screen.pair(_screen.colors(&"menu"), [3, 1] if part == &"gray" else [2, 3])
		&"emerald": return PackedInt32Array([_palette[16 + int({&"title": 1, &"gray": 3}.get(part, 1))], _palette[16 + int({&"title": 4, &"gray": 6}.get(part, 3))]])
	var case: bool = page == &"tm_case"
	var pair: Array = {&"title": [1, 2], &"words": [1, 2], &"gray": [3, 6] if case else [3, 2], &"blue": [8, 9]}.get(part, [2, 3])
	return _screen.pair(_window_palette(), pair)


func _window_palette() -> PackedInt32Array:
	return _cached(&"window", func() -> PackedInt32Array:
		if page != &"tm_case":
			return Gen3Canvas.colors(_assets.bytes("window_palette"), true)
		var palette: PackedInt32Array = _screen.colors(&"menu").duplicate()
		palette[6] = Gen3FieldVram.rgba(CASE_COLORS[0])
		palette[7] = Gen3FieldVram.rgba(CASE_COLORS[1])
		return palette)


func _cached(key: Variant, made: Callable) -> Variant:
	if not _images.has(key):
		_images[key] = made.call()
	return _images[key]


func _background() -> Image:
	return _cached([&"back", pocket, source >= 0 or shaded], func() -> Image: return _paint_background())


func _paint_background() -> Image:
	var darker: int = 1 if source >= 0 or shaded else 0
	match page:
		&"ruby", &"emerald":
			var map: PackedByteArray = _assets.bytes("screen_map_flat" if page == &"ruby" else "screen_map").duplicate()
			var dots: Array = DOT_TILES[page]
			var all: Array = Gen3BagMenu.PAGE_POCKETS[page]
			for index: int in all.size():
				map.encode_u16((int(dots[2]) * 32 + 5 + index) * 2, dots[1] if all[index] == pocket else dots[0])
			for y: int in range(2, 18):
				for x: int in range(14, 29):
					map.encode_u16((y * 32 + x) * 2, RUBY_ROW_TILE if page == &"ruby" else map.decode_u16((y * 32 + x) * 2))
			return Gen3Canvas.tilemap(_assets.bytes("screen_tiles"), map, _palette, Vector2i(30, 20), WIDE)
		&"pyramid": return Gen3Canvas.tilemap(_assets.bytes("screen_tiles"), _assets.bytes("battle_map"), _palette, Vector2i(30, 20), WIDE)
		&"tm_case":
			return Gen3Canvas.tilemap(_assets.bytes("case_tiles"), _banked(_assets.bytes("case_menu_map"), 12, 8, 2 * darker + 1), _palette, Vector2i(30, 20), WIDE)
		&"berry_pouch":
			return Gen3Canvas.tilemap(_assets.bytes("pouch_tiles"), _banked(_assets.bytes("pouch_map"), 16, 4, darker + 1), _palette, Vector2i(30, 20), WIDE)
	return Gen3Canvas.tilemap(_assets.bytes("screen_tiles"), _banked(_assets.bytes("deposit_map" if _images["deposit"] else "screen_map"), 14, 6, darker + 1), _palette, Vector2i(30, 20), WIDE)


static func _banked(source_map: PackedByteArray, top: int, height: int, bank: int) -> PackedByteArray: # `SetBgTilemapPalette` over whole rows.
	var map: PackedByteArray = source_map.duplicate()
	for cell: int in range(top * 32, (top + height) * 32):
		map.encode_u16(cell * 2, map.decode_u16(cell * 2) & 0x0FFF | bank << 12)
	return map


func _case_front() -> Image:
	return _cached(&"front", func() -> Image: return Gen3Canvas.tilemap(_assets.bytes("case_tiles"), _assets.bytes("case_map"), _palette, Vector2i(30, 20), WIDE))


func _draw_reveal(canvas: Gen3Canvas) -> void: # The rows a new pocket has not drawn yet.
	if _reveal == 0:
		return
	var area: Rect2i = _layout["list"]
	var number: int = {&"ruby": RUBY_BLANK_TILE, &"emerald": HOENN_BLANK_TILE}.get(page, KANTO_BLANK_TILE)
	var tile: Image = _cached(&"blank", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("screen_tiles"), _palette, 1, number, 1))
	for y: int in _reveal:
		var row: int = y if page == &"firered" else area.size.y / 8 - 1 - y
		for x: int in area.size.x / 8:
			canvas.draw(tile, area.position + Vector2i(x, row) * 8)


func _draw_title(canvas: Gen3Canvas) -> void:
	match page:
		&"ruby": _draw_label(canvas)
		&"emerald":
			var at: int = _name_offset()
			_title(canvas, Rect2i(32, 9, 64, 16), pocket, Gen3Font.NORMAL, at)
			if at != 0:
				_title(canvas, Rect2i(32, 9, 64, 16), _left, Gen3Font.NORMAL, at - 64 * signi(at))
		&"firered":
			if _images["deposit"]:
				_deposit_title().draw_on(canvas)
			else:
				_centered(canvas, Rect2i(8, 9, 72, 16), "pocket_%s" % pocket, Gen3Font.NARROW)
		&"pyramid": pass
		_: _centered(canvas, Rect2i(0 if page == &"tm_case" else 8, 9, 72, 16), String(page), Gen3Font.NARROW)


func _deposit_title() -> Gen3MenuWindow: # BagDrawDepositItemTextBox.
	return _cached(&"deposit_title", func() -> Gen3MenuWindow:
		var window: Gen3MenuWindow = _screen.open(&"title", Rect2i(1, 1, 8, 2), &"std", &"menu")
		window.text_centered(Vector2i(0, 1), 64, _screen.words("deposit_title"), window.ink, Gen3Font.SMALL)
		_screen.close(&"title")
		return window)


func _name_offset() -> int: # Where a pocket's name still is on its way in, in pixels.
	return _reveal / 2 * 8 * (_roll_step if _roll_step != 0 else 0)


func _title(canvas: Gen3Canvas, area: Rect2i, kind: StringName, style: StringName, shift: int) -> void:
	var name: Image = _cached([&"title", kind], func() -> Image:
		var made := Gen3Canvas.new(Gen3Canvas.CLEAR, area.size)
		_screen.font.draw_centered(made.image, Rect2i(Vector2i.ZERO, area.size), _screen.words("pocket_%s" % kind), _ink(&"title"), style)
		return made.image)
	_clipped(canvas, name, area, shift)


static func _clipped(canvas: Gen3Canvas, image: Image, area: Rect2i, shift: int) -> void: # [param image] slid sideways inside [param area].
	var part := Rect2i(maxi(-shift, 0), 0, area.size.x - absi(shift), area.size.y)
	if part.has_area():
		canvas.draw(image, area.position + Vector2i(maxi(shift, 0), 0), part)


func _centered(canvas: Gen3Canvas, area: Rect2i, text: String, style: StringName) -> void:
	_screen.font.draw_centered(canvas.image, area, _screen.words(text), _ink(&"title"), style)


func _draw_label(canvas: Gen3Canvas) -> void: # Ruby's pocket names are rows of `gBagScreenLabels_Tilemap`.
	var shift: int = _name_offset()
	for side: int in 2 if shift != 0 else 1:
		var kind: StringName = pocket if side == 0 else _left
		var label: Image = _cached([&"title", kind], func() -> Image:
			return Gen3Canvas.tilemap(_assets.bytes("screen_tiles"), _assets.bytes("labels_map"), _palette, Vector2i(8, 2), {"stride": 32, "from": Vector2i(0, ((Gen3BagMenu.PAGE_POCKETS[&"ruby"] as Array).find(kind) + 1) * 2)}))
		_clipped(canvas, label, Rect2i(32, 80, 64, 16), shift if side == 0 else shift - 64 * signi(shift))


func _draw_sprites(canvas: Gen3Canvas) -> void:
	if _layout.has("bag"):
		var frame: int = 0 if _closed > 0 or page == &"berry_pouch" else int(BAG_FRAMES[page][pocket])
		var angle: int = SHAKE[_shake] if _shake < SHAKE.size() else 0
		canvas.draw(_turned(&"bag", frame, angle), (_layout["bag"] as Vector2i) - Vector2i(32, 32 - _drop))
	if _layout.has("ball"):
		canvas.draw(_turned(&"ball", 0, _roll * 8 * -_roll_step), (_layout["ball"] as Vector2i) - Vector2i(8, 8))
	if _layout.has("icon"):
		canvas.draw(item_icon(rows[list.at()].x if list.at() < rows.size() else -1), (_layout["icon"] as Vector2i) - Vector2i(16, 16))
	if swapping and _layout.has("swap"):
		_draw_swap_line(canvas)


func item_icon(item: int) -> Image:
	return _cached([&"icon", item], icon_image.bind(_assets, Gen3ItemIconAssets.shown_as(_data, item)))


static func icon_image(assets: Gen3Assets, item: int) -> Image: # `gItemIconTable`; -1 is the arrow of a list's last row.
	var last: int = assets.bytes("icon_tiles").size() / Gen3BagAssets.ICON_BYTES - 1
	var row: int = last if item < 0 else (item if item < last else 0)
	var palette: PackedInt32Array = Gen3Canvas.colors(assets.bytes("icon_palettes").slice(row * 0x20, row * 0x20 + 0x20))
	return Gen3Canvas.tiles(assets.bytes("icon_tiles"), palette, 3, row * 9, 9)


func _turned(sprite: StringName, frame: int, angle: int) -> Image: # A frame of the bag or its ball, turned [param angle] 256ths counterclockwise.
	return _cached([sprite, frame, posmod(angle, 256)], func() -> Image:
		if angle != 0:
			return Gen3Canvas.rotated(_turned(sprite, frame, 0), TAU * angle / 256.0)
		if sprite == &"ball":
			return Gen3Canvas.tiles(_assets.bytes("spinner"), Gen3Canvas.colors(_assets.bytes("spinner_palette")), 2)
		if page == &"pyramid":
			return Gen3Canvas.tiles(_assets.bytes("battle_bag"), Gen3Canvas.colors(_assets.bytes("battle_bag_palettes").slice(0x20 * level)), 8, 0, 64)
		var pouch: bool = page == &"berry_pouch"
		var sheet: String = "pouch" if pouch else ("bag_female" if _images["female"] else "bag_male")
		return Gen3Canvas.tiles(_assets.bytes(sheet), Gen3Canvas.colors(_assets.bytes("pouch_sprite_palette" if pouch else "bag_palette")), 8, frame * 64, 64))


func _draw_swap_line(canvas: Gen3Canvas) -> void:
	var kanto: bool = page == &"firered"
	var line: Image = _cached(&"line", func() -> Image: return swap_line(_assets, 9 if kanto else 8, kanto, 0 if kanto else 8))
	canvas.draw(line, (_layout["swap"] as Vector2i) + Vector2i(-8, list.row * 16 - 8))


static func swap_line(assets: Gen3Assets, pieces: int, kanto: bool, margin: int = 0) -> Image: # The line a moved row would drop at, 16 pixels a piece; [param margin] pulls the last one back over its neighbour.
	var piece: Image = Gen3Canvas.tiles(assets.bytes("swap_line"), Gen3Canvas.colors(assets.bytes("swap_palette")), 2)
	var line := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(pieces * 16, 16))
	for index: int in pieces:
		var last: bool = index == pieces - 1
		var part: Image = piece.get_region(Rect2i(0, 0 if index == 0 or last and kanto else 16, 16, 16))
		line.draw(Gen3Canvas.flipped(part) if last and kanto else part, Vector2i(index * 16 - (margin if last else 0), 0))
	return line.image


func _draw_arrows(canvas: Gen3Canvas) -> void: # The red arrows sway.
	var sway: int = arrow_sway(_clock, _screen.engine)
	var at: int = pockets.find(pocket)
	var ends: bool = page == &"firered" # Where FireRed's pockets stop.
	var shown: Dictionary = {"up": list.above(), "down": list.below(),
		"left": _layout.has("left") and pockets.size() > 1 and (at > 0 or not ends), "right": _layout.has("left") and pockets.size() > 1 and (at < pockets.size() - 1 or not ends)}
	for name: String in shown:
		if shown[name]:
			var vertical: bool = name in ["up", "down"]
			var shift := Vector2i(0, sway) if vertical else Vector2i(sway, 0)
			var arrow: Image = _arrow(name)
			canvas.draw(arrow, (_layout[name] as Vector2i) - arrow.get_size() / 2 + (shift if name in ["up", "left"] else -shift))


static func arrow_sway(clock: int, engine: StringName) -> int: # `SpriteCallback_ScrollIndicatorArrow`'s pixels after [param clock] frames; R/S's drift outwards and start over.
	return -((clock / 3 + 1) % 8) if engine == &"ruby" else roundi(2.0 * sin(TAU * (clock * 8 % 256) / 256.0))


func _arrow(name: String) -> Image:
	return _cached([&"arrow", name], func() -> Image: return arrow_image(_assets, name))


static func arrow_image(assets: Gen3Assets, name: String) -> Image: # A list's red arrow by direction, for every page that scrolls.
	var palette: PackedInt32Array = Gen3Canvas.colors(assets.bytes("arrows_palette"))
	if assets.has("arrow_up"):
		return Gen3Canvas.tiles(assets.bytes("arrow_%s" % name), palette, 2 if name in ["up", "down"] else 1)
	var image: Image = Gen3Canvas.tiles(assets.bytes("arrows"), palette, 2, 4 if name in ["up", "down"] else 0, 4)
	if name == "right":
		image.flip_x()
	elif name == "down":
		image.flip_y()
	return image


func _draw_disc(canvas: Gen3Canvas) -> void: # `SetDiscSpritePosition`: HMs lie first in the case.
	var number: int = int(_disc["item"]) - Gen3Bag.TM01
	if int(_disc["item"]) == 0 or int(_disc["y"]) >= DISC_HIDDEN:
		return
	var secret: bool = number >= 50
	var type: int = int(_data.move(_data.tmhm_move(number + 1)).get("type", 0))
	var disc: Image = _cached([&"disc", type, secret], func() -> Image:
		var palettes: PackedByteArray = _assets.bytes("disc_palettes") + _assets.bytes("disc_dragon_palette")
		var bank: int = DISC_PALETTES[type] * 0x20
		return Gen3Canvas.tiles(_assets.bytes("disc"), Gen3Canvas.colors(palettes.slice(bank, bank + 0x20)), 4, 16 if secret else 0, 16))
	var place: int = number - 50 if secret else number + 8
	canvas.draw(disc, Vector2i(41 - 14 * place / 58 - 16, 46 + 8 * place / 58 - 16 + int(_disc["y"])))


func _draw_info(canvas: Gen3Canvas) -> void: # `PrintMoveInfo`.
	var at: Vector2i = _layout["info"]
	for row: int in 4:
		canvas.draw(_info_icon(INFO_ICONS[row], 40), at + Vector2i(0, row * 12))
	var values: Array[String] = ["---", "---", "---", "---"]
	if machine > 0:
		var move: Dictionary = _data.move(_data.tmhm_move(machine - Gen3Bag.TM01 + 1))
		canvas.draw(type_icon(int(move.get("type", 0))), at + Vector2i(48, 0))
		values = ["", "---" if int(move.get("power", 0)) < 2 else "%3d" % int(move["power"]), "---" if int(move.get("accuracy", 0)) == 0 else "%3d" % int(move["accuracy"]), "%3d" % int(move.get("pp", 0))]
	var palette: PackedInt32Array = _cached(&"info", func() -> PackedInt32Array: return Gen3Canvas.colors(_assets.bytes("info_palette_1"), true))
	for row: int in 4:
		_screen.font.draw_right(canvas.image, at + Vector2i(48 + 7 + 18, row * 12), values[row], _screen.pair(palette, [14, 10]))


func type_icon(type: int) -> Image:
	return _cached([&"type", type], type_plate.bind(_data, _screen.font, type))


static func type_plate(data: GameData, font: Gen3Font, type: int) -> Image:
	return font.on_plate(info_icon(data.gen3_assets(&"bag_ui"), TYPE_ICONS[data.type_like(type)], 32), data, type)


func _info_icon(tile: int, width: int) -> Image: # A 12-pixel strip of `gMenuInfoElements_Gfx`, sixteen tiles across.
	return _cached([&"info", tile], info_icon.bind(_assets, tile, width))


static func info_icon(assets: Gen3Assets, tile: int, width: int) -> Image:
	var sheet: Image = Gen3Canvas.tiles(assets.bytes("info_icons"), Gen3Canvas.colors(assets.bytes("info_palette_1")), 16)
	return sheet.get_region(Rect2i(tile % 16 * 8, tile / 16 * 8, width, 12))


func _draw_rows(canvas: Gen3Canvas) -> void:
	var area: Rect2i = _layout["list"]
	var state: Array = [pocket, list.place(), source, registered, swapping, rows.duplicate()]
	if state != _listed_as:
		_listed_as = state
		_listed = _paint_rows(area.size)
	if _reveal > 0:
		var height: int = area.size.y - _reveal * 8
		var part := Rect2i(0, area.size.y - height if page == &"firered" else 0, area.size.x, height)
		canvas.draw(_listed, area.position + part.position, part)
		return
	canvas.draw(_listed, area.position)
	if page == &"ruby" and (source < 0 or swapping):
		canvas.outline(Rect2i(area.position + Vector2i(-1, list.row * 16), Vector2i(122, 16)), Gen3FieldVram.rgba(Gen3MenuScreen.RUBY_CURSOR))


func _paint_rows(size: Vector2i) -> Image:
	var image: Image = Gen3Canvas.new(Gen3Canvas.CLEAR, size).image
	for row: int in list.shown:
		var index: int = list.scroll + row
		var y: int = row * 16 + int({&"ruby": 0, &"emerald": 1}.get(look, 2))
		if index < rows.size():
			_paint_row(image, rows[index], y, _ink(&"red") if page == &"ruby" and index == source else _ink(&"list"))
		elif page == &"ruby":
			_write(image, Vector2i(0, y), last_words, _ink(&"list"))
		else:
			_write(image, Vector2i(9 if page in [&"firered", &"berry_pouch"] else 8, y), last_words, _ink(&"list"), _list_style())
	if page != &"ruby":
		_paint_cursor(image)
	return image


func _paint_cursor(image: Image) -> void: # A swap leaves the grey cursor on the row that moves and shows its line instead.
	var row: int = source - list.scroll if swapping else list.row
	if row >= 0 and row < list.shown:
		_write(image, Vector2i(1 if page in [&"firered", &"berry_pouch"] else 0, row * 16 + (1 if look == &"emerald" else 2)), PackedByteArray([CURSOR, Gen3Text.EOS]),
			_ink(&"gray" if source >= 0 else &"list"))


func _list_style() -> StringName:
	return Gen3Font.NARROW if look == &"emerald" else Gen3Font.NORMAL


func _write(image: Image, at: Vector2i, text: Variant, ink: PackedInt32Array, style: StringName = Gen3Font.NORMAL) -> int:
	return _screen.font.draw(image, at, text, ink, style)


func _paint_row(image: Image, slot: Vector2i, y: int, ink: PackedInt32Array) -> void:
	match look:
		&"ruby": _paint_ruby_row(image, slot, y, ink)
		&"emerald": _paint_emerald_row(image, slot, y, ink)
		_: _paint_kanto_row(image, slot, y, ink)


func _paint_ruby_row(image: Image, slot: Vector2i, y: int, ink: PackedInt32Array) -> void:
	var counted: int = 0 # The multiplication sign's x, 0 without a count.
	if pocket in [&"machines", &"berries"]:
		var secret: bool = slot.x >= Gen3Bag.TM01 + 50
		image.blend_rect(_number_mark(secret), Rect2i(0, 0, 16, 16), Vector2i(0, y))
		var number: int = item_number(slot.x)
		_write(image, Vector2i(17 if secret else 8, y), str(number) if secret else "%02d" % number, ink)
		_write(image, Vector2i(24, y), item_title(slot.x), ink)
		counted = 0 if secret else (102 if pocket == &"machines" else 96)
	else:
		_write(image, Vector2i(0, y), item_title(slot.x), ink)
		counted = 0 if pocket == &"key" else 102
		if slot.x == registered:
			image.blend_rect(_ruby_tiles([0x5A, 0x5B, 0x5C, 0x6A, 0x6B, 0x6C], 3), Rect2i(0, 0, 24, 16), Vector2i(96, y))
	if counted > 0:
		_write(image, Vector2i(counted, y), "×", ink)
		_screen.font.draw_right(image, Vector2i(120, y), str(slot.y), ink)


func _number_mark(secret: bool) -> Image: # Ruby's "No" and "HM" tiles.
	return _ruby_tiles([0x5D, 0x5E, 0x6D, 0x6E], 2, 1) if secret else _ruby_tiles([0x59, RUBY_ROW_TILE, 0x69, RUBY_ROW_TILE], 2)


func _ruby_tiles(numbers: Array, columns: int, bank: int = 0) -> Image:
	return _cached([&"tiles", numbers[0]], func() -> Image:
		var image := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(columns * 8, numbers.size() / columns * 8))
		for index: int in numbers.size():
			var tile: Image = Gen3Canvas.tiles(_assets.bytes("screen_tiles"), _palette, 1, numbers[index], 1, bank)
			image.draw(tile, Vector2i(index % columns, index / columns) * 8)
		return image.image)


func _paint_emerald_row(image: Image, slot: Vector2i, y: int, ink: PackedInt32Array) -> void:
	var secret: bool = pocket == &"machines" and slot.x >= Gen3Bag.TM01 + 50
	var name: String = item_title(slot.x)
	if pocket in [&"machines", &"berries"] or page == &"pyramid" and slot.x in range(Gen3Bag.FIRST_BERRY, Gen3Bag.LAST_BERRY + 1):
		var number: int = item_number(slot.x)
		name = _screen.words("number_hm" if secret else "number_item", {1: number if secret else "%02d" % number, 2: name})
	_write(image, Vector2i(8, y), name, ink, Gen3Font.NARROW)
	if secret:
		image.blend_rect(_hm_icon(), Rect2i(0, 0, 16, 16), Vector2i(8, y - 1))
	elif page == &"pyramid" or pocket != &"key" and not important(slot.x):
		var text: String = _screen.words("times", {1: padded(slot.y, 3 if pocket == &"berries" else 2)})
		_screen.font.draw_right(image, Vector2i(119, y), text, ink, Gen3Font.NARROW)
	elif slot.x == registered:
		image.blend_rect(_select_icon(), Rect2i(0, 0, 24, 16), Vector2i(96, y - 1))


func _paint_kanto_row(image: Image, slot: Vector2i, y: int, ink: PackedInt32Array) -> void:
	var secret: bool = page == &"tm_case" and slot.x >= Gen3Bag.TM01 + 50
	if page == &"firered":
		_write(image, Vector2i(9, y), item_title(slot.x), _ink(&"blue") if slot.x in [Gen3Bag.TM_CASE, Gen3Bag.BERRY_POUCH] else ink)
	else:
		write_numbered(image, slot.x, Vector2i(8 if page == &"tm_case" else 9, y), ink)
	if secret:
		return
	if not important(slot.x):
		_write(image, Vector2i(126 if page == &"tm_case" else 110, y), _screen.words("times", {1: padded(slot.y, 3)}), ink, Gen3Font.SMALL)
	elif slot.x == registered:
		image.blend_rect(_select_icon(), Rect2i(0, 0, 24, 16), Vector2i(112, y))


func write_numbered(image: Image, item: int, at: Vector2i, ink: PackedInt32Array, more: String = "") -> void: # `GetTMNumberAndMoveString` and `GetBerryNameAndIndexForMenu`, with [param more] after the name.
	var secret: bool = item >= Gen3Bag.TM01 + 50
	var number: int = item_number(item)
	var left: int = _write(image, at + Vector2i(18 if secret else 0, 0), _screen.words("number_clear") + (str(number) if secret else "%02d" % number) + " ", ink, Gen3Font.SMALL)
	var lines: PackedStringArray = (item_title(item) + more).split("\n")
	_write(image, Vector2i(left, at.y), lines[0], ink)
	if lines.size() > 1:
		_write(image, at + Vector2i(0, _layout["line"]), lines[1], ink)
	if secret:
		image.blend_rect(_hm_icon(), Rect2i(0, 0, 16, 12), at)


static func padded(count: int, digits: int) -> String: # `STR_CONV_MODE_RIGHT_ALIGN`, whose spaces are a digit wide.
	return "<UNK_SPACER>".repeat(digits - str(count).length()) + str(count)


func _hm_icon() -> Image:
	return _cached(&"hm", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("hm_icon"), _palette if page == &"emerald" else _window_palette(), 2, 0, 4, 1 if page == &"emerald" else 0))


func _select_icon() -> Image:
	return _cached(&"select", func() -> Image:
		if page == &"emerald":
			return Gen3Canvas.tiles(_assets.bytes("select_icon"), _palette, 3, 0, 6, 1)
		return Gen3Canvas.tiles(_assets.bytes("select_icon"), Gen3Canvas.colors(_assets.bytes("window_palette")), 3, 0, 6))


func important(item: int) -> bool:
	return int(_data.item(item).get("importance", 0)) != 0


func item_title(item: int) -> String: # A list's name for an item, a machine's being its move's.
	if item >= Gen3Bag.TM01 and item <= Gen3Bag.HM08:
		return String(_data.move(_data.tmhm_move(item - Gen3Bag.TM01 + 1)).get("name", ""))
	return String(_data.item(item).get("name", ""))


static func item_number(item: int) -> int:
	if item >= Gen3Bag.TM01 + 50:
		return item - Gen3Bag.TM01 - 49
	return item - Gen3Bag.TM01 + 1 if item >= Gen3Bag.TM01 else item - Gen3Bag.FIRST_BERRY + 1
