class_name Gen5BattleMods
extends NdsBattleMods
## A Generation 5 battle as mods hear and see it.

const WEATHERS: Array[int] = [Gen2Weather.NONE, Gen2Weather.SUN, Gen2Weather.RAIN, Gen2Weather.HAIL, Gen2Weather.SANDSTORM]
const STAGES: Dictionary[StringName, int] = {
	&"attack": Gen5BattleIds.ATTACK_STAGE, &"defense": Gen5BattleIds.DEFENSE_STAGE, &"speed": Gen5BattleIds.SPEED_STAGE,
	&"sp_attack": Gen5BattleIds.SP_ATTACK_STAGE,
	&"sp_defense": Gen5BattleIds.SP_DEFENSE_STAGE, &"accuracy": Gen5BattleIds.ACCURACY_STAGE, &"evasion": Gen5BattleIds.EVASION_STAGE,
}
const LEVEL_STAGE: int = 6
const OUTCOMES: Dictionary[String, StringName] = {"won": &"won", "lost": &"lost", "draw": &"lost", "caught": &"caught", "fled": &"ran", "foe_fled": &"ran"}
const SENT: Array[String] = ["wild_appears", "foes_sent", "mine_sent"]
const MARK_AT := Vector2i(46, 6) ## From the middle of a move's name.

var _battle: Gen5Battle
var _ball: Dictionary = {} ## That caught one, until its words are said.
var _looks: Dictionary[int, Dictionary] = {} ## By number, as the last row that showed one had it.


func _init(page: Gen5BattlePage) -> void:
	super(page)
	_battle = page.battle


func _font() -> Gen4Font:
	return Gen5Font.of(_data())


func _inks(screen: int) -> PackedByteArray: ## White over the dark panel.
	return Gen5Font.colours_of(_data(), Gen5Font.Colours.TALK if screen == 0 else Gen5Font.Colours.WINDOW)


func _line(text: String) -> Array[Dictionary]:
	return [{"kind": "message", "text": text}]


func _told(row: Dictionary) -> Array[Dictionary]:
	var kind: String = row["kind"]
	if kind in SENT:
		var out: Array[Dictionary] = []
		out.assign((row["mons"] as Array).map(_sent))
		return out
	match kind:
		"send_out": return [_sent(row)]
		"form", "transform", "illusion_broken": _looks[row["number"]] = row["mon"]
		"faint": return [_who(Gen2Battle.FAINTED, row["number"], row["battler"])]
		"hp": return [_hurt(row)]
		"hit":
			var out: Array[Dictionary] = []
			out.assign((row["targets"] as Array).map(_hurt))
			return out
		"exp_gained": return [_mine(Gen2Battle.EXP_GAINED, row).merged({"amount": row["amount"], "exp": row["exp"], "bystander": row["bystander"]})]
		"level_up":
			var grown: Dictionary = {"old_level": int(row["level"]) - 1, "new_level": row["level"], "old_stats": row["old"], "new_stats": row["new"]}
			return [_mine(Gen2Battle.GREW_LEVEL, row).merged(grown)]
		"ball_throw":
			if row["caught"]:
				_ball = row
		"message" when not _ball.is_empty():
			var told: Dictionary = _caught(_ball)
			_ball = {}
			return [told]
		"end": return _parted(row["outcome"])
	return []


func _sent(row: Dictionary) -> Dictionary:
	_looks[row["number"]] = row["mon"]
	return _who(Gen2Battle.SENT_OUT, row["number"], row["battler"])


func _hurt(row: Dictionary) -> Dictionary:
	return _who(Gen2Battle.HP_BAR, row["number"], row["battler"]).merged({"hp": row["from"], "to_hp": row["to"], "max_hp": row["max"]}, true)


func _who(type: StringName, number: int, battler: int) -> Dictionary:
	var look: Dictionary = _looks.get(number, {})
	var mon: Gen5Battler = _battle.mons[number]
	return {"type": type, "side": battler & 1, "index": number % Gen5Battle.PARTY_SIZE, "battler": battler,
		"species": int(look.get("species", mon.species)), "level": mon.level,
		"name": String(look.get("nickname", "")), "hp": mon.hp, "max_hp": mon.max_hp, "shiny": bool(look.get("shiny", false)), "gender": int(look.get("gender", 0))}


func _mine(type: StringName, row: Dictionary) -> Dictionary:
	var mon: Dictionary = _battle.mons[row["number"]].record
	return {"type": type, "side": Gen2Battle.PLAYER, "index": int(row["number"]) % Gen5Battle.PARTY_SIZE, "species": int(mon["species"]),
		"name": String(mon["nickname"])}


