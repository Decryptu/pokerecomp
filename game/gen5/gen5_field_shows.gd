class_name Gen5FieldShows
extends RefCounted
## What lies over the field of Unova for a while (`fld3d_ci.c`): somebody's flight, an item held up, or the Pokémon that uses a move, over a still of the
## map. [Gen5FieldScenes] asks for them in rows `scene` and waits.

const CARD := Vector2i(128, 128) ## The texture that a Pokémon's picture goes into the middle of.
const FACE: Array[String] = ["poke_ci", "poke_ci_pl"]
const CALLS: int = 5 ## Steps until its cry,
const HEARD: int = 30 ## and how many it may take.
const HUSH: int = 8

const NOTE := Vector2i(8, 2) ## Tiles.
const SCENT := Color(31.0 / 31.0, 10.0 / 31.0, 23.0 / 31.0)

var _page: Gen5FieldPage
var _scene: Gen5CutIn
var _still: Gen5Still
var _mon: Dictionary = {}
var _scent := ColorRect.new()


func _init(page: Gen5FieldPage) -> void:
	_page = page
	_scent.color = SCENT
	_scent.size = Gen4Surface.SIZE
	_scent.visible = false
	page.top.add_child(_scent)


func on_scene(row: Dictionary) -> void:
	_page.field.scenes.shown = true
	_mon = row.get("mon", {})
	_still = Gen5Still.behind(_page.top, _page.view.camera, Gen5CutIn.dims(_page.files, row.number))
	_scene = Gen5CutIn.new(_page, _still, row.number, false, Callable() if _mon.is_empty() else _dress)


func on_field_away(_row: Dictionary) -> void: ## Something else is shown for a while: the land stays loaded.
	_page.answer()


func on_chatter(row: Dictionary) -> void: ## A small window of what a crowd says.
	var key: Array = [row.kind, row.number]
	if row.text == "":
		_page.words.talk.close_window(key)
	else:
		_page.words.talk.panel(key, Rect2i(row.at, NOTE), row.text)


func step() -> void:
	_scent.visible = _page.field.scenes.scent > 0
	_scent.color.a = _page.field.scenes.scent / float(Gen5FieldFade.FULL)
	_step_scene()


func _step_scene() -> void: ## Once the field has let the picture be seen.
	if _scene == null or _page.field.fades.running():
		return
	if _scene.done:
		_scene.step_fade()
	else:
		_scene.step()
	_page.field.fades.main = _page.top.brightness
	_page.field.fades.sub = _page.bottom.brightness
	if _called_out() and _scene.done and not _scene.fading():
		close()


func close() -> void:
	if _scene != null:
		_scene.close()
		_still.queue_free()
	_scene = null
	_page.field.scenes.shown = false


func _called_out() -> bool: ## `EventFieldEffectPokemonSpriteSub_ControlEffect`
	if _mon.is_empty():
		return true
	if _scene.frame == CALLS:
		_page.sounds.append({"kind": "cry", "species": _mon["species"], "form": _mon.get("form", 0)})
	elif _scene.frame == CALLS + HEARD and _page.playing(&"cry"):
		_page.sounds.append({"kind": "stop_cry", "frames": HUSH})
	return _scene.frame > CALLS and not _page.playing(&"cry")


func _dress(model: int, sheet: NdsTexture) -> void:
	if model != 0:
		return
	var face: Image = (Gen5Pics.still(_page.data, _mon)[0] as Gen4Cells).image(0)
	var card: Image = Image.create_empty(CARD.x, CARD.y, false, face.get_format())
	card.blit_rect(face, Rect2i(Vector2i.ZERO, face.get_size()), (CARD - face.get_size()) / 2)
	sheet.paint(FACE[0], FACE[1], card, Gen5Pics.words(_page.data, _mon))
