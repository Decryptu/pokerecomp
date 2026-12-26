class_name Gen4SignaturePage
extends Gen4Page

## Where the Trainer Card is signed with the pen (`signature.c`, `overlay_trainer_card_signature.s`).

signal stepped

enum Entry { SIGN = 9, IS_THIS_OK, AGAIN, DONE }

const ARCHIVE: StringName = &"mysign"
const BANKS: Dictionary = {&"diamond": 374, &"platinum": 425, &"heartgold": 252}
const SCORED: int = 4 ## `TRAINER_SCORE_EVENT_SIGNED_TRAINER_CARD`
const RECORDS: Dictionary = {&"platinum": 114, &"heartgold": 115} ## `RECORD_TIMES_SIGNED_TRAINER_CARD`
const PAPER_LAYER: int = 1
const TABLE_LAYER: int = 2
const TEXT_ROW: int = 13
const TITLE := Rect2i(2, 2, 28, 2)
const PAPER := Rect2i(4, 9, 24, 8)
const BLANK: int = 2 ## Colours of the paper.
const INK: int = 1
const NIB := Rect2i(1, 1, 2, 2)
const BUTTON_AT := Vector2i(224, 175)
const BUTTONS: Dictionary = {&"heartgold": Rect2i(203, 166, 53, 26)}
const BUTTON_ELSEWHERE := Rect2i(192, 150, 64, 40)
const LABEL := Vector2i(8, 2) ## Tiles, which take the place of the button's first ones.
const LABEL_COLOURS := Vector3i(14, 7, 2)
const ANSWERS := Vector4i(25, 6, 180, 8)
const FADE_STEPS: int = 16
const PRESSED_SOUND: StringName = &"SEQ_SE_DP_DECIDE"
const PEN_SOUND: StringName = &"SEQ_SE_DP_KYU01"
const STROKE := Vector2i(3, 40) ## How far the pen goes in a step to be heard.

var state: Gen4State
var _family: StringName
var _texts: PackedStringArray
var _pad: Gen4Pad
var _begun: bool = false
var _paper: Gen4Window
var _button: Gen4Sprite
var _nib := Gen4Pad.NO_TOUCH ## Where the line has come to.
var _heard_at := Vector2i.ZERO
var _way := Vector2i.ZERO


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	_family = Gen4Layout.family(data.id)
	_texts = data.gen4_text(BANKS[_family])
	_open_screens()


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()
	bottom.step_sprites()


func _run() -> void:
	fade(DARK, 0, FADE_STEPS)
	while fading():
		await stepped
	while true:
		await _sign()
		if await _ask(Entry.IS_THIS_OK):
			break
		_button.play(0)
		if await _ask(Entry.AGAIN):
			_paper.fill(BLANK)
		_button.visible = true
		await stepped
	_keep()
	leave({}, DARK, FADE_STEPS)


# --- The pen ---------------------------------------------------------------------------------------------------

func _sign() -> void: ## Until DONE is pressed; A does for whoever has no pen.
	_nib = Gen4Pad.NO_TOUCH
	while not (_pad.touched_in(BUTTONS.get(_family, BUTTON_ELSEWHERE)) or _pad.hit(PokeButton.A)):
		if _pad.touch != Gen4Pad.NO_TOUCH:
			_draw_to(_pad.touch)
		_nib = _pad.touch
		await stepped
	_button.play(1)
	sound(PRESSED_SOUND)


func _draw_to(at: Vector2i) -> void:
	if Rect2i(PAPER.position * Nds2d.TILE, PAPER.size * Nds2d.TILE).has_point(at):
		_scratch(at)
	if _nib == Gen4Pad.NO_TOUCH:
		return
	for spot: Vector2i in line(_nib, at):
		_paper.fill_rect(Rect2i(spot - PAPER.position * Nds2d.TILE + NIB.position, NIB.size), INK)


static func line(from: Vector2i, to: Vector2i) -> Array[Vector2i]: ## `SignatureApp_DrawLine`, which goes right or down whichever way the pen went.
	var far: Vector2i = (to - from).abs()
	var along: int = Vector2i.AXIS_X if far.x > far.y else Vector2i.AXIS_Y
	var across: int = 1 - along
	var at: Vector2i = from if from[along] <= to[along] else to
	var end: Vector2i = from + to - at
	var aside: int = 1 if at[across] < end[across] else -1
	var left: int = far[along] >> 1
	var out: Array[Vector2i] = [at]
	while at[along] < end[along]:
		at[along] += 1
		left -= far[across]
		if left < 0:
			left += far[along]
			at[across] += aside
		out.append(at)
	return out


