class_name Gen5BattleShow
extends Gen5BattleHooks

## Makes the rows a battle shows one after the other, and words its messages: `[STD or SET, entry, arguments...]` (`battle_string.c`).

enum { STD = 1, SET = 2 } ## The bank of plain messages, and the one with a wording for each side.

const ON_ALLY_SIDE: Array[int] = [ ## Messages of [constant STD] whose next one is for the other side.
	0x7C, 0x7E, 0x80, 0x82, 0x84, 0x86, 0x88, 0x8A, 0x8C, 0x8E, 0x90, 0x92, 0x94, 0x96, 0x98, 0x9A, 0x9C, 0x9E, 0xA0, 0xA2, 0xA4, 0xA6, 0xA8, 0xAA, 0xAC,
	0xAE, 0xB0,
]
const OF_ONE: Array[int] = [0x414, 0x417, 0x14D, 0x471, 0x9, 0xC, 0x12, 0x15] ## Of [constant SET]: only the first Pokémon picks the wording.
const STAT_MOVED: Array[int] = [0x1B, 0x5A]
const STAT_STUCK: Array[int] = [0x99, 0xAE]
const RAISED_BY_ITEM: int = 0x3AA
const DEGREE: int = 21 ## From a stat's wordings to those for a sharper change.
const ITEM_USED_ON: int = 0x21
const TAG_TRAINER: int = 0
const TAG_SPECIES: int = 1
const POUND: int = 1
const TAG_NAME: int = 2
const TAG_TRUE_NAME: int = 12
const TAG_CLASS: int = 14
const MON_TAGS: Array[int] = [TAG_SPECIES, TAG_NAME, TAG_TRUE_NAME]
const TAG_BANKS: Dictionary = {3: &"type_names", 6: &"ability_names", 7: &"move_names", 9: &"item_names", 15: &"type_names"}

var rows: Array[Dictionary] = []
var events: Array[Dictionary] = [] ## What [method Gen5Battle.run] hands over.
var shown_hp: Dictionary = {}
var shown_abilities: Array[int] = [0, 0, 0, 0, 0, 0] ## The last one announced at each place, whoever stands there now: all the AI knows.

var _tags: Dictionary = {}


func put(kind: String, row: Dictionary = {}) -> void:
	row["kind"] = kind
	rows.append(row)


func reserve() -> int: ## A place for a row that what follows will decide.
	rows.append({})
	return rows.size() - 1


func fill(at: int, kind: String, row: Dictionary) -> void:
	row["kind"] = kind
	rows[at] = row


func say(text: Array) -> void: ## Nothing for an empty one.
	if not text.is_empty():
		rows.append(_message(text))


func say_with_sound(text: Array, sound: int) -> void:
	say(text)
	rows[-1]["sound"] = sound


func _message(text: Array) -> Dictionary:
	var entry: int = text[1]
	var with: Array = text.slice(2)
	if text[0] == STD:
		entry = _entry_for_side(entry, with)
	else:
		entry = _entry_for_mons(entry, with)
		if text[1] in STAT_MOVED or text[1] in STAT_STUCK or text[1] == RAISED_BY_ITEM:
			with.resize(2)
	return worded(&"battle_plain" if text[0] == STD else &"battle_sided", entry, with)


func _entry_for_side(entry: int, with: Array) -> int:
	if entry == ITEM_USED_ON:
		return entry if with[0] == 0 else entry + (2 if not clients[with[0]].trainer.is_empty() else 1)
	return entry + int(entry in ON_ALLY_SIDE and int(with[0]) & 1 != 0)


func _entry_for_mons(entry: int, with: Array) -> int:
	if entry in STAT_MOVED:
		return entry + clampi(int(with[2]) - 1, 0, 2) * DEGREE + (int(with[1]) - 1) * 3 + _wording(with[0])
	if entry == RAISED_BY_ITEM:
		return entry + clampi(int(with[3]) - 1, 0, 2) * DEGREE + (int(with[2]) - 1) * 3 + _wording(with[0])
	if entry in STAT_STUCK:
		return entry + (int(with[1]) - 1) * 3 + _wording(with[0])
	if with.is_empty():
		return entry
	if entry not in OF_ONE and _names_two(entry):
		var of: int = _wording(with[0])
		var other: int = _wording(with[1])
		return entry + (other if of == 0 else 1 + of * 2 + int(of == other))
	return entry + _wording(with[0])


