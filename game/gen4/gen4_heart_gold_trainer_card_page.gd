class_name Gen4HeartGoldTrainerCardPage
extends Gen4TrainerCasePage

## The TRAINER CARD of HeartGold and SoulSilver (`overlay_trainer_card_main.s`): the card is on the
## touch screen, where the pen turns it over, and the Leaders whose badges were won on the upper one.

enum Member { COLOURS = 0, NO_DEX = 6, LEVELS = 0, BADGE_COLOURS = 28, BUTTON_COLOURS, LEADER_COLOURS, CARD = 41, BACKDROP, CASE, PLAYER, BUTTONS, LEADERS,
	BACKDROP_MAP = 49, CASE_BACKDROP_MAP, JOHTO_MAP, KANTO_MAP, EMBLEMS_MAP, PLAYER_MAP, BUTTON_CELLS = 56, BUTTON_MOVES, LEADER_CELLS, LEADER_MOVES }
const BANK: int = 727
const FIRST_MOVED: int = 14 ## Entries from here on are five further down than Sinnoh's, for those of the buttons.
const MOVED_BY: int = 5
const COLON_ENTRY: int = 11
enum Words { CANCEL = 14, FLIP } ## Their entries.
const FRONT_HERE: Array[Rect2i] = [
	Rect2i(2, 3, 12, 2), Rect2i(17, 3, 13, 2), Rect2i(2, 6, 17, 2), Rect2i(2, 9, 17, 2), Rect2i(2, 13, 17, 2), Rect2i(2, 16, 28, 2), Rect2i(2, 18, 28, 2),
]
const BACK_HERE: Array[Rect2i] = [Rect2i(2, 1, 28, 4), Rect2i(2, 6, 28, 2), Rect2i(2, 8, 28, 2), Rect2i(2, 10, 28, 2)]
const SIGNATURE_HERE := Rect2i(4, 12, 24, 8)
const PORTRAIT := Rect2i(21, 5, 10, 11)
const FIRST_RECORD: int = 1 ## The link records are counted from one further than Sinnoh's.
const LEADERS: int = 16
const JOHTO_LEADERS: int = 8
const LEADER_X: Array[int] = [96, 144, 192, 240]
const LEADER_Y: Array[int] = [48, 88, 136, 176]
const JOHTO_ALONE_Y: int = 40 ## Lower by this while Kanto's are not shown.
const EMBLEM := Vector2i(7, 9)
const JOHTO_EMBLEM_Y: int = 7
const KANTO_EMBLEM_Y: int = 14
const BUTTON_ROW: int = 14
const LABEL_INK := Vector2i(5, 4)
const FLIP_AREA := Rect2i(1, 21, 16, 3)
const CANCEL_AREA := Rect2i(25, 21, 6, 3)
const CANCEL_SPOT := Vector2i(192, 168)
const FLIP_SPOT := Vector2i(0, 168)
const FLIP_LOOK: int = 4
const CANCEL_TOUCH := Rect2i(191, 168, 64, 23)
const CARD_TOUCH := Rect2i(0, 0, 255, 168)
const DRIFT: int = 128
const DOWNWARD: int = 3 ## `FADE_TYPE_DOWNWARD_IN`
const UPWARD: int = 4 ## `FADE_TYPE_UPWARD_OUT`
const FEAT_FLAGS: Array[int] = [0xF1, 0x184]

var _cancel: Gen4Sprite
var _leaders: Array[Gen4Sprite] = []
var _drift: int = 0


func _set_up() -> void:
	_stage = bottom
	_front_areas = FRONT_HERE
	_back_areas = BACK_HERE
	_signature_area = SIGNATURE_HERE
	_member = {"front": 47, "back": 48}
	var bank: PackedStringArray = data.gen4_text(BANK)
	_texts = bank.slice(0, FIRST_MOVED) + bank.slice(FIRST_MOVED + MOVED_BY)
	_open_card()
	_open_case()
	_open_buttons(bank)


func _appear() -> void:
	wipe_in_turn(false, bottom, top, Vector2i(DOWNWARD, DOWNWARD))


func _open_card() -> void:
	var card: int = _level_here() if _has_dex() else Member.NO_DEX as int
	bottom.colours.load(files, ARCHIVE, Member.COLOURS)
	bottom.colours.load(files, ARCHIVE, card, 1, 8, 1)
	bottom.colours.load(files, ARCHIVE, card, TEXT_ROW, 1, TEXT_ROW)
	bottom.layer(1).load_tiles(files, ARCHIVE, Member.BACKDROP)
	bottom.layer(1).load_map(files, ARCHIVE, Member.BACKDROP_MAP)
	bottom.layer(2).load_tiles(files, ARCHIVE, Member.CARD)
	bottom.layer(2).load_map(files, ARCHIVE, _member["front"])
	bottom.set_priority(1, 3)
	bottom.set_priority(3, 1)
	for number: int in [2, 3]:
		bottom.layer(number).step = 0
	_show_player()


