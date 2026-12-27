class_name Gen3BattleMods
extends RefCounted # What mods hear of a battle, in the battle channel's own events, and what they write over it.

const LINE_WAIT: int = 48 # Frames a mod's line stays up.
const GRID := Vector2i(30, 20)
const WEATHERS: Array[Vector2i] = [Vector2i(Gen3BattleIds.B_WEATHER_RAIN, Gen2Weather.RAIN), Vector2i(Gen3BattleIds.B_WEATHER_SUN, Gen2Weather.SUN),
	Vector2i(Gen3BattleIds.B_WEATHER_SANDSTORM, Gen2Weather.SANDSTORM), Vector2i(Gen3BattleIds.B_WEATHER_HAIL, Gen2Weather.HAIL)]
const STAGES: Dictionary = {&"attack": 1, &"defense": 2, &"speed": 3, &"sp_attack": 4, &"sp_defense": 5, &"accuracy": 6, &"evasion": 7} # Into [member Gen3Battler.stages], where 6 is none.
const FORCED: Dictionary = {18: Gen2Battle.BLOWN_AWAY, 46: Gen2Battle.FLED_IN_FEAR} # Whirlwind and Roar.
const Outcome = Gen3TrainerBattle.Outcome
const OUTCOMES: Dictionary = {Outcome.WON: &"won", Outcome.LOST: &"lost", Outcome.DREW: &"lost", Outcome.CAUGHT: &"caught", Outcome.RAN: &"ran", Outcome.TELEPORTED: &"ran",
	Outcome.MON_FLED: &"ran", Outcome.NO_SAFARI_BALLS: &"ran", Outcome.FORFEITED: &"lost", Outcome.MON_TELEPORTED: &"ran"}

var _data: GameData
var _setup: Dictionary
var _engine: Object
var _scene: Gen3BattleScene
var _notes: Image
var _drawn: Array = []


func _init(scene: Gen3BattleScene, engine: Object) -> void:
	_scene = scene
	_data = scene.data
	_setup = scene.setup
	_engine = engine


func hear(event: Dictionary) -> Array: # Publishes [param event], and returns the lines its hearers asked for, as events of their own.
	var told: Dictionary = _told(event)
	if not told.is_empty():
		Gen2ModHost.publish(Gen2ModHost.CHANNEL_BATTLE, told)
	var out: Array = []
	var line: Dictionary = Gen2ModHost.instance().take_battle_message()
	while not line.is_empty():
		out.append({"kind": "message", "text": line["text"], "wait": LINE_WAIT})
		line = Gen2ModHost.instance().take_battle_message()
	return out


func _told(event: Dictionary) -> Dictionary:
	match String(event.get("kind", "")):
		"send_out", "wild_appear": return _who(Gen2Battle.SENT_OUT, int(event["battler"]))
		"faint": return _who(Gen2Battle.FAINTED, int(event["battler"]))
		"hp": return _who(Gen2Battle.HP_BAR, int(event["battler"])).merged({"hp": int(event["from"]), "to_hp": int(event["to"])}, true)
		"exp": return _own(Gen2Battle.EXP_GAINED, int(event["party_index"])).merged({"amount": int(event["to"]) - int(event["from"]), "exp": int(event["to"]), "bystander": bool(event.get("bystander", false))})
		"level_up": return _own(Gen2Battle.GREW_LEVEL, int(event["party_index"])).merged({"old_level": int(event["level"]) - 1, "new_level": int(event["level"]), "old_stats": event["old"], "new_stats": event["new"]})
		"caught": return _caught(event)
		"end": return _parted(int(event["outcome"]))
	return {}


func _who(type: StringName, battler: int) -> Dictionary:
	var mon: Dictionary = _engine.call("mon", battler)
	return {"type": type, "side": battler & 1, "index": int(mon.get("party_index", 0)), "battler": battler, "species": int(mon.get("species", 0)), "level": int(mon.get("level", 0)),
		"name": String(mon.get("nickname", "")), "hp": int(mon.get("hp", 0)), "max_hp": int(mon.get("max_hp", 0)), "shiny": Gen3Mon.is_shiny(mon), "gender": int(mon.get("gender", 0))}


func _own(type: StringName, slot: int) -> Dictionary:
	var row: Dictionary = _engine.get("parties")[0][slot]
	return {"type": type, "side": Gen2Battle.PLAYER, "index": slot, "species": int(row.get("species", 0)), "name": String(row.get("nickname", ""))}


func _caught(event: Dictionary) -> Dictionary:
	var mon: Dictionary = event["mon"]
	var place: Vector2i = _setup.get("map", -Vector2i.ONE)
	return {"type": Gen2Battle.CAUGHT, "species": int(mon["species"]), "level": int(mon["level"]), "shiny": Gen3Mon.is_shiny(mon), "ball": int(mon.get("ball", 0)), "personality": int(mon["personality"]), "ivs": mon["ivs"],
		"newly_caught": bool(event["new_species"]), "destination": StringName(event["destination"]), "method": StringName(_setup.get("area", &"")), "map_group": place.x, "map_number": place.y,
		"tutorial": int(_setup.get("flags", 0)) & Gen3BattleScene.WALLY_TUTORIAL != 0, "contest": false}


func _parted(outcome: int) -> Dictionary: # Who left, where nobody fell.
	match outcome:
		Outcome.RAN: return _who(Gen2Battle.FLED, 0)
		Outcome.TELEPORTED: return _scared(1) if FORCED.has(int(_engine.get("current_move"))) else _who(Gen2Battle.FLED_FROM_BATTLE, 0)
		Outcome.MON_FLED: return _who(Gen2Battle.WILD_FLED, 1)
		Outcome.MON_TELEPORTED: return _scared(0) if FORCED.has(int(_engine.get("current_move"))) else _who(Gen2Battle.FLED_FROM_BATTLE, 1)
	return {}


