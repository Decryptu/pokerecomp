class_name Gen4AthleticsTeamPage
extends Gen4Page

## Choosing three Pokémon for a course of the Pokéathlon, out of the party and the boxes, with the pen or the
## buttons (`unk_020932E0.c`). Answers `{mons}`, a box and a place in it for each with [constant PARTY] for the
## party's, or `{}`.

const GRAPHICS: StringName = &"a/1/5/1"
const SPRITES: Array[int] = [8, 7, 6, 5] ## Characters, cells, sequences and colours.
const TEXTS: int = 298
enum Says { CANCEL, PARTY, ALL_OK, ONE_OK, TAKE_BACK }
enum Look { LEFT = 0, RIGHT = 2, CANCEL = 4, DOT = 6, HAND = 45, HOLDING = 46, FREED = 50 }
const PARTY: int = 18 ## The page after the boxes.
const PICKED: int = 3
const COLUMNS: int = 6
const PLACES: int = 30
const PLACE_AT := Vector2i(20, 40)
const STEP: int = 24
const SLOT_X: int = 212
const SLOT_STEP: int = 40
const LIFTED: int = 4 ## Pixels.
const BOX_AREA := Rect2i(0, 28, 160, 128) ## Dropped here, one from a slot goes back.
const NAME_AT := Vector2i(80, 16)
const NAME_WIDTH: int = 96
const CANCEL_AT := Vector2i(224, 176)
const CANCEL_SIZE := Vector2i(50, 32)
const ARROWS: Array[Vector2i] = [Vector2i(16, 16), Vector2i(144, 16)]
const ARROW_SIZE := Vector2i(32, 32)
const GRID_TILES := Rect2i(0, 0, 20, 20)
const ASK_AT := Vector2i(25, 15)
const DIMMED: int = 9 ## Sixteenths of its colours the page keeps as it asks.
const FAINT: float = 0.4 ## What is chosen already, `G2_SetBlendAlpha` with 6 and 10.
const MOVED: StringName = &"SEQ_SE_DP_SELECT"
enum Heard { LIFT = 0x5EB, DROP = 0x5EA, CHOOSE = 0x5DD }
enum Region { GRID, CANCEL, SLOTS, HOLDING, NAME, PARTY }
enum Doing { PICKING, ASKING_ALL, ASKING_BACK, LEAVING }

var state: Gen4State
var picked: Array[Vector2i] = [NOBODY, NOBODY, NOBODY] ## By slot, a page and a place in it.
var _card: Gen4AthleticsTeamCard
var _texts: PackedStringArray
var _shown: int = PARTY ## Page.
var _region: Region = Region.GRID
var _at: int = 0
var _doing: Doing = Doing.PICKING
var _last: int = 0 ## The slot filled last.
var _held: Vector2i = NOBODY ## What is in the hand,
var _from: int = -1 ## and out of which slot, if any.
var _by_pen: bool = false
var _pen := Vector2i.ZERO
var _told: Vector2i = NOBODY
var _icons: Array[Gen4Sprite] = []
var _dots: Array[Gen4Sprite] = []
var _in_slots: Array[Gen4Sprite] = []
var _carried: Gen4Sprite
var _hand: Gen4Sprite
var _freed: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _cancel: Gen4Sprite
var _name: Gen4Window
var _question: Gen4Window
var _prompt: Gen4YesNoPrompt
var _maps: Array[Dictionary] = []

const NOBODY := Vector2i(-1, -1)


