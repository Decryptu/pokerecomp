class_name Gen3DexHabitats
extends Gen3DexKantoPage # FireRed and LeafGreen's pages of species that share a habitat, up to four to a page.

const PLACES: Array[Array] = [ # `sCategoryPageIconCoords`: each picture's cell, then its label's, by how many share the page.
	[Vector4i(11, 3, 11, 11)], [Vector4i(3, 3, 11, 3), Vector4i(18, 9, 10, 11)], [Vector4i(1, 2, 9, 2), Vector4i(11, 9, 3, 11), Vector4i(21, 3, 21, 11)],
	[Vector4i(0, 2, 6, 3), Vector4i(7, 10, 0, 12), Vector4i(15, 10, 22, 11), Vector4i(22, 2, 15, 4)],
]
const TURNS: Array[Array] = [ # `sDexScreenPageTurnColumns`: the page's own column shown in each of the screen's, past which lies its back.
	[], [5, 11, 17, 23, 29], [2, 5, 8, 11, 14, 17, 20, 23, 26, 29], [2, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29],
	[2, 4, 5, 7, 8, 10, 11, 13, 14, 16, 17, 19, 20, 22, 23, 25, 26, 28, 29], [1, 2, 3, 4, 7, 8, 9, 10, 11, 12, 13, 15, 16, 17, 19, 20, 21, 23, 24, 25, 27, 28, 29],
	[1, 2, 3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 20, 21, 22, 23, 25, 26, 27, 28, 29],
	[1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 23, 24, 25, 26, 27, 28, 29],
	[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29],
	[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29],
]
const PAGE_BYTES: int = 10
const FRAME_BANK: int = 5
const PULSE: Vector2i = Vector2i(2, 8) # The frame's two colours the chosen one cycles.
const LABEL := Vector2i(64, 40)
const ZOOM_FULL: int = 6
const REGISTER_FRAMES: int = 31

var _habitat: int
var _pages: Array[Array] = [] # The pages with something seen on them, as species.
var _page: int = 0
var _choice: int = 0
var _parent: Gen3DexKantoPage
var _registering: bool = false
var _pointing: bool = true
var _pulse: int = 0
var _zoom: int = -1
var _turning: int = -1
var _wait: int = 0


static func open_pages(from: Gen3Dex, habitat: int) -> Array[Array]: # `DexScreen_IsPageUnlocked` and `DexScreen_CreateCategoryPageSpeciesList`.
	var out: Array[Array] = []
	var table: PackedByteArray = from.assets.bytes("habitat_%d" % habitat)
	for at: int in range(0, table.size(), PAGE_BYTES):
		var page_species: Array[int] = []
		for index: int in table.decode_u16(at):
			var species: int = from._data.gen3_species_number(table.decode_u16(at + 2 + index * 2))
			if from.seen(species) and (from.national_enabled() or from.regional_numbers.has(species)):
				page_species.append(species)
		if not page_species.is_empty():
			out.append(page_species)
	return out


static func holding(owner: Gen3DexScreen, species: int, parent: Gen3DexKantoPage) -> Gen3DexHabitats: # `DexScreen_LookUpCategoryBySpecies`.
	for habitat: int in Gen3DexContents.HABITATS.size():
		var pages: Array[Array] = open_pages(owner.dex, habitat)
		for index: int in pages.size():
			if species in pages[index]:
				var out := Gen3DexHabitats.new(owner, habitat, parent)
				out._page = index
				out._choice = pages[index].find(species)
				return out
	return null


func _init(owner: Gen3DexScreen, habitat: int, parent: Gen3DexKantoPage) -> void:
	super(owner)
	_habitat = habitat
	_parent = parent
	_pages = open_pages(dex, habitat)


func register() -> void: # `Task_DexScreen_RegisterMonToPokedex`.
	_registering = true
	_wait = REGISTER_FRAMES
	screen.fade = Gen3StepScreen.FADE_FULL
	screen.run([screen.fade_in, _linger, screen.call_once(_open.bind(true))])


func _linger() -> bool:
	_wait -= 1
	return _wait <= 0


func title() -> String:
	return Gen3DexContents.HABITATS[_habitat]


func title_right() -> String:
	return "" if _registering else "PAGE%2d/%2d" % [_page + 1, _pages.size()]


