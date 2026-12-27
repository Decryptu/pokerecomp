class_name Gen5SeasonPage
extends Gen5StoryPage
## The season's name on a black screen, before a new game's first look at the land (`event_season_banner.c`), and what the
## overworld shows of it ([method paint_card]) when a season has changed or a game goes on.

const ARCHIVE: StringName = &"season_banner"
const LAYER: int = 3
const FILES: int = 3 ## For each season: colours, tiles and a map.
const COMES: int = 30
const STAYS: int = 120
const GOES: int = 60

var _season: int


func _init(game_data: GameData, season: int) -> void:
	super(game_data)
	_season = season


static func paint_card(screen: Gen4Surface, from: Gen4Files, season: int) -> Gen4Layer:
	var layer: Gen4Layer = screen.layer(LAYER)
	screen.set_priority(LAYER, 0)
	screen.colours.load(from, ARCHIVE, season * FILES, 0, 1)
	layer.load_tiles(from, ARCHIVE, season * FILES + 1)
	layer.load_map(from, ARCHIVE, season * FILES + 2)
	return layer


func _tell() -> void:
	paint_card(top, files, _season)
	for frame: int in COMES:
		top.brightness = DARK - DARK * frame / COMES
		await wait(1)
	top.brightness = 0
	await wait(STAYS)
	for frame: int in GOES:
		top.brightness = DARK * frame / GOES
		await wait(1)
	top.brightness = DARK
	finish()
