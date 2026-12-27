class_name Gen4BattleSetup
extends RefCounted

## `FieldBattleDTO`: the dictionary a [Gen4Battle] is made from, for each way the field starts one.
## Every method returns [param own] (see [method player]) with the kind of battle and the foes added.

const TYPE: Dictionary[StringName, int] = {
	&"wild": 0, &"trainer": 1, &"trainer_doubles": 3, &"tag_doubles": 0x13, &"with_partner": 0x4B, &"wild_with_partner": 0x4A, &"safari": 0x20, &"roamer": 0x100,
	&"pal_park": 0x200, &"tutorial": 0x400, &"bug_contest": 0x1000,
}
const FIRST_BATTLE: int = 1 ## `BATTLE_STATUS_*`.
const LEGENDARY: int = 8
const RIVAL_CLASSES: Dictionary[StringName, Array] = {&"diamond": [63], &"platinum": [63], &"heartgold": [23]}
const BADGES: int = 16
const NOBODY: int = -1
const NEVER_AFOOT: int = Gen4BattleIds.BATTLE_TYPE_LINK | Gen4BattleIds.BATTLE_TYPE_SAFARI | Gen4BattleIds.BATTLE_TYPE_FRONTIER | Gen4BattleIds.BATTLE_TYPE_PAL_PARK


static func player(data: GameData, state: Gen4State, more: Dictionary = {}) -> Dictionary: ## What every battle knows of the player; [param more] adds the place and the hour.
	var out: Dictionary = {
		"player": state.party, "player_name": state.player_name, "player_gender": state.gender, "ot_id": state.trainer_id, "rival_name": state.rival_name,
		"badges": state.badges, "money": state.money, "options": state.options, "caught": state.dex_caught, "random": state.random,
		"storage_full": state.free_box() < 0, "box": state.open_box(), "free_box": state.free_box(), "box_names": Gen4Storage.names(data, state),
		"chatter": Gen4ChatotCry.loudness(state),
	}
	out.merge(more, true)
	out["game"] = data.id
	return out


static func wild(own: Dictionary, foe: Dictionary, kind: StringName = &"wild") -> Dictionary: ## Also `roamer`, `safari`, `pal_park`, `tutorial` and `bug_contest`.
	return own.merged({"type": TYPE[kind], "enemy": [foe]}, true)


static func wild_with_partner(data: GameData, own: Dictionary, foes: Array, partner: int) -> Dictionary:
	return own.merged({"type": TYPE[&"wild_with_partner"], "enemy": [foes[0]], "enemy_b": [foes[1]], "partner": {"trainer": partner, "party": Gen4Mon.trainer_party(data, partner)}}, true)


## `Encounter_NewVsTrainer`: one trainer, the same one twice for a double battle, or two of them, with
## or without a [param partner] at the player's side.
static func versus(data: GameData, own: Dictionary, first: int, second: int = 0, partner: int = 0) -> Dictionary:
	var kind: StringName = &"trainer"
	if second != 0 and second != first:
		kind = &"tag_doubles" if partner == 0 else &"with_partner"
	elif second == first:
		kind = &"trainer_doubles"
	var out: Dictionary = own.merged({"type": TYPE[kind] | int(data.trainer(first).get("battle_type", 0)), "trainer_a": first, "trainer_b": second, "enemy": Gen4Mon.trainer_party(data, first)}, true)
	if out["type"] & TYPE[&"trainer_doubles"] == TYPE[&"trainer_doubles"]:
		out["trainer_b"] = second if second != 0 else first
	if second != 0 and second != first:
		out["enemy_b"] = Gen4Mon.trainer_party(data, second)
	if partner != 0:
		out["partner"] = {"trainer": partner, "party": Gen4Mon.trainer_party(data, partner)}
	return out


## `ov12_0223C140`: the place in the party of the Pokémon that walks beside this battler's trainer
## and needs no ball, else [constant NOBODY]. `afoot` in the setup has it by battler.
static func afoot(setup: Dictionary, battler: int) -> int:
	var type: int = int(setup.get("type", 0))
	var pairs: bool = type & Gen4BattleIds.BATTLE_TYPE_DOUBLES != 0
	if type & NEVER_AFOOT != 0 or pairs and battler & 1 != 0:
		return NOBODY
	var seat: int = battler & 1 if pairs and type & Gen4BattleIds.BATTLE_TYPE_2VS2 == 0 else battler
	return int((setup.get("afoot", {}) as Dictionary).get(seat, NOBODY))


static func says_own(setup: Dictionary, battler: int) -> bool: ## `BattleSystem_GetChatotCry`: whether a Chatot there says what the player's was taught.
	return battler == 0 or battler == 2 and int(setup.get("type", 0)) & Gen4BattleIds.BATTLE_TYPE_2VS2 == 0


static func trainer(data: GameData, own: Dictionary, number: int) -> Dictionary: ## A trainer's record as the battle shows it, the rival under the name the player gave.
	var out: Dictionary = data.trainer(number).duplicate()
	if int(out.get("class", 0)) in RIVAL_CLASSES[Gen4Layout.family(data.id)] and String(own.get("rival_name", "")) != "":
		out["name"] = own["rival_name"]
	return out
