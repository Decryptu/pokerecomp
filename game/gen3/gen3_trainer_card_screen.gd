class_name Gen3TrainerCardScreen
extends Gen3StepScreen # trainer_card.c: the player's card, its back behind a flip.

const TEXT_AT := Vector2i(8, 8) # `WIN_CARD_TEXT`'s corner; Ruby prints on the whole screen.
const RUBY_DROP: int = 4 # Ruby scrolls the card and all on it four lines down.
const LAYOUTS: Dictionary = { # `back` is a statistic's label x and the right edge of its value.
	&"ruby": {"stride": 32, "picture": Vector2i(152, 40), "stars": Vector2i(15, 6), "badges": 15, "down": 3, "low": 75, "up": 3, "dark": false},
	&"firered": {"stride": 30, "picture": Vector2i(165, 44), "stars": Vector2i(15, 7), "badges": 16, "down": 7, "low": 77, "up": 5, "dark": true},
	&"emerald": {"stride": 30, "picture": Vector2i(153, 40), "stars": Vector2i(15, 7), "badges": 15, "down": 7, "low": 77, "up": 5, "dark": true},
}
const PICTURES: Dictionary = {&"ruby": 0, &"firered": 135, &"emerald": 71} # The boy's front picture; the girl's is next.
const STAR_TILE: int = 0x8F
const BADGE_TILES: Dictionary = {&"ruby": 0xA4, &"firered": 0xC0, &"emerald": 0xC0} # Where the badges follow the card's own tiles.
const BADGE_BANK: int = 3
const STAR_BANK: int = 4
const BLINK: Dictionary = {&"ruby": 60, &"firered": 61, &"emerald": 61}
const MARK_TILES: Array[int] = [0x8D, 0x9D] # The "times" sign after a count, two tiles high.
const STICKER_VARS: int = 0x4049 # `VAR_HOF_BRAG_STATE` and the two after it.
const STICKERS: int = 3
const ICON_VARS: int = 0x4043 # `VAR_TRAINER_CARD_MON_ICON_1`.
const TINT_VAR: int = 0x4042
const TINTS: Array[Vector3i] = [Vector3i.ZERO, Vector3i.ZERO, Vector3i(500, 330, 310), Vector3i(307, 256, 240)] # `MON_ICON_TINT_*`: none, black, pink and sepia, in 256ths of a pixel's grey.
const GREY := Vector3i(76, 151, 29)

var card: Gen3TrainerCard
var on_back: bool = false
var _assets: Gen3Assets
var _palette: PackedInt32Array
var _tiles: PackedByteArray
var _ink: PackedInt32Array
var _red: PackedInt32Array
var _art: Dictionary = {}
var _layout: Dictionary
var _top: int = 0
var _opening: bool = false
var _flipping: bool = false
var _blink: int
var _colon: bool = true


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void: # Options: `frame` and `records` ([Gen3TrainerCard]'s).
	super(data, events, options)
	card = Gen3TrainerCard.new(data, events, options.get("records", {}))
	_assets = data.gen3_assets(&"trainer_card")
	_layout = LAYOUTS[engine]
	_palette = Gen3Canvas.colors(_assets.bytes("palette_%d" % card.stars))
	if card.girl:
		_palette = _palette.slice(0, 16) + Gen3Canvas.colors(_assets.bytes("girl_palette")) + _palette.slice(32, 48)
	_palette.append_array(Gen3Canvas.colors(_assets.bytes("badge_palette")))
	_palette.append_array(Gen3Canvas.colors(_assets.bytes("star_palette")))
	_tiles = _assets.bytes("tiles").slice(0, int(BADGE_TILES[engine]) * GbaTiles.TILE_BYTES)
	_tiles.resize(int(BADGE_TILES[engine]) * GbaTiles.TILE_BYTES)
	_tiles.append_array(_assets.bytes("badge_tiles"))
	_ink = box.ink
	var colors: PackedInt32Array = Gen3Canvas.colors(data.world_text_box().get("frame_palette", PackedByteArray()), true)
	_red = PackedInt32Array([colors[4], colors[5]]) if engine != &"ruby" else _ruby_red()
	_blink = int(events.play_time["frames"])
	_colon = engine != &"ruby" or int(events.play_time["seconds"]) % 2 == 1
	fade = FADE_FULL
	run([fade_in, call_once(play.bind("card_open"))] if engine != &"ruby" else [fade_in])


func _ruby_red() -> PackedInt32Array:
	var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("value_palette"), true)
	return PackedInt32Array([colors[1], colors[8]])


