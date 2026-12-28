class_name Gen5BadgePage
extends Gen4SequencePage
## What the badge cases of both pairs share. They answer `{"to": &"back" | &"closed" | &"card"}`.

const ARCHIVE: StringName = &"trainer_case"
const CARD: int = 100 ## A button after the [enum Gen5TouchBar.Round] ones.
const CARD_LOOKS := Vector3i(11, 12, 11)
const COUNT: int = 8
const WIDE: int = 32 ## Dots from a badge to the next.
const BADGES_AT := Rect2i(0, 88, 256, 80)
const BADGE_SPOT := Vector2i(16, 128)
const SPOTS: Dictionary[int, Vector2i] = {
	Gen5TouchBar.Round.CLOSE: Vector2i(192, 168), Gen5TouchBar.Round.RETURN: Vector2i(224, 168), Gen5TouchBar.Round.CHECK: Vector2i(160, 172),
}
const NOISES: Dictionary[int, StringName] = {
	Gen5TouchBar.Round.RETURN: &"SEQ_SE_SW_CARD_04", Gen5TouchBar.Round.CLOSE: &"SEQ_SE_SW_CARD_05", Gen5TouchBar.Round.CHECK: &"SEQ_SE_SW_CARD_03",
}
const BAR_ROW: int = 12
const TOUCH_ROW: int = 11
const FIRST_CHIME: int = 14 ## The number in the name of the first badge's sound.
const FADE: int = 3

var state: Gen4State
var _card: Gen5TrainerCard
var _font: Gen4Font
var _bar: Gen5TouchBar
var _blanks: int = 0


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	state = game_state
	_card = Gen5TrainerCard.new(data, state)
	_font = Gen5Font.of(data)
	for number: int in 4:
		bottom.set_priority(number, number)


func _open_buttons(icons: Gen4Cells, card_x: int = 4) -> void:
	Gen5Common.load_bar(bottom, data, 0, BAR_ROW)
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, SPOTS)
	_bar.add(CARD, bottom.sprite(icons, CARD_LOOKS.x, Vector2i(card_x, Gen5TouchBar.TOP)), CARD_LOOKS, WIDE, PokeButton.A, &"SEQ_SE_SW_CARD_01")
	for button: Gen5TouchBar.Round in NOISES:
		_bar.sound_of(button, NOISES[button])
	_bar.checked = Gen5Shortcuts.has(state, Gen5Shortcuts.Kind.BADGES)


func _owns(number: int) -> bool:
	return state.badges >> number & 1 != 0


func step(buttons: Gen4Pad) -> void:
	super(buttons)
	_blanks = (_blanks + 2) % 256
	bottom.step_sprites()


func _live() -> void:
	await clock.until(_still)
	var to: StringName = &""
	while to == &"":
		to = await _hear()
		if to == &"":
			await clock.steps(1)
	leave({"to": to}, DARK, FADE)


func _hear() -> StringName:
	return &""


func _hear_bar() -> StringName:
	var done: Gen5TouchBar.Round = _bar.step(pad)
	if _bar.heard != &"":
		sound(_bar.heard)
	match done:
		CARD:
			return &"card"
		Gen5TouchBar.Round.RETURN:
			return &"back"
		Gen5TouchBar.Round.CLOSE:
			return &"closed"
		Gen5TouchBar.Round.CHECK:
			Gen5Shortcuts.put(state, Gen5Shortcuts.Kind.BADGES, _bar.checked)
	return &""


func _chime(number: int) -> void:
	sound("SEQ_SE_SW_CARD_%d" % (FIRST_CHIME + number))


func close() -> void:
	_bar.close()
	super()
