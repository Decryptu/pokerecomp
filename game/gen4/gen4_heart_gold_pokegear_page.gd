class_name Gen4HeartGoldPokegearPage
extends Gen4Page

## The Pokégear (`pokegear_main.c`): a clock, a row of buttons on the touch screen, and one card at a
## time between the two. A card fades to the next, while the clock and the row stay.

const ARCHIVE: StringName = &"pgear_gra"
enum Member { SPRITE_COLOURS = 0, CHARACTERS = 6, CELLS = 12, ANIMATIONS, TOP_COLOURS = 24, COLOURS = 30, TOP_TILES = 36, TOP_MAP = 42, TILES = 48, MAP = 54 }
enum App { SKINS, RADIO, MAP, PHONE, OFF }
const LOWER_ROW: int = 14
const UPPER_ROW: int = 12
const SPRITE_ROWS: int = 4
const BAR_Y: int = 20
const BUTTON := Vector2i(6, 4)
const OFF_X: int = 26
const NO_CARD := Vector2i(0, 8) ## Blocks over the button of a card the player has not got.
const CARDS: Dictionary[int, int] = {App.MAP: 1 << 1, App.RADIO: 1 << 2} ## Those that have to be found, among the bits of what the player has.
const TOUCHES: Array[Rect2i] = [Rect2i(8, 160, 48, 32), Rect2i(56, 160, 48, 32), Rect2i(104, 160, 48, 32), Rect2i(152, 160, 48, 32), Rect2i(206, 160, 48, 32)]
const MIDDLES: Array[Vector2i] = [Vector2i(32, 176), Vector2i(80, 176), Vector2i(128, 176), Vector2i(176, 176), Vector2i(230, 176)]
const CORNERS: Array[Vector2i] = [Vector2i(-16, -10), Vector2i(-16, 10), Vector2i(16, -10), Vector2i(16, 10)]
enum Look { DIGIT, COLON, DAY, SIGNAL, CORNER }
const COLOUR_ROWS: Array[int] = [2, 2, 2, 3, 1] ## `sPlttOverrides`
enum Part { DAY, COLON, SIGNAL, DIGITS }
const CLOCK: Array = [ ## By [enum Part].
	[Look.DAY, Vector2i(173, 48)], [Look.COLON, Vector2i(98, 46)], [Look.SIGNAL, Vector2i(197, 48)],
	[Look.DIGIT, Vector2i(70, 46)], [Look.DIGIT, Vector2i(86, 46)], [Look.DIGIT, Vector2i(110, 46)], [Look.DIGIT, Vector2i(126, 46)],
]
const BLACK_STEPS: int = 8
const SKIN_WIPES := Vector4i(4, 4, 3, 3) ## `FADE_TYPE_UPWARD_OUT` on either screen, then `FADE_TYPE_DOWNWARD_IN`.

var state: Gen4State
var app: int
var card: Gen4HeartGoldPokegearCard
var on_row: bool = true ## The pad moves over the row of buttons.
var _field: Gen4Field
var _now: Callable
var _calls: Vector3i ## Of [Gen4HeartGoldPhoneRings], until somebody has answered.
var _where: Dictionary
var _gear: Dictionary
var _shown: int = -1 ## The minute the clock shows.
var _clock: Array[Gen4Sprite] = []
var _corners: Array[Gen4Sprite] = []
var _bar: PackedInt32Array
var _at: int = 0 ## The button the pad is on.
var _next: int = -1 ## The card to come, once the one shown is dark.
var _dark: int = 0 ## Steps left of a card's fade; it goes dark while [member _next] waits.
var _plain: Array[PackedByteArray] = [] ## The touch screen's colours as they were, of backgrounds and sprites.


## [param where] is that of [Gen4HeartGoldTownMapPage], with the `map` the player is on and whether it has a `signal`.
## A phone that rings is picked up at once.
func _init(field: Gen4Field, where: Dictionary) -> void:
	super(field.data)
	_field = field
	state = field.state
	_now = field.clock.now
	_calls = field.rings.take()
	_where = where
	_gear = Gen4HeartGoldPhoneBook.gear(state)
	app = int(_gear.get("app", App.PHONE)) if _calls == Gen4HeartGoldPhoneRings.NOBODY else int(App.PHONE)
	if not has(app):
		app = App.SKINS
	on_row = _calls == Gen4HeartGoldPhoneRings.NOBODY
	top.set_priority(0, 3)
	bottom.set_priority(0, 0)
	_put_on(int(_gear.get("skin", 0)))
	_open_card()
	fade(DARK, 0)