func animate() -> void: # `BlinkTimeColon`.
	_blink += 1
	if _blink >= int(BLINK[engine]):
		_blink = 0
		_colon = not _colon


func idle() -> void: # Ruby's card never turns back.
	if pressed_any([PokeButton.B]):
		if on_back and engine != &"ruby":
			_flip()
		else:
			_close()
	elif pressed_any([PokeButton.A]):
		if on_back:
			_close()
		else:
			_flip()


func _close() -> void:
	run([fade_out, call_once(finish.bind({"action": "close"}))])


func _flip() -> void:
	play("card_flip")
	_flipping = true
	_opening = false
	_top = 0
	run([_fold, call_once(_turn), _unfold, call_once(_landed)])


func help_context() -> int: # The side it turns to, from the first frame of the flip.
	return Gen3HelpTopics.Context.CARD_BACK if on_back != (_flipping and not _opening) else Gen3HelpTopics.Context.CARD_FRONT


func _fold() -> bool: # `Task_AnimateCardFlipDown`.
	_top = mini(_top + int(_layout["down"]), int(_layout["low"]))
	return _top == int(_layout["low"])


func _turn() -> void:
	on_back = not on_back
	_opening = true
	if engine != &"ruby":
		play("card_flipping")


func _unfold() -> bool:
	_top = maxi(_top - int(_layout["up"]), 0)
	return _top == 0


func _landed() -> void:
	_flipping = false
	if engine != &"ruby":
		play("card_open")


static func rows(top: int, opening: bool) -> PackedInt32Array: # `gScanlineEffectRegBuffers`: the card's line each screen line from [param top] to its mirror shows.
	var out := PackedInt32Array()
	var height: int = 160 - top * 2
	var at: int = -top << 16
	var step: int = 0xA00000 / height - 0x10000
	var change: int = step / height * (1 if opening else -1)
	step = step / 2 if opening else step * 2
	for y: int in range(top, 160 - top):
		out.append(y + (at >> 16))
		at += step
		step += change
	return out


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(_layer("background"), Vector2i.ZERO)
	if _flipping:
		_draw_flip(canvas)
		return canvas.image
	canvas.draw(_timed_side(), Vector2i(0, RUBY_DROP if engine == &"ruby" else 0))
	return canvas.image


func _draw_flip(canvas: Gen3Canvas) -> void: # Ruby turns the text too; the others hide it and darken the card as it narrows.
	var source: Image = _timed_side() if engine == &"ruby" else _layer("back" if on_back else "front")
	var drop: int = RUBY_DROP if engine == &"ruby" else 0
	var dark: int = (_top + 40) / 10
	if bool(_layout["dark"]) and dark > 4:
		var shade: Image = Gen3Canvas.solid(Gen3Canvas.SIZE, dark * 16 << 24)
		source = source.duplicate()
		source.blend_rect_mask(shade, source, Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Vector2i.ZERO)
	var lines: PackedInt32Array = rows(_top, _opening)
	for index: int in lines.size():
		if lines[index] >= drop and lines[index] < 160 + drop:
			canvas.draw(source, Vector2i(0, _top + index), Rect2i(0, lines[index] - drop, 240, 1))


func art(key: String, make: Callable) -> Image:
	if not _art.has(key):
		_art[key] = make.call()
	return _art[key]


func _layer(name: String) -> Image:
	return art(name, func() -> Image: return Gen3Canvas.tilemap(_tiles, _map(name), _palette, Vector2i(30, 20), {"stride": _layout["stride"]}))


func _map(name: String) -> PackedByteArray:
	var map: PackedByteArray = _assets.bytes(name)
	if name == "front" and engine == &"ruby" and card.dex < 0: # `TrainerCard_ClearPokedexLabel`.
		map = map.duplicate()
		for y: int in [10, 11]:
			for x: int in range(3, 17):
				map.encode_u16((y * 32 + x) * 2, 1)
	return map


func _side() -> Image:
	return art("side/%s" % on_back, func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		canvas.draw(_layer("back" if on_back else "front"), Vector2i.ZERO)
		var writer := Gen3TrainerCardText.new(canvas, card, box.font, _ink, _red)
		if on_back:
			_draw_marks(canvas)
			writer.back()
		else:
			_draw_front(canvas)
			writer.front()
		return canvas.image)


func _tile(canvas: Gen3Canvas, number: int, cell: Vector2i, bank: int) -> void:
	canvas.draw(Gen3Canvas.tiles(_tiles, _palette, 1, number, 1, bank), cell * 8)


