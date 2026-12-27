class_name Gen4TradeRoomView
extends RefCounted ## What the trade room shows (`trade_room/application.c`, HeartGold's `overlay_65.s`): both parties on a grid, and a card about the Pokémon of either side on the other screen. Slots 6 to 11 are the other player's.

const ARCHIVE: StringName = &"tradelist"
const TEXTS: Dictionary[StringName, int] = {&"diamond": 316, &"platinum": 354, &"heartgold": 183}
const EARLIER_TEXTS: int = 2 ## Diamond has no word for a Pokémon that may not go.
enum Entry { CHOOSE = 15, SELECTED, SUMMARY, TRADE, CANCEL, COMMUNICATING, REALLY, CANCELED = 24, STOP, WAITING = 28, STUCK = 34, CAPSULE = 36, STAYS, REFUSED, LEVEL = 41, ITEM, QUIT = 50 }
enum Member { COLOURS, GRID_TILES, CARD_TILES, GRID, BACKDROP, CARDS, CARD_BACKDROP, GRID_SPRITES, CARD_SPRITES = 10 }
enum Layer { TALK, NAMES, GRID, BACKDROP }
enum Motion { HELD = 3, BETWEEN = 20, CAPSULE }
const PARTY: int = 6
const QUIT: int = 12
const SLOTS: Array[Vector2i] = [
	Vector2i(0, 32), Vector2i(64, 32), Vector2i(0, 72), Vector2i(64, 72), Vector2i(0, 112), Vector2i(64, 112),
	Vector2i(128, 32), Vector2i(192, 32), Vector2i(128, 72), Vector2i(192, 72), Vector2i(128, 112), Vector2i(192, 112), Vector2i(192, 160),
]
const CURSORS: Array = [[0, 1, 2], [17, 18, 19]] ## Whose, then on whose half or on the way out.
const TEXT_ROW: int = 8
const INK := Vector2i(11, 12)
const ICON_ROW: int = 10
const GLOW: int = 16 + 13
const ICON_AT := Vector2i(16, -6)
const ICON_MIDDLE := Vector2i(16, 16)
const HELD_AT := Vector2i(20, 22) ## From the icon, as the capsule's.
const CAPSULE_AT := Vector2i(28, 22)
const MEET_X: Array[int] = [48, 176]
const MEET_Y: Dictionary[StringName, int] = {&"heartgold": 32}
const MEET_Y_ELSEWHERE: int = 48
const MET_ROW: Dictionary[StringName, int] = {&"heartgold": 8}
const MET_ROW_ELSEWHERE: int = 10
const SLIDE: int = 20
const BETWEEN_AT := Vector2i(96, 66)
const PICTURE_AT: Array[Vector2i] = [Vector2i(63, 88), Vector2i(192, 88)]
const BALL_AT: Array[Vector2i] = [Vector2i(16, 8), Vector2i(144, 8)]
const GENDER_AT: Array[Vector2i] = [Vector2i(99, 8), Vector2i(227, 8)]
const BOUNCE: Array[int] = [0, 8, 12, 14, 16, 14, 12, 8, 0, 8, 12, 14, 16, 14, 12, 8, 0]
const FIRST_BALL: Dictionary[StringName, int] = {&"heartgold": 7}
const FIRST_BALL_ELSEWHERE: int = 5
const FEMALE: Dictionary[StringName, int] = {&"heartgold": 6}
const FEMALE_ELSEWHERE: int = 22
const BALL_COLOURS: Array[int] = [0x31, 0x33, 0x33, 0x31, 0x32, 0x32, 0x32, 0x32, 0x33, 0x33, 0x33, 0x33, 0x34, 0x34, 0x33, 0x31, 0x35, 0x36, 0x37, 0x38, 0x39, 0x3A, 0x3B, 0x3C]
const BALL_ROW: int = 11
const SPRITES: int = 2 ## Behind the names, before the grid.

