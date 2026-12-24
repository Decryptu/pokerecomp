class_name Gen3DomeCardScreen
extends Gen3MenuScreen # `Task_ShowTourneyInfoCard`: a trainer or a match of the tourney, from which the pad slides to the others; finished with the `place` on the tree it stopped at.

const TRAINERS: int = 16
const LAST_MATCH: Array[int] = [23, 27, 29, 30] # On the tree, by round.
const FIRST_MATCH: Array[int] = [0, 8, 12, 14]
const PANEL := Vector2i(256, 160) # From one card to the next.
const SPEED: int = 4
const TRAINER_AT := Vector2i(16, 32)
const ICONS: Array[Vector2i] = [Vector2i(88, 22), Vector2i(120, 46), Vector2i(88, 62)]
const NAMES: Array[Vector2i] = [Vector2i(128, 40), Vector2i(159, 60), Vector2i(128, 80)]
const NAME := Rect2i(16, 16, 208, 0)
const NOTES := Vector2i(16, 100)
const RIVALS: Array[Vector2i] = [Vector2i(16, 56), Vector2i(160, 56)]
const RIVAL_NAMES: Array[Rect2i] = [Rect2i(16, 42, 64, 0), Rect2i(160, 42, 64, 0)]
const RIVAL_ICONS: Array[int] = [80, 128] # Three to a side, one under the other.
const RIVAL_ICONS_TOP: int = 40
const RIVAL_ICON_ROW: int = 24
const MATCH := Rect2i(40, 18, 160, 0)
const OUTCOME := Vector2i(16, 128)
const ROW: int = 16
const SPACING: int = 2
const INK: int = 14
const SHADOW: int = 13
const BEATEN: int = 3 # The palette of whoever lost.
const ICON_FRAMES: int = 6
const MATCH_BANK: int = 5 # Of the palettes, what a page of matches has its own.
const SIDE_ARROW: int = 16
const LONG_ARROW: int = 18
const ARROW_BANK: int = 2
const ARROWS: Array[Vector2i] = [Vector2i(112, 0), Vector2i(112, 152), Vector2i(2, 72), Vector2i(230, 72)] # Up, down, left and right.

var trainers: Array
var place: int # On the tree: sixteen trainers, then the matches.
var by_match: bool # Whether the page was opened on a match.
var spot: int # 0 is the trainer and then come their matches; on a page of matches, 1 is the match between its two trainers.
var _at: int
var _alone: bool
var _shown: Array = [] # `[whether a match, its number or a trainer's rank]`.
var _leaving: Array = []
var _way := Vector2i.ZERO # Where the card now coming came from.
var _slid: int = 0
var _arrows: Array[bool] = [false, false, false, false] # Which of [constant ARROWS] are lit.
var _art: Gen3Assets
var _colors: PackedInt32Array
var _inks: PackedInt32Array
var _made: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	vocabulary = &"dome"
	trainers = options["bracket"]["trainers"]
	_at = int(options["bracket"]["battle"])
	_alone = options.has("rank")
	place = Gen3FrontierDome.ORDER.find(int(options["rank"])) if _alone else int(options["place"])
	by_match = place >= TRAINERS
	spot = int(by_match)
	_art = data.gen3_assets(&"dome")
	_inks = Gen3Canvas.colors(_art.bytes("text_palette"))
	var palette: PackedByteArray = _art.bytes("palette").duplicate()
	if by_match:
		palette = palette.slice(0, MATCH_BANK * 32) + _art.bytes("match_palette") + palette.slice((MATCH_BANK + 1) * 32)
	_colors = Gen3Canvas.colors(palette)
	_shown = _card()
	fade_in(_look)
	_light_arrows(true)


func _rank() -> int:
	return Gen3FrontierDome.ORDER[place]


func _card() -> Array:
	if by_match:
		return [true, place - TRAINERS] if spot == 1 else [false, rivals(place - TRAINERS)[spot / 2]]
	return [false, _rank()] if spot == 0 else [true, FIRST_MATCH[spot - 1] + (place >> spot)]


static func round_of(number: int) -> int:
	return FIRST_MATCH.filter(func(first: int) -> bool: return first <= number).size() - 1


func _field(number: int) -> Array: # Everybody a match could have been between.
	var at: int = round_of(number)
	return Gen3FrontierDome.block(Gen3FrontierDome.ORDER[(number - FIRST_MATCH[at]) * (2 << at)], at)


