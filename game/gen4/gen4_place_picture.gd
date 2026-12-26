class_name Gen4PlacePicture
extends RefCounted
## What is seen of a cave or tower of Johto and Kanto before the player stands in it (`map_preview_graphic.c`): a picture
## for the time of day, over the map and under the place's name.

const TABLE: StringName = &"table/place_pictures"
const ROW: int = 60 ## A map, a word nobody reads, and colours, tiles and map of a picture for each of four parts of the day.
const FIRST: int = 8
const PARTS: int = 4
const ARCHIVE: StringName = &"a/1/5/0"
const WHOLE: int = 16
const EVERY: int = 2 ## Frames for a sixteenth of it to go.

var _page: Gen4FieldPage
var _picture: Gen4Layer
var _going: int = 0


func _init(page: Gen4FieldPage) -> void:
	_page = page


static func members(files: Gen4Files, map: int, part: int = 0) -> PackedInt32Array: ## Empty for a place that has none.
	var table: PackedByteArray = files.member(TABLE)
	for at: int in range(0, table.size(), ROW):
		if table.decode_u32(at) == map:
			return table.slice(at + FIRST + mini(part, PARTS - 1) * 12).slice(0, 12).to_int32_array()
	return PackedInt32Array()


func on_place_picture(row: Dictionary) -> void:
	var files: Gen4Files = _page.files
	var named: PackedInt32Array = members(files, row["map"], row["part"])
	_picture = Gen4Layer.new()
	_picture.palette = Gen4Palette.new()
	_picture.palette.load(files, ARCHIVE, named[0])
	_picture.palette.flush()
	_picture.load_tiles(files, ARCHIVE, named[1])
	_picture.load_map(files, ARCHIVE, named[2])
	_picture.z_index = -1
	_picture.add_up(WHOLE, 0)
	_page.top.add_child(_picture)


func on_place_picture_goes(_row: Dictionary) -> void:
	_going = 0
	_page.add_task(_go)


func _go() -> bool:
	_going += 1
	var gone: int = _going / EVERY
	_picture.add_up(WHOLE - gone, gone)
	if gone < WHOLE:
		return false
	_picture.queue_free()
	_picture = null
	return true
