class_name Gen5SaveEditor
extends Gen4SaveEditor
## A Generation 5 slot for the same screen, over [Gen5State] and [Gen5Mon]'s records.

const UNOVA: Dictionary = { ## Badges by bit.
	&"black": ["Trio", "Basic", "Insect", "Bolt", "Quake", "Jet", "Freeze", "Legend"],
	&"black2": ["Basic", "Toxic", "Insect", "Bolt", "Quake", "Jet", "Legend", "Wave"],
}
const OF_THE_ZONE: Array[String] = ["people", "pair", "play", "player", "surface", "gimmick"]


func _state() -> Gen4State:
	return Gen5State.from_dict(save.gen4)


func _badges() -> Array:
	return UNOVA[&"black2" if Gen5Layout.family(data.id) == Gen5Layout.SECOND else &"black"]


func box_name(index: int) -> String:
	return Gen5Storage.called(data, state)[index]


func _most_money() -> int:
	return Gen5State.MOST_MONEY


func most_coins() -> int: ## Unova has no Game Corner.
	return 0


func _forms(species: int) -> int: ## Those that no held item, move or season decides.
	return 1 if species in [Gen4Mon.ARCEUS, Gen4Mon.GIRATINA, Gen5Mon.GENESECT, Gen5Mon.KELDEO] else int(data.species(species).get("forms", 1))


func _set_form(mon: Dictionary, form: int) -> Dictionary:
	if int(mon["species"]) == Gen5Mon.KYUREM:
		Gen5Mon.set_kyurem_form(data, mon, form)
		return _settled(mon)
	return super(mon, form)


func _settled(mon: Dictionary) -> Dictionary: ## The ability is a bit of the personality, or hidden.
	Gen5Mon.update_held_form(data, mon)
	Gen5Mon.update_moves_form(data, mon)
	Gen5Mon.calculate_ability(data, mon)
	if mon.has("gender"):
		mon["gender"] = Gen5Mon.gender(data, mon)
	return _recalculated(mon)


func _set_ability(mon: Dictionary, index: int) -> Dictionary:
	mon["hidden_ability"] = false
	return _reshape(mon, {"ability_num": index})


func _reshape(mon: Dictionary, wanted: Dictionary) -> Dictionary: ## The nature stands apart from the personality.
	if wanted.has("nature"):
		mon["nature"] = int(wanted["nature"])
		return _recalculated(mon)
	var gender: int = int(wanted.get("gender", Gen5Mon.gender(data, mon)))
	var shine: Gen5Mon.Shiny = Gen5Mon.Shiny.ALWAYS if bool(wanted.get("shiny", Gen5Mon.is_shiny(mon))) else Gen5Mon.Shiny.NEVER
	var made: int = Gen5Mon.make_personality(data, int(mon["species"]), int(mon["form"]), int(mon["ot_id"]), state.random,
			{"gender": gender, "shiny": shine, "ability_num": int(wanted.get("ability_num", mon["ability_num"]))})
	if Gen5Mon.gender_of(data, int(mon["species"]), made) != gender:
		return _refuse("this species cannot be that")
	mon["personality"] = made
	return _settled(mon)


func _met(species: int, level: int, label: int, date: Array) -> Dictionary:
	var mon: Dictionary = Gen5Mon.create(data, species, level, state.random)
	Gen5Mon.set_catch_data(data, mon, state.owner(), Gen4Mon.POKE_BALL, label, 0, date)
	return mon


func _enter(species: int, caught: bool, personality: int = -1) -> void:
	var dex := Gen5Dex.new(data.gen4_files(), state)
	var mon: Dictionary = {"species": species, "personality": personality if personality >= 0 else 0xFF}
	if caught:
		dex.take(mon)
	else:
		dex.meet(mon)


func _matrix(number: int) -> Gen4Matrix:
	return Gen5Matrix.parse(data.gen4_files().member(&"map_matrix", number))


func _leave_map() -> void:
	for key: String in OF_THE_ZONE:
		(state.extra.get("field", {}) as Dictionary).erase(key)
