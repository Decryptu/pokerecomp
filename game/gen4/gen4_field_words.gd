class_name Gen4FieldWords
extends RefCounted

## What the field's scripts write over the map: the rows of [Gen4Field] that go to the message box,
## to signposts, choices and the windows beside them. Each is met by the method named after it.

const PREVIEW := Rect2i(10, 5, 10, 10) ## A Pokémon's picture, in tiles.
const PREVIEW_LAYER: int = 3
const PREVIEW_MOVES: Array[int] = [1, 8, 32, 4, 4, 4, 1] ## How long each frame lasts, its two pictures by turns (`pokemon_preview_anim`).
const FLOOR_SIZE := Vector2i(11, 4)
const SHARDS: int = 4
const SHARDS_SIZE := Vector2i(10, 16)
const SHARD_TEXTS: int = 361 ## Platinum alone has the move tutors paid with them.
const SHARD_NAMES: int = 273
const BLACK_OUT := Rect2i(4, 5, 25, 15)
const BLACK_OUT_STEPS: int = 8

var talk: Gen4Talk
var _page_ref: WeakRef
var _shown: Array[Node] = [] ## The Pokémon's picture and its window.
var _picture: Gen4Sprite
var _dark: Array[Node] = []
var _pad := Gen4Pad.new()


func _init(page: Gen4FieldPage) -> void:
	_page_ref = weakref(page)
	talk = Gen4Talk.new(page, page.state.options)


func _page() -> Gen4FieldPage:
	return _page_ref.get_ref()


func step(pad: Gen4Pad) -> void:
	_pad = pad
	talk.step(pad)


func close() -> void:
	talk.close()
	on_close_picture({})


func _said() -> Variant:
	return null if talk.printing() else true


func on_open_box(_row: Dictionary) -> void:
	talk.open_box()


func on_close_box(row: Dictionary) -> void:
	if not row.get("keep", false):
		talk.close_box()


func on_say(row: Dictionary) -> void:
	talk.say(row["text"], row)
	if not row.get("instant", false):
		_page().until(_said)


func on_hush(_row: Dictionary) -> void:
	talk.hush()


func on_notice(row: Dictionary) -> void: ## Said by nobody, and gone at a press.
	var keep: bool = row.get("keep", false)
	talk.say(row["text"])
	_page().until(func() -> Variant:
		if talk.printing() or not (_pad.hit(PokeButton.A) or _pad.hit(PokeButton.B) and not keep):
			return null
		if not keep:
			talk.close_box()
		return true)


func on_wait_mark(row: Dictionary) -> void:
	talk.wait_mark(row["on"])


func on_sign(row: Dictionary) -> void:
	talk.sign(row["type"], row["picture"])


func on_slide(row: Dictionary) -> void:
	talk.slide(row["up"])


func on_yes_no(_row: Dictionary) -> void:
	talk.yes_no()
	_page().until(_choice)


func on_choose(row: Dictionary) -> void:
	talk.choose(row["rows"], row)
	_page().until(_choice if not row.get("place", false) else func() -> Variant:
		return null if _choice() == null else [talk.answer, talk.left_at.x, talk.left_at.y])


func _choice() -> Variant:
	return null if talk.answer == Gen4List.NOTHING else talk.answer


func on_purse(row: Dictionary) -> void:
	talk.purse(StringName(row["what"]), Vector2i(row["x"], row["y"]), row["amount"])


func on_close_purse(_row: Dictionary) -> void:
	for kind: StringName in [&"money", &"coins", &"points", &"savings", &"athlete_points", &"floor"]:
		talk.close_purse(kind)


func on_floor(row: Dictionary) -> void: ## `FieldMenu_ShowCurrentFloorWindow`
	talk.note(&"floor", Rect2i(Vector2i(row["x"], row["y"]), FLOOR_SIZE), [[row["title"], Vector2i.ZERO], [row["floor"], row["at"]]])


func on_shards(row: Dictionary) -> void: ## `FieldMenuManager_NewMoveTutorCostWindow`
	var texts: PackedStringArray = _page().data.gen4_text(SHARD_TEXTS)
	var lines: Array = []
	for colour: int in SHARDS:
		lines.append([texts[SHARD_NAMES + colour], Vector2i(0, 2 * colour * Gen4Font.HEIGHT)])
		lines.append([Gen4Text.filled(texts[SHARD_NAMES + SHARDS], {0: Gen4SummaryText.padded(row["costs"][colour], 3)}), Vector2i(0, (2 * colour + 1) * Gen4Font.HEIGHT)])
	talk.note(&"shards", Rect2i(Vector2i(row["x"], row["y"]), SHARDS_SIZE), lines)


