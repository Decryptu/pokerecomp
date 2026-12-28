class_name Gen5FilmCreditsPage
extends Gen5FilmHallPage

## The names of all who made a film, going up over its set until the audience says what it thought (`PokestarBriefing_CreditsMain`).

enum Layout { NOWHERE, RIGHT, LEFT } ## Where the set is seen.
enum Of { ROLE, OPPOSITE_ROLE, NAME, OPPOSITE_NAME, STAR, MONS = 100, OPPOSITE_MONS = 110, FILM = 200, COMMON = 300, GAP = 999 }

const FRAME: int = 3 ## The background around the set.
const FRAME_ART := Vector2i(3, 12) ## Colours and characters.
const FRAMES_AT: Array[int] = [25, 26, 27]
const LAST_FRAMES: Array[int] = [22, 23, 24]
const OPEN: Array[Rect2i] = [Rect2i(0, 0, 256, 192), Rect2i(0, 0, 136, 192), Rect2i(120, 0, 136, 192)] ## Where the frame is seen.
const HEADS_AT: Array[int] = [1, 1, 16]
const NAMES_AT: Array[int] = [17, 2, 17]
const WIDTH: int = 15
const TEXT_WIDTH: int = 120
const FIRST_ROW: int = 5
const BANK: int = 313
const PER_FILM: int = 15
const NOTHING: int = 327 ## The entry like those that a film leaves out.
const SCREENPLAY: int = 615
const DIRECTOR: int = 616
const EFFECTS: int = 617
const ART_BY: int = 618
const DIRECTORS: int = 621
const LAST_FILM: int = 40 ## Its star is not the player,
const ITS_STAR: int = 197 ## but this actor.
const LINES: Array[Array] = [ ## What each says, and how many rows there are to the next with both columns and with one; heads have 0 rows.
	[Of.ROLE, 0, 2], [Of.NAME, 3, 3], [Of.FILM + 1, 0, 2], [Of.MONS, 2, 2], [Of.MONS + 1, 2, 2], [Of.MONS + 2, 2, 2], [Of.MONS + 3, 2, 2],
	[Of.MONS + 4, 2, 2], [Of.MONS + 5, 2, 2], [Of.GAP, 2, 2], [Of.FILM + 4, 0, 2], [Of.FILM + 5, 4, 3], [Of.FILM + 6, 0, 2], [Of.FILM + 7, 4, 3],
	[Of.FILM + 8, 0, 2], [Of.FILM + 9, 4, 3], [Of.FILM + 10, 0, 2], [Of.FILM + 11, 4, 3], [Of.FILM + 12, 0, 2], [Of.FILM + 13, 4, 4],
	[Of.OPPOSITE_ROLE, 0, 2], [Of.OPPOSITE_NAME, 3, 3], [Of.FILM, 0, 2], [Of.OPPOSITE_MONS, 2, 2], [Of.OPPOSITE_MONS + 1, 2, 2],
	[Of.OPPOSITE_MONS + 2, 2, 2], [Of.OPPOSITE_MONS + 3, 2, 2], [Of.OPPOSITE_MONS + 4, 2, 2], [Of.OPPOSITE_MONS + 5, 2, 2], [Of.GAP, 2, 2],
	[Of.COMMON + EFFECTS, 0, 2], [Of.COMMON + ART_BY, 4, 3], [Of.COMMON + SCREENPLAY, 0, 2], [Of.FILM + 14, 2, 2], [Of.STAR, 4, 3],
	[Of.COMMON + DIRECTOR, 0, 2], [Of.COMMON + DIRECTORS, 2, 2],
]
const BEFORE: int = 60 ## Until the names come, once the page is lit.
const GLOW := Vector2i(15, 8)
const FROM: int = -192
const TURNS: Vector3i = Vector3i(234, 298, 448) ## Past the end with the names on one side: the other frame, what the audience thinks, and out.
const END: int = 128
const PAST: int = 256 ## The same with both columns, all of which then waits.
const MUSIC: int = 100
const LASTS: int = 90
const REACTIONS: Array[Gen5Audience.Act] = [Gen5Audience.Act.SHOCKED, Gen5Audience.Act.CHEER, Gen5Audience.Act.CLAP] ## By [enum Gen5Shoot.Ending].

var _layout: Layout
var _ending: Gen5Shoot.Ending
var _credits: Dictionary[int, String] = {}
var _windows: Array[Gen5Window] = []
var _heights: Array[int] = []
var _height: int = 0


## [param film] as a film is kept, with the `seats` that are still taken; [param enemy]: who it was made with.
func _init(game_data: GameData, state: Gen5State, film: Dictionary, enemy: Array, may_leave: bool, layout: int = -1) -> void:
	super(game_data, int(film["film"]), int(film["audience"]), int(film["seats"]), may_leave)
	_layout = (layout if layout >= 0 else randi_range(0, Layout.size() - 1)) as Layout
	_ending = int(film["ending"]) as Gen5Shoot.Ending
	paint(top, FRAME, ART, FRAME_ART.y, FRAMES_AT[_layout], 2)
	top.colours.load(files, ART, FRAME_ART.x)
	top.layer(FRAME).shown = OPEN[_layout]
	_gather(state, film["party"], enemy)
	_lay_out()
	_scroll_to(FROM)