func controls() -> String:
	return "" if _registering else "<KEYPAD_ICON 11>PICK+FLIP PAGE <KEYPAD_ICON 0>CHECK <KEYPAD_ICON 1>CANCEL"


func animate() -> void:
	_pulse = (_pulse + 1) % 16


func idle() -> void:
	var move: int = int(PokeButton.RIGHT in screen._repeated) - int(PokeButton.LEFT in screen._repeated)
	if screen.pressed_any([PokeButton.A]):
		screen.play("select")
		_open(false)
	elif screen.pressed_any([PokeButton.B]):
		screen.turn(_parent)
	elif move != 0 and _choice + move >= 0 and _choice + move < _pages[_page].size():
		_choice += move
		screen.play("select")
	elif move != 0 and _page + move >= 0 and _page + move < _pages.size():
		_flip(move)
	elif move != 0:
		screen.turn(_parent)


func _flip(move: int) -> void: # `DexScreen_FlipCategoryPageInDirection`: a page curls away to the right, or back over from the left.
	_pointing = false
	screen.fade_color = _back_color()
	var land: Array = [screen.call_once(_land.bind(move))]
	if move > 0:
		screen.play("ball_tray")
		_turning = TURNS.size() - 1
		screen.run([_curl.bind(-1), screen.call_once(_show.bind(1)), screen.fade_in] + land)
	else:
		screen.run([screen.fade_out, screen.call_once(_show.bind(-1)), screen.call_once(_uncover), _curl.bind(1)] + land)


func _back_color() -> int:
	return dex.assets.bytes("national_colors" if dex.national_enabled() else "kanto_colors").decode_u16(PULSE.x * 7)


func _curl(step: int) -> bool:
	_turning += step
	return _turning <= 0 if step < 0 else _turning >= TURNS.size() - 1


func _show(move: int) -> void:
	_page += move
	_turning = -1
	if move > 0:
		screen.fade = Gen3StepScreen.FADE_FULL


func _uncover() -> void:
	_turning = 0
	screen.fade = 0
	screen.play("ball_tray")


func _land(move: int) -> void:
	_turning = -1
	_choice = 0 if move > 0 else _pages[_page].size() - 1
	_pointing = true
	_pulse = 0
	screen.fade_color = WHITE


func _open(registered: bool) -> void:
	_pointing = false
	_zoom = -1
	var next := Gen3DexData.new(screen, _pages[_page][_choice], self, registered)
	screen.run([_unfold.bind(1), screen.call_once(screen.show_page.bind(next)), screen.call_once(next.cry.bind(next.species))])


func _unfold(step: int) -> bool:
	_zoom += step
	return _zoom == ZOOM_FULL if step > 0 else _zoom < 0


func leave_data() -> void: # The page folds back into its label.
	_zoom = ZOOM_FULL + 1
	screen.show_page(self)
	screen.run([_unfold.bind(-1), screen.call_once(set.bind("_pointing", true))])


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	if _turning >= 0:
		_draw_turning(canvas)
	else:
		canvas.draw(_page_image(), Vector2i.ZERO)
		if _pointing and screen.fade == 0:
			_draw_choice(canvas)
	if _zoom >= 0:
		var label: Vector4i = PLACES[_pages[_page].size() - 1][_choice]
		var page := zoomed(Vector2i(label.z, label.w), mini(_zoom, ZOOM_FULL))
		canvas.draw(paper(page[0], page[1]), Vector2i.ZERO)
	draw_bars(canvas)
	if _pointing and not _registering:
		if _page > 0:
			draw_arrow(canvas, "left")
		if _page < _pages.size() - 1:
			draw_arrow(canvas, "right")
	return canvas.image


static func zoomed(label: Vector2i, scale: int) -> Array: # The page's cells inside its border and the row of its band, growing out of the label's cell.
	var size := Vector2i(mini(6 + scale * 4, 28), mini(3 + scale * 2, 14))
	var at: Vector2i = label - Vector2i(scale * 2, scale)
	at.x = clampi(at.x, 0, 28 - size.x)
	at.y = clampi(at.y, 2, 16 - size.y)
	return [Rect2i(at + Vector2i.ONE, size), at.y + size.y / 2 + 2]


