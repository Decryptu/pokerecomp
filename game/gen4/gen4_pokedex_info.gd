class_name Gen4PokedexInfo
extends Gen4PokedexView

## The first page of a species (`infomain.c`, `infomain_foreign.c`, `ov21_021E1924.c`): what it is, how big, what
## is told of it, in the game's language or in one of a Pokémon that came from elsewhere.

enum Colours { BUTTONS = 11, NEXT_ROW = 4, BACK_ROW = 5 }
enum Member {
	MAIN = 33, SUB = 34, PAGE_MAP = 50, SPECIES_MAP = 51, FOOT_MAP = 52, ENTRY_MAP = 54, FOREIGN_ENTRY_MAP = 55, FOREIGN_MAP = 56,
	NEXT_MAP = 60, SUB_MAP = 62, BACK_MAP = 63,
}
const PICTURE := Vector2i(48, 72)
const FOOT := Vector2i(120, 88)
const NEXT := Vector2i(128, 132)
const BACK := Vector2i(128, 76)
const BUTTON := Vector2i(160, 40)
const LANGUAGE_X: Array[int] = [28, 68, 108, 148, 188, 228]
const LANGUAGE_Y: int = 176
const LANGUAGE_SPRITES: Array[int] = [2, 4, 6, 8, 10, 0]
const ARROW_DOWN: int = 13
const ARROW_UP: int = 12

var language: int = Gen4PokedexRecords.ENGLISH
var _next: Gen4PokedexButton
var _back: Gen4PokedexButton
var _frames := Vector2i.ZERO ## Of both, a step ago.
var _languages: Array[Gen4PokedexButton] = []


# The upper screen.


## What is told of [param species], caught or not, met as [param shown]: `{gender, form, personality}`.
static func draw(art: Gen4PokedexArt, text: Gen4Window, species: int, caught: bool, shown: Dictionary) -> void:
	art.background(3, Member.MAIN, Member.PAGE_MAP)
	art.put_map(3, Member.SPECIES_MAP, Vector2i(0, 3))
	art.put_map(3, Member.FOOT_MAP, Vector2i(12, 8))
	art.put_map(3, Member.ENTRY_MAP, Vector2i(0, 16))
	var data: GameData = art.data
	var told: int = species if caught else 0
	var form: int = int(shown.get("form", 0))
	var font: Gen4Font = Gen4Font.of(data)
	text.write(font, Gen4PokedexText.say(data, Gen4PokedexText.Entry.HEIGHT), 152, 88)
	text.write(font, Gen4PokedexText.say(data, Gen4PokedexText.Entry.WEIGHT), 152, 104)
	text.write(font, Gen4PokedexText.height(data, told, form), 184, 88)
	text.write(font, Gen4PokedexText.weight(data, told, form), 184, 104)
	write_entry(text, font, Gen4PokedexText.entry_of(data, told))
	art.category(Gen4PokedexText.category(data, told))
	if caught:
		art.foot(species, form, FOOT)
		art.types_of(species, form)


static func write_entry(text: Gen4Window, font: Gen4Font, entry: String) -> void:
	var wide: int = font.text_width(entry)
	text.write(font, entry, 128 - wide / 2 if wide < 240 else 8, 136)


func _draw_foreign(text: Gen4Window, species: int, caught: bool) -> void:
	top.background(3, Member.MAIN, Member.PAGE_MAP)
	top.put_map(3, Member.SPECIES_MAP, Vector2i(0, 3))
	top.put_map(3, Member.FOREIGN_ENTRY_MAP, Vector2i(0, 16))
	top.put_map(3, Member.FOREIGN_MAP, Vector2i(12, 8))
	var told: Dictionary = Gen4PokedexText.foreign(data, species if caught else 0, language)
	var font: Gen4Font = Gen4Font.of(data)
	var name: String = Gen4PokedexText.say(data, Gen4PokedexText.LANGUAGE_NAMES[language])
	text.write(font, name, 176 - font.text_width(name) / 2, 72)
	text.write(font, told["name"], 120, 96)
	text.write_right(font, told["category"], 240, 112)
	write_entry(text, font, told["entry"])
	top.category(Gen4PokedexText.category(data, species if caught else 0))


