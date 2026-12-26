class_name Gen4TowerSayings
extends Gen4FieldFlow
## The child in Sinnoh's Battle Tower who asks what the player says in battles there (`unk_0209ACF4.c`): the four
## sentences other Trainers would hear before one, after winning, after losing and once all are won.

enum Text { HELLO, WHAT, LEFT = 5, ANOTHER, THANKS, THANKS_WITH, CHOICES, YES = 14, NO }

const KEY: String = "tower_sayings" ## Of [member Gen4State.extra], as hexadecimal.
const COUNT: int = 4
const FIRST: Array[Array] = [[0, 0, 1113], [1, 0, 1139], [2, 0, 1403], [1, 4, 1107]] ## `EasyChatSentence_SetDefaultFrontierFields`
const BANKS: Dictionary[StringName, int] = {&"diamond": 369, &"platinum": 420}
const CHOICES := Rect2i(1, 1, 13, 10)
const QUESTION := Rect2i(25, 13, 6, 4)
const TEXT_X: int = 12

var _menu: Gen4Menu


static func kept(state: Gen4State) -> PackedByteArray:
	var bytes: PackedByteArray = String(state.extra.get(KEY, "")).hex_decode()
	if bytes.size() != COUNT * Gen4Sentence.SIZE:
		bytes.resize(COUNT * Gen4Sentence.SIZE)
		for index: int in COUNT:
			Gen4Sentence.create(FIRST[index][0], FIRST[index][1], FIRST[index][2]).write(bytes, index * Gen4Sentence.SIZE)
	return bytes


func _init(over: Gen4Page, game_state: Gen4State) -> void:
	super(over, game_state, over.data.gen4_text(BANKS[Gen4Layout.family(over.data.id)]))
	_say(_texts[Text.HELLO], _offer)


func _choose(area: Rect2i, first: Text, loop: bool, then: Callable) -> void:
	var rows: Array = range(area.size.y / 2).map(func(row: int) -> Array: return [_texts[first + row], row])
	_menu = Gen4Menu.new(_box(area), _font, rows)
	_menu.text_x = TEXT_X
	_menu.loop = loop
	_menu.draw()
	_doing = func(pad: Gen4Pad) -> void:
		var chosen: int = _menu.step(pad)
		if _menu.heard:
			page.sound(HEARD)
		if chosen != Gen4List.NOTHING:
			_menu.close()
			then.call(rows.size() - 1 if chosen == Gen4List.CANCEL else chosen)


func _offer() -> void:
	_choose(CHOICES, Text.CHOICES, true, func(which: int) -> void:
		if which == COUNT:
			_part(_texts[Text.LEFT])
		else:
			_say(_texts[Text.WHAT + which], _write.bind(which)))


func _write(which: int) -> void:
	_doing = Callable()
	var bytes: PackedByteArray = kept(state)
	var sentence: Gen4Sentence = Gen4Sentence.read(bytes, which * Gen4Sentence.SIZE)
	page.fade(0, Gen4Page.DARK, Gen4MartFlow.FADE, 1, func() -> void:
		_talk.close()
		page.open(Gen4WordsPage.for_game(page.data, state, {"sentence": sentence}), func(told: Dictionary) -> void:
			page.fade(Gen4Page.DARK, 0, Gen4MartFlow.FADE, 1, _written.bind(which, told.get("sentence")))))


func _written(which: int, sentence: Gen4Sentence) -> void:
	if sentence == null:
		_part(_texts[Text.LEFT])
		return
	var bytes: PackedByteArray = kept(state)
	sentence.write(bytes, which * Gen4Sentence.SIZE)
	state.extra[KEY] = bytes.hex_encode()
	_say(_texts[Text.ANOTHER], func() -> void:
		_choose(QUESTION, Text.YES, false, func(answer: int) -> void:
			if answer == 0:
				_offer()
			elif sentence.words[0] == Gen4Sentence.NONE:
				_part(_texts[Text.THANKS])
			else:
				_part(Gen4Text.filled(_texts[Text.THANKS_WITH], {0: Gen4Words.word(page.data, sentence.words[0])}))))


func _part(text: String) -> void:
	_say(text, func() -> void:
		_doing = func(pad: Gen4Pad) -> void:
			if Gen4MartFlow.pressed(pad) or PokeButton.DIRECTIONS.any(pad.hit):
				done = true)


func close() -> void:
	super()
	if _menu != null:
		_menu.close()