func _gather(state: Gen5State, own: Array, enemy: Array) -> void:
	var texts: PackedStringArray = data.gen4_text(BANK)
	var studio := Gen5Studio.new(files, state)
	var shoot := Gen5Shoot.new(files, _film, 0)
	for index: int in PER_FILM:
		if texts[_film * PER_FILM + index] != texts[NOTHING]:
			_credits[Of.FILM + index] = texts[_film * PER_FILM + index]
	for entry: int in [SCREENPLAY, DIRECTOR, EFFECTS, ART_BY]:
		_credits[Of.COMMON + entry] = texts[entry]
	_credits[Of.COMMON + DIRECTORS] = texts[DIRECTORS + shoot.director()]
	_credits[Of.ROLE] = Gen4Text.filled(texts[_film * PER_FILM + 2 + state.gender], {0: Gen4Records.species_name(data, int(own[0]["species"]))})
	_credits[Of.NAME] = state.player_name if _film < LAST_FILM else data.gen4_names(&"film_names")[ITS_STAR]
	_credits[Of.OPPOSITE_ROLE] = studio.actor_name(_film, true)
	_credits[Of.OPPOSITE_NAME] = studio.actor_name(_film, false)
	for index: int in own.size():
		_credits[Of.MONS + index] = String(own[index]["nickname"])
	for index: int in enemy.size():
		_credits[Of.OPPOSITE_MONS + index] = String(Gen5BattleShoot.as_shown(enemy[index])["nickname"])
	_credits[Of.STAR] = _credits[Of.NAME]
	if studio.level() <= shoot.star_level():
		_trade_places()


func _trade_places() -> void: ## The other actor is the better known.
	var pairs: Dictionary[int, int] = {Of.ROLE: Of.OPPOSITE_ROLE, Of.NAME: Of.OPPOSITE_NAME, Of.FILM: Of.FILM + 1}
	for index: int in Gen5Battle.PARTY_SIZE:
		pairs[Of.MONS + index] = Of.OPPOSITE_MONS + index
	var before: Dictionary[int, String] = _credits.duplicate()
	for one: int in pairs:
		for way: Vector2i in [Vector2i(one, pairs[one]), Vector2i(pairs[one], one)]:
			_credits.erase(way.x)
			if before.has(way.y):
				_credits[way.x] = before[way.y]


func _lay_out() -> void:
	var row: int = FIRST_ROW
	for line: Array in LINES:
		var is_head: bool = line[1] == 0
		if line[0] == Of.GAP:
			row += line[1]
		elif _credits.has(line[0]):
			var window: Gen5Window = Gen5Window.open(top, data, 1, Rect2i((HEADS_AT if is_head else NAMES_AT)[_layout], 0, WIDTH, 2))
			window.palette.load(files, ART, 0, 0, 1)
			window.colours(1, 2, 0)
			window.fill(0)
			if is_head and _layout == Layout.NOWHERE:
				window.write_right(Gen5Font.of(data), _credits[line[0]], TEXT_WIDTH)
			else:
				window.write(Gen5Font.of(data), _credits[line[0]])
			window.glow(GLOW)
			_windows.append(window)
			_heights.append(row * Nds2d.TILE)
			row += line[1 if _layout == Layout.NOWHERE else 2]
	_height = row * Nds2d.TILE


func _scroll_to(scroll: int) -> void:
	for index: int in _windows.size():
		_windows[index].position.y = _heights[index] - scroll
		_windows[index].visible = absi(_heights[index] - scroll - Gen4Surface.SIZE.y / 2) < Gen4Surface.SIZE.y


func _go_on() -> void:
	await wait(BEFORE)
	var end: int = _height - END
	for scroll: int in range(FROM + FRAMES, end + (PAST if _layout == Layout.NOWHERE else TURNS.z) + 1, FRAMES):
		_scroll_to(scroll)
		top.layer(FRAME).scroll.y = maxi(scroll - end, 0)
		if _layout != Layout.NOWHERE and scroll - end == TURNS.x:
			top.layer(FRAME).load_map(files, ART, LAST_FRAMES[_layout])
			_hush()
		elif _layout != Layout.NOWHERE and scroll - end == TURNS.y:
			audience.react(REACTIONS[_ending])
		await stepped
	if _layout == Layout.NOWHERE:
		_hush()
		await wait(LASTS)
		audience.react(REACTIONS[_ending])
		top.layer(FRAME).load_map(files, ART, LAST_FRAMES[_layout])
		top.layer(FRAME).scroll.y = 0
		await wait(LASTS)


func _hush() -> void:
	sounds.append({"kind": "fade_out_music", "frames": MUSIC})