func open_top() -> void:
	var species: int = order.current()
	var caught: bool = state.dex_caught.has(species)
	var text: Gen4Window = open_page(top, order.national, Gen4PokedexText.say(data, Gen4PokedexText.Entry.INFO))
	var shown: Dictionary = Gen4PokedexArt.shown_as(data, state, species)
	if language == Gen4PokedexRecords.ENGLISH:
		draw(top, text, species, caught, shown)
	else:
		_draw_foreign(text, species, caught)
	label = top.label(species, order.national, caught)
	picture = top.picture(species, PICTURE, shown)


# The touch screen.


func open_bottom() -> void: ## Under the tabs.
	bottom.background(2, Member.SUB, Member.SUB_MAP)
	bottom.put_map(2, Member.NEXT_MAP, (NEXT - BUTTON / 2) / Nds2d.TILE)
	bottom.put_map(2, Member.BACK_MAP, (BACK - BUTTON / 2) / Nds2d.TILE)
	_next = _big_button(NEXT, Gen4PokedexText.Entry.NEXT, false)
	_back = _big_button(BACK, Gen4PokedexText.Entry.BACK, true)
	bottom.sprite(Gen4PokedexArt.LANGUAGES, Colours.BUTTONS, ARROW_DOWN, NEXT + Vector2i(32, 2), 30)
	bottom.sprite(Gen4PokedexArt.LANGUAGES, Colours.BUTTONS, ARROW_UP, BACK + Vector2i(-32, 2), 30)
	_languages.clear()
	for index: int in LANGUAGE_X.size():
		var at := Vector2i(LANGUAGE_X[index], LANGUAGE_Y)
		var shown: Gen4Sprite = bottom.sprite(Gen4PokedexArt.LANGUAGES, Colours.BUTTONS, LANGUAGE_SPRITES[index], at, 31)
		_languages.append(Gen4PokedexButton.new(shown, Rect2i(at - Vector2i(20, 16), Vector2i(40, 32))))
	_show_languages()
	_frames = Vector2i.ZERO


func _big_button(at: Vector2i, entry: int, right: bool) -> Gen4PokedexButton:
	var shown: Gen4Sprite = bottom.sprite(Gen4PokedexArt.NEXT_BUTTONS, Colours.BUTTONS, 0, at, 31)
	var words: Gen4Window = bottom.words(Colours.BUTTONS, 4, Vector2i(8, 4))
	var text: String = Gen4PokedexText.say(data, entry)
	words.position = at + Vector2i(32 - bottom.font().text_width(text) if right else -32, -6)
	words.write(bottom.font(), text)
	return Gen4PokedexButton.new(shown, Rect2i(at - BUTTON / 2, BUTTON), words, Vector2i(4, 1))


func _show_languages() -> void: ## `ov21_021E2968`: the game's own is shown beside any other.
	var any: bool = false
	for index: int in range(1, _languages.size()):
		var known: bool = Gen4PokedexRecords.has_language(state, order.current(), Gen4PokedexText.ORDER[index])
		_languages[index].show(known)
		any = any or known
	_languages[0].show(any)


func _colour_buttons() -> void: ## Their backgrounds keep the page's own colours until they are first pressed.
	var now := Vector2i(_next.sprite.frame, _back.sprite.frame)
	if now.x != _frames.x:
		colour_button(now.x, Colours.NEXT_ROW)
	if now.y != _frames.y:
		colour_button(now.y, Colours.BACK_ROW)
	_frames = now


func step(pad: Gen4Pad) -> void:
	asked = 0
	turned = false
	var way: int = int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))
	if _next.step(pad, way > 0):
		way = 1
	if _back.step(pad, way < 0):
		way = -1
	_colour_buttons()
	for index: int in _languages.size():
		if _languages[index].step(pad) and Gen4PokedexText.ORDER[index] != language:
			language = Gen4PokedexText.ORDER[index]
			turned = true
		var lit: bool = Gen4PokedexText.ORDER[index] == language
		_languages[index].sprite.play(LANGUAGE_SPRITES[index] + int(lit))
		_languages[index].sprite.set_frame(0)
	asked = way


func went() -> void:
	language = Gen4PokedexRecords.ENGLISH
	_show_languages()
