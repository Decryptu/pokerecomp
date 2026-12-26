class_name Gen4HeartGoldPokedexEntry
extends RefCounted

## The first page of a species in Johto's Pokédex, on the upper screen beside the grid (`ov18_021E6E44`) and
## alone after a capture (`ov18_021F8CCC`).

enum Member { TILES = 19, MAP = 20, FOREIGN_MAP = 21, EMPTY_MAP = 22 }
enum Line { INFO = 8, NUMBER = 9, HEIGHT = 10, WEIGHT = 11, LANGUAGE = 122, REGISTERED = 144 }
const PICTURE := Vector2i(48, 72)
const BALL := Vector2i(112, 32)
const FOOT := Vector2i(120, 80)
const TITLE: Array[int] = [1, 2, 0, 28, 2, 2] ## Background, corner, size and row of colours of each window.
const NUMBER: Array[int] = [1, 15, 3, 4, 2, 0]
const NAME: Array[int] = [1, 19, 3, 9, 2, 0]
const CATEGORY: Array[int] = [1, 13, 5, 18, 2, 0]
const STORY: Array[int] = [1, 2, 17, 28, 6, 1]
const HEIGHT: Array[int] = [1, 18, 11, 5, 2, 1]
const HEIGHT_VALUE: Array[int] = [1, 23, 11, 8, 2, 1]
const WEIGHT: Array[int] = [1, 18, 13, 5, 2, 1]
const WEIGHT_VALUE: Array[int] = [1, 23, 13, 8, 2, 1]
const LANGUAGE: Array[int] = [1, 16, 8, 14, 2, 1]
const FOREIGN_NUMBER: Array[int] = [1, 16, 11, 3, 2, 1]
const FOREIGN_NAME: Array[int] = [1, 20, 11, 8, 2, 1]
const FOREIGN_CATEGORY: Array[int] = [1, 15, 13, 16, 2, 1]
const FLAG_X: int = 124
const FLAG_STEP: int = 24
const FLAG_Y: int = 8


## The page of [param species], 0 for one not met, as `{gender, form, personality, shiny}`; the screen is clear and has its colours. Answers the picture.
static func draw(art: Gen4HeartGoldPokedexArt, species: int, caught: bool, national: bool, shown: Dictionary, language: int = Gen4PokedexRecords.ENGLISH) -> Gen4Sprite:
	var foreign: bool = language != Gen4PokedexRecords.ENGLISH
	art.background(3, Member.TILES, Member.FOREIGN_MAP if foreign else Member.MAP)
	if species == 0:
		return art.sprite(Gen4HeartGoldPokedexArt.QUESTION, Gen4HeartGoldPokedexArt.Colours.CAUGHT, 0, PICTURE, 0, 3)
	var small: Gen4Font = art.font()
	var data: GameData = art.data
	var told: int = species if caught else 0
	art.window(NUMBER).write(small, Gen4Text.filled(art.say(Line.NUMBER), {0: "%03d" % Gen4PokedexText.number(data, species, national)}), 1)
	art.window(NAME).write(small, Gen4PokedexText.name(data, species))
	art.window(CATEGORY).write_right(small, Gen4PokedexText.category(data, told), CATEGORY[3] * Nds2d.TILE - 4)
	if caught:
		art.sprite(Gen4HeartGoldPokedexArt.CAUGHT, Gen4HeartGoldPokedexArt.Colours.CAUGHT, 0, BALL, 0, 3)
	if foreign:
		_draw_foreign(art, species, caught, national, language)
	else:
		_draw_own(art, species, caught, int(shown.get("form", 0)))
	return art.picture(species, PICTURE, shown, 0, 3)


static func _draw_own(art: Gen4HeartGoldPokedexArt, species: int, caught: bool, form: int) -> void:
	var data: GameData = art.data
	var font: Gen4Font = Gen4Font.of(data)
	var told: int = species if caught else 0
	_centre(art.window(HEIGHT), font, art.say(Line.HEIGHT), 20)
	_centre(art.window(WEIGHT), font, art.say(Line.WEIGHT), 20)
	art.window(HEIGHT_VALUE).write(font, Gen4PokedexText.height(data, told, form), 4)
	art.window(WEIGHT_VALUE).write(font, Gen4PokedexText.weight(data, told, form), 4)
	if caught:
		_centre(art.window(STORY), font, Gen4PokedexText.entry_of(data, species), STORY[3] * Nds2d.TILE / 2)
		art.plates(species, form)
		if species != Gen4PokedexText.GIRATINA or form != 1:
			art.foot(species, form, FOOT).z_index = Gen4Surface.depth(3, 10)


static func _draw_foreign(art: Gen4HeartGoldPokedexArt, species: int, caught: bool, national: bool, language: int) -> void:
	var data: GameData = art.data
	var font: Gen4Font = Gen4Font.of(data)
	var told: Dictionary = Gen4PokedexText.foreign(data, species, language)
	_centre(art.window(LANGUAGE), font, art.say(Line.LANGUAGE + Gen4PokedexRecords.LANGUAGES.find(language)), 56)
	art.window(FOREIGN_NUMBER).write(font, "%03d" % Gen4PokedexText.number(data, species, national))
	art.window(FOREIGN_NAME).write(font, told["name"])
	art.window(FOREIGN_CATEGORY).write_right(font, told["category"], 124)
	if caught:
		_centre(art.window(STORY), font, told["entry"], STORY[3] * Nds2d.TILE / 2)


static func title(art: Gen4HeartGoldPokedexArt, line: int, centred: bool = false) -> void:
	var out: Gen4Window = art.window(TITLE)
	if centred:
		_centre(out, art.font(), art.say(line), TITLE[3] * Nds2d.TILE / 2)
	else:
		out.write(art.font(), art.say(line))


static func flags(art: Gen4HeartGoldPokedexArt, state: Gen4State, species: int, language: int) -> Array[Gen4Sprite]: ## `ov18_021F2530`: the languages its entry can be read in, from the right.
	if species == 0 or not bool((state.extra.get("dex", {}) as Dictionary).get("languages", false)):
		return []
	var out: Array[Gen4Sprite] = []
	for index: int in range(Gen4PokedexText.ORDER.size() - 1, -1, -1):
		var each: int = Gen4PokedexText.ORDER[index]
		var flag: int = Gen4PokedexRecords.LANGUAGES.find(each)
		if each == Gen4PokedexRecords.ENGLISH or Gen4PokedexRecords.has_language(state, species, each):
			var at := Vector2i(FLAG_X + FLAG_STEP * (5 - out.size()), FLAG_Y)
			out.append(art.sprite(Gen4HeartGoldPokedexArt.FLAGS, Gen4HeartGoldPokedexArt.Colours.FLAGS, flag if each == language else flag + 6, at, 10, 0))
	return out


static func _centre(window: Gen4Window, font: Gen4Font, text: String, about: int) -> void:
	window.write(font, text, (2 * about - font.text_width(text)) / 2)
