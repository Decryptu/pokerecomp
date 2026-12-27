class_name Gen5BattleSetup
extends RefCounted
## `battle_setup.c`: the dictionary a [Gen5Battle] is made from, for each way the field starts one, and what the field
## hears of it afterwards. Every maker returns what [method player] knows with the kind of battle and the foes added.

enum Difficulty { EASY, NORMAL, CHALLENGE }

const OUTCOMES: Dictionary[String, Gen5FieldBattles.Result] = {
	"won": Gen5FieldBattles.Result.VICTORY, "lost": Gen5FieldBattles.Result.DEFEAT, "draw": Gen5FieldBattles.Result.DRAW, "fled": Gen5FieldBattles.Result.FLED,
	"foe_fled": Gen5FieldBattles.Result.FOE_FLED, "caught": Gen5FieldBattles.Result.CAUGHT,
}
const FALLS: Dictionary[int, int] = {
	Gen5ZoneWeather.RAIN: Gen5BattleIds.RAIN, Gen5ZoneWeather.SANDSTORM: Gen5BattleIds.SANDSTORM, Gen5ZoneWeather.BLIZZARD: Gen5BattleIds.HAIL,
}
const WEATHER_LIGHTS: Array[int] = [0, 8, 7, 9, 8] ## By the battle's weather, taken for the field's: hail has the light of a sandstorm.
const FLAGS: Dictionary[int, String] = {0x100: "silent_faints", 0x400: "disguised", 0x800: "no_ball"} ## Of one a script brings, as the next five.
const LEGENDARY: int = 1
const AMBUSH: int = 0x80
const IN_GRASS: int = 0x200
const NO_BALL: int = 0x800
const GRASS: int = 5 ## Among terrains.
const WATER: int = 6
const MEADOW: int = 1 ## Among backgrounds.
const FOREST: int = 6
const GIANT_CHASM: int = 20
const KYUREM: int = 646
const GHETSIS: int = 189
const ALDER: int = 89
const SUBWAY_BOSS: Dictionary[StringName, int] = {&"black": 11, &"black2": 14}
const BARE: Dictionary[StringName, int] = {&"black": 17, &"black2": 20} ## No ground of their own.
const SONGS: Dictionary[StringName, int] = {&"black": 11, &"black2": 14} ## How many groups have one.
const GROUPS: Dictionary[StringName, Array] = {
	&"black": ["", "", "leader", "elite", "", "", "plasma", "plasma", "plasma", "plasma", "", "boss"],
	&"black2": ["leader", "elite", "", "rival", "plasma", "plasma", "", "plasma", "", "plasma", "plasma", "", "", "", "boss"],
}
const VICTORIES: Dictionary[StringName, Dictionary] = { ## What is heard after beating them, by group.
	&"black": {2: LEADER_VICTORY, 3: LEADER_VICTORY, 7: N_VICTORY, 8: N_VICTORY, 4: BOSS_VICTORY, 11: BOSS_VICTORY, 6: PLASMA_VICTORY, 9: PLASMA_VICTORY},
	&"black2": {0: LEADER_VICTORY, 1: LEADER_VICTORY, 5: N_VICTORY, 9: N_VICTORY, 8: BOSS_VICTORY, 14: BOSS_VICTORY, 7: PLASMA_VICTORY, 10: PLASMA_VICTORY},
}
const WILD_VICTORY: StringName = &"SEQ_BGM_WIN1"
const VICTORY: StringName = &"SEQ_BGM_WIN2"
const LEADER_VICTORY: StringName = &"SEQ_BGM_WIN3"
const N_VICTORY: StringName = &"SEQ_BGM_WIN4"
const BOSS_VICTORY: StringName = &"SEQ_BGM_WIN5"
const PLASMA_VICTORY: StringName = &"SEQ_BGM_WIN6"
const SUBWAY_SONG: StringName = &"SEQ_BGM_VS_SUBWAY_TRAINER"
const BOSS_SONG: StringName = &"SEQ_BGM_VS_CHAMP"
const POWERS: Dictionary[Gen5PassPowers.Effect, String] = {
	Gen5PassPowers.Effect.LESS_EXP: "experience_power", Gen5PassPowers.Effect.MORE_EXP: "experience_power", Gen5PassPowers.Effect.PRIZE_MONEY: "prize_power",
	Gen5PassPowers.Effect.CAPTURE: "capture_power", Gen5PassPowers.Effect.BEFRIEND: "friendship_power",
}
const GIVEN_LEVELS := Vector3i(65, 5, 100) ## The least a Pokémon once given away comes back with, how much it has grown, and the most.


