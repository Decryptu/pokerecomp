class_name Gen5PokedexLooks
extends RefCounted

## Every look of a species that was seen (`PokedexDetailForm_GatherEntries`): its forms, or its genders, each in
## its own colours and in the rare ones. The one the Pokédex shows of it is [member shown].

enum Name { SPECIES, GENDER, FORM }
const NORMAL: Array[int] = [Gen5Dex.Kind.MALE, Gen5Dex.Kind.SHINY_MALE]
const BOTH: Array[int] = [Gen5Dex.Kind.MALE, Gen5Dex.Kind.SHINY_MALE, Gen5Dex.Kind.FEMALE, Gen5Dex.Kind.SHINY_FEMALE]
const ALWAYS_FEMALE: Array[int] = [Gen5Dex.Kind.FEMALE, Gen5Dex.Kind.SHINY_FEMALE]
const FEMALE_RATIO: int = 254
const GENDER_LINE: int = 114
const RARE_LINE: int = 188
const FORM_BANK: Array[int] = [244, 450]

var species: int
var looks: Array[Vector2i] = [] ## A [enum Gen5Dex.Kind] and a form each.
var shown: int = 0
var named: Name


func _init(dex: Gen5Dex, of: int) -> void:
	species = of
	var now: Dictionary = dex.shown(species)
	var own := Vector2i(int(now["gender"] == Gen4Mon.GENDER_FEMALE) | int(now["shiny"]) << 1, int(now["form"]))
	var kinds: Array[int] = _kinds(dex, now["gender"])
	var several: bool = dex.forms(species) > 1
	named = Name.FORM if several else Name.SPECIES if now["gender"] == Gen4Mon.GENDERLESS else Name.GENDER
	for form: int in dex.forms(species):
		var listed: Array[bool] = [false, false]
		for kind: int in kinds:
			var look := Vector2i(kind, form)
			var rare: int = kind >> 1
			if several and listed[rare]:
				continue
			if several and look != own and own == Vector2i(own.x & 1 | rare << 1, form): # The gender that is shown stands for it.
				continue
			if look == own or dex.has_met(species, kind, form):
				listed[rare] = true
				if look == own:
					shown = looks.size()
				looks.append(look)


func _kinds(dex: Gen5Dex, gender: int) -> Array[int]:
	if gender == Gen4Mon.GENDERLESS:
		return NORMAL
	match dex.ratio(species):
		0:
			return NORMAL
		FEMALE_RATIO:
			return ALWAYS_FEMALE
	return BOTH


func size() -> int:
	return looks.size()


func rare(index: int) -> bool:
	return looks[index].x >= Gen5Dex.Kind.SHINY_MALE


func rares() -> int:
	return range(size()).filter(rare).size()


func names() -> int: ## How many without counting colours.
	if named == Name.SPECIES:
		return 1
	var out: Dictionary[int, bool] = {}
	for look: Vector2i in looks:
		out[look.y if named == Name.FORM else look.x & 1] = true
	return out.size()


func lines(index: int, data: GameData, dex: Gen5Dex, texts: PackedStringArray) -> PackedStringArray: ## What it is called, and whether it is rare.
	var out := PackedStringArray()
	match named:
		Name.SPECIES:
			out.append(data.species(species)["name"])
		Name.GENDER:
			out.append(texts[GENDER_LINE + (looks[index].x & 1)])
		Name.FORM:
			out.append(data.gen4_text(FORM_BANK[int(dex.family == Gen5Layout.SECOND)])[dex.entry_of(species, looks[index].y)])
	if rare(index):
		out.append(texts[RARE_LINE + int(dex.family == Gen5Layout.SECOND)])
	return out
