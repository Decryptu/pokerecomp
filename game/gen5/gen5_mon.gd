class_name Gen5Mon
extends Gen4Mon

## A Generation 5 Pokémon: [Gen4Mon]'s record and rules with a `nature` of its own, `hidden_ability` and `of_n` ("N's Pokémon").

enum Shiny { RANDOM, NEVER, ALWAYS }

const DREAM_BALL_ITEM: int = 576
const DREAM_BALL: int = 25
const HATCHED_FRIENDSHIP: int = 120
const DEERLING: int = 585
const SAWSBUCK: int = 586
const THERIANS: Array[int] = [641, 642, 645] ## Tornadus, Thundurus and Landorus.
const RESHIRAM: int = 643
const ZEKROM: int = 644
const KYUREM: int = 646
const KELDEO: int = 647
const GENESECT: int = 649
const SECRET_SWORD: int = 548
const DRIVES: Array[int] = [116, 117, 118, 119] ## Douse, Shock, Burn and Chill, for Genesect's forms from 1.
const KYUREM_MOVES: Array[Array] = [[184, 558, 559], [549, 554, 553]] ## By form: Scary Face, Fusion Flare, Fusion Bolt; Glaciate, Ice Burn, Freeze Shock.
const SKY_HOURS: Array[Array] = [[5, 20], [4, 21], [6, 20], [7, 19]] ## Morning's start and night's, by season.
const N_ID: int = 2
const N_IVS: int = 30
const FRIENDSHIP_ROWS: Dictionary = {Friendship.LEVEL_UP: 0, Friendship.BEAT_LEADER: 2, Friendship.WALK_CYCLE: 3, Friendship.BATTLE_FAINT: 4,
	Friendship.BATTLE_FAINT_STRONG: 5, Friendship.CONTEST_WIN: 6, Friendship.LEARN_TMHM: 7} ## Of the cartridge's changes; poison costs nothing outside battles.
const OWN_NATURES: Dictionary = {586: [RESHIRAM, 13], 587: [ZEKROM, 10]} ## N's last battle of Black and White.
const EVOLUTION_PLACES: Array[int] = [Evolve.ICE_ROCK, Evolve.MOSS_ROCK, Evolve.MAGNETIC_FIELD, Evolve.MAGNETIC_FIELD, Evolve.MAGNETIC_FIELD]


static func create(data: GameData, species: int, level: int, random: Gen3Random, options: Dictionary = {}) -> Dictionary:
	var own := {"ot_id": int(options.get("ot_id", 0)), "nature": 0, "hidden_ability": false, "of_n": false}
	if options.has("personality"):
		own["personality"] = int(options["personality"])
	elif options.has("gender") or options.has("shiny") or options.has("ability_num"):
		own["personality"] = make_personality(data, species, int(options.get("form", 0)), int(own["ot_id"]), random, options)
	else:
		own["personality"] = _long(random)
	if bool(options.get("no_shiny", false)): # Its owner gives way.
		own["ot_id"] = int(own["personality"]) + 1 & 0xFFFFFFFF
		while shiny_pair(int(own["ot_id"]), int(own["personality"])):
			own["ot_id"] = int(own["ot_id"]) + 1 & 0xFFFFFFFF
	own["ivs"] = Array(options["ivs"]).duplicate() if options.has("ivs") else _draw_ivs(random, int(options.get("iv", 32)))
	own["nature"] = _below(random, NATURES)
	if options.has("nature"):
		own["nature"] = int(options["nature"])
	var out: Dictionary = _made(data, species, level, own, options)
	if bool(options.get("hidden_ability", false)):
		give_hidden_ability(data, out)
	return out


static func _long(random: Gen3Random) -> int:
	return (random as Gen5Random).draw() if random is Gen5Random else random_long(random)


static func _below(random: Gen3Random, limit: int) -> int:
	return (random as Gen5Random).below(limit) if random is Gen5Random else random.next() % limit


static func _draw_ivs(random: Gen3Random, fixed: int) -> Array: # The specials before the Speed.
	if fixed < 32:
		return _roll_ivs(random, fixed)
	var out: Array = [0, 0, 0, 0, 0, 0]
	for stat: int in [0, 1, 2, 4, 5, 3]:
		out[stat] = _below(random, 32)
	return out