var grid: Gen4Surface
var cards: Gen4Surface
var data: GameData
var family: StringName
var texts: PackedStringArray
var mons: Array[Dictionary] = [] ## Of [constant SLOTS]; empty where nobody is.
var _font: Gen4Font
var _cursors: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []
var _held: Array[Gen4Sprite] = []
var _capsules: Array[Gen4Sprite] = []
var _between: Gen4Sprite
var _names: Array[Gen4Window] = []
var _met: Array[Gen4Window] = []
var _balls: Array[Gen4Sprite] = []
var _genders: Array[Gen4Sprite] = []
var _pictures: Array[Gen4Sprite] = [null, null]
var _stand: Array[int] = [0, 0]
var _cards: Array = [[], []] ## Each side's name, level, label and item.
var _glow: int = 0
var _bounce: int = -1


func _init(game_data: GameData, both: Gen4Surface, details: Gen4Surface) -> void:
	data = game_data
	grid = both
	cards = details
	family = Gen4Layout.family(data.id)
	texts = data.gen4_text(TEXTS[family])
	_font = Gen4Font.of(data)
	_paint()
	_make_sprites()
	for slot: int in QUIT:
		_names.append(_window(grid, Layer.NAMES, Rect2i(SLOTS[slot] / 8 + Vector2i(0, 3), Vector2i(8, 2))))
	for side: int in 2:
		_met.append(_window(grid, Layer.NAMES, Rect2i(4 + 16 * side, MET_ROW.get(family, MET_ROW_ELSEWHERE), 8, 2)))
		_cards[side] = [Rect2i(4, 1, 9, 2), Rect2i(4, 3, 8, 2), Rect2i(2, 19, 7, 2), Rect2i(2, 21, 12, 2)].map(func(area: Rect2i) -> Gen4Window:
			return _window(cards, Layer.TALK, Rect2i(area.position + Vector2i(16 * side, 0), area.size)))


func text(entry: Entry) -> String:
	return texts[entry - (EARLIER_TEXTS if family == &"diamond" and entry >= Entry.LEVEL else 0)]


static func name_of(in_data: GameData, mon: Dictionary) -> String:
	return in_data.gen4_names(&"species_names")[Gen4PartyPanels.EGG_NAME] if bool(mon["egg"]) else String(mon["nickname"])


func _paint() -> void:
	var files: Gen4Files = data.gen4_files()
	for surface: Gen4Surface in [grid, cards]:
		surface.colours.load(files, ARCHIVE, Member.COLOURS, 0, TEXT_ROW + 1)
	for number: int in [Layer.GRID, Layer.BACKDROP]:
		grid.layer(number).load_tiles(files, ARCHIVE, Member.GRID_TILES)
		grid.layer(number).load_map(files, ARCHIVE, Member.GRID if number == Layer.GRID else Member.BACKDROP)
	for number: int in [1, 2]:
		cards.layer(number).load_tiles(files, ARCHIVE, Member.CARD_TILES)
		cards.layer(number).load_map(files, ARCHIVE, Member.CARDS if number == 1 else Member.CARD_BACKDROP)
	grid.sprite_colours.load(files, ARCHIVE, Member.COLOURS, 0, 9)
	cards.sprite_colours.load(files, ARCHIVE, Member.COLOURS, 0, 10)
	grid.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)


func _window(surface: Gen4Surface, number: int, area: Rect2i) -> Gen4Window:
	var out: Gen4Window = surface.window(number, area, TEXT_ROW)
	out.colours(INK.x, INK.y, 0)
	return out