func _page_image() -> Image:
	return art("habitat/%d/%d" % [_habitat, _page], func() -> Image:
		var canvas := Gen3Canvas.new()
		canvas.draw(background(HABITAT), Vector2i.ZERO)
		var species: Array = _pages[_page]
		for slot: int in species.size():
			var place: Vector4i = PLACES[species.size() - 1][slot]
			canvas.draw(_picture_frame(0), Vector2i(place.x, place.y) * 8)
			canvas.draw(dex.picture(species[slot]), Vector2i(place.x, place.y) * 8)
			_draw_label(canvas, species[slot], Vector2i(place.z, place.w) * 8)
		return canvas.image)


func _picture_frame(step: int) -> Image: # `DexScreen_CreateCategoryPageSelectionCursor`'s pair of colours [param step].
	return art("frame/%d" % step, func() -> Image:
		var own: PackedInt32Array = colors.slice(FRAME_BANK * 16, FRAME_BANK * 16 + 16)
		var pulse: PackedInt32Array = Gen3Canvas.colors(dex.assets.bytes("cursor_colors"), true)
		own[PULSE.x] = pulse[step * 2]
		own[PULSE.y] = pulse[step * 2 + 1]
		own[0] = 0
		var tiles_name: String = "national_tiles" if dex.national_enabled() else "kanto_tiles"
		return Gen3Canvas.tilemap(dex.assets.bytes(tiles_name), dex.assets.bytes("page_map"), own, Vector2i(8, 8), {"stride": 8}))


func _draw_label(canvas: Gen3Canvas, species: int, at: Vector2i) -> void:
	canvas.draw(art("label", func() -> Image: return Gen3Canvas.tiles(dex.assets.bytes("page_tiles"), colors, 8)), at)
	write_number(canvas, at + Vector2i(12, 0), species)
	write(canvas, at + Vector2i(2, 13), dex.species_name(species), PLAIN, Gen3Font.NORMAL)
	if dex.caught(species):
		canvas.draw(art("caught", func() -> Image: return Gen3Canvas.tiles(dex.assets.bytes("caught"), colors, 1, 0, 1)), at + Vector2i(2, 3))


func _draw_choice(canvas: Gen3Canvas) -> void:
	var species: Array = _pages[_page]
	var place: Vector4i = PLACES[species.size() - 1][_choice]
	var step: int = _pulse / 4 + 1
	canvas.draw(_picture_frame(step), Vector2i(place.x, place.y) * 8)
	canvas.draw(dex.picture(species[_choice]), Vector2i(place.x, place.y) * 8)
	canvas.draw(art("outline/%d" % step, func() -> Image: return _outline(step)), Vector2i(place.z, place.w) * 8)


func _outline(step: int) -> Image: # `ListMenuSetUpRedOutlineCursorSpriteOamTable`: corners, then the sides between them.
	var ink: PackedInt32Array = Gen3Canvas.colors(dex.assets.bytes("arrows_palette"))
	ink[1] = Gen3Canvas.colors(dex.assets.bytes("cursor_colors"), true)[step * 2]
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, LABEL)
	var far: Vector2i = LABEL - Vector2i(8, 8)
	var draw_tile := func(number: int, at: Vector2i) -> void: canvas.draw(Gen3Canvas.tiles(dex.assets.bytes("outline"), ink, 1, number, 1), at)
	for x: int in range(8, far.x, 8):
		draw_tile.call(2, Vector2i(x, 0))
		draw_tile.call(5, Vector2i(x, far.y))
	for y: int in range(8, far.y, 8):
		draw_tile.call(3, Vector2i(0, y))
		draw_tile.call(4, Vector2i(far.x, y))
	draw_tile.call(0, Vector2i.ZERO)
	draw_tile.call(1, Vector2i(far.x, 0))
	draw_tile.call(6, Vector2i(0, far.y))
	draw_tile.call(7, far)
	return canvas.image


func _draw_turning(canvas: Gen3Canvas) -> void: # `DexScreen_TurnCategoryPage_BgEffect`.
	canvas.draw(background(TURNED), Vector2i.ZERO)
	var page: Image = _page_image()
	var columns: Array = TURNS[_turning]
	for x: int in columns.size():
		canvas.draw(page, Vector2i(x * 8, 0), Rect2i(int(columns[x]) * 8, 0, 8, 160))
