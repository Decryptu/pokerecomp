class_name Gen5DiplomaPage
extends Gen5PlacardPage

## The certificate of a whole Pokédex, Unova's (`chihou_zukan_award.c`) or the National one (`zenkoku_zukan_award.c`): it comes down to
## a jingle the first time, and hangs there when it is only looked at again.

const ARCHIVE: StringName = &"pokedex_award"
const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 1, Gen5Layout.SECOND: 2} ## A script's bank.
const COLOURS: int = 1 ## Members of the archive, each followed by the National one.
const TILES: int = 4
const DIPLOMA_MAP: int = 6
const RIBBON := Vector3i(3, 8, 9)
const RIBBONS: Array[Vector2i] = [Vector2i(15, 13), Vector2i(18, 17)] ## By sort, as all that follows.
const LINES: Array[Dictionary] = [
	{0: Rect2i(1, 3, 30, 3), 1: Rect2i(1, 7, 30, 9), 3: Rect2i(1, 16, 30, 5)}, {4: Rect2i(7, 4, 20, 3), 6: Rect2i(7, 8, 20, 9), 5: Rect2i(6, 17, 20, 5)},
]
const INKS: Array[Array] = [ ## With their shadows, and the black that hides what is under the diploma.
	[Color8(99, 90, 74), Color8(165, 156, 148), Color.BLACK], [Color8(74, 74, 57), Color8(132, 132, 99), Color.BLACK],
]
const UNDER: int = 3
const INK_ROW: int = 15
const OFFSET: int = 64 ## How far down it begins to come from.
const PACE: int = 4
const QUIET: int = 6
const JINGLE: StringName = &"SEQ_ME_HYOUKA6"

var _is_national: bool
var _is_new: bool
var _ribbon: Gen4Sprite
var _lines: Array[Gen4Window] = []


func _init(game_data: GameData, state: Gen4State, is_national: bool, is_new: bool) -> void:
	super(game_data, state)
	_is_national = is_national
	_is_new = is_new


func step(now: Gen4Pad) -> void:
	super(now)
	if top.brightness > DARK and top.layer(PICTURE).scroll.y > 0:
		_hang(top.layer(PICTURE).scroll.y - PACE)


func _draw_picture() -> void:
	var sort: int = int(_is_national)
	top.colours.load(files, ARCHIVE, COLOURS + sort, 0, INK_ROW)
	paint(top, PICTURE, ARCHIVE, TILES + sort, DIPLOMA_MAP + sort, 1)
	top.set_priority(LABELS, 0)
	var under := PackedByteArray()
	under.resize(Nds2d.TILE_PIXELS)
	under.fill(UNDER)
	top.layer(LABELS).put_tiles(under, UNDER)
	top.layer(LABELS).fill(Rect2i(0, 24, 32, 8), UNDER | INK_ROW << 12)
	for index: int in INKS[sort].size():
		top.colours.set_colour(INK_ROW * Gen4Palette.ROW + 1 + index, INKS[sort][index])
	var texts: PackedStringArray = data.gen4_text(GameData.GEN5_SCRIPT_TEXTS + TEXTS[Gen5Layout.family(data.id)])
	for line: int in LINES[sort]:
		var window: Gen4Window = top.window(LABELS, LINES[sort][line], INK_ROW)
		window.colours(1, 2, 0)
		Gen5Printer.new(window, Gen5Font.of(data), Gen4Text.filled(texts[line], {0: _state.player_name})).finish()
		_lines.append(window)
	top.sprite_colours.load(files, ARCHIVE, 0)
	_ribbon = top.sprite(Gen4Cells.open(files, ARCHIVE, RIBBON.x, RIBBON.y, RIBBON.z), 1 - sort, RIBBONS[sort], 1)
	_ribbon.speed = Gen4Sprite.SPEED
	_hang(OFFSET if _is_new else 0)


func _hang(above: int) -> void:
	for window: Gen4Window in _lines:
		window.position.y += top.layer(PICTURE).scroll.y - above
	for number: int in [PICTURE, LABELS]:
		top.layer(number).scroll.y = above
	_ribbon.position = RIBBONS[int(_is_national)] - Vector2i(0, above)


func _tell() -> void:
	if _is_new:
		sounds.append({"kind": "fade_out_music", "frames": QUIET})
		await wait(QUIET)
		sounds.append({"kind": "fanfare", "id": JINGLE})
	await super()


func _present() -> void:
	while _is_new and (top.layer(PICTURE).scroll.y > 0 or playing(&"fanfare")):
		await stepped