func rivals(number: int) -> Array: # `BufferDomeWinString`: those still in first, then those who came as far as this match.
	var at: int = round_of(number)
	var field: Array = _field(number)
	return field.filter(func(rank: int) -> bool: return not trainers[rank]["out"]) + field.filter(func(rank: int) -> bool: return trainers[rank]["out"] and int(trainers[rank]["at"]) >= at)


func outcome(number: int) -> String:
	var at: int = round_of(number)
	var loser: Array = rivals(number).filter(func(rank: int) -> bool: return trainers[rank]["out"] and int(trainers[rank]["at"]) == at)
	if loser.is_empty():
		return words("win_0")
	var winner: int = rivals(number).filter(func(rank: int) -> bool: return rank != loser[0])[0]
	var beaten: Dictionary = trainers[loser[0]]
	var how: int = 2 if beaten["forfeited"] else 4 if int(beaten["move"]) == 0 else 0
	return words("win_%d" % (how + (2 if at == FIRST_MATCH.size() - 1 else 1)), {1: trainers[winner]["name"], 2: String(data.move(int(beaten["move"])).get("name", ""))})


func _further() -> bool: # Whether the trainer has another match to show.
	return spot - 1 < (int(trainers[_rank()]["at"]) if trainers[_rank()]["out"] else _at)


func _allowed() -> Array[bool]: # Where the pad leads, in the order of the arrows.
	if _alone:
		return [false, false, false, false]
	var level: bool = spot == int(by_match)
	return [level, level, spot != 0, spot < 2 if by_match else _further()]


func _light_arrows(still: bool) -> void: # One goes out only once the card has stopped.
	var allowed: Array[bool] = _allowed()
	for way: int in allowed.size():
		_arrows[way] = allowed[way] or _arrows[way] and not still


func _look() -> void: # `Task_GetInfoCardInput`.
	_light_arrows(true)
	if PokeButton.A in pressed or PokeButton.B in pressed:
		leave({"place": _landing()})
		return
	var allowed: Array[bool] = _allowed()
	for way: int in Gen3DomeTreeScreen.MOVES.size():
		if Gen3DomeTreeScreen.MOVES[way] in pressed and allowed[way]:
			_turn(way)
			return


func _turn(way: int) -> void:
	sound("select")
	var step: int = -1 if way % 2 == 0 else 1
	if way >= 2:
		spot += step
	elif by_match:
		place = wrapi(place + step, TRAINERS, LAST_MATCH[_at] + 1)
	else:
		place = wrapi(place + step, 0, TRAINERS)
	_leaving = _shown
	_shown = _card()
	_way = Vector2i(0, step) if way < 2 else Vector2i(step, 0)
	_slid = 0
	task(_slide)


func _slide() -> void:
	_light_arrows(false)
	_slid += SPEED
	if _slid > PANEL[_way.abs().max_axis_index()]:
		_leaving = []
		task(_look)


func _landing() -> int:
	return TRAINERS + int(_shown[1]) if _shown[0] else Gen3FrontierDome.ORDER.find(int(_shown[1]))


func draw(canvas: Gen3Canvas) -> void:
	canvas.fill(Rect2i(Vector2i.ZERO, Gen3Canvas.SIZE), Gen3Canvas.colors(_art.bytes("palette").slice(0, 2), true)[0])
	canvas.draw_wrapped(_background(), Vector2i(clock >> 1, -(clock >> 1)))
	if _leaving.is_empty():
		_draw_card(canvas, _shown, Vector2i.ZERO)
	else:
		var from: Vector2i = _way * PANEL
		var gone: Vector2i = _way * mini(_slid, PANEL[_way.abs().max_axis_index()])
		_draw_card(canvas, _leaving, -gone)
		_draw_card(canvas, _shown, from - gone)
	_draw_arrows(canvas)


func _draw_card(canvas: Gen3Canvas, card: Array, at: Vector2i) -> void:
	if not _made.has(card):
		_made[card] = _paint_match(card[1]) if card[0] else _paint_trainer(trainers[card[1]])
	canvas.draw(_made[card], at)
	var frame: int = clock / ICON_FRAMES % 2
	if not card[0]:
		for mon: int in ICONS.size():
			canvas.draw(Gen3Pictures.icon(data, {"species": trainers[card[1]]["species"][mon]}, frame), at + ICONS[mon])
		return
	var pair: Array = rivals(card[1])
	for side: int in pair.size():
		var trainer: Dictionary = trainers[pair[side]]
		for mon: int in ICONS.size():
			var row: Dictionary = {"species": trainer["species"][mon]}
			canvas.draw(_dim_icon(row) if _lost(trainer, card[1]) else Gen3Pictures.icon(data, row, frame), at + Vector2i(RIVAL_ICONS[side], RIVAL_ICONS_TOP + RIVAL_ICON_ROW * mon))