func _init(game_state: Gen4State, game_data: GameData, course: int, advanced: bool) -> void:
	super(game_data)
	state = game_state
	_texts = data.gen4_text(TEXTS)
	_card = Gen4AthleticsTeamCard.new(self, Gen4Athletics.new(state), course, advanced)
	bottom.colours.load(files, GRAPHICS, 0, 0, 6)
	for row: Array in [[2, 3, 1], [3, 2, 4]]:
		bottom.set_priority(row[0], row[1])
		bottom.layer(row[0]).load_tiles(files, GRAPHICS, 2)
		bottom.layer(row[0]).load_map(files, GRAPHICS, row[2])
		bottom.layer(row[0]).repaint(Rect2i(0, 0, 32, 24), 1)
	bottom.layer(3).visible = false
	for member: int in [1, 3]:
		_maps.append(Nds2d.screen(files.unpacked(GRAPHICS, member)))
	_name = text_window(bottom, 1, Rect2i(4, 1, 13, 2))
	_name.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	var cancel: Gen4Window = text_window(bottom, 1, Rect2i(25, 21, 6, 2))
	cancel.colours(Gen4Font.PAPER, Gen4Font.INK, 0)
	cancel.write_centred(Gen4Font.of(data, Gen4Font.BUTTONS), _texts[Says.CANCEL])
	_add_sprites()
	_show_page()
	_move_hand()
	fade(DARK, 0)


func _add_sprites() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, GRAPHICS, SPRITES[0], SPRITES[1], SPRITES[2])
	bottom.sprite_colours.load(files, GRAPHICS, SPRITES[3])
	for index: int in PLACES:
		_icons.append(_icon(_place(index), 6))
	for slot: int in PICKED:
		_in_slots.append(_icon(_slot(slot), 6))
		_dots.append(bottom.sprite(cells, Look.DOT, Vector2i.ZERO, 1, 4))
	_carried = _icon(Vector2i.ZERO, 3)
	_cancel = bottom.sprite(cells, Look.CANCEL, CANCEL_AT, 3, 10)
	for side: int in 2:
		_arrows.append(bottom.sprite(cells, Look.RIGHT if side == 1 else Look.LEFT, ARROWS[side], 1, 10))
	_freed = bottom.sprite(cells, Look.FREED, Vector2i.ZERO, 1, 10)
	_freed.visible = false
	_hand = bottom.sprite(cells, Look.HAND, PLACE_AT, 1, 1)
	for sprite: Gen4Sprite in _dots + _arrows + [_cancel, _freed, _hand]:
		sprite.speed = Gen4Sprite.SPEED


