class_name Gen3SummaryExtra
extends RefCounted # The pages mods add behind the summary's own: [method Gen2ModHost.register_stats_page]'s placements in a window beside the Pokémon.

const FIRST: int = 4 # The page after [constant Gen3SummaryScreen.LAST].
const AREAS: Dictionary = {&"ruby": Rect2i(11, 3, 18, 16), &"emerald": Rect2i(11, 3, 18, 16), &"firered": Rect2i(16, 3, 13, 16)} # The cells a page writes in, inside its frame.
const STATS: Array[String] = ["hp", "attack", "defense", "speed", "special_attack", "special_defense"]


static func count() -> int:
	return Gen2ModHost.instance().stats_pages().size()


static func title(page: int) -> String:
	return String(Gen2ModHost.instance().stats_pages()[page - FIRST].get("title", ""))


static func snapshot(data: GameData, facts: Gen3SummaryFacts, mon: Dictionary, area: Vector2i) -> Dictionary: # [method Gen2MonStatsScreen.snapshot]'s names, with IVs and EVs for DVs and stat experience.
	var row: Dictionary = data.species(int(mon["species"]))
	var gained: Dictionary = facts.experience(mon)
	var moves: Array = []
	for slot: int in (mon["moves"] as Array).size():
		if int(mon["moves"][slot]) != 0:
			moves.append({"name": String(data.move(int(mon["moves"][slot]))["name"]), "pp": int(mon["pp"][slot]), "max_pp": Gen3Mon.slot_max_pp(data, mon, slot)})
	return {"generation": RomRegistry.GEN3, "area": Rect2i(Vector2i.ZERO, area), "egg": false, "species": int(mon["species"]), "dex_number": facts.dex_number(mon), "species_name": String(row["name"]),
		"nickname": String(mon["nickname"]), "level": int(mon["level"]), "gender": facts.gender(mon), "shiny": Gen3Mon.is_shiny(mon), "hp": int(mon["hp"]), "max_hp": Gen3Mon.max_hp(mon),
		"status": int(mon["status"]), "fainted": int(mon["hp"]) <= 0, "types": (row["types"] as Array).map(func(type: Variant) -> String: return data.type_name(int(type))),
		"ivs": _by_stat(mon["ivs"]), "evs": _by_stat(mon["evs"]), "stats": _by_stat(mon["stats"]), "personality": int(mon["personality"]), "nature": int(mon["personality"]) % 25,
		"friendship": int(mon.get("friendship", 0)), "item_name": data.item_name(int(mon["item"])) if int(mon["item"]) != 0 else "", "moves": moves,
		"ot_id": int(mon["ot_id"]) & 0xFFFF, "ot_name": String(mon["ot_name"]), "exp": int(gained["points"]), "to_next": int(gained["next"])}


static func _by_stat(values: Array) -> Dictionary:
	var out: Dictionary = {}
	for index: int in STATS.size():
		out[STATS[index]] = int(values[index])
	return out


static func picture(view: Gen3SummaryView, screen: Gen3SummaryScreen, page: int) -> Image: # The window and what the mod wrote in it, over nothing.
	var area: Rect2i = AREAS[view.engine]
	var box := Gen3MenuBox.new(view.data, view.engine, screen.setting("frame"))
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	box.window(canvas, area)
	var written: Variant = (Gen2ModHost.instance().stats_pages()[page - FIRST]["build"] as Callable).call(snapshot(view.data, view.facts, screen.mon, area.size))
	for placement: Variant in written if written is Array else []:
		if placement is Dictionary:
			_place(canvas, box, area, placement)
	return canvas.image


static func _place(canvas: Gen3Canvas, box: Gen3MenuBox, area: Rect2i, placement: Dictionary) -> void:
	if placement.has("divider"):
		var column: int = int(placement["divider"])
		if column >= 0 and column < area.size.x:
			canvas.fill(Rect2i((area.position.x + column) * 8 + 3, area.position.y * 8, 1, area.size.y * 8), box.ink[1])
		return
	var at: Vector2i = placement.get("at", Vector2i.ZERO)
	if not Rect2i(Vector2i.ZERO, area.size).has_point(at):
		return
	var pen: Vector2i = (area.position + at) * 8
	if bool(placement.get("right", false)):
		box.font.draw_right(canvas.image, pen + Vector2i(8, 0), String(placement.get("text", "")), box.ink)
	else:
		box.text(canvas, pen, String(placement.get("text", "")))
