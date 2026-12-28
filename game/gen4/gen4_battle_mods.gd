class_name Gen4BattleMods
extends NdsBattleMods
## A Generation 4 battle as mods hear and see it.

const ENEMY_FLED: int = 6 ## `BATTLE_RESULT_ENEMY_FLED`
const LINE_WAIT: int = 30 ## Steps a mod's line stays up.
const WEATHERS: Dictionary[int, int] = {
	Gen4BattleIds.FIELD_CONDITION_RAINING: Gen2Weather.RAIN, Gen4BattleIds.FIELD_CONDITION_SUNNY: Gen2Weather.SUN,
	Gen4BattleIds.FIELD_CONDITION_SANDSTORM: Gen2Weather.SANDSTORM, Gen4BattleIds.FIELD_CONDITION_HAILING: Gen2Weather.HAIL,
}
const STAGES: Dictionary[StringName, int] = {&"attack": 1, &"defense": 2, &"speed": 3, &"sp_attack": 4, &"sp_defense": 5, &"accuracy": 6, &"evasion": 7}
const OUTCOMES: Dictionary[int, StringName] = {
	Gen4BattleIds.BATTLE_RESULT_WIN: &"won", Gen4BattleIds.BATTLE_RESULT_LOSE: &"lost", Gen4BattleIds.BATTLE_RESULT_DRAW: &"lost",
	Gen4BattleIds.BATTLE_RESULT_CAPTURED_MON: &"caught", Gen4BattleIds.BATTLE_RESULT_PLAYER_FLED: &"ran", ENEMY_FLED: &"ran",
}
const MENUS: Dictionary[String, String] = {"action": "main", "move": "move"}

var _battle: Gen4Battle
var _looks: Array[Dictionary] = [{}, {}, {}, {}] ## By battler, as the last row that showed one had it.


func _init(page: Gen4BattlePage) -> void:
	super(page)
	_battle = page.battle


func _line(text: String) -> Array[Dictionary]:
	return [{"kind": "sync"}, {"kind": "message", "text": text}, {"kind": "sync"}, {"kind": "wait", "frames": LINE_WAIT, "skippable": true}]


func _told(row: Dictionary) -> Array[Dictionary]:
	var out: Dictionary = _event(row)
	return [] if out.is_empty() else [out]


func _event(row: Dictionary) -> Dictionary:
	match String(row["kind"]):
		"encounter", "send_out", "appear", "form": return _shown(row)
		"faint": return _who(Gen2Battle.FAINTED, row["battler"])
		"hp": return _who(Gen2Battle.HP_BAR, row["battler"]).merged({"hp": row["from"], "to_hp": row["to"], "max_hp": row["max"]}, true)
		"exp_gained": return _own(Gen2Battle.EXP_GAINED, row["slot"]).merged({"amount": row["amount"], "exp": row["exp"], "bystander": row["bystander"]})
		"level_up": return _own(Gen2Battle.GREW_LEVEL, row["slot"]).merged({"old_level": int(row["level"]) - 1, "new_level": row["level"], "old_stats": row["old"], "new_stats": row["new"]})
		"caught": return _caught(row)
		"end": return _parted(row["outcome"])
	return {}


func _shown(row: Dictionary) -> Dictionary:
	_looks[row["battler"]] = row["mon"]
	return _who(Gen2Battle.SENT_OUT, row["battler"]) if row["kind"] != "form" and not row.get("from_ball", false) else {}


func _who(type: StringName, battler: int) -> Dictionary:
	var look: Dictionary = _looks[battler]
	var place: Gen4Battler = _battle.mons[battler]
	return {"type": type, "side": battler & 1, "index": int(look.get("slot", 0)), "battler": battler, "species": int(look.get("species", 0)), "level": place.level,
		"name": String(look.get("nickname", "")), "hp": place.hp, "max_hp": place.max_hp(), "shiny": bool(look.get("shiny", false)), "gender": int(look.get("gender", 0))}


func _own(type: StringName, slot: int) -> Dictionary:
	var mon: Dictionary = _battle.parties[0][slot]
	return {"type": type, "side": Gen2Battle.PLAYER, "index": slot, "species": int(mon["species"]), "name": String(mon["nickname"])}