func _draw_front(canvas: Gen3Canvas) -> void:
	canvas.draw(Gen3Pictures.trainer(_data, int(PICTURES[engine]) + int(card.girl)), _layout["picture"])
	for star: int in card.stars:
		_tile(canvas, STAR_TILE, (_layout["stars"] as Vector2i) + Vector2i(star, 0), STAR_BANK)
	for badge: int in Gen3TrainerCard.BADGES:
		if card.badges[badge]:
			for corner: int in 4:
				_tile(canvas, int(BADGE_TILES[engine]) + _badge_tile(_assets, engine, badge, corner), Vector2i(4 + badge * 3 + corner % 2, int(_layout["badges"]) + corner / 2), BADGE_BANK)


static func _badge_tile(assets: Gen3Assets, engine_name: StringName, badge: int, corner: int) -> int: # Of `badge_tiles`.
	if engine_name == &"ruby":
		return assets.bytes("badge_map").decode_u16(badge * 8 + corner * 2) - int(BADGE_TILES[engine_name])
	return badge * 2 + corner % 2 + corner / 2 * 16


static func badge_picture(data: GameData, badge: int) -> Image:
	var assets: Gen3Assets = data.gen3_assets(&"trainer_card")
	var colors: PackedInt32Array = Gen3Canvas.colors(assets.bytes("badge_palette"))
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(16, 16))
	for corner: int in 4:
		var number: int = _badge_tile(assets, Gen3FieldInput.ENGINES[data.id], badge, corner)
		canvas.draw(Gen3Canvas.tiles(assets.bytes("badge_tiles"), colors, 1, number, 1), Vector2i(corner % 2, corner / 2) * 8)
	return canvas.image


func _draw_marks(canvas: Gen3Canvas) -> void: # `DrawCardBackStats`, then FireRed's photo and stickers.
	var marks: Array[Vector3i] = []
	if engine == &"emerald":
		marks = [Vector3i(27, 9, card.trades), Vector3i(27, 13, card.contests)]
	elif engine == &"firered":
		marks = [Vector3i(26, 9, card.trades), Vector3i(21, 13, card.berry_crush), Vector3i(27, 11, card.union_room)]
	for mark: Vector3i in marks:
		for half: int in 2 if mark.z > 0 else 0:
			_tile(canvas, MARK_TILES[half], Vector2i(mark.x, mark.y + half), int(engine == &"firered"))
	if engine == &"firered":
		_draw_photo(canvas)


func _draw_photo(canvas: Gen3Canvas) -> void:
	for slot: int in Gen3ScriptServices.PARTY_SIZE:
		var species: int = _data.gen3_species_number(_events.var_get(ICON_VARS + slot))
		if species > 0:
			var icon: Image = Gen3Pictures.icon(_data, {"species": species})
			canvas.draw(tinted(icon, clampi(_events.var_get(TINT_VAR), 0, TINTS.size() - 1)), Vector2i(3 + slot * 4, 15) * 8)
	for index: int in STICKERS:
		var kind: int = _events.var_get(STICKER_VARS + index)
		if kind > 0:
			var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("sticker_palettes"))
			canvas.draw(Gen3Canvas.tiles(_assets.bytes("sticker_tiles"), colors, 2, index * 4, 4, mini(kind, 4) - 1), Vector2i(2 + index * 3, 2) * 8)


static func tinted(source: Image, tint: int) -> Image: # `TintPalette_CustomTone` and `TintPalette_SepiaTone`, on the drawn colours.
	if tint == 0:
		return source
	var pixels: PackedInt32Array = source.get_data().to_int32_array()
	for at: int in pixels.size():
		if pixels[at] == 0:
			continue
		var grey: int = (pixels[at] >> 3 & 31) * GREY.x + (pixels[at] >> 11 & 31) * GREY.y + (pixels[at] >> 19 & 31) * GREY.z >> 8
		var tone: Vector3i = (TINTS[tint] * grey / 256).mini(31)
		pixels[at] = Gen3FieldVram.rgba(tone.x | tone.y << 5 | tone.z << 10)
	return Image.create_from_data(source.get_width(), source.get_height(), false, source.get_format(), pixels.to_byte_array())


func _timed_side() -> Image:
	if on_back:
		return _side()
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	canvas.draw(_side(), Vector2i.ZERO)
	Gen3TrainerCardText.new(canvas, card, box.font, _ink, _red).time(Vector2i.ZERO if engine == &"ruby" else TEXT_AT, _events.play_time, _colon)
	return canvas.image