func _wording(mon: int) -> int: ## 0 for the player's side, 1 for a wild Pokémon, 2 for another's.
	return 0 if side_of(mon) == 0 else 1 if type in [WILD, TUTORIAL] else 2


func _names_two(entry: int) -> bool:
	var count: int = 0
	for tag: Vector2i in _tags_of(data.gen4_names(&"battle_sided")[entry]):
		count += int(tag.x in MON_TAGS)
	return count == 2


func _tags_of(text: String) -> Array[Vector2i]: ## What each hole is for, and its number; one for a figure has the kind -1.
	if not _tags.has(text):
		var out: Array[Vector2i] = []
		for part: String in text.split("{STRVAR_").slice(1):
			var inside: String = part.left(part.find("}"))
			var values: PackedStringArray = inside.get_slice(" ", 1).split(",")
			out.append(Vector2i(-1 if inside.begins_with("2") else int(values[0]), int(values[1])))
		_tags[text] = out
	return _tags[text]


## Of one of [constant Gen5Records.BANKS], with its holes filled.
func worded(bank: StringName, entry: int, with: Array, true_names: bool = false) -> Dictionary:
	var text: String = data.gen4_names(bank)[entry]
	var words: Dictionary = {}
	var tags: Array[Vector2i] = _tags_of(text)
	for tag: Vector2i in tags:
		var classes: int = 0 ## A trainer's name takes the same argument as the class before it.
		for other: Vector2i in tags:
			classes += int(other.x == TAG_CLASS and other.y < tag.y)
		var at: int = tag.y - classes
		words[tag.y] = _word(TAG_TRUE_NAME if true_names and tag.x == TAG_NAME else tag.x, with[at] if at < with.size() else 0)
	return {"kind": "message", "text": Gen4Text.filled(text, words), "bank": Gen5Records.bank_number(data.id, bank), "entry": entry}


func _word(tag: int, value: int) -> String:
	match tag:
		-1:
			return str(value)
		TAG_TRAINER:
			return trainer_name(value)
		TAG_CLASS:
			var kinds: PackedStringArray = data.gen4_names(&"trainer_classes")
			var kind: int = clients[value].trainer.get("class", 0)
			return kinds[kind] if kind < kinds.size() else str(clients[value].trainer["class_name"])
		TAG_SPECIES:
			return Gen4Records.species_name(data, int(mons[value].shown()["species"]))
		TAG_NAME:
			return str(mons[value].shown()["nickname"])
		TAG_TRUE_NAME:
			return str(mons[value].record["nickname"])
	return Gen5Records.word(data, TAG_BANKS[tag], value) if TAG_BANKS.has(tag) else ""


func trainer_name(client: int) -> String:
	return str(setup.get("player_name", "")) if client == 0 else str(clients[client].trainer.get("name", ""))


func say_move(mon: int, number: int) -> void:
	var own: bool = number * 3 >= data.gen4_names(&"battle_moves").size() ## A mod's, said as the first move is.
	var row: Dictionary = worded(&"battle_moves", (POUND if own else number) * 3 + _wording(mon), [mon])
	if own:
		var text: String = row["text"]
		var pound: String = data.move(POUND)["name"]
		var at: int = text.rfind(pound)
		row["text"] = text.left(at) + str(data.move(number)["name"]) + text.substr(at + pound.length())
	rows.append(row)