static func of_field(field: Gen5Field, row: Dictionary) -> Dictionary: ## From the request of [method Gen5FieldBattles.fight].
	var asked: Dictionary = row["setup"]
	var own: Dictionary = player(field.data, field.state, place(field))
	if asked.has("player"):
		return _hall(field, own, asked)
	match int(asked["kind"]):
		Gen5FieldBattles.Kind.WILD:
			return _met(field, own, asked)
		Gen5FieldBattles.Kind.TRAINER when asked.has("enemy"):
			return _made_ready(field, own, asked)
		Gen5FieldBattles.Kind.TRAINER:
			return _challenged(field, own, asked)
	return demonstration(own, asked["party"], asked["wild"])


static func answer_of(battle: Gen5Battle) -> Dictionary: ## What such a request wants back.
	return battle.results


## What every battle knows of the player; [param more] adds the place and the hour.
static func player(data: GameData, state: Gen5State, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {
		"player": state.party, "player_name": state.player_name, "player_gender": state.gender, "gender": state.gender, "ot_id": state.trainer_id,
		"badges": state.badge_count(), "money": state.money, "options": state.options, "caught": state.dex_caught.keys(), "random": state.random,
		"storage_full": state.party.size() >= Gen4State.MOST_PARTY and state.free_box() < 0,
	}
	out.merge(more, true)
	out["game"] = data.id
	return out


static func place(field: Gen5Field) -> Dictionary: ## `SaveBattleFieldStatus`, with the Pass Powers at work.
	var weather: int = FALLS.get(Gen5ZoneWeather.in_battle(field.weather), 0)
	var now: Dictionary = field.clock.now.call()
	var out: Dictionary = {
		"background": int(field.header.battle_bg), "terrain": field.encounters.terrain_of(field.player.body.under), "season": field.season(), "weather": weather,
		"location": int(field.header.label), "night": field.clock.night(), "evolution_place": Gen5Mon.evolution_place(field.data, field.zone),
		"date": [int(now.year), int(now.month), int(now.day)],
	}
	var seconds: int = int(now.hour) * 3600 + int(now.minute) * 60
	var lights: Array[Vector3] = _lights(field, weather).colours_at(seconds)
	if not lights.is_empty():
		out["light"] = lights[0]
	for effect: Gen5PassPowers.Effect in POWERS:
		if field.powers.value(effect) >= 0:
			out[POWERS[effect]] = field.powers.value(effect)
	return out


static func _lights(field: Gen5Field, weather: int) -> Gen5MapViewLight: ## `FieldLightStatus_Get`; the zones with lights of their own are none.
	if weather != 0:
		return Gen5MapViewLight.of(field.files, WEATHER_LIGHTS[weather], field.season(), &"lights_battle")
	return Gen5MapViewLight.of(field.files, Gen5Area.of(field.files, int(field.header.area), field.season(), field.family).lights, field.season())


static func wild(data: GameData, own: Dictionary, foes: Array, partner: int = 0) -> Dictionary:
	var out: Dictionary = own.merged({"type": Gen5BattleIds.WILD, "style": int(foes.size() > 1), "enemy": foes, "win_music": WILD_VICTORY}, true)
	if partner != 0:
		out["partner"] = {"trainer": trainer(data, own, partner), "party": party(data, partner, int(own.get("season", 0)))}
		out["win_music"] = victory_of(data, partner)
	return out


## `BattleSetup_SetTrainerLocal`: one trainer in their own style of battle, or two of them, with or without a [param partner] at the player's side.
static func trainers(data: GameData, own: Dictionary, first: int, second: int = 0, partner: int = 0) -> Dictionary:
	var season: int = int(own.get("season", 0))
	var out: Dictionary = own.merged({"type": Gen5BattleIds.TRAINER, "style": int(data.trainer(first).get("battle_type", 0)), "win_music": victory_of(data, first),
		"trainer_a": trainer(data, own, first), "enemy": party(data, first, season)}, true)
	var two: bool = second != 0 and second != first
	if two or partner != 0:
		out["style"] = Gen5BattleIds.DOUBLES
	if two:
		out.merge({"trainer_b": trainer(data, own, second), "enemy_b": party(data, second, season), "win_music": victory_of(data, second)}, true)
	if partner != 0:
		out["partner"] = {"trainer": trainer(data, own, partner), "party": party(data, partner, season)}
	return out


static func demonstration(own: Dictionary, team: Array, foes: Array) -> Dictionary: ## `BattleSetup_SetCaptureDemo`
	return own.merged({"type": Gen5BattleIds.TUTORIAL, "style": 0, "demo": true, "player": team, "enemy": foes, "terrain": GRASS, "background": MEADOW,
		"win_music": WILD_VICTORY, "entry": {"look": Gen5BattleEntry.Look.GRASS, "song": Gen5BattleEntry.WILD}}, true)


# --- Trainers ------------------------------------------------------------------------------------------------------

static func trainer(data: GameData, own: Dictionary, number: int) -> Dictionary: ## As the battle knows them, the rival under the name the player gave.
	var source: Dictionary = data.trainer(number)
	var out: Dictionary = {"id": number, "group": group_name(data, int(source.get("class", 0)))}
	for key: String in ["class", "class_name", "name", "items", "ai_flags", "money"]:
		out[key] = source.get(key)
	if out["group"] == "rival" and String(own.get("rival_name", "")) != "":
		out["name"] = own["rival_name"]
	return out


static func party(data: GameData, number: int, season: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = Gen5Mon.trainer_party(data, number)
	for mon: Dictionary in out:
		Gen5Mon.update_season(data, mon, season)
	return out


static func row_of(data: GameData, trainer_class: int) -> Dictionary: ## A class of its own: `{index, group, ground}`, or `{}`.
	var rows: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"trainer_groups")
	var packed: bool = Gen5Layout.family(data.id) == Gen5Layout.FIRST
	var size: int = 2 if packed else 3
	for index: int in rows.size() / size:
		var row: int = rows.decode_u16(index * size)
		if trainer_class != 0 and (row & 0x7F if packed else rows[index * size]) == trainer_class:
			return {"index": index, "group": row >> 7 & 0xF if packed else rows[index * size + 1], "ground": row >> 11 if packed else rows[index * size + 2]}
	return {}


static func group_of(data: GameData, trainer_class: int) -> int: ## `GetTrainerClassBGMGroupId`, -1 for the many.
	return int(row_of(data, trainer_class).get("group", -1))


static func group_name(data: GameData, trainer_class: int) -> String:
	var group: int = group_of(data, trainer_class)
	var names: Array = GROUPS[Gen5Layout.family(data.id)]
	return "champion" if trainer_class == ALDER else names[group] if group in range(names.size()) else ""


static func victory_of(data: GameData, number: int) -> StringName:
	return VICTORIES[Gen5Layout.family(data.id)].get(group_of(data, int(data.trainer(number).get("class", 0))), VICTORY)


static func entry_of(data: GameData, trainer_class: int) -> Dictionary: ## `{look, song}` of a class with its own, or `{}`.
	var row: Dictionary = row_of(data, trainer_class)
	var count: int = SONGS[Gen5Layout.family(data.id)]
	if row.is_empty() or int(row["group"]) >= count:
		return {}
	var songs: PackedByteArray = Gen5Tables.of(data.gen4_files(), &"trainer_songs")
	return {"look": songs[count * 2 + int(row["index"])], "song": songs.decode_u16(int(row["group"]) * 2)}


# --- What the field asks for ---------------------------------------------------------------------------------------

static func _met(field: Gen5Field, own: Dictionary, asked: Dictionary) -> Dictionary: ## In the wild, or brought by a script.
	var foes: Array = asked["wild"]
	var flags: int = int(asked.get("flags", 0))
	own.merge({"roaming": asked.has("roaming"), "of_n": asked.has("friend"), "legendary": flags & LEGENDARY != 0, "ambush": flags & (LEGENDARY | AMBUSH) == AMBUSH})
	for key: String in ["dark_grass", "phenomenon", "fishing"]:
		own[key] = asked.get(key, false)
	for flag: int in FLAGS:
		own[FLAGS[flag]] = flags & flag != 0
	if own["fishing"]:
		own["terrain"] = WATER
	if flags & IN_GRASS != 0:
		own.merge({"terrain": GRASS, "background": FOREST}, true)
	if flags & NO_BALL != 0 or asked.get("scripted", false) and int(foes[0]["species"]) == KYUREM:
		own["background"] = GIANT_CHASM
	var out: Dictionary = wild(field.data, own, foes, int(asked.get("ally", 0)))
	out["entry"] = Gen5BattleEntry.wild(field, asked)
	return out


static func _challenged(field: Gen5Field, own: Dictionary, asked: Dictionary) -> Dictionary: ## By one trainer or two.
	var foes: Array = asked["foes"]
	own["rival_name"] = field.state.rival_name
	var out: Dictionary = trainers(field.data, own, int(foes[0]), int(foes[1]) if foes.size() > 1 else 0, int(asked.get("ally", 0)))
	out["no_blackout"] = asked.get("keeps_on", false)
	var given: Dictionary = asked.get("traded", {})
	if not given.is_empty():
		out["enemy"][0] = _once_given(field.data, given, own["random"])
	if field.family == Gen5Layout.SECOND:
		_adjust(out, int(field.state.extra.get("difficulty", Difficulty.NORMAL)), int(field.header.get("level_adjust", 0)))
	_stand_on(field.data, out)
	out["entry"] = entry_of(field.data, int(out["trainer_a"]["class"]))
	if out["entry"].is_empty():
		out["entry"] = Gen5BattleEntry.trainer(field)
	return out


static func _stand_on(data: GameData, out: Dictionary) -> void: ## Some have a ground of their own, and Ghetsis a place.
	var row: Dictionary = row_of(data, int(out["trainer_a"]["class"]))
	if row.get("ground", BARE[Gen5Layout.family(data.id)]) != BARE[Gen5Layout.family(data.id)]:
		out["terrain"] = row["ground"]
	if int(out["trainer_a"]["class"]) == GHETSIS and Gen5Layout.family(data.id) == Gen5Layout.SECOND:
		out["background"] = GIANT_CHASM


## `adjustPkmLvForChallengeKeys`: the levels alone, for the stats stay what they were.
static func _adjust(out: Dictionary, difficulty: Difficulty, levels: int) -> void:
	if difficulty == Difficulty.NORMAL:
		return
	if difficulty == Difficulty.EASY:
		levels = -levels
	out["level_difference"] = levels
	for mon: Dictionary in out["enemy"] + out.get("enemy_b", []):
		mon["level"] = maxi(1, int(mon["level"]) + levels)


static func _once_given(data: GameData, given: Dictionary, random: Gen3Random) -> Dictionary: ## `LoadTradedPokemonBattleStats`
	var level: int = int(given["level"])
	level = GIVEN_LEVELS.x if level < GIVEN_LEVELS.x else mini(level + GIVEN_LEVELS.y, GIVEN_LEVELS.z)
	var out: Dictionary = Gen5Mon.create(data, int(given["species"]), level, random, {"personality": given["personality"], "ot_id": given["ot_id"]})
	out.merge({"ability": given["ability"], "nickname": given["nickname"]}, true)
	return out


static func _made_ready(field: Gen5Field, own: Dictionary, asked: Dictionary) -> Dictionary: ## Black Tower's trainers, against the party itself.
	var out: Dictionary = own.merged(asked, true)
	out.merge({"type": Gen5BattleIds.TRAINER, "style": Gen5BattleIds.SINGLE, "no_blackout": true})
	_adjust(out, int(field.state.extra.get("difficulty", Difficulty.NORMAL)), int(field.header.get("level_adjust", 0)))
	out.merge({"weather": own["weather"], "entry": {"look": Gen5BattleEntry.trainer(field)["look"], "song": asked["music"]}}, true)
	return out


static func _hall(field: Gen5Field, own: Dictionary, asked: Dictionary) -> Dictionary: ## A facility's, which has said nearly everything.
	var boss: bool = group_of(field.data, int(asked["trainer_a"]["class"])) == SUBWAY_BOSS[field.family]
	var out: Dictionary = own.merged(asked, true)
	var song: Variant = asked.get("music", BOSS_SONG if boss else SUBWAY_SONG)
	out.merge({"weather": own["weather"], "entry": {"look": Gen5BattleEntry.trainer(field)["look"], "song": song}}, true)
	out.merge({"type": Gen5BattleIds.FACILITY, "win_music": BOSS_VICTORY if boss else VICTORY})
	return out