func has(which: int) -> bool:
	return not CARDS.has(which) or int(_gear["cards"]) & CARDS[which] != 0


func _present() -> Array[int]:
	var out: Array[int] = []
	out.assign(App.values().filter(has))
	return out


func _put_on(skin: int) -> void: ## `PokegearApp_LoadSkinGraphics`
	_gear["skin"] = skin
	bottom.layer(0).load_tiles(files, ARCHIVE, Member.TILES + skin)
	top.layer(0).load_tiles(files, ARCHIVE, Member.TOP_TILES + skin)
	top.layer(0).load_map(files, ARCHIVE, Member.TOP_MAP + skin)
	bottom.colours.load(files, ARCHIVE, Member.COLOURS + skin, LOWER_ROW, Gen4Palette.ROW - LOWER_ROW, LOWER_ROW)
	top.colours.load(files, ARCHIVE, Member.TOP_COLOURS + skin, UPPER_ROW, Gen4Palette.ROW - UPPER_ROW, UPPER_ROW)
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS + skin, 0, SPRITE_ROWS)
	top.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS + skin, 0, SPRITE_ROWS)
	_bar = Nds2d.screen(files.unpacked(ARCHIVE, Member.MAP + skin))["entries"]
	_draw_row(app)
	_open_sprites(skin)


func _draw_row(lit: int) -> void: ## `PokegearApp_UpdateAppSwitchButtonBGState`
	var layer: Gen4Layer = bottom.layer(0)
	layer.copy_map(_bar, 32, Rect2i(0, 0, 32, BUTTON.y), Vector2i(0, BAR_Y))
	for which: int in App.OFF:
		if not has(which):
			layer.copy_map(_bar, 32, Rect2i(NO_CARD, BUTTON), Vector2i(which * BUTTON.x + 1, BAR_Y))
	var x: int = OFF_X if lit == App.OFF else lit * BUTTON.x + 1
	layer.copy_map(_bar, 32, Rect2i(Vector2i(x, BUTTON.y), BUTTON), Vector2i(x, BAR_Y))


func _open_sprites(skin: int) -> void:
	for old: Gen4Sprite in _clock + _corners:
		old.queue_free()
	_clock.clear()
	_corners.clear()
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.CHARACTERS + skin, Member.CELLS, Member.ANIMATIONS).one_row()
	for part: Array in CLOCK:
		_clock.append(_sprite(top, cells, part[0], part[1]))
	_clock[Part.COLON].speed = Gen4Sprite.SPEED
	_clock[Part.SIGNAL].set_frame(int(not _where.get("signal", true)))
	for corner: int in CORNERS.size():
		var out: Gen4Sprite = _sprite(bottom, cells, Look.CORNER + corner, MIDDLES[_at] + CORNERS[corner])
		out.speed = Gen4Sprite.SPEED
		out.visible = on_row
		_corners.append(out)
	_shown = -1
	_tell_time()


func _sprite(surface: Gen4Surface, cells: Gen4Cells, look: int, at: Vector2i) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, look, at)
	out.row = COLOUR_ROWS[mini(look, Look.CORNER)]
	return out


func _tell_time() -> void: ## `PokegearApp_UpdateClockSprites`
	var now: Dictionary = _now.call()
	var minute: int = int(now["hour"]) * 60 + int(now["minute"])
	if minute == _shown:
		return
	_shown = minute
	var digits: Array[int] = [int(now["hour"]) / 10, int(now["hour"]) % 10, int(now["minute"]) / 10, int(now["minute"]) % 10]
	for index: int in digits.size():
		_clock[Part.DIGITS + index].set_frame(digits[index])
	_clock[Part.DAY].set_frame(int(now["weekday"]))


func _open_card() -> void:
	var skin: int = _gear["skin"]
	match app:
		App.MAP: card = Gen4HeartGoldPokegearMap.new(self, state, skin, _where, _field.roamers)
		App.RADIO: card = Gen4HeartGoldPokegearRadio.new(self, state, skin, _field)
		App.PHONE:
			card = Gen4HeartGoldPokegearPhone.new(self, state, skin, _field, _calls)
			_calls = Gen4HeartGoldPhoneRings.NOBODY
		_: card = Gen4HeartGoldPokegearSkins.new(self, state, skin)
	_go_to(app)
	_wake(not on_row)


