class_name Gen5Mail
extends Gen4Mail
## A letter of Generation 5: a word for a stamp where there were icons (`mail_data.c`).

const NO_STAMP: int = 0xFFFF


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


func stamp() -> Gen5Sentence:
	return Gen5Sentence.one_word(forms)


func _name_from(raw: PackedByteArray) -> String:
	return Gen5Text.name_from(raw)


func _name_bytes() -> PackedByteArray:
	return Gen5Text.name_bytes(writer, NAME_LENGTH)


func _sentence(raw: PackedByteArray, at: int) -> Gen4Sentence:
	return Gen5Sentence.new().fill(raw, at)
