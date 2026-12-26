class_name Gen4PortraitPage
extends Gen4Page
## A photo of a Pokemon dressed up, at the television station, in Goldenrod's studio or after a contest
## (`ov22_0225B660.c`): in its frame on the upper screen, with whose it is and its title or its victory below. A or B leaves.

enum Kind { DRESS_UP, CONTEST } ## Of [constant Gen4SramClips.KEYS].

const PICTURES: StringName = Gen4DressUpFigure.PICTURES
const FRAME: int = 1 ## Backgrounds.
const BACKDROP: int = 2
const WRITING: int = 3
const PRIORITIES: Dictionary[int, int] = {WRITING: 0, FRAME: 1, BACKDROP: 2}
const STAGE_PRIORITY: int = 2
const FRAME_TILES: int = 125
const FRAME_COLOURS: int = 126
const FRAME_MAPS: Array[int] = [128, 127] ## By kind,
const FRAME_ROWS: Array[int] = [4, 3] ## and so are these.
const TEXT_ROW: int = 5
const BADGE := Vector3i(233, 232, 231) ## Its tiles, its cells and its motions, one for each contest and one more,
const BADGE_COLOURS: int = 234
const BADGE_ROWS: int = 6
const DRESSED_UP: int = 5
const BADGE_SPOTS: Array[Vector2i] = [Vector2i(48, 144), Vector2i(0, 144)]
const BACKDROP_AT := Vector2i(72, 16)
const RAISED := Vector2i(0, -40) ## The figure's way from where the photo says that it stands.
const LINES := Rect2i(0, 18, 32, 6) ## Tiles.
const LINES_LEFT: int = 3
const LINES_DOWN: Array[int] = [7, 27]
const MIDDLE: int = 128
const VICTORY_TEXT: int = 43
const OWNER_TEXT: int = 44
const TITLE_TEXT: int = 45
const UPWARD: int = 4 ## `FADE_TYPE_UPWARD_OUT` and its pair,
const DOWNWARD: int = 2 ## `FADE_TYPE_DOWNWARD_OUT`.

var photo: Dictionary ## As [Gen4ContestPhoto] keeps it, with its `title` when it has one.
var kind: Kind
var slot: int ## Of a contest's photo, which contest.
var _steps: int = 1 ## The one before the screens come back counts too.
var _leaves: bool = false


func _init(game_data: GameData, shown: Dictionary, of_kind: Kind, of_slot: int) -> void:
	super(game_data)
	photo = shown
	kind = of_kind
	slot = of_slot
	for layer: int in PRIORITIES:
		top.set_priority(layer, PRIORITIES[layer])
	_open_frame()
	_open_backdrop()
	var figure := Gen4DressUpFigure.new(Gen4Stage.on(top, STAGE_PRIORITY), data, Gen4ContestPhoto.from_dict(photo))
	figure.at = Vector2i(int(photo["x"]), int(photo["y"])) + RAISED
	figure.settle()
	top.sprite_colours.load(files, PICTURES, BADGE_COLOURS, 0, BADGE_ROWS)
	var badge: Gen4Sprite = top.sprite(Gen4Cells.open(files, PICTURES, BADGE.x, BADGE.y, BADGE.z), slot if kind == Kind.CONTEST else DRESSED_UP, BADGE_SPOTS[kind], PRIORITIES[FRAME])
	badge.speed = 0.0
	_write()
	paint_unavailable()
	wipe(false, UPWARD, 6, 1, false, Callable(), [top] as Array[Gen4Surface])


func _open_frame() -> void: ## `ov22_0225B85C`
	top.colours.load(files, PICTURES, FRAME_COLOURS, FRAME_ROWS.min(), FRAME_ROWS.size())
	top.colours.put(Gen4Font.text_colours(data), TEXT_ROW * Gen4Palette.ROW)
	var layer: Gen4Layer = top.layer(FRAME)
	layer.load_tiles(files, PICTURES, FRAME_TILES)
	layer.load_map(files, PICTURES, FRAME_MAPS[kind])
	layer.repaint(Rect2i(Vector2i.ZERO, layer.size), FRAME_ROWS[kind])


func _open_backdrop() -> void: ## `ov22_02257C88`
	var first: int = _first_file()
	top.colours.load(files, PICTURES, first + 1, Gen4DressUpTable.BACKDROP_ROW, 1)
	top.layer(BACKDROP).load_tiles(files, PICTURES, first)
	top.layer(BACKDROP).scroll = -BACKDROP_AT
	_show_backdrop(first + 2)


func _first_file() -> int: ## The backdrop's tiles, before its colours and its two maps.
	return Gen4DressUpTable.BACKDROPS + int(photo["backdrop"]) * Gen4DressUpTable.FILES_PER_BACKDROP


func _show_backdrop(member: int) -> void:
	var map: Dictionary = Nds2d.screen(files.unpacked(PICTURES, member))
	var area := Rect2i(0, 0, map["width"], map["height"])
	top.layer(BACKDROP).copy_map(map["entries"], area.size.x, area, Vector2i.ZERO)
	top.layer(BACKDROP).repaint(area, Gen4DressUpTable.BACKDROP_ROW)


func _write() -> void:
	var window: Gen4Window = top.window(WRITING, LINES, TEXT_ROW)
	top.layer(WRITING).scroll.x = LINES_LEFT
	window.colours(1, 2, 0)
	window.fill(0)
	var font: Gen4Font = Gen4Font.of(data)
	var said: PackedStringArray = lines()
	for line: int in LINES_DOWN.size():
		window.write(font, said[line], MIDDLE - font.text_width(said[line]) / 2, LINES_DOWN[line])


func lines() -> PackedStringArray: ## `ov22_0225BB00`, `ov22_0225BC18`
	var family: StringName = Gen4Layout.family(data.id)
	var texts: PackedStringArray = data.gen4_text(Gen4DressUpTable.TEXTS[family])
	if kind == Kind.DRESS_UP:
		return [str(photo["trainer"]), Gen4Text.filled(texts[TITLE_TEXT], {0: Gen4Words.word(data, int(photo.get("title", Gen4Words.NONE)))})]
	var titles: PackedStringArray = data.gen4_text(Gen4SuperContest.TEXTS[family])
	var names: Dictionary = {
		0: titles[Gen4SuperContest.TYPE_TEXT + slot], 1: titles[Gen4SuperContest.RANK_TEXT + int(photo["rank"])], 3: photo["trainer"], 4: photo["mon"]["nickname"],
	}
	return [Gen4Text.filled(texts[VICTORY_TEXT], names), Gen4Text.filled(texts[OWNER_TEXT], names)]


func step(pad: Gen4Pad) -> void:
	_steps += 1
	if _steps % Gen4DressUpTable.STIRS_EVERY == 0:
		_show_backdrop(_first_file() + 2 + _steps / Gen4DressUpTable.STIRS_EVERY % 2)
	if _leaves and not fading():
		wipe(true, DOWNWARD, 6, 1, false, finish, [top] as Array[Gen4Surface])
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_leaves = true


func _show_fade() -> void: ## The lower screen's own is a plain one.
	super()
	bottom.brightness = Gen4Wipe.brightness(_fade.x, _fade.y, _fade_step, _fade_steps)