func _scared(target: int) -> Dictionary: # `setoutcomeonteleport` after Roar and Whirlwind, where the outcome names who used it.
	return _who(FORCED[int(_engine.get("current_move"))], target).merged({"target": target})


static func ended(setup: Dictionary, outcome: int, tag: StringName = &"") -> Dictionary: # [constant Gen2Battle.ENDED], [param setup] being [method Gen3BattleSetup.build]'s.
	var foe: Dictionary = (setup["enemy"] as Array)[0] if not (setup["enemy"] as Array).is_empty() else {}
	return {"type": Gen2Battle.ENDED, "outcome": OUTCOMES.get(outcome, &"cancelled"), "result": outcome, "battle_kind": StringName(setup["kind"]), "battle_type": int(setup["flags"]),
		"trainer_class": 0, "trainer_index": int(setup.get("trainer_a", 0)) % GameData.PERSON, "species": int(foe.get("species", 0)), "level": int(foe.get("level", 0)), "hp": int(foe.get("hp", 0)), "status": int(foe.get("status", 0)),
		"personality": int(foe.get("personality", 0)), "ivs": foe.get("ivs", []), "map_group": (setup["map"] as Vector2i).x, "map_number": (setup["map"] as Vector2i).y, "tag": tag}


func snapshot(input: Gen3BattleInput) -> Dictionary: # [method Gen2ModHost.register_battle_info]'s, on this screen's own [constant GRID].
	var foe: int = _standing(1)
	var enemy: Dictionary = _engine.call("mon", foe)
	var player: Dictionary = _engine.call("mon", input.battler())
	var known: Callable = _setup.get("seen", Callable())
	return {
		"ready": true, "generation": RomRegistry.GEN3, "grid": GRID, "player_species": int(player.get("species", 0)), "enemy_species": int(enemy.get("species", 0)),
		"player_level": int(player.get("level", 0)), "enemy_level": int(enemy.get("level", 0)), "player_stages": _stages(player), "enemy_stages": _stages(enemy),
		"enemy_types": enemy.get("types", []), "enemy_identified": false, "enemy_seen_before": known.is_valid() and bool(known.call(int(enemy.get("species", 0)))),
		"weather": _weather(), "weather_turns": int(_engine.get("weather_duration")), "hud_visible": _shown(0) or _shown(foe), "enemy_hud_visible": _shown(foe), "player_hud_visible": _shown(0),
		"menu_stage": input.stage(), "menu_position": input.cursor(), "move_cursor": input.cursor() if input.stage() == "move" else 0,
		"move_rows": _moves(input, enemy.get("types", [])), "move_marks_at": input.mark_cells(), "neutral": Gen2Layout.MATCHUP_EFFECTIVE, "is_double": _scene.is_double(),
	}


func _standing(side: int) -> int:
	for battler: int in range(side, _scene.mons.count(), 2):
		if (_scene.mons.views[battler] as Gen3BattlerView).present:
			return battler
	return side


func _shown(battler: int) -> bool:
	return (_scene.mons.views[battler] as Gen3BattlerView).healthbox != null and not _scene.healthboxes_sliding()


func _stages(mon: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: StringName in STAGES if mon.has("stages") else {}:
		out[key] = int(mon["stages"][STAGES[key]]) - 6
	return out


func _weather() -> int:
	for row: Vector2i in WEATHERS:
		if int(_engine.get("weather")) & row.x != 0:
			return row.y
	return Gen2Weather.NONE


func _moves(input: Gen3BattleInput, defending: Array) -> Array:
	return input.shown_moves().map(func(row: Dictionary) -> Dictionary:
		var move: Dictionary = _data.move(int(row["move"]))
		var hurts: bool = int(move.get("power", 0)) > 0
		return row.merged({"effectiveness": _data.type_effectiveness(int(row["type"]), defending) if hurts else Gen2Layout.MATCHUP_EFFECTIVE}))


func draw(image: Image, input: Gen3BattleInput) -> void:
	var host: Gen2ModHost = Gen2ModHost.instance()
	if host.battle_info_ids().is_empty():
		return
	var placements: Array = host.battle_info_placements(snapshot(input), GRID, _cells)
	if placements != _drawn:
		_drawn = placements
		_notes = _written(placements)
	if not placements.is_empty():
		image.blend_rect(_notes, Rect2i(Vector2i.ZERO, _notes.get_size()), Vector2i.ZERO)


func _cells(text: String) -> int:
	return ceili(_scene.box.font.width(text, Gen3Font.SMALL) / 8.0)


func _written(placements: Array) -> Image:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	var paper: int = Gen3FieldVram.rgba(0x7FFF)
	var ink := PackedInt32Array([Gen3FieldVram.rgba(0x2108), Gen3FieldVram.rgba(0x5EF7)])
	for placement: Dictionary in placements:
		var at: Vector2i = placement["at"] * 8
		if bool(placement.get("field", false)):
			canvas.fill(Rect2i(at, Vector2i(int(placement.get("width", 1)) * 8, 8)), paper)
		if placement.has("tile"):
			for index: int in 64:
				if Gen2BattleAnnotations.pixel(placement["tile"], index) != 0:
					canvas.image.set_pixelv(at + Vector2i(index % 8, index / 8), Color.hex(0x212129FF))
		else:
			_scene.box.font.draw(canvas.image, at + Vector2i(0, -3), placement["text"], ink, Gen3Font.SMALL)
	return canvas.image
