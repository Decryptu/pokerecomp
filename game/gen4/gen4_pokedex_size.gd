class_name Gen4PokedexSize
extends Gen4PokedexView

## The species beside the player (`pokedex_height_check.c`), or both on the scales (`ov21_021E737C.c`), and the
## two buttons that choose (`ov21_021E68F4.c`).

enum Member { MAIN = 33, SUB = 34, BEAM = 36, SUB_MAP = 61, WEIGHT_MAP = 73, HEIGHT_MAP = 74 }
enum Colours { SCENE = 6, BUTTONS = 11, ICONS = 14 }
enum Icon { PLATE = 0, FOOT = 1, HEAD = 3, FIGURE = 5 } ## A girl's come after a boy's.
const LEFT := Vector2i(88, 88)
const RIGHT := Vector2i(168, 88)
const AXIS := Vector2i(128, 64)
const BEAM := Vector2i(128, 96)
const BEAM_SIZE := Vector2i(128, 16)
const TILTED := Rect2i(56, 64, 144, 64) ## Where it is seen.
const FOOT := Vector2i(128, 106)
const PLATE: int = 24 ## Under who stands on it.
const NAMES := Vector2i(26, 146)
const NAME_Y: int = 152
const LABELS := Vector2i(32, 152)
const LABEL_Y: int = 168
const VALUE: int = 78 ## The right end of a value from its label.
const BUTTONS: Array[Vector2i] = [Vector2i(68, 120), Vector2i(188, 120)]
const TOUCHED := Vector2i(120, 112)
const OUTLINE := Vector2i(104, 96)
const NEAREST: int = 0
const FIRST_ROW: int = 4

var _by_weight: bool = false
var _buttons: Array[Gen4PokedexButton] = []
var _frames: Array[int] = [0, 0]
var _scales: Gen4PokedexMeasures
var _riders: Array[Gen4Sprite] = [] ## By [enum Gen4PokedexMeasures.Who], then their plates.
var _plank: Image
var _beam: Gen4Picture ## It, turned.


func open_top() -> void:
	var text: Gen4Window = open_page(top, order.national, Gen4PokedexText.say(data, Gen4PokedexText.Entry.INFO + Gen4PokedexTabs.Tab.SIZE))
	top.background(3, Member.MAIN, Member.WEIGHT_MAP if _by_weight else Member.HEIGHT_MAP)
	_scales = null
	_riders.clear()
	var species: int = order.current()
	var form: int = Gen4PokedexRecords.first_form(data.id, state, species)
	if _by_weight:
		_write(text, Gen4PokedexText.Entry.WEIGHT_CHECK, Gen4PokedexText.Entry.WEIGHT, Gen4PokedexText.weight(data, species, form), Gen4PokedexText.Entry.PLAYER_WEIGHT)
		_put_on_scales(species, form)
	else:
		_write(text, Gen4PokedexText.Entry.HEIGHT_CHECK, Gen4PokedexText.Entry.HEIGHT, Gen4PokedexText.height(data, species, form), Gen4PokedexText.Entry.PLAYER_HEIGHT)
		_put_beside(species)


func _write(text: Gen4Window, title: int, label: int, value: String, players: int) -> void:
	var font: Gen4Font = Gen4Font.of(data)
	text.write_centred(font, Gen4PokedexText.say(data, title), 24)
	text.write(font, Gen4PokedexText.name(data, order.current()), NAMES.x, NAME_Y)
	text.write(font, state.player_name, NAMES.y, NAME_Y)
	for at: int in [LABELS.x, LABELS.y]:
		text.write(font, Gen4PokedexText.say(data, label), at, LABEL_Y)
	text.write_right(font, value, LABELS.x + VALUE, LABEL_Y)
	text.write_right(font, Gen4PokedexText.say(data, players + state.gender), LABELS.y + VALUE, LABEL_Y)


func _put_beside(species: int) -> void: ## Both as shadows, one of them made smaller.
	var girl: bool = state.gender != 0
	var how: Vector2 = Gen4PokedexMeasures.place(data.gen4_files(), species, Gen4PokedexMeasures.Who.PLAYER, girl)
	var icons: Gen4Cells = top.cells(Gen4PokedexArt.SIZE_ICONS)
	var player: Gen4Sprite = top.surface.sprite(Gen4PokedexMeasures.figure(icons, Icon.FIGURE + int(girl), how.y), 0, RIGHT + Vector2i(0, int(how.x)), NEAREST, 31)
	player.palette = top.colours(Colours.ICONS)
	how = Gen4PokedexMeasures.place(data.gen4_files(), species, Gen4PokedexMeasures.Who.MON, girl)
	var size: int = Gen4PokedexMeasures.SIDE * (roundi(how.y * NdsFixed.ONE) >> 4) >> 8
	var from := PackedInt32Array(range(size).map(func(dot: int) -> int: return dot * Gen4PokedexMeasures.SIDE / size))
	Gen4PokedexMeasures.shade(top.picture(species, LEFT + Vector2i(0, int(how.x)), Gen4PokedexArt.shown_as(data, state, species), 10), from, from, 15)