func _icon(at: Vector2i, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(Gen4Pics.icon(data, 0), 0, at, 1, order)
	out.palette = Gen4Palette.new()
	out.palette.put(Gen4Pics.icon_colours(data))
	out.visible = false
	return out


static func _place(index: int) -> Vector2i:
	return PLACE_AT + Vector2i(index % COLUMNS, index / COLUMNS) * STEP


static func _slot(number: int) -> Vector2i:
	return Vector2i(SLOT_X, (number + 1) * SLOT_STEP)


func mon_at(where: Vector2i) -> Dictionary:
	return find(state, where)


static func find(in_state: Gen4State, where: Vector2i) -> Dictionary: ## `{}` where nobody is.
	var list: Array = in_state.party if where.x == PARTY else in_state.boxes[where.x] if where.x >= 0 and where.x < in_state.boxes.size() else []
	return list[where.y] if where.y >= 0 and where.y < list.size() else {}


# --- What is shown -----------------------------------------------------------------------------------------------------

func _show_page() -> void:
	_name.fill(0)
	var font: Gen4Font = Gen4Font.of(data)
	var words: String = _texts[Says.PARTY] if _shown == PARTY else Gen4Storage.new(data, state).name_of(_shown)
	_name.write(font, words, (NAME_WIDTH - font.text_width(words)) / 2)
	var map: Dictionary = _maps[int(_shown == PARTY)]
	bottom.layer(2).copy_map(map["entries"], int(map["width"]), GRID_TILES, Vector2i.ZERO)
	bottom.layer(2).repaint(GRID_TILES, 1)
	for index: int in PLACES:
		_dress(_icons[index], mon_at(Vector2i(_shown, index)))
	_show_picked()


func _dress(sprite: Gen4Sprite, mon: Dictionary) -> void:
	sprite.visible = not mon.is_empty()
	if sprite.visible:
		var egg: bool = bool(mon.get("egg", false))
		sprite.change_cells(Gen4Pics.icon(data, int(mon["species"]), int(mon["form"]), egg))
		sprite.row = Gen4Pics.icon_row(data, int(mon["species"]), int(mon["form"]), egg)


func _show_picked() -> void:
	for index: int in PLACES:
		var where := Vector2i(_shown, index)
		_icons[index].modulate.a = FAINT if picked.has(where) or _held == where or bool(mon_at(where).get("egg", false)) else 1.0
	for slot: int in PICKED:
		_dress(_in_slots[slot], mon_at(picked[slot]) if slot != _from else {})
		_dots[slot].visible = picked[slot].x == _shown
		_dots[slot].position = _place(picked[slot].y) - Vector2i(8, 4)
	_dress(_carried, mon_at(_held))


func _move_hand() -> void: ## Where the buttons point, and who is told about.
	match _region:
		Region.GRID, Region.PARTY: _hand.position = _place(_at)
		Region.CANCEL: _hand.position = CANCEL_AT
		Region.NAME: _hand.position = NAME_AT
		_: _hand.position = _slot(_at)
	if _held != NOBODY:
		_carried.position = _hand.position - Vector2(0, LIFTED)
	_tell()


func _tell() -> void:
	var of: Vector2i = _held
	if of == NOBODY and _region in [Region.GRID, Region.PARTY] and _can_lift(Vector2i(_shown, _at)):
		of = Vector2i(_shown, _at)
	elif of == NOBODY and _region == Region.SLOTS:
		of = picked[_at]
	if of != _told:
		_told = of
		_card.show(mon_at(of), of.x == PARTY)


func _can_lift(where: Vector2i) -> bool: ## `sub_020947C0`
	return not mon_at(where).is_empty() and not bool(mon_at(where).get("egg", false)) and not picked.has(where) and picked.has(NOBODY)


# --- Its course ----------------------------------------------------------------------------------------------------------

func step(pad: Gen4Pad) -> void:
	match _doing:
		Doing.PICKING:
			_pick(pad)
			if _doing == Doing.PICKING and not picked.has(NOBODY) and _held == NOBODY:
				_ask(Says.ALL_OK, Doing.ASKING_ALL)
		Doing.LEAVING:
			if _cancel.finished() and not fading():
				leave()
		_:
			_hear_answer(pad)
	bottom.step_sprites()
	top.step_sprites()


func _pick(pad: Gen4Pad) -> void:
	if _by_pen:
		_drag(pad)
	elif pad.touched and _held == NOBODY:
		_touch(pad)
	elif pad.touch == Gen4Pad.NO_TOUCH:
		_press(pad)


func _press(pad: Gen4Pad) -> void: ## `sub_02093630`
	var way := Vector2i(int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT)), int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP)))
	if _region == Region.NAME and way.x != 0:
		_turn(way.x)
	elif way != Vector2i.ZERO:
		if _go(way):
			sound(MOVED)
		_move_hand()
	elif pad.hit(PokeButton.A):
		_confirm()
	elif pad.hit(PokeButton.B):
		_back()


func _confirm() -> void:
	match _region:
		Region.GRID, Region.PARTY:
			if _can_lift(Vector2i(_shown, _at)):
				_lift(Vector2i(_shown, _at), -1)
				_region = Region.HOLDING
				_at = picked.find(NOBODY)
				_move_hand()
				sound(Heard.CHOOSE)
		Region.SLOTS:
			if picked[_at] != NOBODY:
				_lift(picked[_at], _at)
				_move_hand()
				sound(Heard.CHOOSE)
				_ask(Says.TAKE_BACK, Doing.ASKING_BACK)
		Region.HOLDING:
			_put(_at)
			_region = Region.SLOTS
			_move_hand()
		Region.CANCEL:
			_give_up()


func _back() -> void:
	if _region == Region.HOLDING:
		sound(MOVED)
		_return()
	elif _region == Region.CANCEL:
		_give_up()
	else:
		sound(MOVED)
		_region = Region.CANCEL
		_at = 0
		_move_hand()


