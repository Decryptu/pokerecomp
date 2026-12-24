class_name Gen3MapTransition
extends Gen3Scene # fldeff_flash.c's `CB2_DoChangeMap`: the rings of light into and out of a cave, and Kanto's picture of the place ahead. Options: what [method between] answers.

const ROW_BYTES: int = 16 # `sMapPreviewScreenData`: section, kind, flag and three pointers.
const CAVE: int = 0 # `MPS_TYPE_CAVE`, which shows its picture before the map loads.
const FOREST: int = 1 # `MPS_TYPE_FOREST`, which [Gen3MapPreview] lays over the map.
const NEITHER: int = -1
const FIRST_VISIT: int = 120
const LATER_VISIT: int = 40
const RING_BANK: int = 14
const RING_CELLS := Vector2i(30, 20)
const PICTURE_BANK: int = 13
const NAME_WIDTH: int = 104
const NAME_BANK: int = 14
const NAME_INK := Vector2i(4, 3) # What the cartridge reads past its colours that were never given room.
const FULL: int = 16
const OPAQUE: int = -1

var _assets: Gen3Assets
var _looks: Array = [] # `[colours, share, backdrop]` for each frame left of the rings.
var _picture: int = NEITHER
var _time: int = 0
var _begun: int = 0


func _init(game_data: GameData, options: Dictionary = {}) -> void:
	super(game_data)
	help_for = Gen3HelpTopics.OFF
	_assets = data.gen3_assets(&"transition")
	_picture = int(options.get("picture", NEITHER))
	_time = duration(bool(options.get("first", false)))
	if _picture == NEITHER:
		_looks = _enter_looks() if bool(options.get("enter", true)) else _exit_looks()


static func between(screen: Gen3FieldScreen) -> Dictionary: # `TryDoMapTransition` for the warp about to load; empty without one.
	var from: Dictionary = screen.host.objects.camera.header
	var target: Dictionary = screen.host.warps.destination
	var to: Dictionary = screen.data.world_map_header(int(target["group"]), int(target["number"]))
	if pictured(screen.data, from, to) == CAVE:
		var section: int = int(to["region_map_section"])
		return {"picture": section, "first": not screen.host.objects.events.flag_get(int(_row(screen.data, section)["flag"]))}
	var types := Vector2i(int(from.get("map_type", 0)), int(to.get("map_type", 0)))
	for enter: bool in [true, false]:
		if crosses(types.x if enter else types.y, types.y if enter else types.x):
			return {"enter": enter}
	return {}


static func crosses(above: int, below: int) -> bool: # `sTransitionTypes`.
	return below == Gen3FieldInput.MAP_TYPE_UNDERGROUND and above in Gen3FieldInput.MAP_TYPES_ABOVE_CAVES


static func pictured(game_data: GameData, from: Dictionary, to: Dictionary) -> int: # `MapHasPreviewScreen`'s kind for a step into another section.
	var section: int = int(to.get("region_map_section", NEITHER))
	return NEITHER if section == int(from.get("region_map_section", NEITHER)) else int(_row(game_data, section).get("kind", NEITHER))


static func _row(game_data: GameData, section: int) -> Dictionary:
	var rows: PackedByteArray = game_data.gen3_assets(&"region_map").bytes("previews")
	for at: int in range(0, rows.size(), ROW_BYTES):
		if rows[at] == section:
			return {"kind": rows[at + 1], "flag": rows.decode_u16(at + 2)}
	return {}


static func duration(first: bool) -> int: # `MapPreview_GetDuration`.
	return FIRST_VISIT if first else LATER_VISIT