func on_close_shards(_row: Dictionary) -> void:
	talk.close_purse(&"shards")


func on_save_info(row: Dictionary) -> void:
	talk.save_info(_page().state, _page().place_name(row["map"]))


func on_close_save_info(_row: Dictionary) -> void:
	talk.close_purse(&"save")


func on_picture(row: Dictionary) -> void: ## `DrawPokemonPreview`
	on_close_picture({})
	var page: Gen4FieldPage = _page()
	var window: Gen4Window = page.text_window(page.top, PREVIEW_LAYER, PREVIEW)
	window.fill(Gen4Font.PAPER)
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	var mon: Dictionary = {"species": row["species"], "gender": row["gender"], "form": row["form"], "personality": row["personality"], "shiny": false, "egg": false}
	var drawn: Array = Gen4Pics.picture(page.data, mon)
	var cells: Gen4Cells = drawn[0]
	var frames: Array = []
	for index: int in PREVIEW_MOVES.size():
		frames.append({"cell": index % 2, "time": PREVIEW_MOVES[index], "x": 0, "y": 0, "turn": 0, "scale_x": 1.0, "scale_y": 1.0})
	cells.sequences = [{"mode": 1, "loop": 0, "frames": [frames[0]]}, {"mode": 1, "loop": 0, "frames": frames}]
	_picture = page.top.sprite(cells, 0, PREVIEW.get_center() * Nds2d.TILE, 0, 0)
	_picture.palette = Gen4Palette.new()
	_picture.palette.put(drawn[1])
	_shown = [_picture, window]


func on_picture_moves(_row: Dictionary) -> void:
	if _picture != null:
		_picture.speed = Gen4Sprite.SPEED
		_picture.play(1)


func on_wait_picture(_row: Dictionary) -> void:
	_page().until(func() -> Variant: return true if _picture == null or _picture.finished() else null)


func on_close_picture(_row: Dictionary) -> void:
	for node: Node in _shown:
		node.queue_free()
	_shown = []
	_picture = null


func on_carving(row: Dictionary) -> void:
	var carved := Gen4AlphInscription.new(_page(), row["wall"])
	_page().until(func() -> Variant: return true if carved.gone(_pad) else null)


func on_cup(row: Dictionary) -> void:
	talk.note(&"cup", row["area"], row["lines"])
	_page().until(func() -> Variant:
		if not (_pad.hit(PokeButton.A) or _pad.hit(PokeButton.B)):
			return null
		talk.close_purse(&"cup")
		return true)


func on_wait_press(_row: Dictionary) -> void:
	_page().until(func() -> Variant: return true if _pad.hit(PokeButton.A) or _pad.hit(PokeButton.B) else null)


func on_athlete_data(row: Dictionary) -> void:
	var cards := Gen4AthleticsCards.new(_page().data, _page().state)
	talk.note(&"athlete_data", Gen4AthleticsCards.AREA, cards.lines(row["part"]))
	_page().until(func() -> Variant:
		if not cards.gone(_page(), _pad):
			return null
		talk.close_purse(&"athlete_data")
		return true)


func on_black_out(row: Dictionary) -> void: ## `sub_020529C4`: on black, until a button.
	var page: Gen4FieldPage = _page()
	page.view.visible = false
	var ground := ColorRect.new()
	ground.color = Color.BLACK
	ground.size = Vector2(Gen4Surface.SIZE)
	ground.z_index = Gen4Surface.plane(3, 0)
	page.top.add_child(ground)
	var window: Gen4Window = page.text_window(page.top, talk.layer, BLACK_OUT)
	window.fill(0)
	window.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
	var line: int = 0
	var font: Gen4Font = Gen4Font.of(page.data)
	var lines: PackedStringArray = String(row["text"]).split("\n")
	var widest: int = 0
	for text: String in lines:
		widest = maxi(widest, font.text_width(text))
	for text: String in lines:
		window.write(font, text, (BLACK_OUT.size.x * Nds2d.TILE - widest) / 2 - 4, line * Gen4Font.HEIGHT)
		line += 1
	_dark = [ground, window]
	page.fade(Gen4Page.DARK, 0, BLACK_OUT_STEPS, 1, func() -> void: page.until(_leave_dark))


func _leave_dark() -> Variant:
	var page: Gen4FieldPage = _page()
	if not (_pad.hit(PokeButton.A) or _pad.hit(PokeButton.B)) or page.fading():
		return null
	page.until(func() -> Variant: return null)
	page.fade(0, Gen4Page.DARK, BLACK_OUT_STEPS, 1, func() -> void:
		for node: Node in _dark:
			node.queue_free()
		_dark = []
		page.view.visible = true
		page.answer())
	return null
