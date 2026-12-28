class_name Gen4Mail
extends RefCounted
## A letter as the cartridge keeps it (`struct Mail`, 56 bytes), and the PC's mailbox. A Pokémon's `mail` and the
## places of `extra.mailbox` are those bytes in hexadecimal; "" is a blank one of the game itself.

const SIZE: int = 56
const TYPES: int = 12
const FIRST_ITEM: int = 137 ## Of the first type.
const NO_TYPE: int = 0xFF
const SLOTS: int = 20 ## Of the mailbox.
const ICONS: int = 3
const LINES: int = 3
const NAME_AT: int = 8
const NAME_LENGTH: int = 8
const ICONS_AT: int = 24
const FORMS_AT: int = 30
const LINES_AT: int = 32
const NO_ICON: int = 0xFFFF
const ICON_BITS: int = 12
const FORM_BITS: int = 5
const NO_FORMS_FROM: int = 547 ## An icon Diamond has not is shown as nobody's.
const FORMS: Dictionary[int, Array] = { ## The icons of forms Diamond has not: the species' own one, which it is kept as, the species and the form.
	0x21C: [0x1EE, 487, 1], 0x21D: [0x1F3, 492, 1], 0x21E: [0x1E6, 479, 1], 0x21F: [0x1E6, 479, 2], 0x220: [0x1E6, 479, 3], 0x221: [0x1E6, 479, 4], 0x222: [0x1E6, 479, 5],
}
const KENYA: Array[Array] = [ ## The arguments of [method Gen4Sentence.create].
	[Gen4Sentence.Kind.WIN, 7, 1349], [Gen4Sentence.Kind.WIN, 15, 1371], [Gen4Sentence.Kind.LOSS, 1, 41],
]
const WELCOME: Array[Array] = [[Gen4Sentence.Kind.LOSS, 4, 1371, 1417], [Gen4Sentence.Kind.GENERAL, 1, 1479]]
const AIR_MAIL: int = 146
const MARILL: int = 183

var trainer_id: int = 0
var gender: int = 0
var language: int = 2
var version: int = 0
var type: int = NO_TYPE
var writer: String = ""
var icons: Array[int] = [NO_ICON, NO_ICON, NO_ICON] ## A member of the Pokémon's icons, and above [constant ICON_BITS] bits its palette.
var forms: int = 0 ## Of the three icons, five bits each.
var sentences: Array[Gen4Sentence] = []


func _init(game: StringName = &"") -> void:
	version = int(Gen4MonCodec.GAMES.get(game, 0))
	for index: int in LINES:
		sentences.append(Gen4Sentence.new())


static func is_mail(item: int) -> bool:
	return item >= FIRST_ITEM and item < FIRST_ITEM + TYPES


static func from_bytes(bytes: PackedByteArray) -> Gen4Mail:
	var out := Gen4Mail.new()
	out.fill(bytes)
	return out


func fill(raw: PackedByteArray) -> void:
	if raw.size() < SIZE:
		return
	trainer_id = raw.decode_u32(0)
	gender = raw[4]
	language = raw[5]
	version = raw[6]
	type = raw[7]
	writer = _name_from(raw.slice(NAME_AT, NAME_AT + NAME_LENGTH * 2))
	forms = raw.decode_u16(FORMS_AT)
	for index: int in ICONS:
		icons[index] = raw.decode_u16(ICONS_AT + index * 2)
	for index: int in LINES:
		sentences[index] = _sentence(raw, LINES_AT + index * Gen4Sentence.SIZE)


func _name_from(raw: PackedByteArray) -> String:
	return Gen4Text.decode(raw)


func _sentence(raw: PackedByteArray, at: int) -> Gen4Sentence:
	return Gen4Sentence.read(raw, at)


func _name_bytes() -> PackedByteArray:
	var codes: PackedByteArray = Gen4Text.encode(writer)
	var out := PackedByteArray()
	out.resize(NAME_LENGTH * 2)
	for index: int in NAME_LENGTH:
		out.encode_u16(index * 2, codes.decode_u16(index * 2) if index < codes.size() / 2 and index < NAME_LENGTH - 1 else Gen4Text.EOS)
	return out


static func read(kept_text: Variant) -> Gen4Mail:
	return from_bytes(str(kept_text).hex_decode())


static func keep(game: StringName, raw: PackedByteArray) -> String: ## Bytes of a save, as they are.
	return "" if raw == _blank(game) else raw.hex_encode()


static func raw_of(game: StringName, kept_text: String) -> PackedByteArray: ## The other way.
	var raw: PackedByteArray = kept_text.hex_decode()
	return raw if raw.size() == SIZE else _blank(game)


static func _blank(game: StringName) -> PackedByteArray:
	var kind: GDScript = Gen4Code.of(&"gen5/gen5_mail") if RomRegistry.generation_for(game) == RomRegistry.GEN5 else Gen4Mail
	return kind.new(game).bytes()


func bytes() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIZE)
	out.encode_u32(0, trainer_id)
	out[4] = gender
	out[5] = language
	out[6] = version
	out[7] = type
	var name: PackedByteArray = _name_bytes()
	for index: int in name.size():
		out[NAME_AT + index] = name[index]
	for index: int in ICONS:
		out.encode_u16(ICONS_AT + index * 2, icons[index])
	out.encode_u16(FORMS_AT, forms)
	for index: int in LINES:
		sentences[index].write(out, LINES_AT + index * Gen4Sentence.SIZE)
	return out