static func art(game_data: GameData, section: int, palettes: PackedByteArray) -> Image: # `MapPreview_LoadGfx` under its name; [param palettes] are the three banks as they stand.
	var assets: Gen3Assets = game_data.gen3_assets(&"region_map")
	var colors := PackedInt32Array()
	colors.resize(PICTURE_BANK * 16)
	colors.append_array(Gen3Canvas.colors(palettes))
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	canvas.draw(Gen3Canvas.tilemap(assets.bytes("preview_tiles_%d" % section), assets.bytes("preview_map_%d" % section), colors, RING_CELLS, {"stride": 32}), Vector2i.ZERO)
	canvas.fill(Rect2i(0, 0, NAME_WIDTH, 16), colors[NAME_BANK * 16 + 1])
	var letters := Gen3Font.new(game_data.gen3_assets(&"ui"), &"firered")
	var name: PackedByteArray = Gen3RegionMap.new(game_data).title(section)
	letters.draw(canvas.image, Vector2i(letters.centered(NAME_WIDTH, name), 2), name, PackedInt32Array([colors[NAME_BANK * 16 + NAME_INK.x], colors[NAME_BANK * 16 + NAME_INK.y]]))
	return canvas.image


func _step() -> void:
	if _picture != NEITHER:
		_show_picture()
	elif _looks.size() > 1:
		_looks.pop_front()
	else:
		finish()


func _show_picture() -> void: # `Task_MapPreviewScreen_0`.
	match _begun:
		0:
			fade(-1, FULL, 0)
			_begun = 1
		1 when not fading():
			_time -= 1
			if _time < 0 or PokeButton.B in held:
				fade(-2, 0, FULL, WHITE)
				_begun = 2
		2 when not fading():
			_picture = NEITHER
			_looks = _enter_looks()


func picture() -> Image:
	if _picture != NEITHER:
		var canvas := Gen3Canvas.new()
		if _begun > 0:
			canvas.draw(cached(["art", _picture], art.bind(data, _picture, data.gen3_assets(&"region_map").bytes("preview_palette_%d" % _picture))), Vector2i.ZERO)
			canvas.fade(shade, shade_color)
		return canvas.image
	return cached(_looks[0], _rings.bind(_looks[0][0], _looks[0][1], _looks[0][2]))


func _rings(colors: PackedByteArray, share: int, back: int) -> Image:
	var shown: PackedByteArray = colors.duplicate()
	if share != OPAQUE:
		for index: int in 16:
			shown.encode_u16(index * 2, _mixed(colors.decode_u16(index * 2), share, back))
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(back))
	canvas.draw(Gen3Canvas.tilemap(_assets.bytes("cave_tiles"), _assets.bytes("cave_map"), Gen3Canvas.colors(shown), RING_CELLS, {"bank": RING_BANK, "stride": 32}), Vector2i.ZERO)
	return canvas.image


static func _mixed(color: int, share: int, back: int) -> int: # `BLDALPHA_BLEND(share, 16)`.
	var out: int = 0
	for shift: int in [0, 5, 10]:
		out |= mini(((color >> shift & 31) * share >> 4) + (back >> shift & 31), 31) << shift
	return out


func _enter_looks() -> Array: # `Task_FlashTransition_Enter_1` to `_3`: from white, the dark grows out of the middle.
	var colors: PackedByteArray = _white()
	var out: Array = [[colors, OPAQUE, WHITE], [colors, OPAQUE, WHITE], [colors, OPAQUE, WHITE]]
	for count: int in range(0, 16, 2):
		colors = _loaded(colors, 15 - count, count + 1)
		out.append([colors, OPAQUE, BLACK])
	for share: int in range(FULL, -1, -1):
		out.append([colors, share, BLACK])
	return out


func _exit_looks() -> Array: # `Task_FlashTransition_Exit_1` to `_4`: from black, light until all is white.
	var colors: PackedByteArray = _loaded(_white(), 8, 8)
	var out: Array = [[colors, 0, BLACK], [colors, 0, BLACK], [colors, 0, BLACK]]
	for share: int in FULL + 1:
		out.append([colors, share, BLACK])
	for count: int in 8:
		colors = _loaded(colors, count + 8, 8 - count)
		out.append([colors, FULL, BLACK])
	for index: int in 9:
		out.append([colors, FULL, WHITE])
	return out


func _loaded(colors: PackedByteArray, first: int, count: int) -> PackedByteArray:
	var out: PackedByteArray = _assets.bytes("cave_palette").slice(first * 2, (first + count) * 2)
	out.append_array(colors.slice(count * 2))
	return out


static func _white() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(32)
	for index: int in 16:
		out.encode_u16(index * 2, WHITE)
	return out