func _caught(row: Dictionary) -> Dictionary:
	var mon: Dictionary = row["mon"]
	return {"type": Gen2Battle.CAUGHT, "species": int(mon["species"]), "level": int(mon["level"]), "shiny": Gen4Mon.is_shiny(mon), "ball": Gen4Mon.ball_item(_battle.data, mon), "personality": int(mon["personality"]),
		"ivs": mon["ivs"], "newly_caught": row["new"], "destination": row["destination"], "method": StringName(_battle.setup.get("method", &"")), "map_group": 0,
		"map_number": int(_battle.setup.get("map_header", 0)), "tutorial": row["tutorial"], "contest": _battle.battle_type & Gen4BattleIds.BATTLE_TYPE_BUG_CONTEST != 0}


func _parted(outcome: int) -> Dictionary: ## Who left, where nobody fell.
	match outcome:
		Gen4BattleIds.BATTLE_RESULT_PLAYER_FLED: return _who(Gen2Battle.FLED, 0)
		ENEMY_FLED: return _who(Gen2Battle.WILD_FLED, 1)
	return {}


static func ended(setup: Dictionary, results: Dictionary) -> Dictionary: ## [param setup] being [Gen4BattleSetup]'s.
	var outcome: int = int(results.get("outcome", 0))
	return ended_with(OUTCOMES.get(outcome, &"cancelled"), outcome, setup, int(setup.get("map_header", 0))).merged(
		{"battle_kind": kind(setup), "trainer_index": int(setup.get("trainer_a", 0))})


static func kind(setup: Dictionary) -> StringName:
	return &"trainer" if int(setup["type"]) & Gen4BattleIds.BATTLE_TYPE_TRAINER != 0 else &"wild"


func snapshot(asked: Dictionary) -> Dictionary:
	var page: Gen4BattlePage = _page.get_ref()
	var own: int = int(asked.get("battler", 0))
	var foe: int = 1 if page.view.mons[1] != null or page.view.mons[3] == null else 3
	var player: Gen4Battler = _battle.mons[own]
	var enemy: Gen4Battler = _battle.mons[foe]
	var stage: String = MENUS.get(String(asked.get("kind", "")), "") if page.panel.waits() else ""
	return {
		"ready": true, "generation": RomRegistry.GEN4, "grid": GRID, "player_species": player.species, "enemy_species": enemy.species, "player_level": player.level, "enemy_level": enemy.level,
		"player_stages": _stages(player), "enemy_stages": _stages(enemy), "enemy_types": enemy.types, "enemy_identified": false,
		"enemy_seen_before": page.state.dex_seen.has(enemy.species), "weather": _weather(), "weather_turns": _battle.weather_turns, "hud_visible": _box_shown(own) or _box_shown(foe),
		"enemy_hud_visible": _box_shown(foe), "player_hud_visible": _box_shown(own), "menu_stage": stage, "menu_position": page.panel.menu.pointed(), "move_cursor": page.panel.menu.pointed() if stage == "move" else 0,
		"move_rows": _moves(asked, enemy.types) if stage == "move" else [], "move_marks_at": Gen4BattlePanel.MOVE_MARKS.map(_mark_of), "neutral": Gen2Layout.MATCHUP_EFFECTIVE,
		"is_double": page.view.pairs,
	}


static func _mark_of(marks: Array) -> Vector2i: ## Beside the move's name, above the type's plate on the panel.
	var plate: Vector2i = marks[0]
	return Vector2i(plate.x + 72, plate.y - 20) / Nds2d.TILE + Vector2i(0, SCREEN)


func _box_shown(battler: int) -> bool:
	var box: Gen4HealthBox = (_page.get_ref() as Gen4BattlePage).view.boxes[battler]
	return box != null and box.visible and not box.away() and not box.moving()


static func _stages(who: Gen4Battler) -> Dictionary:
	var out: Dictionary = {}
	for key: StringName in STAGES:
		out[key] = who.stages[STAGES[key]] - Gen4Battler.DEFAULT_STAGE
	return out


func _weather() -> int:
	for bits: int in WEATHERS:
		if _battle.field_mask & bits != 0:
			return WEATHERS[bits]
	return Gen2Weather.NONE
