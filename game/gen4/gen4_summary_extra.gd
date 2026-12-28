class_name Gen4SummaryExtra
extends Gen4Page

## The pages mods add behind the summary's own: [method Gen2ModHost.register_stats_page]'s placements, in a window over
## the summary that opened it. It answers `by`, the way they were turned past, or 0.

const TITLE := Rect2i(1, 0, 30, 2)
const AREA := Rect2i(1, 3, 30, 20)
const NAME := Rect2i(8, 10, 16, 2)
const STATS: Array[String] = ["hp", "attack", "defense", "speed", "special_attack", "special_defense"]

var mon: Dictionary
var number: int = 0
var turn_sound: StringName = &"SEQ_SE_DP_SELECT5"
var _leave_sound: StringName = &"SEQ_SE_DP_DECIDE"
var _title: Gen4Window
var _window: Gen4Window


static func count(of: Dictionary) -> int: ## An egg keeps its secrets.
	return Gen2ModHost.instance().stats_pages().size() if Gen2ModHost.instance() != null and not bool(of["egg"]) else 0


## Whether they stand between [param over]'s last page and its first, where [param by] turns to: [param turn] is called
## once they were turned through. [param look] is this class or an heir of it.
static func between(over: Gen4Page, of: Dictionary, by: int, turn: Callable, look: GDScript = Gen4SummaryExtra) -> bool:
	var pages: int = count(of)
	if pages > 0:
		var shown: Gen4SummaryExtra = look.new(over.data, of, 0 if by > 0 else pages - 1)
		over.sound(shown.turn_sound)
		over.fade(0, DARK, 6, 1, over.open.bind(shown, func(answer: Dictionary) -> void:
			if int(answer["by"]) == by:
				turn.call()
			over.fade(DARK, 0)))
	return pages > 0


func _init(game_data: GameData, of: Dictionary, first: int = 0) -> void:
	super(game_data)
	mon = of
	number = first
	for screen: Gen4Surface in [top, bottom]:
		screen.colours.set_colour(0, Gen4ModsPage.BACKDROP)
	_title = _opened(top, TITLE)
	_title.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	_window = _opened(top, AREA, true)
	var name: Gen4Window = _opened(bottom, NAME)
	name.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	name.write_centred(_font(), String(mon["nickname"]))
	_show()
	fade(DARK, 0)


func _opened(surface: Gen4Surface, area: Rect2i, framed: bool = false) -> Gen4Window:
	var out: Gen4Window = text_window(surface, 1, area)
	if framed:
		out.frame(data, Gen4Window.Frame.SYSTEM)
	return out


func _font() -> Gen4Font:
	return Gen4Font.of(data)


func step(pad: Gen4Pad) -> void:
	if fading():
		return
	var by: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	if pad.hit(PokeButton.B) or pad.touched:
		sound(_leave_sound)
		leave({"by": 0})
	elif by != 0:
		sound(turn_sound)
		if number + by < 0 or number + by >= count(mon):
			leave({"by": by})
			return
		number += by
		_show()


func _show() -> void:
	var page: Dictionary = Gen2ModHost.instance().stats_pages()[number]
	_title.fill(0)
	_title.write(_font(), String(page.get("title", "")), 0, 0)
	_window.fill(Gen4Font.PAPER)
	var written: Variant = (page["build"] as Callable).call(snapshot(data, mon, AREA.size))
	for placement: Variant in written if written is Array else []:
		if placement is Dictionary:
			_place(placement)


func _place(placement: Dictionary) -> void:
	if placement.has("divider"):
		_window.fill_rect(Rect2i(int(placement["divider"]) * Nds2d.TILE + 3, 0, 1, AREA.size.y * Nds2d.TILE), Gen4Font.SHADOW)
		return
	var at: Vector2i = placement.get("at", Vector2i.ZERO)
	if not Rect2i(Vector2i.ZERO, AREA.size).has_point(at):
		return
	var font: Gen4Font = _font()
	var text := String(placement.get("text", ""))
	var x: int = at.x * Nds2d.TILE
	_window.write(font, text, x + Nds2d.TILE - font.text_width(text) if placement.get("right", false) else x, at.y * Nds2d.TILE)


static func snapshot(data: GameData, mon: Dictionary, area: Vector2i) -> Dictionary: ## [method Gen3SummaryExtra.snapshot]'s names.
	var species: int = int(mon["species"])
	var level: int = int(mon["level"])
	var moves: Array = []
	for slot: int in (mon["moves"] as Array).size():
		if int(mon["moves"][slot]) != 0:
			moves.append({"name": String(data.move(int(mon["moves"][slot]))["name"]), "pp": int(mon["pp"][slot]), "max_pp": Gen4Mon.slot_max_pp(data, mon, slot)})
	return {"generation": data.generation, "area": Rect2i(Vector2i.ZERO, area), "egg": false, "species": species, "dex_number": species, "species_name": String(data.species(species)["name"]),
		"nickname": String(mon["nickname"]), "level": level, "gender": Gen4Mon.gender(data, mon), "shiny": Gen4Mon.is_shiny(mon), "hp": int(mon["hp"]), "max_hp": Gen4Mon.max_hp(mon),
		"status": int(mon["status"]), "fainted": int(mon["hp"]) <= 0, "types": (Gen4Mon.record(data, species, int(mon["form"]))["types"] as Array).map(func(type: Variant) -> String: return data.type_name(int(type))),
		"ivs": _by_stat(mon["ivs"]), "evs": _by_stat(mon["evs"]), "stats": _by_stat(mon["stats"]), "personality": int(mon["personality"]), "nature": Gen4Mon.nature(mon),
		"friendship": int(mon["friendship"]), "item_name": data.item_name(int(mon["item"])) if int(mon["item"]) != 0 else "", "moves": moves, "ot_id": int(mon["ot_id"]) & 0xFFFF,
		"ot_name": String(mon["ot_name"]), "exp": int(mon["exp"]), "to_next": Gen4Mon.exp_for_level(data, species, mini(level + 1, Gen4Mon.MAX_LEVEL)) - int(mon["exp"]) if level < Gen4Mon.MAX_LEVEL else 0}


static func _by_stat(values: Array) -> Dictionary:
	var out: Dictionary = {}
	for index: int in STATS.size():
		out[STATS[index]] = int(values[index])
	return out