## `PML_GenPID`. [param wanted] may have `gender`, `shiny` and `ability_num`, either when absent.
static func make_personality(data: GameData, species: int, form: int, ot_id: int, random: Gen3Random, wanted: Dictionary) -> int:
	var out: int = _long(random)
	var ratio: int = int(record(data, species, form).get("gender_ratio", 255))
	if wanted.has("gender"):
		out = out & ~0xFF | _gender_byte(random, ratio, int(wanted["gender"]))
	match int(wanted.get("shiny", Shiny.RANDOM)):
		Shiny.ALWAYS:
			out = out & 0xFF | ((ot_id >> 16 ^ ot_id ^ out & 0xFF) & 0xFFFF) << 16
		Shiny.NEVER when shiny_pair(ot_id, out):
			out ^= 0x10000000
	return _with_ability_bit(out, int(wanted["ability_num"])) if wanted.has("ability_num") else out ^ 1 << GEN5_ABILITY_BIT


static func _with_ability_bit(personality: int, slot: int) -> int:
	return personality & ~(1 << GEN5_ABILITY_BIT) | (slot & 1) << GEN5_ABILITY_BIT


static func _gender_byte(random: Gen3Random, ratio: int, wanted: int) -> int:
	if ratio in [0, 254, 255]:
		return 8
	return ratio + _below(random, 254 - ratio) if wanted == 0 else _below(random, ratio - 1) + 1


## `makeSpecialPID`, for gifts of the script: nothing is drawn.
static func special_personality(data: GameData, species: int, form: int, ot_id: int, wanted_gender: int, slot: int, shiny: bool = false) -> int:
	var ratio: int = int(record(data, species, form).get("gender_ratio", 255))
	var fixed: bool = ratio in [0, 254, 255]
	var owner: int = (ot_id >> 16 ^ ot_id) & 0xFFFF
	if shiny:
		var low: int = 8 if fixed else ratio if wanted_gender == 0 else ratio - 1
		return _with_ability_bit(low | (owner ^ low) << 16, slot)
	var out: int = _with_ability_bit((owner & 0xFF00 ^ 0xFF00) << 16, slot)
	return out if fixed else (out | ratio) - int(wanted_gender == 1)


## `FieldEncounter_GenPID`, [param rolls] times or until it shines: the Shiny Charm and a Pass Power give more than one.
static func wild_personality(data: GameData, species: int, form: int, ot_id: int, random: Gen3Random, wanted: Dictionary = {}, rolls: int = 1) -> int:
	var out: int = 0
	for turn: int in rolls:
		out = make_personality(data, species, form, ot_id, random, wanted)
		if int(wanted.get("shiny", Shiny.RANDOM)) == Shiny.RANDOM:
			out = out & 0x7FFFFFFF | ((ot_id >> 16 ^ ot_id ^ out) & 1) << 31
		if shiny_pair(ot_id, out):
			break
	return out


static func of_n(data: GameData, species: int, level: int, own_nature: int, wanted_gender: int, slot: int, random: Gen3Random) -> Dictionary:
	return create(data, species, level, random, {
		"personality": special_personality(data, species, 0, N_ID, wanted_gender, slot % 2), "ot_id": N_ID, "iv": N_IVS, "nature": own_nature,
		"hidden_ability": slot > 1, "friendship": MAX_FRIENDSHIP}).merged({"of_n": true}, true)


static func give_hidden_ability(data: GameData, mon: Dictionary) -> void: ## `PokemonParty_SetHiddenAbil`: a species with none keeps its own.
	mon["hidden_ability"] = int(record(data, int(mon["species"]), int(mon.get("form", 0))).get("hidden_ability", 0)) != 0
	calculate_ability(data, mon)


static func hidden_power_type(mon: Dictionary) -> int:
	return _iv_bits(mon, func(iv: int) -> bool: return iv & 1 != 0) * 15 / 63 + 1


static func hidden_power(mon: Dictionary) -> int:
	return _iv_bits(mon, func(iv: int) -> bool: return iv & 3 > 1) * 40 / 63 + 30


static func _iv_bits(mon: Dictionary, counts: Callable) -> int:
	var out: int = 0
	for stat: int in 6:
		out |= int(counts.call(int(mon["ivs"][stat]))) << stat
	return out


static func types(data: GameData, mon: Dictionary) -> Array: ## Whole numbers, which the cache's records do not hold.
	return super(data, mon).map(func(type: Variant) -> int: return int(type))