func _scratch(at: Vector2i) -> void: ## `SignatureApp_HandleDrawingSoundEffects`: as a stroke begins or turns back.
	var moved: Vector2i = at - _heard_at
	var far: Vector2i = moved.abs()
	_heard_at = at
	if maxi(far.x, far.y) < STROKE.x or maxi(far.x, far.y) > STROKE.y:
		return
	var way := Vector2i(1 if moved.x >= 0 else -1, 1 if moved.y >= 0 else -1)
	if (_way == Vector2i.ZERO or _way.x != way.x or _way.y != way.y) and not playing(&"effect"):
		sound(PEN_SOUND)
	_way = way


# --- What is kept ----------------------------------------------------------------------------------------------

func _keep() -> void:
	var case: Dictionary = state.extra.get_or_add("trainer_case", {})
	case["signature"] = Marshalls.raw_to_base64(packed(_paper.pixels))
	Gen4FieldRecords.score(state, _family, SCORED)
	if RECORDS.has(_family):
		Gen4FieldRecords.add(state, RECORDS[_family])


static func packed(picture: Image) -> PackedByteArray: ## `SignatureApp_ConvertSignature4BppTo1Bpp`: a bit a pixel, tile by tile, the leftmost lowest.
	var out := PackedByteArray()
	var pixels: PackedByteArray = picture.get_data()
	var stride: int = picture.get_width()
	for tile: int in stride * picture.get_height() / Nds2d.TILE_PIXELS:
		var corner: int = tile % (stride / Nds2d.TILE) * Nds2d.TILE + tile / (stride / Nds2d.TILE) * Nds2d.TILE * stride
		for y: int in Nds2d.TILE:
			var row: int = 0
			for x: int in Nds2d.TILE:
				row |= int(pixels[corner + y * stride + x] == INK) << x
			out.append(row)
	return out


# --- What is seen ----------------------------------------------------------------------------------------------

func _open_screens() -> void:
	for surface: Gen4Surface in [top, bottom]:
		var upper: int = int(surface == top)
		var table: Gen4Layer = surface.layer(PAPER_LAYER if surface == top else TABLE_LAYER)
		surface.colours.load(files, ARCHIVE, 2 * upper)
		surface.colours.put(Gen4Font.battle_colours(data), TEXT_ROW * Gen4Palette.ROW)
		table.load_tiles(files, ARCHIVE, 3 + upper)
		table.load_map(files, ARCHIVE, 5 + upper)
	_paper = bottom.window(PAPER_LAYER, PAPER, 1)
	_paper.fill(BLANK)
	var title: Gen4Window = bottom.window(PAPER_LAYER, TITLE, TEXT_ROW)
	title.colours(1, 2, 0)
	title.fill(0)
	title.write_centred(Gen4Font.of(data, Gen4Font.MESSAGE), _texts[Entry.SIGN])
	bottom.sprite_colours.load(files, ARCHIVE, 1)
	_button = bottom.sprite(_labelled(), 0, BUTTON_AT, 2)
	_button.speed = Gen4Sprite.SPEED


func _labelled() -> Gen4Cells: ## The button with DONE written over its first tiles, half after half.
	var label := Gen4Window.new(LABEL)
	label.colours(LABEL_COLOURS.x, LABEL_COLOURS.y, LABEL_COLOURS.z)
	label.write_centred(Gen4Font.of(data, Gen4Font.SUBSCREEN), _texts[Entry.DONE], 1)
	var out: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 7, 8, 9).one_row()
	var half: int = LABEL.x / 2
	for tile: int in LABEL.x * LABEL.y:
		var from := Vector2i(tile / (half * LABEL.y) * half + tile % half, tile / half % LABEL.y) * Nds2d.TILE
		for index: int in Nds2d.TILE_PIXELS:
			out.pixels[tile * Nds2d.TILE_PIXELS + index] = label.pixels.get_pixelv(from + Vector2i(index % Nds2d.TILE, index / Nds2d.TILE)).r8
	label.free()
	return out


func _ask(entry: Entry) -> bool:
	var question := Gen4SignatureQuestion.new(bottom, data, state.options, _texts[entry], TEXT_ROW, ANSWERS)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = question.step(_pad)
		_button.visible = not (question.asking and _family == &"heartgold")
		if question.heard != &"":
			sound(question.heard)
	return answer == 1
