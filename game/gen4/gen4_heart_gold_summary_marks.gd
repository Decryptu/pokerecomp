class_name Gen4HeartGoldSummaryMarks
extends Gen4SummaryMon

## The sprites of Johto's summary: the Pokémon above, its moves and the rest of the party below.

const OWN: StringName = &"a/1/6/2" ## The archive the two games add to Sinnoh's.
enum Member { BALL = 25, BALL_COLOURS = 49, COLOURS = 61, CURSOR = 62, STAR_COLOURS = 65, STARS = 66 }
enum Row { SHARED = 0, STATUS = 3, BALL = 4, STARS = 5, LEAF = 6, ICONS = 12 }
enum Star { EMPTY = 3, MORE = 4, LESS = 5, LEAF = 6, CROWN = 7 } ## Sequences of the stars, after one for each [enum Gen4Performance.Than].
const SPOTS: Dictionary = {
	Spot.PICTURE: Vector2i(208, 104), Spot.BALL: Vector2i(168, 39), Spot.STATUS: Vector2i(232, 58), Spot.POKERUS: Vector2i(228, 54), Spot.SHINY: Vector2i(252, 72),
	Spot.CURED: Vector2i(252, 132), Spot.MARKINGS: Vector2i(200, 150), Spot.TYPE: Vector2i(108, 48), Spot.FIRST_TYPE: Vector2i(91, 48),
	Spot.SECOND_TYPE: Vector2i(125, 48), Spot.FIRST_DETAIL: Vector2i(200, 24), Spot.SECOND_DETAIL: Vector2i(234, 24), Spot.MOVE: Vector2i(24, 16),
	Spot.CLASS: Vector2i(232, 40), Spot.CURSOR: Vector2i(68, 24), Spot.GAP: Vector2i(0, 16),
}
const ICON := Vector2i(160, 16)
const PARTY: Array[Vector2i] = [Vector2i(184, 50), Vector2i(224, 58), Vector2i(184, 82), Vector2i(224, 90), Vector2i(184, 114), Vector2i(224, 122)]
const FRAME := Vector2i(-1, 5) ## The cursor, from the icon it goes round.
const FRAMED: int = 2 ## Its sequence there.
const BOXED := Vector2i(215, 80) ## The one icon of a Pokémon out of a box.
const STARS_ACROSS: int = 5
const FIRST_STAR := Vector2i(64, 48)
const STAR_STEP := Vector2i(16, 32)
const JUICE := Vector2i(80, 32) ## The mark of a drink that helps or harms, on the first line.
const STAR_LINES: Array[int] = [
	Gen4Performance.Stat.SPEED, Gen4Performance.Stat.POWER, Gen4Performance.Stat.SKILL, Gen4Performance.Stat.STAMINA, Gen4Performance.Stat.JUMP,
]
const LEAF := Vector2i(91, 182)
const LEAF_STEP: int = 10
const CROWN := Vector2i(111, 182)
const LEAVES: int = 5
const CROWN_BIT: int = 1 << LEAVES

var _party: Array[Gen4Sprite] = []
var _stars: Array[Gen4Sprite] = []
var _juices: Array[Gen4Sprite] = []
var _leaves: Array[Gen4Sprite] = [] ## The last is the crown.


func _init(game_data: GameData, upper: Gen4Surface, moves_screen: Gen4Surface) -> void:
	super(game_data, upper, moves_screen, SPOTS)
	var files: Gen4Files = data.gen4_files()
	for screen: Gen4Surface in [upper, moves_screen]:
		screen.sprite_colours.load(files, OWN, Member.COLOURS, Row.SHARED, 3)
	upper.sprite_colours.load(files, ARCHIVE, Sign.STATUS_COLOURS, Row.STATUS, 1)
	upper.sprite_colours.load(files, OWN, Member.STAR_COLOURS, Row.STARS, 2)
	Gen4TypeIcons.load_colours(moves_screen.sprite_colours, data, TYPES_ROW)
	moves_screen.sprite_colours.put(Gen4Pics.icon_colours(data), Row.ICONS * Gen4Palette.ROW, Gen4Palette.ROW * 3)
	_open_mon(Row.STATUS, Row.BALL)
	_open_moves(Gen4Cells.open(files, OWN, Member.CURSOR + 2, Member.CURSOR + 1, Member.CURSOR), Row.ICONS)
	_icon.position = ICON
	for place: int in PARTY.size():
		_party.append(add(Gen4Pics.icon(data, 0), 0, PARTY[place], Row.ICONS, 3, 0, lower))
		_party[place].visible = false
	_open_stars()