func _put_on_scales(species: int, form: int) -> void:
	var girl: int = int(state.gender != 0)
	var sides := Gen4PokedexMeasures.Who
	_scales = Gen4PokedexMeasures.new(data.gen4_files(), species, girl != 0)
	var icon: Gen4Sprite = top.surface.sprite(Gen4Pics.icon(data, species, form), 0, AXIS + _scales.end_of(sides.MON), NEAREST, 31)
	icon.palette = Gen4Palette.new()
	icon.palette.put(Gen4Pics.icon_colours(data))
	icon.row = Gen4Pics.icon_row(data, species, form)
	_riders = [icon, _icon(Icon.HEAD + girl), _icon(Icon.PLATE, 3), _icon(Icon.PLATE, 3)]
	_icon(Icon.FOOT, 1).position = FOOT
	_plank = top.whole(Member.BEAM, BEAM_SIZE).image(0)
	_beam = Gen4Picture.new()
	_beam.palette = top.colours(Colours.SCENE)
	_beam.z_index = Gen4Surface.depth(2, 40)
	top.surface.add_child(_beam)
	_stand()


func _icon(sequence: int, priority: int = NEAREST) -> Gen4Sprite:
	return top.sprite(Gen4PokedexArt.SIZE_ICONS, Colours.ICONS, sequence, AXIS, 31, priority)


func _stand() -> void:
	_beam.show_pixels(_tilted(_scales.angle), TILTED.position)
	for side: int in 2:
		_riders[side].position = AXIS + _scales.on(side)
		_riders[2 + side].position = AXIS + _scales.end_of(side) + Vector2i(0, PLATE)


func _tilted(angle: int) -> Image: ## The plank as a 3D quad: its corners fall on sixteenths of a dot, and each line spreads it over the dots it has.
	var out: Image = Image.create_empty(TILTED.size.x, TILTED.size.y, false, Image.FORMAT_R8)
	var along := Vector2(NdsFixed.cosine(angle), NdsFixed.sine(angle)) / NdsFixed.ONE
	var texels: Array[Vector2] = [Vector2.ZERO, Vector2(BEAM_SIZE.x, 0), Vector2(BEAM_SIZE), Vector2(0, BEAM_SIZE.y)]
	var corners: Array = texels.map(func(at: Vector2) -> Vector2:
		var from: Vector2 = at - BEAM_SIZE / 2.0
		return ((along * from.x + along.orthogonal() * -from.y + Vector2(BEAM - TILTED.position)) * 16.0).floor() / 16.0)
	for y: int in TILTED.size.y:
		var ends: Array[Vector3] = [] ## The dot, and what of the plank it shows.
		for side: int in 4:
			var from: Vector2 = corners[side]
			var to: Vector2 = corners[(side + 1) % 4]
			if (from.y <= y) != (to.y <= y):
				var part: float = (y - from.y) / (to.y - from.y)
				var texel: Vector2 = texels[side].lerp(texels[(side + 1) % 4], part)
				ends.append(Vector3(ceilf(lerpf(from.x, to.x, part)), texel.x, texel.y))
		ends.sort()
		for x: int in range(int(ends[0].x), int(ends[1].x)) if ends.size() == 2 else []:
			var at: Vector3 = ends[0].lerp(ends[1], (x - ends[0].x) / (ends[1].x - ends[0].x))
			out.set_pixel(x, y, _plank.get_pixel(mini(int(at.y), BEAM_SIZE.x - 1), mini(int(at.z), BEAM_SIZE.y - 1)))
	return out


# The touch screen.


func open_bottom() -> void:
	bottom.background(2, Member.SUB, Member.SUB_MAP)
	_buttons.clear()
	_frames = [0, 0]
	for index: int in 2:
		var shown: Gen4Sprite = bottom.sprite(Gen4PokedexArt.NEXT_BUTTONS, Colours.BUTTONS, 1, BUTTONS[index], 31)
		var text: String = Gen4PokedexText.say(data, Gen4PokedexText.Entry.HEIGHT_BUTTON + index)
		var words: Gen4Window = bottom.words(Colours.BUTTONS, FIRST_ROW, Vector2i(12, 2))
		words.position = BUTTONS[index] + Vector2i(-bottom.font().text_width(text) / 2, -8)
		words.write(bottom.font(), text)
		_buttons.append(Gen4PokedexButton.new(shown, Rect2i(BUTTONS[index] - TOUCHED / 2, TOUCHED), words, Vector2i(FIRST_ROW, 1)))
	_light(-1)


func step(pad: Gen4Pad) -> void:
	turned = false
	var chosen: int = -1
	var key: int = -1
	if tabs.body and tabs.by_keys == 2 and pad.hit(PokeButton.A):
		key = int(not _by_weight)
		chosen = key
	for index: int in 2:
		if _buttons[index].step(pad, index == key):
			chosen = index
			tabs.body = true
	if chosen >= 0 and chosen != int(_by_weight):
		page.sound(&"SEQ_SE_DP_DECIDE")
		_by_weight = chosen == 1
		turned = true
	_light(key)
	if tabs.body:
		tabs.point(BUTTONS[int(not _by_weight)], OUTLINE)
	if _scales != null and not _scales.settled():
		_scales.step()
		_stand()


func _light(key: int) -> void: ## The one chosen stays lit, and their backgrounds follow.
	var chosen: Gen4PokedexButton = _buttons[int(_by_weight)]
	if chosen.pen == Gen4PokedexButton.Pen.AWAY and key < 0:
		chosen.show_pen(Gen4PokedexButton.Pen.UP)
	for index: int in 2:
		if _buttons[index].sprite.frame != _frames[index]:
			_frames[index] = _buttons[index].sprite.frame
			colour_button(_frames[index], FIRST_ROW + index)