func _make_sprites() -> void:
	var files: Gen4Files = data.gen4_files()
	var things: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.GRID_SPRITES, Member.GRID_SPRITES + 1, Member.GRID_SPRITES + 2)
	var marks: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.CARD_SPRITES, Member.CARD_SPRITES + 1, Member.CARD_SPRITES + 2)
	var balls: Gen4Cells = marks
	if family == &"heartgold":
		balls = Gen4Cells.open(files, ARCHIVE, Member.CARD_SPRITES, Member.CARD_SPRITES + 1, Member.CARD_SPRITES + 2).one_row()
	for whose: int in 2:
		_cursors.append(_sprite(grid, things, CURSORS[whose][0], SLOTS[whose], 100 + whose))
		_balls.append(_sprite(cards, balls, 0, BALL_AT[whose], 1))
		_genders.append(_sprite(cards, marks, 0, GENDER_AT[whose], 1))
	for slot: int in QUIT:
		var at: Vector2i = SLOTS[slot] + ICON_AT
		_icons.append(_sprite(grid, Gen4Pics.icon(data, 0), 0, at, 5))
		_held.append(_sprite(grid, things, Motion.HELD, at + HELD_AT, 3))
		_capsules.append(_sprite(grid, things, Motion.CAPSULE, at + CAPSULE_AT, 3))
	_between = _sprite(grid, things, Motion.BETWEEN, BETWEEN_AT, 1)


func _sprite(surface: Gen4Surface, cells: Gen4Cells, sequence: int, at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, sequence, at, SPRITES if surface == grid else 0, order)
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


func print_labels(own: String, other: String) -> void: ## `TradeRoom_PrintHeaderLabels`
	_window(grid, Layer.NAMES, Rect2i(2, 1, 10, 2)).write_centred(_font, own, 1)
	_window(grid, Layer.NAMES, Rect2i(20, 1, 10, 2)).write_centred(_font, other, 1)
	_window(grid, Layer.NAMES, Rect2i(26, 21, 5, 2)).write_centred(_font, text(Entry.QUIT), 1)


func show_parties(own: Array, other: Array) -> void:
	mons.clear()
	for slot: int in QUIT:
		var party: Array = own if slot < PARTY else other
		mons.append(party[slot % PARTY] if slot % PARTY < party.size() else {})
		if mons[slot].is_empty():
			continue
		var species: int = int(mons[slot]["species"])
		var form: int = int(mons[slot].get("form", 0))
		_icons[slot].change_cells(Gen4Pics.icon(data, species, form, bool(mons[slot]["egg"])))
		_icons[slot].row = ICON_ROW + Gen4Pics.icon_row(data, species, form, bool(mons[slot]["egg"]))
		_held[slot].play(Motion.HELD + int(Gen4Mail.is_mail(int(mons[slot]["item"]))))
	show_grid()


func show_grid() -> void: ## `TradeRoom_RestoreFullPartyGrid`
	for slot: int in QUIT:
		_place(slot, SLOTS[slot] + ICON_AT)
		_show_slot(slot, not mons[slot].is_empty())
	for window: Gen4Window in _met:
		window.fill(0)
	_between.visible = false
	for cursor: Gen4Sprite in _cursors:
		cursor.visible = true


func _show_slot(slot: int, shown: bool) -> void:
	_icons[slot].visible = shown
	_held[slot].visible = shown and int(mons[slot]["item"]) != 0
	_capsules[slot].visible = shown and int(mons[slot].get("capsule", 0)) != 0
	_names[slot].fill(0)
	if shown:
		_names[slot].write_centred(_font, name_of(data, mons[slot]))


func _place(slot: int, at: Vector2i) -> void:
	_icons[slot].position = at + ICON_MIDDLE
	_held[slot].position = at + HELD_AT
	_capsules[slot].position = at + CAPSULE_AT


func move_cursor(whose: int, slot: int) -> void:
	_cursors[whose].position = SLOTS[slot]
	_cursors[whose].play(CURSORS[whose][2 if slot == QUIT else slot / PARTY])


func part(chosen: Array[int]) -> void: ## `TradeRoom_PrepareMonSlideAnimation`: only the two of [param chosen] stay.
	for slot: int in QUIT:
		_show_slot(slot, slot in chosen)
		_names[slot].fill(0)
	for cursor: Gen4Sprite in _cursors:
		cursor.visible = false


func slide(chosen: Array[int], step_now: int) -> void:
	for side: int in 2:
		var from: Vector2i = SLOTS[chosen[side]] + ICON_AT
		_place(chosen[side], from + (Vector2i(MEET_X[side], MEET_Y.get(family, MEET_Y_ELSEWHERE)) - from) * mini(step_now, SLIDE) / SLIDE)


