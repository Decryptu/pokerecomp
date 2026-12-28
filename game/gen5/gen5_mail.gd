class_name Gen5Mail
extends Gen4Mail
## A letter of Generation 5: a word for a stamp where there were icons (`mail_data.c`).

const NO_STAMP: int = 0xFFFF
const BIANCA := Vector2i(0xBE, 0x3B) ## Text bank and entry.
const BIANCAS_PAPER: int = 3
const BIANCAS_STAMP: int = 0x58F
const BIANCAS_WORDS: Array[Array] = [[9, 1410, Gen5Sentence.NONE], [10, 1653, Gen5Sentence.NONE], [20, 1410, 2058]] ## Phrase and what fills it.


func _init(game: StringName = &"") -> void:
	super(game)
	icons.fill(0)
	forms = NO_STAMP
	sentences.assign(range(LINES).map(func(_line: int) -> Gen5Sentence: return Gen5Sentence.new()))


static func open(kept_text: Variant) -> Gen5Mail:
	var out := Gen5Mail.new()
	out.fill(str(kept_text).hex_decode())
	return out


static func new_letter(data: GameData, state: Gen4State, paper: int) -> Gen5Mail:
	var out := Gen5Mail.new(data.id)
	out.type = paper - FIRST_ITEM if is_mail(paper) else 0
	out.writer = state.player_name
	out.gender = state.gender
	out.trainer_id = state.trainer_id
	return out


static func from_bianca(data: GameData) -> Gen5Mail: ## The one in the PC of whoever begins Black or White.
	var out := Gen5Mail.new(data.id)
	out.type = BIANCAS_PAPER
	out.writer = data.gen4_text(BIANCA.x)[BIANCA.y]
	out.gender = 1
	out.forms = BIANCAS_STAMP
	out.sentences.assign(BIANCAS_WORDS.map(func(said: Array) -> Gen5Sentence:
		return Gen5Sentence.of({"kind": Gen5Sentence.List.LETTER, "line": said[0], "words": said.slice(1)})))
	return out


func stamp() -> Gen5Sentence:
	return Gen5Sentence.one_word(forms)


func _name_from(raw: PackedByteArray) -> String:
	return Gen5Text.name_from(raw)


func _name_bytes() -> PackedByteArray:
	return Gen5Text.name_bytes(writer, NAME_LENGTH)


func _sentence(raw: PackedByteArray, at: int) -> Gen4Sentence:
	return Gen5Sentence.new().fill(raw, at)
