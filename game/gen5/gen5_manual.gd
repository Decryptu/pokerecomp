class_name Gen5Manual
extends RefCounted

## What the in-game manual can tell (`manual_data.c`): its categories, their titles and the pages of each.

enum Member { CATEGORIES = 9, CATEGORY_OFFSETS, TITLES, TITLE_OFFSETS }
enum Condition { NONE, C_GEAR, CLEARED, MEDALS, HABITATS }
const ARCHIVE: StringName = &"manual"
const PICTURES: StringName = &"manual_image"
const READ: String = "manual_read" ## In `state.extra`: the titles that were opened.
const CATEGORY_NAME: int = 1 ## Words of a category.
const CATEGORY_COUNT: int = 2
const TITLE_NAME: int = 3 ## Words of a title.
const TITLE_CONDITION: int = 4
const TITLE_FLAG: int = 5
const TITLE_COUNT: int = 6

var categories: Array[Dictionary] = [] ## `{name, titles}`; those with nothing to read yet are left out.
var titles: Array[Dictionary] = [] ## `{name, flag, pages: [[text, picture]]}`, names and texts by their number.
var cover: int
var _state: Gen5State
var _files: Gen4Files


func _init(files: Gen4Files, state: Gen5State) -> void:
	_files = files
	_state = state
	cover = files.count(PICTURES) - 1
	var by_number: Dictionary[int, Dictionary] = {}
	var words: Array[PackedInt32Array] = _records(Member.TITLES)
	for number: int in words.size():
		if _is_open(words[number][TITLE_CONDITION]):
			by_number[number] = _title(words[number])
	titles.assign(by_number.values())
	for row: PackedInt32Array in _records(Member.CATEGORIES):
		var own: Array[Dictionary] = []
		for index: int in row[CATEGORY_COUNT]:
			if by_number.has(row[CATEGORY_COUNT + 1 + index]):
				own.append(by_number[row[CATEGORY_COUNT + 1 + index]])
		if not own.is_empty():
			categories.append({"name": row[CATEGORY_NAME], "titles": own})


func _records(member: Member) -> Array[PackedInt32Array]: ## Each up to the end of the file.
	var bytes: PackedByteArray = _files.unpacked(ARCHIVE, member)
	var offsets: PackedByteArray = _files.unpacked(ARCHIVE, member + 1)
	var out: Array[PackedInt32Array] = []
	for index: int in offsets.decode_u16(0):
		var row := PackedInt32Array()
		for at: int in range(offsets.decode_u16(2 + index * 2), bytes.size() - 1, 2):
			row.append(bytes.decode_u16(at))
		out.append(row)
	return out


func _title(words: PackedInt32Array) -> Dictionary:
	var pages: Array = []
	for index: int in words[TITLE_COUNT]:
		var at: int = TITLE_COUNT + 1 + index * 2
		pages.append([words[at], words[at + 1]])
	return {"name": words[TITLE_NAME], "flag": words[TITLE_FLAG], "pages": pages}


func _is_open(condition: int) -> bool:
	match condition:
		Condition.C_GEAR:
			return bool(_state.extra.get("c_gear", false))
		Condition.CLEARED:
			return _state.flag(Gen5ScriptProgress.HALL_OF_FAME)
		Condition.MEDALS:
			return Gen5Medals.status(_state, 0) == Gen5Medals.Status.OBTAINED
		Condition.HABITATS:
			return Gen5Dex.new(_files, _state).has_habitats()
	return condition == Condition.NONE


func is_new(title: Dictionary) -> bool:
	return not (_state.extra.get(READ, {}) as Dictionary).has(str(title.flag))


func read(title: Dictionary) -> void:
	(_state.extra.get_or_add(READ, {}) as Dictionary)[str(title.flag)] = true


func picture(number: int) -> ImageTexture: ## Null for a page without one.
	if number >= _files.count(PICTURES):
		return null
	var pixels: PackedByteArray = NdsTexture.direct(_files.unpacked(PICTURES, number), 0, Gen4Surface.SIZE)
	return ImageTexture.create_from_image(Image.create_from_data(Gen4Surface.SIZE.x, Gen4Surface.SIZE.y, false, Image.FORMAT_RGBA8, pixels))
