class_name Gen4PokedexRecords
extends RefCounted

## `pokedex.c`: the one place where a Pokémon that is met or caught enters the state. Beside the two lists of
## [Gen4State], `extra.dex` keeps how each species was met: `genders` (bit 0 is set for one first met as a
## female, bit 1 for the last), `met_forms` (in the order they were met), `spinda` (the personality of the
## first), `met_languages` (a bit for each of [constant LANGUAGES]) and `letters`, the Unown whose shapes the
## scripts ask for: those met in Sinnoh, those caught in Johto.

const NONE: int = -1
const UNOWN: int = 201
const SPINDA: int = 327
const PICHU: int = 172
const SPIKY_EARED: int = 2 ## Johto counts a male Pichu, a female one and this one as three forms.
const ENGLISH: int = 2
const LANGUAGES: Array[int] = [1, 2, 3, 5, 4, 7] ## `pokedex_language.c`: Japanese, English, French, German, Italian, Spanish.
const CAUGHT_SPECIES: Dictionary[StringName, int] = {&"diamond": 22, &"platinum": 22, &"heartgold": 21} ## `TRAINER_SCORE_EVENT_CAUGHT_SPECIES`
const FORMS: Array[int] = [201, 386, 412, 413, 422, 423] ## Species whose forms are told apart.
const LATER_FORMS: Dictionary[StringName, Array] = {&"diamond": [], &"platinum": [479, 487, 492], &"heartgold": [479, 487, 492, 172]}


static func meet(data: GameData, state: Gen4State, mon: Dictionary) -> void: ## `Pokedex_Encounter`
	var species: int = int(mon.get("species", 0))
	if species <= 0 or species > Gen4FieldRecords.SPECIES:
		return
	_note_gender(data, state, mon)
	if species == SPINDA and not state.dex_seen.has(species):
		_kept(state)["spinda"] = int(mon.get("personality", 0))
	if has_forms(data.id, species):
		_add(_kept(state).get_or_add("met_forms", {}).get_or_add(species, []), _counted(data, mon))
	if species == UNOWN and Gen4Layout.family(data.id) != &"heartgold":
		_add(_kept(state).get_or_add("letters", []), int(mon.get("form", 0)))
	state.dex_seen[species] = true


static func own(data: GameData, state: Gen4State, mon: Dictionary) -> void: ## `SaveData_UpdateCatchRecords`: caught, hatched, traded for or given.
	var species: int = int(mon.get("species", 0))
	if bool(mon.get("egg", false)) or species <= 0 or species > Gen4FieldRecords.SPECIES:
		return
	var family: StringName = Gen4Layout.family(data.id)
	if not state.dex_caught.has(species):
		Gen4FieldRecords.score(state, family, CAUGHT_SPECIES[family])
	meet(data, state, mon)
	var language: int = int(mon.get("language", ENGLISH))
	if language in LANGUAGES:
		var met: Dictionary = _kept(state).get_or_add("met_languages", {})
		met[species] = int(met.get(species, 0)) | 1 << LANGUAGES.find(language)
	if family == &"heartgold":
		if species == UNOWN:
			_add(_kept(state).get_or_add("letters", []), int(mon.get("form", 0)))
		if language != ENGLISH:
			_kept(state)["languages"] = true
	else:
		Gen4PoketchRecord.remember(state, mon)
	state.dex_caught[species] = true


static func _kept(state: Gen4State) -> Dictionary:
	return state.extra.get_or_add("dex", {"obtained": false, "national": false})


static func _asked(state: Gen4State) -> Dictionary: ## The same, without making one.
	return state.extra.get("dex", {})


static func _counted(data: GameData, mon: Dictionary) -> int: ## `Pokedex_TryAppendSeenForm`
	var form: int = int(mon.get("form", 0))
	if int(mon["species"]) != PICHU:
		return form
	return SPIKY_EARED if form > 0 else int(Gen4Mon.gender_of(data, PICHU, int(mon.get("personality", 0xFF))) == Gen4Mon.GENDER_FEMALE)


static func _add(order: Array, form: int) -> void:
	if form not in order:
		order.append(form)


static func _note_gender(data: GameData, state: Gen4State, mon: Dictionary) -> void:
	var species: int = int(mon["species"])
	var genders: Dictionary = _kept(state).get_or_add("genders", {})
	var female: int = int(Gen4Mon.gender_of(data, species, int(mon.get("personality", 0xFF))) == Gen4Mon.GENDER_FEMALE)
	if not state.dex_seen.has(species) or not genders.has(species):
		genders[species] = female * 3
	elif int(genders[species]) & 1 != female:
		genders[species] = int(genders[species]) & 1 | female << 1


static func gender(data: GameData, state: Gen4State, species: int, second: bool = false) -> int: ## `Pokedex_DisplayedGender`, -1 where there is no [param second] one.
	if int(data.species(species).get("gender_ratio", 255)) == 255:
		return NONE if second else Gen4Mon.GENDERLESS
	var usual: int = int(Gen4Mon.gender_of(data, species, 0xFF) == Gen4Mon.GENDER_FEMALE) * 3
	var bits: int = int(_asked(state).get("genders", {}).get(species, usual))
	var first: int = Gen4Mon.GENDER_FEMALE if bits & 1 != 0 else Gen4Mon.GENDER_MALE
	var last: int = Gen4Mon.GENDER_FEMALE if bits & 2 != 0 else Gen4Mon.GENDER_MALE
	if second:
		return last if last != first else NONE
	return first


static func has_forms(id: StringName, species: int) -> bool:
	return species in FORMS or species in LATER_FORMS[Gen4Layout.family(id)]


static func forms(id: StringName, state: Gen4State, species: int) -> Array[int]: ## In the order they were met; one for a species without any.
	var out: Array[int] = []
	if has_forms(id, species):
		out.assign(_asked(state).get("met_forms", {}).get(species, []))
	return out if not out.is_empty() else [0] as Array[int]


static func drawn(species: int, form: int) -> int: ## The form of the picture that stands for one of [method forms].
	return int(form == SPIKY_EARED) if species == PICHU else form


static func first_form(id: StringName, state: Gen4State, species: int) -> int: ## The one drawn wherever only one is.
	return drawn(species, forms(id, state, species)[0])


static func spinda(state: Gen4State) -> int:
	return int(_asked(state).get("spinda", 0))


static func has_language(state: Gen4State, species: int, language: int) -> bool: ## `Pokedex_IsLanguageObtained`, once the entries of others can be read.
	return bool(_asked(state).get("languages", false)) and int(_asked(state).get("met_languages", {}).get(species, 0)) >> LANGUAGES.find(language) & 1 != 0


static func shows_forms(state: Gen4State) -> bool: ## `Pokedex_CanDetectForms`
	return bool(_asked(state).get("forms", false))


static func is_obtained(state: Gen4State) -> bool:
	return bool(_asked(state).get("obtained", false))


static func is_national(state: Gen4State) -> bool:
	return bool(_asked(state).get("national", false))
