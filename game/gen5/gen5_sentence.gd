class_name Gen5Sentence
extends Gen4Sentence
## A phrase of Generation 5: its words can be pictures (`pms_draw.c`).

enum List { MEETING, STARTING, WON, LOST, UNION, LETTER, WORD } ## `EASY_CHAT_SENTENCE_TYPE_*`

const PHRASES: Dictionary[StringName, Array] = { ## By [enum List].
	Gen5Layout.FIRST: [94, 96, 99, 93, 98, 95, 97], Gen5Layout.SECOND: [171, 173, 176, 170, 175, 172, 174],
}
const PICTURE: int = 0x800 ## Set in the words that are one.
const ROOM: int = 84 ## Dots that a picture takes, and a word not chosen yet.
const LINE: int = 16
const ARCHIVE: StringName = &"pmsi"
const COLOURS: int = 1
const ROWS: int = 5
const TILES: int = 0x2D
const CELLS: int = 0x21
const ANIMS: int = 0x27
const KEPT: String = "gear_phrases" ## In [member Gen4State.extra]: what the player says of oneself, by the scripts' numbers,
const GREETING: String = "greeting" ## and on the trainer card.
const FIRST_KEPT: Dictionary[String, Array] = { ## As in a new game: a list, its line, and the bank and the line of its word.
	GREETING: [List.MEETING, 1, 4, 29], "0": [List.STARTING, 0, 6, 14], "1": [List.WON, 0, 6, 9], "2": [List.LOST, 0, 8, 12], "3": [List.WON, 13, 4, 1],
}


static func one_word(word: int) -> Gen5Sentence:
	var out := Gen5Sentence.new()
	out.kind = List.WORD
	out.words = [word, NONE]
	return out


static func kept(data: GameData, state: Gen4State, name: String) -> Gen5Sentence:
	var row: Dictionary = (state.extra.get(KEPT, {}) as Dictionary).get(name, {})
	if not row.is_empty():
		return of(row)
	var first: Array = FIRST_KEPT[name]
	return of({"kind": first[0], "line": first[1], "words": [Gen5Words.number(data, first[2], first[3]), NONE]})


static func of(row: Dictionary) -> Gen5Sentence: ## What [method row] gave.
	var out := Gen5Sentence.new()
	out.kind = row["kind"]
	out.line = row["line"]
	out.words.assign(row["words"])
	return out


static func unsaid() -> Gen5Sentence: ## The first of all, without its word.
	return of({"kind": List.MEETING, "line": 0, "words": [NONE, NONE]})


func keep(state: Gen4State, name: String) -> void: ## For [method kept].
	(state.extra.get_or_add(KEPT, {}) as Dictionary)[name] = row()


func row() -> Dictionary: ## As it is kept.
	return {"kind": kind, "line": line, "words": words}


func _banks(data: GameData) -> Array:
	return PHRASES[Gen5Layout.family(data.id)]


func _word(data: GameData, number: int) -> String:
	return "{CURSOR_BY %d}" % ROOM if number & PICTURE != 0 else Gen5Words.word(data, number)


func text(data: GameData) -> String:
	var said: Dictionary = {}
	for index: int in WORDS:
		said[index] = _word(data, PICTURE if words[index] == NONE else words[index])
	return Gen4Text.filled(template(data), said)


static func load_colours(data: GameData, into: Gen4Palette, row: int) -> void:
	into.load(data.gen4_files(), ARCHIVE, COLOURS, row, ROWS)


## Writes it into [param window] and gives the pictures put over it, whose colours are from row [param row] on.
func draw(data: GameData, surface: Gen4Surface, window: Gen4Window, row: int, priority: int) -> Array[Gen4Sprite]:
	var font: Gen4Font = Gen5Font.of(data)
	Gen5Printer.new(window, font, text(data), Vector2i.ZERO).finish()
	var out: Array[Gen4Sprite] = []
	var before: String = template(data)
	for index: int in blanks(data):
		var at: int = before.find("%s1 " % BLANK)
		var lines: PackedStringArray = before.substr(0, at).split("\n")
		if words[index] != NONE and words[index] & PICTURE != 0:
			var cells: Gen4Cells = Gen4Cells.open(data.gen4_files(), ARCHIVE, TILES, CELLS, ANIMS)
			var spot := Vector2i(window.position) + Vector2i(font.text_width(lines[-1]), (lines.size() - 1) * LINE)
			var sprite: Gen4Sprite = surface.sprite(cells, (words[index] & PICTURE - 1) - 1, spot, priority, 0)
			sprite.row += row
			sprite.speed = Gen4Sprite.SPEED
			out.append(sprite)
		before = before.erase(at, before.find("}", at) - at + 1)
	return out
