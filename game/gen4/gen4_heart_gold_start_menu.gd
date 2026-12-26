class_name Gen4HeartGoldStartMenu
extends Gen4StartMenu

## HeartGold's START menu while it is open (`start_menu.c`, `overlay_27`): the cursor on the board of
## the lower screen, and the band over the top one.

const BAND := Vector2i(12, 13) ## Tiles and map.
const BAND_COLOURS: int = 15
const BAND_ROW: int = 14
const BAND_LAYER: int = 3
const ARROW := Vector4i(64, 62, 63, 61) ## Picture, cells, animation and colours.
const ARROW_AT := Vector2i(100, 144)

var touched: bool = false ## What was chosen last was chosen with the pen.
var _lower: Gen4HeartGoldLowerMenu
var _band: Gen4Layer
var _arrow: Gen4Sprite


func _init(page: Gen4FieldPage, from: StringName, more: Array) -> void:
	_lower = page.lower
	_lower.open(more)
	_actions = _lower.panel.menu
	at = Gen4HeartGoldStartMenuRules.first(_actions, from)
	_lower.panel.choose(at)
	_band = page.top.layer(BAND_LAYER)
	page.top.colours.load(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, BAND_COLOURS, BAND_ROW, 1)
	_band.load_tiles(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, BAND.x)
	_band.load_map(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, BAND.y)
	_arrow = page.top.sprite(Gen4Cells.open(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, ARROW.x, ARROW.y, ARROW.z), 0, ARROW_AT)
	_arrow.palette = Gen4Palette.new(Gen4Palette.ROW)
	_arrow.palette.load(page.files, Gen4HeartGoldLowerMenuPanel.ARCHIVE, ARROW.w, 0, 1)
	_arrow.speed = Gen4Sprite.SPEED


func step(pad: Gen4Pad) -> StringName:
	heard = null
	var under: int = _lower.panel.touched(pad)
	touched = under >= 0
	if touched:
		at = under
		_lower.panel.choose(at)
	if touched or pad.hit(PokeButton.A):
		heard = &"SEQ_SE_DP_SELECT"
		return action()
	if pad.hit(PokeButton.B) or pad.hit(PokeButton.X) or _lower.panel.title_touched(pad):
		heard = &"SEQ_SE_GS_GEARCANCEL"
		return CLOSE
	_move(Vector2i(int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT)), int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))))
	return &""


func _move(way: Vector2i) -> void:
	var to: int = Gen4HeartGoldStartMenuRules.moved(_actions, at, way)
	if to == at:
		return
	at = to
	_lower.panel.choose(at, Gen4HeartGoldLowerMenuPanel.Look.ALONG if way.y != 0 else Gen4HeartGoldLowerMenuPanel.Look.ASIDE)
	heard = &"SEQ_SE_DP_SELECT78"


func close() -> void:
	_band.clear()
	_arrow.get_parent().remove_child(_arrow)
	_arrow.free()
	_lower.shut(touched)