func kept() -> String:
	return bytes().hex_encode() if valid() else ""


func valid() -> bool:
	return type < TYPES


func item() -> int:
	return FIRST_ITEM + type if valid() else 0


func empty() -> bool: ## Nothing is written on it.
	return sentences.all(func(sentence: Gen4Sentence) -> bool: return sentence.empty())


## `Mail_SetTrainerAndIconData`: a new letter on [param paper], an item, whose icons are of the Pokémon from [param slot] on.
static func create(data: GameData, state: Gen4State, paper: int, slot: int) -> Gen4Mail:
	var out := Gen4Mail.new(data.id)
	out.type = paper - FIRST_ITEM if is_mail(paper) else 0
	out.writer = state.player_name
	out.gender = state.gender
	out.trainer_id = state.trainer_id
	for index: int in ICONS:
		if slot + index < state.party.size():
			out._draw_icon(data, index, state.party[slot + index])
	return out


func _draw_icon(data: GameData, index: int, mon: Dictionary) -> void:
	var species: int = int(mon["species"])
	var form: int = int(mon.get("form", 0))
	var egg: bool = bool(mon.get("egg", false))
	var icon: int = Gen4Pics.ICON_FIRST + Gen4Pics.icon_number(species, form, egg)
	if FORMS.has(icon):
		icon = int(FORMS[icon][0])
		forms |= form << index * FORM_BITS
		form = 0
	icons[index] = icon | Gen4Pics.icon_row(data, species, form, egg) << ICON_BITS


## A member of the Pokémon's icons and the palette it is shown in, or (-1, 0) for none. Diamond does not look at the form.
func icon_of(data: GameData, index: int) -> Vector2i:
	if icons[index] == NO_ICON:
		return Vector2i(-1, 0)
	var icon: int = icons[index] & (1 << ICON_BITS) - 1
	var row: int = icons[index] >> ICON_BITS
	if Gen4Layout.family(data.id) != &"diamond":
		var form: int = forms >> index * FORM_BITS & (1 << FORM_BITS) - 1
		for formed: int in FORMS:
			if form > 0 and FORMS[formed][0] == icon and FORMS[formed][2] == form:
				return Vector2i(formed, Gen4Pics.icon_row(data, FORMS[formed][1], form))
	return Vector2i(icon, row) if icon < NO_FORMS_FROM else Vector2i(Gen4Pics.ICON_FIRST, 0)


# The mailbox.


static func box(state: Gen4State) -> Array: ## Its twenty places.
	var out: Array = state.extra.get_or_add("mailbox", [])
	while out.size() < SLOTS:
		out.append("")
	return out


static func in_box(state: Gen4State, slot: int) -> Gen4Mail:
	return read(box(state)[slot])


static func count(state: Gen4State) -> int:
	return range(SLOTS).filter(func(slot: int) -> bool: return in_box(state, slot).valid()).size()


static func free_slot(state: Gen4State) -> int: ## -1 when the mailbox is full.
	for slot: int in SLOTS:
		if not in_box(state, slot).valid():
			return slot
	return -1


static func to_box(state: Gen4State, mon: Dictionary) -> bool: ## A Pokémon's letter, and the paper with it; false when the mailbox is full.
	var slot: int = free_slot(state)
	if slot < 0:
		return false
	box(state)[slot] = String(mon.get("mail", ""))
	take(mon)
	return true


static func from_box(state: Gen4State, slot: int, mon: Dictionary) -> void:
	give(mon, in_box(state, slot))
	box(state)[slot] = ""


static func give(mon: Dictionary, mail: Gen4Mail) -> void:
	mon["mail"] = mail.kept()
	mon["item"] = mail.item()


static func take(mon: Dictionary) -> void:
	mon["mail"] = ""
	mon["item"] = 0


# Letters the games have written themselves.


static func _written(data: GameData, paper: int, species: int, by: Array, lines: Array[Array]) -> Gen4Mail: ## `CreateKenyaMail`, [param by] a name, a gender and a number.
	var out := Gen4Mail.new(data.id)
	out.type = paper - FIRST_ITEM
	out.writer = by[0]
	out.gender = by[1]
	out.trainer_id = by[2]
	out._draw_icon(data, 0, {"species": species})
	for index: int in lines.size():
		out.sentences[index] = Gen4Sentence.create.callv(lines[index])
	return out


static func kenya(data: GameData, row: PackedByteArray, keeper: String) -> Gen4Mail: ## What the lent Spearow of the trade [param row] carries.
	return _written(data, row.decode_u32(60), row.decode_u32(0), [keeper, row.decode_u32(64), row.decode_u32(32) & 0xFF], KENYA)


static func welcome(data: GameData, state: Gen4State) -> void: ## The friend's letter in the PC of a new HeartGold game.
	var friend: int = 1 - state.gender
	var named: String = data.gen4_text(Gen4ScriptNames.BANKS[&"counterpart"][&"heartgold"])[friend]
	box(state)[0] = _written(data, AIR_MAIL, MARILL, [named, friend, 0], WELCOME).kept()
