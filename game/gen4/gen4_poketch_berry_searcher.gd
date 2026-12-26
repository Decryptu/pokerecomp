class_name Gen4PoketchBerrySearcher
extends Gen4PoketchMap
## `berry_searcher`: where berries are ripe, looked up again when the screen is touched.

const LEGEND := Rect2i(18, 20, 8, 2)
const BERRY: int = 7
const MOST: int = 64
const COARSE: int = 6
const EVERY: int = 3 ## Steps for each size of the mosaic.
const LOOK: StringName = &"SEQ_SE_DP_DENSI12"

var _berries: Array[Gen4Sprite] = []
var _mosaic: Gen4PoketchMosaic
var _since: int = 0


func open() -> void:
	put_map(116, 0, 2)
	text_box(LEGEND).write(font(), text(Bank.BERRIES, 0))
	_mosaic = Gen4PoketchMosaic.new()
	surface.add_child(_mosaic)
	_show()


func close() -> void:
	_mosaic.queue_free()


func _show() -> void: ## `SetBerryPositions`
	for one: Gen4Sprite in _berries:
		remove(one)
	_berries.clear()
	for place: Vector2i in ripe(Gen4Tables.of(files, &"poketch_berry_places"), watch.field().memory.get("patches", [])):
		_berries.append(add(_look, BERRY, spot(place), 1))


static func ripe(places: PackedByteArray, patches: Array) -> Array[Vector2i]: ## `GetReadyBerryPatches`; a ripe one hides its neighbours in the list that stand on the same square of the map.
	var out: Array[Vector2i] = []
	var index: int = 0
	while index < mini(places.size() / 2, patches.size()) and out.size() < MOST:
		if bool(patches[index].grows) and int(patches[index].stage) == Gen4FieldBerries.Stage.FRUIT:
			out.append(_place(places, index))
			while index + 1 < places.size() / 2 and _place(places, index + 1) == out[-1]:
				index += 1
		index += 1
	return out


static func _place(places: PackedByteArray, index: int) -> Vector2i:
	return Vector2i(places[index * 2], places[index * 2 + 1])


func step() -> void:
	follow()
	if _mosaic.grain > 0:
		_since += 1
		if _since == 1 and _mosaic.grain == COARSE:
			_show()
		elif _since > EVERY:
			_since = 1
			_mosaic.grain -= 1
	elif tapped() != Gen4Pad.NO_TOUCH:
		_mosaic.grain = COARSE
		_since = 0
		sound(LOOK)
