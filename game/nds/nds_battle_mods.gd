class_name NdsBattleMods
extends RefCounted
## What mods hear of a battle of a DS game, in the battle channel's own events, and what they write over it, as
## [Gen3BattleMods] is of Generation 3's.

const GRID := Vector2i(32, 48) ## The top screen's cells, then the touch panel's.
const SCREEN: int = 24 ## Rows of one screen.
const OVER: int = Gen4Surface.PLANE * 5 - 1

var _page: WeakRef
var _notes: Array[Gen4Window] = [] ## One over each screen.
var _drawn: Array = []


func _init(page: Gen4Page) -> void:
	_page = weakref(page)


func _data() -> GameData:
	return (_page.get_ref() as Gen4Page).data


func _told(_row: Dictionary) -> Array[Dictionary]: ## The channel's events in one of the battle's rows.
	return []


func _line(_text: String) -> Array[Dictionary]: ## The rows that show one of a mod's own.
	return []


func snapshot(_asked: Dictionary) -> Dictionary: ## [method Gen2ModHost.register_battle_info]'s, on [constant GRID].
	return {}


func _font() -> Gen4Font:
	return Gen4Font.of(_data())


func _inks(_screen: int) -> PackedByteArray:
	return Gen4Font.text_colours(_data())


func hear(row: Dictionary) -> Array[Dictionary]: ## Publishes [param row] as it begins, and returns the lines its hearers asked for, as rows of their own.
	for told: Dictionary in _told(row):
		Gen2ModHost.publish(Gen2ModHost.CHANNEL_BATTLE, told)
	var out: Array[Dictionary] = []
	var host: Gen2ModHost = Gen2ModHost.instance()
	var line: Dictionary = host.take_battle_message() if host != null else {}
	while not line.is_empty():
		out.append_array(_line(line["text"]))
		line = host.take_battle_message()
	return out


static func ended_with(outcome: StringName, result: int, setup: Dictionary, place: int) -> Dictionary: ## [constant Gen2Battle.ENDED]
	var foe: Dictionary = setup["enemy"][0] if not (setup["enemy"] as Array).is_empty() else {}
	return {"type": Gen2Battle.ENDED, "outcome": outcome, "result": result, "battle_type": int(setup["type"]), "trainer_class": 0,
		"species": int(foe.get("species", 0)), "level": int(foe.get("level", 0)), "hp": int(foe.get("hp", 0)), "status": int(foe.get("status", 0)),
		"personality": int(foe.get("personality", 0)), "ivs": foe.get("ivs", []), "map_group": 0, "map_number": place, "tag": StringName(setup.get("mod_tag", &""))}


func _moves(asked: Dictionary, defending: Array) -> Array:
	var data: GameData = _data()
	return (asked["moves"] as Array).map(func(row: Dictionary) -> Dictionary:
		var hurts: bool = int(data.move(int(row["move"])).get("power", 0)) > 0
		return row.merged({"effectiveness": data.type_effectiveness(int(row["type"]), defending) if hurts else Gen2Layout.MATCHUP_EFFECTIVE}))


func draw(asked: Dictionary) -> void: ## Every step.
	var host: Gen2ModHost = Gen2ModHost.instance()
	if host == null or host.battle_info_ids().is_empty():
		return
	var placements: Array = host.battle_info_placements(snapshot(asked), GRID, _cells)
	if placements == _drawn:
		return
	_drawn = placements
	_open_notes()
	for placement: Dictionary in placements:
		_write(placement)


func _cells(text: String) -> int:
	return ceili(_font().text_width(text) / float(Nds2d.TILE))


func _open_notes() -> void:
	var page: Gen4Page = _page.get_ref()
	for screen: Gen4Surface in [page.top, page.bottom] if _notes.is_empty() else []:
		var window := Gen4Window.new(Vector2i(GRID.x, SCREEN))
		window.palette = Gen4Palette.new(Gen4Palette.ROW)
		window.palette.put(_inks(_notes.size()))
		window.z_index = OVER
		screen.add_child(window)
		_notes.append(window)
	for window: Gen4Window in _notes:
		window.fill(0)


func _write(placement: Dictionary) -> void:
	var cell: Vector2i = placement["at"]
	var window: Gen4Window = _notes[cell.y / SCREEN]
	var at := Vector2i(cell.x, cell.y % SCREEN) * Nds2d.TILE
	var tall: int = Nds2d.TILE if placement.has("tile") else Nds2d.TILE * 2
	if bool(placement.get("field", false)):
		window.fill_rect(Rect2i(at, Vector2i(int(placement.get("width", 1)) * Nds2d.TILE, tall)), Gen4Font.PAPER)
	if placement.has("text"):
		window.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
		window.write(_font(), placement["text"], at.x, at.y)
		return
	for index: int in Nds2d.TILE * Nds2d.TILE:
		if Gen2BattleAnnotations.pixel(placement["tile"], index) != 0:
			window.fill_rect(Rect2i(at + Vector2i(index % Nds2d.TILE, index / Nds2d.TILE), Vector2i.ONE), Gen4Font.INK)