func _caught(row: Dictionary) -> Dictionary:
	var mon: Dictionary = _battle.holder(row["battler"]).record
	var party: Array = _battle.setup["player"]
	return {"type": Gen2Battle.CAUGHT, "species": int(mon["species"]), "level": int(mon["level"]), "shiny": Gen5Mon.is_shiny(mon), "ball": int(row["item"]),
		"personality": int(mon["personality"]), "ivs": mon["ivs"], "newly_caught": row["new"],
		"destination": &"party" if party.size() < Gen4State.MOST_PARTY else &"box",
		"method": StringName(_battle.setup.get("method", &"")),
		"map_group": 0, "map_number": int(_battle.setup.get("zone", 0)), "tutorial": _battle.type == Gen5BattleIds.TUTORIAL, "contest": false}


func _parted(outcome: String) -> Array[Dictionary]: ## Who left, where nobody fell.
	match outcome:
		"fled": return [_who(Gen2Battle.FLED, _battle.places[0], 0)]
		"foe_fled": return [_who(Gen2Battle.WILD_FLED, _battle.places[1], 1)]
	return []


static func ended(setup: Dictionary, results: Dictionary) -> Dictionary: ## [param setup] being [Gen5BattleSetup]'s.
	var outcome: String = String(results.get("outcome", ""))
	return ended_with(OUTCOMES.get(outcome, &"cancelled"), int(results.get("result", 0)), setup, int(setup.get("zone", 0))).merged(
		{"battle_kind": kind(setup), "trainer_index": trainer(setup)})


static func kind(setup: Dictionary) -> StringName:
	return &"trainer" if setup.has("trainer_a") else &"wild"


static func trainer(setup: Dictionary) -> int:
	return int((setup.get("trainer_a", {}) as Dictionary).get("id", 0))


func snapshot(asked: Dictionary) -> Dictionary:
	var page: Gen5BattlePage = _page.get_ref()
	var own: int = int(asked.get("battler", 0))
	var player: Gen5Battler = _battle.holder(own)
	var foe: int = _foe_of(own)
	var enemy: Gen5Battler = _battle.holder(foe)
	if player == null or enemy == null or page.panel == null:
		return {"ready": false, "generation": RomRegistry.GEN5, "grid": GRID}
	var stage: String = page.panel.stage()
	var move_rows: Array = _moves(asked, enemy.types) if stage == "move" and asked.has("moves") else []
	return {
		"ready": true, "generation": RomRegistry.GEN5, "grid": GRID, "player_species": player.species, "enemy_species": enemy.species,
		"player_level": player.level, "enemy_level": enemy.level,
		"player_stages": _stages(player), "enemy_stages": _stages(enemy), "enemy_types": enemy.types, "enemy_identified": false,
		"enemy_seen_before": page.state.dex_seen.has(enemy.species), "weather": WEATHERS[_battle.weather], "weather_turns": _battle.weather_turns,
		"hud_visible": _box_shown(own) or _box_shown(foe),
		"enemy_hud_visible": _box_shown(foe), "player_hud_visible": _box_shown(own), "menu_stage": stage, "menu_position": page.panel.pointed(),
		"move_cursor": page.panel.pointed() if stage == "move" else 0,
		"move_rows": move_rows, "move_marks_at": Gen5BattlePanel.NAMES_AT.map(_mark_of), "neutral": Gen2Layout.MATCHUP_EFFECTIVE,
		"is_double": _battle.style != Gen5BattleIds.SINGLE,
	}


func _foe_of(own: int) -> int: ## The one across, or whoever else stands there.
	for battler: int in [own ^ 1, 1, 3, 5]:
		if battler < _battle.places.size() and _battle.holder(battler) != null and not _battle.holder(battler).is_fainted():
			return battler
	return own ^ 1


static func _mark_of(name_at: Vector2i) -> Vector2i: ## Beside the move's name.
	return (name_at + Gen5PanelArt.WORDS_AREA.position * Nds2d.TILE + MARK_AT) / Nds2d.TILE + Vector2i(0, SCREEN)


func _box_shown(battler: int) -> bool:
	var page: Gen5BattlePage = _page.get_ref()
	var box: Gen5BattleBox = page.view.boxes.of(page.place(battler))
	return box != null and box.shown and not box.busy()


static func _stages(who: Gen5Battler) -> Dictionary:
	var out: Dictionary = {}
	for key: StringName in STAGES:
		out[key] = who.stages[STAGES[key]] - LEVEL_STAGE
	return out