func meet(chosen: Array[int]) -> void:
	for side: int in 2:
		_met[side].write_centred(_font, name_of(data, mons[chosen[side]]), 1)
	show_card(1, mons[chosen[1]])
	_between.visible = true


func hide_card(side: int) -> void: ## `TradeRoom_HideMonDetailCard`
	_balls[side].visible = false
	_genders[side].visible = false
	if _pictures[side] != null:
		_pictures[side].visible = false
	for window: Gen4Window in _cards[side]:
		window.fill(0)


func show_card(side: int, mon: Dictionary) -> void: ## `TradeRoom_ShowMonDetailCard`
	hide_card(side)
	_show_picture(side, mon)
	_show_ball(side, Gen4Mon.ball_of(data, mon))
	var gender: int = Gen4Mon.gender(data, mon)
	var named: bool = int(mon["species"]) not in Gen4PartyPanels.NIDORAN or Gen4Mon.has_nickname(data, mon)
	_genders[side].visible = named and not bool(mon["egg"]) and gender in [Gen4Mon.GENDER_MALE, Gen4Mon.GENDER_FEMALE]
	_genders[side].play(FEMALE.get(family, FEMALE_ELSEWHERE) + int(gender == Gen4Mon.GENDER_MALE))
	var windows: Array = _cards[side]
	(windows[0] as Gen4Window).write(_font, name_of(data, mon), 6, 1)
	if not bool(mon["egg"]):
		(windows[1] as Gen4Window).write(_font, text(Entry.LEVEL), 6)
		(windows[1] as Gen4Window).write(_font, str(int(mon["level"])).lpad(3), 30)
	(windows[2] as Gen4Window).write(_font, text(Entry.ITEM), 3)
	(windows[3] as Gen4Window).write(_font, Gen4Records.item_text(data, int(mon["item"])), 3)


func _show_picture(side: int, mon: Dictionary) -> void:
	if _pictures[side] != null:
		cards.remove_child(_pictures[side])
		_pictures[side].free()
	var shown: Array = Gen4SummaryRules.picture(data, mon)
	_stand[side] = PICTURE_AT[side].y + Gen4Pics.height(data, mon)
	_pictures[side] = cards.sprite(shown[0], 0, Vector2i(PICTURE_AT[side].x, _stand[side]), 0, 2)
	_pictures[side].palette = Gen4Palette.new(Gen4Palette.ROW)
	_pictures[side].palette.put(shown[1])
	_pictures[side].flip_x = side == 0 and not bool(Gen4Mon.record(data, int(mon["species"]), int(mon.get("form", 0))).get("no_flip", false))
	_bounce = -1


func _show_ball(side: int, ball: int) -> void:
	_balls[side].visible = true
	_balls[side].play(FIRST_BALL.get(family, FIRST_BALL_ELSEWHERE) + ball)
	if family == &"heartgold":
		_balls[side].row = BALL_ROW + side
		cards.sprite_colours.load(data.gen4_files(), Gen4HeartGoldSummaryMarks.OWN, BALL_COLOURS[clampi(ball, 1, BALL_COLOURS.size()) - 1], BALL_ROW + side, 1)


func bounce() -> void: ## The player's own, under the pen.
	_bounce = 0


func step() -> void:
	_glow = 0 if _glow + 20 > 360 else _glow + 20
	grid.sprite_colours.set_colour(GLOW, Gen4Palette.colour_of(29 | (15 + int(sin(deg_to_rad(_glow)) * 10.0)) << 5))
	grid.layer(Layer.BACKDROP).scroll.x += 2
	cards.layer(2).scroll.x += 2
	if _bounce >= 0 and _bounce < BOUNCE.size() and _pictures[0] != null:
		_pictures[0].position.y = _stand[0] - BOUNCE[_bounce]
		_bounce += 1
	grid.step_sprites()
	cards.step_sprites()