## [param power] is what a Pass Power adds to every gain.
static func adjust_friendship(data: GameData, mon: Dictionary, event: Friendship, location: int, random: Gen3Random, power: int = 0) -> void:
	if event == Friendship.WALK_CYCLE and _below(random, 2) != 0 or bool(mon["egg"]) or not FRIENDSHIP_ROWS.has(event):
		return
	var now: int = int(mon["friendship"])
	var changes: PackedByteArray = data.gen4_files().member(&"table/friendship_changes")
	_befriend(data, mon, changes.decode_s8(int(FRIENDSHIP_ROWS[event]) * 3 + (0 if now < 100 else 1 if now < 200 else 2)), location, power)


static func change_friendship(data: GameData, mon: Dictionary, change: int, location: int, power: int = 0) -> bool: ## An item's; false when it cannot move.
	var now: int = int(mon["friendship"])
	if now == MAX_FRIENDSHIP and change > 0 or now == 0 and change < 0:
		return false
	_befriend(data, mon, change, location, power)
	return true


static func _befriend(data: GameData, mon: Dictionary, change: int, location: int, power: int) -> void:
	if change > 0:
		change += int(int(mon.get("ball", 0)) == LUXURY_BALL) + int(location != 0 and int(mon.get("met_location", 0)) == location)
		if hold_effect(data, mon) == HOLD_FRIENDSHIP_UP:
			change = change * 150 / 100
		change += power
	mon["friendship"] = clampi(int(mon["friendship"]) + change, 0, MAX_FRIENDSHIP)


static func evolution_place(data: GameData, zone: int) -> int: ## The [enum Evolve] of a zone for [method Gen4Mon.level_evolution], 0 for none.
	var zones: PackedByteArray = data.gen4_files().member(&"table/evolution_zones")
	for index: int in EVOLUTION_PLACES.size():
		if zones.decode_u16(index * 2) == zone:
			return EVOLUTION_PLACES[index]
	return 0


static func set_catch_data(data: GameData, mon: Dictionary, trainer: Dictionary, ball: int, location: int, terrain: int, date: Array = [0, 0, 0]) -> void:
	if bool(mon.get("of_n", false)):
		trainer = {"ot_id": N_ID, "ot_name": mon["ot_name"], "ot_gender": 0}
	super.set_catch_data(data, mon, trainer, ball, location, terrain, date)
	mon.merge({"egg_location": 0, "egg_date": [0, 0, 0]}, true)
	put_in_ball(mon, ball, false)


static func ball_number(item: int) -> int:
	return DREAM_BALL if item == DREAM_BALL_ITEM else super.ball_number(item)


static func put_in_ball(mon: Dictionary, ball: int, _johto: bool) -> void:
	mon["ball"] = ball_number(ball)


static func ball_of(_data: GameData, mon: Dictionary) -> int:
	return int(mon["ball"])


static func ball_item(_data: GameData, mon: Dictionary) -> int:
	var ball: int = int(mon["ball"])
	return DREAM_BALL_ITEM if ball == DREAM_BALL else ball if ball <= LAST_BALL_ITEM else ball + JOHTO_BALL_ITEMS - LAST_BALL_ITEM - 1


## [param trainer] has `ot_id`, `ot_name` and `ot_gender`; an egg that was another's keeps where it was received as where it came from.
static func hatch(data: GameData, mon: Dictionary, trainer: Dictionary, location: int, date: Array) -> void:
	if ["ot_id", "ot_name", "ot_gender"].any(func(key: String) -> bool: return mon[key] != trainer[key]):
		mon.merge({"egg_location": mon["met_location"], "egg_date": mon["met_date"]}, true)
	mon.merge(trainer, true)
	mon.merge({"egg": false, "friendship": HATCHED_FRIENDSHIP, "nickname": String(data.species(int(mon["species"])).get("name", "")), "met_location": location,
		"met_date": date.duplicate()}, true)


static func update_season(data: GameData, mon: Dictionary, season: int) -> bool: ## Whether it looks different.
	var turns: bool = int(mon["species"]) in [DEERLING, SAWSBUCK] and int(mon["form"]) != season
	if turns:
		set_form(data, mon, season)
	return turns


static func update_held_form(data: GameData, mon: Dictionary) -> void:
	match int(mon["species"]):
		ARCEUS:
			var type: int = int(PLATE_TYPES.get(hold_effect(data, mon), 0))
			mon["form"] = type - int(type > 9) # No type "???" stands between Steel and Fire any more.
		GIRATINA:
			set_form(data, mon, int(int(mon["item"]) == GRISEOUS_ORB))
		GENESECT:
			mon["form"] = DRIVES.find(int(mon["item"])) + 1


