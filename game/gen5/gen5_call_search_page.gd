class_name Gen5CallSearchPage
extends Gen5XtransceiverPage
## The Xtransceiver of the C-Gear's wireless menu (`comm_call.c`), which looks for friends nearby until the player leaves.

const SEARCH_TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 27, Gen5Layout.SECOND: 29}
const SEARCHING: int = 28
const GLOW := Vector3i(2, 6, 10) ## The row of colours that comes and goes, the first that it takes, and how many there are.
const GLOW_TURN: int = 0x400

var _glow: PackedByteArray
var _angle: int = 0


func _init(field: Gen5Field) -> void:
	super(field, 0)


func _tell() -> void:
	var front: Gen4Layer = bottom.layer(Gen5CallList.Layer.FRONT)
	front.load_tiles(files, Gen5CallScreen.ARCHIVE, Gen5CallScreen.ROWS[_field.family]["pattern"])
	front.load_map(files, Gen5CallScreen.ARCHIVE, Gen5CallList.MAP)
	_glow = Nds2d.palette(files.unpacked(Gen5CallScreen.ARCHIVE, Gen5CallScreen.PATTERN_COLOURS[_field.state.gender]))
	top.colours.load(files, Gen5Common.ARCHIVE, Gen5Common.BAR_COLOURS, Gen5CallScreen.NOISE_ROW, 1)
	Gen5Common.load_bar(bottom, data, Gen5CallList.Layer.BAR, Gen5CallParty.Row5.BAR)
	var bar := Gen5TouchBar.new(bottom, data, Gen5CallPage.TOUCH_ROW, {Gen5TouchBar.Round.RETURN: Gen5TouchBar.RETURN_SPOT})
	var window: Gen5Window = Gen5CallPage.open_box(self, data.gen4_text(SEARCH_TEXTS[_field.family])[SEARCHING])
	fade(DARK, 0, FADE)
	var turn: int = 0
	while bar.step(pad) == Gen5TouchBar.Round.NONE:
		if bar.heard != &"":
			sound(bar.heard)
		window.dial(turn)
		turn += 1
		await stepped
	leave({"action": &"back"}, DARK, FADE)


func step(now: Gen4Pad) -> void:
	super(now)
	_angle += GLOW_TURN
	var part: int = clampi(int((sin(_angle * TAU / 0x10000) + 1) / 2 * GLOW.z), 0, GLOW.z - 1)
	bottom.colours.put(_glow, GLOW.x * Gen4Palette.ROW, Gen4Palette.ROW, (GLOW.y + part) * Gen4Palette.ROW)