func _go_to(button: int) -> void:
	_at = button
	for corner: int in _corners.size():
		_corners[corner].position = MIDDLES[_at] + CORNERS[corner]


func _wake(awake: bool) -> void: ## The pad goes to the card, or back to the row.
	on_row = not awake
	for corner: Gen4Sprite in _corners:
		corner.visible = on_row
	card.wake(awake)


func step(pad: Gen4Pad) -> void:
	top.step_sprites()
	bottom.step_sprites()
	_tell_time()
	if _dark > 0:
		_change()
	elif not fading() and not finished:
		var was_busy: bool = card.busy()
		_hear(pad)
		if card.busy() and not was_busy:
			pad.hush() ## What opened a menu is not for the menu.
		card.step(pad)
		_heed()


func _hear(pad: Gen4Pad) -> void:
	if not card.busy():
		var button: int = TOUCHES.find_custom(pad.touched_in)
		if button >= 0:
			if bottom.layer(0).pixel(pad.touch) != 0 and button != app and has(button):
				_leave_for(button)
			return
	if card.touch(pad):
		if on_row:
			_wake(true)
	elif on_row and not card.busy():
		_move(pad)
	elif card.press(pad):
		sound(Gen4HeartGoldPokegearCard.CANCEL)
		_go_to(app)
		_wake(false)


func _heed() -> void: ## What the card asks for.
	for heard: StringName in card.heard:
		sound(heard)
	card.heard.clear()
	if card.new_skin >= 0:
		var skin: int = card.new_skin
		card.new_skin = -1
		wipe_in_turn(true, bottom, top, Vector2i(SKIN_WIPES.x, SKIN_WIPES.y), func() -> void:
			card.close()
			_put_on(skin)
			_open_card()
			(card as Gen4HeartGoldPokegearSkins).go_to(skin)
			wipe_in_turn(false, top, bottom, Vector2i(SKIN_WIPES.z, SKIN_WIPES.w)))


func _move(pad: Gen4Pad) -> void: ## `PokegearApp_HandleKeyInput_SwitchApps`
	if pad.hit(PokeButton.B):
		_leave_for(App.OFF)
	elif pad.hit(PokeButton.A):
		if _at == app:
			sound(&"SEQ_SE_GS_GEARAPPLICHANGE")
			_wake(true)
		else:
			_leave_for(_at)
	elif pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		sound(Gen4HeartGoldPokegearCard.CURSOR)
		_go_to(beside_of(_present(), _at, 1 if pad.hit(PokeButton.RIGHT) else -1))


static func beside_of(present: Array[int], button: int, way: int) -> int: ## The next of the buttons that are there, round the row.
	return present[posmod(present.find(button) + way, present.size())]


func _leave_for(which: int) -> void:
	sound(Gen4HeartGoldPokegearCard.CANCEL if which == App.OFF else &"SEQ_SE_GS_GEARAPPLICHANGE")
	_draw_row(which)
	if which == App.OFF:
		_gear["app"] = app
		leave()
		return
	_next = which
	_wake(true) # The pad is on the next card at once.
	_darken()


func finish(answer: Dictionary = {}) -> void:
	card.close()
	super(answer)


func _darken() -> void: ## Starts a card's fade, either way.
	_dark = BLACK_STEPS + 1
	_plain = [bottom.colours.bytes.duplicate(), bottom.sprite_colours.bytes.duplicate()]


func _change() -> void: ## `Pokegear_RunFadeLayers123`
	_dark -= 1
	var black: int = (BLACK_STEPS - _dark if _next >= 0 else _dark) * 2
	bottom.colours.blend(0, LOWER_ROW * Gen4Palette.ROW, Color.BLACK, black, _plain[0])
	bottom.sprite_colours.blend(SPRITE_ROWS * Gen4Palette.ROW, Gen4Palette.WIDTH - SPRITE_ROWS * Gen4Palette.ROW, Color.BLACK, black, _plain[1])
	card.slide(_dark if _next < 0 else BLACK_STEPS - _dark)
	if _dark == 0 and _next >= 0:
		card.close()
		app = _next
		_next = -1
		_open_card()
		_darken()
		_change()