func look(mon: Gen5Battler) -> Dictionary: ## What the screen needs to draw one.
	var seen: Dictionary = mon.shown()
	var disguised: bool = not mon.disguise.is_empty()
	return {
		"number": mon.id, "species": int(seen["species"]), "form": int(seen["form"]) if disguised else mon.form, "shiny": Gen5Mon.is_shiny(seen),
		"gender": Gen5Mon.gender(data, seen) if disguised else mon.gender, "personality": int(seen["personality"]), "nickname": str(seen["nickname"]),
		"ball": Gen5Mon.ball_of(data, seen), "slot": mon.id % PARTY_SIZE, "transformed": mon.transformed, "substitute": mon.substitute != 0,
		"hidden": mon.is_hidden(), "weak": is_weak(mon),
	}


static func is_weak(mon: Gen5Battler) -> bool:
	return mon.hp * 48 / mon.max_hp <= 9 and mon.hp != 0


func panel(mon: Gen5Battler) -> Dictionary: ## What its gauge says.
	var seen: Dictionary = mon.shown()
	var base: int = Gen5Mon.exp_for_level(data, mon.species, mon.level)
	return {
		"number": mon.id, "name": str(seen["nickname"]), "species": int(seen["species"]), "level": mon.level, "hp": mon.hp, "max": mon.max_hp,
		"gender": Gen5Mon.gender(data, seen), "condition": gauge_status(mon), "exp": mon.experience - base,
		"exp_next": maxi(1, Gen5Mon.exp_for_level(data, mon.species, mini(100, mon.level + 1)) - base), "caught": has_caught(int(seen["species"])),
	}


static func gauge_status(mon: Gen5Battler) -> int: ## Its ailment, one past the last for a poison that worsens.
	return POISON + 1 if Gen5Condition.is_toxic(mon.conditions[POISON]) else mon.status()


func has_caught(species: int) -> bool:
	return species in (setup.get("caught", []) as Array)


func show_hp(mon: Gen5Battler) -> void:
	if is_out(mon.id) and int(shown_hp.get(mon.id, -1)) != mon.hp:
		put("hp", _hp_row(mon))


func _hp_row(mon: Gen5Battler) -> Dictionary:
	var from: int = shown_hp.get(mon.id, mon.max_hp)
	shown_hp[mon.id] = mon.hp
	return {"battler": place_held(mon.id), "number": mon.id, "from": from, "to": mon.hp, "max": mon.max_hp}


func show_hit(hit: Array[Gen5Battler], strength: int, number: int) -> void: ## Everyone hit at once; [param strength] 1, 2 for a weak point, 3 for the contrary.
	put("hit", {"targets": hit.map(_hp_row), "strength": strength, "move": number})


func show_effect(effect: int, from: int = NOWHERE, to: int = NOWHERE) -> void:
	put("effect", {"effect": effect, "from": from, "to": to})


func reveal_ability(mon: Gen5Battler) -> void:
	if place_held(mon.id) != NOWHERE:
		shown_abilities[place_held(mon.id)] = mon.ability


func forget_ability(place: int) -> void: ## Of one that falls; but for a single battle, the console empties the entry of another place.
	if style != SINGLE:
		place += 2
	if place < shown_abilities.size():
		shown_abilities[place] = 0


func show_ability(mon: Gen5Battler, on: bool) -> void:
	if on:
		reveal_ability(mon)
	put("ability", {"battler": place_held(mon.id), "number": mon.id, "ability": mon.ability, "on": on})


func show_item(mon: Gen5Battler) -> void:
	put("item_used", {"battler": place_held(mon.id), "number": mon.id, "item": mon.item})


func show_status(mon: Gen5Battler) -> void:
	if is_out(mon.id):
		put("status", {"battler": place_held(mon.id), "number": mon.id, "condition": gauge_status(mon)})


func balls(client: int) -> Array[int]: ## As the gauge at a battle's start has them: 0 none, 1 well, 2 fainted, 3 ailing.
	var out: Array[int] = [0, 0, 0, 0, 0, 0]
	for slot: int in clients[client].party.size():
		var mon: Gen5Battler = clients[client].party[slot]
		out[slot] = 2 if not mon.can_battle() else 3 if mon.status() != 0 else 1
	return out