static func _lost(trainer: Dictionary, number: int) -> bool:
	return trainer["out"] and int(trainer["at"]) <= round_of(number)


func _dim() -> PackedInt32Array:
	return Gen3Canvas.colors(_art.bytes("button_palette").slice(BEATEN * 32, BEATEN * 32 + 32))


func _dim_icon(row: Dictionary) -> Image:
	if not _made.has(row):
		_made[row] = Gen3Pictures.icon_in(data, row, _dim())
	return _made[row]


func _background() -> Image:
	if not _made.has("back"):
		_made["back"] = Gen3Canvas.tilemap(_art.bytes("card_tiles"), _art.bytes("card_back_map"), _colors, Vector2i(32, 32))
	return _made["back"]


func _panel(matched: bool) -> Image: # The map is made of four screens; a trainer's card lies under a match's.
	var map: PackedByteArray = _art.bytes("card_map")
	var out: Image = Gen3Canvas.tilemap(_art.bytes("card_tiles"), map, _colors, Vector2i(32, 20), {"from": Vector2i(0, 0 if matched else 20)})
	if not matched: # Its last rows are on the next screen down.
		out.blit_rect(Gen3Canvas.tilemap(_art.bytes("card_tiles"), map.slice(0x1000, 0x1800), _colors, Vector2i(32, 8)), Rect2i(0, 0, 256, 64), Vector2i(0, 96))
	return out


func _centered(out: Image, text: String, area: Rect2i) -> void:
	font.draw(out, area.position + Vector2i(maxi(area.size.x - font.width(text, Gen3Font.SHORT, SPACING), 0) / 2, 0), text, [_inks[INK], _inks[SHADOW]], Gen3Font.SHORT, {"spacing": SPACING})


func _paint_trainer(trainer: Dictionary) -> Image:
	var out: Image = _panel(false)
	var ink: PackedInt32Array = [_inks[INK], _inks[SHADOW]]
	out.blend_rect(Gen3Pictures.trainer(data, _picture(trainer)), Rect2i(0, 0, 64, 64), TRAINER_AT)
	_centered(out, "%s %s" % [trainer["class_name"], trainer["name"]], NAME)
	for mon: int in NAMES.size():
		font.draw(out, NAMES[mon], String(data.species(int(trainer["species"][mon])).get("name", "")), ink, Gen3Font.SHORT)
	var notes: Array[String] = [words("potential_%d" % trainer["potential"]), words("style_%d" % trainer["style"]), words("stats_%d" % trainer["stats"])]
	for note: int in notes.size():
		font.draw(out, NOTES + Vector2i(0, ROW * note), notes[note], ink)
	return out


func _picture(trainer: Dictionary) -> int:
	return int(Gen3TrainerCardScreen.PICTURES[engine]) + clampi(events.gender, 0, 1) if trainer["player"] else int(trainer["picture"])


func _paint_match(number: int) -> Image:
	var out: Image = _panel(true)
	var pair: Array = rivals(number)
	for side: int in pair.size():
		var trainer: Dictionary = trainers[pair[side]]
		var picture: Image = Gen3Pictures.image(Gen3Pictures.trainer_pixels(data, _picture(trainer)), _dim()) if _lost(trainer, number) else Gen3Pictures.trainer(data, _picture(trainer))
		out.blend_rect(picture, Rect2i(0, 0, 64, 64), RIVALS[side])
		_centered(out, trainer["name"], RIVAL_NAMES[side])
	_centered(out, words("match_%d" % number), MATCH)
	font.draw(out, OUTCOME, outcome(number), [_inks[INK], _inks[SHADOW]])
	return out


func _draw_arrows(canvas: Gen3Canvas) -> void:
	if not _made.has("arrows"):
		_made["arrows"] = _paint_arrows()
	for way: int in ARROWS.size():
		if _arrows[way]:
			canvas.draw(_made["arrows"][way], ARROWS[way])


func _paint_arrows() -> Array[Image]:
	var colors: PackedInt32Array = Gen3Canvas.colors(_art.bytes("button_palette"))
	var up: Image = Gen3Canvas.tiles(_art.bytes("buttons"), colors, 2, LONG_ARROW, 2, ARROW_BANK)
	var right: Image = Gen3Canvas.tiles(_art.bytes("buttons"), colors, 1, SIDE_ARROW, 2, ARROW_BANK)
	var down: Image = up.duplicate()
	down.flip_y()
	return [up, down, Gen3Canvas.flipped(right), right]