func _show_player() -> void:
	var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, Member.PLAYER_MAP + _state.gender))
	bottom.layer(3).load_tiles(files, ARCHIVE, Member.PLAYER)
	bottom.layer(3).copy_map(map["entries"], map["width"], PORTRAIT, PORTRAIT.position)


func _open_case() -> void:
	var kanto: bool = _state.extra.has("completed")
	top.colours.load(files, ARCHIVE, Member.BADGE_COLOURS)
	for number: int in [2, 3]:
		top.layer(number).load_tiles(files, ARCHIVE, Member.CASE)
	top.layer(3).load_map(files, ARCHIVE, Member.CASE_BACKDROP_MAP)
	top.layer(2).load_map(files, ARCHIVE, Member.KANTO_MAP if kanto else Member.JOHTO_MAP)
	var emblems: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, Member.EMBLEMS_MAP))
	if _state.badges == (1 << LEADERS) - 1:
		top.layer(2).copy_map(emblems["entries"], emblems["width"], Rect2i(Vector2i(EMBLEM.x, 0), EMBLEM), Vector2i(0, KANTO_EMBLEM_Y))
	elif not kanto and _state.badges >= (1 << JOHTO_LEADERS) - 1:
		top.layer(2).copy_map(emblems["entries"], emblems["width"], Rect2i(Vector2i.ZERO, EMBLEM), Vector2i(0, JOHTO_EMBLEM_Y))
	top.sprite_colours.load(files, ARCHIVE, Member.LEADER_COLOURS)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.LEADERS, Member.LEADER_CELLS, Member.LEADER_MOVES)
	for leader: int in (LEADERS if kanto else JOHTO_LEADERS):
		if _has_badge(leader):
			_leaders.append(top.sprite(cells, leader, Vector2i(LEADER_X[leader % 4], LEADER_Y[leader / 4] + (0 if kanto else JOHTO_ALONE_Y)), 1))
			_leaders[-1].speed = Gen4Sprite.SPEED


func _open_buttons(bank: PackedStringArray) -> void:
	bottom.sprite_colours.load(files, ARCHIVE, Member.BUTTON_COLOURS)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.BUTTONS, Member.BUTTON_CELLS, Member.BUTTON_MOVES)
	_cancel = bottom.sprite(cells, 0, CANCEL_SPOT, 1, 2)
	_cancel.speed = Gen4Sprite.SPEED
	bottom.sprite(cells, FLIP_LOOK, FLIP_SPOT, 1, 1)
	var font: Gen4Font = Gen4Font.of(data, 4)
	for label: Array in [[FLIP_AREA, Words.FLIP], [CANCEL_AREA, Words.CANCEL]]:
		var window: Gen4Window = bottom.window(0, label[0], TEXT_ROW)
		window.colours(LABEL_INK.x, LABEL_INK.y, 0)
		if label[1] == Words.CANCEL:
			window.write_centred(font, bank[label[1]], 4)
		else:
			window.write(font, bank[label[1]], 0, 4)


func _level_here() -> int: ## `sub_020691E8`: a colour for each feat.
	var flags: Array = FEAT_FLAGS.filter(func(flag: int) -> bool: return _state.flag(flag))
	return int(_state.extra.has("completed")) + int(Gen4FieldRecords.national_done(files, _state, &"heartgold")) + mini(int(_state.extra.get("card_feats", 0)), 1) + flags.size()


func _dex_count() -> int:
	return _state.dex_caught.size()


func _write_time() -> void:
	_windows[TIME_ROW].fill_rect(Rect2i(184, 0, 40, 16), 0)
	_right(_windows[TIME_ROW], _time(_state.play_seconds, Entry.TIME_NO_COLON))
	_windows[TIME_ROW].write(Gen4Font.of(data), _texts[COLON_ENTRY], COLON.position.x)


func _record(number: int) -> int:
	var own: bool = number in [RECORD_SCORE[&"heartgold"], LINK_CONTESTS[&"heartgold"]]
	return super(number if own else number + FIRST_RECORD)


func step(pad: Gen4Pad) -> void:
	top.step_sprites()
	_drift = (_drift + 1) % DRIFT
	bottom.layer(1).scroll = Vector2i(-_drift, -_drift)
	top.layer(3).scroll = Vector2i(-_drift, -_drift)
	super(pad)


func _listen(pad: Gen4Pad) -> void:
	if pad.touched_in(CANCEL_TOUCH) or pad.hit(PokeButton.B):
		sound(&"SEQ_SE_GS_GEARCANCEL")
		_cancel.play(1, true)
		wipe_in_turn(true, top, bottom, Vector2i(UPWARD, UPWARD), finish)
	elif pad.touched_in(CARD_TOUCH) or pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		_begin_turn()