static func update_moves_form(data: GameData, mon: Dictionary) -> void: ## Keldeo, called when its moves change.
	if int(mon["species"]) == KELDEO and int(record(data, KELDEO).get("forms", 1)) > 1:
		set_form(data, mon, int(SECRET_SWORD in (mon["moves"] as Array).map(func(move: Variant) -> int: return int(move))))


static func toggle_therian(data: GameData, mon: Dictionary) -> bool: ## The Reveal Glass; false for one it says nothing to.
	if int(mon["species"]) not in THERIANS:
		return false
	set_form(data, mon, int(mon["form"]) ^ 1)
	return true


static func can_fuse(mon: Dictionary, other: Dictionary) -> bool: ## The DNA Splicers.
	return int(mon["species"]) == KYUREM and int(mon["form"]) == 0 and int(other["species"]) in [RESHIRAM, ZEKROM] and not bool(other["egg"])


static func set_kyurem_form(data: GameData, mon: Dictionary, form: int) -> void: ## 1 with Reshiram, 2 with Zekrom, 0 alone; two moves follow.
	var old: int = int(mon["form"])
	for slot: int in (mon["moves"] as Array).size():
		for row: Array in KYUREM_MOVES:
			if int(mon["moves"][slot]) == int(row[old]):
				mon["moves"][slot] = int(row[form])
				mon["pp"][slot] = mini(int(mon["pp"][slot]), slot_max_pp(data, mon, slot))
				break
	set_form(data, mon, form)


static func can_take_sky_form(mon: Dictionary, hour: int, season: int = 0) -> bool:
	return int(mon["species"]) == SHAYMIN and int(mon["form"]) == 0 and bool(mon.get("fateful", false)) \
		and hour >= int(SKY_HOURS[season][0]) and hour < int(SKY_HOURS[season][1])


static func is_owned_by(mon: Dictionary, who: Dictionary) -> bool: ## `PokeParty_IsMatchOT`, [param who] named as a battle's setup names the player.
	return int(mon.get("ot_id", 0)) == int(who.get("ot_id", 0)) and int(mon.get("ot_gender", 0)) == int(who.get("player_gender", 0)) \
		and String(mon.get("ot_name", "")) == String(who.get("player_name", ""))


static func trainer_party(data: GameData, number: int, trainer: Dictionary = data.trainer(number)) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var low: int = 120 if bool(trainer.get("female", false)) else 136
	for row: Dictionary in trainer.get("party", []):
		var species: int = int(row["species"])
		var form: int = int(row.get("form", 0))
		var slot: int = int(row.get("ability_slot", 0))
		low = _trainer_low_byte(data, {"species": species, "form": form, "ability_slot": int(row.get("gender", 0)) | slot << 4}, low)
		var own := Gen5Random.new()
		own.value = int(row["iv"]) + int(row["level"]) + species + number
		var drawn: int = own.value
		for turn: int in int(trainer["class"]):
			drawn = own.next()
		var personality: int = (drawn << 8) + low & 0xFFFFFFFF
		var options: Dictionary = {"personality": personality, "no_shiny": true, "iv": int(row["iv"]) * 31 / 255, "item": int(row.get("item", 0)), "form": form,
			"moves": row.get("moves", []), "ot_name": String(trainer.get("name", "")), "nature": (personality >> 8) % NATURES, "hidden_ability": slot == 3}
		if slot in [1, 2]:
			options["ability_num"] = slot - 1
		var special: Array = OWN_NATURES.get(number, [0, 0])
		if int(special[0]) == species and Gen5Layout.family(data.id) == Gen5Layout.FIRST:
			options["nature"] = int(special[1])
		var mon: Dictionary = create(data, species, int(row["level"]), own, options)
		mon["friendship"] = 0 if FRUSTRATION in mon["moves"] else MAX_FRIENDSHIP
		out.append(mon)
	return out


static func is_taught(data: GameData, mon: Dictionary, word: int, bit: int, move: int) -> bool: ## By a tutor, whose list of species has [param bit] of `tutors`' [param word] for [param move].
	var row: Dictionary = record(data, int(mon["species"]), int(mon["form"]))
	var words: Array = row.get("tutors", [])
	return word < words.size() and int(words[word]) >> bit & 1 != 0 or move in row.get("teachable", [])
