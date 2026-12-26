class_name Gen4HeartGoldWordsButtons
extends Gen4WordsButtons
## HeartGold's buttons right of what is said, the one that takes their place while a word is looked up, and the two tabs
## behind the kinds of words (`ov102_021EB1F8`).

const OVER: int = 0 ## The background with the buttons.
const BUTTONS_MAP: int = 14
const TABS_MAP: int = 15
const BOTH := Rect2i(0, 0, 9, 7) ## Of the buttons' map,
const BOTH_AT := Vector2i(23, 13)
const LAST := Rect2i(0, 7, 8, 4) ## and the last one.
const LAST_AT := Vector2i(24, 20)
const TEXT_AREAS: Array[Rect2i] = [Rect2i(24, 14, 7, 2), Rect2i(24, 17, 7, 2), Rect2i(25, 21, 6, 2)]
const PLACES: Array[Vector2i] = [Vector2i(220, 120), Vector2i(220, 144)]
const TAB := Vector2i(11, 6)
const TABS_AT: Array[Vector2i] = [Vector2i(2, 0), Vector2i(19, 0)]
const TAB_NAMES: Array[Vector2i] = [Vector2i(24, 6), Vector2i(160, 6)] ## Pixels.
const TAB_NAME := Vector2i(9, 4)

var _over: Gen4Layer
var _maps: Array[Dictionary] = []


func _open(cells: Gen4Cells) -> void:
	_over = _surface.layer(OVER)
	for member: int in [BUTTONS_MAP, TABS_MAP]:
		_maps.append(Nds2d.screen(_data.gen4_files().unpacked(_archive(), member)))
	var texts: PackedStringArray = _data.gen4_text(TEXTS[&"heartgold"])
	for index: int in TEXT_AREAS.size():
		var name: Gen4Window = _surface.window(OVER, TEXT_AREAS[index], ROW)
		name.fill(PAPER)
		name.colours(3, 1, PAPER)
		name.write_centred(Gen4Font.of(_data, Gen4Font.BUTTONS), texts[index])
		_names.append(name)
	_cursor = _surface.sprite(cells, CURSOR, PLACES[0], 0, 5)
	show_both(true)
	_show_last(false)
	show_mode(Gen4WordsGroups.Mode.KINDS)


func name_tabs(texts: PackedStringArray) -> void: ## Sprites on the hardware, with a sprite's colours.
	for mode: int in TABS_AT.size():
		var name: Gen4Window = _surface.window(LAYER, Rect2i(Vector2i.ZERO, TAB_NAME))
		name.position = TAB_NAMES[mode]
		name.palette = _surface.sprite_colours
		name.colours(14, 15, 0)
		var lines: PackedStringArray = texts[mode].split("\n")
		for line: int in lines.size():
			name.write_centred(Gen4Font.of(_data, Gen4Font.BUTTONS), lines[line], (2 - lines.size()) * 8 + line * 16)


func show_mode(chosen: int) -> void:
	for mode: int in TABS_AT.size():
		_layer.copy_map(_maps[1]["entries"], _maps[1]["width"], Rect2i(Vector2i(0, TAB.y if mode == chosen else 0), TAB), TABS_AT[mode])


func show_both(shown: bool) -> void:
	_put(BOTH, BOTH_AT, shown)
	_names[0].visible = shown
	_names[1].visible = shown


func _show_last(shown: bool) -> void:
	_put(LAST, LAST_AT, shown)
	_names[2].visible = shown


func _put(from: Rect2i, to: Vector2i, shown: bool) -> void:
	if shown:
		_over.copy_map(_maps[0]["entries"], _maps[0]["width"], from, to)
	else:
		_over.fill(Rect2i(to, from.size), 0)


func _spot() -> Vector2i:
	return PLACES[at]


func make_way(gone: bool) -> void:
	if gone:
		leave()
	show_both(not gone)
	_show_last(gone)
