class_name Gen5Dex
extends RefCounted
## What the Pokédex holds, over [member Gen4State.dex_seen] and [member Gen4State.dex_caught]. `extra.dex`
## keeps the rest: `obtained`, `national`, `habitats`, `mode` and `last`, where its list was left, `spinda`,
## the personality of the first, and in `met` a row for each species with the numbers of [enum Row].

enum Mode { REGIONAL, NATIONAL, HABITAT }
enum Row { KINDS, FORMS, SHINY_FORMS, SHOWN_KIND, SHOWN_FORM, LANGUAGES } ## The first three and the last have a bit for each.
enum Kind { MALE, FEMALE, SHINY_MALE, SHINY_FEMALE }

const LAST: int = 649
const NOWHERE: int = 999
const SPINDA: int = 327
const GENDERLESS: int = 255
const RATIO_AT: int = 18
const LANGUAGES: Array[int] = [1, 2, 3, 4, 5, 7, 8] ## Japanese, English, French, Italian, German, Spanish and Korean
const LAST_IN_LANGUAGES: int = 493
const FORMS: Dictionary[int, int] = { ## Species whose forms are told apart, and how many there are.
	201: 28, 386: 4, 492: 2, 487: 2, 479: 6, 422: 2, 423: 2, 412: 3, 413: 3, 351: 4, 421: 2, 585: 4, 586: 4, 648: 2, 555: 2, 550: 2,
}
const LATER_FORMS: Dictionary[int, int] = {646: 3, 647: 2, 642: 2, 641: 2, 645: 2}
const CHANGING: Array[int] = [351, 421, 555, 648] ## In battle: who has met one of their forms has met them all.

var files: Gen4Files
var state: Gen4State
var family: StringName
var _regional: Array[int] = []


func _init(from: Gen4Files, saved: Gen4State) -> void:
	files = from
	state = saved
	family = Gen5Layout.family(state.game)


func has(number: int, caught: bool) -> bool:
	return (state.dex_caught if caught else state.dex_seen).has(number)


func national() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(1, LAST + 1) + files.added)
	return out


func knows(species: int) -> bool:
	return species > 0 and species <= LAST or species in files.added


func regional() -> Array[int]: ## In the order of the region's own numbers.
	if _regional.is_empty():
		var numbers: PackedByteArray = files.member(&"personal", files.count(&"personal") - 1)
		var places: Dictionary[int, int] = {}
		for species: int in range(1, mini(LAST + 1, numbers.size() / 2)):
			if numbers.decode_u16(species * 2) != NOWHERE:
				places[species] = numbers.decode_u16(species * 2)
		_regional.assign(places.keys())
		_regional.sort_custom(func(one: int, other: int) -> bool: return places[one] < places[other])
	return _regional


func place(species: int) -> int: ## Its number in the region, -1 for none.
	var numbers: PackedByteArray = files.member(&"personal", files.count(&"personal") - 1)
	var number: int = numbers.decode_u16(species * 2) if species * 2 + 1 < numbers.size() else NOWHERE
	return -1 if number == NOWHERE else number


func see(species: int) -> void: ## One that nobody has looked at.
	meet({"species": species, "personality": 0xFF})


func own(species: int) -> void:
	take({"species": species, "personality": 0xFF})


func meet(mon: Dictionary) -> void: ## `PokemonDex_RegistPkm`
	var species: int = mon["species"]
	if bool(mon.get("egg", false)) or not knows(species):
		return
	var gender: int = _gender(mon)
	var shiny: bool = bool(mon["shiny"]) if mon.has("shiny") else mon.has("ot_id") and Gen4Mon.is_shiny(mon)
	var kind: int = int(gender == Gen4Mon.GENDER_FEMALE) | int(shiny) << 1
	var row: Array = _row(species)
	if not state.dex_seen.has(species):
		row[Row.SHOWN_KIND] = kind
		row[Row.SHOWN_FORM] = int(mon.get("form", 0)) if int(mon.get("form", 0)) < forms(species) else 0
	if species == SPINDA and spinda() == 0:
		record()["spinda"] = int(mon.get("personality", 0))
	row[Row.KINDS] |= 1 << kind
	row[Row.SHINY_FORMS if shiny else Row.FORMS] |= (1 << forms(species)) - 1 if species in CHANGING else 1 << int(mon.get("form", 0))
	state.dex_seen[species] = true