func _give_up() -> void:
	sound(MOVED)
	_cancel.play(Look.CANCEL + 1, true)
	_doing = Doing.LEAVING


func _turn(by: int) -> void: ## Another box.
	_shown = posmod(_shown + by, PARTY + 1)
	_arrows[int(by > 0)].play((Look.RIGHT if by > 0 else Look.LEFT) + 1, true)
	sound(MOVED)
	if _shown == PARTY and _region == Region.GRID:
		_region = Region.PARTY
		_at %= COLUMNS
	elif _shown != PARTY and _region == Region.PARTY:
		_region = Region.GRID
	_show_page()
	_move_hand()


# --- The buttons' way ----------------------------------------------------------------------------------------------------

func _go(way: Vector2i) -> bool: ## `sub_02095D88`; whether it went anywhere.
	var before := Vector2i(_region, _at)
	match _region:
		Region.GRID: _go_on_grid(way, PLACES)
		Region.PARTY: _go_on_grid(way, COLUMNS)
		Region.CANCEL:
			if way.y < 0:
				_enter(Region.SLOTS, PICKED - 1)
			elif way.x < 0:
				_enter_grid(COLUMNS - 1, PLACES / COLUMNS - 1)
		Region.SLOTS: _go_in_slots(way)
		Region.HOLDING: _at = clampi(_at + way.y, 0, PICKED - 1)
		Region.NAME: _enter_grid(2, PLACES / COLUMNS - 1 if way.y < 0 else 0)
	return before != Vector2i(_region, _at)


func _go_on_grid(way: Vector2i, places: int) -> void:
	var to := Vector2i(_at % COLUMNS, _at / COLUMNS) + way
	if to.x < 0 or to.x >= COLUMNS:
		_enter(Region.SLOTS, clampi(to.y - 1, 0, PICKED - 1))
	elif to.y < 0 or to.y * COLUMNS >= places:
		_enter(Region.NAME, 0)
	else:
		_at = to.y * COLUMNS + to.x


func _go_in_slots(way: Vector2i) -> void:
	if way.x != 0:
		_enter_grid(COLUMNS - 1 if way.x < 0 else 0, 0 if _at == 0 else _at + 1)
	elif _at + way.y >= PICKED:
		_enter(Region.CANCEL, 0)
	else:
		_at = maxi(_at + way.y, 0)


func _enter(region: Region, at: int) -> void:
	_region = region
	_at = at


func _enter_grid(column: int, line: int) -> void:
	if _shown == PARTY:
		_enter(Region.PARTY, column)
	else:
		_enter(Region.GRID, line * COLUMNS + column)


# --- In the hand -----------------------------------------------------------------------------------------------------------

func _lift(who: Vector2i, slot: int) -> void: ## `sub_020948C4`
	_held = who
	_from = slot
	_hand.play(Look.HOLDING)
	_show_picked()


func _let_go() -> void:
	_held = NOBODY
	_from = -1
	_by_pen = false
	_hand.play(Look.HAND)
	_show_picked()


func _put(slot: int) -> void: ## `sub_02093E7C`, or `sub_02093F84` out of another slot.
	sound(Heard.DROP)
	if _from >= 0:
		picked[_from] = NOBODY
	picked[slot] = _held
	_last = slot
	_let_go()


func _return() -> void: ## Where it was.
	if _from >= 0:
		_enter(Region.SLOTS, _from)
	elif _shown == PARTY:
		_enter(Region.PARTY, _held.y)
	else:
		_enter(Region.GRID, _held.y)
	_let_go()
	_move_hand()


func _take_back(slot: int) -> void: ## `sub_02094F5C`
	if picked[slot].x != _shown:
		_freed.position = _slot(slot)
		_freed.visible = true
		_freed.play(Look.FREED, true)
	picked[slot] = NOBODY


