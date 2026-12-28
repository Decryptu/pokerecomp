class_name Gen5FieldPortrait
extends RefCounted
## A Pokémon's picture in a window over the map (`script_command_pokemon_display.c`).

const AREA := Rect2i(10, 3, 12, 12)
const AT := Vector2i(128, 72)
const COLOURS_ROW: int = 6
const SEEN_FOR: int = 16 ## Steps before a button puts it away.

var _page: Gen5FieldPage
var _picture: Gen4Sprite
var _seen: int = 0


func _init(page: Gen5FieldPage) -> void:
	_page = page


func on_portrait(row: Dictionary) -> void: ## Of a Pokémon, or how much higher the one that is there jumps.
	if row.has("lift"):
		_picture.position.y -= int(row["lift"])
		return
	close()
	var picture: Array = Gen5Pics.still(_page.data, row["mon"])
	_page.words.talk.panel(&"portrait", AREA, "", false)
	_page.top.sprite_colours.put(picture[1], COLOURS_ROW * Gen4Palette.ROW)
	_picture = _page.top.sprite(picture[0], 0, AT, 0, COLOURS_ROW)
	_picture.row = COLOURS_ROW


func on_close_portrait(_row: Dictionary) -> void:
	close()


func on_mon_preview(row: Dictionary) -> void:
	on_portrait({"mon": row})
	_seen = 0
	_page.until(func() -> Variant:
		_seen += 1
		var pad: Gen4Pad = _page.field.pad
		if _seen <= SEEN_FOR or not (pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
			return null
		close()
		return true)


func close() -> void:
	if _picture != null:
		_picture.queue_free()
		_page.words.talk.close_window(&"portrait")
	_picture = null