func take(mon: Dictionary) -> void: ## `PokemonDex_AddPkm`: caught, hatched, evolved, traded for or given.
	if bool(mon.get("egg", false)) or not knows(int(mon["species"])):
		return
	meet(mon)
	var species: int = mon["species"]
	var language: int = LANGUAGES.find(int(mon.get("language", 0)))
	if language >= 0 and species <= LAST_IN_LANGUAGES:
		_row(species)[Row.LANGUAGES] |= 1 << language
	state.dex_caught[species] = true


func record() -> Dictionary:
	return state.extra.get_or_add("dex", {})


func _row(species: int) -> Array:
	return (record().get_or_add("met", {}) as Dictionary).get_or_add(species, [0, 0, 0, 0, 0, 0])


func _gender(mon: Dictionary) -> int:
	if mon.has("gender"):
		return mon["gender"]
	var share: int = ratio(int(mon["species"]))
	if share == GENDERLESS:
		return Gen4Mon.GENDERLESS
	return Gen4Mon.GENDER_FEMALE if share == GENDERLESS - 1 or int(mon.get("personality", 0)) & 0xFF < share else Gen4Mon.GENDER_MALE


func ratio(species: int) -> int: ## Of the genders, as [constant GENDERLESS], 254 for females only and 0 for males only.
	var numbers: PackedByteArray = files.member(&"personal", species)
	return numbers[RATIO_AT] if numbers.size() > RATIO_AT else GENDERLESS


func forms(species: int) -> int:
	var later: int = LATER_FORMS.get(species, 1) if family == Gen5Layout.SECOND else 1
	return FORMS.get(species, later)


func entry_of(species: int, form: int) -> int: ## Where a form is in what the Pokédex says of each: the species first, then their other forms.
	var links: PackedByteArray = files.unpacked(&"zukan_data", 0)
	var at: int = species
	for step: int in form:
		at = links.decode_u16(at * 2)
	return at if at != 0 else species


func shown(species: int) -> Dictionary: ## `PokemonDex_GetShownSexRareForm`: `{species, gender, shiny, form, personality}`, as [Gen5Pics] asks for one.
	var row: Array = _row(species)
	return variant(species, row[Row.SHOWN_KIND], row[Row.SHOWN_FORM])


func variant(species: int, kind: int, form: int) -> Dictionary:
	var gender: int = Gen4Mon.GENDER_FEMALE if kind & 1 != 0 else Gen4Mon.GENDER_MALE
	if _gender({"species": species}) == Gen4Mon.GENDERLESS:
		gender = Gen4Mon.GENDERLESS
	return {"species": species, "gender": gender, "shiny": kind >= Kind.SHINY_MALE, "form": form, "personality": spinda() if species == SPINDA else 0}


func show(species: int, kind: int, form: int) -> void: ## What stands for the species from now on.
	_row(species)[Row.SHOWN_KIND] = kind
	_row(species)[Row.SHOWN_FORM] = form


func has_met(species: int, kind: int, form: int) -> bool: ## `PokemonDex_HasSeenVariant`: forms are told apart, or else the genders.
	var row: Array = _row(species)
	if forms(species) > 1:
		return row[Row.SHINY_FORMS if kind >= Kind.SHINY_MALE else Row.FORMS] >> form & 1 != 0
	return row[Row.KINDS] >> kind & 1 != 0


func has_language(species: int, language: int) -> bool:
	return language in LANGUAGES and int(_row(species)[Row.LANGUAGES]) >> LANGUAGES.find(language) & 1 != 0


func mode() -> Mode:
	return int(record().get("mode", Mode.REGIONAL)) as Mode


func set_mode(to: Mode) -> void:
	record()["mode"] = to


func has_habitats() -> bool:
	return bool(record().get("habitats", false))


func last() -> int: ## The species that the list was left on, 0 before.
	return int(record().get("last", 0))


func set_last(species: int) -> void:
	record()["last"] = species


func spinda() -> int:
	return int(record().get("spinda", 0))


func count(caught: bool) -> int:
	return (state.dex_caught if caught else state.dex_seen).size()


func total(list: Array[int], caught: bool) -> int:
	return list.filter(func(species: int) -> bool: return has(species, caught)).size()