func _touch(pad: Gen4Pad) -> void:
	for side: int in 2:
		if pad.touched_in(_around(ARROWS[side], ARROW_SIZE)):
			_turn(side * 2 - 1)
			return
	if pad.touched_in(_around(CANCEL_AT, CANCEL_SIZE)):
		_enter(Region.CANCEL, 0)
		_move_hand()
		_give_up()
		return
	for index: int in COLUMNS if _shown == PARTY else PLACES:
		if pad.touched_in(_around(_place(index), Vector2i.ONE * STEP)):
			_enter(Region.PARTY if _shown == PARTY else Region.GRID, index)
			_move_hand()
			if _can_lift(Vector2i(_shown, index)):
				_grab(pad, Vector2i(_shown, index), -1)
			return
	for slot: int in PICKED:
		if pad.touched_in(_slot_area(slot)):
			_enter(Region.SLOTS, slot)
			_move_hand()
			if picked[slot] != NOBODY:
				_grab(pad, picked[slot], slot)


func _grab(pad: Gen4Pad, who: Vector2i, slot: int) -> void:
	sound(Heard.LIFT)
	_lift(who, slot)
	_by_pen = true
	_drag(pad)


static func _around(at: Vector2i, size: Vector2i) -> Rect2i:
	return Rect2i(at - size / 2, size)


static func _slot_area(slot: int) -> Rect2i:
	return _around(_slot(slot) + Vector2i(0, 4), Vector2i(40, 32))


func _drag(pad: Gen4Pad) -> void:
	if pad.touch != Gen4Pad.NO_TOUCH:
		_pen = pad.touch
		_hand.position = _pen
		_carried.position = _pen - Vector2i(0, LIFTED)
		return
	for slot: int in PICKED:
		if slot != _from and _slot_area(slot).has_point(_pen) and (_from < 0 or picked[slot] == NOBODY):
			_put(slot)
			_enter(Region.SLOTS, slot)
			_move_hand()
			return
	if _from >= 0 and BOX_AREA.has_point(_pen):
		var slot: int = _from
		_take_back(slot)
		_let_go()
		_enter(Region.SLOTS, slot)
		_move_hand()
		return
	_return()


# --- Asking ---------------------------------------------------------------------------------------------------------------

func _ask(what: Says, doing: Doing) -> void:
	_doing = doing
	bottom.layer(3).visible = true
	_question = text_window(bottom, 0, Rect2i(2, 21, 21, 2))
	_question.colours(Gen4Font.INK, Gen4Font.SHADOW, Gen4Font.PAPER)
	_question.fill(Gen4Font.PAPER)
	_question.write(Gen4Font.of(data, 0 if what == Says.TAKE_BACK else 1), _texts[what])
	_prompt = Gen4YesNoPrompt.new(bottom, data, 0, ASK_AT, 8, 8)
	_dim(DIMMED)


func _dim(kept: int) -> void: ## The console cannot blend at the same time: who is chosen shows as solid as the others.
	var tone: Color = Color(Color.WHITE * (kept / float(Gen4Layer.WHOLE)), 1.0)
	for part: Node in bottom.get_children():
		if part is Gen4Sprite:
			(part as Gen4Sprite).modulate = tone
	bottom.layer(1).modulate = tone
	bottom.layer(2).add_up(kept, 0)


func _hear_answer(pad: Gen4Pad) -> void:
	var answer: int = _prompt.step(pad)
	if _prompt.heard != &"":
		sound(_prompt.heard)
	if answer == Gen4List.NOTHING:
		return
	if _doing == Doing.ASKING_ALL and answer == Gen4YesNoPrompt.YES:
		_doing = Doing.LEAVING
		leave({"mons": picked})
		return
	_question.queue_free()
	bottom.layer(3).visible = false
	bottom.layer(0).clear()
	_dim(Gen4Layer.WHOLE)
	_show_picked()
	if _doing == Doing.ASKING_ALL:
		_take_back(_last)
		_let_go()
	elif answer == Gen4YesNoPrompt.YES:
		_take_back(_from)
		_let_go()
	else:
		_return()
	_doing = Doing.PICKING
	_move_hand()