func _open_stars() -> void:
	var star: Gen4Cells = Gen4Cells.open(data.gen4_files(), OWN, Member.STARS, Member.STARS + 1, Member.STARS + 2)
	for line: int in STAR_LINES.size():
		for place: int in STARS_ACROSS:
			_stars.append(add(star, Star.EMPTY, FIRST_STAR + STAR_STEP * Vector2i(place, line), Row.STARS, 1))
	for line: int in STAR_LINES.size():
		_juices.append(add(star, Star.MORE, JUICE + STAR_STEP * Vector2i(0, line), Row.STARS, 1))
	for leaf: int in LEAVES + 1:
		var crown: bool = leaf == LEAVES
		_leaves.append(add(star, Star.CROWN if crown else Star.LEAF, CROWN if crown else LEAF + Vector2i(leaf * LEAF_STEP, 0), Row.LEAF, 1, LEAVES + 1 - leaf))
		_leaves[leaf].speed = Gen4Sprite.SPEED
	hide_stars()
	show_leaves(0)


static func ball_of(mon: Dictionary) -> int: ## `MON_DATA_POKEBALL`: one of Johto's has a byte of its own.
	return int(mon.get("ball_hgss", 0)) if int(mon.get("ball_hgss", 0)) != 0 else int(mon["ball"])


func _ball_cells(ball: int) -> Gen4Cells:
	var files: Gen4Files = data.gen4_files()
	return Gen4Cells.from_bytes(files.unpacked(OWN, Member.BALL + maxi(ball - 1, 0)), files.unpacked(ARCHIVE, Sign.SPARK + 1), files.unpacked(ARCHIVE, Sign.SPARK))


func show_mon(mon: Dictionary) -> void:
	var ball: int = mini(ball_of(mon), BALL_ROWS.size() - 1)
	_ball.show_cells(_ball_cells(ball))
	surface.sprite_colours.load(data.gen4_files(), OWN, Member.BALL_COLOURS + BALL_ROWS[ball], Row.BALL, 1)
	_show_signs(mon)
	_wear_icon(_icon, mon, Row.ICONS)
	_icon.flip_x = _faces_left(mon)
	_show_picture(mon, false)


func show_picture(on: bool) -> void:
	_picture.visible = on


# --- The party ------------------------------------------------------------------------------------------------

func show_party(list: Array, at: int, boxed: bool) -> void: ## [param boxed] shows none but the one at [param at].
	for place: int in _party.size():
		_party[place].visible = place == 0 if boxed else place < list.size()
		if _party[place].visible:
			_wear_icon(_party[place], list[at if boxed else place], Row.ICONS)
			_party[place].position = BOXED if boxed else PARTY[place]


func frame_party(at: int, boxed: bool) -> void: ## The cursor goes round the one looked at.
	_cursors[0].visible = not boxed
	if not boxed:
		_cursors[0].position = PARTY[at] + FRAME
		_cursors[0].play(FRAMED)


func dim_frame(on: bool) -> void: ## While something slides over it.
	_cursors[0].z_index = Gen4Surface.depth(3 if on else 0, 1)
	paint(_cursors[0], 0 if on else 2)


func show_cursor(place: int) -> void:
	super(place)
	_cursors[0].play(0)


func show_icon() -> void:
	_icon.visible = true


func ask_to_forget(on: bool, wanted: bool) -> void: ## `sub_0208AED4`: the cursor stays on the move, and another waits on the button, where a new one was [param wanted].
	_cursors[0].play(int(on))
	_cursors[1].play(0)
	_cursors[1].position = _beside(Spot.CURSOR, Gen4SummaryRules.LAST_MOVE)
	_cursors[1].visible = on
	_moves[Gen4SummaryRules.LAST_MOVE].visible = wanted and not on


# --- Performance ----------------------------------------------------------------------------------------------

func hide_stars() -> void:
	for sprite: Gen4Sprite in _stars + _juices:
		sprite.visible = false


func show_stars(rows: Array[Dictionary], juice: Array) -> void: ## [param rows] are [method Gen4Performance.stars].
	for line: int in STAR_LINES.size():
		var row: Dictionary = rows[STAR_LINES[line]]
		for place: int in STARS_ACROSS:
			var star: Gen4Sprite = _stars[line * STARS_ACROSS + place]
			star.visible = place <= int(row["most"])
			star.play(int(row["than"]) if place <= int(row["stars"]) else Star.EMPTY)
		var drunk: int = int(juice[STAR_LINES[line]]) if STAR_LINES[line] < juice.size() else 0
		_juices[line].visible = drunk != 0
		_juices[line].play(Star.MORE if drunk > 0 else Star.LESS)


func show_leaves(leaves: int) -> void: ## Shiny Leaves by bit, the crown of all five in their place.
	for leaf: int in _leaves.size():
		var crowned: bool = leaves & CROWN_BIT != 0
		_leaves[leaf].visible = leaves >> leaf & 1 != 0 and (leaf == LEAVES or not crowned)
